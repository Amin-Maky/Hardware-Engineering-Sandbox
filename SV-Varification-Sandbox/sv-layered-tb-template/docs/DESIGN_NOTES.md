<div align="center">

# Testbench Design Notes

---

**Just some personal notes on the Grizzly Bear.**

---
</div>


# Phase 1: Architecture Overview

## 1. Purpose of This Document
This note records the architectural decisions behind the UVM-style class-based
testbench of the DUT, so that the structure can be defended in a review or
reused in future projects. Phase 1 covers only the static/dynamic layer split,
the component map, and the stimulus/response data flow. Clocking skew, watchdog
policy, SVA rationale, and scoreboard semantics are deferred to later phases.

## 2. Static vs. Dynamic Boundary
The testbench deliberately separates two worlds that live at different times:

- **Static world (compile/elaboration):** `tb_<dut>` (top module), the DUT
  instance, and `<dut>_if` (the pin-level interface). These exist from $t=0$
  and form the physical wiring.
- **Dynamic world (run-time):** the classes inside `<dut>_tb_pkg` —
  `<dut>_transaction`, `<dut>_generator`, `<dut>_driver`, `<dut>_coverage`,
  `<dut>_monitor`, `<dut>_scoreboard`. Objects are constructed with `new()`
  during simulation (`<dut>_tb_pkg.sv` lines 56–477).

The two worlds never touch directly. The only legal bridge is a
`virtual <dut>_if` handle held by driver/monitor classes
(`<dut>_tb_pkg.sv` lines 231, 365): dynamic code reaches physical pins only
through the interface's clocking-block modports, never through hierarchical
references into the DUT.

## 3. Component Map

| Component | Lives in | Role | Interface access |
|---|---|---|---|
| `<dut>_transaction` | `<dut>_tb_pkg.sv` lines 56–133 | Stimulus data container: rand inputs (`in_data`, `op_mode`, `start_delay`), non-rand captured outputs (`out_result`, `out_data`, `done`); implements `copy()` so mailbox hand-offs never share references (lines 116–125) | none |
| `<dut>_generator` | lines 155–218 | Producer of transactions at pure transaction level; injects deterministic corner scenarios plus constrained-random ones; no clock, no vif | none |
| `<dut>_driver` | lines 228–300 | Consumer of transactions from `gen2drv_mbx`; owns reset (`reset_dut()`, lines 247–258); drives the pin protocol through `vif.drv_cb` with a one-cycle `start` pulse and a deadlock-safe `while (vif.drv_cb.done !== 1'b1)` wait (line 281) | `vif.DRV` |
| `<dut>_monitor` | lines 363–413 | 100% passive observer: samples inputs on `start`, captures outputs on `done`, calls `cov.sample(tr)` (line 404), publishes `tr.copy()` to the scoreboard (line 408) | `vif.MON` |
| `<dut>_coverage` | lines 310–355 | Functional coverage collector: `cp_op_mode`, `cp_in_data`, `cp_delay`, cross `cx_op_x_data` | none (fed by monitor) |
| `<dut>_scoreboard` | lines 419–477 | Golden-model checker: `predict_expected` (lines 437–445), 4-state compare on `done` (`!==`, lines 464–468) | none |
| `<dut>_environment` | `<dut>_tb_pkg.sv` | Builds, connects, and runs all components; owns mailbox instances; `env.run()` is the blocking entry point called by `tb_<dut>` (`<dut>_tb.sv` lines 42–47) | vif passed down |
| `<dut>_if` | `<dut>_if.sv` | Pin bundle + `drv_cb`/`mon_cb` clocking blocks + `DRV`/`MON` modports + SVA protocol assertions (lines 99–150) | — |
| `tb_<dut>` | `<dut>_tb.sv` | Clock generator (`always #(CLK_PERIOD/2) clk=~clk`, lines 15–16) and global watchdog (`$fatal` after `WATCHDOG_LIMIT`, lines 36–39); does **not** touch `rst_n` | — |

## 4. Stimulus / Response Data Flow (Two Mailboxes)
The environment wires exactly two typed channels (`mailbox #(<dut>_transaction)`):

1. **`gen2drv_mbx` — stimulus path.** Generator pushes a *deep copy*
   (`gen2drv_mbx.put(tr.copy())`, line 198); driver blocks on
   `gen2drv_mbx.get(tr)` (line 293). This is a classic producer/consumer
   pair: the generator runs ahead at transaction rate, the driver paces it
   at pin rate.
2. **`mon2scb_mbx` — response path.** Monitor rebuilds an observed
   transaction from real pins and pushes `tr.copy()` (line 408); scoreboard
   blocks on `get()` (line 457) and compares against the golden model.

There is intentionally **no `drv2mon_mbx`**: the monitor must reconstruct
transactions purely from pins, exactly like external silicon would observe
them, otherwise scoreboard self-checking could be contaminated by stimulus
side information.

## 5. Layered Architecture (Data-Flow Diagram)
<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Diagram_dark.png">
    <source media="(prefers-color-scheme: light)" srcset="Diagram_light.png">
    <img
      alt="Two-layer testbench architecture: dynamic OOP layer (generator, driver, monitor, scoreboard, coverage) on the left communicates with the static pin layer (dut_if and DUT instance) on the right exclusively through vif.DRV and vif.MON modports"
      src="Diagram_dark.png"
      width="100%">
  </picture>
  <p><i>Figure 1 — Layered testbench architecture. Dynamic OOP classes (left) reach the DUT
  pins only through the two virtual-interface modports; no class holds a hierarchical path into
  the DUT or the static top.</i></p>
</div>


### Interface Modports and Clocking Blocks

`<dut>_if` exposes two modports (`_if.sv` : 81–82):

```systemverilog
modport DRV (clocking drv_cb, input clk);  // driver
modport MON (clocking mon_cb, input clk);  // monitor
```

Both clocking blocks trigger on `posedge clk`.  The default skew
(`_if.sv` : 34) is `input #1step output #1ns`, which samples inputs
just before the clock edge and drives outputs 1 ns after it.

The environment constructor binds the modports at construction time
(`<dut>_tb_pkg.sv` : 507–508):

```systemverilog
drv = new(vif.DRV, gen2drv_mbx);
mon = new(vif.MON, mon2scb_mbx, cov);
```

### Execution Model

Inside `<dut>_environment::run()` (`<dut>_tb_pkg.sv` : 522–545):

- `drv.run()`, `mon.run()`, `scb.run()` launch as background threads
  with `fork … join_none` (lines 526–530).
- `gen.run()` runs in the foreground and returns when all
  `NUM_RANDOM_RUNS` transactions have been put into `gen2drv_mbx`
  (line 532).
- The environment then waits until the scoreboard has drained
  all in-flight transactions (lines 534–541).

### Top-Level: Clock and Watchdog

Defined in `<dut>_tb.sv`:

```systemverilog
// Clock — line 16
always #(CLK_PERIOD / 2) clk = ~clk;

// Global watchdog — lines 36–39
initial begin : watchdog
    repeat (WATCHDOG_LIMIT) @(posedge clk);
    $fatal(1, "[WATCHDOG] Timed out after %0d cycles!", WATCHDOG_LIMIT);
end
```

`CLK_PERIOD` and `WATCHDOG_LIMIT` are package-level parameters imported
at line 7.  The watchdog fires only if `env.run()` never returns,
preventing silent deadlocks.

### Scoreboard Comparison

All output comparisons use the 4-state inequality operator `!==`
to catch X/Z propagation failures, not just logic mismatches.


## 6. Phase-1 Takeaways
- Strict layering: classes never name the DUT, the top module never drives DUT pins.
- Reset has exactly one driver (the driver class), enforced by putting `rst_n`
  in the interface and giving only `drv_cb` an output direction for it.
- Every mailbox hand-off uses `tr.copy()`, so no two components ever alias one
  transaction object.
- Coverage is fed by the monitor, not the driver, so measured coverage
  reflects what actually reached the pins.

---

# Phase 2: OOP Patterns & Object Lifecycle

## 1. The `<dut>_transaction` Class: Field Taxonomy

The transaction class (`<dut>_tb_pkg.sv` lines 56–133) divides its fields
into two groups by intent:

**Stimulus fields** — driven by the testbench, decorated with `rand` or `randc`:

| Field | Qualifier | Type |
|---|---|---|
| `in_data` | `rand` | `data_t` |
| `op_mode` | `randc` | `op_mode_e` |
| `start_delay` | `rand` | `int unsigned` |

**Observed fields** — written only by the monitor after the DUT responds; carry
no `rand` qualifier:

| Field | Type |
|---|---|
| `out_result` | `result_t` |
| `out_data` | `data_t` |
| `done` | `logic` |

The comment at lines 70–72 states the design rule directly: randomising DUT
output fields would contradict the monitor's job. The monitor's only source of
truth for these fields is the DUT's actual pin response; any value placed there
by the solver would be overwritten — or, worse, silently used before the monitor
ran.

---

## 2. `rand` vs `randc`

Both qualifiers instruct the solver to pick values when `randomize()` is called,
but they behave differently across successive calls on the **same object**:

- **`rand`** samples independently and uniformly from the declared domain each
  call. Repetition between consecutive calls is legal and expected.
- **`randc`** implements cyclic without-replacement randomisation. The solver
  tracks which values in the domain have already appeared in the current cycle.
  No value repeats until every element in the domain has been generated exactly
  once; the cycle then resets.

`op_mode` uses `randc` so that every legal `op_mode_e` enumerator is exercised
before any enumerator repeats, guaranteeing full mode coverage even with a
modest transaction count.

The cyclic history is **per-object**: it lives inside the specific heap object
the solver is operating on. Replacing the object with a fresh `new()` resets
that history. This distinction drives the Blueprint pattern described in §4.

---

## 3. Object Handles and the Aliasing Trap

In SystemVerilog, a class variable holds a **handle** — a reference to a
heap-allocated object — not the object's value itself. Two handles can name the same object:

```systemverilog
<dut>_transaction a = new();
<dut>_transaction b = a;   // b and a name the same heap object
```

This becomes a silent defect when the same handle is enqueued into a mailbox
multiple times:

```systemverilog
// ❌ Defect: every mailbox slot is the same heap address
repeat (20) begin
    blueprint_tr.randomize();
    gen2drv_mbx.put(blueprint_tr);  // puts the handle, not a snapshot
end
```

Because the generator loop runs at zero simulation time, all twenty iterations
complete before the driver calls `get()` even once. Each `randomize()` call
overwrites the single heap object in place. When the driver drains the mailbox
it finds twenty handles all pointing at the same object, all reflecting the
values from the final `randomize()` call.

---

## 4. The `copy()` Method

`copy()` resolves the aliasing problem by allocating a new heap object and
copying every field value into it (`<dut>_tb_pkg.sv` lines 101–112):

```systemverilog
function <dut>_transaction copy();
    copy = new();                        // new heap allocation
    copy.in_data     = this.in_data;
    copy.op_mode     = this.op_mode;
    copy.start_delay = this.start_delay;
    copy.out_result  = this.out_result;
    copy.out_data    = this.out_data;
    copy.done        = this.done;
    return copy;
endfunction : copy
```

The returned handle points at an independent object. Subsequent randomisation
of the original leaves the copy unchanged; a scoreboard that modifies its local
copy cannot affect any other component's view of the transaction. Because every
field is a scalar or packed type, copying field-by-field produces a fully
independent snapshot with no shared sub-objects.

---

## 5. The Blueprint Pattern in `<dut>_generator`

The generator (`<dut>_tb_pkg.sv` lines 154–218) constructs its transaction
object **once**, in the class constructor, and reuses that single object — the
*blueprint* — across every iteration:

```systemverilog
// In new() — constructed once at generator build time
this.blueprint_tr = new();

// In run() — per iteration
if (!blueprint_tr.randomize()) $fatal(...);
gen2drv_mbx.put(blueprint_tr.copy());   // line 198
```

**Why not `tr = new()` inside the loop?**

Creating a fresh transaction object per iteration resets the solver's internal
state for that object, including the `randc` cycle table for `op_mode`. A
newly constructed object has no history, so the solver treats the full domain
as unused and may legitimately repeat a value that appeared in the previous
iteration. With a single persistent blueprint, the cycle table accumulates
across all iterations; `op_mode` will not revisit an enumerator until every
other enumerator has appeared once, regardless of how many total iterations
the loop runs.

The blueprint itself is never handed to the mailbox. Only `blueprint_tr.copy()`
is put into `gen2drv_mbx`, so each mailbox slot holds a distinct heap object
and the aliasing trap from §3 is avoided.

---

## 6. Monitor Object Discipline

The monitor follows the same copy discipline on the response path
(`<dut>_tb_pkg.sv` lines 404, 408):

```systemverilog
cov.sample(tr);                   // line 404 — coverage samples the transaction
mon2scb_mbx.put(tr.copy());       // line 408 — scoreboard receives an independent copy
```

Coverage is sampled directly from `tr` before the copy is made; the scoreboard
receives a separate object. If the scoreboard's `predict_expected` method
modifies any field for comparison purposes, it cannot corrupt the state that
coverage has already recorded.

---

## 7. Phase-2 Takeaways

- Stimulus fields carry `rand` or `randc`; observed output fields carry no
  random qualifier because they must reflect DUT behaviour, not solver choices.
- `randc` guarantees full domain coverage before any value repeats, but its
  cycle history is tied to a single object — replacing the object resets the
  cycle.
- Class variables are handles. Enqueuing the same handle repeatedly produces
  aliasing, not independent copies.
- `copy()` allocates a new object and copies all fields, eliminating aliasing
  at every hand-off point.
- The Blueprint pattern keeps one persistent transaction object alive in the
  generator so that the `randc` cycle table survives across all iterations.
- Both the generator (stimulus path) and the monitor (response path) always
  enqueue `tr.copy()`, ensuring no two components share a live object reference.

---

# Phase 3: Clocking, Timing & Single-Driver Reset

## 1. Why Clocking Blocks Exist

A fundamental hazard in event-driven simulation is that testbench code and synthesizable RTL can both respond to the same clock edge in the same simulation timestep. Without coordination, a driver assigning a signal and a DUT flip-flop sampling that same signal at `posedge clk` create a **race condition**: the sampled value depends on simulator scheduling order, not design intent.

Clocking blocks eliminate this by defining a fixed, deterministic relationship between testbench accesses and the clock edge. Every read and write through a clocking block is implicitly offset from the edge by a declared skew, so the testbench and DUT never contend for the same signal at the same simulation instant.

---

## 2. Clocking-Block Declarations

The interface declares two clocking blocks, both synchronized to `posedge clk`
(`<dut>_if.sv`, lines 30 and 59):

```systemverilog
// Driver clocking block — testbench drives outputs, samples inputs
clocking drv_cb @(posedge clk);           // <dut>_if.sv line 30
    default input #1step output #1ns;     // line 37
    output rst_n, start, in_data;         // lines 43–45
    input  done, out_result, out_data;    // lines 47–49
endclocking

// Monitor clocking block — purely passive, all signals are inputs
clocking mon_cb @(posedge clk);           // line 59
    default input #1step output #1ns;     // line 60
    input  rst_n, start, in_data,
           done, out_result, out_data;    // lines 62–67
endclocking
```

**Signal direction is from the testbench's point of view.**
- `drv_cb output` signals (`rst_n`, `start`, `in_data`) are driven by the driver onto the DUT's ports.
- `drv_cb input` signals (`done`, `out_result`, `out_data`) are results the driver may read back.
- `mon_cb` lists every signal as `input`, making the monitor strictly read-only by construction. It cannot accidentally write to the interface.

The `<dut>_if.sv` variant carries identical skews, signal directions, and modport names with a consistent three-line offset (`drv_cb` at line 33, `mon_cb` at line 62). The behavioral contract is equivalent.

---

## 3. Skew Semantics: `#1step` and `#1ns`

The interface comments describe the intent (`<dut>_if.sv`, lines 33–36): *"sample one time step before the edge and drive 1 ns after it."* Here is what that means in SV scheduling terms.

### Input skew — `#1step`

`#1step` is a special SV delay meaning *one simulation time step before the clocking event*. When the simulator evaluates time T (the clock edge), it schedules the clocking-block sample in the **Preponed region** — before any Active or NBA region assignments at time T have had a chance to run. The practical effect is that the sample sees the signal value as it was settled before the edge, never the value that the DUT's flip-flops are simultaneously updating at that same edge. This is what prevents the sampling race.

It does **not** mean there is a literal 1-step propagation delay from DUT logic; it is purely a scheduler placement that guarantees stable, pre-edge values.

### Output skew — `#1ns`

`#1ns` schedules testbench drives **1 ns after** the clocking event. The DUT's flip-flops capture on the rising edge; the testbench writes the new stimulus value 1 ns later. This means the DUT has already latched the previous cycle's input before the testbench overwrites it, so back-to-back cycles remain clean.

This is not modelling a DUT clock-to-output delay. It is simply ensuring testbench writes land after the edge so they do not collide with the DUT's input sampling.

```text
time T (posedge clk)
│
├── Preponed region          ← drv_cb/mon_cb INPUT sampled here (#1step = "just before T")
│
├── Active/NBA regions       ← DUT flip-flop outputs update here
│
└── T + 1ns                  ← drv_cb OUTPUT driven here (#1ns = "just after T")
```

This pairing means: the testbench reads stable DUT outputs, then drives fresh inputs only after the DUT has captured them — with no ambiguity about which value each side sees.

---

## 4. Modports and Access Role Enforcement

The interface exposes two modports (`<dut>_if.sv`, lines 84–85):

```systemverilog
modport DRV (clocking drv_cb, input clk);
modport MON (clocking mon_cb, input clk);
```

The driver receives the `DRV` modport and therefore can only access signals through `drv_cb`. The monitor receives `MON` and can only access signals through `mon_cb`. Because `mon_cb` has no `output` declarations, the type system prevents the monitor from ever driving a signal — a silent, compile-time guarantee rather than a documentation promise.

Both modports expose `input clk` directly because `clk` is not a synchronous signal; it is the reference the clocking block is built on and may be needed for other purposes (e.g., cycle counting).

---

## 5. Single-Driver Reset Ownership

`rst_n` is an active-low signal declared at the interface level (`<dut>_if.sv`, line 16). It is an `output` in `drv_cb`, so only the driver may assert it.

The `reset_dut()` task in the driver (`<dut>_tb_pkg.sv`, lines 247–257) implements the reset sequence:

1. Assert `rst_n` low through `drv_cb`.
2. Hold it low for `RESET_CYCLES` clock cycles.
3. De-assert (drive high).
4. Wait one additional `drv_cb` clocking event for the DUT to stabilize.

The top-level module comments (`<dut>_tb.sv`, lines 12–13) make ownership explicit: reset belongs to `driver.reset_dut()` and **`tb_<dut>` must not drive `rst_n`**. The DUT's reset port connects directly to the interface (`<dut>_tb.sv`, line 26), so the only path to `rst_n` goes through the driver.

This is the **single-driver rule**: exactly one source drives any given net at any given time. Having `tb_<dut>` also drive `rst_n` — even once at time zero — would create a contention that could corrupt the reset assertion or, in a gate-level simulation, produce `X`. Delegating ownership to `reset_dut()` removes that possibility entirely.

---

## 6. Phase-3 Takeaways

| Concept | Mechanism | Source |
|---|---|---|
| Race avoidance on reads | `input #1step` places samples in the preponed region, before the clock edge's active assignments | `<dut>_if.sv` lines 33–37 |
| Race avoidance on writes | `output #1ns` places drives 1 ns after the edge, after DUT has latched inputs | `<dut>_if.sv` lines 33–37 |
| Monitor read-only enforcement | `mon_cb` declares all signals as `input`; `MON` modport excludes `drv_cb` | `<dut>_if.sv` lines 59–67, 85 |
| Single-driver reset | Only `drv_cb` has `rst_n` as output; `tb_<dut>` explicitly forbidden from driving it | `<dut>_tb.sv` lines 12–13; `<dut>_tb_pkg.sv` lines 247–257 |
| Reset sequence | Assert low → hold `RESET_CYCLES` cycles → release → wait one edge | `<dut>_tb_pkg.sv` lines 247–257 |

---

# Phase 4: Simulation Termination & Watchdog

## 1. The Termination Problem

A testbench that runs forever is as broken as one that crashes too early.
The challenge is that the five active components — generator, driver, monitor,
scoreboard, and coverage — have different natural lifetimes: the generator is
finite, the driver and monitor are pin-paced, and the scoreboard blocks waiting
for responses that may never arrive if the DUT hangs. Without an explicit
termination policy, the simulation either exits before the last response is
checked, runs forever, or terminates at an arbitrary wall-clock timeout with
no diagnostic.

`<dut>_environment::run()` (`<dut>_tb_pkg.sv`, lines 522–545) solves this
with a three-layer strategy: background threads, a foreground synchronization
point, and two nested watchdogs.

---

## 2. `fork … join_none` — Background Threads

```systemverilog
fork
    drv.run();   // line 526
    mon.run();   // line 527
    scb.run();   // line 528
join_none
```

`join_none` spawns all three tasks as independent simulation threads and
returns immediately, without waiting for any of them to finish.
This is correct because:

- **`drv.run()`** loops forever consuming mailbox entries; it has no
  natural endpoint of its own.
- **`mon.run()`** loops forever waiting for `start` and `done` edges; same
  story.
- **`scb.run()`** contains a `forever` loop calling `get()` on `mon2scb_mbx`;
  it would block the caller if run in the foreground.

Running them in the background lets the environment use the foreground thread
to perform an orderly shutdown.

---

## 3. Generator as the Foreground Synchronization Point

```systemverilog
gen.run();   // line 532 — blocks until all transactions are put into gen2drv_mbx
```

`gen.run()` is called without `fork`. It runs in the foreground and returns
only after every transaction has been placed into `gen2drv_mbx`
(`<dut>_tb_pkg.sv`, lines 518–520): three directed corner-case transactions
followed by `gen.num_transactions` constrained-random ones.

When `gen.run()` returns, the environment knows the stimulus side is exhausted.
The driver, monitor, and scoreboard are still active in their background threads
processing the in-flight pipeline.

---

## 4. Drain Loop

After the generator finishes, there is an unknown number of transactions still
travelling through the DUT → monitor → scoreboard pipeline. The drain loop
waits for the scoreboard to account for all of them:

```systemverilog
// <dut>_tb_pkg.sv lines 523, 535–541
automatic int expected_total = gen.num_transactions + 3;
automatic int drain_cnt      = 0;

while (scb.total_checked < expected_total) begin
    @(posedge vif.clk);
    drain_cnt++;
    if (drain_cnt > WATCHDOG_LIMIT)
        $fatal(1, "[ENV] Drain timeout: checked %0d of %0d transactions.",
               scb.total_checked, expected_total);
end
```

**`expected_total`** is computed at the start of `run()` (line 523) and equals
`gen.num_transactions + 3`. The `+3` accounts for the fixed directed cases the
generator always produces before its random loop (`<dut>_tb_pkg.sv`,
lines 518–520).

The loop polls `scb.total_checked` once per clock cycle. When it reaches
`expected_total` the environment knows every transaction has been checked and
proceeds to print the final report.

---

## 5. Drain Watchdog (Environment Level)

The same loop that polls `scb.total_checked` also increments `drain_cnt` each
cycle. If that counter exceeds `WATCHDOG_LIMIT` before the scoreboard drains,
the loop issues `$fatal`. This protects against:

- A DUT that accepts `start` but never asserts `done`.
- A scoreboard `get()` that never unblocks because the monitor never fires.
- A downstream timing bug where the monitor misses the `done` edge entirely.

The diagnostic message prints how many transactions were checked versus how
many were expected, giving immediate triage information
(`<dut>_tb_pkg.sv`, lines 538–540).

**`WATCHDOG_LIMIT`** is defined once and shared by both watchdog layers:

```systemverilog
parameter int WATCHDOG_LIMIT = 50_000;   // <dut>_tb_pkg.sv line 26
```

There is no separate `DRAIN_WATCHDOG` parameter; the same limit governs both
the in-environment drain timeout and the global watchdog below.

---

## 6. Global Watchdog (Top-Level)

The environment-level drain loop can only fire if `env.run()` is making
progress (cycling through its `while` loop). A deeper deadlock — one where
`env.run()` itself never returns, for example because `gen.run()` blocks
forever on `gen2drv_mbx.put()` when no driver is consuming — would not be
caught by the drain watchdog.

`tb_<dut>` therefore maintains an independent watchdog in a parallel `initial`
block (`<dut>_tb.sv`, lines 34–39):

```systemverilog
initial begin : watchdog
    repeat (WATCHDOG_LIMIT) @(posedge clk);
    $fatal(1, "[WATCHDOG] Timed out after %0d cycles!", WATCHDOG_LIMIT);
end
```

This block runs entirely outside the class hierarchy. It counts clock edges
unconditionally and fires if `WATCHDOG_LIMIT` elapses before the main
`initial` block (which calls `env.run()`) terminates normally via `$finish`.
The two watchdogs are complementary:

| Watchdog | Catches | Lives in |
|---|---|---|
| Drain loop counter | Scoreboard doesn't drain; DUT never asserts `done` | `<dut>_environment::run()` |
| Global `initial` block | `env.run()` itself hangs; generator blocks; any top-level deadlock | `tb_<dut>` |

---

## 7. Final Report

Once the drain loop exits cleanly, `run()` prints a one-line summary
(`<dut>_tb_pkg.sv`, lines 543–544):

```systemverilog
$display("[ENV] Done.  Pass=%0d  Error=%0d  Warnings=%0d  Coverage=%.1f%%",
         scb.pass_cnt, scb.error_cnt, scb.warning_cnt, cov.get_coverage());
```

After this line `run()` returns, the `initial` block in `tb_<dut>` calls
`$finish`, and the global watchdog timer is cancelled by normal simulation
end.

---

## 8. Phase-4 Takeaways

- `fork … join_none` launches driver, monitor, and scoreboard as background
  threads so the foreground can perform an ordered shutdown.
- `gen.run()` in the foreground is the synchronization point: when it returns,
  stimulus production is complete.
- The drain loop polls `scb.total_checked` against `gen.num_transactions + 3`
  (the `+3` are the fixed directed corner cases) one cycle at a time.
- Both watchdogs share the single `WATCHDOG_LIMIT = 50_000` parameter; the
  drain watchdog catches a stuck pipeline, the global one catches a fully
  frozen simulation.
- The final `$display` consolidates pass/error/warning counts and functional
  coverage in one line, making CI log parsing straightforward.

---

# Phase 5: SVA Design Rationale

## 1. Assertion Placement and Sampling

The protocol assertions live inside `<dut>_if`, alongside the physical pins they check. This keeps
the properties close to the interface contract and lets them observe the same signals that the DUT
and testbench exchange. Each concurrent property is clocked on `posedge clk`, so its conditions are
evaluated from clock-sampled values rather than from ad hoc procedural polling. The Accellera SVA
tutorial demonstrates this style with clocked properties, bounded response windows, reset disabling,
and sampled-value checks (Accellera SVA tutorial, 2016, pp. 6, 14–16).

Assertions complement the procedural scoreboard. The scoreboard checks whether a completed result
matches the golden model; SVA checks temporal protocol rules such as reset behavior, response
deadlines, and input stability.

---

## 2. Core Protocol Assertions

The interface defines five named checks. Their purpose is to catch protocol violations at the pins
and report the failed rule directly.

**`AST_RESET`** — outputs are cleared during reset. While `rst_n` is low, `done`, `out_result`, and
`out_data` are required to be zero. Using `'0` sizes the zero value to the expression being compared:

```systemverilog
AST_RESET: assert property (
    @(posedge clk) !rst_n |->
        (done == '0 && out_result == '0 && out_data == '0)
);
```

**`AST_START_IN_RST`** — no request during reset. A transaction may not begin while reset is
asserted:

```systemverilog
AST_START_IN_RST: assert property (
    @(posedge clk) !rst_n |-> !start
);
```

**`AST_LATENCY`** — every accepted `start` receives a timely completion. The property allows
completion within the configured interval after a request. This is a bounded response requirement,
the same general assertion pattern used by the Accellera tutorial's request-to-acknowledge example
(pp. 6, 11). A representative form is:

```systemverilog
AST_LATENCY: assert property (
    @(posedge clk) disable iff (!rst_n)
    start |-> ##[1:MAX_LATENCY] done
);
```

If the interface uses a `start` pulse that is accepted on the sampled edge, the lower bound and
overlap behavior should match that protocol's exact acceptance convention. The chosen bound must also
agree with the DUT specification.

**`AST_KNOWN_RES`** — completion carries no unknown bits. Whenever `done` is asserted, the result
buses must be fully known, catching X/Z propagation that a two-state comparison can miss:

```systemverilog
AST_KNOWN_RES: assert property (
    @(posedge clk) done |-> !$isunknown({out_result, out_data})
);
```

**`AST_DATA_STABLE`** — request data remains stable in flight. Once a transaction has started,
`in_data` must not change until completion. The property uses `$stable` across sampled clock events;
the tutorial likewise uses `$stable` to check bus values across protocol phases (pp. 20–21).

```systemverilog
AST_DATA_STABLE: assert property (
    @(posedge clk) disable iff (!rst_n)
    in_transaction && !done |-> $stable(in_data)
);
```

The project's XSim environment required an explicit clock inference form for `$stable` in this
check. That simulator-specific workaround belongs in the actual property implementation; the
important contract is that stability is measured at the interface clock's sampling points.

---

## 3. Transaction Tracking and Parameterization

`in_transaction` records whether the interface is between an accepted `start` and its corresponding
`done`. The tracker is set when a request begins and cleared on completion, with reset clearing the
state. This gives assertions such as `AST_DATA_STABLE` a precise interval in which to enforce the
rule, rather than checking input stability continuously when no transaction is active.

`MAX_LATENCY` is an interface parameter with a default of 100 cycles. It makes the response
deadline visible and configurable for a DUT or configuration with a different permitted latency. The
bound should represent the documented protocol limit; setting it too high can allow a real stall to
escape detection, while setting it too low can flag valid behavior. Reset disabling and bounded
delays are standard SVA design considerations highlighted in the Accellera tutorial (pp. 14–16).

---

## 4. Phase-5 Takeaways

- Assertions are placed at the pin interface and sample on the clock, keeping checks aligned with
  the externally visible protocol.
- `AST_RESET` and `AST_START_IN_RST` constrain reset behavior; `AST_LATENCY` bounds response time;
  `AST_KNOWN_RES` rejects unknown outputs on completion; `AST_DATA_STABLE` protects request data
  while a transaction is active.
- `in_transaction` marks the start-to-done window, and `MAX_LATENCY` makes the completion deadline
  explicit and configurable.
- SVA complements the scoreboard: properties diagnose temporal protocol violations, while the
  scoreboard checks functional result correctness.

---

# Phase 6: Scoreboard & 4-State Comparison

## 1. Architecture

The scoreboard (`<dut>_scoreboard`) is a passive consumer: it never drives the
DUT, it only checks.  Transactions arrive through a typed mailbox
`mon2scb_mbx #(<dut>_transaction)` that is shared with the monitor
(`<dut>_tb_pkg.sv`, lines 419–421).

```
monitor → mon2scb_mbx → scoreboard
```

`run()` loops forever on a blocking `mon2scb_mbx.get(tr)` (line 457), so the
scoreboard processes exactly one transaction per monitor deposit, fully decoupled
from the driver and the DUT clock.

---

## 2. Golden Model — `predict_expected`

`predict_expected` (lines 437–445) computes reference outputs without touching
RTL logic:

```systemverilog
exp_result = result_t'($countones(tr.in_data));   // popcount via system function
exp_data   = ~tr.in_data;                         // bitwise inversion
```

The governing rule: **the golden model must not
copy RTL**.  Using `$countones` and `~` instead of re-implementing the DUT's
own datapath means that a bug in the RTL's popcount or inversion cannot cancel
itself out — the reference is semantically equivalent but structurally
independent.

---

## 3. 4-State Comparison: `!==` vs `!=`

The comparison at line 464 uses case inequality on both outputs:

```systemverilog
if ((tr.out_result !== exp_result) || (tr.out_data !== exp_data))
    error_cnt++;
```

SystemVerilog's 4-state logic means a DUT output can carry `X` (unknown) or `Z`
(high-impedance).  The table below shows why logical inequality (`!=`) is
insufficient:

| `out_result` | `exp_result` | `!=` result | `!==` result |
|---|---|---|---|
| `4'b1010` | `4'b1010` | 0 — equal | 0 — equal |
| `4'b1010` | `4'b1001` | 1 — mismatch | 1 — mismatch |
| `4'bXX10` | `4'b1010` | **X → false → silent PASS** | **1 → immediate FAIL** |

When `!=` evaluates to `X`, the `if` condition is treated as false and the
error branch is skipped entirely — a test with unknown propagation would pass
silently.  `!==` returns a 2-state `1` whenever any bit in either operand is
`X` or `Z`, making every unknown an immediate, visible failure.

The same `!==` guard appears at the driver (line 281) and monitor (line 393)
for `done`-signal wait loops, preventing those loops from hanging or silently
exiting when `done` is undriven.

---

## 4. Metrics and Drain Coordination

Four counters track verification health (lines 424–427):

| Counter | Role |
|---|---|
| `pass_cnt` | Transactions that matched the golden model |
| `error_cnt` | Mismatches or X/Z failures |
| `warning_cnt` | Reserved; never incremented in this design |
| `total_checked` | Every transaction the scoreboard processed |

`total_checked` is the synchronization signal between the scoreboard and the
environment's drain loop (lines 535–544).  After the generator finishes, the
environment polls:

```systemverilog
while (scb.total_checked < expected_total) @(posedge vif.clk);
```
where `expected_total = gen.num_transactions + 3` — the `+3` accounts for 
the three fixed directed corner-case transactions (`SCEN_CORNER_ZERO`, 
`SCEN_CORNER_MAX`, `SCEN_CORNER_ALTERNATE`) injected before the random 
sequence(see `<dut>_tb_pkg.sv`, lines 35–38).A `WATCHDOG_LIMIT` counter 
inside the loop triggers `$fatal` if the scoreboard stalls, preventing an 
infinite simulation hang.  The final `$display` at lines 543–544 reports 
pass, error, and warning counts alongside functional coverage percentage.

---

# Phase 7: Vivado XSim Caveats

This phase documents three simulator-specific pitfalls encountered when targeting
Vivado XSim.  Each caveat is paired with the root cause, the failing code, and
the confirmed fix applied across the project files.

---

## 1. Unsized Literals Inside Constraint Distribution Ranges

**Root cause.**  The SystemVerilog literal `'1` is *unsized*; its width is
inferred from context.  Vivado XSim is strict about type sizing inside
`dist { [...] }` range expressions and either emits a 32-bit width warning or
a syntax/elaboration error when it encounters `[1 : ('1 - 1)]`.

**Failing code** (`<dut>_tb_pkg.sv`, line 91):
```systemverilog
in_data dist {
    '0                      := 10,
    '1                      := 10,
    DATA_WIDTH'(16'hAAAA)   := 5,
    DATA_WIDTH'(16'h5555)   := 5,
    [1 : ('1 - 1)]          :/ 70   // XSim-unsafe: unsized literal in range
};
```

**Fix** — cast both endpoints to the target typedef width:
```systemverilog
    [data_t'(1) : data_t'('1) - 1'b1] :/ 70
```

The same fix is applied wherever a range bound appears with unsized literals,
including the coverage bin at line 328:
```systemverilog
bins normal_ranges = {[data_t'(1) : data_t'('1) - 1'b1]};
```

---

## 2. Explicit Clock Argument for `$stable` / `$past` in SVA

**Root cause.**  XSim sometimes fails to infer the sampling clock for
`$stable` and `$past` from the enclosing `property` or `always @(posedge clk)`
block, producing a compile-time clock-inference error.

**Failing code** (`<dut>_if.sv`, line 151-173 — pre-fix form):
```systemverilog
(start && !done) |=> $stable(in_data);         // implicit clock — XSim may reject
```

**Fix** — always pass the clock edge as an explicit argument
(`<dut>_if.sv`, lines 151–173):
```systemverilog
(start && !done) |=> $stable(in_data, @(posedge clk));
// Equivalent form using $past:
// in_data == $past(in_data, 1, @(posedge clk))
```

Apply the same explicit-clock pattern to every temporal system function used
inside SVA properties; XSim never complains when the argument is present.

---

## 3. `randc` on Enumerations — Three Intertwined Issues

### 3.1 Undefined Type `op_mode_e`

Using `randc op_mode_e op_mode;` without a prior `typedef` causes an
*Undefined type* compile error.

**Fix** — declare the typedef at the top of the package before the transaction
class (`<dut>_tb_pkg.sv`, lines 41–46):
```systemverilog
typedef enum logic [1:0] {
    OP_A = 2'b00,
    OP_B = 2'b01,
    OP_C = 2'b10
} op_mode_e;
```

Alternatively, replace the field with an already-declared enum such as
`scenario_e` and rename consistently throughout.

### 3.2 Blueprint Pattern — Preserving `randc` Cyclic History

**Root cause.**  Calling `tr = new()` inside a generator loop allocates a
*new object* on every iteration.  The SV randomization engine tracks cyclic
(`randc`) history per object instance; destroying the object resets that
history.  The result is that `op_mode_e` values can repeat consecutively,
defeating the purpose of `randc`.

**Fix** — keep one *blueprint* object alive across the generator's lifetime,
randomize it, and push a deep copy into the mailbox:

```systemverilog
// Outside the loop — allocate once
transaction_t blueprint_tr = new();

// Inside the generator loop
assert(blueprint_tr.randomize());       // randc history preserved
mailbox.put(blueprint_tr.copy());       // deep copy prevents handle-sharing
```

Never call `new()` inside the loop for a class that contains `randc` fields.

### 3.3 `randc` vs `rand` — Reminder

| Qualifier | Behavior | Typical use |
|-----------|----------|-------------|
| `rand`    | Uniform random, values can repeat | Data payloads, addresses |
| `randc`   | Cyclic: exhausts all values before repeating | Opcodes, modes, scenarios |

`randc` is well-suited to small enumeration types such as opcodes because it
guarantees every value is exercised before any value repeats — provided the
blueprint pattern above is in place.
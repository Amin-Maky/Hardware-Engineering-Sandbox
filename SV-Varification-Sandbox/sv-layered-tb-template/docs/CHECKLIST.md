# CHECKLIST.md — sv-layered-tb-template Adaptation Guide

A step-by-step checklist for adapting this template to a new DUT.
Work top-to-bottom; each section maps to one file or component.

---

## Step 1 — Global Parameters  (`<dut>_tb_pkg.sv` lines 18–26)

- [ ] Set `DATA_WIDTH` to match the DUT's input data bus width  
- [ ] Verify `RESULT_WIDTH` formula (`$clog2(DATA_WIDTH+1)`) matches the DUT output width, or redefine it manually  
- [ ] Set `PAYLOAD_LEN` to the desired number of transactions per test run  
- [ ] Set `CLK_PERIOD` (default `10ns` = 100 MHz)  
- [ ] Set `RESET_CYCLES` to the minimum cycles the DUT requires in reset  
- [ ] Set `NUM_RANDOM_RUNS` to the desired random iteration count  
- [ ] Set `WATCHDOG_LIMIT` (default `50_000` cycles); match it to the slowest expected operation  

---

## Step 2 — Typedefs  (`<dut>_tb_pkg.sv` lines 29–30)

- [ ] Confirm `data_t` and `result_t` widths reflect the updated `DATA_WIDTH` / `RESULT_WIDTH`  
- [ ] Add extra typedefs if the DUT has additional payload types  

---

## Step 3 — `op_mode_e` Enum  (`<dut>_tb_pkg.sv` lines 42–47)

- [ ] **If DUT has a mode/opcode input:** match `op_mode_e` bit-width and encoding values to actual RTL control pins  
- [ ] **If DUT has no mode input:** remove `op_mode_e`, the `randc op_mode` field in `<dut>_transaction`, the `cp_op_mode` coverpoint, the `cx_op_x_data` cross, and any `op_mode` drive logic in the driver  

---

## Step 4 — Interface Signals  (`<dut>_if.sv` lines 16–22)

- [ ] Replace placeholder signal names (`in_data`, `out_result`, `out_data`, `done`, `start`) with actual DUT port names  
- [ ] Add or remove signals to match the full DUT port list  
- [ ] Verify clocking block directions: **output in `drv_cb` = DUT input**; **input in `drv_cb` = DUT output** (TB perspective — `<dut>_if.sv` line 40 comment)  
- [ ] Keep `rst_n` driven exclusively through the interface; **never drive it from `tb_<dut>`** (single-driver rule)  

---

## Step 5 — Clocking Blocks & Modports  (`<dut>_if.sv` lines 30–85)

- [ ] Confirm `drv_cb` lists all TB-driven signals as `output` and all TB-sampled signals as `input`  
- [ ] Confirm `mon_cb` lists all signals as `input` (passive, read-only)  
- [ ] Keep skew defaults: `default input #1step output #1ns`  

---

## Step 6 — Assertions / SVA  (`<dut>_if.sv` lines 109–173)

- [ ] Update `AST_RESET` to list all DUT outputs that must be zero/inactive during reset  
- [ ] Set `MAX_LATENCY` to the protocol's documented maximum response cycles (too high = misses stalls; too low = false failures)  
- [ ] Choose the correct `AST_LATENCY` variant:  
  - Single-cycle DUT → `start |=> done;`  
  - Multi-cycle DUT → `start |-> ##[1:MAX_LATENCY] done;` with `disable iff (!rst_n)`  
- [ ] Choose the correct `AST_DATA_STABLE` variant:  
  - Single-cycle → `$stable(in_data, @(posedge clk))` (XSim requires explicit clock argument)  
  - Multi-cycle → `in_transaction |=> $stable(in_data, @(posedge clk))`  
- [ ] Keep `'0` (not `0`) for multi-bit zero comparisons in assertions — works with parameterized widths  

---

## Step 7 — Transaction Class  (`<dut>_tb_pkg.sv` lines 56–133)

- [ ] Update `rand` fields to match DUT inputs (`in_data`, `op_mode` if applicable)  
- [ ] Keep all observed/captured output fields as **non-`rand`** (`out_result`, `out_data`, `done`)  
- [ ] Update `c_data_corners` constraint to include corner cases meaningful to this DUT  
- [ ] Update `c_timing` `start_delay` distribution if the DUT has specific back-to-back or throttle requirements  
- [ ] **Never** remove or simplify `copy()` — deep copy is required; re-randomizing the same handle overwrites mailbox entries (`<dut>_tb_pkg.sv` lines 112–115)  
- [ ] Update `display()` to print any new fields  

---

## Step 8 — Generator  (`<dut>_tb_pkg.sv` lines 155–218)

- [ ] Update `send_Corner_or_Rand()` directed scenarios: replace or extend `SCEN_CORNER_ZERO`, `SCEN_CORNER_MAX`, `SCEN_CORNER_ALTERNATE` to match DUT-relevant corners  
- [ ] Adjust `num_transactions` default if more random runs are needed  
- [ ] Always call `blueprint_tr.copy()` before putting into the mailbox — never put the blueprint handle itself  

---

## Step 9 — Driver  (`<dut>_tb_pkg.sv` lines 228–300)

- [ ] Update `reset_dut()` to assert all DUT inputs to their safe/idle state during reset  
- [ ] Confirm `RESET_CYCLES` in `reset_dut()` is sufficient for the DUT's reset requirement  
- [ ] Drive `op_mode` in `drive_transaction()` if the DUT has a mode pin; otherwise remove that assignment  
- [ ] If the DUT requires inputs held valid for more than one cycle, extend the drive phase in `drive_transaction()`  
- [ ] Keep the `while (vif.drv_cb.done !== 1'b1)` poll using **4-state** `!==`  

---

## Step 10 — Monitor  (`<dut>_tb_pkg.sv` lines 363–413)

- [ ] Update the trigger condition in `run()` if the DUT uses a different start/valid handshake  
- [ ] Update the done-poll condition to match the DUT's completion signal  
- [ ] Capture `op_mode` at input-sample time only if the DUT has a mode pin  
- [ ] Always put `tr.copy()` into `mon2scb_mbx` — never the original handle (line 408)  

---

## Step 11 — Scoreboard / Golden Model  (`<dut>_tb_pkg.sv` lines 419–477)

- [ ] **Replace the body of `predict_expected()`** with the DUT's correct mathematical formula  
  _(Default placeholder: `exp_result = $countones(in_data)`, `exp_data = ~in_data` — lines 443–444)_  
- [ ] Keep the golden model independent from the RTL datapath — do **not** copy RTL code as the reference  
- [ ] Keep all comparisons as **4-state `!==`** — this is CRITICAL to catch X/Z propagation bugs (line 463)  
- [ ] Add `warning_cnt` increments for any near-miss or don't-care conditions specific to this DUT  

---

## Step 12 — Coverage  (`<dut>_tb_pkg.sv` lines 310–355)

- [ ] Update `cp_in_data` bins to reflect DUT-meaningful values and ranges  
- [ ] Update `cp_op_mode` bins to reflect the actual `op_mode_e` values, or remove if mode was removed  
- [ ] Remove or update `cx_op_x_data` cross coverage if `op_mode` was removed  
- [ ] Add any DUT-specific coverpoints (e.g., back-to-back transactions, pipeline fill, boundary conditions)  
- [ ] Keep `option.per_instance = 1` on the covergroup  

---

## Step 13 — Environment  (`<dut>_tb_pkg.sv` lines 483–547)

- [ ] Update `expected_total` if the number of directed corner scenarios changes from the default 3  
  _(Default: `expected_total = gen.num_transactions + 3`)_  
- [ ] Keep `fork drv.run(); mon.run(); scb.run(); join_none` — these must run as background threads  
- [ ] Keep `gen.run()` in the **foreground** as the synchronization point  
- [ ] Keep the drain watchdog (`drain_cnt > WATCHDOG_LIMIT`) — it catches a stalled pipeline  

---

## Step 14 — Top-Level Module  (`<dut>_tb.sv` lines 1–50)

- [ ] Replace `<dut>` throughout with the actual DUT module name  
- [ ] Update the DUT instantiation port map with the actual signal names (line 23 comment)  
- [ ] Keep clock generation in `tb_<dut>` and `rst_n` only inside the interface  
- [ ] Keep the global watchdog `initial begin : watchdog` block  
- [ ] Do **not** add UVM/`config_db`/`run_test()` — this template uses direct object construction  

---

## Step 15 — File & Directory Naming

- [ ] Rename all files from `<dut>_*.sv` / `tb_<dut>.sv` to use the actual DUT name  
- [ ] Update `timescale`, package imports, and module names consistently  
- [ ] Update `Directory.txt` / `README.md` to reflect the new DUT name and directory layout  

---

## Invariants — Never Change These

| Rule | Location |
|------|----------|
| `rst_n` driven only from driver/interface, never from `tb_<dut>` | `<dut>_tb.sv` line 13, `<dut>_if.sv` |
| All scoreboard comparisons use `!==` (4-state), never `!=` | `<dut>_tb_pkg.sv` line 463 |
| Generator and monitor always send `.copy()` into mailboxes | `<dut>_tb_pkg.sv` lines 112–115, 408 |
| Observed output fields must NOT be declared `rand` | `<dut>_tb_pkg.sv` line 70 |
| XSim: pass explicit clock to `$stable`/`$past` | `<dut>_if.sv` SVA comments |
| `'0` (not `'b0` / `0`) for parameterized-width zero in SVA | `<dut>_if.sv` line 108 comment |
| `WATCHDOG_LIMIT` shared by both watchdogs (global + drain) | `<dut>_tb_pkg.sv` line 18, `<dut>_tb.sv` lines 36–39 |

---

## XSim-Specific Quick Fixes  (`<dut>_tb_pkg.sv` lines 136–141)

- [ ] If Vivado reports a constraint syntax error, replace `[1 : '1 - 1] :/ 70` style ranges with:  
  `[data_t'(1) : data_t'('1) - 1'b1] :/ 70`  
- [ ] Always pass explicit clock expression to `$stable` and `$past` in SVAs  
- [ ] Avoid `inside` constraints with arithmetic on packed types — cast explicitly

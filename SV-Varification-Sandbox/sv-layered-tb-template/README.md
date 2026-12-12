# sv-layered-tb-template

A reusable SystemVerilog layered testbench template based on a
Transaction → Generator → Driver / Monitor → Scoreboard → Coverage → Environment
architecture. Designed to be adapted to any new DUT with minimal friction.

---

## Documentation

| Document | Purpose |
|---|---|
| [`docs/DESIGN_NOTES.md`](docs/DESIGN_NOTES.md) | Architecture rationale, component roles, interface/clocking-block conventions, and design decisions |
| [`docs/CHECKLIST.md`](docs/CHECKLIST.md) | Step-by-step guide for adapting this template to a new DUT |

Start with **DESIGN_NOTES.md** to understand the architecture, then follow **CHECKLIST.md** when porting to a new project.

---

## Repository Structure

```text
sv-layered-tb-template/
├── README.md               ← You are here
├── docs/
│   ├── DESIGN_NOTES.md     ← Architecture & design rationale
│   └── CHECKLIST.md        ← Adaptation guide
├── rtl/
│   └── <dut>.sv            ← Place your DUT RTL here
└── tb/
    ├── <dut>_tb_pkg.sv     ← Package: transaction, generator, driver,
    │                          monitor, scoreboard, coverage (Steps 1, 4–7)
    ├── <dut>_if.sv         ← Interface: modports & clocking blocks (Steps 2–3)
    └── tb_<dut>.sv         ← Top-level testbench: clock gen, reset,
                               environment instantiation (Step 7)
```

> Replace every `<dut>` token with your actual DUT name when adapting the template.

---

## Quick Start

1. Drop your RTL into `rtl/`.
2. Work through [`docs/CHECKLIST.md`](docs/CHECKLIST.md) top to bottom.
3. Refer to [`docs/DESIGN_NOTES.md`](docs/DESIGN_NOTES.md) for any architectural questions along the way.

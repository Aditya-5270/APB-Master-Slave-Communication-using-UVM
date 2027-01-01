# APB Master-Slave Verification using UVM

A complete SystemVerilog/UVM verification environment for an **AMBA APB (Advanced Peripheral Bus) Slave** supporting both single-slave and dual-bank (`TWO_SLAVE`) modes. The testbench includes constrained-random stimulus generation, a self-checking scoreboard with a reference memory model, protocol assertions (SVA), and functional coverage..

---
## UVM Architecture
<img width="1874" height="2112" alt="uvm_architecture (2)" src="https://github.com/user-attachments/assets/28bbaa70-ecf4-41e0-99da-052767a970c7" />

## Project Architecture

The verification environment follows the standard layered UVM architecture:

```text
apb_tb_top
├── apb_interface (pclk, presetn, clocking blocks & modports)
├── apb_slave (DUT: 3-bit address/data, single or dual-bank)
├── apb_assert_checker (bound SVA protocol checks A1–A6)
├── apb_cov_collector (bound functional coverage collector)
└── apb_test (apb_base_test & derived tests)
    ├── apb_sequence (generates apb_sequence_item transactions)
    └── apb_env
        ├── apb_agent
        │   ├── apb_sequencer
        │   ├── apb_driver
        │   └── apb_monitor
        └── apb_scoreboard (reference memory & pass/fail tracker)
```

---

## Repository Structure

| File | Description |
| :--- | :--- |
| `apb_top.svh` | Compilation file listing all SystemVerilog/UVM files in dependency order. |
| `apb_tb_top.sv` | Top-level testbench module: clock/reset generation, interface, DUT instantiation, `uvm_config_db` setup, and runtime test selection. |
| `apb_interface.sv` | APB interface with `driver_cb` and `monitor_cb` clocking blocks (`#1` skew) and modports. |
| `apb_dut.sv` | Parameterized APB slave DUT (`addr_width = 3`, `data_width = 3`). Supports single-bank mode (default) and dual-bank mode (`` `ifdef TWO_SLAVE ``). |
| `apb_sequence_item.sv` | Transaction class defining APB signals, randomization fields, constraints, and UVM field macros. |
| `apb_sequence.sv` | Sequence generating APB transactions across 4 modes (`WR_RD`, `WRITE_ONLY`, `READ_ONLY`, `MIXED`). |
| `apb_sequencer.sv` | UVM sequencer coordinating transactions between `apb_sequence` and `apb_driver`. |
| `apb_driver.sv` | Drives APB protocol phases (`SETUP` → `ACCESS` → wait for `pready` → `IDLE`) via `driver_cb`. |
| `apb_monitor.sv` | Passively samples completed transfers (`pselx && penable && pready`), records coverage, and broadcasts transactions via `mon_port`. |
| `apb_agent.sv` | Encapsulates `apb_sequencer`, `apb_driver`, and `apb_monitor` and connects TLM ports. |
| `apb_scoreboard.sv` | Self-checking reference memory (`exp_mem[0:7]`) comparing read data against expected writes and printing a final summary. |
| `apb_env.sv` | Top-level UVM environment connecting `apb_monitor.mon_port` to `apb_scoreboard.scb_port`. |
| `apb_test.sv` | `apb_base_test` and four derived test classes (`apb_write_read_test`, `apb_write_only_test`, `apb_read_only_test`, `apb_mixed_test`). |
| `apb_assert_checker.sv` | Bindable SystemVerilog Assertions module verifying APB protocol rules (`A1`–`A6`). |
| `apb_cov_collector.sv` | Bindable functional coverage module sampling R/W, address, wait states, error responses, and crosses. |
| `apb_bind_all.sv` | Binds `apb_assert_checker` and `apb_cov_collector` into `apb_tb_top`. |

---

## Features & Verification Components

### 1. Available Test Modes
All derived tests inherit from `apb_base_test` and select a sequence mode at runtime:
* **`apb_write_read_test`** (default): Alternating write and read transactions (`WR_RD`).
* **`apb_write_only_test`**: Write-only transactions (`+WRITE_ONLY`).
* **`apb_read_only_test`**: Read-only transactions (`+READ_ONLY`).
* **`apb_mixed_test`**: Randomized mix of read and write transactions (`+MIXED`).

### 2. Protocol Assertions (SVA)
Bound via `apb_assert_checker.sv`:
* **`A1_ENABLE_WITH_PSEL`**: `PENABLE` must only be asserted when `PSEL` is high.
* **`A2_SETUP_TO_ENABLE`**: `SETUP` (`PSEL=1, PENABLE=0`) must transition to `ENABLE` (`PSEL=1, PENABLE=1`) on the next cycle.
* **`A3_STABLE_ADDR_CTRL_WAIT`**: `PADDR` and `PWRITE` must remain stable during wait states.
* **`A4_STABLE_WDATA_WAIT`**: `PWDATA` must remain stable during write wait states.
* **`A5_COMPLETE_DROP_PEN`**: `PENABLE` must deassert on the cycle following transfer completion.
* **`A6_PSEL_STAYS_HIGH`**: `PSEL` must remain high during `ENABLE` until `PREADY` is asserted.

### 3. Functional Coverage
Collected in both `apb_monitor.sv` and `apb_cov_collector.sv`:
* Read/Write operations (`cp_rw`)
* All address bins (`cp_addr`: `[0:7]`)
* Write and read data bins (`cp_wdata`, `cp_rdata`: `[0:7]`)
* Wait-state bins (`0`, `1`, `2`, `3+`)
* Slave error response (`cp_err`: `ok`, `err`)
* Cross coverage: `cross_rw_addr`, `cross_rw_wait`, `cross_rw_err`

---
<img width="2688" height="1512" alt="project detailde architecture" src="https://github.com/user-attachments/assets/5b81ae35-e9f2-4dcd-8a87-ba55b3ed63c0" />
## How to Run (QuestaSim / ModelSim)

### 1. Compile
```bash
vlog -sv apb_top.svh
```
*(To compile with the dual-bank slave enabled, add `+define+TWO_SLAVE`.)*

### 2. Simulate
Run the default write-read test:
```bash
vsim -c apb_tb_top -do "run -all; quit"
```

Run a specific test mode using plusargs:
```bash
# Write-only test
vsim -c apb_tb_top +WRITE_ONLY -do "run -all; quit"

# Read-only test
vsim -c apb_tb_top +READ_ONLY -do "run -all; quit"

# Mixed read/write test
vsim -c apb_tb_top +MIXED -do "run -all; quit"
```

To open the GUI instead of running in batch mode, omit `-c` and `-do "run -all; quit"`:
```bash
vsim apb_tb_top +WRITE_ONLY
```

---

## Known Notes & Future Improvements
* **Reset Value Alignment**: In `apb_dut.sv` (single-slave mode), `mem[i]` initializes to `8'h0F` (truncated to `3'b111` = `7`), while `apb_scoreboard.sv` initializes `exp_mem[i]` to `0`. Change `apb_dut.sv` line 80 to `mem[i] <= '0;` before running `READ_ONLY` regressions.
* **Constraint Ranges**: `apb_sequence_item.sv` currently constrains `paddr inside {[2:6]}` and `pwdata inside {[0:4]}`. Widening these to `[0:7]` enables full address and data coverage.
* **Wait-State & Error Injection**: `pready` and `pslave_error` are currently tied to `1'b1` and `1'b0` in `apb_dut.sv`; adding wait states and error responses will exercise assertions `A3`, `A4`, `A6` and the remaining coverage bins.

---

## Author
**Aditya Samaj**  
B.E. in Electronics and Communication Engineering  
Aspiring VLSI Design & Verification Engineer

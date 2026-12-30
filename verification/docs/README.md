# Verification of the HyperRAM controller

## Run it

| Command | What runs |
|---|---|
| `make verify` | `verification/env/run_dev_tests.py` (all tests of the list in that file) and `run_param_check.py` (legal and illegal parameters); Icarus Verilog |
| `make cov` | Coverage bench in four configurations; Verilator and g++; `cov_report.py` prints the result per module |
| `make syn`, `make lint`, `make rule` | Structure check, lint, rule check |

`run_dev_tests.py --rtl DIR --before` runs the same tests on an older copy of the RTL and expects the failures of the bug list, which shows that the tests find the bugs. Results: [regression_2026-12-29.md](regression_2026-12-29.md); older: [regression_2026-12-26.md](regression_2026-12-26.md).

## Parts

| File | Content |
|---|---|
| `models/m_vlsit_hr_dev_model.sv` | x8 and x16 HyperRAM device, written from the datasheets and not from the RTL (address unit, register byte order, wrap groups, refresh collision, tDSV) |
| `tests/m_vlsit_tb_hyperram_dev.sv`, `_tests.svh` | Bench with a byte-accurate reference memory, response checks and pin checkers for `t_csm`, `t_cshi`, `t_rwr` and one CS# at a time; the test sequences |
| `tests/m_vlsit_tb_hyperram_cov.sv` | Coverage bench: register walk, interrupts, commands, timeouts, resets, random traffic |

The older models and the smoke test were removed on 2026-12-26. They repeated the address and register format of the RTL, so they could not show its errors (BUG-021); they are in the git history.

## Test plan IDs (Section 15 of the specification)

"Part" means that the listed runs check only a part of the planned scenario; the last column says what is missing.

| Test ID | Runs | State | Not covered |
|---|---|---|---|
| TEST-FUNC-001 | `rand`, `basic` in 8 configurations | Done | |
| TEST-FUNC-002 | `idle`, `rand +POST=1`, `wrlost` | Done | |
| TEST-FUNC-003 | `rand`, `arb`, `arbw` | Done | |
| TEST-FUNC-004 | `perf`, `cmdmrg`, `rand +CSM=60` | Part | Count of CA phases is printed and not compared |
| TEST-IF-001 | `run_param_check.py` | Part | No AXI protocol checker |
| TEST-IF-002 | `rand`, `errcnt`, `abort`, coverage bench (error cases) | Part | No simulation protocol checker; formal: stable responses proven, order and limits not all proven; ID checks are in the coverage bench only |
| TEST-IF-003 | `wrap`, `wrwrap`, `oddwr`, `rand` | Done | |
| TEST-CSR-001 | Coverage bench (`csr_access`, `csr_walk`) | Part | No APB protocol checker |
| TEST-CSR-002 | `ckctr`, `csmin`, pin checkers | Part | Maximum values and the start-up waits are not measured at the pins |
| TEST-CSR-003 | Coverage bench (`irq`, 11 events) | Done | |
| TEST-CSR-004 | `refen`, `stopen`, `csbad` | Part | Formal: 4 of 6 checks proven |
| TEST-CSR-005 | Coverage bench (`csr_access`) | Part | A few unmapped addresses, not every one |
| TEST-CSR-006 | None | Missing | Values of the columns of Section 10.6 |
| TEST-CSR-007 | Coverage bench (`csr_walk`) reads the reset values | Part | Start-up with `en` only |
| TEST-CSR-008 | Coverage bench (timeouts) | Part | Two timeouts in a row |
| TEST-MEM-001, TEST-MEM-002 | All x8 and all x16 runs | Part | One generic device model for each width; no vendor model, no hardware |
| TEST-MEM-003 | `csmin`, `csbad`, `wrap +CSM=`, pin checkers in every run | Part | Formal check of the CS# LOW limit is inconclusive |
| TEST-MEM-004 | Pin checkers in every run | Part | Only the default values of `t_cshi` and `t_rwr` |
| TEST-MEM-005 | `refen`, `csbad`, `stopen` | Part | Illegal `init_lat`, `ck_div`, `t_tmo` and wait fields |
| TEST-MEM-006 | `basic`, `rand +LAT=`, `rand +FIX=0`, coverage bench (3 and 8 CK) | Done | |
| TEST-MEM-007 | Every run in both widths | Part | Drive conflicts are checked in simulation only |
| TEST-MEM-008 | `ckctr` with `ck_div` 2, 4, 6, 8 | Part | CK# modes, glitch check |
| TEST-MEM-009 | `ckctr` | Part | `ck_phase` = 1 |
| TEST-MEM-010 | `capovr`, every read | Part | Sweep of the delay taps and of the skew |
| TEST-MEM-011 | `latersv`, `rand +FIX=0 +COL=2` | Done | |
| TEST-MEM-012 | `rand` with two chip selects, `resume` | Part | Different timing values for the two devices |
| TEST-MEM-013 | `cmdmrg`, `stop`, `resume`, coverage bench (`cmd_port`) | Done | |
| TEST-MEM-014, TEST-MEM-015 | Coverage bench (`id mismatch`, `cmd_port_more`) | Done | |
| TEST-MEM-016 | `ftmo`, `abort`, `wrlost`, coverage bench | Part | Stop in the middle of a burst, `t_tmo` = 0 |
| TEST-MEM-017 | `ftmo`, `resume`, coverage bench (hold, re-initialization) | Done | |
| TEST-CLK-001, TEST-CLK-002 | `make syn` structure lists, `idasync` | Part | No sign-off CDC tool, no timing analysis |
| TEST-CLK-003 | `rand` and `idasync` with the asynchronous AXI clock | Part | One clock ratio |
| TEST-RST-001 | `run_param_check.py`, every run | Done | |
| TEST-RST-002 | `idle`, `idapb`, `idasync` | Done | |
| TEST-RST-003 | None | Missing | Reset sequencing assertions |
| TEST-RST-004 | `basic`, `refen` | Part | Length of the waits at the pins |
| TEST-RST-005, TEST-RST-006 | Coverage bench (`power and reset`) | Part | APB reset during memory traffic |
| TEST-PWR-001 | Coverage bench (`power and reset`) | Part | Loss with accepted traffic |
| TEST-PERF-001, TEST-PERF-002 | `perf`, `arlat` | Done | |

The run `scan` has no ID in the test plan: it checks which edge of `i_clk_cap` writes the capture ring with `i_scan_mode` = 1 and 0 (DEC-067). `make syn` checks the same on the netlist. Scan insertion and ATPG were not run.

Formal results: [hyperram_formal_report.md](../formal/hyperram_formal_report.md) (26 of 56 checks proven, none fail, 30 inconclusive). There is no functional coverage model (COV-001 to COV-003). SVA-002, SVA-003 and SVA-004 exist as simulation checkers in the bench; SVA-001, SVA-005 and SVA-006 have formal checks, but no simulation checker.

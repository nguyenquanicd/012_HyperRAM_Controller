# Formal report: HyperRAM controller, first proof run and reruns after the corrections

| Item | Value |
|---|---|
| Date | 2026-12-28 to 2026-12-30 |
| Plan | [hyperram_formal_test_plan.md](hyperram_formal_test_plan.md), approved on 2026-12-28; corrections approved on 2026-12-29 and 2026-12-30 |
| RTL | commit `5455d7f` (BUG-031 and BUG-032 corrected). First run: commit `31e6428` |
| Specification | 0.8 |
| Tool | OSS CAD Suite: SBY 0.72, Yosys 0.72+51 with slang, `abc pdr`, `smtbmc yices`, `btor btormc` |
| Limits | 30 minutes per proof, at most four jobs at once |

## 1. Summary

**The formal verification is not complete.** 26 of 56 checks are proven without a depth limit, 0 fail and 30 have no conclusive result. 30 of 30 situations are reached.

| Result | Checks | Meaning |
|---|---|---|
| PROVEN | 26 | Holds for every length of operation in the named configurations |
| FAILED | 0 | The first run had five: two RTL errors (BUG-031, BUG-032) and one error of a check (BUG-034), all corrected |
| INCONCLUSIVE | 30 | No failure found, but not proven; not a pass |

- The five checks of the capture ring are now proven, under the assumption AM-9.
- The four AXI checks that failed at steps 6 to 9 have no failure to step 13 any more, but their full proofs hit the 30-minute limit. The corrections are also shown by simulation tests that fail before and pass after.
- The checks of the CS# timing and of complete data transfers are mostly inconclusive. This report does not prove that they are correct.

**What was run again.** The AXI interface, the capture ring, the top level, the corrected CS# check and the corrected situation C-A1. The other controller checks and the busy check keep the result of the first run: their RTL and the text of these checks did not change.

## 2. Results per property

"Proof depth" is the depth in which the proof engine found no failure before it reached its time limit; "-" means proven, or no such proof on the current RTL.

| Plan | Property | Requirement | Status | Detail | Proof depth |
|---|---|---|---|---|---|
| F-A1 | `as_a1_cs_low_max` | REQ-MEM-003 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 52 |
| F-A2 | `as_a2_cs0_gap` | REQ-MEM-004 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 33 |
| F-A2 | `as_a2_cs1_gap` | REQ-MEM-004 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 49 |
| F-A3 | `as_a3_cs_onehot` | REQ-MEM-012 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-A4 | `as_a4_oe_idle` | REQ-MEM-007 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-A4 | `as_a4_dq_read` | REQ-MEM-007 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 35 |
| F-A4 | `as_a4_rwds_owner` | REQ-MEM-007 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 61 |
| F-A5 | `as_a5_ck_in_cs` | REQ-MEM-008 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 63 |
| F-A5 | `as_a5_ck_n` | REQ-MEM-008 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-A6 | `as_a6_rd_take` | DEC-044 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-A6 | `as_a6_wr_take` | DEC-044 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-A6 | `as_a6_rd_units` | DEC-044 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 111 |
| F-A6 | `as_a6_wr_units` | DEC-044 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 85 |
| F-A6 | `as_a6_done_cnt` | DEC-044 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 33 |
| F-A6 | `as_a6_done_cs_high` | DEC-044 | INCONCLUSIVE | corrected check (BUG-035): no failure to step 172 of 260 with short timings; one fixed timing set on a copy to step 198 | 83 |
| F-A6 | `as_a6_abort_noacc` | DEC-044 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-D1 | `as_d1_accept` | REQ-CSR-004 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-D2 | `as_d2_rst_disabled` | REQ-RST-004 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-D2 | `as_d2_rst_no_power` | REQ-RST-004 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-D2 | `as_d2_cs_in_reset` | REQ-RST-004 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 28 |
| F-D3 | `as_d3_start` | REQ-CSR-004 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 20 |
| F-D3 | `as_d3_cfg_valid` | REQ-CSR-004 | PROVEN | abc pdr; CTRL-X8, X16, DIV4, PWR and CFG | - |
| F-D4 | `as_d4_idle` | REQ-RST-002 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198 | 66 |
| F-B1 | `as_b1_r_stable` | REQ-IF-001 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B1 | `as_b1_b_stable` | REQ-IF-001 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B2 | `as_b2_r_open` | REQ-IF-001 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B5 | `as_b5_r_last` | REQ-FUNC-003 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B3 | `as_b3_b_open` | REQ-IF-001 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B3 | `as_b3_b_after_w` | REQ-IF-001 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B3 | `as_b3_w_after_aw` | REQ-IF-001 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B4 | `as_b4_rd_max` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B4 | `as_b4_wr_max` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80; failed before the correction at step 9; BUG-031; FE-32 and FE-64 | 16 |
| F-B4 | `as_b4_rd_sts` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B4 | `as_b4_wr_sts` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80; failed before the correction at step 8; BUG-031; FE-32 and FE-64 | 16 |
| F-B6 | `as_b6_rd_stable` | DEC-062 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B6 | `as_b6_wr_stable` | DEC-062 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B6 | `as_b6_rd_shape` | DEC-062 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B6 | `as_b6_wr_shape` | DEC-062 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B6 | `as_b6_idle` | DEC-062 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B7 | `as_b7_r_resp` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80; failed before the correction at step 6; BUG-032; FE-32 and FE-64 | 10 |
| F-B7 | `as_b7_b_resp` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80; failed before the correction at step 8; BUG-032; FE-32 and FE-64 | 11 |
| F-B7 | `as_b7_r_ok` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B7 | `as_b7_b_ok` | REQ-IF-002 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B7 | `as_b7_rd_noseg` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B7 | `as_b7_wr_noseg` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B8 | `as_b8_done` | REQ-FUNC-002 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-B8 | `as_b8_units` | REQ-FUNC-002 | INCONCLUSIVE | no failure to step 13 of 80 | - |
| F-D1 | `as_d1_ready` | REQ-CSR-004 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-D1 | `as_d1_wready` | REQ-CSR-004 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-C1 | `as_c1_gray` | CDC-003 | PROVEN | abc pdr; RING; with the assumption AM-9 | - |
| F-C2 | `as_c2_written` | CDC-003 | PROVEN | abc pdr; RING; with the assumption AM-9 | - |
| F-C2 | `as_c2_index` | CDC-003 | PROVEN | abc pdr; RING; with the assumption AM-9 | - |
| F-C3 | `as_c3_data` | CDC-003 | PROVEN | abc pdr; RING; with the assumption AM-9 | - |
| F-C4 | `as_c4_overrun` | ERR-009 | PROVEN | abc pdr; RING; with the assumption AM-9 | - |
| F-C5 | `as_c5_busy` | CDC-005 | PROVEN | abc pdr; BUSY | - |
| F-D1 | `as_d1_pins` | REQ-CSR-004 | INCONCLUSIVE | no failure to step 62 of 80; proof hit the limit in the first run | - |

| Plan | Situation | Status |
|---|---|---|
| F-A1 | `c_a1_cs_low_max` | COVERED |
| F-A2 | `c_a2_cs0_gap` | COVERED |
| F-A2 | `c_a2_cs1_gap` | COVERED |
| F-A3 | `c_a3_both_cs` | COVERED |
| F-A4 | `c_a4_read_data` | COVERED |
| F-A4 | `c_a4_write_rwds` | COVERED |
| F-A5 | `c_a5_ck_stops` | COVERED |
| F-A6 | `c_a6_segments` | COVERED |
| F-A6 | `c_a6_tag` | COVERED |
| F-D1 | `c_d1_accept` | COVERED |
| F-D2 | `c_d2_reset` | COVERED |
| F-D3 | `c_d3_refused` | COVERED |
| F-D4 | `c_d4_idle` | COVERED |
| F-B1 | `c_b1_r_stall` | COVERED |
| F-B1 | `c_b1_b_stall` | COVERED |
| F-B2 | `c_b2_four_beats` | COVERED |
| F-B3 | `c_b3_w_first` | COVERED |
| F-B3 | `c_b3_w_later` | COVERED |
| F-B4 | `c_b4_four` | COVERED |
| F-B5 | `c_b5_ids` | COVERED |
| F-B6 | `c_b6_split` | COVERED |
| F-B7 | `c_b7_errors` | COVERED |
| F-B8 | `c_b8_two_seg` | COVERED |
| F-D1 | `c_d1_first` | COVERED |
| F-C1 | `c_c1_wrap` | COVERED |
| F-C2 | `c_c2_read` | COVERED |
| F-C3 | `c_c3_tag` | COVERED |
| F-C4 | `c_c4_overrun` | COVERED |
| F-C5 | `c_c5_busy` | COVERED |
| F-D1 | `c_d1_pins` | COVERED |

## 3. Verdict per requirement

| Requirement | Checks | Verdict |
|---|---|---|
| REQ-MEM-003 | 1 INCONCLUSIVE | INCONCLUSIVE |
| REQ-MEM-004 | 2 INCONCLUSIVE | INCONCLUSIVE |
| REQ-MEM-012 | 1 PROVEN | PROVEN |
| REQ-MEM-007 | 1 PROVEN, 2 INCONCLUSIVE | INCONCLUSIVE |
| REQ-MEM-008 | 1 INCONCLUSIVE, 1 PROVEN | INCONCLUSIVE |
| DEC-044 | 3 PROVEN, 4 INCONCLUSIVE | INCONCLUSIVE |
| REQ-CSR-004 | 4 PROVEN, 2 INCONCLUSIVE | INCONCLUSIVE |
| REQ-RST-004 | 2 PROVEN, 1 INCONCLUSIVE | INCONCLUSIVE |
| REQ-RST-002 | 1 INCONCLUSIVE | INCONCLUSIVE |
| REQ-IF-001 | 2 PROVEN, 4 INCONCLUSIVE | INCONCLUSIVE |
| REQ-FUNC-003 | 1 INCONCLUSIVE | INCONCLUSIVE |
| REQ-IF-002 | 4 PROVEN, 6 INCONCLUSIVE | INCONCLUSIVE |
| DEC-062 | 2 PROVEN, 3 INCONCLUSIVE | INCONCLUSIVE |
| REQ-FUNC-002 | 2 INCONCLUSIVE | INCONCLUSIVE |
| CDC-003 | 4 PROVEN | PROVEN |
| ERR-009 | 1 PROVEN | PROVEN |
| CDC-005 | 1 PROVEN | PROVEN |

The ring verdicts (CDC-003, ERR-009) hold under the assumption AM-9.
A requirement without a formal check is listed in Section 7.5 of the plan.

## 4. Compliance with the standards

| Standard and clause | Checks | Result |
|---|---|---|
| AXI4 A3.2: VALID and payload stay stable | F-B1 | PROVEN for R and B |
| AXI4 A3.3: a response follows its request | F-B2, F-B3 | INCONCLUSIVE |
| AXI4 A3.4: beat count and RLAST | F-B5 | INCONCLUSIVE |
| AXI4 A5: order of responses with one ID | F-B2, F-B5 | INCONCLUSIVE |
| HyperBus: CS# LOW and HIGH time | F-A1, F-A2 | INCONCLUSIVE |

The plan leaves APB4 out of this run.

## 5. Failures of the first run and their corrections

| Bug | Checks | What the trace showed | Cause class | Result after the correction |
|---|---|---|---|---|
| BUG-031 (FR-06) | `as_b4_wr_max`, `as_b4_wr_sts` | With BREADY LOW a fifth write was accepted and the status counted one write too few | RTL error | No failure to step 13; it failed at steps 8 and 9 |
| BUG-032 (FR-07) | `as_b7_r_resp`, `as_b7_b_resp` | A FIXED burst close to the aperture end got DECERR instead of SLVERR | RTL error | No failure to step 13; it failed at steps 6 and 8 |
| BUG-034 | `as_c2_index` | The reference of the check was one step late against the clock edge | PROPERTY_ERROR | All five ring checks proven |
| BUG-035 | `as_a6_done_cs_high`, seen only on a copy with one fixed timing set, step 146 | CS# rises in the same cycle as the done pulse; the check remembered it one cycle later | PROPERTY_ERROR | No failure to step 172, and to step 198 on the copy |
| BUG-036 | Situation `c_a1_cs_low_max` | Found when the rerun trace was read: a register read during start-up reached the situation instead of a split transfer | PROPERTY_ERROR | Only memory transfers after start-up count now |

BUG-033 (FR-11) was not a failed check. A split read ends one CK period and a split write two CK periods before `t_csm`, which is legal and is now in the specification (DEC-071). The situation `c_a1_cs_low_max` therefore waits for `t_csm` - 1 periods. It is reached at step 159. This run used the approved check file and, to be fast enough, one fixed timing set and one long read. The extra restrictions are allowed here, because a trace found with them is also a trace without them.

## 6. Assumptions used

The assumptions AM-1 to AM-9 are in Section 6 of the plan. AM-9 is used only by the ring checks: a capture clock period is not shorter than a core clock period. In this IP it is met, because the capture clock runs at the CK rate, at most half of the core clock rate.

## 7. Inconclusive results

| Group | Deepest search | Planned | Weakness |
|---|---|---|---|
| Controller | 132 steps, short timings | 260 | Read and write traffic starts at about step 143, so it is not covered |
| Controller, one fixed timing set, on a copy | 198 steps, no failure with the corrected check | 260 | Covers traffic, but one timing set only |
| Controller, corrected CS# check only | 172 steps, short timings | 260 | Covers the first traffic only |
| AXI | 13 steps | 80 | Shallow; long bursts and several segments are not covered |
| Top level | 62 steps | 80 | Start-up only |

The searches on copies had extra restrictions. They can show a real error, but they are not evidence for the approved configurations. Two longer runs that passed the time limit by mistake (FE-32 for hours and CTRL-X8 for hours) did not prove more checks, so more time alone does not help. Helper checks are the usual next step.

## 8. Strength of the checks

13 faults were injected one at a time into copies of the RTL. All 13 were detected by the intended check: ring 4, busy 2, AXI ready and response signals 4, configuration check 2, memory reset 1. The faults were injected into the RTL of the first run. No fault was tried for the inconclusive checks. This count is not evidence that the design is correct.

## 9. Limits of this report

- The proofs use small buffers, a small aperture and the configurations of Section 5 of the plan.
- The capture ring data, the library bridge and metastability are not part of the model; see the plan.
- Code coverage was not measured. The situations in Section 2 are the only coverage of this run.
- Compared with the first run, five checks moved from FAILED or INCONCLUSIVE to PROVEN and four from FAILED to INCONCLUSIVE. No proven check was lost. The deepest AXI search is one step shorter, because it now contains four more checks.

| File | Purpose |
|---|---|
| [hyperram_formal_test_plan.md](hyperram_formal_test_plan.md) | Approved plan |
| [hyperram_property_inventory.csv](hyperram_property_inventory.csv) | Status of every check |
| [props/](props/) | Property files, with the corrections approved on 2026-12-29 and 2026-12-30 |
| [run_formal.py](run_formal.py) | Starts the runs. SBY did not stop at `--timeout` on this computer, so a limit outside the script is needed |
| [../../bug_report/vlsit_hyperram_controller_formal_verification.md](../../bug_report/vlsit_hyperram_controller_formal_verification.md) | BUG-031 to BUG-036 |
| `work/runs/` | Logs, traces and trial copies (outside the repository) |

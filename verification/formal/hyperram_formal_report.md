# Formal report: HyperRAM controller, first proof run

| Item | Value |
|---|---|
| Date | 2026-12-28 to 2026-12-29 |
| Plan | [hyperram_formal_test_plan.md](hyperram_formal_test_plan.md), approved on 2026-12-28 |
| RTL | commit `0897ed3`, unchanged |
| Specification | 0.7 (not committed yet) |
| Tool | OSS CAD Suite: SBY 0.72, Yosys 0.72+51 with slang, `abc pdr`, `smtbmc yices`, `btor btormc` |
| Limits | 30 minutes per proof, at most four jobs at once |

> **State of this report.** It describes the first run, on commit `0897ed3` and with the check files of that time. After it, BUG-031 and BUG-032 were corrected in the RTL, and the checks of BUG-034 and BUG-035 and the situation C-A1 were corrected with approval (2026-12-29). The reruns are not finished. Finished so far: the five ring checks are proven (with AM-9), ten AXI checks are proven again and the AXI and top-level situations are reached again. The tables below and the status column of the inventory do not contain these reruns.

## 1. Summary

**The formal verification is not complete.** 21 of 56 checks are proven without a depth limit, 5 fail and 30 have no conclusive result. 29 of 30 situations are reached.

| Result | Checks | Meaning |
|---|---|---|
| PROVEN | 21 | Holds for every length of operation in the named configurations |
| FAILED | 5 | Four show two RTL deviations (BUG-031, BUG-032); one is an error of the check itself (BUG-034) |
| INCONCLUSIVE | 30 | No failure found, but not proven, or not finished; not a pass |

- No failure shows lost or corrupted data or a violation of the CS# timing. The checks for exactly these points are mostly inconclusive, so this is not a proof that they are correct.
- The checks of the capture ring are proven on a corrected copy with a new assumption. They do not count until the correction is approved.

## 2. Results per property

"Proof depth" is the depth in which the proof engine found no failure before it reached its time limit.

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
| F-A6 | `as_a6_done_cs_high` | DEC-044 | INCONCLUSIVE | no failure to step 132 of 260 with short timings; one fixed timing set on a copy to step 198; check needs a correction, BUG-035 | 67 |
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
| F-B2 | `as_b2_r_open` | REQ-IF-001 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 13 |
| F-B5 | `as_b5_r_last` | REQ-FUNC-003 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 9 |
| F-B3 | `as_b3_b_open` | REQ-IF-001 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 12 |
| F-B3 | `as_b3_b_after_w` | REQ-IF-001 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 11 |
| F-B3 | `as_b3_w_after_aw` | REQ-IF-001 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 11 |
| F-B4 | `as_b4_rd_max` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B4 | `as_b4_wr_max` | REQ-IF-002 | FAILED | step 9; BUG-031; FE-32 and FE-64 | - |
| F-B4 | `as_b4_rd_sts` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B4 | `as_b4_wr_sts` | REQ-IF-002 | FAILED | step 8; BUG-031; FE-32 and FE-64 | - |
| F-B6 | `as_b6_rd_stable` | DEC-062 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B6 | `as_b6_wr_stable` | DEC-062 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B6 | `as_b6_rd_shape` | DEC-062 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 9 |
| F-B6 | `as_b6_wr_shape` | DEC-062 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 13 |
| F-B6 | `as_b6_idle` | DEC-062 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 8 |
| F-B7 | `as_b7_r_resp` | REQ-IF-002 | FAILED | step 6; BUG-032; FE-32 and FE-64 | - |
| F-B7 | `as_b7_b_resp` | REQ-IF-002 | FAILED | step 8; BUG-032; FE-32 and FE-64 | - |
| F-B7 | `as_b7_r_ok` | REQ-IF-002 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 10 |
| F-B7 | `as_b7_b_ok` | REQ-IF-002 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 11 |
| F-B7 | `as_b7_rd_noseg` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B7 | `as_b7_wr_noseg` | REQ-IF-002 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-B8 | `as_b8_done` | REQ-FUNC-002 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 11 |
| F-B8 | `as_b8_units` | REQ-FUNC-002 | INCONCLUSIVE | no failure to step 14 of 80; short bursts on a copy to step 15 | 11 |
| F-D1 | `as_d1_ready` | REQ-CSR-004 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-D1 | `as_d1_wready` | REQ-CSR-004 | PROVEN | abc pdr; FE-32 and FE-64 | - |
| F-C1 | `as_c1_gray` | CDC-003 | INCONCLUSIVE | RING stopped at as_c2_index; proven on the corrected copy; BUG-034 | - |
| F-C2 | `as_c2_written` | CDC-003 | INCONCLUSIVE | RING stopped at as_c2_index; proven on the corrected copy; BUG-034 | - |
| F-C2 | `as_c2_index` | CDC-003 | FAILED | error of the check; BUG-034 | - |
| F-C3 | `as_c3_data` | CDC-003 | INCONCLUSIVE | RING stopped at as_c2_index; proven on the corrected copy; BUG-034 | - |
| F-C4 | `as_c4_overrun` | ERR-009 | INCONCLUSIVE | RING stopped at as_c2_index; proven on the corrected copy; BUG-034 | - |
| F-C5 | `as_c5_busy` | CDC-005 | PROVEN | abc pdr; BUSY | - |
| F-D1 | `as_d1_pins` | REQ-CSR-004 | INCONCLUSIVE | no failure to step 60 of 80; proof hit the limit | - |

| Plan | Situation | Status |
|---|---|---|
| F-A1 | `c_a1_cs_low_max` | COVER_NOT_FOUND, not reached in 244 steps; see BUG-033 |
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

The ring situations are also reached on the corrected copy.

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
| REQ-IF-002 | 4 PROVEN, 4 FAILED, 2 INCONCLUSIVE | FAILED |
| DEC-062 | 2 PROVEN, 3 INCONCLUSIVE | INCONCLUSIVE |
| REQ-FUNC-002 | 2 INCONCLUSIVE | INCONCLUSIVE |
| CDC-003 | 3 INCONCLUSIVE, 1 FAILED | FAILED |
| ERR-009 | 1 INCONCLUSIVE | INCONCLUSIVE |
| CDC-005 | 1 PROVEN | PROVEN |

CDC-003 is FAILED only because of the error in the check (BUG-034); no RTL error of the ring was found.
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

## 5. Failures and counterexamples

| Bug | Checks | What the trace shows | Cause class |
|---|---|---|---|
| BUG-031 (FR-06) | `as_b4_wr_max`, `as_b4_wr_sts` | BREADY stays LOW and the first B response waits. Its queue entry is already free, so a fifth write is accepted, and the status counts one write too few | DESIGN_BUG_SUSPECTED |
| BUG-032 (FR-07) | `as_b7_r_resp`, `as_b7_b_resp` | A FIXED burst close to the aperture end gets DECERR. AXI uses one address for all its beats, so SLVERR is expected | DESIGN_BUG_SUSPECTED |
| BUG-034 | `as_c2_index` | The reference of the check is one step late against the clock edge | PROPERTY_ERROR |
| BUG-035 | `as_a6_done_cs_high`, seen only on a copy with one fixed timing set, step 146 | CS# rises in the same cycle as the done pulse; the check remembers it one cycle later | PROPERTY_ERROR |

BUG-033 (FR-11) is not a failed check. The situation `c_a1_cs_low_max` was not reached, because a split read ends one CK period and a split write two CK periods before `t_csm`. With `t_csm` = 12 the longest times were 11 and 10 periods in 239 steps. The specification sets a maximum only, so this is legal.

## 6. Assumptions used

The assumptions AM-1 to AM-8 are in Section 6 of the plan. The corrected ring check needs one more, not approved yet: AM-9, a capture clock period is not shorter than a core clock period. This narrows F-C2, which the plan states for any clock ratio. In this IP the assumption is met, because the capture clock runs at the CK rate, at most half of the core clock rate.

## 7. Inconclusive results

| Group | Deepest search | Planned | Weakness |
|---|---|---|---|
| Controller | 132 steps, short timings | 260 | Read and write traffic starts at about step 143, so it is not covered |
| Controller, one fixed timing set, on a copy | 198 steps, no failure with the corrected check | 260 | Covers traffic, but one timing set only |
| AXI | 14 steps | 80 | Shallow; long bursts and several segments are not covered |
| AXI, short bursts, on a copy | 15 steps | 60 | Few request types |
| Top level | 60 steps | 80 | Start-up only |

The searches on copies had extra restrictions. They can show a real error, but they are not evidence for the approved configurations. Two longer runs that passed the time limit by mistake (FE-32 for hours and CTRL-X8 for hours) did not prove more checks, so more time alone does not help. Helper checks are the usual next step.

## 8. Strength of the checks

13 faults were injected one at a time into copies of the RTL. All 13 were detected by the intended check: ring 4 (with the corrected check), busy 2, AXI ready and response signals 4, configuration check 2, memory reset 1. No fault was tried for the inconclusive checks. This count is not evidence that the design is correct.

## 9. Limits of this report

- The proofs use small buffers, a small aperture and the configurations of Section 5 of the plan.
- The capture ring data, the library bridge and metastability are not part of the model; see the plan.
- Code coverage was not measured. The situations in Section 2 are the only coverage of this run.
- There is no earlier formal result to compare with.

| File | Purpose |
|---|---|
| [hyperram_formal_test_plan.md](hyperram_formal_test_plan.md) | Approved plan |
| [hyperram_property_inventory.csv](hyperram_property_inventory.csv) | Status of every check |
| [props/](props/) | Property files, corrected on 2026-12-29 after this run (BUG-033 to BUG-035) |
| [run_formal.py](run_formal.py) | Starts the runs. SBY did not stop at `--timeout` on this computer, so a limit outside the script is needed |
| [../../bug_report/vlsit_hyperram_controller_formal_verification.md](../../bug_report/vlsit_hyperram_controller_formal_verification.md) | BUG-031 to BUG-035 |
| `C:/AIUsage/sessions/2026-12-26_hyperram-review/runs/` | Logs, traces and trial copies (outside the repository) |

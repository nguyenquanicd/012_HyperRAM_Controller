# hyperram_controller - Bug Report - formal_verification

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_hyperram_controller_formal_verification.md` |
| IP | hyperram_controller |
| Top module and RTL baseline | `m_vlsit_hyperram_controller`; BUG-031 to BUG-035: commit `0897ed3`, BUG-036: commit `cebc6f9` |
| Version | 1 |
| Date | 2026-12-29 |
| Author | Claude Opus 5.6 (AI agent) |
| Evidence documents | `verification/formal/hyperram_formal_test_plan.md`, `verification/formal/hyperram_formal_report.md`, specification 0.7 and 0.8 |

**How to read this report.** It holds the bugs found by the step `formal_verification`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-031 | A fifth write can be accepted while a B response waits | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-032 | FIXED burst near the end of the aperture gets DECERR instead of SLVERR | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-033 | Split transactions end one or two CK periods before t_csm | Low | Specification ambiguity | Update document | Update document | Closed |
| BUG-034 | Formal ring check uses reference values one step late | Low | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-035 | Formal check of CS# at the done pulse misses the same clock cycle | Low | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-036 | Formal CS# limit situation is reached by a start-up register read | Low | Testbench defect | Fix setup | Fix setup | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 6 |
| Critical | 0 |
| High | 0 |
| Medium | 1 |
| Low | 5 |
| Pending confirmation | 0 |
| Engineer confirmed | 6 |
| Closed | 6 |

## 3. Bugs

### BUG-031 A fifth write can be accepted while a B response waits

| Field | Value |
|---|---|
| ID | BUG-031 |
| Title | A fifth write can be accepted while a B response waits |
| Source ID | `hyperram_formal_test_plan.md#FR-06` |
| Found on | 2026-12-28 |
| Level | block |
| Found by | `as_b4_wr_max`, `as_b4_wr_sts` |
| Testcase | FE-32 and FE-64 |
| Seed | not applicable |
| Log | `work/runs/formal/run/FE-32_bmc_as_b4_wr_max.log:32` (outside the repository) |
| Reproduction | `python verification/formal/run_formal.py run FE-32 --work WORK_FOLDER --mode bmc --engine "smtbmc yices" --depth 14 --only as_b4_wr_max` |
| Symptom | With BREADY LOW, the first B response waits in the output register and four more writes are accepted: five writes are open. `hr_sts.wr_out` is one too low (fails at step 8 on both widths; the fifth write at step 9 on FE-64 and about step 9 on FE-32). |
| Expected | REQ-IF-002: at most four accepted outstanding writes in the frontend. Section 5.3: `hr_sts.wr_out` decreases when the B response is accepted. |
| Root-cause analysis | `rtl/m_vlsit_axi4_frontend.sv:1214`: `w_wq_free` releases the queue entry when the B response is loaded into the output register, not when the manager takes it. `o_axi_awready` (line 652) and `o_wr_out` (line 1689) use the same entries. |
| Evidence | Counterexample traces of the runs `FE-32_bmc_as_b4_wr_max`, `FE-32_bmc_as_b4_wr_sts` and the same names with FE-64 |
| Classification | RTL defect |
| Confidence | FACT (shown by a run) |
| Severity | Medium - no data is lost, but the limit and the status field do not follow the specification |
| Proposed action | Fix RTL: release the entry when the B response is accepted. The two checks fail before and must pass after. Cost to check: one write slot is held longer. Alternative: Update document, allow one more write whose response waits. |
| Conclusion | The write limit is five instead of four while a B response waits. Recommended: fix the RTL. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `cebc6f9`. Queue entry released when the B response is accepted. Test `fifthwr` fails before and passes after in three setups; regression 77 of 77 (`verification/docs/regression_2026-12-29.md`). Formal runs `FE-32_bmc_open` and `FE-64_bmc_open`: no failure to step 13, before the fix at steps 8 and 9. The unbounded proofs hit the 30-minute limit, so the two checks stay inconclusive. |
| Status | Closed |

### BUG-032 FIXED burst near the end of the aperture gets DECERR instead of SLVERR

| Field | Value |
|---|---|
| ID | BUG-032 |
| Title | FIXED burst near the end of the aperture gets DECERR instead of SLVERR |
| Source ID | `hyperram_formal_test_plan.md#FR-07` |
| Found on | 2026-12-28 |
| Level | block |
| Found by | `as_b7_r_resp`, `as_b7_b_resp` |
| Testcase | FE-32 and FE-64 |
| Seed | not applicable |
| Log | `work/runs/formal/run/FE-32_bmc_as_b7_r_resp.log:26` (outside the repository) |
| Reproduction | `python verification/formal/run_formal.py run FE-32 --work WORK_FOLDER --mode bmc --engine "smtbmc yices" --depth 14 --only as_b7_r_resp` |
| Symptom | A FIXED read of 16 one-byte beats at 0x7F5 (FE-32, small aperture) answers DECERR. A FIXED write at 0x7FF with 9 beats does the same. The checks fail at step 6 (read) and step 8 (write) on both widths. |
| Expected | AXI4: every beat of a FIXED burst uses the same address, so the request is inside the aperture. An unsupported burst type then gets SLVERR (REQ-IF-002). |
| Root-cause analysis | `rtl/m_vlsit_axi4_frontend.sv:497`: `f_hi33` computes the highest byte of a FIXED burst like an INCR burst, so the range check sees an address behind the aperture. |
| Evidence | Counterexample traces of the runs `FE-32_bmc_as_b7_r_resp`, `FE-32_bmc_as_b7_b_resp` and the same names with FE-64 |
| Classification | RTL defect |
| Confidence | FACT (shown by a run) |
| Severity | Low - the request is rejected in both cases and the memory is not accessed; only the error code differs |
| Proposed action | Fix RTL: use one beat as the length of a FIXED burst in `f_hi33`. The two checks fail before and must pass after. Alternative: Update document, state that DECERR may be returned. |
| Conclusion | Wrong error code for an unsupported burst close to the aperture end. Recommended: fix the RTL. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `cebc6f9`. Range of a FIXED burst is one beat (DEC-072). Test `fixend` fails before and passes after in two setups; regression 77 of 77 (`verification/docs/regression_2026-12-29.md`). Formal runs `FE-32_bmc_open` and `FE-64_bmc_open`: no failure to step 13, before the fix at steps 6 and 8. The unbounded proofs hit the 30-minute limit, so the two checks stay inconclusive. |
| Status | Closed |

### BUG-033 Split transactions end one or two CK periods before t_csm

| Field | Value |
|---|---|
| ID | BUG-033 |
| Title | Split transactions end one or two CK periods before t_csm |
| Source ID | none |
| Found on | 2026-12-28 |
| Level | block |
| Found by | Cover `c_a1_cs_low_max` and trial covers on a copy |
| Testcase | CTRL-X8-S, one fixed set of timing fields with `t_csm` = 12, trial copy |
| Seed | not applicable |
| Log | `work/runs/formal_try2/run/CTRL-X8-S_cover_csmgrade.log:1622` (outside the repository) |
| Reproduction | Session copies `formal_try2` (read) and `formal_try4` (write), cover mode, depth 240, `btor btormc` |
| Symptom | With `t_csm` = 12 the longest CS# LOW time is 11 periods for a split read and 10 for a split write; longer times are not reached in 239 steps. |
| Expected | REQ-MEM-003 sets a maximum only, so the behavior is legal. Header and Section 10.4 describe the segment as limited by `t_csm`. |
| Root-cause analysis | `rtl/m_vlsit_hyperbus_ctrl.sv:1225`: the overhead counts the full latency and a tail period. Since DEC-051 the LAT state is one period shorter (line 1298), and a write has no tail state. |
| Evidence | Trial runs `CTRL-X8-S_cover_csmgrade` and `CTRL-X8-S_cover_csmwr` |
| Classification | Specification ambiguity |
| Confidence | FACT (shown by a run) |
| Severity | Low - no protocol violation; one or two data periods are lost per split, and the smallest legal `t_csm` may be one higher than needed |
| Proposed action | Update document: state that a split read ends one and a split write two periods before the limit, and let the cover `c_a1_cs_low_max` wait for one period less. Alternative: Fix RTL, use the full limit, which needs a new timing check of the smallest `t_csm`. |
| Conclusion | The controller is slightly conservative at the CS# limit. Recommended: document it. |
| Engineer Confirmation | Update document |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Specification 0.8, DEC-071, commit `cebc6f9`. The situation C-A1 waits for `t_csm` - 1 periods; its first correction was too weak, see BUG-036. |
| Status | Closed |

### BUG-034 Formal ring check uses reference values one step late

| Field | Value |
|---|---|
| ID | BUG-034 |
| Title | Formal ring check uses reference values one step late |
| Source ID | none |
| Found on | 2026-12-28 |
| Level | block |
| Found by | `as_c2_index` |
| Testcase | RING |
| Seed | not applicable |
| Log | `work/runs/formal/run/RING_prove.log:90` (outside the repository) |
| Reproduction | `python verification/formal/run_formal.py run RING --work WORK_FOLDER` |
| Symptom | `as_c2_index` fails on correct RTL. After this correction two more limits of the reference appear: it needs a rate assumption, and its 5-bit entry number repeats after 32 writes. |
| Expected | The check must follow CDC-003 and Section 7.3 of the formal plan. |
| Root-cause analysis | `verification/formal/props/hyperram_ring_formal.sv:48` and `:107`: the reference samples in the step of the clock edge, where the tool already shows the new flop values. |
| Evidence | Run `RING_prove`. On the corrected copy all five checks are proven, 4 of 4 covers reached, and 4 of 4 injected faults detected |
| Classification | Testbench defect |
| Confidence | FACT (shown by a run) |
| Severity | Low - a verification file; the RTL is not affected |
| Proposed action | Fix setup: take the corrected file and the new assumption AM-9 (a capture clock period is not shorter than a core clock period), then run RING again. AM-9 narrows F-C2 of the plan, which is stated for any clock ratio. |
| Conclusion | The error is in the check, not in the RTL. The proof counts only after the corrected file is approved. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `cebc6f9`. Corrected ring check with AM-9; run `RING_prove_full` proves all five checks and `RING_cover` reaches all four situations. |
| Status | Closed |

### BUG-035 Formal check of CS# at the done pulse misses the same clock cycle

| Field | Value |
|---|---|
| ID | BUG-035 |
| Title | Formal check of CS# at the done pulse misses the same clock cycle |
| Source ID | none |
| Found on | 2026-12-29 |
| Level | block |
| Found by | `as_a6_done_cs_high` |
| Testcase | CTRL-X8-S, one fixed set of timing fields, trial copy |
| Seed | not applicable |
| Log | `work/runs/formal_try3/run/CTRL-X8-S_bmc_fix.log:2067` (outside the repository) |
| Reproduction | Session copy `formal_try3`, bmc mode, depth 260, `btor btormc`, tag `fix` |
| Symptom | The check fails at step 146: CS# rises in the same clock cycle in which the done pulse is given. |
| Expected | DEC-060: the B response waits until the CS# pins are HIGH. They are HIGH in that cycle. |
| Root-cause analysis | `verification/formal/props/hyperram_ctrl_formal.sv:357` and `:497`: `f_tag_csh` is a flop and becomes 1 one cycle after CS# is HIGH. |
| Evidence | Trace of the run `CTRL-X8-S_bmc_fix`; with the corrected check no failure up to step 198 (`CTRL-X8-S_bmc_fix2`) |
| Classification | Testbench defect |
| Confidence | FACT (shown by a run) |
| Severity | Low - a verification file; the RTL is not affected |
| Proposed action | Fix setup: assert `f_tag_csh or ((f_tag_u == 0) && !w_any)`, then run the check again. |
| Conclusion | The error is in the check, not in the RTL. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-29 |
| Resolution | Commit `cebc6f9`. Check corrected. Run `CTRL-X8-S_bmc_csh`: no failure to step 172 of 260; the old check failed at step 146 with one fixed timing set, and the corrected check has no failure to step 198 with the same set (`CTRL-X8-S_bmc_fix2`). The unbounded proof hit the 30-minute limit, so the check stays inconclusive. |
| Status | Closed |

### BUG-036 Formal CS# limit situation is reached by a start-up register read

| Field | Value |
|---|---|
| ID | BUG-036 |
| Title | Formal CS# limit situation is reached by a start-up register read |
| Source ID | none |
| Found on | 2026-12-30 |
| Level | block |
| Found by | Review of the trace of `c_a1_cs_low_max` |
| Testcase | CTRL-X8-S, one fixed set of timing fields with `t_csm` = 12, one long read |
| Seed | not applicable |
| Log | `work/runs/formal_try5/run/CTRL-X8-S_cover_csmfixed.log:1785` (outside the repository) |
| Reproduction | Check file of commit `cebc6f9` with two extra assumptions (one timing set, one read of 64 units), cover mode, depth 260, `btor btormc` |
| Symptom | The situation is reached at step 139, but the 11 periods with CS# LOW belong to a register read during start-up. No memory transfer was split. |
| Expected | Plan, Section 8, C-A1: CS# is LOW for `t_csm` - 1 periods and the segment continues in a new transaction. |
| Root-cause analysis | `verification/formal/props/hyperram_ctrl_formal.sv:527` (commit `cebc6f9`): the flag `f_hit_csm` was set by every transaction, also by register commands before `hr_sts.init_done`. |
| Evidence | Trace of the run `CTRL-X8-S_cover_csmfixed` |
| Classification | Testbench defect |
| Confidence | FACT (shown by a run) |
| Severity | Low - a verification file; the RTL is not affected and no check result changes |
| Proposed action | Fix setup: set the flag only for memory transfers after start-up, then run the situation again. |
| Conclusion | The situation did not show what the plan asks for. The error is in the check file, not in the RTL. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-30 |
| Resolution | Flag limited to memory transfers after start-up. Run `CTRL-X8-S_cover_csmsplit` reaches the situation at step 159 with a split read. Commit `9613868`. |
| Status | Closed |

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.

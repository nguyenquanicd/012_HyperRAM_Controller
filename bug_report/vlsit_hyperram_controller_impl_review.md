# HyperRAM_Controller - Bug Report - impl_review

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_hyperram_controller_impl_review.md` |
| IP | HyperRAM_Controller |
| Top module and RTL baseline | `m_vlsit_hyperram_controller`, commit `c3f7be7` |
| Version | 4 |
| Date | 2026-12-26 |
| Author | Claude Opus 5.6 (AI agent) |
| Evidence documents | `review/vlsit_impl_2026-12-26.md`, `review/REVIEW_HyperRAM_Controller_IMPL.md` |

**How to read this report.** It holds the bugs found by the step `impl_review`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | x16 memory address sent in 16-bit words instead of 32-bit double words | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-002 | x16 register writes and reads use the wrong byte format | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-003 | Wrapped segment continues at a linear address after a t_csm split | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-004 | Deadlock when a device command is pending while the controller stops | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-005 | Read splitter pointer is lost when an abort meets a rejected read | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-006 | A 128-byte wrap hangs with 64-byte buffers | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-007 | RWDS latency indication sampled before the ISSI device guarantees it | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-008 | First timeout of the first start-up is treated as the second one | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-009 | Refused enable starts later by itself | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-010 | Resume after a failed start-up marks the device as initialized | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-011 | o_idle misses APB, CSR handshake, command and AXI bridge activity | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-012 | B response and o_idle can come before CS# is high | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-013 | A small t_csm passes cfg_valid but cannot be kept | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-014 | Odd-start byte WRAP crosses the group in hybrid mode | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-015 | Long sequential bursts miss the 90 percent target, writes by up to 20 points | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-016 | Two rejects in one clock count once | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-017 | Merged traffic of one direction starves the other direction | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-018 | CK is not centred in the data for ck_div above 2 | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-019 | Capture overrun flag is not connected | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-020 | x16 wrap group is twice as long as the RTL assumes | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-021 | The device models copy the controller, so x16 errors cannot be seen | High | Testbench defect | Fix setup | Fix setup | Closed |
| BUG-022 | No verification result can be reproduced from the repository | High | Tool or flow issue | Fix setup | Fix setup | Closed |
| BUG-023 | No SDC, CDC, RDC, lint or synthesis evidence | High | Constraint defect | Fix SDC | Fix SDC | Closed |
| BUG-024 | Illegal parameter values are not rejected | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-025 | Contradictions inside the specification | Medium | Specification defect | Update document | Update document | Closed |
| BUG-026 | A posted write can be lost after OKAY | Medium | Specification ambiguity | Update document | Fix RTL | Closed |
| BUG-027 | The timeout does not cover all waits that REQ-MEM-016 lists | Medium | Specification ambiguity | Update document | Update document | Closed |
| BUG-028 | The file list omits the 000_Common cells | Medium | Tool or flow issue | Fix setup | Fix setup | Closed |
| BUG-029 | DFT, area, power and safety are open | High | Specification ambiguity | Update document | Fix RTL | Closed |
| BUG-030 | Tests do not reach the failing scenarios | High | Testbench defect | Fix setup | Fix setup | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 30 |
| Critical | 2 |
| High | 13 |
| Medium | 11 |
| Low | 4 |
| Pending confirmation | 0 |
| Engineer confirmed | 30 |
| Closed | 30 |

## 3. Bugs

### BUG-001 x16 memory address sent in 16-bit words instead of 32-bit double words

| Field | Value |
|---|---|
| ID | BUG-001 |
| Title | x16 memory address sent in 16-bit words instead of 32-bit double words |
| Source ID | `vlsit_impl_2026-12-26.md#PB-01`, `vlsit_impl_2026-12-26.md#F-002` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `basic` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16_basic_NODPD.log:16` |
| Reproduction | Any memory access with PARA_MEM_DQ_W = 16 whose start address is not 0, for example a 256-byte write at byte 0 followed by a read at byte 128. |
| Symptom | Lines 932 and 941 form the device address as byte address divided by 2 for both widths, and line 1160 adds 2 per data period on x16. The x16 datasheets address 32-bit double words, one per CK. A transaction for byte A therefore starts at device byte 2A, while its data advance 4 bytes per CK. In the example the write fills device bytes 0 to 255, but the read of byte 128 fetches device byte 256. |
| Expected | CA[44:16] and CA[2:0] carry byte address / 4 on x16 (S80KS2564 and W958D6NBKX datasheets: 256 Mb = 8M x 32, address bits A31-A0 in double words). |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:932`, `rtl/m_vlsit_hyperbus_ctrl.sv:941`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`, `rtl/m_vlsit_hyperbus_ctrl.sv:1223`. Test result: x16 `basic` with the model ignoring Deep Power Down: a read at 0x80 after a 256-byte write at 0 has 32 of 32 wrong bytes, and 548 device accesses fall outside the memory. With the address corrected in a scratch copy the same test passes. Related: F-002: The table refers the x16 CA layout to DEC-037, and DEC-037 defines only the length of the CA. Nothing states that the x16 devices address 32-bit double words or that register data use DQ[7:0] only. The RTL follows the missing text and is wrong (PB-01, PB-02). |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-01; `rtl/m_vlsit_hyperbus_ctrl.sv:932`, `rtl/m_vlsit_hyperbus_ctrl.sv:941`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`, `rtl/m_vlsit_hyperbus_ctrl.sv:1223`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16_basic_NODPD.log`; Fix runs `bug_fix/BUG-001/runs.json`: before `before/x16-basic_NODPD` FAIL, after `after_a/x16-basic_NODPD` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Critical - Reads that do not start where the write started return wrong data, writes overlap other data, and the upper half of the 32 MB aperture leaves the device range. The x16 profile is unusable. |
| Proposed action | Fix RTL: Shift the byte address by $clog2(LPARA_UNIT_B) instead of 1, advance reg_waddr by one per unit, scale w_nxt_baddr and the timeout log address, and make the frontend align segments to LPARA_UNIT_BYTES with up to 3 lead pad bytes. The controller part alone was tried in a scratch copy: aligned traffic passes, but reads that start at byte 2 or 3 of a double word still fail, so the frontend part is needed as well. Also: Add an x16 CA table, the address unit, the register data format and the 4-byte alignment rule to sections 6.3 and 9, with the datasheet clause. Confirming test: Independent x16 device model written from the datasheet: write 256 bytes at 0, read back 32 bytes at 128, and access the last 1 KB of the aperture. |
| Conclusion | x16 memory address sent in 16-bit words instead of 32-bit double words. The CA then counts in the unit of the device, so the address and the data advance together; the lead padding covers starts that are not 4-byte aligned. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The controller counts device addresses in units (16-bit words on x8, 32-bit double words on x16), and the frontend pads and aligns segments to the unit. Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x16-basic_NODPD` FAIL, after `after_a/x16-basic_NODPD` PASS. |
| Status | Closed |

### BUG-002 x16 register writes and reads use the wrong byte format

| Field | Value |
|---|---|
| ID | BUG-002 |
| Title | x16 register writes and reads use the wrong byte format |
| Source ID | `vlsit_impl_2026-12-26.md#PB-02` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `basic` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16_basic_.log:10` |
| Reproduction | Start-up of any x16 device: the controller writes CR0 = 0x8F2F and CR1, then reads ID0. Device register commands through hr_cmd use the same path. |
| Symptom | Line 1255 drives the full 16-bit word on both beats, so DQ[7:0] carries wdata[7:0] twice. The devices take register data on DQ[7:0] only, high byte first, so CR0 = 0x8F2F arrives as 0x2F2F with bit 15 = 0. Line 1256 takes the read word from the first beat only instead of joining the DQ[7:0] bytes of both beats. |
| Expected | Register data travel on DQ[7:0]: bits 15:8 on the rising edge, then bits 7:0 (S80KS2564 section 4.4, W958D6NBKX section 7.4). CR0[15] = 0 requests Deep Power Down. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:1255`, `rtl/m_vlsit_hyperbus_ctrl.sv:1256`. Test result: x16 `basic`: the device receives CR0 = 0x2C2C, takes it as a Deep Power Down request, and init_done is never set. ID0 is read as 0x000E instead of 0x0E76 when the model ignores the power-down request. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-02; `rtl/m_vlsit_hyperbus_ctrl.sv:1255`, `rtl/m_vlsit_hyperbus_ctrl.sv:1256`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16_basic_.log`; Fix runs `bug_fix/BUG-002/runs.json`: before `before/x16-basic` FAIL, after `after_a/x16-basic` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Critical - With the reset values the CR0 write of the start-up sequence puts the x16 device into Deep Power Down; ID0 and every register read return wrong data. |
| Proposed action | Fix RTL: On x16 drive reg_wdata[15:8] on DQ[7:0] of beat A and reg_wdata[7:0] on DQ[7:0] of beat B; assemble w_word_in from i_cap_data[7:0] and i_cap_data[23:16]. Confirming test: Independent x16 model that takes register data from DQ[7:0] on both edges: check CR0 = 0x8F2F, CR1 and ID0 after start-up. |
| Conclusion | x16 register writes and reads use the wrong byte format. This is the byte order in the datasheets, so CR0[15] keeps its value 1 and the ID0 comparison sees the real identifier. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | On x16 a register word is sent and read on DQ[7:0] only, upper byte first. Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x16-basic` FAIL, after `after_a/x16-basic` PASS. |
| Status | Closed |

### BUG-003 Wrapped segment continues at a linear address after a t_csm split

| Field | Value |
|---|---|
| ID | BUG-003 |
| Title | Wrapped segment continues at a linear address after a t_csm split |
| Source ID | `vlsit_impl_2026-12-26.md#PB-03` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `wrap` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_wrap_BLEN1CSM50.log:12` |
| Reproduction | AXI WRAP burst equal to the device wrap group, starting inside the group, with more units than reg_dmax. Example x8, fixed latency 7, t_csm = 50 (1 us at 50 MHz CK), 64-byte wrap: 32 units against 31 allowed. |
| Symptom | The first transaction sends reg_dmax units as a wrapped burst. The continuation branch at 887-894 reuses reg_waddr, which line 1160 only increments linearly, and leaves w_pick_wrap at 0. The remaining units are therefore accessed after the end of the wrap group instead of at its beginning. |
| Expected | REQ-IF-003: the data and the AXI order stay unchanged by splitting, so the remaining units must come from the start of the wrap group. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1086`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`. Test result: 64-byte group with t_csm = 50: all 15 non-zero start offsets fail for reads and for writes. With t_csm = 51 the same test passes. It also fails for 32-byte groups (t_csm = 25) and for 128-byte groups on 64-bit AXI (t_csm = 60). |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-03; `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1086`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_wrap_BLEN1CSM50.log`; Fix runs `bug_fix/BUG-003/runs.json`: before `before/x8-wrap_BLEN_1_CSM_50` FAIL, after `after_a/x8-wrap_BLEN_1_CSM_50` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - A read returns wrong data; a write corrupts memory after the wrap group and leaves the intended bytes unwritten. No error is reported. |
| Proposed action | Fix RTL: When a wrapped segment does not fit reg_dmax, wrap the continuation address inside the group (keep the group mask with the segment) and issue it linear up to the start address; or split it in the frontend when it cannot fit. Confirming test: Directed WRAP reads and writes at every start offset with t_csm from 25 to 90, compared with a byte-accurate memory model. |
| Conclusion | Wrapped segment continues at a linear address after a t_csm split. The continuation address then stays inside the group, so all bytes of the AXI burst are accessed exactly once. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | New flop `reg_wmask`; the address of a wrapped segment stays inside its group, and the part after a split at t_csm is sent as a wrapped burst again. Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-wrap_BLEN_1_CSM_50` FAIL, after `after_a/x8-wrap_BLEN_1_CSM_50` PASS. |
| Status | Closed |

### BUG-004 Deadlock when a device command is pending while the controller stops

| Field | Value |
|---|---|
| ID | BUG-004 |
| Title | Deadlock when a device command is pending while the controller stops |
| Source ID | `vlsit_impl_2026-12-26.md#PB-04` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `stop` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_stop_MERGE0.log:13` |
| Reproduction | Software clears hr_ctrl.en while AXI requests are still queued and hr_cmd.go is 1, and the queued requests are not merged into the open transaction (hr_ctrl.merge_en = 0, or addresses that are not sequential). |
| Symptom | In STOP the term ~i_cmd_go at line 832 blocks every queued memory segment. The command itself cannot start because line 837 needs READY or HOLD, and it is not rejected because line 840 needs reg_init_done = 0, which is still 1. i_fe_idle never becomes 1, so w_stop_done at line 711 stays 0. |
| Expected | Section 10.1: when hr_ctrl.en is cleared the controller finishes the accepted work and returns to CONFIGURED_DISABLED. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:831`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`, `rtl/m_vlsit_hyperbus_ctrl.sv:840`, `rtl/m_vlsit_hyperbus_ctrl.sv:711`. Test result: merge_en = 0, four reads queued, go written, then en cleared: 1 of 4 responses after 50 us and the controller is still running; 4 of 4 after software clears go. Without the command the test passes. With merging on it also passes, because the reads are already part of the open transaction. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-04; `rtl/m_vlsit_hyperbus_ctrl.sv:831`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`, `rtl/m_vlsit_hyperbus_ctrl.sv:840`, `rtl/m_vlsit_hyperbus_ctrl.sv:711`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_stop_MERGE0.log`; Fix runs `bug_fix/BUG-004/runs.json`: before `before/x8-stop_MERGE_0` FAIL, after `after_b/x8-stop_MERGE_0` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - AXI transactions hang and the controller never stops until software writes hr_cmd.go back to 0. A CPU that runs from the HyperRAM cannot recover. |
| Proposed action | Fix RTL: Reject a pending command in STOP (add the STOP state to w_cmd_reject) and remove ~i_cmd_go from w_mode_ok_seg while in STOP. Confirming test: Directed test: four outstanding bursts, write hr_cmd.go = 1 and clear hr_ctrl.en in both orders; expect all responses and OFF within a bounded time. |
| Conclusion | Deadlock when a device command is pending while the controller stops. The command then completes with err and go clears, so the queued segments are served and the STOP exit condition is reached. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A device command that waits when the controller stops is rejected with `hr_cmd_rdata.err` (DEC-056). Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-stop_MERGE_0` FAIL, after `after_b/x8-stop_MERGE_0` PASS. |
| Status | Closed |

### BUG-005 Read splitter pointer is lost when an abort meets a rejected read

| Field | Value |
|---|---|
| ID | BUG-005 |
| Title | Read splitter pointer is lost when an abort meets a rejected read |
| Source ID | `vlsit_impl_2026-12-26.md#PB-05` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `abort` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_abort_TMO32FROM18TO22.log:16` |
| Reproduction | A device timeout or power loss raises i_abort in the same clock in which the splitter skips a rejected read, for example a DECERR read accepted in the clock of the timeout. |
| Symptom | w_rs_skip sets the sdone bit of the entry through lines 660 and 762, but the abort branch at 776 has priority and does not advance reg_rq_sp. The pointer then rests on an entry that is done; w_rs_ent_ok is 0 there, so later entries are not split until the queue wraps round and refills this slot. |
| Expected | An entry marked done must be left by the pointer in the same clock, so that later reads are served in request order (REQ-IF-002, REQ-MEM-017). |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:695`, `rtl/m_vlsit_axi4_frontend.sv:762`, `rtl/m_vlsit_axi4_frontend.sv:775`. Test result: The rejected read was swept over the clock of the timeout. At offset 20 a single later read hangs; with four outstanding reads all are answered, but the first one gets 32 wrong bytes. The other offsets from 0 to 31 pass. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-05; `rtl/m_vlsit_axi4_frontend.sv:695`, `rtl/m_vlsit_axi4_frontend.sv:762`, `rtl/m_vlsit_axi4_frontend.sv:775`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_abort_TMO32FROM18TO22.log`; Fix runs `bug_fix/BUG-005/runs.json`: before `before/x8-abort_TMO_32_FROM_18_TO_22` FAIL, after `after_b/x8-abort_TMO_32_FROM_18_TO_22` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - After recovery a manager with fewer than four outstanding reads hangs. With four, the first segment issued belongs to the fourth read and its data are returned to the first one. |
| Proposed action | Fix RTL: Advance reg_rq_sp in the abort branch when w_rs_skip is 1, or block w_rs_skip while i_abort is 1. Confirming test: Directed test that sweeps the arrival clock of an out-of-range read across the timeout clock, then issues single and four outstanding reads; property: sdone[sp] and vld[sp] never hold together for two clocks. |
| Conclusion | Read splitter pointer is lost when an abort meets a rejected read. The done bit and the pointer are then updated together, so the pointer never rests on a finished entry. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The abort branch of the read splitter moves the split pointer past an entry that is skipped in the same clock. Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-abort_TMO_32_FROM_18_TO_22` FAIL, after `after_b/x8-abort_TMO_32_FROM_18_TO_22` PASS. |
| Status | Closed |

### BUG-006 A 128-byte wrap hangs with 64-byte buffers

| Field | Value |
|---|---|
| ID | BUG-006 |
| Title | A 128-byte wrap hangs with 64-byte buffers |
| Source ID | `vlsit_impl_2026-12-26.md#PB-06` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `wrap and wrwrap` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8b64_wrap_BLEN0.log:12` |
| Reproduction | PARA_AXI_DATA_W = 64, PARA_RD_BUF_BYTES or PARA_WR_BUF_BYTES = 64 (legal values), blen = 00 (128 bytes) and a 16-beat WRAP burst of 8-byte beats. |
| Symptom | f_seg_bytes never cuts a wrapped segment (line 518). On a read, w_rs_room at 753 needs 64 free units in a buffer of 32 on x8, so the segment is never issued. On a write, the segment is pushed only after all its data are in the buffer (1318), but the copy stops when the buffer is full (1290), so it is never pushed. |
| Expected | DEC-044: a segment is never larger than its buffer minus one memory unit. Section 8 lists 64 bytes as a legal buffer size. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:518`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1290`, `rtl/m_vlsit_axi4_frontend.sv:1318`. Test result: 64-bit AXI, 64-byte buffers, blen = 00: the 128-byte WRAP read returns no data and the 128-byte WRAP write gets no response. Linear traffic in the same configuration passes. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-06; `rtl/m_vlsit_axi4_frontend.sv:518`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1290`, `rtl/m_vlsit_axi4_frontend.sv:1318`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8b64_wrap_BLEN0.log`; Fix runs `bug_fix/BUG-006/runs.json`: before `before/x8w64b64-wrap_BLEN_0` FAIL, after `after_a/x8w64b64-wrap_BLEN_0` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - The AXI request never completes and every later request behind it is blocked, in a configuration that the specification allows. |
| Proposed action | Fix RTL: Treat a wrap as matching only when its units fit the buffer; otherwise use the two linear pieces. Alternatively raise the minimum buffer size to 128 bytes in the parameter check and in section 8. Confirming test: Elaborate with 64-byte buffers and AXI 64, run 16-beat WRAP reads and writes with blen = 00, expect completion within a timeout. |
| Conclusion | A 128-byte wrap hangs with 64-byte buffers. A segment that can be reserved or buffered completely always reaches the controller, so the request completes. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A WRAP larger than the buffer is no longer matched and runs as two linear bursts (DEC-054). Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8w64b64-wrap_BLEN_0` FAIL, after `after_a/x8w64b64-wrap_BLEN_0` PASS. |
| Status | Closed |

### BUG-007 RWDS latency indication sampled before the ISSI device guarantees it

| Field | Value |
|---|---|
| ID | BUG-007 |
| Title | RWDS latency indication sampled before the ISSI device guarantees it |
| Source ID | `vlsit_impl_2026-12-26.md#PB-07`, `vlsit_impl_2026-12-26.md#F-009` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `latersv` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_latersv_FIX0COL1DSV10120CSS1.log:10` |
| Reproduction | IS66WVH32M8DALL in variable latency with the recommended t_css = 1 at 200 MHz CK, when a refresh collides with the access. |
| Symptom | CS# falls two CK periods before the tick that ends state CA2, and reg_rwds_smp holds the pin value of one core clock earlier, that is 7.5 ns after CS# falls, before pad delays. The ISSI datasheet (Table 10.2) allows tDSV up to 12 ns. When the pin still shows LOW at the sample, the controller chooses the single latency although the device needs the double one. The datasheet does not state the level before tDSV; the test model shows LOW there. |
| Expected | REQ-MEM-011: wait 2 x init_lat when RWDS is HIGH in the CA phase. DEC-040 assumes tDSV of at most 5 ns, which is not true for the ISSI device. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_phy.sv:233`, `rtl/m_vlsit_hyperbus_ctrl.sv:1076`, `rtl/m_vlsit_hyperbus_ctrl.sv:1148`. Test result: Variable latency, t_css = 1, a refresh collision on every access: tDSV of 5, 6 and 7 ns pass; at 8 and 12 ns the start-up never completes. t_css = 2 passes at 12 ns. The model has no pad delay and shows LOW before tDSV. Related: F-009: The RWDS level comes from the device after a delay that is not related to the core clock. One flop samples it, and the value decides the latency. With 5 ns tDSV the margin is 2.5 ns before pad delays; no constraint in section 17 covers it. The simulation confirms the sample point: tDSV of 7 ns passes and 8 ns fails with t_css = 1. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-07; `rtl/m_vlsit_hyperbus_phy.sv:233`, `rtl/m_vlsit_hyperbus_ctrl.sv:1076`, `rtl/m_vlsit_hyperbus_ctrl.sv:1148`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_latersv_FIX0COL1DSV10120CSS1.log`; Fix runs `bug_fix/BUG-007/runs.json`: before `before/x8-latersv_FIX_0_COL_1_DSV10_120_CSS_1` FAIL, after `after_a/x8-latersv_FIX_0_COL_1_DSV10_120_CSS_1` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - The controller sends write data while the device is still in its additional latency, so the write is lost or lands at a wrong address; a read gets too few CK periods and times out. |
| Proposed action | Fix RTL: Take the RWDS sample later (for example at the last tick of the latency decision, with the count corrected), or require t_css of 2 or more for the ISSI device. With t_css = 2 the sample is at 12.5 ns, which leaves 0.5 ns before pad delays, so t_css = 3 is the safer setting. Also: Define the sample point and an input delay constraint, or use a synchronizer cell and sample one core clock later in the CA phase. Confirming test: Device model with tDSV = 12 ns, RWDS HIGH on a refresh collision and an unknown level before tDSV; run reads and writes with t_css = 1, 2 and 3. |
| Conclusion | RWDS latency indication sampled before the ISSI device guarantees it. The sample then falls after the datasheet maximum of tDSV plus the pad round trip, so the level is always valid. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The latency is decided in the first latency period, one CK later than before; the recommended `t_css` of the ISSI device is 2 (DEC-055). Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-latersv_FIX_0_COL_1_DSV10_120_CSS_1` FAIL, after `after_a/x8-latersv_FIX_0_COL_1_DSV10_120_CSS_1` PASS. |
| Status | Closed |

### BUG-008 First timeout of the first start-up is treated as the second one

| Field | Value |
|---|---|
| ID | BUG-008 |
| Title | First timeout of the first start-up is treated as the second one |
| Source ID | `vlsit_impl_2026-12-26.md#PB-08` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `ftmo` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_ftmo_.log:10` |
| Reproduction | hr_ctrl.tmo_act = 1, first start-up after enable with t_rp of 2 or more, and the ID0 read times out once. |
| Symptom | The first tick from OFF to RST writes reg_reinit = 0. On the next tick the current state is already RST and the next state is still RST, so line 773 writes 1. When the ID0 read times out, line 699 sees reg_reinit = 1 and enters HOLD instead of repeating the start-up. |
| Expected | REQ-MEM-017 and section 10.1: with tmo_act = 1 a timeout runs the start-up again; only a second timeout during re-initialization enters HOLD. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:773`, `rtl/m_vlsit_hyperbus_ctrl.sv:699`. Test result: tmo_act = 1 and the first ID0 read ignored by the model: only one RESET# pulse, then hold = 1 and init_done = 0. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-08; `rtl/m_vlsit_hyperbus_ctrl.sv:773`, `rtl/m_vlsit_hyperbus_ctrl.sv:699`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_ftmo_.log`; Fix runs `bug_fix/BUG-008/runs.json`: before `before1/x8-ftmo` FAIL, after `final/x8-ftmo` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - The automatic recovery that software selected does not work for the most likely case, a device that is slow at power-up. Software must resume by hand. |
| Proposed action | Fix RTL: Write reg_reinit only on the entry into RST (current state not RST), and keep its value while the state stays in RST. Confirming test: Model that ignores the first ID0 read: with tmo_act = 1 expect a second RESET# pulse and init_done = 1 without software. |
| Conclusion | First timeout of the first start-up is treated as the second one. The flag then records how RST was entered and is no longer overwritten by the wait itself. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The controller decides at the entry into the RESET# state whether a start-up is a re-initialization, so the first timeout with `tmo_act` = 1 runs the start-up again (DEC-059). Commit `af7061a`. Runs: before `before1/x8-ftmo` FAIL, after `final/x8-ftmo` PASS. |
| Status | Closed |

### BUG-009 Refused enable starts later by itself

| Field | Value |
|---|---|
| ID | BUG-009 |
| Title | Refused enable starts later by itself |
| Source ID | `vlsit_impl_2026-12-26.md#PB-09` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `refen` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_refen_.log:12` |
| Reproduction | Software writes hr_ctrl.en = 1 while a field is illegal, gets cfg_err, and then corrects the fields one register at a time. |
| Symptom | w_start_up is a level: en, cfg_valid and power good. The en bit stays 1 after the refusal, so the start-up begins in the clock in which the last illegal field becomes legal, even if software still has other registers to program. cfg_err is raised only on a rise of en in OFF (1544), so an illegal enable in STOP gives no event. |
| Expected | ERR-003 and REQ-CSR-004: the enable is refused, software corrects the field and writes hr_ctrl.en again. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:708`, `rtl/m_vlsit_hyperbus_ctrl.sv:1544`. Test result: Enable with t_csm = 0 raises cfg_err; writing a legal t_csm alone releases RESET# and completes the start-up. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-09; `rtl/m_vlsit_hyperbus_ctrl.sv:708`, `rtl/m_vlsit_hyperbus_ctrl.sv:1544`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_refen_.log`; Fix runs `bug_fix/BUG-009/runs.json`: before `before1/x8-refen` FAIL, after `final/x8-refen` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - The device can be initialized with an incomplete configuration, for example an old latency in CR0, and the CR0 value no longer equals the fields used later. |
| Proposed action | Fix RTL: Start on a rise of en with legal fields, or let hardware clear hr_ctrl.en on a refusal; raise cfg_err for every refused enable. Confirming test: Enable with t_csm = 0, then write t_csm and wait: expect no RESET# activity until en is written again. |
| Conclusion | Refused enable starts later by itself. Each start then needs an explicit software action after the configuration is complete. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A start needs a rise of `hr_ctrl.en` with legal fields; every refused enable sets `cfg_err`; an enable written during a stop is kept until the stop ends (DEC-058). Commit `af7061a`. Runs: before `before1/x8-refen` FAIL, after `final/x8-refen` PASS. |
| Status | Closed |

### BUG-010 Resume after a failed start-up marks the device as initialized

| Field | Value |
|---|---|
| ID | BUG-010 |
| Title | Resume after a failed start-up marks the device as initialized |
| Source ID | `vlsit_impl_2026-12-26.md#PB-10` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `resume` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8cs2_resume_.log:12` |
| Reproduction | The ID0 read of the start-up times out and the controller enters HOLD; software then writes hr_ctrl.resume = 1, or first tries a device command to diagnose the fault. |
| Symptom | HOLD goes straight to READY and line 758 sets reg_init_done = 1, although the start-up never finished; with two chip selects CR0 and CR1 of chip select 1 were never written. In HOLD with init_done = 0, lines 836-841 reject every device command. |
| Expected | REQ-MEM-017 requires the device command port to work in the hold state. init_done means that all initialization commands are complete (section 10.1). |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:681`, `rtl/m_vlsit_hyperbus_ctrl.sv:758`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`. Test result: Two chip selects: a device command in HOLD ends with err. After resume init_done is 1, although chip select 1 has received no register write. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-10; `rtl/m_vlsit_hyperbus_ctrl.sv:681`, `rtl/m_vlsit_hyperbus_ctrl.sv:758`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8cs2_resume_.log`; Fix runs `bug_fix/BUG-010/runs.json`: before `before1/x8cs2-resume` FAIL, after `final/x8cs2-resume` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - AXI traffic runs on a device whose latency register may still hold its default, so data can be wrong; software cannot read ID0 or CR0 to find the cause. |
| Proposed action | Fix RTL: On resume with init_done = 0 return to RST instead of READY, and accept device commands in HOLD whatever init_done is. Confirming test: Time out ID0 of chip select 0 with two chip selects, try a command in HOLD, resume, and check CR0 of chip select 1. |
| Conclusion | Resume after a failed start-up marks the device as initialized. READY is then reached only through a complete start-up, and the command port works in HOLD as required. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A resume with `init_done` = 0 runs the full start-up again, and device commands run in the hold state (DEC-059). Commit `af7061a`. Runs: before `before1/x8cs2-resume` FAIL, after `final/x8cs2-resume` PASS. |
| Status | Closed |

### BUG-011 o_idle misses APB, CSR handshake, command and AXI bridge activity

| Field | Value |
|---|---|
| ID | BUG-011 |
| Title | o_idle misses APB, CSR handshake, command and AXI bridge activity |
| Source ID | `vlsit_impl_2026-12-26.md#PB-11` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `idasync` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8as_idasync_.log:61` |
| Reproduction | PARA_AXI_CLK_ASYNC = 1 with a request already accepted by the bridge but not yet by the frontend; or a CSR write in the APB/core crossing; or hr_cmd.go = 1 before the command starts. |
| Symptom | o_idle uses only init_done, the frontend idle flag and the state of the transaction engine. The AXI bridge, the APB interface and the CSR handshake send no busy signal to the controller, and a pending hr_cmd.go is not included, so o_idle is 1 while accepted work is still under way. |
| Expected | REQ-RST-002 lists the APB bus idle, the CSR handshake, the AXI/core bridge and no device command as conditions of o_idle. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperram_controller.sv:810`, `rtl/m_vlsit_hyperram_controller.sv:590`. Test result: Asynchronous AXI clock: o_idle is 1 after a read was accepted at the port. A reset applied on that o_idle loses the read (0 of 1 responses). The APB, CSR and command terms were not tested one by one. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-11; `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperram_controller.sv:810`, `rtl/m_vlsit_hyperram_controller.sv:590`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8as_idasync_.log`; Fix runs `bug_fix/BUG-011/runs.json`: before `before2/x8async-idasync` FAIL, after `final/x8async-idasync` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - External reset logic that follows REQ-RST-003 can assert the core reset while a request is in the bridge; the AXI manager then never gets a response. |
| Proposed action | Fix RTL: Add empty flags of the bridge FIFOs, the synchronized CSR request/acknowledge state and hr_cmd.go to o_idle. Confirming test: Assert the core reset on the first o_idle after a single AXI request at several clock ratios; check that no accepted request is lost. |
| Conclusion | o_idle misses APB, CSR handshake, command and AXI bridge activity. Every place that can hold accepted work then keeps o_idle low, as the requirement lists. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | `o_idle` covers the AXI clock crossing, the APB transfer and a requested command through two synchronized busy levels (DEC-060, CDC-005). Commit `af7061a`. Runs: before `before2/x8async-idasync` FAIL, after `final/x8async-idasync` PASS. |
| Status | Closed |

### BUG-012 B response and o_idle can come before CS# is high

| Field | Value |
|---|---|
| ID | BUG-012 |
| Title | B response and o_idle can come before CS# is high |
| Source ID | `vlsit_impl_2026-12-26.md#PB-12` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `idle` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_idle_DIV4.log:13` |
| Reproduction | A memory write with ck_div of 4 or more, or a device register write at any ck_div. |
| Symptom | The pins follow the state machine by two CK periods. After END the state is IDLE while the pins still show the last data period with CS# low. The completion pulses start in that period, so with four or more core clocks per CK the B response is given before CS# rises; after a register write o_idle is already 1. |
| Expected | REQ-FUNC-002: B only after the transaction has ended with CS# HIGH. REQ-RST-002: o_idle only when every CS# is HIGH. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperbus_ctrl.sv:1473`, `rtl/m_vlsit_hyperbus_ctrl.sv:1412`. Test result: ck_div = 4 and 8: 10 of 10 B responses come while CS# is low. ck_div = 2: none. After a device register write o_idle rises while CS# is low at every ck_div. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-12; `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperbus_ctrl.sv:1473`, `rtl/m_vlsit_hyperbus_ctrl.sv:1412`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_idle_DIV4.log`; Fix runs `bug_fix/BUG-012/runs.json`: before `before1/x8-idle` FAIL, after `final/x8-idle` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Low - A reset asserted on o_idle can cut the last CK period of a device register write. For memory writes the effect is only that B is early by less than one CK period. |
| Proposed action | Fix RTL: Delay the completion pulses and the idle term by two ticks, or add the pin state of CS# to both conditions. Confirming test: Assertion: at the rise of o_idle and at every B handshake with wr_posted = 0, all o_hb_cs_n bits are 1; run with ck_div 2, 4 and 8. |
| Conclusion | B response and o_idle can come before CS# is high. Completion is then reported from the pins and not from a state that runs ahead of them. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The B response and `o_idle` wait until the CS# pins are HIGH (DEC-060). Commit `af7061a`. Runs: before `before1/x8-idle` FAIL, after `final/x8-idle` PASS. |
| Status | Closed |

### BUG-013 A small t_csm passes cfg_valid but cannot be kept

| Field | Value |
|---|---|
| ID | BUG-013 |
| Title | A small t_csm passes cfg_valid but cannot be kept |
| Source ID | `vlsit_impl_2026-12-26.md#PB-13` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `csmin` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_csmin_CSM10.log:13` |
| Reproduction | t_csm programmed between 1 and the transaction overhead, for example 10 with fixed latency 7 on a slow CK. |
| Symptom | When t_csm is not larger than CSS + 4 + latency, line 1083 forces one data period. CS# then stays low for CSS + CA + latency + data, about 19 periods with the defaults, although the limit is 10. f_cs_valid accepts every value from 1 to 800. |
| Expected | REQ-MEM-003: the CS#-low interval shall never exceed t_csm. REQ-MEM-005 makes 1 to 800 legal, which cannot be satisfied together. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:1082`, `rtl/m_vlsit_hyperbus_ctrl.sv:465`. Test result: t_csm = 1 and 10 give cfg_valid = 1, but CS# stays low for 19 CK. t_csm = 19 is kept. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-13; `rtl/m_vlsit_hyperbus_ctrl.sv:1082`, `rtl/m_vlsit_hyperbus_ctrl.sv:465`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_csmin_CSM10.log`; Fix runs `bug_fix/BUG-013/runs.json`: before `before1/x8-csbad_CSM_19` FAIL, after `final/x8-csbad_CSM_19` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - The refresh limit of the device is exceeded without any flag, so data retention is not guaranteed at low CK frequency. |
| Proposed action | Fix RTL: Require t_csm to be at least CSS + 5 + twice init_lat in f_cs_valid, and change REQ-MEM-005 and TEST-MEM-003 to that range. Confirming test: Program t_csm = 1, 10 and the exact minimum; measure CS# low at the pins and check cfg_valid. |
| Conclusion | A small t_csm passes cfg_valid but cannot be kept. Every accepted configuration then leaves room for at least one data unit inside the limit. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | `t_csm` below max(`t_css`, 1) + 5 + 2 x `init_lat` is refused with `cfg_err` (DEC-061). Commit `af7061a`. Runs: before `before1/x8-csbad_CSM_19` FAIL, after `final/x8-csbad_CSM_19` PASS. |
| Status | Closed |

### BUG-014 Odd-start byte WRAP crosses the group in hybrid mode

| Field | Value |
|---|---|
| ID | BUG-014 |
| Title | Odd-start byte WRAP crosses the group in hybrid mode |
| Source ID | `vlsit_impl_2026-12-26.md#PB-14` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `wrap and oddwr` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_oddwr_BLEN2HYB0.log:12` |
| Reproduction | hr_dN_cfg.hybrid = 0 (hybrid sequence, not the reset value), blen = 16 bytes, and an AXI WRAP of 16 one-byte beats that starts at an odd address. |
| Symptom | The lead pad byte makes the segment nine units although the group has eight. In legacy wrap mode the ninth unit wraps to the first word again and supplies the missing byte. In hybrid mode the device leaves the group after one wrap, so the ninth unit is the first word of the next group. A read returns one wrong byte; a write leaves its own byte unwritten and changes one byte of the next group. |
| Expected | REQ-IF-003: data and byte lanes are unchanged. CR0[2] = 0 selects the hybrid sequence in the x8 datasheets. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:733`, `rtl/m_vlsit_axi4_frontend.sv:734`, `rtl/m_vlsit_axi4_frontend.sv:700`. Test result: Hybrid mode, 16 x 1 byte: all 8 odd starts fail, with one wrong byte per read and two wrong bytes per write. Legacy mode passes. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-14; `rtl/m_vlsit_axi4_frontend.sv:733`, `rtl/m_vlsit_axi4_frontend.sv:734`, `rtl/m_vlsit_axi4_frontend.sv:700`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_oddwr_BLEN2HYB0.log`; Fix runs `bug_fix/BUG-014/runs.json`: before `before/x8-oddwr_BLEN_2_HYB_0` FAIL, after `after_a/x8-oddwr_BLEN_2_HYB_0` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - One wrong byte per read. A write damages two bytes: its own last byte and one byte of the next group. |
| Proposed action | Fix RTL: Do not match a wrap to the device group when the start is odd (use two linear pieces), at least when hybrid = 0. Confirming test: All odd starts of 16 x 1 byte WRAP reads and writes with hybrid = 0 on a model with the hybrid sequence. |
| Conclusion | Odd-start byte WRAP crosses the group in hybrid mode. The split pieces are linear and stay inside the wrap region, so the device burst sequence no longer matters. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A WRAP that starts inside a memory unit is no longer matched and runs as two linear bursts (DEC-054). Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-oddwr_BLEN_2_HYB_0` FAIL, after `after_a/x8-oddwr_BLEN_2_HYB_0` PASS. |
| Status | Closed |

### BUG-015 Long sequential bursts miss the 90 percent target, writes by up to 20 points

| Field | Value |
|---|---|
| ID | BUG-015 |
| Title | Long sequential bursts miss the 90 percent target, writes by up to 20 points |
| Source ID | `vlsit_impl_2026-12-26.md#PB-15`, `vlsit_impl_2026-12-26.md#F-012` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `perf` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_perf_FIX0BYTES256.log:12` |
| Reproduction | x8, 32-bit AXI, variable latency, t_csm = 160, 100 back-to-back sequential bursts with the default 256-byte buffers. |
| Symptom | Reads of 256 bytes: the largest segment is 254 bytes, so each burst is 254 + 2 bytes, and the next segment needs 127 free units that are still reserved; the cost is 144 CK for 128 data CK. Writes of 32 to 128 bytes: the four write entries stay occupied until the merged transaction has ended (line 1182), and a 32-bit beat needs about three core clocks to enter the buffer (line 1271). CS# is then high for 29 CK between transactions, and in 28 of them no segment is ready. |
| Expected | REQ-PERF-002 (hard): at least 90 percent for long sequential requests. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:68`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1271`, `rtl/m_vlsit_axi4_frontend.sv:1182`, `rtl/m_vlsit_hyperbus_ctrl.sv:974`. Test result: Efficiency in percent, read / write: 32 bytes 90.9 / 70.3, 64 bytes 90.4 / 76.6, 128 bytes 90.4 / 76.6, 256 bytes 88.9 / 89.5, 1024 bytes 88.9 / 89.5. With 512-byte buffers 256-byte bursts give 90.3 / 76.6. Fixed latency gives 84.8 / 85.3. Related: F-012: The recorded values are exactly 50.0 percent and 100.0 ns, equal to the limits. The reset default (fixed latency) gives 41.0 percent, 58.2 percent and 135.0 ns. No value is recorded for the 90 percent target of long requests, although TBD-012 is closed; the measurement of this review misses that target (PB-15). |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-15; `rtl/m_vlsit_axi4_frontend.sv:68`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1271`, `rtl/m_vlsit_axi4_frontend.sv:1182`, `rtl/m_vlsit_hyperbus_ctrl.sv:974`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_perf_FIX0BYTES256.log`; Fix runs `bug_fix/BUG-015/runs.json`: before `before2/x8-perf_BYTES_256_FIX_0_MIN_90` FAIL, after `final/x8-perf_BYTES_256_FIX_0_MIN_90` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Medium - A hard performance requirement is missed for 256-byte and 1 KB reads and for writes of every measured size. With the reset default (fixed latency) 256-byte bursts reach about 85 percent. |
| Proposed action | Fix RTL: Reads: enlarge the read buffer to 512 bytes, or reserve space against units that drain (measured: 90.3 percent with 512 bytes). Writes: a larger buffer alone does not help (76.6 percent with 512 bytes). Free the write entry, or accept the next address, before the transaction has ended, and accept one W beat per clock. Also: Record the long-request case, state in the software guide that variable latency is needed, and reopen TBD-012. Confirming test: Cycle count of 100 sequential reads and writes of 64, 128, 256 and 1024 bytes against an independent model. |
| Conclusion | Long sequential bursts miss the 90 percent target, writes by up to 20 points. The following segment is then ready while the current transaction is still open, so the merge can fill the t_csm window. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | Segments are at most half of the buffer and the next one fills while the first drains (DEC-062). Reads 90.2 percent, writes 90.6 percent for 1024 bytes with variable latency. Fixed latency at `t_csm` = 160 reaches 86 percent and cannot reach 90; Section 10.3 says so. Commit `af7061a`. Runs: before `before2/x8-perf_BYTES_256_FIX_0_MIN_90` FAIL, after `final/x8-perf_BYTES_256_FIX_0_MIN_90` PASS. |
| Status | Closed |

### BUG-016 Two rejects in one clock count once

| Field | Value |
|---|---|
| ID | BUG-016 |
| Title | Two rejects in one clock count once |
| Source ID | `vlsit_impl_2026-12-26.md#PB-16` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `errcnt` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_errcnt_.log:13` |
| Reproduction | An AR and an AW request are rejected with the same response code in the same clock. |
| Symptom | The two conditions are combined with OR and the counter adds one, so hr_err_cnt shows one error although two requests were answered with DECERR or SLVERR. The address logs of both channels are still correct. |
| Expected | ERR-001 and ERR-002: each rejected request is counted. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:1610`, `rtl/m_vlsit_axi4_frontend.sv:1615`. Test result: An out-of-range AR and AW in one clock: decerr_cnt = 1 instead of 2. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-16; `rtl/m_vlsit_axi4_frontend.sv:1610`, `rtl/m_vlsit_axi4_frontend.sv:1615`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_errcnt_.log`; Fix runs `bug_fix/BUG-016/runs.json`: before `before1/x8-errcnt` FAIL, after `final/x8-errcnt` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Low - The error statistic is too low by one per coincidence; no data are affected. |
| Proposed action | Fix RTL: Add the two conditions as a two-bit sum and saturate at 16'hFFFF. Confirming test: Drive an out-of-range AR and AW in the same clock and read hr_err_cnt. |
| Conclusion | Two rejects in one clock count once. Each channel then contributes its own increment. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The error counters add both rejects of one clock and saturate. Commit `af7061a`. Runs: before `before1/x8-errcnt` FAIL, after `final/x8-errcnt` PASS. |
| Status | Closed |

### BUG-017 Merged traffic of one direction starves the other direction

| Field | Value |
|---|---|
| ID | BUG-017 |
| Title | Merged traffic of one direction starves the other direction |
| Source ID | `vlsit_impl_2026-12-26.md#PB-17` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `arb` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_arb_ARB1NR400.log:13` |
| Reproduction | hr_ctrl.merge_en = 1 (reset value), a continuous stream of sequential requests in one direction and one waiting request in the other. It occurs in every arbitration mode, including round robin. |
| Symptom | A merge near the limit adds more units than the transaction may still send. When the transaction ends at t_csm, reg_units_left is not 0, so the next pick is the continuation at line 887, which has priority over the arbitration. The continuation merges again, and the cycle repeats. The arbitration is never evaluated and reg_consec stays at 1 (1125-1132), because a merge at 1162 does not count. |
| Expected | REQ-FUNC-003: no starvation in each arbitration mode. ASM-003 and section 10.4: after 8 consecutive segments of the preferred direction one segment of the other direction is served. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_ctrl.sv:881`, `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1125`, `rtl/m_vlsit_hyperbus_ctrl.sv:1162`. Test result: One write against a stream of 32-byte reads: 94 of 100 and 394 of 400 reads are answered before the write, that is until the stream ends, in read priority and also in round robin (94 of 100). With merge_en = 0 only 2 reads pass. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-17; `rtl/m_vlsit_hyperbus_ctrl.sv:881`, `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1125`, `rtl/m_vlsit_hyperbus_ctrl.sv:1162`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_arb_ARB1NR400.log`; Fix runs `bug_fix/BUG-017/runs.json`: before `before/x8-arb_ARB_0` FAIL, after `after_b/x8-arb_ARB_0` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - The waiting request gets no response as long as the stream continues: a write was served only after all 394 later reads. A display or DMA read stream can block CPU writes for an unlimited time. The same priority order also delays device commands and the other chip select (by reading, not tested). |
| Proposed action | Fix RTL: Count merged segments in reg_consec, and refuse a merge when the bound is reached or, in round robin, when the other direction waits. A merge must also not leave a remainder that starts another merge. Confirming test: Sequential 32-byte reads with one waiting write in all three arbitration modes: count the reads served before the write. Repeat with writes as the stream. |
| Conclusion | Merged traffic of one direction starves the other direction. The transaction then ends without a remainder, so the arbitration runs again and serves the waiting direction. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | While the other direction waits, only whole segments that fit are merged; merged segments count for the bound of 8; no merge while a device command waits (DEC-057). Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `before/x8-arb_ARB_0` FAIL, after `after_b/x8-arb_ARB_0` PASS. |
| Status | Closed |

### BUG-018 CK is not centred in the data for ck_div above 2

| Field | Value |
|---|---|
| ID | BUG-018 |
| Title | CK is not centred in the data for ck_div above 2 |
| Source ID | `vlsit_impl_2026-12-26.md#PB-18` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `ckctr` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_ckctr_DIV4.log:13` |
| Reproduction | Any transfer with ck_phase = 0 and ck_div programmed to 4 or more. |
| Symptom | The falling-edge flop delays CK by half a core clock whatever ck_div is. The data half period lasts ck_div / 2 core clocks, so with ck_div = 4 the CK edge comes 25 percent into the data window instead of 50 percent. |
| Expected | REQ-MEM-009: CK edges are centered in the write data of every DDR half period. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_phy.sv:220`, `rtl/m_vlsit_hyperbus_phy.sv:190`. Test result: DQ setup before CK is 1.25 ns at ck_div 2, 4 and 8, while the hold time grows from 1.25 to 3.75 and 8.75 ns. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-18; `rtl/m_vlsit_hyperbus_phy.sv:220`, `rtl/m_vlsit_hyperbus_phy.sv:190`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x8_ckctr_DIV4.log`; Fix runs `bug_fix/BUG-018/runs.json`: before `before1/x8-ckctr_DIV_4` FAIL, after `final/x8-ckctr_DIV_4` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | Low - Setup time stays 1.25 ns at a 400 MHz core clock and does not grow with the slower CK. The device still meets 0.5 ns, but board margin is lower than the specification states. |
| Proposed action | Fix RTL: Delay CK by ck_div / 4 core clocks (rising or falling edge flop by parity), or limit the requirement to ck_div = 2. Confirming test: Measure the DQ to CK offset at the pins for ck_div 2, 4 and 8. |
| Conclusion | CK is not centred in the data for ck_div above 2. The offset then scales with the period and the edge stays in the middle of the window. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | CK is delayed by a quarter of its period for every `ck_div` (DEC-063). Commit `af7061a`. Runs: before `before1/x8-ckctr_DIV_4` FAIL, after `final/x8-ckctr_DIV_4` PASS. |
| Status | Closed |

### BUG-019 Capture overrun flag is not connected

| Field | Value |
|---|---|
| ID | BUG-019 |
| Title | Capture overrun flag is not connected |
| Source ID | `vlsit_impl_2026-12-26.md#PB-19` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | `lint` (review testbench) |
| Seed | not applicable |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/lint_x8_a32_cs1_as0.log:140` |
| Reproduction | The capture ring receives extra RWDS edges, for example from a glitch on the strobe or a wrong tap setting. |
| Symptom | The ring computes o_overrun, but the PHY leaves the port open. The controller takes the next entries as data and no status, interrupt or timeout reports the fault. In normal operation the ring cannot overrun, because the core reads faster than the device writes. |
| Expected | Section 10.4: the ring flags an overrun. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_hyperbus_phy.sv:295`, `rtl/m_vlsit_cap_ring.sv:112`. Test result: No simulation: the open port is visible in the source, and Verilator reports it as an empty pin connection. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-19; `rtl/m_vlsit_hyperbus_phy.sv:295`, `rtl/m_vlsit_cap_ring.sv:112`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/lint_x8_a32_cs1_as0.log`; Fix runs `bug_fix/BUG-019/runs.json`: before `before1/x8-capovr` FAIL, after `final/x8-capovr` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, not simulated) |
| Severity | Low - A strobe fault returns wrong read data with OKAY, which makes board bring-up of the delay tap harder. |
| Proposed action | Fix RTL: Route the flag to a sticky status or interrupt bit, or remove it and the sentence in section 10.4. Confirming test: Inject extra RWDS pulses during a read and check that a status bit or interrupt is raised. |
| Conclusion | Capture overrun flag is not connected. Software then sees that the captured data are not reliable. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The overrun flag of the capture ring sets the new interrupt bit `hr_irq_raw.cap_ovr` (DEC-064). Commit `af7061a`. Runs: before `before1/x8-capovr` FAIL, after `final/x8-capovr` PASS. |
| Status | Closed |

### BUG-020 x16 wrap group is twice as long as the RTL assumes

| Field | Value |
|---|---|
| ID | BUG-020 |
| Title | x16 wrap group is twice as long as the RTL assumes |
| Source ID | `vlsit_impl_2026-12-26.md#PB-20` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL and simulation |
| Testcase | `wrap` (review testbench) |
| Seed | simulator default |
| Log | `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16fa_wrap_BLEN3.log:12` |
| Reproduction | PARA_MEM_DQ_W = 16 and an AXI WRAP burst whose length equals the byte size that the RTL derives from blen, starting inside the group. |
| Symptom | f_blen_bytes returns 128, 64, 16 and 32 bytes for the codes 00, 01, 10 and 11 on both widths. The x16 devices count the burst length in 16-bit words, so the same codes select groups of 256, 128, 32 and 64 bytes. The frontend therefore issues a wrapped burst for a burst that covers only half of the device group. |
| Expected | The wrap group of the device equals the AXI wrap length when a wrapped burst is used (REQ-IF-003, DEC-020). The x16 burst lengths are given in 16-bit words in the S80KS2564 and W958D6NBKX datasheets. |
| Root-cause analysis | Traced by reading: `rtl/m_vlsit_axi4_frontend.sv:525`, `rtl/m_vlsit_axi4_frontend.sv:700`, `rtl/m_vlsit_axi4_frontend.sv:1227`. Test result: Shown in a scratch copy with PB-01 and PB-02 corrected, because the delivered RTL fails before it reaches this case: 7 of 7 non-zero start offsets fail for reads and writes. With the group size corrected as well, the test passes. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 3, PB-20; `rtl/m_vlsit_axi4_frontend.sv:525`, `rtl/m_vlsit_axi4_frontend.sv:700`, `rtl/m_vlsit_axi4_frontend.sv:1227`; `C:/AIUsage/sessions/2026-12-26_hyperram-review/logs/sim_x16fa_wrap_BLEN3.log`; Fix runs `bug_fix/BUG-020/runs.json`: before `pre020/x16-wrap_BLEN_3` FAIL, after `after_a/x16-wrap_BLEN_3` PASS |
| Classification | RTL defect |
| Confidence | FACT (code path traced, reproduced in simulation) |
| Severity | High - Every matching WRAP that does not start at the group boundary returns wrong data or writes to the wrong half of the device group. PB-01 and PB-02 hide this bug today; it appears as soon as they are fixed. |
| Proposed action | Fix RTL: Multiply the four sizes by LPARA_UNIT_BYTES / 2 in f_blen_bytes, and state the group size for x8 and x16 in the CSR workbook and in the specification. Confirming test: x16 model from the datasheet, WRAP reads and writes at every start offset for all four blen codes. |
| Conclusion | x16 wrap group is twice as long as the RTL assumes. The match then compares the AXI wrap with the real group of the device; other lengths use two linear pieces. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The group size is multiplied by 2 on x16. Plan: `review/FIX_PLAN_2026-12-26.md`. Committed on branch `fix/hyperram-critical-high`. Commit `7947ffd`. Runs: before `pre020/x16-wrap_BLEN_3` FAIL, after `after_a/x16-wrap_BLEN_3` PASS. |
| Status | Closed |

### BUG-021 The device models copy the controller, so x16 errors cannot be seen

| Field | Value |
|---|---|
| ID | BUG-021 |
| Title | The device models copy the controller, so x16 errors cannot be seen |
| Source ID | `vlsit_impl_2026-12-26.md#F-001` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | Both x16 models use the 16-bit word address and the register format of the controller. The adapter even says that it follows what the controller sends. A passing x16 run therefore proves only that the RTL agrees with itself, which is why PB-01 and PB-02 stayed hidden. |
| Expected | See §15; verificationm_vlsit_hr_x16_from_x8.sv of the specification. |
| Root-cause analysis | `verification/tests/verificationm_vlsit_hr_x16_from_x8.sv:17`: Both x16 models use the 16-bit word address and the register format of the controller. The adapter even says that it follows what the controller sends. A passing x16 run therefore proves only that the RTL agrees with itself, which is why PB-01 and PB-02 stayed hidden. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-001; `verification/tests/verificationm_vlsit_hr_x16_from_x8.sv`, `verification/tests/verificationm_vlsit_hr_model.sv` |
| Classification | Testbench defect |
| Confidence | FACT (read in the source) |
| Severity | High - The device models copy the controller, so x16 errors cannot be seen |
| Proposed action | Fix setup: Write an x8 and an x16 device model from the datasheets only, and check both with datasheet transaction examples before connecting the RTL. |
| Conclusion | The device models copy the controller, so x16 errors cannot be seen. An independent model gives a second opinion on address unit, register format and burst sequence. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | The copying models and the smoke test are removed. The x8 and x16 model `verification/models/m_vlsit_hr_dev_model.sv`, written from the datasheets, is used by all tests and by the coverage bench. Commit `af7061a`. |
| Status | Closed |

### BUG-022 No verification result can be reproduced from the repository

| Field | Value |
|---|---|
| ID | BUG-022 |
| Title | No verification result can be reproduced from the repository |
| Source ID | `vlsit_impl_2026-12-26.md#F-003` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | Test file names lost their separator, run_cov.sh expects paths and a cov_main.cpp that are not tracked, run_smoke.sh needs an untracked vendor model, and the Makefile target verify only prints a message. .gitignore excludes *.cpp, *.log and *.rpt, so neither the C++ main nor any result is committed. README names results that have no log. |
| Expected | See §15; Makefile; .gitignore of the specification. |
| Root-cause analysis | `Makefile:37`: Test file names lost their separator, run_cov.sh expects paths and a cov_main.cpp that are not tracked, run_smoke.sh needs an untracked vendor model, and the Makefile target verify only prints a message. .gitignore excludes *.cpp, *.log and *.rpt, so neither the C++ main nor any result is committed. README names results that have no log. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-003; `Makefile`, `verification/env/verificationrun_cov.sh`, `verification/env/verificationrun_smoke.sh`, `.gitignore` |
| Classification | Tool or flow issue |
| Confidence | FACT (read in the source) |
| Severity | High - No verification result can be reproduced from the repository |
| Proposed action | Fix setup: Restore the file names, track the needed sources, make one command run the regression, and commit a dated result summary with the RTL commit. |
| Conclusion | No verification result can be reproduced from the repository. Every claim of the README can then be repeated on the delivered RTL. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | File names and paths repaired, all sources tracked by `.gitignore` rules, `make verify` runs the regression, dated result in `verification/docs/regression_2026-12-26.md`. `make verify` was run from start to end; the scripts behind `cov`, `lint`, `rule` and `syn` were run directly. Commit `af7061a`. |
| Status | Closed |

### BUG-023 No SDC, CDC, RDC, lint or synthesis evidence

| Field | Value |
|---|---|
| ID | BUG-023 |
| Title | No SDC, CDC, RDC, lint or synthesis evidence |
| Source ID | `vlsit_impl_2026-12-26.md#F-004` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | The SDC in section 17 is marked as not executable and uses TBD variables. The lint folder is empty; the 61 lint and 31 rule warnings named in the README have no report. The 400 MHz PHY paths and the capture clock have no timing evidence at all. Lint was run during this review: 0 errors and 62 to 66 warnings by configuration, of which 27 are in the RTL of this IP and the others in shared modules. The count differs from the README. No CDC, RDC or timing tool was run. |
| Expected | See §17 lines 802-822; artifacts.json of the specification. |
| Root-cause analysis | `spec/HyperRAM_Controller_Design_Specification.md:802`: The SDC in section 17 is marked as not executable and uses TBD variables. The lint folder is empty; the 61 lint and 31 rule warnings named in the README have no report. The 400 MHz PHY paths and the capture clock have no timing evidence at all. Lint was run during this review: 0 errors and 62 to 66 warnings by configuration, of which 27 are in the RTL of this IP and the others in shared modules. The count differs from the README. No CDC, RDC or timing tool was run. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-004; `spec/HyperRAM_Controller_Design_Specification.md:802`, `lint/.gitkeep` |
| Classification | Constraint defect |
| Confidence | FACT (read in the source) |
| Severity | High - No SDC, CDC, RDC, lint or synthesis evidence |
| Proposed action | Fix SDC: Deliver an executable SDC with CLK-CORE, CLK-CAP and the generated CK, then lint, CDC, RDC and a trial synthesis with dated reports; fix warnings rather than waive them. |
| Conclusion | No SDC, CDC, RDC, lint or synthesis evidence. The clock structure and the half-period CK path become checkable before integration. |
| Engineer Confirmation | Fix SDC |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | Executable `sdc/m_vlsit_hyperram_controller.sdc`; dated reports `lint/lint_2026-12-26.md` and `syn/structure_2026-12-26.md` (lint, trial synthesis, CDC/RDC structure, SDC object check). No sign-off CDC tool and no STA run: no tool or cell library was supplied (TBD-007). Commit `af7061a`. |
| Status | Closed |

### BUG-024 Illegal parameter values are not rejected

| Field | Value |
|---|---|
| ID | BUG-024 |
| Title | Illegal parameter values are not rejected |
| Source ID | `vlsit_impl_2026-12-26.md#F-005` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | Section 8 promises an elaboration-time $error for every parameter outside its range. A search of the whole rtl folder finds no $error. A wrong width, a buffer that is not a power of two or a size that is not a multiple of the page elaborates silently. |
| Expected | See §8 Illegal configurations of the specification. |
| Root-cause analysis | `rtl/m_vlsit_hyperram_controller.sv:21`: Section 8 promises an elaboration-time $error for every parameter outside its range. A search of the whole rtl folder finds no $error. A wrong width, a buffer that is not a power of two or a size that is not a multiple of the page elaborates silently. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-005; `rtl/m_vlsit_hyperram_controller.sv:21`, `spec/HyperRAM_Controller_Design_Specification.md:418`; Fix runs `bug_fix/BUG-024/runs.json`: before `old_elab/elaboration-PARA_NUM_CS_3` FAIL, after `param_check/elaboration-PARA_NUM_CS_3` PASS |
| Classification | RTL defect |
| Confidence | FACT (read in the source) |
| Severity | High - Illegal parameter values are not rejected |
| Proposed action | Fix RTL: Add a generate block with $error checks for all nine parameters and their dependencies, in the project coding style. |
| Conclusion | Illegal parameter values are not rejected. A wrong configuration then stops the build instead of failing in silicon. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | New module `m_vlsit_hyperram_param_chk` stops the elaboration for an illegal value of each of the nine parameters (DEC-066). Check: `verification/env/run_param_check.py`, 20 elaborations. Commit `af7061a`. Runs: before `old_elab/elaboration-PARA_NUM_CS_3` FAIL, after `param_check/elaboration-PARA_NUM_CS_3` PASS. |
| Status | Closed |

### BUG-025 Contradictions inside the specification

| Field | Value |
|---|---|
| ID | BUG-025 |
| Title | Contradictions inside the specification |
| Source ID | `vlsit_impl_2026-12-26.md#F-006` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | REQ-MEM-016 counts a timeout in hr_err_cnt, DEC-047 says it is not counted, and the RTL follows DEC-047. Section 5.3 lets the frontend split at t_csm, DEC-046 gives this to the controller. Section 4 describes request merging as off after reset, while the CSR reset value 0x10 turns it on. PARA_MEM_SIZE_BYTES starts at 1 but must be a multiple of the page. Document paths name reference/md_doc, the files are under research/reference/md_doc. |
| Expected | See §4 line 205; REQ-MEM-016; REQ-CSR-003; §5.3 of the specification. |
| Root-cause analysis | `spec/HyperRAM_Controller_Design_Specification.md:205`: REQ-MEM-016 counts a timeout in hr_err_cnt, DEC-047 says it is not counted, and the RTL follows DEC-047. Section 5.3 lets the frontend split at t_csm, DEC-046 gives this to the controller. Section 4 describes request merging as off after reset, while the CSR reset value 0x10 turns it on. PARA_MEM_SIZE_BYTES starts at 1 but must be a multiple of the page. Document paths name reference/md_doc, the files are under research/reference/md_doc. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-006; `spec/HyperRAM_Controller_Design_Specification.md:205`, `spec/HyperRAM_Controller_Design_Specification.md:178`, `spec/HyperRAM_Controller_Design_Specification.md:231`, `spec/HyperRAM_Controller_Design_Specification.md:958` |
| Classification | Specification defect |
| Confidence | FACT (read in the source) |
| Severity | Medium - Contradictions inside the specification |
| Proposed action | Update document: Correct each sentence to the approved decision and the CSR workbook. |
| Conclusion | Contradictions inside the specification. One reading remains for each behaviour, so RTL and tests can be judged. |
| Engineer Confirmation | Update document |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | Specification 0.5: the reset value of merging, the counters at a timeout, the interrupt events and the split at `t_csm` follow the approved decisions and the workbook. Commit `af7061a`. |
| Status | Closed |

### BUG-026 A posted write can be lost after OKAY

| Field | Value |
|---|---|
| ID | BUG-026 |
| Title | A posted write can be lost after OKAY |
| Source ID | `vlsit_impl_2026-12-26.md#F-007` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | With wr_posted = 1 the B response is OKAY before the data reach the RAM. An abort marks the entry as aborted and drops its data. SLVERR can no longer be returned, and the timeout log describes the read that timed out, not the lost write. |
| Expected | See §10.1 HOLD; REQ-MEM-017 of the specification. |
| Root-cause analysis | `rtl/m_vlsit_axi4_frontend.sv:1548`: With wr_posted = 1 the B response is OKAY before the data reach the RAM. An abort marks the entry as aborted and drops its data. SLVERR can no longer be returned, and the timeout log describes the read that timed out, not the lost write. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-007; `rtl/m_vlsit_axi4_frontend.sv:1137`, `rtl/m_vlsit_axi4_frontend.sv:1548`; Fix runs `bug_fix/BUG-026/runs.json`: before `before2/x8-wrlost` FAIL, after `final/x8-wrlost` PASS |
| Classification | Specification ambiguity |
| Confidence | FACT (read in the source) |
| Severity | Medium - A posted write can be lost after OKAY |
| Proposed action | Update document: State the loss in the specification and add a sticky status or interrupt bit for a posted write that was dropped. |
| Conclusion | A posted write can be lost after OKAY. Software can then reload the data it believed to be stored. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | A posted write that was answered with OKAY and dropped sets the new interrupt bit `hr_irq_raw.wr_lost`; the loss is described in REQ-MEM-017 and ERR-010 (DEC-064). Commit `af7061a`. Runs: before `before2/x8-wrlost` FAIL, after `final/x8-wrlost` PASS. |
| Status | Closed |

### BUG-027 The timeout does not cover all waits that REQ-MEM-016 lists

| Field | Value |
|---|---|
| ID | BUG-027 |
| Title | The timeout does not cover all waits that REQ-MEM-016 lists |
| Source ID | `vlsit_impl_2026-12-26.md#F-008` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | The detector runs only while read units are expected. The RWDS level in the CA phase is sampled once and never waited for, and a write has no check. A device command killed by a timeout sets err but not done, which no text describes. |
| Expected | REQ-MEM-016; RTL line 585 |
| Root-cause analysis | `rtl/m_vlsit_hyperbus_ctrl.sv:585`: The detector runs only while read units are expected. The RWDS level in the CA phase is sampled once and never waited for, and a write has no check. A device command killed by a timeout sets err but not done, which no text describes. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-008; `rtl/m_vlsit_hyperbus_ctrl.sv:585`, `rtl/m_vlsit_hyperbus_ctrl.sv:1557` |
| Classification | Specification ambiguity |
| Confidence | FACT (read in the source) |
| Severity | Medium - The timeout does not cover all waits that REQ-MEM-016 lists |
| Proposed action | Update document: Remove the CA-phase level from the requirement, or define what is measured; describe the end of a killed command. |
| Conclusion | The timeout does not cover all waits that REQ-MEM-016 lists. The requirement then describes a condition that exists and can be tested. |
| Engineer Confirmation | Update document |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | Specification 0.5, DEC-065: the timeout covers the waits for read data only; the RWDS level of the CA phase and writes have no wait; a killed command sets `err` and not `done`. Commit `af7061a`. |
| Status | Closed |

### BUG-028 The file list omits the 000_Common cells

| Field | Value |
|---|---|
| ID | BUG-028 |
| Title | The file list omits the 000_Common cells |
| Source ID | `vlsit_impl_2026-12-26.md#F-010` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | Section 13 says that the list includes the 000_Common modules. The list has no m_vlsit_tie, m_vlsit_clk_inv or synchronizer cell. Verilator with this list alone stops with six missing-module errors; it elaborates once the library cells are added. |
| Expected | See §13 line 664; rtl/filelist.f of the specification. |
| Root-cause analysis | `rtl/filelist.f:1`: Section 13 says that the list includes the 000_Common modules. The list has no m_vlsit_tie, m_vlsit_clk_inv or synchronizer cell. Verilator with this list alone stops with six missing-module errors; it elaborates once the library cells are added. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-010; `rtl/filelist.f`, `rtl/m_vlsit_hyperram_controller.sv:328`, `rtl/m_vlsit_hyperbus_phy.sv:272` |
| Classification | Tool or flow issue |
| Confidence | FACT (read in the source) |
| Severity | Medium - The file list omits the 000_Common cells |
| Proposed action | Fix setup: Add the library files, or a nested library list, and check elaboration in the regression. |
| Conclusion | The file list omits the 000_Common cells. An integrator can then build the IP from the delivered list. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | `rtl/filelist.f` names the cells of 000_Common and elaborates alone; the tests, lint and synthesis use this list only. The list of commit `7947ffd` alone does not elaborate. Commit `af7061a`. |
| Status | Closed |

### BUG-029 DFT, area, power and safety are open

| Field | Value |
|---|---|
| ID | BUG-029 |
| Title | DFT, area, power and safety are open |
| Source ID | `vlsit_impl_2026-12-26.md#F-011` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | Scan architecture, test clocks, area, power and the safety level are all TBD. The IP has a clock derived from an external strobe and an inverted capture clock, which need a test clock path that is not planned. A generic Yosys mapping of the default x8 configuration gives 7,115 flip-flops and 25,280 logic gates before optimization. This is a proxy without a cell library, not an area result. |
| Expected | See §16; §18; PPA-002, PPA-003; TBD-007 of the specification. |
| Root-cause analysis | `spec/HyperRAM_Controller_Design_Specification.md:758`: Scan architecture, test clocks, area, power and the safety level are all TBD. The IP has a clock derived from an external strobe and an inverted capture clock, which need a test clock path that is not planned. A generic Yosys mapping of the default x8 configuration gives 7,115 flip-flops and 25,280 logic gates before optimization. This is a proxy without a cell library, not an area result. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-011; `spec/HyperRAM_Controller_Design_Specification.md:758`, `spec/HyperRAM_Controller_Design_Specification.md:627`, `spec/HyperRAM_Controller_Design_Specification.md:848`; Update 2026-12-26: partly answered in specification 0.5: size from a trial synthesis (`syn/structure_2026-12-26.md`), a DFT proposal for the capture clock (OI-002). Open: DFT method, safety target (OI-003), power and area with a cell library (TBD-007). Fix runs `bug_fix/BUG-029/runs.json`: before `scan_before/x8-scan` FAIL, after `scan_make/x8-scan` PASS |
| Classification | Specification ambiguity |
| Confidence | FACT (read in the source) |
| Severity | High - DFT, area, power and safety are open |
| Proposed action | Update document: Decide the scan clock bypass for i_clk_cap and its inverted copy, and record area and power from a trial synthesis. |
| Conclusion | DFT, area, power and safety are open. The capture domain becomes testable and the integrator can budget the IP. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | New input `i_scan_mode` bypasses the inverter of the capture clock (`m_vlsit_clk_inv_scan`, DEC-067); no safety target (DEC-068); size from a trial synthesis (PPA-002). The scan clock multiplexer, scan insertion and ATPG belong to the SoC. Area in um2 and power stay open under TBD-007 until a cell library is given. Runs: before `scan_before/x8-scan` FAIL, after `scan_make/x8-scan` PASS. Committed on branch `fix/hyperram-critical-high`. Commit `9ed339b`. |
| Status | Closed |

### BUG-030 Tests do not reach the failing scenarios

| Field | Value |
|---|---|
| ID | BUG-030 |
| Title | Tests do not reach the failing scenarios |
| Source ID | `vlsit_impl_2026-12-26.md#F-013` |
| Found on | 2026-12-26 |
| Level | review |
| Found by | implementation review, reading of the RTL |
| Testcase | not applicable |
| Seed | not applicable |
| Log | not run |
| Reproduction | Read the files named under Evidence; no run is needed. |
| Symptom | No testbench file names a TEST ID of section 15. The coverage bench keeps the default t_csm in its WRAP tests, does not overlap several requests of one direction, reads ID and command data without comparing them, and has no checker for tCSM, tCSHI or tRWR. |
| Expected | See §15 TEST tables; tb_hyperram_cov.sv of the specification. |
| Root-cause analysis | `verification/tests/verificationm_vlsit_tb_hyperram_cov.sv:266`: No testbench file names a TEST ID of section 15. The coverage bench keeps the default t_csm in its WRAP tests, does not overlap several requests of one direction, reads ID and command data without comparing them, and has no checker for tCSM, tCSHI or tRWR. |
| Evidence | `review/vlsit_impl_2026-12-26.md`, section 4, F-013; `verification/tests/verificationm_vlsit_tb_hyperram_cov.sv` |
| Classification | Testbench defect |
| Confidence | FACT (read in the source) |
| Severity | High - Tests do not reach the failing scenarios |
| Proposed action | Fix setup: Add the directed tests of the test plan, map them to the TEST IDs, and bind timing assertions to the pins. |
| Conclusion | Tests do not reach the failing scenarios. Each requirement then has a named check that can fail. |
| Engineer Confirmation | Fix setup |
| Engineer | Nguyen Quan |
| Date | 2026-12-26 |
| Resolution | New directed tests for every failing scenario, pin checkers for `t_csm`, `t_cshi`, `t_rwr` and one CS# at a time in every run, and a map of the test IDs in `verification/docs/README.md`. Incomplete and missing tests are named there; no formal run. Commit `af7061a`. |
| Status | Closed |

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.

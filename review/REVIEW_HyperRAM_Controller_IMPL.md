# Implementation review — HyperRAM_Controller / Đánh giá triển khai — HyperRAM_Controller

| Field / Trường | Value / Giá trị |
|---|---|
| IP | HyperRAM_Controller |
| Specification reviewed | `spec/HyperRAM_Controller_Design_Specification.md` |
| Revision and date | repository commit `c3f7be7` |
| Reviewer | Claude Opus 5.6 (AI agent) |
| Review date | 2026-12-26 |
| Verdict / Kết luận | Not ready (2.17 of 5) |

## 1. Executive summary / Tóm tắt điều hành

**EN.** The IP is an AXI4 to HyperBus controller for x8 and x16 HyperRAM with an APB4 register port. The x8 encoding, the port list and most timing rules agree with the specification and the datasheets. The verdict is Not ready, for two reasons. First, the x16 profile sends a wrong memory address and a wrong register format, which puts the device into Deep Power Down during start-up. Second, no verification, lint, CDC or timing result can be reproduced from the repository. Seven more High bugs hang the bus, corrupt data or starve one direction in narrower cases. The approved test plan reproduced 19 of the 20 potential bugs; basic and random x8 traffic passes. The first actions are the x16 fix with its specification, independent device models, and the fixes of PB-03 to PB-06 and PB-17. Details of each bug are in `vlsit_impl_2026-12-26.md`.

**VI.** IP là controller AXI4 sang HyperBus cho HyperRAM x8 và x16, có cổng thanh ghi APB4. Mã hóa x8, danh sách port và phần lớn quy tắc timing khớp với đặc tả và datasheet. Kết luận là Not ready, vì hai lý do. Thứ nhất, cấu hình x16 gửi sai địa chỉ bộ nhớ và sai định dạng thanh ghi, khiến thiết bị vào Deep Power Down khi khởi động. Thứ hai, không thể tái lập kết quả kiểm chứng, lint, CDC hay timing nào từ repo. Bảy bug mức High khác gây treo bus, sai dữ liệu hoặc bỏ đói một chiều trong các trường hợp hẹp hơn. Kế hoạch test đã duyệt tái hiện được 19 trong 20 bug tiềm tàng; lưu lượng x8 cơ bản và ngẫu nhiên đều đạt. Việc cần làm trước là sửa x16 kèm đặc tả, viết model thiết bị độc lập, và sửa PB-03 đến PB-06 cùng PB-17. Chi tiết từng bug nằm trong `vlsit_impl_2026-12-26.md`.

### 1.1 Top findings / Phát hiện quan trọng nhất

| ID | Severity | Area | Finding (EN) | Phát hiện (VI) | Locator |
|---|---|---|---|---|---|
| PB-01 | Blocker | interfaces | FACT: x16 memory address sent in 16-bit words instead of 32-bit double words | Địa chỉ bộ nhớ x16 gửi theo word 16 bit thay vì double word 32 bit | line `rtl/m_vlsit_hyperbus_ctrl.sv:932` |
| PB-02 | Blocker | interfaces | FACT: x16 register writes and reads use the wrong byte format | Ghi và đọc thanh ghi x16 sai định dạng byte | line `rtl/m_vlsit_hyperbus_ctrl.sv:1255` |
| PB-04 | Major | functions | FACT: Deadlock when a device command is pending while the controller stops | Treo khi còn lệnh thiết bị chờ trong lúc controller dừng | line `rtl/m_vlsit_hyperbus_ctrl.sv:831` |
| PB-03 | Major | functions | FACT: Wrapped segment continues at a linear address after a t_csm split | Segment wrap tiếp tục bằng địa chỉ tuyến tính sau khi bị cắt bởi t_csm | line `rtl/m_vlsit_hyperbus_ctrl.sv:887` |
| F-001 | Major | verification_quality | FACT: The device models copy the controller, so x16 errors cannot be seen | Model thiết bị sao chép giả định của controller nên không thể phát hiện lỗi x16 | §15; verificationm_vlsit_hr_x16_from_x8.sv |

### 1.2 Findings register / Sổ xác nhận phát hiện

**EN.** One row per finding and per potential bug. The engineer replaces `Pending` with `Fix RTL`, `Update document`, `Waive` or `Need more info` and fills the last three columns.

**VI.** Mỗi phát hiện và mỗi bug tiềm tàng một dòng. Kỹ sư thay `Pending` bằng quyết định của mình và điền ba cột cuối.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| PB-01 | Blocker | x16 memory address sent in 16-bit words instead of 32-bit double words | `rtl/m_vlsit_hyperbus_ctrl.sv:932` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-001/runs.json` |
| PB-02 | Blocker | x16 register writes and reads use the wrong byte format | `rtl/m_vlsit_hyperbus_ctrl.sv:1255` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-002/runs.json` |
| PB-03 | Major | Wrapped segment continues at a linear address after a t_csm split | `rtl/m_vlsit_hyperbus_ctrl.sv:887` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-003/runs.json` |
| PB-04 | Major | Deadlock when a device command is pending while the controller stops | `rtl/m_vlsit_hyperbus_ctrl.sv:831` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-004/runs.json` |
| PB-05 | Major | Read splitter pointer is lost when an abort meets a rejected read | `rtl/m_vlsit_axi4_frontend.sv:695` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-005/runs.json` |
| PB-06 | Major | A 128-byte wrap hangs with 64-byte buffers | `rtl/m_vlsit_axi4_frontend.sv:518` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-006/runs.json` |
| PB-07 | Major | RWDS latency indication sampled before the ISSI device guarantees it | `rtl/m_vlsit_hyperbus_phy.sv:233` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-007/runs.json` |
| PB-08 | Minor | First timeout of the first start-up is treated as the second one | `rtl/m_vlsit_hyperbus_ctrl.sv:773` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-008/runs.json` |
| PB-09 | Minor | Refused enable starts later by itself | `rtl/m_vlsit_hyperbus_ctrl.sv:708` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-009/runs.json` |
| PB-10 | Minor | Resume after a failed start-up marks the device as initialized | `rtl/m_vlsit_hyperbus_ctrl.sv:681` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-010/runs.json` |
| PB-11 | Minor | o_idle misses APB, CSR handshake, command and AXI bridge activity | `rtl/m_vlsit_hyperbus_ctrl.sv:794` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-011/runs.json` |
| PB-12 | Observation | B response and o_idle can come before CS# is high | `rtl/m_vlsit_hyperbus_ctrl.sv:794` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-012/runs.json` |
| PB-13 | Minor | A small t_csm passes cfg_valid but cannot be kept | `rtl/m_vlsit_hyperbus_ctrl.sv:1082` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-013/runs.json` |
| PB-14 | Minor | Odd-start byte WRAP crosses the group in hybrid mode | `rtl/m_vlsit_axi4_frontend.sv:733` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-014/runs.json` |
| PB-15 | Major | Long sequential bursts miss the 90 percent target, writes by up to 20 points | `rtl/m_vlsit_axi4_frontend.sv:68` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-015/runs.json` |
| PB-16 | Observation | Two rejects in one clock count once | `rtl/m_vlsit_axi4_frontend.sv:1610` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-016/runs.json` |
| PB-17 | Major | Merged traffic of one direction starves the other direction | `rtl/m_vlsit_hyperbus_ctrl.sv:881` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-017/runs.json` |
| PB-18 | Observation | CK is not centred in the data for ck_div above 2 | `rtl/m_vlsit_hyperbus_phy.sv:220` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-018/runs.json` |
| PB-19 | Observation | Capture overrun flag is not connected | `rtl/m_vlsit_hyperbus_phy.sv:295` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-019/runs.json` |
| PB-20 | Major | x16 wrap group is twice as long as the RTL assumes | `rtl/m_vlsit_axi4_frontend.sv:525` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-020/runs.json` |
| F-001 | Major | The device models copy the controller, so x16 errors cannot be seen | §15; verificationm_vlsit_hr_x16_from_x8.sv | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-021 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-002 | Blocker | The x16 address unit and register byte order are not specified | §9 line 421; DEC-037 | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.4, DEC-053 |
| F-003 | Major | No verification result can be reproduced from the repository | §15; Makefile; .gitignore | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-022 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-004 | Major | No SDC, CDC, RDC, lint or synthesis evidence | §17 lines 802-822; artifacts.json | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-023 in `bug_report/`: Fix SDC, done on branch `fix/hyperram-critical-high` |
| F-005 | Major | Illegal parameter values are not rejected | §8 Illegal configurations | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-024 in `bug_report/`: fixed on branch `fix/hyperram-critical-high` |
| F-006 | Minor | Contradictions inside the specification | §4 line 205; REQ-MEM-016; REQ-CSR-003; §5.3 | fix | Update document | Nguyen Quan | 2026-12-26 | BUG-025 in `bug_report/`: Update document, done on branch `fix/hyperram-critical-high` |
| F-007 | Minor | A posted write can be lost after OKAY | §10.1 HOLD; REQ-MEM-017 | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-026 in `bug_report/`: fixed on branch `fix/hyperram-critical-high` |
| F-008 | Minor | The timeout does not cover all waits that REQ-MEM-016 lists | REQ-MEM-016; RTL line 585 | fix | Update document | Nguyen Quan | 2026-12-26 | BUG-027 in `bug_report/`: Update document, done on branch `fix/hyperram-critical-high` |
| F-009 | Minor | RWDS is sampled by a single flop | §6.2 i_hb_rwds; PHY line 233 | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.5, section 17.1.3 and SDC: timed path, one stable sample |
| F-010 | Minor | The file list omits the 000_Common cells | §13 line 664; rtl/filelist.f | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-028 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-011 | Major | DFT, area, power and safety are open | §16; §18; PPA-002, PPA-003; TBD-007 | fix | Pending |  |  |  |
| F-012 | Minor | Performance has zero margin and one figure is not recorded | §10.3 line 485; TBD-012 line 973 | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.5, section 10.3 and TBD-012: measured figures and margin |
| F-013 | Major | Tests do not reach the failing scenarios | §15 TEST tables; tb_hyperram_cov.sv | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-030 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-014 | Observation | Market comparison has no external source | §1; section 3 (no external source) | none | Pending |  |  |  |

## 2. Scorecard / Bảng điểm

**EN.** The lowest scores are the x16 interface and the areas without any evidence: SDC, area and power, DFT and verification.

**VI.** Điểm thấp nhất thuộc về giao diện x16 và các mảng không có bằng chứng: SDC, diện tích và công suất, DFT và kiểm chứng.

| Area | Weight | Score | Justification |
|---|---:|---:|---|
| application_fit | 1.0 | 3 | x8 targets fit; both x16 targets are unusable (PB-01, PB-02) |
| features | 1.0 | 3 | All listed features exist in RTL, but the x16 width does not work and automatic recovery fails on the first start-up (PB-08) |
| functions | 1.5 | 2 | Several High defects in wrap splitting, stop and abort (PB-03, PB-04, PB-05) |
| interfaces | 1.5 | 1 | Two Critical x16 defects, the wrong x16 wrap group and the missing x16 contract (PB-01, PB-02, PB-20, F-002) |
| clock_reset_cdc | 1.5 | 2 | Structure is sound by reading; RWDS sample point and o_idle are defective and no CDC or RDC run exists |
| parameters | 1.0 | 2 | No parameter check (F-005) and a legal buffer size that hangs (PB-06) |
| data_representation | 0.5 | 4 | x8 byte order is correct; one corner case in hybrid wrap (PB-14) |
| asic_feasibility | 1.5 | 2 | No latch in four elaborated configurations and lint without errors, but no timing or library synthesis (F-004) |
| sdc_timing | 1.5 | 1 | No executable SDC and no timing report (F-004) |
| area_power | 1.0 | 1 | No area or power result exists; only a proxy gate count (F-011) |
| performance | 1.5 | 2 | Long sequential requests miss the hard target (PB-15) and a merged stream starves the other direction (PB-17) |
| software_ease | 1.0 | 4 | Clear CSR map; enable and resume behaviour can surprise software (PB-09, PB-10) |
| dft | 1.0 | 1 | Open by the specification; the strobe clock has no test path (F-011) |
| security_ras | 1.0 | 3 | Timeout detection exists; a lost posted write is silent and no safety level is set |
| verification_quality | 1.5 | 1 | No reproducible result and models that copy the design (F-001, F-003, F-013) |
| documentation | 0.5 | 4 | Detailed and traceable, with several contradictions (F-006) |
| integration_effort | 1.0 | 4 | Ports match exactly; the file list is incomplete (F-010) |
| market_position | 1.0 | 3 | Not assessed against an external source; neutral score |
| **Weighted** | **20.5** | **2.17** | **Verdict: Not ready** |

## 3. Application fit / Phù hợp ứng dụng

**EN.** The IP connects an AXI4 system to one or two HyperRAM devices on x8 or x16 pads. The feature set suits boot code, frame buffers and cache refill. The three x8 targets are served by the encoding of the RTL. The two x16 targets are not usable because of PB-01 and PB-02.

**VI.** IP nối hệ thống AXI4 với một hoặc hai HyperRAM x8 hoặc x16. Bộ tính năng phù hợp cho boot code, frame buffer và nạp cache. Ba thiết bị x8 được mã hóa đúng. Hai thiết bị x16 chưa dùng được vì PB-01 và PB-02.

## 4. Features / Tính năng

**EN.** Every feature of section 3 has RTL behind it: two chip selects, fixed and variable latency, merging, posted writes, device commands and timeout recovery. The automatic recovery does not cover a timeout of the first start-up.

**VI.** Mọi tính năng ở mục 3 đều có RTL: hai chip select, latency cố định và thay đổi, gộp request, posted write, lệnh thiết bị và phục hồi timeout. Phục hồi tự động không hoạt động cho timeout ở lần khởi động đầu.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-08 | Minor | line `rtl/m_vlsit_hyperbus_ctrl.sv:773` | FACT: First timeout of the first start-up is treated as the second one. The automatic recovery that software selected does not work for the most likely case, a device that is slow at power-up. Software must resume by hand. | Timeout đầu tiên của lần khởi động đầu bị coi là lần thứ hai | Write reg_reinit only on the entry into RST (current state not RST), and keep its value while the state stays in RST. |

## 5. Functions and cycle behaviour / Chức năng và hành vi theo chu kỳ

**EN.** The CS# gap, the write recovery, the latency count, the read-after-write hazard and the merge arithmetic agree with the specification. The defects sit where two mechanisms meet: wrap with the t_csm split, stop with a pending command, and abort with a rejected read.

**VI.** Khoảng nghỉ CS#, thời gian phục hồi ghi, số đếm latency, kiểm tra đọc sau ghi và phép tính gộp đều khớp đặc tả. Lỗi nằm ở chỗ hai cơ chế gặp nhau: wrap với cắt theo t_csm, dừng với lệnh đang chờ, abort với read bị từ chối.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-03 | Major | line `rtl/m_vlsit_hyperbus_ctrl.sv:887` | FACT: Wrapped segment continues at a linear address after a t_csm split. A read returns wrong data; a write corrupts memory after the wrap group and leaves the intended bytes unwritten. No error is reported. | Segment wrap tiếp tục bằng địa chỉ tuyến tính sau khi bị cắt bởi t_csm | When a wrapped segment does not fit reg_dmax, wrap the continuation address inside the group (keep the group mask with the segment) and issue it linear up to the start address; or split it in the frontend when it cannot fit. |
| PB-04 | Major | line `rtl/m_vlsit_hyperbus_ctrl.sv:831` | FACT: Deadlock when a device command is pending while the controller stops. AXI transactions hang and the controller never stops until software writes hr_cmd.go back to 0. A CPU that runs from the HyperRAM cannot recover. | Treo khi còn lệnh thiết bị chờ trong lúc controller dừng | Reject a pending command in STOP (add the STOP state to w_cmd_reject) and remove ~i_cmd_go from w_mode_ok_seg while in STOP. |
| PB-05 | Major | line `rtl/m_vlsit_axi4_frontend.sv:695` | FACT: Read splitter pointer is lost when an abort meets a rejected read. After recovery a manager with fewer than four outstanding reads hangs. With four, the first segment issued belongs to the fourth read and its data are returned to the first one. | Mất con trỏ bộ chia đọc khi abort trùng với read bị từ chối | Advance reg_rq_sp in the abort branch when w_rs_skip is 1, or block w_rs_skip while i_abort is 1. |
| PB-12 | Observation | line `rtl/m_vlsit_hyperbus_ctrl.sv:794` | FACT: B response and o_idle can come before CS# is high. A reset asserted on o_idle can cut the last CK period of a device register write. For memory writes the effect is only that B is early by less than one CK period. | B và o_idle có thể xuất hiện trước khi CS# lên mức cao | Delay the completion pulses and the idle term by two ticks, or add the pin state of CS# to both conditions. |
| PB-13 | Minor | line `rtl/m_vlsit_hyperbus_ctrl.sv:1082` | FACT: A small t_csm passes cfg_valid but cannot be kept. The refresh limit of the device is exceeded without any flag, so data retention is not guaranteed at low CK frequency. | t_csm nhỏ được cfg_valid chấp nhận nhưng không thể tuân thủ | Require t_csm to be at least CSS + 5 + twice init_lat in f_cs_valid, and change REQ-MEM-005 and TEST-MEM-003 to that range. |
| PB-16 | Observation | line `rtl/m_vlsit_axi4_frontend.sv:1610` | FACT: Two rejects in one clock count once. The error statistic is too low by one per coincidence; no data are affected. | Hai lỗi trong cùng một clock chỉ đếm một lần | Add the two conditions as a two-bit sum and saturate at 16'hFFFF. |
| F-008 | Minor | REQ-MEM-016; RTL line 585 | FACT: The detector runs only while read units are expected. The RWDS level in the CA phase is sampled once and never waited for, and a write has no check. A device command killed by a timeout sets err but not done, which no text describes. | Timeout không bao phủ mọi khoảng chờ mà REQ-MEM-016 liệt kê | Remove the CA-phase level from the requirement, or define what is measured; describe the end of a killed command. |

## 6. Interfaces and protocol / Giao diện và giao thức

**EN.** All 60 top-level ports agree with section 6.2 in name, direction and width. AXI4 and APB4 behaviour reads as correct. On HyperBus the x8 command, address and register encoding follows the datasheets. On x16 the address unit, the register byte order and the wrap group size are wrong, and the specification does not define them.

**VI.** Cả 60 port ở top khớp mục 6.2 về tên, hướng và độ rộng. AXI4 và APB4 đọc thấy đúng. Trên HyperBus, mã hóa x8 theo đúng datasheet. Với x16, đơn vị địa chỉ, thứ tự byte thanh ghi và kích thước nhóm wrap bị sai, và đặc tả cũng không định nghĩa.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-01 | Blocker | line `rtl/m_vlsit_hyperbus_ctrl.sv:932` | FACT: x16 memory address sent in 16-bit words instead of 32-bit double words. Reads that do not start where the write started return wrong data, writes overlap other data, and the upper half of the 32 MB aperture leaves the device range. The x16 profile is unusable. | Địa chỉ bộ nhớ x16 gửi theo word 16 bit thay vì double word 32 bit | Shift the byte address by $clog2(LPARA_UNIT_B) instead of 1, advance reg_waddr by one per unit, scale w_nxt_baddr and the timeout log address, and make the frontend align segments to LPARA_UNIT_BYTES with up to 3 lead pad bytes. The controller part alone was tried in a scratch copy: aligned traffic passes, but reads that start at byte 2 or 3 of a double word still fail, so the frontend part is needed as well. |
| PB-02 | Blocker | line `rtl/m_vlsit_hyperbus_ctrl.sv:1255` | FACT: x16 register writes and reads use the wrong byte format. With the reset values the CR0 write of the start-up sequence puts the x16 device into Deep Power Down; ID0 and every register read return wrong data. | Ghi và đọc thanh ghi x16 sai định dạng byte | On x16 drive reg_wdata[15:8] on DQ[7:0] of beat A and reg_wdata[7:0] on DQ[7:0] of beat B; assemble w_word_in from i_cap_data[7:0] and i_cap_data[23:16]. |
| PB-20 | Major | line `rtl/m_vlsit_axi4_frontend.sv:525` | FACT: x16 wrap group is twice as long as the RTL assumes. Every matching WRAP that does not start at the group boundary returns wrong data or writes to the wrong half of the device group. PB-01 and PB-02 hide this bug today; it appears as soon as they are fixed. | Nhóm wrap của thiết bị x16 dài gấp đôi giá trị RTL giả định | Multiply the four sizes by LPARA_UNIT_BYTES / 2 in f_blen_bytes, and state the group size for x8 and x16 in the CSR workbook and in the specification. |
| F-002 | Blocker | §9 line 421; DEC-037 | FACT: The table refers the x16 CA layout to DEC-037, and DEC-037 defines only the length of the CA. Nothing states that the x16 devices address 32-bit double words or that register data use DQ[7:0] only. The RTL follows the missing text and is wrong (PB-01, PB-02). | Đặc tả không nêu đơn vị địa chỉ x16 và thứ tự byte thanh ghi | Add an x16 CA table, the address unit, the register data format and the 4-byte alignment rule to sections 6.3 and 9, with the datasheet clause. |

## 7. Clock, reset and CDC / Clock, reset và CDC

**EN.** The crossings use a Gray pointer ring, a level handshake and library synchronizers, which is a sound structure. RWDS in the CA phase is sampled by one flop, 7.5 ns after CS# falls, which is too early for the ISSI device. o_idle does not cover every place that holds work. No CDC or RDC run exists.

**VI.** Các điểm crossing dùng vòng con trỏ Gray, bắt tay theo mức và cell đồng bộ của thư viện, cấu trúc hợp lý. RWDS trong pha CA chỉ qua một flop và được lấy mẫu 7,5 ns sau khi CS# xuống thấp, quá sớm với ISSI. o_idle không bao phủ mọi nơi còn giữ công việc. Chưa có kết quả CDC hay RDC.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-07 | Major | line `rtl/m_vlsit_hyperbus_phy.sv:233` | FACT: RWDS latency indication sampled before the ISSI device guarantees it. The controller sends write data while the device is still in its additional latency, so the write is lost or lands at a wrong address; a read gets too few CK periods and times out. | Lấy mẫu RWDS báo latency trước khi thiết bị ISSI bảo đảm hợp lệ | Take the RWDS sample later (for example at the last tick of the latency decision, with the count corrected), or require t_css of 2 or more for the ISSI device. With t_css = 2 the sample is at 12.5 ns, which leaves 0.5 ns before pad delays, so t_css = 3 is the safer setting. |
| PB-11 | Minor | line `rtl/m_vlsit_hyperbus_ctrl.sv:794` | FACT: o_idle misses APB, CSR handshake, command and AXI bridge activity. External reset logic that follows REQ-RST-003 can assert the core reset while a request is in the bridge; the AXI manager then never gets a response. | o_idle thiếu điều kiện APB, bắt tay CSR, lệnh thiết bị và cầu AXI | Add empty flags of the bridge FIFOs, the synchronized CSR request/acknowledge state and hr_cmd.go to o_idle. |
| F-009 | Minor | §6.2 i_hb_rwds; PHY line 233 | FACT: The RWDS level comes from the device after a delay that is not related to the core clock. One flop samples it, and the value decides the latency. With 5 ns tDSV the margin is 2.5 ns before pad delays; no constraint in section 17 covers it. The simulation confirms the sample point: tDSV of 7 ns passes and 8 ns fails with t_css = 1. | RWDS được lấy mẫu bằng một flop duy nhất | Define the sample point and an input delay constraint, or use a synchronizer cell and sample one core clock later in the CA phase. |

## 8. Parameters and data / Tham số và biểu diễn dữ liệu

**EN.** The nine parameters have the specified defaults. Illegal values are not rejected, and the legal 64-byte buffer hangs with a 128-byte wrap. The x8 byte order is correct; the hybrid wrap has one corner case.

**VI.** Chín tham số có giá trị mặc định đúng đặc tả. Giá trị không hợp lệ không bị từ chối, và buffer 64 byte hợp lệ bị treo với wrap 128 byte. Thứ tự byte x8 đúng; hybrid wrap có một trường hợp biên.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-06 | Major | line `rtl/m_vlsit_axi4_frontend.sv:518` | FACT: A 128-byte wrap hangs with 64-byte buffers. The AXI request never completes and every later request behind it is blocked, in a configuration that the specification allows. | Wrap 128 byte bị treo khi buffer chỉ có 64 byte | Treat a wrap as matching only when its units fit the buffer; otherwise use the two linear pieces. Alternatively raise the minimum buffer size to 128 bytes in the parameter check and in section 8. |
| PB-14 | Minor | line `rtl/m_vlsit_axi4_frontend.sv:733` | FACT: Odd-start byte WRAP crosses the group in hybrid mode. One wrong byte per read. A write damages two bytes: its own last byte and one byte of the next group. | WRAP byte bắt đầu lẻ vượt khỏi nhóm ở chế độ hybrid | Do not match a wrap to the device group when the start is odd (use two linear pieces), at least when hybrid = 0. |
| F-005 | Major | §8 Illegal configurations | FACT: Section 8 promises an elaboration-time $error for every parameter outside its range. A search of the whole rtl folder finds no $error. A wrong width, a buffer that is not a power of two or a size that is not a multiple of the page elaborates silently. | Giá trị tham số không hợp lệ không bị từ chối | Add a generate block with $error checks for all nine parameters and their dependencies, in the project coding style. |

## 9. ASIC feasibility / Khả thi ASIC

**EN.** The structural script found no latch and no incomplete case. All pins are launched from flops; CK also passes a static phase multiplexer. The two High reports of the script on the register file are false positives, because the drivers are in exclusive generate branches. Yosys finds no latch in four configurations, and Verilator gives 0 errors. No library synthesis was run.

**VI.** Script cấu trúc không tìm thấy latch hay case thiếu nhánh. Mọi chân đều xuất phát từ flop; CK đi thêm qua một mux chọn pha tĩnh. Hai báo cáo High của script ở register file là báo động giả vì hai nguồn nằm ở hai nhánh generate loại trừ nhau. Yosys không thấy latch ở bốn cấu hình, và Verilator báo 0 lỗi. Chưa tổng hợp với thư viện cell.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-18 | Observation | line `rtl/m_vlsit_hyperbus_phy.sv:220` | FACT: CK is not centred in the data for ck_div above 2. Setup time stays 1.25 ns at a 400 MHz core clock and does not grow with the slower CK. The device still meets 0.5 ns, but board margin is lower than the specification states. | CK không nằm giữa dữ liệu khi ck_div lớn hơn 2 | Delay CK by ck_div / 4 core clocks (rising or falling edge flop by parity), or limit the requirement to ck_div = 2. |

## 10. SDC and timing / SDC và timing

**EN.** Section 17 gives an illustrative SDC only. The half-period path to CK, the capture clock and the RWDS sample have no constraint, so the 400 MHz core clock has no evidence.

**VI.** Mục 17 chỉ có SDC minh họa. Đường nửa chu kỳ tới CK, clock bắt dữ liệu và mẫu RWDS chưa có ràng buộc, nên chưa có bằng chứng cho core clock 400 MHz.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-004 | Major | §17 lines 802-822; artifacts.json | FACT: The SDC in section 17 is marked as not executable and uses TBD variables. The lint folder is empty; the 61 lint and 31 rule warnings named in the README have no report. The 400 MHz PHY paths and the capture clock have no timing evidence at all. Lint was run during this review: 0 errors and 62 to 66 warnings by configuration, of which 27 are in the RTL of this IP and the others in shared modules. The count differs from the README. No CDC, RDC or timing tool was run. | Không có bằng chứng SDC, CDC, RDC, lint hay tổng hợp | Deliver an executable SDC with CLK-CORE, CLK-CAP and the generated CK, then lint, CDC, RDC and a trial synthesis with dated reports; fix warnings rather than waive them. |

## 11. Area and power / Diện tích và công suất

**EN.** PPA-002 and PPA-003 are open (TBD-007). The default buffers hold 512 data bytes in flops, that is 4,096 of the 7,115 flip-flops that Yosys maps for the default x8 configuration (proxy). The gap is recorded under F-011.

**VI.** PPA-002 và PPA-003 còn mở (TBD-007). Hai buffer mặc định chứa 512 byte dữ liệu bằng flop, tức 4.096 trong 7.115 flip-flop mà Yosys ánh xạ cho cấu hình x8 mặc định (số liệu gần đúng). Khoảng trống này được ghi ở F-011.

## 12. Performance and throughput / Hiệu năng và thông lượng

**EN.** A cycle count from the RTL gives 32 and 48 CK for 32-byte and 64-byte reads in variable latency, which equals the recorded 50.0 and 66.7 percent. In simulation sequential 256-byte reads reach 88.9 percent, and sequential writes reach 70 to 90 percent, below the hard 90 percent. A merged stream in one direction starves the other direction. Fixed latency, the reset default, misses the short-request limits.

**VI.** Đếm chu kỳ từ RTL cho 32 và 48 CK với đọc 32 và 64 byte ở latency thay đổi, đúng bằng 50,0 và 66,7 phần trăm đã ghi. Khi mô phỏng, đọc tuần tự 256 byte đạt 88,9 phần trăm và ghi tuần tự đạt 70 đến 90 phần trăm, dưới mức bắt buộc 90. Luồng request được gộp ở một chiều làm chiều kia bị bỏ đói. Latency cố định (mặc định sau reset) không đạt giới hạn cho request ngắn.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-15 | Major | line `rtl/m_vlsit_axi4_frontend.sv:68` | FACT: Long sequential bursts miss the 90 percent target, writes by up to 20 points. A hard performance requirement is missed for 256-byte and 1 KB reads and for writes of every measured size. With the reset default (fixed latency) 256-byte bursts reach about 85 percent. | Burst tuần tự dài không đạt mục tiêu 90 phần trăm, chiều ghi thiếu tới 20 điểm | Reads: enlarge the read buffer to 512 bytes, or reserve space against units that drain (measured: 90.3 percent with 512 bytes). Writes: a larger buffer alone does not help (76.6 percent with 512 bytes). Free the write entry, or accept the next address, before the transaction has ended, and accept one W beat per clock. |
| PB-17 | Major | line `rtl/m_vlsit_hyperbus_ctrl.sv:881` | FACT: Merged traffic of one direction starves the other direction. The waiting request gets no response as long as the stream continues: a write was served only after all 394 later reads. A display or DMA read stream can block CPU writes for an unlimited time. The same priority order also delays device commands and the other chip select (by reading, not tested). | Luồng request được gộp ở một chiều làm chiều kia bị bỏ đói | Count merged segments in reg_consec, and refuse a merge when the bound is reached or, in round robin, when the other direction waits. A merge must also not leave a remainder that starts another merge. |
| F-012 | Minor | §10.3 line 485; TBD-012 line 973 | FACT: The recorded values are exactly 50.0 percent and 100.0 ns, equal to the limits. The reset default (fixed latency) gives 41.0 percent, 58.2 percent and 135.0 ns. No value is recorded for the 90 percent target of long requests, although TBD-012 is closed; the measurement of this review misses that target (PB-15). | Hiệu năng không có dự phòng và thiếu một số đo | Record the long-request case, state in the software guide that variable latency is needed, and reopen TBD-012. |

## 13. Software and application ease / Dễ lập trình và ứng dụng

**EN.** The CSR map is regular and the interrupt model is simple. Software must know two traps: a refused enable starts later by itself, and resume after a failed start-up reports an initialized device.

**VI.** Bản đồ CSR đều đặn và mô hình ngắt đơn giản. Phần mềm phải biết hai bẫy: enable bị từ chối sẽ tự chạy về sau, và resume sau khi khởi động lỗi vẫn báo thiết bị đã khởi tạo.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-09 | Minor | line `rtl/m_vlsit_hyperbus_ctrl.sv:708` | FACT: Refused enable starts later by itself. The device can be initialized with an incomplete configuration, for example an old latency in CR0, and the CR0 value no longer equals the fields used later. | Lệnh enable đã bị từ chối tự khởi động về sau | Start on a rise of en with legal fields, or let hardware clear hr_ctrl.en on a refusal; raise cfg_err for every refused enable. |
| PB-10 | Minor | line `rtl/m_vlsit_hyperbus_ctrl.sv:681` | FACT: Resume after a failed start-up marks the device as initialized. AXI traffic runs on a device whose latency register may still hold its default, so data can be wrong; software cannot read ID0 or CR0 to find the cause. | Resume sau khi khởi động lỗi lại báo thiết bị đã khởi tạo | On resume with init_done = 0 return to RST instead of READY, and accept device commands in HOLD whatever init_done is. |

## 14. DFT / DFT

**EN.** Scan architecture and test clocks are open. The capture clock from the pad and its inverted copy need a test path.

**VI.** Kiến trúc scan và clock test còn mở. Clock bắt dữ liệu từ chân và bản đảo của nó cần đường test.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-011 | Major | §16; §18; PPA-002, PPA-003; TBD-007 | FACT: Scan architecture, test clocks, area, power and the safety level are all TBD. The IP has a clock derived from an external strobe and an inverted capture clock, which need a test clock path that is not planned. A generic Yosys mapping of the default x8 configuration gives 7,115 flip-flops and 25,280 logic gates before optimization. This is a proxy without a cell library, not an area result. | DFT, diện tích, công suất và an toàn còn bỏ ngỏ | Decide the scan clock bypass for i_clk_cap and its inverted copy, and record area and power from a trial synthesis. |

## 15. Security and RAS / An toàn và độ tin cậy

**EN.** The timeout log, SLVERR responses and the hold state give useful fault handling. There is no ECC, no parity and no safety level, which section 18 states openly. A posted write can be lost without a report.

**VI.** Nhật ký timeout, đáp ứng SLVERR và trạng thái hold giúp xử lý lỗi tốt. Không có ECC, parity hay mức an toàn, mục 18 đã nêu rõ. Posted write có thể mất mà không được báo.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-007 | Minor | §10.1 HOLD; REQ-MEM-017 | FACT: With wr_posted = 1 the B response is OKAY before the data reach the RAM. An abort marks the entry as aborted and drops its data. SLVERR can no longer be returned, and the timeout log describes the read that timed out, not the lost write. | Posted write có thể mất sau khi đã trả OKAY | State the loss in the specification and add a sticky status or interrupt bit for a posted write that was dropped. |

## 16. Verification quality / Chất lượng kiểm chứng

**EN.** The specification maps every requirement to a test ID, but no test ID appears in the testbenches and no result is committed. The x16 models copy the assumptions of the controller.

**VI.** Đặc tả gắn mỗi yêu cầu với một mã test, nhưng không mã nào xuất hiện trong testbench và không có kết quả nào được commit. Model x16 sao chép giả định của controller.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-001 | Major | §15; verificationm_vlsit_hr_x16_from_x8.sv | FACT: Both x16 models use the 16-bit word address and the register format of the controller. The adapter even says that it follows what the controller sends. A passing x16 run therefore proves only that the RTL agrees with itself, which is why PB-01 and PB-02 stayed hidden. | Model thiết bị sao chép giả định của controller nên không thể phát hiện lỗi x16 | Write an x8 and an x16 device model from the datasheets only, and check both with datasheet transaction examples before connecting the RTL. |
| F-003 | Major | §15; Makefile; .gitignore | FACT: Test file names lost their separator, run_cov.sh expects paths and a cov_main.cpp that are not tracked, run_smoke.sh needs an untracked vendor model, and the Makefile target verify only prints a message. .gitignore excludes *.cpp, *.log and *.rpt, so neither the C++ main nor any result is committed. README names results that have no log. | Không thể tái lập kết quả kiểm chứng từ repo | Restore the file names, track the needed sources, make one command run the regression, and commit a dated result summary with the RTL commit. |
| F-013 | Major | §15 TEST tables; tb_hyperram_cov.sv | FACT: No testbench file names a TEST ID of section 15. The coverage bench keeps the default t_csm in its WRAP tests, does not overlap several requests of one direction, reads ID and command data without comparing them, and has no checker for tCSM, tCSHI or tRWR. | Bộ test không chạm tới các kịch bản lỗi | Add the directed tests of the test plan, map them to the TEST IDs, and bind timing assertions to the pins. |

## 17. Documentation and traceability / Tài liệu và truy vết

**EN.** The specification is detailed, and decisions DEC-022 to DEC-051 are recorded with their reason. A few statements were not updated after later decisions.

**VI.** Đặc tả chi tiết, các quyết định DEC-022 đến DEC-051 được ghi kèm lý do. Một số câu chưa được cập nhật theo quyết định sau.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-006 | Minor | §4 line 205; REQ-MEM-016; REQ-CSR-003; §5.3 | FACT: REQ-MEM-016 counts a timeout in hr_err_cnt, DEC-047 says it is not counted, and the RTL follows DEC-047. Section 5.3 lets the frontend split at t_csm, DEC-046 gives this to the controller. Section 4 describes request merging as off after reset, while the CSR reset value 0x10 turns it on. PARA_MEM_SIZE_BYTES starts at 1 but must be a multiple of the page. Document paths name reference/md_doc, the files are under research/reference/md_doc. | Các mâu thuẫn trong đặc tả | Correct each sentence to the approved decision and the CSR workbook. |

## 18. Integration effort and bring-up / Công sức tích hợp và bring-up

**EN.** Exact ports and a clear reset sequence help the integrator. The file list needs library cells that it does not name, and a strobe fault in the capture ring stays invisible.

**VI.** Port chính xác và trình tự reset rõ ràng giúp người tích hợp. File list thiếu các cell thư viện cần dùng, và lỗi strobe ở vòng bắt dữ liệu không được báo ra.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| PB-19 | Observation | line `rtl/m_vlsit_hyperbus_phy.sv:295` | FACT: Capture overrun flag is not connected. A strobe fault returns wrong read data with OKAY, which makes board bring-up of the delay tap harder. | Cờ tràn vòng bắt dữ liệu không được nối | Route the flag to a sticky status or interrupt bit, or remove it and the sentence in section 10.4. |
| F-010 | Minor | §13 line 664; rtl/filelist.f | FACT: Section 13 says that the list includes the 000_Common modules. The list has no m_vlsit_tie, m_vlsit_clk_inv or synchronizer cell. Verilator with this list alone stops with six missing-module errors; it elaborates once the library cells are added. | File list thiếu các cell của 000_Common | Add the library files, or a nested library list, and check elaboration in the regression. |

## 19. Market position / Vị thế thị trường

**EN.** INFERENCE (no external source): two widths, two chip selects and timeout recovery are a competitive list, once the x16 profile works.

**VI.** INFERENCE (không có nguồn ngoài): hai độ rộng, hai chip select và phục hồi timeout là danh sách cạnh tranh, khi cấu hình x16 hoạt động.

| ID | Severity | Locator | Statement (EN) | Phát hiện (VI) | Action |
|---|---|---|---|---|---|
| F-014 | Observation | §1; section 3 (no external source) | INFERENCE: The review did not collect market data. The feature list (two chip selects, timeout recovery, merging, two widths) reads as competitive, but this is a judgement without a dated source. | So sánh thị trường không có nguồn ngoài | none |

## 20. Actions / Hành động

**EN.** P0 items come first; the RTL fix of x16 needs the specification text and the independent model at the same time.

**VI.** Làm mục P0 trước; việc sửa RTL x16 cần có đồng thời phần đặc tả và model độc lập.

| Priority | Action | Owner | Evidence |
|---|---|---|---|
| P0 | Fix the x16 address unit and register format, and specify both | RTL and specification | PB-01, PB-02, PB-20, F-002 |
| P0 | Write independent x8 and x16 device models from the datasheets | verification | F-001, F-013 |
| P0 | Fix wrap splitting, the stop deadlock, the abort pointer, the 64-byte buffer hang and the starvation by merged traffic | RTL | PB-03, PB-04, PB-05, PB-06, PB-17 |
| P1 | Move the RWDS sample, or require a larger t_css for ISSI | RTL and specification | PB-07, F-009 |
| P1 | Make one command run the regression and commit dated results | verification | F-003, F-010 |
| P1 | Deliver an executable SDC and run lint, CDC, RDC and a trial synthesis | SDC/timing | F-004, F-011 |
| P1 | Correct start-up, resume, o_idle, t_csm range and parameter checks | RTL | PB-08, PB-09, PB-10, PB-11, PB-13, F-005 |
| P1 | Rework the write acceptance and the read buffer to reach 90 percent, or change the target | RTL and specification | PB-15, F-012 |
| P2 | Resolve the remaining Low items and the document contradictions | RTL and specification | PB-12, PB-14, PB-16, PB-18, PB-19, F-006, F-007, F-008 |

## 21. Consistency matrix / Ma trận nhất quán

**EN.** 44 requirements: 23 match, 17 mismatch, 4 not verified. A match means that the code agrees by reading; the rows that name a review test also have a simulation result.

**VI.** 44 yêu cầu: 23 khớp, 17 không khớp, 4 chưa kiểm chứng. Khớp nghĩa là đọc code thấy đúng; dòng nào có tên review test thì có thêm kết quả mô phỏng.

| Requirement | RTL module | RTL location | Test or property | Status | Finding |
|---|---|---|---|---|---|
| REQ-FUNC-001 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1223` | TEST-FUNC-001 (planned); review test basic, rand | mismatch | PB-01: x16 data are not addressed correctly; x8 agrees |
| REQ-FUNC-002 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1473` | TEST-FUNC-002 (planned); review test idle | mismatch | PB-12: B can precede CS# high for ck_div of 4 or more |
| REQ-FUNC-003 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1125` | TEST-FUNC-003 (planned); review test arb | mismatch | PB-17: hazard check agrees; a merged stream starves the other direction |
| REQ-FUNC-004 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:974` | TEST-FUNC-004 (planned) | match | static reading |
| REQ-IF-001 | m_vlsit_axi4_frontend | `rtl/m_vlsit_axi4_frontend.sv:564` | TEST-IF-001; SVA-001 (planned); review test rand | match | static reading |
| REQ-IF-002 | m_vlsit_axi4_frontend | `rtl/m_vlsit_axi4_frontend.sv:776` | TEST-IF-002; SVA-001 (planned); review test abort, errcnt | mismatch | PB-05: pointer lost on abort; see also PB-16 |
| REQ-IF-003 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:887` | TEST-IF-003 (planned); review test wrap, oddwr, wrwrap | mismatch | PB-03: see also PB-06, PB-14 and PB-20 |
| REQ-CSR-001 | m_vlsit_apb4_if | `rtl/m_vlsit_apb4_if.sv:17` | TEST-CSR-001 (planned) | match | static reading |
| REQ-CSR-002 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:624` | TEST-CSR-002 (planned) | match | static reading |
| REQ-CSR-003 | m_vlsit_hyperram_irq | `rtl/m_vlsit_hyperram_irq.sv:18` | TEST-CSR-003 (planned) | match | static reading |
| REQ-CSR-004 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:708` | TEST-CSR-004; SVA-006 (planned); review test refen | mismatch | PB-09: start by level after a refusal |
| REQ-CSR-005 | m_vlsit_apb4_if | `rtl/m_vlsit_apb4_if.sv:17` | TEST-CSR-005 (planned) | match | static reading |
| REQ-CSR-006 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:461` | TEST-CSR-006 (planned) | match | no preset logic exists |
| REQ-CSR-007 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1255` | TEST-CSR-007 (planned); review test basic | mismatch | PB-02: start-up with defaults puts an x16 device into Deep Power Down |
| REQ-CSR-008 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1557` | TEST-CSR-008 (planned) | match | static reading |
| REQ-MEM-001 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1218` | TEST-MEM-001 (planned); review test basic, rand | match | agrees with an independent x8 model; PB-07 for ISSI |
| REQ-MEM-002 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:932` | TEST-MEM-002 (planned); review test basic | mismatch | PB-01: see also PB-02 and F-002 |
| REQ-MEM-003 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1083` | TEST-MEM-003; SVA-003 (planned); review test csmin | mismatch | PB-13: minimum of one data period can exceed t_csm |
| REQ-MEM-004 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1079` | TEST-MEM-004; SVA-004 (planned) | match | static reading of the gap counters |
| REQ-MEM-005 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:465` | TEST-MEM-005 (planned) | match | implemented as written; the range itself conflicts with REQ-MEM-003 (PB-13) |
| REQ-MEM-006 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1076` | TEST-MEM-006 (planned) | match | static reading |
| REQ-MEM-007 | m_vlsit_hyperram_controller | `rtl/m_vlsit_hyperram_controller.sv:21` | TEST-MEM-007; SVA-005 (planned) | match | 60 of 60 ports agree |
| REQ-MEM-008 | m_vlsit_hyperbus_phy | `rtl/m_vlsit_hyperbus_phy.sv:230` | TEST-MEM-008 (planned) | match | static reading |
| REQ-MEM-009 | m_vlsit_hyperbus_phy | `rtl/m_vlsit_hyperbus_phy.sv:220` | TEST-MEM-009 (planned); review test ckctr | mismatch | PB-18: centred only for ck_div = 2 |
| REQ-MEM-010 | m_vlsit_cap_ring | `rtl/m_vlsit_cap_ring.sv:59` | TEST-MEM-010 (planned) | match | static reading; overrun flag is PB-19 |
| REQ-MEM-011 | m_vlsit_hyperbus_phy | `rtl/m_vlsit_hyperbus_phy.sv:238` | TEST-MEM-011 (planned); review test latersv | mismatch | PB-07: sample at 7.5 ns against tDSV of 12 ns; see F-009 |
| REQ-MEM-012 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1269` | TEST-MEM-012; SVA-002 (planned) | match | static reading |
| REQ-MEM-013 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1256` | TEST-MEM-013 (planned); review test stop, resume | mismatch | PB-02: see also PB-04 and PB-10 |
| REQ-MEM-014 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1256` | TEST-MEM-014 (planned); review test basic | mismatch | PB-02: ID0 is read wrongly on x16; x8 agrees |
| REQ-MEM-015 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1552` | TEST-MEM-015 (planned) | match | static reading |
| REQ-MEM-016 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:585` | TEST-MEM-016 (planned) | mismatch | F-008: CA-phase level is not covered |
| REQ-MEM-017 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:773` | TEST-MEM-017 (planned); review test ftmo, resume, abort | mismatch | PB-08: see also PB-05 and PB-10 |
| REQ-CLK-001 | m_vlsit_hyperram_controller | `rtl/m_vlsit_hyperram_controller.sv:590` | TEST-CLK-001 (planned) | match | static reading |
| REQ-CLK-002 | m_vlsit_cap_ring | `rtl/m_vlsit_cap_ring.sv:63` | TEST-CLK-002 (planned) | not verified | F-004: structure reads as sound; no CDC run |
| REQ-CLK-003 | m_vlsit_hyperram_controller | `rtl/m_vlsit_hyperram_controller.sv:590` | TEST-CLK-003 (planned) | not verified | F-004: structure reads as sound; no CDC run |
| REQ-RST-001 | m_vlsit_hyperram_controller | `rtl/m_vlsit_hyperram_controller.sv:21` | TEST-RST-001 (planned) | match | static reading |
| REQ-RST-002 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:794` | TEST-RST-002 (planned); review test idle, idasync | mismatch | PB-11: see also PB-12 |
| REQ-RST-003 | m_vlsit_hyperbus_phy | `rtl/m_vlsit_hyperbus_phy.sv:248` | TEST-RST-003 (planned) | not verified | F-004: duty of the external reset logic; no RDC run |
| REQ-RST-004 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:624` | TEST-RST-004 (planned) | match | static reading |
| REQ-RST-005 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:624` | TEST-RST-005 (planned) | match | static reading |
| REQ-RST-006 | m_vlsit_csr_regfile | `rtl/csr/m_vlsit_csr_regfile.sv:679` | TEST-RST-006 (planned) | not verified | F-004: handshake reads as sound; no RDC run |
| REQ-PWR-001 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:699` | TEST-PWR-001 (planned) | match | static reading |
| REQ-PERF-001 | m_vlsit_hyperbus_ctrl | `rtl/m_vlsit_hyperbus_ctrl.sv:1160` | TEST-PERF-001 (planned) | match | arithmetic; one unit per CK period |
| REQ-PERF-002 | m_vlsit_axi4_frontend | `rtl/m_vlsit_axi4_frontend.sv:753` | TEST-PERF-002 (planned); review test perf | mismatch | PB-15: measured below 90 percent; see F-012 |

## 22. Evidence appendix / Phụ lục bằng chứng

**EN.** The list holds the files and hashes at the start of the review, the audit and what was not assessed. The open items of the specification are TBD-007, TBD-008, TBD-010 and TBD-011.

**VI.** Danh sách gồm các file và hash lúc bắt đầu review, phần kiểm tra lại và những gì chưa đánh giá. Các mục còn mở của đặc tả là TBD-007, TBD-008, TBD-010 và TBD-011.

### Audit of the review / Kiểm tra lại review

All 34 rows were traced one by one; none is aggregated. The script sampled 4 rows, and each was read again in the source. False-positive rate of the sample: 0 of 4. The tests found one bug that the reading had missed (PB-20) and one that it had rated too low (PB-17).

| Judgement | Sampled row | Basis |
|---|---|---|
| tp | F-009 | PHY line 233: one flop, output used directly at controller line 1076 |
| tp | F-003 | Makefile verify prints a message; run_cov.sh needs cov_main.cpp and paths that are not tracked |
| tp | PB-13 | Controller lines 1082-1083 re-read: floor of one data period |
| tp | PB-11 | Controller lines 794-795 re-read: no APB, CSR, bridge or command term |

### Not assessed / Chưa đánh giá

- No CDC, RDC or STA tool was run. The Yosys mapping has no cell library, and its optimization step was stopped at the time limit.
- The device model has ideal pads and no timing checks for tCSHI, tRWR or tCSM; only the length of CS# low was measured. No vendor model was used for comparison.
- PB-20 and the x16 results behind PB-01 were obtained on a scratch copy of the RTL. x16 variable latency, the write stream against a waiting read, and the abort sweep beyond offset 31 were not run.
- The CSR workbook (.xlsx) and most of the generated register file were not read; CSR_GENERATED.md was read in full. The two files were not compared.
- The smoke testbench, the coverage report script and the documents under verification/docs were not read in full.
- Pad, board and process timing are not available, so PB-07, PB-18 and F-009 use datasheet and clock numbers only.
- The market position was not compared with an external source.
- The library modules of 000_Common, 001_AsyncGrayFIFO and 003_AsyncAXI4Bridge are outside this review.

### Files / Danh sách file

| SHA-256 (first 16) | File |
|---|---|
| `3dfb1f90069eebd6` | `rtl/csr/m_vlsit_csr_regfile.sv` |
| `63a339c1fca3f9c0` | `rtl/csr/m_vlsit_csr_sync.sv` |
| `15b2b6fadc695ccd` | `rtl/filelist.f` |
| `e89638289bb75f94` | `rtl/m_vlsit_apb4_if.sv` |
| `4a4d6f79277af500` | `rtl/m_vlsit_axi4_cdc.sv` |
| `2b178702e624138d` | `rtl/m_vlsit_axi4_frontend.sv` |
| `e61e033a93bb5796` | `rtl/m_vlsit_cap_ring.sv` |
| `e62f5f7b4a4273c7` | `rtl/m_vlsit_hyperbus_ctrl.sv` |
| `e9f46d5a02a16ed0` | `rtl/m_vlsit_hyperbus_phy.sv` |
| `2c08f574ac7b67ec` | `rtl/m_vlsit_hyperram_controller.sv` |
| `4578ccbc8b5ef864` | `rtl/m_vlsit_hyperram_irq.sv` |
| `8b18a68f79d7c867` | `spec/csr/CSR_GENERATED.md` |
| `6e63459394f2938f` | `spec/HyperRAM_Controller_CSR_Specification.xlsx` |
| `31cf5d3c145036d5` | `spec/HyperRAM_Controller_Design_Specification.md` |
| `4c2e0bbf03c0bd14` | `spec/HyperRAM_Controller_Spec_Review_2026-10-28.md` |
| `af76c261b8458146` | `spec/README.md` |
| `99c43604c39983b6` | `verification/docs/legacy_planREADME.md` |
| `d698aae2f562dffe` | `verification/docs/modelsREADME.md` |
| `ba4895cebf261574` | `verification/docs/README.md` |
| `0065cafb11c43276` | `verification/docs/simREADME.md` |
| `3f04923842789752` | `verification/docs/testsREADME.md` |
| `d5bf11b629ea0e18` | `verification/docs/verificationREADME.md` |
| `be09e919582c3661` | `verification/tests/verificationm_vlsit_hr_model.sv` |
| `e697ec4c28a02298` | `verification/tests/verificationm_vlsit_hr_x16_from_x8.sv` |
| `c6e16a7c3a06adab` | `verification/tests/verificationm_vlsit_tb_hyperram_cov.sv` |
| `50ea2018093e04f8` | `verification/tests/verificationm_vlsit_tb_hyperram_smoke.sv` |

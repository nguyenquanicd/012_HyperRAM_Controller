# Implementation review of HyperRAM_Controller - 2026-12-26

## 1. Summary

| Item | Value |
|---|---|
| Design | `HyperRAM_Controller` |
| Review | Implementation review |
| Date | 2026-12-26 |
| Review items | 22 |
| Items with issues | 16 |
| Potential bugs | 20 |
| Findings | 14 |
| Critical | 1 |
| High | 6 |
| Medium | 6 |
| Low | 1 |
| Waivable | 0 |
| Fixable | 13 |
| Engineer confirmed | 32 |
| Pending confirmation | 2 |

The severity rows count the findings F only. The potential bugs are: 2 Critical, 7 High, 7 Medium, 4 Low.

The bugs were found by reading the code, the specification and the datasheets. The approved test plan was then run with a device model written from the datasheets only: 19 of 20 potential bugs were reproduced, and PB-19 is visible in the source only. `FACT` means that the code path was traced.

## 2. Review items

| Item | Title | Result | Related |
|---|---|---|---|
| RI-01 | AXI address acceptance and rejection | issue | PB-16 |
| RI-02 | Read splitter | issue | PB-05, PB-06, PB-20 |
| RI-03 | Read response generator | pass | none |
| RI-04 | Write data path | issue | PB-06 |
| RI-05 | Write response and posted mode | issue | PB-12, F-007 |
| RI-06 | Read after write hazard | pass | none |
| RI-07 | Arbitration and merging | issue | PB-15, PB-17, F-012 |
| RI-08 | Enable and start-up sequence | issue | PB-08, PB-09 |
| RI-09 | Timeout, hold and recovery | issue | PB-05, PB-08, PB-10, F-008 |
| RI-10 | Device command port and stop | issue | PB-04, PB-02 |
| RI-11 | x8 command, address and data encoding | pass | none |
| RI-12 | x16 command, address and data encoding | issue | PB-01, PB-02, PB-20, F-001, F-002 |
| RI-13 | CS# low limit and segmentation | issue | PB-03, PB-13 |
| RI-14 | Wrapped bursts and burst length | issue | PB-14, PB-20 |
| RI-15 | Latency count and RWDS decision | issue | PB-07, F-009 |
| RI-16 | Pin timing of CK, DQ and RWDS | issue | PB-18 |
| RI-17 | Read capture ring | issue | PB-19 |
| RI-18 | Idle indication | issue | PB-11, PB-12 |
| RI-19 | APB interface and CSR crossing | pass | none |
| RI-20 | Interrupt logic | pass | none |
| RI-21 | Ports and parameters | issue | F-005 |
| RI-22 | Clock and reset crossings | not-assessable | F-004 |

### RI-01 AXI address acceptance and rejection

- Scope: REQ-IF-001, REQ-IF-002, ERR-001, ERR-002
- RTL: `rtl/m_vlsit_axi4_frontend.sv:564-637`, `rtl/m_vlsit_axi4_frontend.sv:1591-1633`
- Behaviour: The accept is combinational from i_accept_en, a free queue entry and, for reads, no abort being drained. The byte range is computed in 33 bits, so an address near 4 GB does not wrap. DECERR overrides SLVERR. A rejected write still drains its W beats. Two rejects with the same code in one clock add only one to the counter.
- Expected: Four outstanding requests per direction, DECERR and SLVERR without a HyperBus access, each reject counted.
- Result: `issue`
- Related: PB-16

### RI-02 Read splitter

- Scope: REQ-IF-003, DEC-044, DEC-045
- RTL: `rtl/m_vlsit_axi4_frontend.sv:497-522`, `rtl/m_vlsit_axi4_frontend.sv:688-810`
- Behaviour: An entry is loaded, cut at the page, the chip select and the buffer limit, and issued only when every unit has room. A non-matching WRAP uses two linear pieces. A matching wrap is never cut, so it can exceed a 64-byte buffer. The abort branch wins over the skip branch and does not move the pointer.
- Expected: Every accepted read is issued in order for every legal parameter value and survives an abort.
- Result: `issue`
- Related: PB-05, PB-06, PB-20

### RI-03 Read response generator

- Scope: REQ-IF-001, REQ-FUNC-003
- RTL: `rtl/m_vlsit_axi4_frontend.sv:938-1126`
- Behaviour: The generator consumes the information FIFO in issue order and copies bytes from the head unit into a beat; a beat may span two units. RVALID and the payload stay stable while RREADY is low because the holding register takes a second beat. After an abort it returns the buffered data and then SLVERR beats up to RLAST.
- Expected: Data, ID and RLAST follow the request; payload stable under back-pressure.
- Result: `pass`
- Related: none

### RI-04 Write data path

- Scope: REQ-IF-002, REQ-IF-003, DEC-044
- RTL: `rtl/m_vlsit_axi4_frontend.sv:1215-1539`
- Behaviour: W beats enter a one-beat register and are copied into byte lanes with their mask; uncovered lanes keep mask 0. The segment is pushed when its last byte is stored. On an abort the taken beats stay counted, so the rest of the W burst is drained. A 128-byte wrap can never be stored completely in a 64-byte buffer.
- Expected: WSTRB preserved, W accepted after AW, no hang in a legal configuration.
- Result: `issue`
- Related: PB-06

### RI-05 Write response and posted mode

- Scope: REQ-FUNC-002
- RTL: `rtl/m_vlsit_axi4_frontend.sv:1548-1583`, `rtl/m_vlsit_hyperbus_ctrl.sv:1468-1480`
- Behaviour: In normal mode B waits until issued and completed segment counts are equal. The completion pulses start one CK period before CS# rises at the pins; with ck_div of 4 or more B is visible earlier than CS# high. In posted mode B is OKAY once the data are buffered and is not corrected after an abort.
- Expected: B after the RAM transaction ended with CS# high; a lost posted write is reported.
- Result: `issue`
- Related: PB-12, F-007

### RI-06 Read after write hazard

- Scope: REQ-FUNC-003
- RTL: `rtl/m_vlsit_axi4_frontend.sv:671-681`, `rtl/m_vlsit_axi4_frontend.sv:741-749`
- Behaviour: At acceptance a read stores which write entries are valid. The splitter compares the full byte ranges with every such write that is not in the RAM and holds the read. The dependency bit clears when the write entry is freed. A posted write keeps its entry until its segments are done, so an early B does not open the hazard.
- Expected: A read never returns data older than an earlier accepted write.
- Result: `pass`
- Related: none

### RI-07 Arbitration and merging

- Scope: REQ-FUNC-003, REQ-FUNC-004, REQ-PERF-002, ASM-003
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:853-868`, `rtl/m_vlsit_hyperbus_ctrl.sv:964-997`, `rtl/m_vlsit_hyperbus_ctrl.sv:1125-1169`
- Behaviour: Round robin alternates directions; the priority modes yield after eight counted transactions. A merge is accepted in the last three data periods when direction, chip select and address fit. A remainder left at t_csm continues before any arbitration and can merge again, so a sequential stream never gives way. A 254-byte follower cannot be reserved in time in a 256-byte buffer.
- Expected: Bound of eight segments and no starvation; at least 90 percent efficiency for long sequential requests.
- Result: `issue`
- Related: PB-15, PB-17, F-012

### RI-08 Enable and start-up sequence

- Scope: REQ-CSR-004, REQ-RST-004, REQ-RST-005
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:624-782`
- Behaviour: From OFF the FSM counts t_rp, t_rh, t_rph and t_vcs in CK periods, then writes CR0 and CR1 and reads ID0 for each chip select. The larger wait of both chip selects is used. The start condition is a level, so a refused enable starts later. The re-initialization flag is set during the first RST wait.
- Expected: Refused enable needs a new write; automatic repeat after the first timeout.
- Result: `issue`
- Related: PB-08, PB-09

### RI-09 Timeout, hold and recovery

- Scope: REQ-MEM-016, REQ-MEM-017, REQ-CSR-008
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:585-610`, `rtl/m_vlsit_hyperbus_ctrl.sv:694-704`, `rtl/m_vlsit_hyperbus_ctrl.sv:1520-1569`
- Behaviour: The detector counts ticks without captured data while read units are expected. A hit ends the transaction, aborts queued AXI work and writes the log only when valid is 0. HOLD leaves to READY on resume even when the start-up never completed, and rejects commands in that case.
- Expected: Hold, log and recovery as in section 10.1 for every timeout position.
- Result: `issue`
- Related: PB-05, PB-08, PB-10, F-008

### RI-10 Device command port and stop

- Scope: REQ-MEM-013, REQ-MEM-015
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:831-841`, `rtl/m_vlsit_hyperbus_ctrl.sv:1413-1440`, `rtl/m_vlsit_hyperbus_ctrl.sv:673-677`
- Behaviour: A command blocks new AXI requests, waits for the running transaction and completes with done, or with err before initialization. A four-clock hold avoids a second start of the same command. In STOP a pending command is neither started nor rejected, but still blocks queued segments.
- Expected: Command runs or is rejected in every state; stop always drains.
- Result: `issue`
- Related: PB-04, PB-02

### RI-11 x8 command, address and data encoding

- Scope: REQ-MEM-001, REQ-MEM-006
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:1218-1253`, `rtl/m_vlsit_hyperbus_ctrl.sv:447-456`
- Behaviour: CA[47:45] carry read, register space and linear. The word address goes to CA[44:16] and CA[2:0], and the six bytes are sent high byte first. Register writes send bits 15:8 first with zero latency. CR0 and CR1 follow the x8 datasheet tables with CR0[15] = 1. The write mask is the inverted WSTRB.
- Expected: Encoding of the x8 datasheets and REF-001.
- Result: `pass`
- Related: none

### RI-12 x16 command, address and data encoding

- Scope: REQ-MEM-002, REQ-MEM-013, REQ-MEM-014, DEC-037
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:932-941`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`, `rtl/m_vlsit_hyperbus_ctrl.sv:1222-1257`
- Behaviour: The CA bytes go out on DQ[7:0], which is correct. The address field reuses the x8 word address, twice the value that the device expects. Register data are repeated on both beats of the 16-bit bus, and register reads take the first beat only. Mask and data beats of memory writes are placed correctly.
- Expected: Double-word address and register data on DQ[7:0], high byte first.
- Result: `issue`
- Related: PB-01, PB-02, PB-20, F-001, F-002

### RI-13 CS# low limit and segmentation

- Scope: REQ-MEM-003, REQ-MEM-005, DEC-046
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:1079-1086`, `rtl/m_vlsit_hyperbus_ctrl.sv:887-894`
- Behaviour: The data budget is t_csm minus CSS, four periods and the chosen latency, which keeps CS# low one period below the limit. The rest of a linear segment continues in a new transaction. A wrapped segment continues at a linear address. When the overhead alone exceeds t_csm, one data period is still sent.
- Expected: CS# low never longer than t_csm; data order unchanged by the split.
- Result: `issue`
- Related: PB-03, PB-13

### RI-14 Wrapped bursts and burst length

- Scope: REQ-IF-003, ASM-006
- RTL: `rtl/m_vlsit_axi4_frontend.sv:525-540`, `rtl/m_vlsit_axi4_frontend.sv:700-737`
- Behaviour: The match compares the AXI wrap length with the group size of the blen code; the four codes agree with the x8 datasheets, but the x16 groups are twice as long. An odd start adds a lead pad byte and one more unit. In legacy wrap mode the extra unit returns to the first word; in hybrid mode it is in the next group.
- Expected: Every WRAP length and start offset returns AXI order in both burst sequences.
- Result: `issue`
- Related: PB-14, PB-20

### RI-15 Latency count and RWDS decision

- Scope: REQ-MEM-006, REQ-MEM-011
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:1076-1077`, `rtl/m_vlsit_hyperbus_ctrl.sv:1139-1149`, `rtl/m_vlsit_hyperbus_phy.sv:233-241`
- Behaviour: The latency is chosen at the tick that ends CA2, when the pins show CA0. In fixed mode it is always doubled. The LAT state lasts latency minus one because the first data period is the last latency period. The RWDS value is 7.5 ns after CS# falls with t_css = 1 at 200 MHz, from one flop.
- Expected: A valid RWDS level for every target device.
- Result: `issue`
- Related: PB-07, F-009

### RI-16 Pin timing of CK, DQ and RWDS

- Scope: REQ-MEM-007, REQ-MEM-008, REQ-MEM-009
- RTL: `rtl/m_vlsit_hyperbus_phy.sv:124-230`
- Behaviour: All pins come from flops; CK only passes a static phase multiplexer. CK is high in the first half of a running period, and a falling-edge copy delays it by half a core clock. CK# is held high in single-ended mode. The output enables change only at the tick and never overlap a read. For ck_div above 2 the CK edge is early in the data window.
- Expected: CK low while no CS# is low, centred edges, no bus contention.
- Result: `issue`
- Related: PB-18

### RI-17 Read capture ring

- Scope: REQ-MEM-010, REQ-CLK-002, DEC-040, DEC-049
- RTL: `rtl/m_vlsit_cap_ring.sv:59-113`, `rtl/m_vlsit_hyperbus_ctrl.sv:1358-1400`, `rtl/m_vlsit_hyperbus_phy.sv:265-296`
- Behaviour: The first beat is stored on the rising capture edge and the pair is written on the falling edge. A Gray pointer crosses through one synchronizer cell per bit. The flush moves the read pointer to the write pointer before each read, so pairs from earlier commands are dropped. The overrun flag is left open at the PHY.
- Expected: No stale pair, no lost pair, overrun visible.
- Result: `issue`
- Related: PB-19

### RI-18 Idle indication

- Scope: REQ-RST-002, REQ-RST-003
- RTL: `rtl/m_vlsit_hyperbus_ctrl.sv:794-795`, `rtl/m_vlsit_axi4_frontend.sv:1661-1662`
- Behaviour: o_idle combines the initialization flag, the frontend idle flag, the transaction state, expected read units and pending completions. It has no term for APB, the CSR handshake, the asynchronous AXI bridge or a pending command, and it runs ahead of the pins after a register write.
- Expected: All conditions listed in REQ-RST-002.
- Result: `issue`
- Related: PB-11, PB-12

### RI-19 APB interface and CSR crossing

- Scope: REQ-CSR-001, REQ-CSR-005, REQ-RST-006
- RTL: `rtl/m_vlsit_apb4_if.sv:17-111`, `rtl/csr/m_vlsit_csr_regfile.sv:679-769`
- Behaviour: An unmapped address is answered locally with PSLVERR and does not reach the register file. A mapped access uses a level request and acknowledge through synchronizers while address and data are held stable. Two drivers of reg_pready reported by the structural script are in exclusive generate branches, so they are not a defect.
- Expected: APB4 handshake, no side effect of an unmapped access.
- Result: `pass`
- Related: none

### RI-20 Interrupt logic

- Scope: REQ-CSR-003
- RTL: `rtl/m_vlsit_hyperram_irq.sv:18-65`, `rtl/m_vlsit_hyperram_controller.sv:572-587`
- Behaviour: Nine cause pulses and the rising edge of each injection bit set the raw bits. The status is raw and enable, and the pin is the OR of the status. When software clears a raw bit in the same clock in which the hardware sets it, the set wins, so no event is lost. The bit order is the same in the top and in the interrupt block.
- Expected: Raw, enable, status, injection and pin as in REQ-CSR-003.
- Result: `pass`
- Related: none

### RI-21 Ports and parameters

- Scope: REQ-MEM-007, REQ-RST-001, section 8
- RTL: `rtl/m_vlsit_hyperram_controller.sv:21-157`
- Behaviour: All 60 ports of section 6.2 exist in the top with the same direction and width, and there are no extra ports. All nine parameters have the specified defaults. No module checks the legal ranges at elaboration, although section 8 requires an error.
- Expected: Port and parameter tables equal to the RTL; illegal values rejected.
- Result: `issue`
- Related: F-005

### RI-22 Clock and reset crossings

- Scope: REQ-CLK-001, REQ-CLK-002, REQ-CLK-003
- RTL: `rtl/m_vlsit_hyperbus_phy.sv:248-256`, `rtl/m_vlsit_cap_ring.sv:63-89`, `rtl/m_vlsit_hyperram_controller.sv:590-679`
- Behaviour: Power good uses a library synchronizer. The capture ring crosses a Gray pointer and uses the core reset in the capture domain, released while that clock is quiet. The AXI bridge is instantiated only for PARA_AXI_CLK_ASYNC = 1. The structure reads as sound, but no CDC, RDC or timing report exists, so the result is not a pass.
- Expected: CDC and RDC analysis clean with constraints.
- Result: `not-assessable`
- Related: F-004

## 3. Potential bugs

### PB-01 x16 memory address sent in 16-bit words instead of 32-bit double words

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:932`, `rtl/m_vlsit_hyperbus_ctrl.sv:941`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`, `rtl/m_vlsit_hyperbus_ctrl.sv:1223`
- Trigger: Any memory access with PARA_MEM_DQ_W = 16 whose start address is not 0, for example a 256-byte write at byte 0 followed by a read at byte 128.
- Behaviour: Lines 932 and 941 form the device address as byte address divided by 2 for both widths, and line 1160 adds 2 per data period on x16. The x16 datasheets address 32-bit double words, one per CK. A transaction for byte A therefore starts at device byte 2A, while its data advance 4 bytes per CK. In the example the write fills device bytes 0 to 255, but the read of byte 128 fetches device byte 256.
- Expected: CA[44:16] and CA[2:0] carry byte address / 4 on x16 (S80KS2564 and W958D6NBKX datasheets: 256 Mb = 8M x 32, address bits A31-A0 in double words).
- Impact: Reads that do not start where the write started return wrong data, writes overlap other data, and the upper half of the 32 MB aperture leaves the device range. The x16 profile is unusable.
- Severity: `Critical`
- Confidence: `FACT`
- Confirm: Independent x16 device model written from the datasheet: write 256 bytes at 0, read back 32 bytes at 128, and access the last 1 KB of the aperture.
- Test result: confirmed. x16 `basic` with the model ignoring Deep Power Down: a read at 0x80 after a 256-byte write at 0 has 32 of 32 wrong bytes, and 548 device accesses fall outside the memory. With the address corrected in a scratch copy the same test passes. Log: `sim_x16_basic_NODPD.log`.
- Verdict: `fix`
- Fix: Shift the byte address by $clog2(LPARA_UNIT_B) instead of 1, advance reg_waddr by one per unit, scale w_nxt_baddr and the timeout log address, and make the frontend align segments to LPARA_UNIT_BYTES with up to 3 lead pad bytes. The controller part alone was tried in a scratch copy: aligned traffic passes, but reads that start at byte 2 or 3 of a double word still fail, so the frontend part is needed as well.
- Why: The CA then counts in the unit of the device, so the address and the data advance together; the lead padding covers starts that are not 4-byte aligned.

### PB-02 x16 register writes and reads use the wrong byte format

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:1255`, `rtl/m_vlsit_hyperbus_ctrl.sv:1256`
- Trigger: Start-up of any x16 device: the controller writes CR0 = 0x8F2F and CR1, then reads ID0. Device register commands through hr_cmd use the same path.
- Behaviour: Line 1255 drives the full 16-bit word on both beats, so DQ[7:0] carries wdata[7:0] twice. The devices take register data on DQ[7:0] only, high byte first, so CR0 = 0x8F2F arrives as 0x2F2F with bit 15 = 0. Line 1256 takes the read word from the first beat only instead of joining the DQ[7:0] bytes of both beats.
- Expected: Register data travel on DQ[7:0]: bits 15:8 on the rising edge, then bits 7:0 (S80KS2564 section 4.4, W958D6NBKX section 7.4). CR0[15] = 0 requests Deep Power Down.
- Impact: With the reset values the CR0 write of the start-up sequence puts the x16 device into Deep Power Down; ID0 and every register read return wrong data.
- Severity: `Critical`
- Confidence: `FACT`
- Confirm: Independent x16 model that takes register data from DQ[7:0] on both edges: check CR0 = 0x8F2F, CR1 and ID0 after start-up.
- Test result: confirmed. x16 `basic`: the device receives CR0 = 0x2C2C, takes it as a Deep Power Down request, and init_done is never set. ID0 is read as 0x000E instead of 0x0E76 when the model ignores the power-down request. Log: `sim_x16_basic_.log`.
- Verdict: `fix`
- Fix: On x16 drive reg_wdata[15:8] on DQ[7:0] of beat A and reg_wdata[7:0] on DQ[7:0] of beat B; assemble w_word_in from i_cap_data[7:0] and i_cap_data[23:16].
- Why: This is the byte order in the datasheets, so CR0[15] keeps its value 1 and the ID0 comparison sees the real identifier.

### PB-03 Wrapped segment continues at a linear address after a t_csm split

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1086`, `rtl/m_vlsit_hyperbus_ctrl.sv:1160`
- Trigger: AXI WRAP burst equal to the device wrap group, starting inside the group, with more units than reg_dmax. Example x8, fixed latency 7, t_csm = 50 (1 us at 50 MHz CK), 64-byte wrap: 32 units against 31 allowed.
- Behaviour: The first transaction sends reg_dmax units as a wrapped burst. The continuation branch at 887-894 reuses reg_waddr, which line 1160 only increments linearly, and leaves w_pick_wrap at 0. The remaining units are therefore accessed after the end of the wrap group instead of at its beginning.
- Expected: REQ-IF-003: the data and the AXI order stay unchanged by splitting, so the remaining units must come from the start of the wrap group.
- Impact: A read returns wrong data; a write corrupts memory after the wrap group and leaves the intended bytes unwritten. No error is reported.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Directed WRAP reads and writes at every start offset with t_csm from 25 to 90, compared with a byte-accurate memory model.
- Test result: confirmed. 64-byte group with t_csm = 50: all 15 non-zero start offsets fail for reads and for writes. With t_csm = 51 the same test passes. It also fails for 32-byte groups (t_csm = 25) and for 128-byte groups on 64-bit AXI (t_csm = 60). Log: `sim_x8_wrap_BLEN1CSM50.log`.
- Verdict: `fix`
- Fix: When a wrapped segment does not fit reg_dmax, wrap the continuation address inside the group (keep the group mask with the segment) and issue it linear up to the start address; or split it in the frontend when it cannot fit.
- Why: The continuation address then stays inside the group, so all bytes of the AXI burst are accessed exactly once.

### PB-04 Deadlock when a device command is pending while the controller stops

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:831`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`, `rtl/m_vlsit_hyperbus_ctrl.sv:840`, `rtl/m_vlsit_hyperbus_ctrl.sv:711`
- Trigger: Software clears hr_ctrl.en while AXI requests are still queued and hr_cmd.go is 1, and the queued requests are not merged into the open transaction (hr_ctrl.merge_en = 0, or addresses that are not sequential).
- Behaviour: In STOP the term ~i_cmd_go at line 832 blocks every queued memory segment. The command itself cannot start because line 837 needs READY or HOLD, and it is not rejected because line 840 needs reg_init_done = 0, which is still 1. i_fe_idle never becomes 1, so w_stop_done at line 711 stays 0.
- Expected: Section 10.1: when hr_ctrl.en is cleared the controller finishes the accepted work and returns to CONFIGURED_DISABLED.
- Impact: AXI transactions hang and the controller never stops until software writes hr_cmd.go back to 0. A CPU that runs from the HyperRAM cannot recover.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Directed test: four outstanding bursts, write hr_cmd.go = 1 and clear hr_ctrl.en in both orders; expect all responses and OFF within a bounded time.
- Test result: confirmed. merge_en = 0, four reads queued, go written, then en cleared: 1 of 4 responses after 50 us and the controller is still running; 4 of 4 after software clears go. Without the command the test passes. With merging on it also passes, because the reads are already part of the open transaction. Log: `sim_x8_stop_MERGE0.log`.
- Verdict: `fix`
- Fix: Reject a pending command in STOP (add the STOP state to w_cmd_reject) and remove ~i_cmd_go from w_mode_ok_seg while in STOP.
- Why: The command then completes with err and go clears, so the queued segments are served and the STOP exit condition is reached.

### PB-05 Read splitter pointer is lost when an abort meets a rejected read

- Location: `rtl/m_vlsit_axi4_frontend.sv:695`, `rtl/m_vlsit_axi4_frontend.sv:762`, `rtl/m_vlsit_axi4_frontend.sv:775`
- Trigger: A device timeout or power loss raises i_abort in the same clock in which the splitter skips a rejected read, for example a DECERR read accepted in the clock of the timeout.
- Behaviour: w_rs_skip sets the sdone bit of the entry through lines 660 and 762, but the abort branch at 776 has priority and does not advance reg_rq_sp. The pointer then rests on an entry that is done; w_rs_ent_ok is 0 there, so later entries are not split until the queue wraps round and refills this slot.
- Expected: An entry marked done must be left by the pointer in the same clock, so that later reads are served in request order (REQ-IF-002, REQ-MEM-017).
- Impact: After recovery a manager with fewer than four outstanding reads hangs. With four, the first segment issued belongs to the fourth read and its data are returned to the first one.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Directed test that sweeps the arrival clock of an out-of-range read across the timeout clock, then issues single and four outstanding reads; property: sdone[sp] and vld[sp] never hold together for two clocks.
- Test result: confirmed. The rejected read was swept over the clock of the timeout. At offset 20 a single later read hangs; with four outstanding reads all are answered, but the first one gets 32 wrong bytes. The other offsets from 0 to 31 pass. Log: `sim_x8_abort_TMO32FROM18TO22.log`.
- Verdict: `fix`
- Fix: Advance reg_rq_sp in the abort branch when w_rs_skip is 1, or block w_rs_skip while i_abort is 1.
- Why: The done bit and the pointer are then updated together, so the pointer never rests on a finished entry.

### PB-06 A 128-byte wrap hangs with 64-byte buffers

- Location: `rtl/m_vlsit_axi4_frontend.sv:518`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1290`, `rtl/m_vlsit_axi4_frontend.sv:1318`
- Trigger: PARA_AXI_DATA_W = 64, PARA_RD_BUF_BYTES or PARA_WR_BUF_BYTES = 64 (legal values), blen = 00 (128 bytes) and a 16-beat WRAP burst of 8-byte beats.
- Behaviour: f_seg_bytes never cuts a wrapped segment (line 518). On a read, w_rs_room at 753 needs 64 free units in a buffer of 32 on x8, so the segment is never issued. On a write, the segment is pushed only after all its data are in the buffer (1318), but the copy stops when the buffer is full (1290), so it is never pushed.
- Expected: DEC-044: a segment is never larger than its buffer minus one memory unit. Section 8 lists 64 bytes as a legal buffer size.
- Impact: The AXI request never completes and every later request behind it is blocked, in a configuration that the specification allows.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Elaborate with 64-byte buffers and AXI 64, run 16-beat WRAP reads and writes with blen = 00, expect completion within a timeout.
- Test result: confirmed. 64-bit AXI, 64-byte buffers, blen = 00: the 128-byte WRAP read returns no data and the 128-byte WRAP write gets no response. Linear traffic in the same configuration passes. Log: `sim_x8b64_wrap_BLEN0.log`.
- Verdict: `fix`
- Fix: Treat a wrap as matching only when its units fit the buffer; otherwise use the two linear pieces. Alternatively raise the minimum buffer size to 128 bytes in the parameter check and in section 8.
- Why: A segment that can be reserved or buffered completely always reaches the controller, so the request completes.

### PB-07 RWDS latency indication sampled before the ISSI device guarantees it

- Location: `rtl/m_vlsit_hyperbus_phy.sv:233`, `rtl/m_vlsit_hyperbus_ctrl.sv:1076`, `rtl/m_vlsit_hyperbus_ctrl.sv:1148`
- Trigger: IS66WVH32M8DALL in variable latency with the recommended t_css = 1 at 200 MHz CK, when a refresh collides with the access.
- Behaviour: CS# falls two CK periods before the tick that ends state CA2, and reg_rwds_smp holds the pin value of one core clock earlier, that is 7.5 ns after CS# falls, before pad delays. The ISSI datasheet (Table 10.2) allows tDSV up to 12 ns. When the pin still shows LOW at the sample, the controller chooses the single latency although the device needs the double one. The datasheet does not state the level before tDSV; the test model shows LOW there.
- Expected: REQ-MEM-011: wait 2 x init_lat when RWDS is HIGH in the CA phase. DEC-040 assumes tDSV of at most 5 ns, which is not true for the ISSI device.
- Impact: The controller sends write data while the device is still in its additional latency, so the write is lost or lands at a wrong address; a read gets too few CK periods and times out.
- Severity: `High`
- Confidence: `FACT`
- Confirm: Device model with tDSV = 12 ns, RWDS HIGH on a refresh collision and an unknown level before tDSV; run reads and writes with t_css = 1, 2 and 3.
- Test result: confirmed. Variable latency, t_css = 1, a refresh collision on every access: tDSV of 5, 6 and 7 ns pass; at 8 and 12 ns the start-up never completes. t_css = 2 passes at 12 ns. The model has no pad delay and shows LOW before tDSV. Log: `sim_x8_latersv_FIX0COL1DSV10120CSS1.log`.
- Verdict: `fix`
- Fix: Take the RWDS sample later (for example at the last tick of the latency decision, with the count corrected), or require t_css of 2 or more for the ISSI device. With t_css = 2 the sample is at 12.5 ns, which leaves 0.5 ns before pad delays, so t_css = 3 is the safer setting.
- Why: The sample then falls after the datasheet maximum of tDSV plus the pad round trip, so the level is always valid.

### PB-08 First timeout of the first start-up is treated as the second one

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:773`, `rtl/m_vlsit_hyperbus_ctrl.sv:699`
- Trigger: hr_ctrl.tmo_act = 1, first start-up after enable with t_rp of 2 or more, and the ID0 read times out once.
- Behaviour: The first tick from OFF to RST writes reg_reinit = 0. On the next tick the current state is already RST and the next state is still RST, so line 773 writes 1. When the ID0 read times out, line 699 sees reg_reinit = 1 and enters HOLD instead of repeating the start-up.
- Expected: REQ-MEM-017 and section 10.1: with tmo_act = 1 a timeout runs the start-up again; only a second timeout during re-initialization enters HOLD.
- Impact: The automatic recovery that software selected does not work for the most likely case, a device that is slow at power-up. Software must resume by hand.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Model that ignores the first ID0 read: with tmo_act = 1 expect a second RESET# pulse and init_done = 1 without software.
- Test result: confirmed. tmo_act = 1 and the first ID0 read ignored by the model: only one RESET# pulse, then hold = 1 and init_done = 0. Log: `sim_x8_ftmo_.log`.
- Verdict: `fix`
- Fix: Write reg_reinit only on the entry into RST (current state not RST), and keep its value while the state stays in RST.
- Why: The flag then records how RST was entered and is no longer overwritten by the wait itself.

### PB-09 Refused enable starts later by itself

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:708`, `rtl/m_vlsit_hyperbus_ctrl.sv:1544`
- Trigger: Software writes hr_ctrl.en = 1 while a field is illegal, gets cfg_err, and then corrects the fields one register at a time.
- Behaviour: w_start_up is a level: en, cfg_valid and power good. The en bit stays 1 after the refusal, so the start-up begins in the clock in which the last illegal field becomes legal, even if software still has other registers to program. cfg_err is raised only on a rise of en in OFF (1544), so an illegal enable in STOP gives no event.
- Expected: ERR-003 and REQ-CSR-004: the enable is refused, software corrects the field and writes hr_ctrl.en again.
- Impact: The device can be initialized with an incomplete configuration, for example an old latency in CR0, and the CR0 value no longer equals the fields used later.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Enable with t_csm = 0, then write t_csm and wait: expect no RESET# activity until en is written again.
- Test result: confirmed. Enable with t_csm = 0 raises cfg_err; writing a legal t_csm alone releases RESET# and completes the start-up. Log: `sim_x8_refen_.log`.
- Verdict: `fix`
- Fix: Start on a rise of en with legal fields, or let hardware clear hr_ctrl.en on a refusal; raise cfg_err for every refused enable.
- Why: Each start then needs an explicit software action after the configuration is complete.

### PB-10 Resume after a failed start-up marks the device as initialized

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:681`, `rtl/m_vlsit_hyperbus_ctrl.sv:758`, `rtl/m_vlsit_hyperbus_ctrl.sv:836`
- Trigger: The ID0 read of the start-up times out and the controller enters HOLD; software then writes hr_ctrl.resume = 1, or first tries a device command to diagnose the fault.
- Behaviour: HOLD goes straight to READY and line 758 sets reg_init_done = 1, although the start-up never finished; with two chip selects CR0 and CR1 of chip select 1 were never written. In HOLD with init_done = 0, lines 836-841 reject every device command.
- Expected: REQ-MEM-017 requires the device command port to work in the hold state. init_done means that all initialization commands are complete (section 10.1).
- Impact: AXI traffic runs on a device whose latency register may still hold its default, so data can be wrong; software cannot read ID0 or CR0 to find the cause.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Time out ID0 of chip select 0 with two chip selects, try a command in HOLD, resume, and check CR0 of chip select 1.
- Test result: confirmed. Two chip selects: a device command in HOLD ends with err. After resume init_done is 1, although chip select 1 has received no register write. Log: `sim_x8cs2_resume_.log`.
- Verdict: `fix`
- Fix: On resume with init_done = 0 return to RST instead of READY, and accept device commands in HOLD whatever init_done is.
- Why: READY is then reached only through a complete start-up, and the command port works in HOLD as required.

### PB-11 o_idle misses APB, CSR handshake, command and AXI bridge activity

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperram_controller.sv:810`, `rtl/m_vlsit_hyperram_controller.sv:590`
- Trigger: PARA_AXI_CLK_ASYNC = 1 with a request already accepted by the bridge but not yet by the frontend; or a CSR write in the APB/core crossing; or hr_cmd.go = 1 before the command starts.
- Behaviour: o_idle uses only init_done, the frontend idle flag and the state of the transaction engine. The AXI bridge, the APB interface and the CSR handshake send no busy signal to the controller, and a pending hr_cmd.go is not included, so o_idle is 1 while accepted work is still under way.
- Expected: REQ-RST-002 lists the APB bus idle, the CSR handshake, the AXI/core bridge and no device command as conditions of o_idle.
- Impact: External reset logic that follows REQ-RST-003 can assert the core reset while a request is in the bridge; the AXI manager then never gets a response.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Assert the core reset on the first o_idle after a single AXI request at several clock ratios; check that no accepted request is lost.
- Test result: confirmed. Asynchronous AXI clock: o_idle is 1 after a read was accepted at the port. A reset applied on that o_idle loses the read (0 of 1 responses). The APB, CSR and command terms were not tested one by one. Log: `sim_x8as_idasync_.log`.
- Verdict: `fix`
- Fix: Add empty flags of the bridge FIFOs, the synchronized CSR request/acknowledge state and hr_cmd.go to o_idle.
- Why: Every place that can hold accepted work then keeps o_idle low, as the requirement lists.

### PB-12 B response and o_idle can come before CS# is high

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:794`, `rtl/m_vlsit_hyperbus_ctrl.sv:1473`, `rtl/m_vlsit_hyperbus_ctrl.sv:1412`
- Trigger: A memory write with ck_div of 4 or more, or a device register write at any ck_div.
- Behaviour: The pins follow the state machine by two CK periods. After END the state is IDLE while the pins still show the last data period with CS# low. The completion pulses start in that period, so with four or more core clocks per CK the B response is given before CS# rises; after a register write o_idle is already 1.
- Expected: REQ-FUNC-002: B only after the transaction has ended with CS# HIGH. REQ-RST-002: o_idle only when every CS# is HIGH.
- Impact: A reset asserted on o_idle can cut the last CK period of a device register write. For memory writes the effect is only that B is early by less than one CK period.
- Severity: `Low`
- Confidence: `FACT`
- Confirm: Assertion: at the rise of o_idle and at every B handshake with wr_posted = 0, all o_hb_cs_n bits are 1; run with ck_div 2, 4 and 8.
- Test result: confirmed. ck_div = 4 and 8: 10 of 10 B responses come while CS# is low. ck_div = 2: none. After a device register write o_idle rises while CS# is low at every ck_div. Log: `sim_x8_idle_DIV4.log`.
- Verdict: `fix`
- Fix: Delay the completion pulses and the idle term by two ticks, or add the pin state of CS# to both conditions.
- Why: Completion is then reported from the pins and not from a state that runs ahead of them.

### PB-13 A small t_csm passes cfg_valid but cannot be kept

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:1082`, `rtl/m_vlsit_hyperbus_ctrl.sv:465`
- Trigger: t_csm programmed between 1 and the transaction overhead, for example 10 with fixed latency 7 on a slow CK.
- Behaviour: When t_csm is not larger than CSS + 4 + latency, line 1083 forces one data period. CS# then stays low for CSS + CA + latency + data, about 19 periods with the defaults, although the limit is 10. f_cs_valid accepts every value from 1 to 800.
- Expected: REQ-MEM-003: the CS#-low interval shall never exceed t_csm. REQ-MEM-005 makes 1 to 800 legal, which cannot be satisfied together.
- Impact: The refresh limit of the device is exceeded without any flag, so data retention is not guaranteed at low CK frequency.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Program t_csm = 1, 10 and the exact minimum; measure CS# low at the pins and check cfg_valid.
- Test result: confirmed. t_csm = 1 and 10 give cfg_valid = 1, but CS# stays low for 19 CK. t_csm = 19 is kept. Log: `sim_x8_csmin_CSM10.log`.
- Verdict: `fix`
- Fix: Require t_csm to be at least CSS + 5 + twice init_lat in f_cs_valid, and change REQ-MEM-005 and TEST-MEM-003 to that range.
- Why: Every accepted configuration then leaves room for at least one data unit inside the limit.

### PB-14 Odd-start byte WRAP crosses the group in hybrid mode

- Location: `rtl/m_vlsit_axi4_frontend.sv:733`, `rtl/m_vlsit_axi4_frontend.sv:734`, `rtl/m_vlsit_axi4_frontend.sv:700`
- Trigger: hr_dN_cfg.hybrid = 0 (hybrid sequence, not the reset value), blen = 16 bytes, and an AXI WRAP of 16 one-byte beats that starts at an odd address.
- Behaviour: The lead pad byte makes the segment nine units although the group has eight. In legacy wrap mode the ninth unit wraps to the first word again and supplies the missing byte. In hybrid mode the device leaves the group after one wrap, so the ninth unit is the first word of the next group. A read returns one wrong byte; a write leaves its own byte unwritten and changes one byte of the next group.
- Expected: REQ-IF-003: data and byte lanes are unchanged. CR0[2] = 0 selects the hybrid sequence in the x8 datasheets.
- Impact: One wrong byte per read. A write damages two bytes: its own last byte and one byte of the next group.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: All odd starts of 16 x 1 byte WRAP reads and writes with hybrid = 0 on a model with the hybrid sequence.
- Test result: confirmed. Hybrid mode, 16 x 1 byte: all 8 odd starts fail, with one wrong byte per read and two wrong bytes per write. Legacy mode passes. Log: `sim_x8_oddwr_BLEN2HYB0.log`.
- Verdict: `fix`
- Fix: Do not match a wrap to the device group when the start is odd (use two linear pieces), at least when hybrid = 0.
- Why: The split pieces are linear and stay inside the wrap region, so the device burst sequence no longer matters.

### PB-15 Long sequential bursts miss the 90 percent target, writes by up to 20 points

- Location: `rtl/m_vlsit_axi4_frontend.sv:68`, `rtl/m_vlsit_axi4_frontend.sv:753`, `rtl/m_vlsit_axi4_frontend.sv:1271`, `rtl/m_vlsit_axi4_frontend.sv:1182`, `rtl/m_vlsit_hyperbus_ctrl.sv:974`
- Trigger: x8, 32-bit AXI, variable latency, t_csm = 160, 100 back-to-back sequential bursts with the default 256-byte buffers.
- Behaviour: Reads of 256 bytes: the largest segment is 254 bytes, so each burst is 254 + 2 bytes, and the next segment needs 127 free units that are still reserved; the cost is 144 CK for 128 data CK. Writes of 32 to 128 bytes: the four write entries stay occupied until the merged transaction has ended (line 1182), and a 32-bit beat needs about three core clocks to enter the buffer (line 1271). CS# is then high for 29 CK between transactions, and in 28 of them no segment is ready.
- Expected: REQ-PERF-002 (hard): at least 90 percent for long sequential requests.
- Impact: A hard performance requirement is missed for 256-byte and 1 KB reads and for writes of every measured size. With the reset default (fixed latency) 256-byte bursts reach about 85 percent.
- Severity: `Medium`
- Confidence: `FACT`
- Confirm: Cycle count of 100 sequential reads and writes of 64, 128, 256 and 1024 bytes against an independent model.
- Test result: confirmed. Efficiency in percent, read / write: 32 bytes 90.9 / 70.3, 64 bytes 90.4 / 76.6, 128 bytes 90.4 / 76.6, 256 bytes 88.9 / 89.5, 1024 bytes 88.9 / 89.5. With 512-byte buffers 256-byte bursts give 90.3 / 76.6. Fixed latency gives 84.8 / 85.3. Log: `sim_x8_perf_FIX0BYTES256.log`.
- Verdict: `fix`
- Fix: Reads: enlarge the read buffer to 512 bytes, or reserve space against units that drain (measured: 90.3 percent with 512 bytes). Writes: a larger buffer alone does not help (76.6 percent with 512 bytes). Free the write entry, or accept the next address, before the transaction has ended, and accept one W beat per clock.
- Why: The following segment is then ready while the current transaction is still open, so the merge can fill the t_csm window.

### PB-16 Two rejects in one clock count once

- Location: `rtl/m_vlsit_axi4_frontend.sv:1610`, `rtl/m_vlsit_axi4_frontend.sv:1615`
- Trigger: An AR and an AW request are rejected with the same response code in the same clock.
- Behaviour: The two conditions are combined with OR and the counter adds one, so hr_err_cnt shows one error although two requests were answered with DECERR or SLVERR. The address logs of both channels are still correct.
- Expected: ERR-001 and ERR-002: each rejected request is counted.
- Impact: The error statistic is too low by one per coincidence; no data are affected.
- Severity: `Low`
- Confidence: `FACT`
- Confirm: Drive an out-of-range AR and AW in the same clock and read hr_err_cnt.
- Test result: confirmed. An out-of-range AR and AW in one clock: decerr_cnt = 1 instead of 2. Log: `sim_x8_errcnt_.log`.
- Verdict: `fix`
- Fix: Add the two conditions as a two-bit sum and saturate at 16'hFFFF.
- Why: Each channel then contributes its own increment.

### PB-17 Merged traffic of one direction starves the other direction

- Location: `rtl/m_vlsit_hyperbus_ctrl.sv:881`, `rtl/m_vlsit_hyperbus_ctrl.sv:887`, `rtl/m_vlsit_hyperbus_ctrl.sv:1125`, `rtl/m_vlsit_hyperbus_ctrl.sv:1162`
- Trigger: hr_ctrl.merge_en = 1 (reset value), a continuous stream of sequential requests in one direction and one waiting request in the other. It occurs in every arbitration mode, including round robin.
- Behaviour: A merge near the limit adds more units than the transaction may still send. When the transaction ends at t_csm, reg_units_left is not 0, so the next pick is the continuation at line 887, which has priority over the arbitration. The continuation merges again, and the cycle repeats. The arbitration is never evaluated and reg_consec stays at 1 (1125-1132), because a merge at 1162 does not count.
- Expected: REQ-FUNC-003: no starvation in each arbitration mode. ASM-003 and section 10.4: after 8 consecutive segments of the preferred direction one segment of the other direction is served.
- Impact: The waiting request gets no response as long as the stream continues: a write was served only after all 394 later reads. A display or DMA read stream can block CPU writes for an unlimited time. The same priority order also delays device commands and the other chip select (by reading, not tested).
- Severity: `High`
- Confidence: `FACT`
- Confirm: Sequential 32-byte reads with one waiting write in all three arbitration modes: count the reads served before the write. Repeat with writes as the stream.
- Test result: confirmed. One write against a stream of 32-byte reads: 94 of 100 and 394 of 400 reads are answered before the write, that is until the stream ends, in read priority and also in round robin (94 of 100). With merge_en = 0 only 2 reads pass. Log: `sim_x8_arb_ARB1NR400.log`.
- Verdict: `fix`
- Fix: Count merged segments in reg_consec, and refuse a merge when the bound is reached or, in round robin, when the other direction waits. A merge must also not leave a remainder that starts another merge.
- Why: The transaction then ends without a remainder, so the arbitration runs again and serves the waiting direction.

### PB-18 CK is not centred in the data for ck_div above 2

- Location: `rtl/m_vlsit_hyperbus_phy.sv:220`, `rtl/m_vlsit_hyperbus_phy.sv:190`
- Trigger: Any transfer with ck_phase = 0 and ck_div programmed to 4 or more.
- Behaviour: The falling-edge flop delays CK by half a core clock whatever ck_div is. The data half period lasts ck_div / 2 core clocks, so with ck_div = 4 the CK edge comes 25 percent into the data window instead of 50 percent.
- Expected: REQ-MEM-009: CK edges are centered in the write data of every DDR half period.
- Impact: Setup time stays 1.25 ns at a 400 MHz core clock and does not grow with the slower CK. The device still meets 0.5 ns, but board margin is lower than the specification states.
- Severity: `Low`
- Confidence: `FACT`
- Confirm: Measure the DQ to CK offset at the pins for ck_div 2, 4 and 8.
- Test result: confirmed. DQ setup before CK is 1.25 ns at ck_div 2, 4 and 8, while the hold time grows from 1.25 to 3.75 and 8.75 ns. Log: `sim_x8_ckctr_DIV4.log`.
- Verdict: `fix`
- Fix: Delay CK by ck_div / 4 core clocks (rising or falling edge flop by parity), or limit the requirement to ck_div = 2.
- Why: The offset then scales with the period and the edge stays in the middle of the window.

### PB-19 Capture overrun flag is not connected

- Location: `rtl/m_vlsit_hyperbus_phy.sv:295`, `rtl/m_vlsit_cap_ring.sv:112`
- Trigger: The capture ring receives extra RWDS edges, for example from a glitch on the strobe or a wrong tap setting.
- Behaviour: The ring computes o_overrun, but the PHY leaves the port open. The controller takes the next entries as data and no status, interrupt or timeout reports the fault. In normal operation the ring cannot overrun, because the core reads faster than the device writes.
- Expected: Section 10.4: the ring flags an overrun.
- Impact: A strobe fault returns wrong read data with OKAY, which makes board bring-up of the delay tap harder.
- Severity: `Low`
- Confidence: `FACT`
- Confirm: Inject extra RWDS pulses during a read and check that a status bit or interrupt is raised.
- Test result: not simulated. No simulation: the open port is visible in the source, and Verilator reports it as an empty pin connection. Log: `lint_x8_a32_cs1_as0.log`.
- Verdict: `fix`
- Fix: Route the flag to a sticky status or interrupt bit, or remove it and the sentence in section 10.4.
- Why: Software then sees that the captured data are not reliable.

### PB-20 x16 wrap group is twice as long as the RTL assumes

- Location: `rtl/m_vlsit_axi4_frontend.sv:525`, `rtl/m_vlsit_axi4_frontend.sv:700`, `rtl/m_vlsit_axi4_frontend.sv:1227`
- Trigger: PARA_MEM_DQ_W = 16 and an AXI WRAP burst whose length equals the byte size that the RTL derives from blen, starting inside the group.
- Behaviour: f_blen_bytes returns 128, 64, 16 and 32 bytes for the codes 00, 01, 10 and 11 on both widths. The x16 devices count the burst length in 16-bit words, so the same codes select groups of 256, 128, 32 and 64 bytes. The frontend therefore issues a wrapped burst for a burst that covers only half of the device group.
- Expected: The wrap group of the device equals the AXI wrap length when a wrapped burst is used (REQ-IF-003, DEC-020). The x16 burst lengths are given in 16-bit words in the S80KS2564 and W958D6NBKX datasheets.
- Impact: Every matching WRAP that does not start at the group boundary returns wrong data or writes to the wrong half of the device group. PB-01 and PB-02 hide this bug today; it appears as soon as they are fixed.
- Severity: `High`
- Confidence: `FACT`
- Confirm: x16 model from the datasheet, WRAP reads and writes at every start offset for all four blen codes.
- Test result: confirmed. Shown in a scratch copy with PB-01 and PB-02 corrected, because the delivered RTL fails before it reaches this case: 7 of 7 non-zero start offsets fail for reads and writes. With the group size corrected as well, the test passes. Log: `sim_x16fa_wrap_BLEN3.log`.
- Verdict: `fix`
- Fix: Multiply the four sizes by LPARA_UNIT_BYTES / 2 in f_blen_bytes, and state the group size for x8 and x16 in the CSR workbook and in the specification.
- Why: The match then compares the AXI wrap with the real group of the device; other lengths use two linear pieces.

## 4. Findings

**Findings register.** The engineer replaces `Pending` with `Fix RTL`, `Update document`, `Waive` or `Need more info` and fills the last three columns.

| ID | Severity | Title | Evidence | Proposed verdict | Engineer Confirmation | Engineer | Date | Resolution |
|---|---|---|---|---|---|---|---|---|
| PB-01 | Critical | x16 memory address sent in 16-bit words instead of 32-bit double words | `rtl/m_vlsit_hyperbus_ctrl.sv:932` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-001/runs.json` |
| PB-02 | Critical | x16 register writes and reads use the wrong byte format | `rtl/m_vlsit_hyperbus_ctrl.sv:1255` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-002/runs.json` |
| PB-03 | High | Wrapped segment continues at a linear address after a t_csm split | `rtl/m_vlsit_hyperbus_ctrl.sv:887` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-003/runs.json` |
| PB-04 | High | Deadlock when a device command is pending while the controller stops | `rtl/m_vlsit_hyperbus_ctrl.sv:831` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-004/runs.json` |
| PB-05 | High | Read splitter pointer is lost when an abort meets a rejected read | `rtl/m_vlsit_axi4_frontend.sv:695` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-005/runs.json` |
| PB-06 | High | A 128-byte wrap hangs with 64-byte buffers | `rtl/m_vlsit_axi4_frontend.sv:518` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-006/runs.json` |
| PB-07 | High | RWDS latency indication sampled before the ISSI device guarantees it | `rtl/m_vlsit_hyperbus_phy.sv:233` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-007/runs.json` |
| PB-08 | Medium | First timeout of the first start-up is treated as the second one | `rtl/m_vlsit_hyperbus_ctrl.sv:773` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-008/runs.json` |
| PB-09 | Medium | Refused enable starts later by itself | `rtl/m_vlsit_hyperbus_ctrl.sv:708` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-009/runs.json` |
| PB-10 | Medium | Resume after a failed start-up marks the device as initialized | `rtl/m_vlsit_hyperbus_ctrl.sv:681` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-010/runs.json` |
| PB-11 | Medium | o_idle misses APB, CSR handshake, command and AXI bridge activity | `rtl/m_vlsit_hyperbus_ctrl.sv:794` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-011/runs.json` |
| PB-12 | Low | B response and o_idle can come before CS# is high | `rtl/m_vlsit_hyperbus_ctrl.sv:794` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-012/runs.json` |
| PB-13 | Medium | A small t_csm passes cfg_valid but cannot be kept | `rtl/m_vlsit_hyperbus_ctrl.sv:1082` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-013/runs.json` |
| PB-14 | Medium | Odd-start byte WRAP crosses the group in hybrid mode | `rtl/m_vlsit_axi4_frontend.sv:733` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-014/runs.json` |
| PB-15 | Medium | Long sequential bursts miss the 90 percent target, writes by up to 20 points | `rtl/m_vlsit_axi4_frontend.sv:68` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-015/runs.json` |
| PB-16 | Low | Two rejects in one clock count once | `rtl/m_vlsit_axi4_frontend.sv:1610` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-016/runs.json` |
| PB-17 | High | Merged traffic of one direction starves the other direction | `rtl/m_vlsit_hyperbus_ctrl.sv:881` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-017/runs.json` |
| PB-18 | Low | CK is not centred in the data for ck_div above 2 | `rtl/m_vlsit_hyperbus_phy.sv:220` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-018/runs.json` |
| PB-19 | Low | Capture overrun flag is not connected | `rtl/m_vlsit_hyperbus_phy.sv:295` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-019/runs.json` |
| PB-20 | High | x16 wrap group is twice as long as the RTL assumes | `rtl/m_vlsit_axi4_frontend.sv:525` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | fixed on branch `fix/hyperram-critical-high`, `bug_fix/BUG-020/runs.json` |
| F-001 | High | The device models copy the controller, so x16 errors cannot be seen | `verification/tests/verificationm_vlsit_hr_x16_from_x8.sv` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-021 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-002 | Critical | The x16 address unit and register byte order are not specified | `spec/HyperRAM_Controller_Design_Specification.md:421` | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.4, DEC-053 |
| F-003 | High | No verification result can be reproduced from the repository | `Makefile` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-022 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-004 | High | No SDC, CDC, RDC, lint or synthesis evidence | `spec/HyperRAM_Controller_Design_Specification.md:802` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-023 in `bug_report/`: Fix SDC, done on branch `fix/hyperram-critical-high` |
| F-005 | High | Illegal parameter values are not rejected | `rtl/m_vlsit_hyperram_controller.sv:21` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-024 in `bug_report/`: fixed on branch `fix/hyperram-critical-high` |
| F-006 | Medium | Contradictions inside the specification | `spec/HyperRAM_Controller_Design_Specification.md:205` | fix | Update document | Nguyen Quan | 2026-12-26 | BUG-025 in `bug_report/`: Update document, done on branch `fix/hyperram-critical-high` |
| F-007 | Medium | A posted write can be lost after OKAY | `rtl/m_vlsit_axi4_frontend.sv:1137` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-026 in `bug_report/`: fixed on branch `fix/hyperram-critical-high` |
| F-008 | Medium | The timeout does not cover all waits that REQ-MEM-016 lists | `rtl/m_vlsit_hyperbus_ctrl.sv:585` | fix | Update document | Nguyen Quan | 2026-12-26 | BUG-027 in `bug_report/`: Update document, done on branch `fix/hyperram-critical-high` |
| F-009 | Medium | RWDS is sampled by a single flop | `rtl/m_vlsit_hyperbus_phy.sv:233` | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.5, section 17.1.3 and SDC: timed path, one stable sample |
| F-010 | Medium | The file list omits the 000_Common cells | `rtl/filelist.f` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-028 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-011 | High | DFT, area, power and safety are open | `spec/HyperRAM_Controller_Design_Specification.md:758` | fix | Pending |  |  |  |
| F-012 | Medium | Performance has zero margin and one figure is not recorded | `spec/HyperRAM_Controller_Design_Specification.md:485` | fix | Update document | Nguyen Quan | 2026-12-26 | specification 0.5, section 10.3 and TBD-012: measured figures and margin |
| F-013 | High | Tests do not reach the failing scenarios | `verification/tests/verificationm_vlsit_tb_hyperram_cov.sv` | fix | Fix RTL | Nguyen Quan | 2026-12-26 | BUG-030 in `bug_report/`: Fix setup, done on branch `fix/hyperram-critical-high` |
| F-014 | Low | Market comparison has no external source | `spec/HyperRAM_Controller_Design_Specification.md:86` | none | Pending |  |  |  |

### F-001 The device models copy the controller, so x16 errors cannot be seen

- Evidence: `verification/tests/verificationm_vlsit_hr_x16_from_x8.sv`, `verification/tests/verificationm_vlsit_hr_model.sv`
- Severity: `High`
- Assessment: Both x16 models use the 16-bit word address and the register format of the controller. The adapter even says that it follows what the controller sends. A passing x16 run therefore proves only that the RTL agrees with itself, which is why PB-01 and PB-02 stayed hidden.
- Verdict: `fix`
- Fix: Write an x8 and an x16 device model from the datasheets only, and check both with datasheet transaction examples before connecting the RTL.
- Why: An independent model gives a second opinion on address unit, register format and burst sequence.

### F-002 The x16 address unit and register byte order are not specified

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:421`
- Severity: `Critical`
- Assessment: The table refers the x16 CA layout to DEC-037, and DEC-037 defines only the length of the CA. Nothing states that the x16 devices address 32-bit double words or that register data use DQ[7:0] only. The RTL follows the missing text and is wrong (PB-01, PB-02).
- Verdict: `fix`
- Fix: Add an x16 CA table, the address unit, the register data format and the 4-byte alignment rule to sections 6.3 and 9, with the datasheet clause.
- Why: The RTL and the models can then be written and checked against one stated contract.

### F-003 No verification result can be reproduced from the repository

- Evidence: `Makefile`, `verification/env/verificationrun_cov.sh`, `verification/env/verificationrun_smoke.sh`, `.gitignore`
- Severity: `High`
- Assessment: Test file names lost their separator, run_cov.sh expects paths and a cov_main.cpp that are not tracked, run_smoke.sh needs an untracked vendor model, and the Makefile target verify only prints a message. .gitignore excludes *.cpp, *.log and *.rpt, so neither the C++ main nor any result is committed. README names results that have no log.
- Verdict: `fix`
- Fix: Restore the file names, track the needed sources, make one command run the regression, and commit a dated result summary with the RTL commit.
- Why: Every claim of the README can then be repeated on the delivered RTL.

### F-004 No SDC, CDC, RDC, lint or synthesis evidence

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:802`, `lint/.gitkeep`
- Severity: `High`
- Assessment: The SDC in section 17 is marked as not executable and uses TBD variables. The lint folder is empty; the 61 lint and 31 rule warnings named in the README have no report. The 400 MHz PHY paths and the capture clock have no timing evidence at all. Lint was run during this review: 0 errors and 62 to 66 warnings by configuration, of which 27 are in the RTL of this IP and the others in shared modules. The count differs from the README. No CDC, RDC or timing tool was run.
- Verdict: `fix`
- Fix: Deliver an executable SDC with CLK-CORE, CLK-CAP and the generated CK, then lint, CDC, RDC and a trial synthesis with dated reports; fix warnings rather than waive them.
- Why: The clock structure and the half-period CK path become checkable before integration.

### F-005 Illegal parameter values are not rejected

- Evidence: `rtl/m_vlsit_hyperram_controller.sv:21`, `spec/HyperRAM_Controller_Design_Specification.md:418`
- Severity: `High`
- Assessment: Section 8 promises an elaboration-time $error for every parameter outside its range. A search of the whole rtl folder finds no $error. A wrong width, a buffer that is not a power of two or a size that is not a multiple of the page elaborates silently.
- Verdict: `fix`
- Fix: Add a generate block with $error checks for all nine parameters and their dependencies, in the project coding style.
- Why: A wrong configuration then stops the build instead of failing in silicon.

### F-006 Contradictions inside the specification

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:205`, `spec/HyperRAM_Controller_Design_Specification.md:178`, `spec/HyperRAM_Controller_Design_Specification.md:231`, `spec/HyperRAM_Controller_Design_Specification.md:958`
- Severity: `Medium`
- Assessment: REQ-MEM-016 counts a timeout in hr_err_cnt, DEC-047 says it is not counted, and the RTL follows DEC-047. Section 5.3 lets the frontend split at t_csm, DEC-046 gives this to the controller. Section 4 describes request merging as off after reset, while the CSR reset value 0x10 turns it on. PARA_MEM_SIZE_BYTES starts at 1 but must be a multiple of the page. Document paths name reference/md_doc, the files are under research/reference/md_doc.
- Verdict: `fix`
- Fix: Correct each sentence to the approved decision and the CSR workbook.
- Why: One reading remains for each behaviour, so RTL and tests can be judged.

### F-007 A posted write can be lost after OKAY

- Evidence: `rtl/m_vlsit_axi4_frontend.sv:1137`, `rtl/m_vlsit_axi4_frontend.sv:1548`
- Severity: `Medium`
- Assessment: With wr_posted = 1 the B response is OKAY before the data reach the RAM. An abort marks the entry as aborted and drops its data. SLVERR can no longer be returned, and the timeout log describes the read that timed out, not the lost write.
- Verdict: `fix`
- Fix: State the loss in the specification and add a sticky status or interrupt bit for a posted write that was dropped.
- Why: Software can then reload the data it believed to be stored.

### F-008 The timeout does not cover all waits that REQ-MEM-016 lists

- Evidence: `rtl/m_vlsit_hyperbus_ctrl.sv:585`, `rtl/m_vlsit_hyperbus_ctrl.sv:1557`
- Severity: `Medium`
- Assessment: The detector runs only while read units are expected. The RWDS level in the CA phase is sampled once and never waited for, and a write has no check. A device command killed by a timeout sets err but not done, which no text describes.
- Verdict: `fix`
- Fix: Remove the CA-phase level from the requirement, or define what is measured; describe the end of a killed command.
- Why: The requirement then describes a condition that exists and can be tested.

### F-009 RWDS is sampled by a single flop

- Evidence: `rtl/m_vlsit_hyperbus_phy.sv:233`
- Severity: `Medium`
- Assessment: The RWDS level comes from the device after a delay that is not related to the core clock. One flop samples it, and the value decides the latency. With 5 ns tDSV the margin is 2.5 ns before pad delays; no constraint in section 17 covers it. The simulation confirms the sample point: tDSV of 7 ns passes and 8 ns fails with t_css = 1.
- Verdict: `fix`
- Fix: Define the sample point and an input delay constraint, or use a synchronizer cell and sample one core clock later in the CA phase.
- Why: The decision is then taken from a settled value with a timing check behind it.

### F-010 The file list omits the 000_Common cells

- Evidence: `rtl/filelist.f`, `rtl/m_vlsit_hyperram_controller.sv:328`, `rtl/m_vlsit_hyperbus_phy.sv:272`
- Severity: `Medium`
- Assessment: Section 13 says that the list includes the 000_Common modules. The list has no m_vlsit_tie, m_vlsit_clk_inv or synchronizer cell. Verilator with this list alone stops with six missing-module errors; it elaborates once the library cells are added.
- Verdict: `fix`
- Fix: Add the library files, or a nested library list, and check elaboration in the regression.
- Why: An integrator can then build the IP from the delivered list.

### F-011 DFT, area, power and safety are open

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:758`, `spec/HyperRAM_Controller_Design_Specification.md:627`, `spec/HyperRAM_Controller_Design_Specification.md:848`
- Severity: `High`
- Assessment: Scan architecture, test clocks, area, power and the safety level are all TBD. The IP has a clock derived from an external strobe and an inverted capture clock, which need a test clock path that is not planned. A generic Yosys mapping of the default x8 configuration gives 7,115 flip-flops and 25,280 logic gates before optimization. This is a proxy without a cell library, not an area result.
- Verdict: `fix`
- Fix: Decide the scan clock bypass for i_clk_cap and its inverted copy, and record area and power from a trial synthesis.
- Why: The capture domain becomes testable and the integrator can budget the IP.

### F-012 Performance has zero margin and one figure is not recorded

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:485`, `spec/HyperRAM_Controller_Design_Specification.md:973`
- Severity: `Medium`
- Assessment: The recorded values are exactly 50.0 percent and 100.0 ns, equal to the limits. The reset default (fixed latency) gives 41.0 percent, 58.2 percent and 135.0 ns. No value is recorded for the 90 percent target of long requests, although TBD-012 is closed; the measurement of this review misses that target (PB-15).
- Verdict: `fix`
- Fix: Record the long-request case, state in the software guide that variable latency is needed, and reopen TBD-012.
- Why: The hard requirement then has evidence for all three request classes.

### F-013 Tests do not reach the failing scenarios

- Evidence: `verification/tests/verificationm_vlsit_tb_hyperram_cov.sv`
- Severity: `High`
- Assessment: No testbench file names a TEST ID of section 15. The coverage bench keeps the default t_csm in its WRAP tests, does not overlap several requests of one direction, reads ID and command data without comparing them, and has no checker for tCSM, tCSHI or tRWR.
- Verdict: `fix`
- Fix: Add the directed tests of the test plan, map them to the TEST IDs, and bind timing assertions to the pins.
- Why: Each requirement then has a named check that can fail.

### F-014 Market comparison has no external source

- Evidence: `spec/HyperRAM_Controller_Design_Specification.md:86`
- Severity: `Low`
- Assessment: The review did not collect market data. The feature list (two chip selects, timeout recovery, merging, two widths) reads as competitive, but this is a judgement without a dated source.
- Verdict: `none`

## 5. Actions

| Action | Owner | Blocks sign-off |
|---|---|---|
| Fix the x16 address unit and register format, and specify both (PB-01, PB-02, PB-20, F-002) | RTL and specification | yes |
| Write independent x8 and x16 device models from the datasheets (F-001, F-013) | verification | yes |
| Fix wrap splitting, the stop deadlock, the abort pointer, the 64-byte buffer hang and the starvation by merged traffic (PB-03, PB-04, PB-05, PB-06, PB-17) | RTL | yes |
| Move the RWDS sample, or require a larger t_css for ISSI (PB-07, F-009) | RTL and specification | yes |
| Make one command run the regression and commit dated results (F-003, F-010) | verification | yes |
| Deliver an executable SDC and run lint, CDC, RDC and a trial synthesis (F-004, F-011) | SDC/timing | yes |
| Correct start-up, resume, o_idle, t_csm range and parameter checks (PB-08, PB-09, PB-10, PB-11, PB-13, F-005) | RTL | yes |
| Rework the write acceptance and the read buffer to reach 90 percent, or change the target (PB-15, F-012) | RTL and specification | yes |
| Resolve the remaining Low items and the document contradictions (PB-12, PB-14, PB-16, PB-18, PB-19, F-006, F-007, F-008) | RTL and specification | no |

### Approved test plan and results

The user approved the plan on 2026-12-26. The device model, the testbench and the logs are in `C:/AIUsage/sessions/2026-12-26_hyperram-review` (folders `sim` and `logs`); they are not part of the repository. Tools: Icarus Verilog, Verilator, slang and Yosys from OSS CAD Suite.

| Step | Test | Tool | Result |
|---|---|---|---|
| 1 | Lint of the RTL, with and without the library cells | Verilator, slang | filelist.f alone: 6 missing modules (F-010). With the cells: 0 errors in 4 configurations, 62 to 66 warnings; slang 0 errors and 4 warnings |
| 2 | Start-up, write and read at shifted addresses on x8 and x16 models | Icarus | x8 passes, also 300 random transfers per run in four runs (32-bit and 64-bit AXI, fixed and variable latency). x16 fails: PB-01, PB-02 |
| 3 | Wrapped bursts at every offset, small t_csm, hybrid mode, 64-byte buffers | Icarus | PB-03, PB-06, PB-13, PB-14 confirmed; PB-20 found |
| 4 | Stop, timeout, resume and refused enable | Icarus | PB-04, PB-05, PB-08, PB-09, PB-10 confirmed |
| 5 | Late RWDS with refresh collisions | Icarus | PB-07 confirmed; t_css = 2 passes without pad delay |
| 6 | Pin checks at o_idle and B, CK position, reset on o_idle, error counter | Icarus | PB-11, PB-12, PB-16, PB-18 confirmed |
| 7 | Efficiency of 100 sequential bursts of 32 to 1024 bytes; one write against a read stream | Icarus | PB-15 confirmed and worse for writes; PB-17 raised to High |
| 8 | Elaboration and generic mapping | Yosys | No latch in x8 and x16, with one chip select and with two chip selects plus an asynchronous 64-bit AXI. Mapped x8 default: 7,115 flip-flops, 25,280 logic gates, not optimized (proxy) |

### Lint warnings

The default x8 configuration gives 66 warnings. None was waived and no RTL was changed.

| Type | Count | Where | Reason |
|---|---|---|---|
| PINCONNECTEMPTY | 25 | 003_AsyncAXI4Bridge | Unused FIFO status outputs left open on purpose; outside this IP |
| PINCONNECTEMPTY | 13 | this IP | 10 in the AXI CDC wrapper, 2 in the top and 1 in the PHY. The one in the PHY is the overrun flag (PB-19) |
| UNUSEDSIGNAL | 14 | this IP | Carry and spare bits, and clock and reset ports of the CDC wrapper in the synchronous configuration. `i_axi_wlast` is also unused: the write path counts beats and does not check WLAST |
| BLKSEQ | 7 | 000_Common | Blocking assignments in the clocked process of the FIFO synchronizer cell; outside this IP |
| PINMISSING | 5 | 003_AsyncAXI4Bridge | `o_rd_blk` is not connected; outside this IP |
| UNUSEDPARAM | 2 | 000_Common | Type constants that this configuration does not use; outside this IP |

## 6. Limits

- No CDC, RDC or STA tool was run. The Yosys mapping has no cell library, and its optimization step was stopped at the time limit.
- The device model has ideal pads and no timing checks for tCSHI, tRWR or tCSM; only the length of CS# low was measured. No vendor model was used for comparison.
- PB-20 and the x16 results behind PB-01 were obtained on a scratch copy of the RTL. x16 variable latency, the write stream against a waiting read, and the abort sweep beyond offset 31 were not run.
- The CSR workbook (.xlsx) and most of the generated register file were not read; CSR_GENERATED.md was read in full. The two files were not compared.
- The smoke testbench, the coverage report script and the documents under verification/docs were not read in full.
- Pad, board and process timing are not available, so PB-07, PB-18 and F-009 use datasheet and clock numbers only.
- The market position was not compared with an external source.
- The library modules of 000_Common, 001_AsyncGrayFIFO and 003_AsyncAXI4Bridge are outside this review.

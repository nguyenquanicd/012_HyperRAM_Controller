# Trial synthesis, CDC/RDC structure and SDC object check, 2026-12-26

RTL: commit `af7061a` with the scan bypass of BUG-029. Command: `make syn` (`syn/run_structure_check.py`), Yosys with the slang frontend of the OSS CAD Suite.

**What this is not.** No cell library was supplied (TBD-007), so there is no slack, no area in um2 and no power. No sign-off CDC, RDC or STA tool was available. The CDC list below is a structural list made from the netlist by the script of this folder and reviewed by hand. The SDC file was run by a Tcl interpreter that checks that every named port, pin and clock exists; it was not read by an STA tool.

## Size

| Configuration | Flip-flops | Generic gates | Latches | Yosys `check` problems |
|---|---|---|---|---|
| x8, AXI 32 | 6956 | 24187 | 0 | 0 |
| x16, AXI 32 | 7073 | 23599 | 0 | 0 |
| x8, AXI 64, asynchronous AXI clock | 10379 | 28137 | 0 | 0 |
| x16, AXI 64, two chip selects | 7186 | 24995 | 0 | 0 |

Most flip-flops are the two 256-byte buffers (2 x 2048 data bits plus write strobes), which are registers.

## Review of the crossings

| Crossing | Found in the netlist | Result |
|---|---|---|
| CDC-001 | APB request and acknowledge flops end in synchronizer cells. `reg_addr`, `reg_wdata`, `reg_wstrb` go to the registers and `reg_rdata` goes back without a synchronizer: they are held stable by the request and acknowledge handshake | As specified |
| CDC-002 | `i_mem_pwr_good` ends in a synchronizer cell | As specified |
| CDC-003 | Gray write pointer of the capture ring ends in synchronizer cells (`reg_wbin` is its top bit, which is equal in Gray and binary code). `reg_mem` is read only below the synchronized pointer. Nothing goes from `CLK-CORE` to `CLK-CAP` | As specified |
| CDC-004 | Five FIFOs of the asynchronous bridge: Gray pointers into synchronizers, memory data qualified by the pointers. No AXI signal bypasses the bridge | As specified |
| CDC-005 | `reg_apb_busy` and `reg_busy` (asynchronous AXI clock only) end in synchronizer cells | As specified |
| RWDS level | `i_hb_rwds` goes to one flop. It is a timed input and not an asynchronous crossing: one sample is used, at a time when the level is stable (Section 17.1.3 of the specification); the SDC constrains it | Needs the pad and board delay of the SoC |

**RDC.** No path between flops of one clock with different resets was found in any configuration. The flops without reset are buffer and payload registers, which are read only when a pointer or valid flop with a reset says so.

## Scan mode of the capture clock (DEC-067)

With `i_scan_mode` = 1 every flop of `i_clk_cap` uses the rising edge in all four configurations; in function mode the capture ring uses the falling edge. The one falling-edge flop of `i_clk_core` is `reg_ck_f` of the CK output, in both modes.

## Output of the script

~~~text
== x8 defaults
size: flip-flops 6956 {'i_clk_core': 6783, 'i_clk_apb': 96, 'i_clk_cap': 77}, gates 24187, latches 0
function mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap fall': 69, 'i_clk_cap rise': 8, 'i_clk_core fall': 1, 'i_clk_core rise': 6782}
scan mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap rise': 77, 'i_clk_core fall': 1, 'i_clk_core rise': 6782}
scan bypass of the capture clock: one clock, one edge
yosys check: Found and reported 0 problems.
resets: {'None': 5400, 'i_rst_n_apb': 96, 'i_rst_n_core': 1460}
CDC: 14 source registers or ports
  CDC i_clk_apb -> i_clk_core: u_vlsit_apb4_if.reg_apb_busy -> u_vlsit_hyperbus_ctrl.u_vlsit_apb_busy_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_rd_req -> u_vlsit_csr_regfile.g_async_csr.u_rd_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_wr_req -> u_vlsit_csr_regfile.g_async_csr.u_wr_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_addr -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 85 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wdata -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wstrb -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_mem -> u_vlsit_hyperbus_ctrl.reg_cmd_rdata, u_vlsit_hyperbus_ctrl.reg_evt_id_mis and 3 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wgray -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_rd_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_rd_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_wr_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_wr_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.reg_rdata -> u_vlsit_csr_regfile.g_async_rdata.reg_rdata_bus
  CDC port -> i_clk_core: i_hb_rwds -> u_vlsit_hyperbus_phy.reg_rwds_smp
  CDC port -> i_clk_core: i_mem_pwr_good -> u_vlsit_hyperbus_phy.u_vlsit_afifo_cell_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
RDC: 0 source registers or ports
SDC: 42 commands, clocks CLK_CORE CLK_APB MEM_CK RWDS_V CLK_CAP, unmatched objects: none
== x16 {'PARA_MEM_DQ_W': 16}
size: flip-flops 7073 {'i_clk_core': 6828, 'i_clk_apb': 96, 'i_clk_cap': 149}, gates 23599, latches 0
function mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap fall': 133, 'i_clk_cap rise': 16, 'i_clk_core fall': 1, 'i_clk_core rise': 6827}
scan mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap rise': 149, 'i_clk_core fall': 1, 'i_clk_core rise': 6827}
scan bypass of the capture clock: one clock, one edge
yosys check: Found and reported 0 problems.
resets: {'i_rst_n_core': 1480, 'None': 5497, 'i_rst_n_apb': 96}
CDC: 14 source registers or ports
  CDC i_clk_apb -> i_clk_core: u_vlsit_apb4_if.reg_apb_busy -> u_vlsit_hyperbus_ctrl.u_vlsit_apb_busy_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_rd_req -> u_vlsit_csr_regfile.g_async_csr.u_rd_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_wr_req -> u_vlsit_csr_regfile.g_async_csr.u_wr_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_addr -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 85 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wdata -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wstrb -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_mem -> u_vlsit_hyperbus_ctrl.reg_cmd_rdata, u_vlsit_hyperbus_ctrl.reg_evt_id_mis and 3 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wgray -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_rd_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_rd_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_wr_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_wr_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.reg_rdata -> u_vlsit_csr_regfile.g_async_rdata.reg_rdata_bus
  CDC port -> i_clk_core: i_hb_rwds -> u_vlsit_hyperbus_phy.reg_rwds_smp
  CDC port -> i_clk_core: i_mem_pwr_good -> u_vlsit_hyperbus_phy.u_vlsit_afifo_cell_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
RDC: 0 source registers or ports
SDC: 42 commands, clocks CLK_CORE CLK_APB MEM_CK RWDS_V CLK_CAP, unmatched objects: none
== x8w64async {'PARA_AXI_DATA_W': 64, 'PARA_AXI_CLK_ASYNC': 1}
size: flip-flops 10379 {'i_clk_core': 8494, 'i_clk_apb': 96, 'i_clk_axi': 1712, 'i_clk_cap': 77}, gates 28137, latches 0
function mode clocks: {'i_clk_apb rise': 96, 'i_clk_axi rise': 1712, 'i_clk_cap fall': 69, 'i_clk_cap rise': 8, 'i_clk_core fall': 1, 'i_clk_core rise': 8493}
scan mode clocks: {'i_clk_apb rise': 96, 'i_clk_axi rise': 1712, 'i_clk_cap rise': 77, 'i_clk_core fall': 1, 'i_clk_core rise': 8493}
scan bypass of the capture clock: one clock, one edge
yosys check: Found and reported 0 problems.
resets: {'i_rst_n_core': 1533, 'i_rst_n_apb': 96, 'None': 8659, 'i_rst_n_axi': 91}
CDC: 40 source registers or ports
  CDC i_clk_apb -> i_clk_core: u_vlsit_apb4_if.reg_apb_busy -> u_vlsit_hyperbus_ctrl.u_vlsit_apb_busy_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_rd_req -> u_vlsit_csr_regfile.g_async_csr.u_rd_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_wr_req -> u_vlsit_csr_regfile.g_async_csr.u_wr_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_addr -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 85 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wdata -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wstrb -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.reg_busy -> u_vlsit_hyperbus_ctrl.u_vlsit_axi_busy_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_mem -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_rd_data
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_mem -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_rd_data
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_mem -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_rd_data
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_axi -> i_clk_core: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_mem -> u_vlsit_hyperbus_ctrl.reg_cmd_rdata, u_vlsit_hyperbus_ctrl.reg_evt_id_mis and 3 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wgray -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_rd_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_rd_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_wr_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_wr_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.reg_rdata -> u_vlsit_csr_regfile.g_async_rdata.reg_rdata_bus
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_ar.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_aw.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_mem -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_rd_data
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_b.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_mem -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_mem.gen_array.reg_rd_data
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_wr.reg_wgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_r.u_vlsit_afifo_top.u_vlsit_afifo_rd.u_sync_wr_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rbin -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC i_clk_core -> i_clk_axi: u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_rd.reg_rgray -> u_vlsit_axi4_cdc.gen_async.u_vlsit_async_axi4_bridge.u_vlsit_axi_async_w.u_vlsit_afifo_top.u_vlsit_afifo_wr.u_sync_rd_gray.gen_bit_cell
  CDC port -> i_clk_core: i_hb_rwds -> u_vlsit_hyperbus_phy.reg_rwds_smp
  CDC port -> i_clk_core: i_mem_pwr_good -> u_vlsit_hyperbus_phy.u_vlsit_afifo_cell_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
RDC: 0 source registers or ports
SDC: 49 commands, clocks CLK_CORE CLK_APB CLK_AXI MEM_CK RWDS_V CLK_CAP, unmatched objects: none
== x16w64cs2 {'PARA_MEM_DQ_W': 16, 'PARA_AXI_DATA_W': 64, 'PARA_NUM_CS': 2}
size: flip-flops 7186 {'i_clk_core': 6941, 'i_clk_apb': 96, 'i_clk_cap': 149}, gates 24995, latches 0
function mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap fall': 133, 'i_clk_cap rise': 16, 'i_clk_core fall': 1, 'i_clk_core rise': 6940}
scan mode clocks: {'i_clk_apb rise': 96, 'i_clk_cap rise': 149, 'i_clk_core fall': 1, 'i_clk_core rise': 6940}
scan bypass of the capture clock: one clock, one edge
yosys check: Found and reported 0 problems.
resets: {'None': 5607, 'i_rst_n_core': 1483, 'i_rst_n_apb': 96}
CDC: 14 source registers or ports
  CDC i_clk_apb -> i_clk_core: u_vlsit_apb4_if.reg_apb_busy -> u_vlsit_hyperbus_ctrl.u_vlsit_apb_busy_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_rd_req -> u_vlsit_csr_regfile.g_async_csr.u_rd_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.g_async_csr.reg_wr_req -> u_vlsit_csr_regfile.g_async_csr.u_wr_req_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_addr -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 85 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wdata -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_apb -> i_clk_core: u_vlsit_csr_regfile.reg_wstrb -> u_vlsit_csr_regfile.reg_hr_clk_ck_diff, u_vlsit_csr_regfile.reg_hr_clk_ck_div and 84 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_mem -> u_vlsit_hyperbus_ctrl.reg_cmd_rdata, u_vlsit_hyperbus_ctrl.reg_evt_id_mis and 3 more
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_cap -> i_clk_core: u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wgray -> u_vlsit_hyperbus_phy.u_vlsit_cap_ring.gen_sync
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_rd_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_rd_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.g_async_csr.reg_wr_req_reg_dly -> u_vlsit_csr_regfile.g_async_csr.u_wr_ack_sync.u_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
  CDC i_clk_core -> i_clk_apb: u_vlsit_csr_regfile.reg_rdata -> u_vlsit_csr_regfile.g_async_rdata.reg_rdata_bus
  CDC port -> i_clk_core: i_hb_rwds -> u_vlsit_hyperbus_phy.reg_rwds_smp
  CDC port -> i_clk_core: i_mem_pwr_good -> u_vlsit_hyperbus_phy.u_vlsit_afifo_cell_sync.gen_sync2.gen_rn.u_dont_touch_sync2ff.reg_chain
RDC: 0 source registers or ports
SDC: 42 commands, clocks CLK_CORE CLK_APB MEM_CK RWDS_V CLK_CAP, unmatched objects: none
RESULT: PASS
~~~

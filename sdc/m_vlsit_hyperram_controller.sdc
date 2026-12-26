# SDC of m_vlsit_hyperram_controller (block level, times in ns).
# Default case: CK = 200 MHz, hr_clk.ck_div = 2, ck_phase = 0, CK# enabled, device timing of
# the S80KS2562 and the worst tDSV of the supported devices (12 ns). Set a variable before sourcing
# this file to change it. The values marked SOC are assumptions until the SoC gives its pad, board
# and interconnect budget.
proc hr_default {name value} { upvar #0 $name v; if {![info exists v]} { set v $value } }
hr_default HR_T_CORE      2.5    ;# CLK-CORE period, 2 x CK
hr_default HR_T_APB      10.0    ;# SOC: CLK-APB period
hr_default HR_T_AXI       2.5    ;# SOC: CLK-AXI period, used when PARA_AXI_CLK_ASYNC = 1
hr_default HR_AXI_ASYNC   0      ;# value of PARA_AXI_CLK_ASYNC
hr_default HR_UNC         0.10   ;# SOC: clock uncertainty
hr_default HR_IO_FRAC     0.5    ;# SOC: part of a period given to the outside of the block
hr_default HR_T_TAP       1.25   ;# SOC: delay of the selected RWDS delay-line tap
hr_default HR_T_PAD_SKEW  0.10   ;# SOC: pad and board skew between DQ/RWDS and CK
hr_default HR_T_PAD_RT    0.50   ;# SOC: pad and board round trip of the RWDS level
hr_default HR_T_IS        0.5    ;# device input setup tIS
hr_default HR_T_IH        0.5    ;# device input hold tIH
hr_default HR_T_DSS       0.4    ;# device RWDS to DQ skew tDSS and tDSH
hr_default HR_T_DSV      12.0    ;# device RWDS level valid after CS# low, tDSV
hr_default HR_T_CSS_REG   2      ;# hr_dN_tmin.t_css in CK periods; 12 ns tDSV needs 2 (DEC-055), 5 ns works with 1

# --- Clocks ---------------------------------------------------------------------------------------
create_clock -name CLK_CORE -period $HR_T_CORE [get_ports i_clk_core]
create_clock -name CLK_APB  -period $HR_T_APB  [get_ports i_clk_apb]
if {$HR_AXI_ASYNC} {
  create_clock -name CLK_AXI -period $HR_T_AXI [get_ports i_clk_axi]
  set hr_axi_clk CLK_AXI
} else {
  # The port i_clk_axi is not used in this mode.
  set hr_axi_clk CLK_CORE
}

# CK at ck_div = 2 and ck_phase = 0 toggles at the falling edges of CLK-CORE.
create_generated_clock -name MEM_CK -source [get_ports i_clk_core] -edges {2 4 6} \
  [get_ports o_clk_hb]

# Read strobe of the device (virtual) and the same strobe after the delay line. The clock is
# created with the CK period, both edges capture.
set hr_t_ck [expr {2.0 * $HR_T_CORE}]
create_clock -name RWDS_V  -period $hr_t_ck
create_clock -name CLK_CAP -period $hr_t_ck \
  -waveform [list $HR_T_TAP [expr {$HR_T_TAP + $HR_T_CORE}]] [get_ports i_clk_cap]

set_clock_uncertainty $HR_UNC [get_clocks {CLK_CORE CLK_APB CLK_CAP MEM_CK}]
if {$HR_AXI_ASYNC} { set_clock_uncertainty $HR_UNC [get_clocks CLK_AXI] }

# --- Static configuration ---------------------------------------------------------------------------
# Function mode: the scan bypass of the capture clock inverter is off (DEC-067). The constraints of the
# scan mode belong to the DFT flow of the SoC.
set_case_analysis 0 [get_ports i_scan_mode]
# These registers change only while the controller is disabled and CK is stopped (REQ-MEM-005).
set_case_analysis 0 [get_pins u_vlsit_hyperbus_phy/i_ck_phase]
set_case_analysis 1 [get_pins u_vlsit_hyperbus_phy/i_ck_div[1]]

# --- Clock domain crossings -------------------------------------------------------------------------
# CDC-001, CDC-003, CDC-004, CDC-005: every crossing is a synchronizer, a Gray pointer or data held by a
# handshake. The delay is limited to one period of the faster clock of the pair, which bounds the
# skew of the Gray bits; hold has no meaning between these clocks. No broad false path is used.
proc hr_cdc {a b limit} {
  foreach {f t} [list $a $b $b $a] {
    set_max_delay $limit -from [get_clocks $f] -to [get_clocks $t]
    set_false_path -hold -from [get_clocks $f] -to [get_clocks $t]
  }
}
proc hr_min {a b} { expr {$a < $b ? $a : $b} }
hr_cdc CLK_APB CLK_CORE [hr_min $HR_T_APB $HR_T_CORE]
hr_cdc CLK_CAP CLK_CORE $HR_T_CORE
if {$HR_AXI_ASYNC} { hr_cdc CLK_AXI CLK_CORE [hr_min $HR_T_AXI $HR_T_CORE] }
# CDC-002: power good ends in a synchronizer.
set_false_path -from [get_ports i_mem_pwr_good]

# --- Resets: asserted asynchronously, released synchronously to their own clock by the SoC ----------
set_input_delay [expr {$HR_IO_FRAC * $HR_T_CORE}] -clock CLK_CORE [get_ports i_rst_n_core]
set_input_delay [expr {$HR_IO_FRAC * $HR_T_APB}]  -clock CLK_APB  [get_ports i_rst_n_apb]
if {$HR_AXI_ASYNC} {
  set_input_delay [expr {$HR_IO_FRAC * $HR_T_AXI}] -clock CLK_AXI [get_ports i_rst_n_axi]
}
# The capture ring is released while CLK-CAP is quiet (DEC-040), so its recovery is not a timing path.
set_false_path -from [get_ports i_rst_n_core] -to [get_clocks CLK_CAP]

# --- SoC side of the block --------------------------------------------------------------------------
set hr_t_axi [expr {$HR_AXI_ASYNC ? $HR_T_AXI : $HR_T_CORE}]
set hr_apb_in [get_ports {i_apb_psel i_apb_penable i_apb_pwrite i_apb_paddr[*] i_apb_pwdata[*] i_apb_pstrb[*] i_apb_pprot[*]}]
set hr_apb_out [get_ports {o_apb_pready o_apb_prdata[*] o_apb_pslverr}]
set hr_axi_in [get_ports {i_axi_aw* i_axi_w* i_axi_bready i_axi_ar* i_axi_rready}]
set hr_axi_out [get_ports {o_axi_awready o_axi_wready o_axi_b* o_axi_arready o_axi_r*}]
set_input_delay  -max [expr {$HR_IO_FRAC * $HR_T_APB}] -clock CLK_APB $hr_apb_in
set_input_delay  -min 0.0 -clock CLK_APB $hr_apb_in
set_output_delay -max [expr {$HR_IO_FRAC * $HR_T_APB}] -clock CLK_APB $hr_apb_out
set_output_delay -min 0.0 -clock CLK_APB $hr_apb_out
set_input_delay  -max [expr {$HR_IO_FRAC * $hr_t_axi}] -clock $hr_axi_clk $hr_axi_in
set_input_delay  -min 0.0 -clock $hr_axi_clk $hr_axi_in
set_output_delay -max [expr {$HR_IO_FRAC * $hr_t_axi}] -clock $hr_axi_clk $hr_axi_out
set_output_delay -min 0.0 -clock $hr_axi_clk $hr_axi_out
set_output_delay -max [expr {$HR_IO_FRAC * $HR_T_CORE}] -clock CLK_CORE [get_ports {o_int_hyperram o_idle}]
set_output_delay -min 0.0 -clock CLK_CORE [get_ports {o_int_hyperram o_idle}]

# --- HyperBus outputs: the device samples on both edges of CK -------------------------------------------
set hr_wr_out [get_ports {o_hb_dq[*] o_hb_dq_oe[*] o_hb_rwds[*] o_hb_rwds_oe[*]}]
set hr_o_max [expr {$HR_T_IS + $HR_T_PAD_SKEW}]
set hr_o_min [expr {-1.0 * ($HR_T_IH + $HR_T_PAD_SKEW)}]
set_output_delay -max $hr_o_max -clock MEM_CK $hr_wr_out
set_output_delay -min $hr_o_min -clock MEM_CK $hr_wr_out
set_output_delay -max $hr_o_max -clock MEM_CK -clock_fall -add_delay $hr_wr_out
set_output_delay -min $hr_o_min -clock MEM_CK -clock_fall -add_delay $hr_wr_out
# CS# setup and hold (tCSS, tCSH) are whole CK periods made by t_css and the END state; the paths are
# only kept inside one core period. The tap select is static during a read.
set_max_delay $HR_T_CORE -to [get_ports {o_hb_cs_n[*] o_rst_n_mem o_hb_rwds_dly_sel[*] o_clk_hb_n}]

# --- Read data: centred on the delayed strobe, both edges -------------------------------------------------
set hr_dq_in [get_ports {i_hb_dq[*]}]
set hr_dq_skew [expr {$HR_T_DSS + $HR_T_PAD_SKEW}]
set_input_delay -max $hr_dq_skew -clock RWDS_V $hr_dq_in
set_input_delay -min [expr {-1.0 * $hr_dq_skew}] -clock RWDS_V $hr_dq_in
set_input_delay -max $hr_dq_skew -clock RWDS_V -clock_fall -add_delay $hr_dq_in
set_input_delay -min [expr {-1.0 * $hr_dq_skew}] -clock RWDS_V -clock_fall -add_delay $hr_dq_in

# --- RWDS level of the CA phase (F-009) ---------------------------------------------------------------------
# The level is used once per transaction, (t_css + 1.5) CK periods after CS# falls (REQ-MEM-011). It is
# stable from tDSV until the third CA period, so this is a multicycle path from the CS# launch edge and
# not an asynchronous crossing. The samples of the other cycles are not used.
set hr_rwds_cyc [expr {int(2 * $HR_T_CSS_REG + 3)}]
set_input_delay -max [expr {$HR_T_DSV + $HR_T_PAD_RT - ($hr_rwds_cyc - 1) * $HR_T_CORE}] \
  -clock CLK_CORE [get_ports {i_hb_rwds[*]}]
set_input_delay -min 0.0 -clock CLK_CORE [get_ports {i_hb_rwds[*]}]

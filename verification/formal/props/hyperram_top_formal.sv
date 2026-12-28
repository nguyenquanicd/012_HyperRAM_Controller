// Formal property F-D1 at the pins of the complete IP (TOP-SYNC) of hyperram_formal_test_plan.md.
// Formal use only. All clocks are free and sampled on the global clock of the tool.
// f_init_done is connected to the RTL signal w_init_done by the run script.
module hyperram_top_formal (
  input        i_clk_core, i_clk_apb, i_clk_cap,
  input        i_rst_n,
  input        i_psel, i_penable, i_pwrite,
  input [15:0] i_paddr,
  input [31:0] i_pwdata,
  input        i_awvalid, i_wvalid, i_arvalid,
  input        i_pwr_good,
  input [7:0]  i_dq,
  input        i_rwds
);
  (* gclk *) reg gclk;
  wire w_awready, w_wready, w_arready, w_pready, w_pslverr;
  (* keep *) wire f_init_done;

  m_vlsit_hyperram_controller u_top (
    .i_clk_core(i_clk_core), .i_clk_axi(i_clk_core), .i_clk_apb(i_clk_apb),
    .i_rst_n_core(i_rst_n), .i_rst_n_axi(i_rst_n), .i_rst_n_apb(i_rst_n),
    .i_apb_psel(i_psel), .i_apb_penable(i_penable), .i_apb_pwrite(i_pwrite),
    .i_apb_paddr(i_paddr), .i_apb_pwdata(i_pwdata), .i_apb_pstrb(4'hF), .i_apb_pprot(3'd0),
    .o_apb_pready(w_pready), .o_apb_pslverr(w_pslverr),
    .i_axi_awid(4'd0), .i_axi_awaddr(32'd0), .i_axi_awlen(8'd0), .i_axi_awsize(3'd2),
    .i_axi_awburst(2'd1), .i_axi_awvalid(i_awvalid), .o_axi_awready(w_awready),
    .i_axi_wdata(32'd0), .i_axi_wstrb(4'hF), .i_axi_wlast(1'b1), .i_axi_wvalid(i_wvalid),
    .o_axi_wready(w_wready), .i_axi_bready(1'b1),
    .i_axi_arid(4'd0), .i_axi_araddr(32'd0), .i_axi_arlen(8'd0), .i_axi_arsize(3'd2),
    .i_axi_arburst(2'd1), .i_axi_arvalid(i_arvalid), .o_axi_arready(w_arready),
    .i_axi_rready(1'b1),
    .i_mem_pwr_good(i_pwr_good), .i_hb_dq(i_dq), .i_hb_rwds(i_rwds), .i_clk_cap(i_clk_cap),
    .i_scan_mode(1'b0)
  );

  reg f_v = 0, f_v2 = 0, q_rst, q_cap, f_wr = 0, q_apb;
  always @(posedge gclk) begin
    f_v <= 1; f_v2 <= f_v; q_rst <= i_rst_n; q_cap <= i_clk_cap; q_apb <= i_clk_apb;
    f_wr <= f_wr | (f_v && i_rst_n && !q_apb && i_clk_apb && i_psel && i_penable && i_pwrite &&
                    w_pready && !w_pslverr);
    // AM-5 and AM-6
    if (!f_v2) am_t_rst_low: assume (!i_rst_n);
    if (f_v && q_rst) am_t_rst_high: assume (i_rst_n);
    if (f_v && !q_rst) am_t_cap_quiet: assume (!i_clk_cap && !q_cap);
    if (!f_v) am_t_cap_start: assume (!i_clk_cap);
    if (f_v2 && i_rst_n && !f_init_done)
      as_d1_pins: assert (!w_awready && !w_wready && !w_arready);
    if (f_v2 && i_rst_n) c_d1_pins: cover (f_wr);
  end
endmodule

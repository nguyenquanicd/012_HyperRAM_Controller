// Formal property F-C5 of hyperram_formal_test_plan.md: the AXI busy level of the asynchronous mode.
// Formal use only. The outputs of the library bridge are free inputs here (cut in the run script);
// only their order relative to the requests is assumed (AM-8). One clock: i_clk is i_clk_axi.
module hyperram_busy_formal (
  input wire        i_clk,
  input wire        i_rst_n,
  input wire        i_awvalid,
  input wire        i_wvalid,
  input wire        i_wlast,
  input wire        i_bready,
  input wire        i_arvalid,
  input wire        i_rready
);
  logic       f_v = 1'b0;
  logic       f_v2 = 1'b0;
  logic       w_awready, w_wready, w_bvalid, w_arready, w_rvalid, w_rlast, w_busy;
  logic [5:0] f_nr;     // reads without the last R beat
  logic [5:0] f_nw;     // write addresses without a B
  logic [5:0] f_nl;     // complete W bursts without a B
  logic       f_was;

  m_vlsit_axi4_cdc #(.PARA_AXI_CLK_ASYNC (32'd1)) u_cdc (
    .i_clk_axi (i_clk), .i_rst_n_axi (i_rst_n), .i_clk_core (i_clk), .i_rst_n_core (i_rst_n),
    .i_axi_awvalid (i_awvalid), .o_axi_awready (w_awready), .i_axi_awid ('0), .i_axi_awaddr ('0),
    .i_axi_awlen ('0), .i_axi_awsize ('0), .i_axi_awburst ('0),
    .o_axi_awvalid (), .i_axi_awready (1'b0), .o_axi_awid (), .o_axi_awaddr (), .o_axi_awlen (),
    .o_axi_awsize (), .o_axi_awburst (),
    .i_axi_wvalid (i_wvalid), .o_axi_wready (w_wready), .i_axi_wdata ('0), .i_axi_wstrb ('0),
    .i_axi_wlast (i_wlast),
    .o_axi_wvalid (), .i_axi_wready (1'b0), .o_axi_wdata (), .o_axi_wstrb (), .o_axi_wlast (),
    .i_axi_bvalid (1'b0), .o_axi_bready (), .i_axi_bid ('0), .i_axi_bresp ('0),
    .o_axi_bvalid (w_bvalid), .i_axi_bready (i_bready), .o_axi_bid (), .o_axi_bresp (),
    .i_axi_arvalid (i_arvalid), .o_axi_arready (w_arready), .i_axi_arid ('0), .i_axi_araddr ('0),
    .i_axi_arlen ('0), .i_axi_arsize ('0), .i_axi_arburst ('0),
    .o_axi_arvalid (), .i_axi_arready (1'b0), .o_axi_arid (), .o_axi_araddr (), .o_axi_arlen (),
    .o_axi_arsize (), .o_axi_arburst (),
    .i_axi_rvalid (1'b0), .o_axi_rready (), .i_axi_rid ('0), .i_axi_rdata ('0), .i_axi_rresp ('0),
    .i_axi_rlast (1'b0),
    .o_axi_rvalid (w_rvalid), .i_axi_rready (i_rready), .o_axi_rid (), .o_axi_rdata (),
    .o_axi_rresp (), .o_axi_rlast (w_rlast),
    .o_axi_busy (w_busy)
  );

  always_ff @(posedge i_clk) begin
    f_v  <= 1'b1;
    f_v2 <= f_v;
    if (!i_rst_n) begin
      f_nr  <= 6'd0;
      f_nw  <= 6'd0;
      f_nl  <= 6'd0;
      f_was <= 1'b0;
    end else begin
      f_nr  <= f_nr + 6'(i_arvalid && w_arready) - 6'(w_rvalid && i_rready && w_rlast);
      f_nw  <= f_nw + 6'(i_awvalid && w_awready) - 6'(w_bvalid && i_bready);
      f_nl  <= f_nl + 6'(i_wvalid && w_wready && i_wlast) - 6'(w_bvalid && i_bready);
      f_was <= f_was | w_busy;
    end
    // AM-5
    if (!f_v2) am_b_rst_low: assume (!i_rst_n);
    else       am_b_rst_high: assume (i_rst_n);
    if (f_v2) begin
      // AM-8: a response only for a complete request (F-B2, F-B3), and the storage limits.
      if (w_rvalid) am_b_r_open: assume (f_nr != 6'd0);
      if (w_bvalid) am_b_open: assume ((f_nw != 6'd0) && (f_nl != 6'd0));
      if (f_nr >= 6'd32) am_b_r_limit: assume (!w_arready);
      if (f_nw >= 6'd32) am_b_aw_limit: assume (!w_awready);
      if (f_nl >= 6'd32) am_b_w_limit: assume (!w_wready);
      // F-C5
      if ((f_nr != 6'd0) || (f_nw != 6'd0)) as_c5_busy: assert (w_busy);
      c_c5_busy: cover (f_was && !w_busy);
    end
  end
endmodule

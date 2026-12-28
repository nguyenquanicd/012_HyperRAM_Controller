// Formal properties of the AXI4 frontend: group B and the frontend part of F-D1 of
// hyperram_formal_test_plan.md. Formal use only, not part of rtl/filelist.f.
//
// The reference model uses ports only. It observes one ID (f_id) and one request per direction
// that the tool chooses freely, so a proof holds for every ID and every request.
module hyperram_axi_formal #(
  parameter logic [31:0] P_AXI  = 32'd32,     // AXI data width, 32 or 64
  parameter logic [31:0] P_DQ   = 32'd8,      // memory width, 8 or 16
  parameter logic [31:0] P_SIZE = 32'd1024,   // bytes per chip select
  parameter logic [31:0] P_BUF  = 32'd64,     // buffer bytes per direction
  parameter logic [31:0] P_PAGE = 32'd128,    // page bytes
  localparam logic [31:0] LP_SB = P_AXI / 32'd8,
  localparam logic [31:0] LP_UB = P_DQ / 32'd4,
  localparam logic [31:0] LP_UW = P_DQ * 32'd2
) (
  input wire              i_clk,
  input wire              i_rst_n,
  // Free static choices
  input wire [3:0]        i_id,
  input wire              i_posted,
  input wire [1:0]        i_blen0,
  input wire [1:0]        i_blen1,
  // Free choice of the observed requests
  input wire              i_pick_r,
  input wire              i_pick_w,
  // Controller side
  input wire              i_accept_en,
  input wire              i_abort,
  input wire              i_rd_rdy,
  input wire              i_rdv,
  input wire [LP_UW-1:0]  i_rdata,
  input wire              i_wr_rdy,
  input wire              i_pop,
  input wire              i_done,
  // AXI manager
  input wire              i_awvalid,
  input wire [3:0]        i_awid,
  input wire [31:0]       i_awaddr,
  input wire [7:0]        i_awlen,
  input wire [2:0]        i_awsize,
  input wire [1:0]        i_awburst,
  input wire              i_wvalid,
  input wire [P_AXI-1:0]  i_wdata,
  input wire [LP_SB-1:0]  i_wstrb,
  input wire              i_wlast,
  input wire              i_bready,
  input wire              i_arvalid,
  input wire [3:0]        i_arid,
  input wire [31:0]       i_araddr,
  input wire [7:0]        i_arlen,
  input wire [2:0]        i_arsize,
  input wire [1:0]        i_arburst,
  input wire              i_rready
);

  logic             f_v = 1'b0;
  logic             f_v2 = 1'b0;
  logic [3:0]       f_id;
  logic             f_posted;
  logic [1:0]       f_blen0;
  logic [1:0]       f_blen1;

  logic             w_awready;
  logic             w_wready;
  logic             w_bvalid;
  logic [3:0]       w_bid;
  logic [1:0]       w_bresp;
  logic             w_arready;
  logic             w_rvalid;
  logic [3:0]       w_rid;
  logic [P_AXI-1:0] w_rdata;
  logic [1:0]       w_rresp;
  logic             w_rlast;
  logic             w_rs_v;
  logic             w_rs_cs;
  logic [31:0]      w_rs_addr;
  logic [11:0]      w_rs_units;
  logic             w_rs_wrap;
  logic             w_ws_v;
  logic             w_ws_cs;
  logic [31:0]      w_ws_addr;
  logic [11:0]      w_ws_units;
  logic             w_ws_wrap;
  logic [2:0]       w_rd_out;
  logic [2:0]       w_wr_out;
  logic             w_fe_idle;

  // AM-2: static choices, taken once at the start.
  always_ff @(posedge i_clk) begin
    f_v  <= 1'b1;
    f_v2 <= f_v;
    if (!f_v) begin
      f_id     <= i_id;
      f_posted <= i_posted;
      f_blen0  <= i_blen0;
      f_blen1  <= i_blen1;
    end
  end

  m_vlsit_axi4_frontend #(
    .PARA_AXI_DATA_W     (P_AXI),
    .PARA_MEM_DQ_W       (P_DQ),
    .PARA_MEM_SIZE_BYTES (P_SIZE),
    .PARA_NUM_CS         (32'd2),
    .PARA_WR_BUF_BYTES   (P_BUF),
    .PARA_RD_BUF_BYTES   (P_BUF),
    .PARA_PAGE_BYTES     (P_PAGE)
  ) u_fe (
    .i_clk_core (i_clk), .i_rst_n_core (i_rst_n), .i_accept_en (i_accept_en),
    .i_wr_posted (f_posted), .i_blen_cs0 (f_blen0), .i_blen_cs1 (f_blen1), .i_abort (i_abort),
    .i_axi_awvalid (i_awvalid), .o_axi_awready (w_awready), .i_axi_awid (i_awid),
    .i_axi_awaddr (i_awaddr), .i_axi_awlen (i_awlen), .i_axi_awsize (i_awsize),
    .i_axi_awburst (i_awburst),
    .i_axi_wvalid (i_wvalid), .o_axi_wready (w_wready), .i_axi_wdata (i_wdata),
    .i_axi_wstrb (i_wstrb), .i_axi_wlast (i_wlast),
    .o_axi_bvalid (w_bvalid), .i_axi_bready (i_bready), .o_axi_bid (w_bid),
    .o_axi_bresp (w_bresp),
    .i_axi_arvalid (i_arvalid), .o_axi_arready (w_arready), .i_axi_arid (i_arid),
    .i_axi_araddr (i_araddr), .i_axi_arlen (i_arlen), .i_axi_arsize (i_arsize),
    .i_axi_arburst (i_arburst),
    .o_axi_rvalid (w_rvalid), .i_axi_rready (i_rready), .o_axi_rid (w_rid),
    .o_axi_rdata (w_rdata), .o_axi_rresp (w_rresp), .o_axi_rlast (w_rlast),
    .o_rd_seg_valid (w_rs_v), .i_rd_seg_ready (i_rd_rdy), .o_rd_seg_cs (w_rs_cs),
    .o_rd_seg_addr (w_rs_addr), .o_rd_seg_units (w_rs_units), .o_rd_seg_wrap (w_rs_wrap),
    .i_rd_data_valid (i_rdv), .i_rd_data (i_rdata),
    .o_wr_seg_valid (w_ws_v), .i_wr_seg_ready (i_wr_rdy), .o_wr_seg_cs (w_ws_cs),
    .o_wr_seg_addr (w_ws_addr), .o_wr_seg_units (w_ws_units), .o_wr_seg_wrap (w_ws_wrap),
    .o_wr_data (), .o_wr_mask (), .i_wr_data_pop (i_pop), .i_wr_seg_done (i_done),
    .o_rd_out (w_rd_out), .o_wr_out (w_wr_out), .o_fe_idle (w_fe_idle),
    .o_evt_decerr (), .o_evt_slverr (), .o_evt_wr_lost (), .o_err_cnt_decerr (),
    .o_err_cnt_slverr (), .o_err_ra_addr (), .o_err_ri_valid (), .o_err_ri_resp (),
    .o_err_ri_id (), .o_err_wa_addr (), .o_err_wi_valid (), .o_err_wi_resp (), .o_err_wi_id ()
  );

  // -------------------------------------------------------------------------------------------
  // Reference functions, written from the AXI4 standard and the specification
  // -------------------------------------------------------------------------------------------

  // Bytes of a burst: number of beats times the beat size.
  function automatic logic [15:0] ref_tot(input logic [7:0] len, input logic [2:0] size);
    ref_tot = (16'(len) + 16'd1) << size;
  endfunction

  // Address after the last byte of the burst (IHI 0022 A3.4.1). A FIXED burst stays in the
  // container of one beat; a WRAP burst stays in its wrap region.
  function automatic logic [32:0] ref_end(input logic [31:0] a, input logic [7:0] len,
                                          input logic [2:0] size, input logic [1:0] burst);
    logic [31:0] nb;
    logic [31:0] tot;
    nb  = 32'd1 << size;
    tot = 32'(ref_tot(len, size));
    case (burst)
      2'b00:   ref_end = {1'b0, a & ~(nb - 32'd1)} + {1'b0, nb};
      2'b10:   ref_end = {1'b0, a & ~(tot - 32'd1)} + {1'b0, tot};
      default: ref_end = {1'b0, a & ~(nb - 32'd1)} + {1'b0, tot};
    endcase
  endfunction

  // Response of a rejected request, 0 for an accepted one (REQ-IF-002).
  function automatic logic [1:0] ref_rej(input logic [31:0] a, input logic [7:0] len,
                                         input logic [2:0] size, input logic [1:0] burst);
    if (ref_end(a, len, size, burst) > {1'b0, P_SIZE * 32'd2}) ref_rej = 2'd3;
    else if (burst == 2'b00)                                   ref_rej = 2'd2;
    else                                                       ref_rej = 2'd0;
  endfunction

  // AM-1: legal request (IHI 0022 A3.4.1).
  function automatic logic ref_req_ok(input logic [31:0] a, input logic [7:0] len,
                                      input logic [2:0] size, input logic [1:0] burst);
    logic [31:0] nb;
    nb = 32'd1 << size;
    case (burst)
      2'b00:   ref_req_ok = (nb <= LP_SB) && (len <= 8'd15);
      2'b01:   ref_req_ok = (nb <= LP_SB) &&
                            ((32'(a[11:0] & ~(12'(nb) - 12'd1)) + 32'(ref_tot(len, size))) <=
                             32'd4096);
      2'b10:   ref_req_ok = (nb <= LP_SB) && ((a & (nb - 32'd1)) == 32'd0) &&
                            ((len == 8'd1) || (len == 8'd3) || (len == 8'd7) || (len == 8'd15));
      default: ref_req_ok = 1'b0;
    endcase
  endfunction

  logic       w_ar_acc;
  logic       w_aw_acc;
  logic       w_w_acc;
  logic       w_r_acc;
  logic       w_b_acc;
  logic       w_r_end;
  logic [1:0] w_ar_rej;
  logic [1:0] w_aw_rej;

  assign w_ar_acc = i_arvalid && w_arready;
  assign w_aw_acc = i_awvalid && w_awready;
  assign w_w_acc  = i_wvalid && w_wready;
  assign w_r_acc  = w_rvalid && i_rready;
  assign w_b_acc  = w_bvalid && i_bready;
  assign w_r_end  = w_r_acc && w_rlast;
  assign w_ar_rej = ref_rej(i_araddr, i_arlen, i_arsize, i_arburst);
  assign w_aw_rej = ref_rej(i_awaddr, i_awlen, i_awsize, i_awburst);

  // -------------------------------------------------------------------------------------------
  // Outstanding requests
  // -------------------------------------------------------------------------------------------
  logic [4:0] f_nr;                // reads without the last R beat
  logic [4:0] f_nw;                // writes without a B
  logic [4:0] f_nr_id;             // the same for ID f_id
  logic [4:0] f_nw_id;
  logic       f_good_r;            // a read that is not rejected was accepted since all were done
  logic       f_good_w;
  logic       f_abt;               // an abort was seen since the frontend was idle

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_nr     <= 5'd0;
      f_nw     <= 5'd0;
      f_nr_id  <= 5'd0;
      f_nw_id  <= 5'd0;
      f_good_r <= 1'b0;
      f_good_w <= 1'b0;
      f_abt    <= 1'b0;
    end else begin
      f_nr     <= f_nr + 5'(w_ar_acc) - 5'(w_r_end);
      f_nw     <= f_nw + 5'(w_aw_acc) - 5'(w_b_acc);
      f_nr_id  <= f_nr_id + 5'(w_ar_acc && (i_arid == f_id)) - 5'(w_r_end && (w_rid == f_id));
      f_nw_id  <= f_nw_id + 5'(w_aw_acc && (i_awid == f_id)) - 5'(w_b_acc && (w_bid == f_id));
      f_good_r <= (w_ar_acc && (w_ar_rej == 2'd0)) | (f_good_r && !w_fe_idle);
      f_good_w <= (w_aw_acc && (w_aw_rej == 2'd0)) | (f_good_w && !w_fe_idle);
      f_abt    <= i_abort | (f_abt && !w_fe_idle);
    end
  end

  // -------------------------------------------------------------------------------------------
  // Observed read: request, position in its ID and beat counter
  // -------------------------------------------------------------------------------------------
  logic       f_tr;
  logic [4:0] f_tr_ahead;
  logic [7:0] f_tr_len;
  logic [1:0] f_tr_rej;
  logic [7:0] f_tr_beat;
  logic       f_tr_done;
  logic       w_tr_hit;            // the current R beat belongs to the observed read

  assign w_tr_hit = w_rvalid && (w_rid == f_id) && f_tr && (f_tr_ahead == 5'd0);

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_tr       <= 1'b0;
      f_tr_ahead <= 5'd0;
      f_tr_len   <= 8'd0;
      f_tr_rej   <= 2'd0;
      f_tr_beat  <= 8'd0;
      f_tr_done  <= 1'b0;
    end else if (!f_tr) begin
      if (w_ar_acc && (i_arid == f_id) && i_pick_r) begin
        f_tr       <= 1'b1;
        f_tr_ahead <= f_nr_id - 5'(w_r_end && (w_rid == f_id));
        f_tr_len   <= i_arlen;
        f_tr_rej   <= w_ar_rej;
        f_tr_beat  <= 8'd0;
      end
    end else if (w_r_acc && (w_rid == f_id)) begin
      if (f_tr_ahead == 5'd0) begin
        f_tr_beat <= f_tr_beat + 8'd1;
        if (w_rlast) begin
          f_tr      <= 1'b0;
          f_tr_done <= 1'b1;
        end
      end else if (w_rlast) begin
        f_tr_ahead <= f_tr_ahead - 5'd1;
      end
    end
  end

  // -------------------------------------------------------------------------------------------
  // Write data: length queue for WLAST (AM-1) and the observed write
  // -------------------------------------------------------------------------------------------
  logic [7:0] f_lq [7:0];          // lengths of the accepted writes
  logic [2:0] f_lq_wp;
  logic [2:0] f_lq_rp;
  logic [3:0] f_wopen;             // accepted writes whose last W beat is not accepted
  logic [7:0] f_wbeat;
  logic       w_w_end;

  assign w_w_end = w_w_acc && i_wlast;

  always_ff @(posedge i_clk) begin
    if (w_aw_acc) f_lq[f_lq_wp] <= i_awlen;
    if (!i_rst_n) begin
      f_lq_wp <= 3'd0;
      f_lq_rp <= 3'd0;
      f_wopen <= 4'd0;
      f_wbeat <= 8'd0;
    end else begin
      f_lq_wp <= f_lq_wp + 3'(w_aw_acc);
      f_lq_rp <= f_lq_rp + 3'(w_w_end);
      f_wopen <= f_wopen + 4'(w_aw_acc) - 4'(w_w_end);
      if (w_w_acc) f_wbeat <= i_wlast ? 8'd0 : (f_wbeat + 8'd1);
    end
  end

  logic        f_tw;               // a write is observed
  logic [4:0]  f_tw_ahead;         // B responses of its ID in front of it
  logic [3:0]  f_tw_wahead;        // W bursts in front of it
  logic        f_tw_wdone;         // its last W beat was accepted
  logic [1:0]  f_tw_rej;
  logic        f_tw_last;          // no later write was accepted
  logic        f_tw_solo;          // no earlier write or segment was open when it was accepted
  logic [15:0] f_tw_bytes;         // bytes that must reach the RAM
  logic [15:0] f_tw_units;         // units taken by the controller since it was accepted
  logic        f_tw_abt;
  logic        f_tw_done;
  logic        w_tw_hit;
  logic [15:0] f_ru;
  logic [15:0] f_wu;
  logic [15:0] f_ws;
  logic [15:0] f_ws_n;             // write segments taken for the observed write
  logic        w_rs_take;
  logic        w_ws_take;

  assign w_tw_hit  = w_bvalid && (w_bid == f_id) && f_tw && (f_tw_ahead == 5'd0);
  assign w_rs_take = w_rs_v && i_rd_rdy;
  assign w_ws_take = w_ws_v && i_wr_rdy;

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_tw        <= 1'b0;
      f_tw_ahead  <= 5'd0;
      f_tw_wahead <= 4'd0;
      f_tw_wdone  <= 1'b0;
      f_tw_rej    <= 2'd0;
      f_tw_last   <= 1'b0;
      f_tw_solo   <= 1'b0;
      f_tw_bytes  <= 16'd0;
      f_tw_units  <= 16'd0;
      f_ws_n      <= 16'd0;
      f_tw_abt    <= 1'b0;
      f_tw_done   <= 1'b0;
    end else if (!f_tw) begin
      if (w_aw_acc && (i_awid == f_id) && i_pick_w) begin
        f_tw        <= 1'b1;
        f_tw_ahead  <= f_nw_id - 5'(w_b_acc && (w_bid == f_id));
        f_tw_wahead <= f_wopen - 4'(w_w_end);
        f_tw_wdone  <= 1'b0;
        f_tw_rej    <= w_aw_rej;
        f_tw_last   <= 1'b1;
        f_tw_solo   <= w_fe_idle;
        f_tw_bytes  <= ref_tot(i_awlen, i_awsize) -
                       16'(i_awaddr[15:0] & ((16'd1 << i_awsize) - 16'd1));
        f_tw_units  <= 16'd0;
        f_ws_n      <= 16'd0;
        f_tw_abt    <= i_abort;
      end
    end else begin
      if (w_aw_acc)  f_tw_last  <= 1'b0;
      if (i_abort)   f_tw_abt   <= 1'b1;
      if (w_ws_take) f_tw_units <= f_tw_units + 16'(w_ws_units);
      if (w_ws_take) f_ws_n     <= f_ws_n + 16'd1;
      if (w_w_end) begin
        if (f_tw_wahead == 4'd0) f_tw_wdone  <= 1'b1;
        else                     f_tw_wahead <= f_tw_wahead - 4'd1;
      end
      if (w_b_acc && (w_bid == f_id)) begin
        if (f_tw_ahead == 5'd0) begin
          f_tw      <= 1'b0;
          f_tw_done <= 1'b1;
        end else begin
          f_tw_ahead <= f_tw_ahead - 5'd1;
        end
      end
    end
  end

  // Segment interface counters, same definition as in the controller file.
  always_ff @(posedge i_clk) begin
    if (!i_rst_n || i_abort) begin
      f_ru <= 16'd0;
      f_wu <= 16'd0;
      f_ws <= 16'd0;
    end else begin
      f_ru <= f_ru + (w_rs_take ? 16'(w_rs_units) : 16'd0) - 16'(i_rdv);
      f_wu <= f_wu + (w_ws_take ? 16'(w_ws_units) : 16'd0) - 16'(i_pop);
      f_ws <= f_ws + 16'(w_ws_take) - 16'(i_done);
    end
  end

  // -------------------------------------------------------------------------------------------
  // Values of the last clock
  // -------------------------------------------------------------------------------------------
  logic                 q_ar;
  logic                 q_aw;
  logic                 q_w;
  logic                 q_r;
  logic                 q_b;
  logic                 q_rs;
  logic                 q_ws;
  logic [48:0]          q_ar_pl;
  logic [48:0]          q_aw_pl;
  logic [P_AXI+LP_SB:0] q_w_pl;
  logic [P_AXI+6:0]     q_r_pl;
  logic [5:0]           q_b_pl;
  logic [45:0]          q_rs_pl;
  logic [45:0]          q_ws_pl;
  logic [1:0]           f_stall_b;
  logic [1:0]           f_stall_r;
  logic                 f_acc_seen;

  always_ff @(posedge i_clk) begin
    q_ar    <= i_rst_n && i_arvalid && !w_arready;
    q_aw    <= i_rst_n && i_awvalid && !w_awready;
    q_w     <= i_rst_n && i_wvalid && !w_wready;
    q_r     <= i_rst_n && w_rvalid && !i_rready;
    q_b     <= i_rst_n && w_bvalid && !i_bready;
    q_rs    <= i_rst_n && w_rs_v && !i_rd_rdy && !i_abort;
    q_ws    <= i_rst_n && w_ws_v && !i_wr_rdy && !i_abort;
    q_ar_pl <= {i_arid, i_araddr, i_arlen, i_arsize, i_arburst};
    q_aw_pl <= {i_awid, i_awaddr, i_awlen, i_awsize, i_awburst};
    q_w_pl  <= {i_wdata, i_wstrb, i_wlast};
    q_r_pl  <= {w_rid, w_rdata, w_rresp, w_rlast};
    q_b_pl  <= {w_bid, w_bresp};
    q_rs_pl <= {w_rs_cs, w_rs_addr, w_rs_units, w_rs_wrap};
    q_ws_pl <= {w_ws_cs, w_ws_addr, w_ws_units, w_ws_wrap};
    if (!i_rst_n) begin
      f_stall_b  <= 2'd0;
      f_stall_r  <= 2'd0;
      f_acc_seen <= 1'b0;
    end else begin
      f_stall_b  <= (w_bvalid && !i_bready) ? (f_stall_b | 2'd1) << (f_stall_b != 0) : 2'd0;
      f_stall_r  <= (w_rvalid && !i_rready) ? (f_stall_r | 2'd1) << (f_stall_r != 0) : 2'd0;
      f_acc_seen <= f_acc_seen | i_accept_en;
    end
  end

  // -------------------------------------------------------------------------------------------
  // Assumptions
  // -------------------------------------------------------------------------------------------
  always_ff @(posedge i_clk) begin
    // AM-5
    if (!f_v2) am_x_rst_low: assume (!i_rst_n);
    else       am_x_rst_high: assume (i_rst_n);
    if (f_v2) begin
      // AM-1
      if (q_ar) am_x_ar_hold: assume (i_arvalid && (q_ar_pl == {i_arid, i_araddr, i_arlen, i_arsize,
                                                             i_arburst}));
      if (q_aw) am_x_aw_hold: assume (i_awvalid && (q_aw_pl == {i_awid, i_awaddr, i_awlen, i_awsize,
                                                             i_awburst}));
      if (q_w)  am_x_w_hold: assume (i_wvalid && (q_w_pl == {i_wdata, i_wstrb, i_wlast}));
      if (i_arvalid) am_x_ar_legal: assume (ref_req_ok(i_araddr, i_arlen, i_arsize, i_arburst));
      if (i_awvalid) am_x_aw_legal: assume (ref_req_ok(i_awaddr, i_awlen, i_awsize, i_awburst));
      if (i_wvalid && (f_wopen != 4'd0))
        am_x_wlast: assume (i_wlast == (f_wbeat == f_lq[f_lq_rp]));
      // AM-4
      if (i_rd_rdy) am_x_rd_rdy: assume (w_rs_v && !i_abort);
      if (i_wr_rdy) am_x_wr_rdy: assume (w_ws_v && !i_abort);
      if (i_rdv)    am_x_rdv: assume (f_ru != 16'd0);
      if (i_pop)    am_x_pop: assume (f_wu != 16'd0);
      if (i_done)   am_x_done: assume ((f_ws > 16'd1) || ((f_ws == 16'd1) && (f_wu == 16'd0)));
      if (i_abort)  am_x_abort: assume (!i_accept_en);
    end
  end

  // -------------------------------------------------------------------------------------------
  // Assertions
  // -------------------------------------------------------------------------------------------

  // Shape of an offered segment (F-B6).
  function automatic logic ref_seg(input logic [31:0] a, input logic [11:0] n, input logic wrap);
    logic [31:0] bytes;
    bytes   = 32'(n) * LP_UB;
    ref_seg = (n != 12'd0) && ((a & (LP_UB - 32'd1)) == 32'd0) && (a < P_SIZE) &&
              (wrap ? ((bytes <= P_BUF) && ((n & (n - 12'd1)) == 12'd0)) :
                      ((bytes <= (P_BUF / 32'd2)) &&
                       (((a & (P_PAGE - 32'd1)) + bytes) <= P_PAGE) && ((a + bytes) <= P_SIZE)));
  endfunction

  always_ff @(posedge i_clk) begin
    if (f_v2 && i_rst_n) begin
      // F-B1
      if (q_r) as_b1_r_stable: assert (w_rvalid && (q_r_pl == {w_rid, w_rdata, w_rresp, w_rlast}));
      if (q_b) as_b1_b_stable: assert (w_bvalid && (q_b_pl == {w_bid, w_bresp}));
      // F-B2 and F-B5: an R beat needs an open read of its ID, in request order.
      if (w_rvalid && (w_rid == f_id)) as_b2_r_open: assert (f_nr_id != 5'd0);
      if (w_tr_hit) as_b5_r_last: assert (w_rlast == (f_tr_beat == f_tr_len));
      // F-B3 and F-B5
      if (w_bvalid && (w_bid == f_id)) as_b3_b_open: assert (f_nw_id != 5'd0);
      if (w_tw_hit) as_b3_b_after_w: assert (f_tw_wdone);
      if (w_wready) as_b3_w_after_aw: assert (f_wopen != 4'd0);
      // F-B4
      as_b4_rd_max: assert (f_nr <= 5'd4);
      as_b4_wr_max: assert (f_nw <= 5'd4);
      as_b4_rd_sts: assert (5'(w_rd_out) == f_nr);
      as_b4_wr_sts: assert (5'(w_wr_out) >= f_nw);
      // F-B6
      if (q_rs) as_b6_rd_stable: assert (w_rs_v && (q_rs_pl == {w_rs_cs, w_rs_addr, w_rs_units,
                                                               w_rs_wrap}));
      if (q_ws) as_b6_wr_stable: assert (w_ws_v && (q_ws_pl == {w_ws_cs, w_ws_addr, w_ws_units,
                                                               w_ws_wrap}));
      if (w_rs_v) as_b6_rd_shape: assert (ref_seg(w_rs_addr, w_rs_units, w_rs_wrap));
      if (w_ws_v) as_b6_wr_shape: assert (ref_seg(w_ws_addr, w_ws_units, w_ws_wrap));
      if (w_fe_idle) as_b6_idle: assert (!w_rs_v && !w_ws_v && (f_ru == 0) && (f_ws == 0));
      // F-B7
      if (w_tr_hit && (f_tr_rej != 2'd0)) as_b7_r_resp: assert (w_rresp == f_tr_rej);
      if (w_tw_hit && (f_tw_rej != 2'd0)) as_b7_b_resp: assert (w_bresp == f_tw_rej);
      if (w_tr_hit && (f_tr_rej == 2'd0))
        as_b7_r_ok: assert ((w_rresp == 2'd0) || ((w_rresp == 2'd2) && f_abt));
      if (w_tw_hit && (f_tw_rej == 2'd0))
        as_b7_b_ok: assert ((w_bresp == 2'd0) || ((w_bresp == 2'd2) && f_tw_abt));
      if (w_rs_v) as_b7_rd_noseg: assert (f_good_r);
      if (w_ws_v) as_b7_wr_noseg: assert (f_good_w);
      // F-B8: with the non-posted mode, OKAY means that every segment is done. The first check
      // is on the youngest write, the second one also counts the units of a lone write.
      if (w_tw_hit && !f_posted && (w_bresp == 2'd0) && f_tw_last)
        as_b8_done: assert ((f_ws == 16'd0) && !w_ws_v);
      if (w_tw_hit && !f_posted && (w_bresp == 2'd0) && f_tw_last && f_tw_solo)
        as_b8_units: assert ((32'(f_tw_units) * LP_UB) >= 32'(f_tw_bytes));
      // F-D1, frontend part
      if (!i_accept_en) as_d1_ready: assert (!w_awready && !w_arready);
      if (!f_acc_seen && !i_accept_en) as_d1_wready: assert (!w_wready);
    end
  end

  // -------------------------------------------------------------------------------------------
  // Covers
  // -------------------------------------------------------------------------------------------
  logic f_w_first;                 // a W beat was offered before its address was accepted
  logic f_w_after;
  logic f_split_page;
  logic f_split_cs;
  logic f_err_dec;
  logic f_err_slv;
  logic f_oth_done;
  logic f_id_done2;
  logic f_id_done1;

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_w_first    <= 1'b0;
      f_w_after    <= 1'b0;
      f_split_page <= 1'b0;
      f_split_cs   <= 1'b0;
      f_err_dec    <= 1'b0;
      f_err_slv    <= 1'b0;
      f_oth_done   <= 1'b0;
      f_id_done1   <= 1'b0;
      f_id_done2   <= 1'b0;
    end else begin
      f_w_first    <= f_w_first | (i_wvalid && (f_wopen == 0) && !i_awvalid);
      f_w_after    <= f_w_after | (w_w_end && f_w_first);
      f_split_page <= f_split_page | (w_rs_take && !w_rs_wrap && !w_rs_cs &&
                      (w_rs_addr[6:0] != 0) &&
                      (((w_rs_addr & (P_PAGE - 32'd1)) + 32'(w_rs_units) * LP_UB) == P_PAGE));
      f_split_cs   <= f_split_cs | (w_rs_take && w_rs_cs && (w_rs_addr == 0) && (f_nr == 5'd1) &&
                      f_split_page);
      f_err_dec    <= f_err_dec | (w_r_acc && (w_rresp == 2'd3));
      f_err_slv    <= f_err_slv | (w_b_acc && (w_bresp == 2'd2) && !f_abt);
      f_oth_done   <= f_oth_done | (w_r_end && (w_rid != f_id));
      f_id_done1   <= f_id_done1 | (w_r_end && (w_rid == f_id));
      f_id_done2   <= f_id_done2 | (w_r_end && (w_rid == f_id) && f_id_done1);
    end
  end

  always_ff @(posedge i_clk) begin
    if (f_v2 && i_rst_n) begin
      c_b1_r_stall: cover (f_stall_r[1] && w_r_acc);
      c_b1_b_stall: cover (f_stall_b[1] && w_b_acc);
      c_b2_four_beats: cover (w_tr_hit && w_r_acc && w_rlast && (f_tr_len == 8'd3) &&
                              (f_tr_rej == 2'd0) && (w_rresp == 2'd0));
      c_b3_w_first: cover (f_w_after && w_b_acc && (w_bresp == 2'd0));
      c_b3_w_later: cover (w_tw_hit && w_b_acc && !f_w_first && (w_bresp == 2'd0));
      c_b4_four: cover ((f_nr == 5'd4) && (f_nw == 5'd4));
      c_b5_ids: cover (f_oth_done && f_id_done2 && !f_err_dec);
      c_b6_split: cover (f_split_page && f_split_cs);
      c_b7_errors: cover (f_err_dec && f_err_slv);
      c_b8_two_seg: cover (w_tw_hit && w_b_acc && !f_posted && (w_bresp == 2'd0) && f_tw_last &&
                           f_tw_solo && (f_ws_n >= 16'd2));
      c_d1_first: cover (w_ar_acc);
    end
  end

endmodule

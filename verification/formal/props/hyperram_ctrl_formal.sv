// Formal properties of the HyperBus controller with its PHY: groups A and D of
// hyperram_formal_test_plan.md. Formal use only, not part of rtl/filelist.f.
//
// The reference counters use the pins of the PHY and the ports between the controller and the
// frontend. No internal signal of the RTL is read. The outputs of the capture ring are free inputs
// here (cut in the run script), so any device answer, early, late or missing, is included.
//
// The tool reader does not support "assert property", so each check is a clocked immediate
// assertion and the history is kept in f_ registers.
module hyperram_ctrl_formal #(
  parameter logic [31:0] P_DQ      = 32'd8,   // memory width, 8 or 16
  parameter logic [31:0] P_CK_DIV  = 32'd2,   // CK divider, even
  parameter logic [31:0] P_SMALL   = 32'd0,   // 1: short counts for bounded runs and covers
  parameter logic [31:0] P_CFG_CHG = 32'd0,   // 1: the fields may change while stopped (F-D3)
  parameter logic [31:0] P_PWR_ON  = 32'd1,   // 1: power good stays HIGH (AM-7)
  localparam logic [31:0] LP_UW = P_DQ * 32'd2,
  localparam logic [31:0] LP_UB = P_DQ / 32'd4,
  localparam logic [31:0] LP_RW = P_DQ / 32'd8,
  localparam logic [31:0] LP_CFG_W = 32'd160
) (
  input wire                i_clk,
  input wire                i_rst_n,
  // Free configuration, one vector per chip select
  input wire [LP_CFG_W-1:0] i_cfg0,
  input wire [LP_CFG_W-1:0] i_cfg1,
  input wire                i_ck_diff,
  input wire                i_ck_phase,
  input wire [1:0]          i_arb_mode,
  input wire                i_merge_en,
  input wire                i_tmo_act,
  // Free control
  input wire                i_en,
  input wire                i_resume,
  input wire                i_cmd_go,
  input wire                i_cmd_wr,
  input wire                i_cmd_cs,
  input wire [31:0]         i_cmd_addr,
  input wire [15:0]         i_cmd_wdata,
  input wire                i_tmo_log_valid,
  input wire                i_axi_busy,
  input wire                i_apb_busy,
  // Frontend side
  input wire                i_fe_idle,
  input wire                i_rd_v,
  input wire                i_rd_cs,
  input wire [31:0]         i_rd_addr,
  input wire [11:0]         i_rd_units,
  input wire                i_rd_wrap,
  input wire                i_wr_v,
  input wire                i_wr_cs,
  input wire [31:0]         i_wr_addr,
  input wire [11:0]         i_wr_units,
  input wire                i_wr_wrap,
  input wire [LP_UW-1:0]    i_wr_data,
  input wire [LP_UB-1:0]    i_wr_mask,
  // Pins
  input wire                i_pwr_good,
  input wire [P_DQ-1:0]     i_hb_dq,
  input wire [LP_RW-1:0]    i_hb_rwds,
  input wire                i_clk_cap,
  // Free choice of the observed write segment
  input wire                i_pick
);

  // -------------------------------------------------------------------------------------------
  // Configuration
  // -------------------------------------------------------------------------------------------
  typedef struct packed {
    logic [15:0] id0_exp;
    logic        id_chk_en;
    logic [7:0]  tap;
    logic [15:0] t_tmo;
    logic [15:0] t_csm;
    logic [7:0]  t_cshi;
    logic [7:0]  t_rwr;
    logic [7:0]  t_css;
    logic [15:0] t_vcs;
    logic [15:0] t_rph;
    logic [15:0] t_rp;
    logic [15:0] t_rh;
    logic [2:0]  pasr;
    logic [1:0]  blen;
    logic        hybrid;
    logic [2:0]  drive;
    logic        fixed_lat;
    logic [4:0]  init_lat;
  } cfg_t;  // 160 bits

  logic                f_v = 1'b0;      // 1 after the first clock
  logic                f_v2 = 1'b0;     // 1 after the second clock
  logic [LP_CFG_W-1:0] f_cfg0;
  logic [LP_CFG_W-1:0] f_cfg1;
  logic                f_ck_diff;
  logic                f_ck_phase;
  logic [1:0]          f_arb_mode;
  logic                f_merge_en;
  logic                f_tmo_act;
  logic                w_cfg_open;
  cfg_t                c0;
  cfg_t                c1;

  assign c0 = f_cfg0;
  assign c1 = f_cfg1;

  // AM-2: the fields are taken once at the start and then never change; with P_CFG_CHG they may
  // also change while the controller is stopped.
  always_ff @(posedge i_clk) begin
    f_v  <= 1'b1;
    f_v2 <= f_v;
    if (!f_v || ((P_CFG_CHG == 32'd1) && w_cfg_open)) begin
      f_cfg0     <= i_cfg0;
      f_cfg1     <= i_cfg1;
      f_ck_diff  <= i_ck_diff;
      f_ck_phase <= i_ck_phase;
      f_arb_mode <= i_arb_mode;
      f_merge_en <= i_merge_en;
      f_tmo_act  <= i_tmo_act;
    end
  end

  // -------------------------------------------------------------------------------------------
  // Design under check
  // -------------------------------------------------------------------------------------------
  logic             w_tick;
  logic             w_init_busy;
  logic             w_init_done;
  logic             w_idle;
  logic             w_hold;
  logic             w_cfg_valid;
  logic             w_accept_en;
  logic             w_abort;
  logic             w_rd_rdy;
  logic             w_wr_rdy;
  logic             w_rdv;
  logic             w_pop;
  logic             w_done;
  logic [1:0]       w_cmd_cs_n;
  logic             w_cmd_ck_run;
  logic [LP_UW-1:0] w_cmd_dq;
  logic             w_cmd_dq_oe;
  logic [LP_UB-1:0] w_cmd_rwds;
  logic             w_cmd_rwds_oe;
  logic             w_mem_rel;
  logic [3:0]       w_dly_sel;
  logic [LP_RW-1:0] w_rwds_smp;
  logic             w_pwr_s;
  logic             w_cap_pop;
  logic             w_cap_flush;
  logic [LP_UW-1:0] w_cap_data;
  logic             w_cap_empty;
  logic             w_cap_ovr;
  logic             w_rst_mem_n;
  logic [1:0]       w_cs_n;
  logic             w_ck;
  logic             w_ck_n;
  logic [P_DQ-1:0]  w_dq;
  logic [P_DQ-1:0]  w_dq_oe;
  logic [LP_RW-1:0] w_rwds;
  logic [LP_RW-1:0] w_rwds_oe;

  m_vlsit_hyperbus_ctrl #(
    .PARA_MEM_DQ_W (P_DQ),
    .PARA_NUM_CS   (32'd2)
  ) u_ctrl (
    .i_clk_core (i_clk), .i_rst_n_core (i_rst_n),
    .i_en (i_en), .i_arb_mode (f_arb_mode), .i_merge_en (f_merge_en), .i_tmo_act (f_tmo_act),
    .i_resume (i_resume), .i_ck_div (8'(P_CK_DIV)), .i_ck_diff (f_ck_diff),
    .i_cmd_go (i_cmd_go), .i_cmd_wr (i_cmd_wr), .i_cmd_cs (i_cmd_cs), .i_cmd_addr (i_cmd_addr),
    .i_cmd_wdata (i_cmd_wdata), .i_tmo_log_valid (i_tmo_log_valid),
    .o_init_busy (w_init_busy), .o_init_done (w_init_done), .o_idle (w_idle), .o_sts_idle (),
    .o_cfg_valid (w_cfg_valid), .o_memrst_n (), .o_hold (w_hold), .o_cmd_busy (),
    .o_evt_init_ok (), .o_evt_cfg_err (), .o_evt_pwr_lost (), .o_evt_id_mis (),
    .o_evt_lat_mis (), .o_evt_cmd_done (), .o_evt_tmo (), .o_evt_cap_ovr (),
    .o_cmd_go_clr (), .o_cmd_done_set (), .o_cmd_err_set (), .o_resume_clr (),
    .o_tmo_log_set (), .o_cmd_rdata (), .o_tmo_log_cs (), .o_tmo_log_wr (),
    .o_tmo_log_beats (), .o_tmo_log_cmd (), .o_tmo_log_wait (), .o_tmo_addr (),
    .i_d0_init_lat (c0.init_lat), .i_d0_fixed_lat (c0.fixed_lat), .i_d0_drive (c0.drive),
    .i_d0_hybrid (c0.hybrid), .i_d0_blen (c0.blen), .i_d0_pasr (c0.pasr),
    .i_d0_t_rh (c0.t_rh), .i_d0_t_rp (c0.t_rp), .i_d0_t_rph (c0.t_rph),
    .i_d0_t_vcs (c0.t_vcs), .i_d0_t_css (c0.t_css), .i_d0_t_rwr (c0.t_rwr),
    .i_d0_t_cshi (c0.t_cshi), .i_d0_t_csm (c0.t_csm), .i_d0_tap (c0.tap),
    .i_d0_id_chk_en (c0.id_chk_en), .i_d0_id0_exp (c0.id0_exp), .i_d0_t_tmo (c0.t_tmo),
    .o_d0_id0_act (),
    .i_d1_init_lat (c1.init_lat), .i_d1_fixed_lat (c1.fixed_lat), .i_d1_drive (c1.drive),
    .i_d1_hybrid (c1.hybrid), .i_d1_blen (c1.blen), .i_d1_pasr (c1.pasr),
    .i_d1_t_rh (c1.t_rh), .i_d1_t_rp (c1.t_rp), .i_d1_t_rph (c1.t_rph),
    .i_d1_t_vcs (c1.t_vcs), .i_d1_t_css (c1.t_css), .i_d1_t_rwr (c1.t_rwr),
    .i_d1_t_cshi (c1.t_cshi), .i_d1_t_csm (c1.t_csm), .i_d1_tap (c1.tap),
    .i_d1_id_chk_en (c1.id_chk_en), .i_d1_id0_exp (c1.id0_exp), .i_d1_t_tmo (c1.t_tmo),
    .o_d1_id0_act (),
    .o_accept_en (w_accept_en), .o_abort (w_abort), .i_fe_idle (i_fe_idle),
    .i_axi_busy (i_axi_busy), .i_apb_busy (i_apb_busy),
    .i_rd_seg_valid (i_rd_v), .o_rd_seg_ready (w_rd_rdy), .i_rd_seg_cs (i_rd_cs),
    .i_rd_seg_addr (i_rd_addr), .i_rd_seg_units (i_rd_units), .i_rd_seg_wrap (i_rd_wrap),
    .o_rd_data_valid (w_rdv), .o_rd_data (),
    .i_wr_seg_valid (i_wr_v), .o_wr_seg_ready (w_wr_rdy), .i_wr_seg_cs (i_wr_cs),
    .i_wr_seg_addr (i_wr_addr), .i_wr_seg_units (i_wr_units), .i_wr_seg_wrap (i_wr_wrap),
    .i_wr_data (i_wr_data), .i_wr_mask (i_wr_mask), .o_wr_data_pop (w_pop),
    .o_wr_seg_done (w_done),
    .i_ck_tick (w_tick), .o_cmd_cs_n (w_cmd_cs_n), .o_cmd_ck_run (w_cmd_ck_run),
    .o_cmd_dq (w_cmd_dq), .o_cmd_dq_oe (w_cmd_dq_oe), .o_cmd_rwds (w_cmd_rwds),
    .o_cmd_rwds_oe (w_cmd_rwds_oe), .o_cmd_mem_rel (w_mem_rel), .o_dly_sel (w_dly_sel),
    .i_rwds_smp (w_rwds_smp), .i_pwr_good (w_pwr_s), .o_cap_pop (w_cap_pop),
    .o_cap_flush (w_cap_flush), .i_cap_data (w_cap_data), .i_cap_empty (w_cap_empty),
    .i_cap_overrun (w_cap_ovr)
  );

  m_vlsit_hyperbus_phy #(
    .PARA_MEM_DQ_W (P_DQ),
    .PARA_NUM_CS   (32'd2)
  ) u_phy (
    .i_clk_core (i_clk), .i_rst_n_core (i_rst_n), .i_scan_mode (1'b0),
    .i_ck_div (8'(P_CK_DIV)), .i_ck_diff (f_ck_diff), .i_ck_phase (f_ck_phase),
    .i_dly_sel (w_dly_sel), .o_ck_tick (w_tick), .i_cmd_cs_n (w_cmd_cs_n),
    .i_cmd_ck_run (w_cmd_ck_run), .i_cmd_dq (w_cmd_dq), .i_cmd_dq_oe (w_cmd_dq_oe),
    .i_cmd_rwds (w_cmd_rwds), .i_cmd_rwds_oe (w_cmd_rwds_oe), .i_cmd_mem_rel (w_mem_rel),
    .o_rwds_smp (w_rwds_smp), .o_pwr_good (w_pwr_s), .i_cap_pop (w_cap_pop),
    .i_cap_flush (w_cap_flush), .o_cap_data (w_cap_data), .o_cap_empty (w_cap_empty),
    .o_cap_overrun (w_cap_ovr), .i_mem_pwr_good (i_pwr_good),
    .o_rst_n_mem (w_rst_mem_n), .o_hb_cs_n (w_cs_n), .o_clk_hb (w_ck), .o_clk_hb_n (w_ck_n),
    .i_hb_dq (i_hb_dq), .o_hb_dq (w_dq), .o_hb_dq_oe (w_dq_oe), .i_hb_rwds (i_hb_rwds),
    .o_hb_rwds (w_rwds), .o_hb_rwds_oe (w_rwds_oe), .i_clk_cap (i_clk_cap),
    .o_hb_rwds_dly_sel ()
  );

  assign w_cfg_open = !i_en && !w_init_busy && !w_init_done && !w_hold && (&w_cs_n);

  // -------------------------------------------------------------------------------------------
  // Reference functions, written from the specification
  // -------------------------------------------------------------------------------------------

  // CS# before CK: max(t_css, 1) periods.
  function automatic logic [15:0] ref_css(input cfg_t c);
    ref_css = (c.t_css == 8'd0) ? 16'd1 : 16'(c.t_css);
  endfunction

  // Smallest CS# high time in CK periods (REQ-MEM-004, DEC-050).
  function automatic logic [15:0] ref_gap(input cfg_t c);
    logic [15:0] rec;
    rec     = (16'(c.t_rwr) > (ref_css(c) + 16'd1)) ? (16'(c.t_rwr) - ref_css(c) - 16'd1) : 16'd0;
    ref_gap = (16'(c.t_cshi) > rec) ? 16'(c.t_cshi) : rec;
  endfunction

  // Smallest latency in CK periods (REQ-MEM-011).
  function automatic logic [15:0] ref_lat(input cfg_t c);
    ref_lat = c.fixed_lat ? {10'd0, c.init_lat, 1'b0} : {11'd0, c.init_lat};
  endfunction

  // Legal fields (REQ-MEM-005).
  function automatic logic ref_legal(input cfg_t c);
    ref_legal = (c.init_lat >= 5'd3) && (c.init_lat <= 5'd8) && (c.t_rh != 0) && (c.t_rp != 0) &&
                (c.t_rph != 0) && (c.t_vcs != 0) && (c.t_cshi != 0) &&
                (c.t_csm >= (ref_css(c) + 16'd5 + {10'd0, c.init_lat, 1'b0})) &&
                (c.t_csm <= 16'd800) && ((c.t_tmo == 0) || (c.t_tmo >= 16'd16));
  endfunction

  logic w_legal;
  assign w_legal = ref_legal(c0) && ref_legal(c1);

  // -------------------------------------------------------------------------------------------
  // Reference model of the pins, one step per CK period
  // -------------------------------------------------------------------------------------------
  logic        f_first;            // first clock of a CK period
  logic [15:0] f_low;              // finished periods since CS# fell
  logic [15:0] f_high0;            // finished periods since CS#0 rose
  logic [15:0] f_high1;
  logic        f_used0;            // CS#0 was LOW before
  logic        f_used1;
  logic        f_low0_q;           // CS#0 was LOW in the last period
  logic        f_low1_q;
  logic        f_is_rd;            // direction and space seen in the first CA byte
  logic        f_is_reg;
  logic        w_any;
  cfg_t        w_c;                // fields of the active chip select
  logic [15:0] w_css;
  logic        w_ca0;
  logic        w_rd_now;
  logic        w_reg_now;

  assign w_any     = ~(&w_cs_n);
  assign w_c       = !w_cs_n[1] ? c1 : c0;
  assign w_css     = ref_css(w_c);
  assign w_ca0     = w_any && (f_low == w_css);
  assign w_rd_now  = (w_ca0 && f_first) ? w_dq[7] : f_is_rd;
  assign w_reg_now = (w_ca0 && f_first) ? w_dq[6] : f_is_reg;

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_first  <= 1'b0;
      f_low    <= 16'd0;
      f_high0  <= 16'd0;
      f_high1  <= 16'd0;
      f_used0  <= 1'b0;
      f_used1  <= 1'b0;
      f_low0_q <= 1'b0;
      f_low1_q <= 1'b0;
      f_is_rd  <= 1'b0;
      f_is_reg <= 1'b0;
    end else begin
      f_first  <= w_tick;
      f_is_rd  <= w_rd_now;
      f_is_reg <= w_reg_now;
      if (w_tick) begin
        f_low    <= !w_any ? 16'd0 : (&f_low ? f_low : (f_low + 16'd1));
        f_high0  <= !w_cs_n[0] ? 16'd0 : (&f_high0 ? f_high0 : (f_high0 + 16'd1));
        f_high1  <= !w_cs_n[1] ? 16'd0 : (&f_high1 ? f_high1 : (f_high1 + 16'd1));
        f_used0  <= f_used0 | !w_cs_n[0];
        f_used1  <= f_used1 | !w_cs_n[1];
        f_low0_q <= !w_cs_n[0];
        f_low1_q <= !w_cs_n[1];
      end
    end
  end

  // -------------------------------------------------------------------------------------------
  // Reference model of the segment interface
  // -------------------------------------------------------------------------------------------
  logic [15:0] f_ru;               // read units taken and not returned
  logic [15:0] f_wu;               // write units taken and not popped
  logic [15:0] f_ws;               // write segments taken and not reported done
  logic        f_tag;              // one write segment is observed
  logic [15:0] f_tag_seg;          // segments in front of it
  logic [15:0] f_tag_u;            // units up to its end that are not popped
  logic        f_tag_csh;          // CS# was HIGH after its last unit
  logic        f_rdone;            // a read segment was completed
  logic        f_wdone;
  logic        w_rd_take;
  logic        w_wr_take;

  assign w_rd_take = i_rd_v && w_rd_rdy;
  assign w_wr_take = i_wr_v && w_wr_rdy;

  always_ff @(posedge i_clk) begin
    if (!i_rst_n || w_abort) begin
      f_ru      <= 16'd0;
      f_wu      <= 16'd0;
      f_ws      <= 16'd0;
      f_tag     <= 1'b0;
      f_tag_seg <= 16'd0;
      f_tag_u   <= 16'd0;
      f_tag_csh <= 1'b0;
      f_rdone   <= 1'b0;
      f_wdone   <= 1'b0;
    end else begin
      f_ru    <= f_ru + (w_rd_take ? 16'(i_rd_units) : 16'd0) - 16'(w_rdv);
      f_wu    <= f_wu + (w_wr_take ? 16'(i_wr_units) : 16'd0) - 16'(w_pop);
      f_ws    <= f_ws + 16'(w_wr_take) - 16'(w_done);
      f_rdone <= f_rdone | (w_rdv && (f_ru == 16'd1));
      f_wdone <= f_wdone | w_done;
      if (!f_tag) begin
        f_tag     <= w_wr_take && i_pick;
        f_tag_seg <= f_ws - 16'(w_done);
        f_tag_u   <= f_wu + 16'(i_wr_units) - 16'(w_pop);
        f_tag_csh <= 1'b0;
      end else begin
        f_tag_u   <= f_tag_u - 16'(w_pop && (f_tag_u != 16'd0));
        f_tag_csh <= f_tag_csh | ((f_tag_u == 16'd0) && !w_any);
        if (w_done) begin
          f_tag     <= (f_tag_seg != 16'd0);
          f_tag_seg <= f_tag_seg - 16'd1;
        end
      end
    end
  end

  // -------------------------------------------------------------------------------------------
  // Start-up model
  // -------------------------------------------------------------------------------------------
  logic       f_en_q;
  logic       f_legal_q;
  logic       f_armed;             // hr_ctrl.en rose with legal fields and is still set
  logic       f_busy_q;
  logic       f_ever_en;           // an enable was accepted since reset
  logic       f_refused;           // an enable with illegal fields was seen
  logic [1:0] f_rstlow;            // finished periods with RESET# LOW, up to 3
  logic       f_pwr_q;
  logic       f_rel_seen;

  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_en_q     <= 1'b0;
      f_legal_q  <= 1'b0;
      f_armed    <= 1'b0;
      f_busy_q   <= 1'b0;
      f_ever_en  <= 1'b0;
      f_refused  <= 1'b0;
      f_rstlow   <= 2'd0;
      f_pwr_q    <= 1'b0;
      f_rel_seen <= 1'b0;
    end else begin
      f_en_q     <= i_en;
      f_legal_q  <= w_legal;
      f_armed    <= i_en && w_legal && (!f_en_q || f_armed);
      f_busy_q   <= w_init_busy;
      f_ever_en  <= f_ever_en | (i_en && w_legal && !f_en_q);
      f_refused  <= f_refused | (i_en && !w_legal && !f_en_q);
      f_pwr_q    <= w_pwr_s;
      f_rel_seen <= f_rel_seen | w_rst_mem_n;
      if (w_rst_mem_n)
        f_rstlow <= 2'd0;
      else if (w_tick && (f_rstlow != 2'd3))
        f_rstlow <= f_rstlow + 2'd1;
    end
  end

  // -------------------------------------------------------------------------------------------
  // Assumptions
  // -------------------------------------------------------------------------------------------
  logic        f_rd_v_q;
  logic        f_wr_v_q;
  logic [46:0] f_rd_q;
  logic [46:0] f_wr_q;
  logic [46:0] w_rd_pl;
  logic [46:0] w_wr_pl;
  logic        f_drop_q;

  assign w_rd_pl = {1'b0, i_rd_wrap, i_rd_cs, i_rd_units, i_rd_addr};
  assign w_wr_pl = {1'b0, i_wr_wrap, i_wr_cs, i_wr_units, i_wr_addr};

  always_ff @(posedge i_clk) begin
    f_rd_v_q <= i_rst_n && i_rd_v && !w_rd_rdy;
    f_wr_v_q <= i_rst_n && i_wr_v && !w_wr_rdy;
    f_rd_q   <= w_rd_pl;
    f_wr_q   <= w_wr_pl;
    f_drop_q <= w_abort;
  end

  // AM-3, length and address of a segment: 1 to 64 units; a linear segment stays in its 1024-byte
  // page; a wrapped segment is a power of two.
  function automatic logic seg_ok(input logic [31:0] a, input logic [11:0] n, input logic wrap);
    logic [31:0] bytes;
    bytes  = 32'(n) * LP_UB;
    seg_ok = (n >= 12'd1) && (n <= 12'd64) && ((a & (LP_UB - 32'd1)) == 32'd0) &&
             (a < 32'd33554432) &&
             (wrap ? ((n & (n - 12'd1)) == 12'd0) : (({22'd0, a[9:0]} + bytes) <= 32'd1024));
  endfunction

  always_ff @(posedge i_clk) begin
    // AM-5
    if (!f_v2) am_c_rst_low: assume (!i_rst_n);
    else       am_c_rst_high: assume (i_rst_n);
    if (f_v2) begin
      // AM-3
      if (i_rd_v) am_c_seg_rd: assume (seg_ok(i_rd_addr, i_rd_units, i_rd_wrap));
      if (i_wr_v) am_c_seg_wr: assume (seg_ok(i_wr_addr, i_wr_units, i_wr_wrap));
      if (f_rd_v_q && !f_drop_q) am_c_seg_rd_hold: assume (i_rd_v && (w_rd_pl == f_rd_q));
      if (f_wr_v_q && !f_drop_q) am_c_seg_wr_hold: assume (i_wr_v && (w_wr_pl == f_wr_q));
      if (i_fe_idle) am_c_fe_idle: assume (!i_rd_v && !i_wr_v && (f_ru == 0) && (f_ws == 0));
      // AM-7
      if (P_PWR_ON == 32'd1) am_c_pwr_on: assume (i_pwr_good);
      // Short counts of configuration CTRL-X8-S
      if (P_SMALL == 32'd1) begin
        am_c_small_0: assume ((c0.t_rp == 1) && (c0.t_rh == 1) && (c0.t_rph == 1) &&
                            (c0.t_vcs == 1) && (c0.t_csm <= 40) && (c0.t_rwr <= 12) &&
                            (c0.t_cshi <= 8));
        am_c_small_1: assume ((c1.t_rp == 1) && (c1.t_rh == 1) && (c1.t_rph == 1) &&
                            (c1.t_vcs == 1) && (c1.t_csm <= 40) && (c1.t_rwr <= 12) &&
                            (c1.t_cshi <= 8));
      end
    end
  end

  // -------------------------------------------------------------------------------------------
  // Assertions
  // -------------------------------------------------------------------------------------------
  always_ff @(posedge i_clk) begin
    if (f_v2 && i_rst_n) begin
      // F-A1: the period that ends now is number f_low + 1 with CS# LOW.
      if (w_tick && w_any)
        as_a1_cs_low_max: assert ((f_low + 16'd1) <= w_c.t_csm);
      // F-A2: CS# falls again after the smallest HIGH time.
      if (w_tick && !w_cs_n[0] && !f_low0_q && f_used0)
        as_a2_cs0_gap: assert (f_high0 >= ref_gap(c0));
      if (w_tick && !w_cs_n[1] && !f_low1_q && f_used1)
        as_a2_cs1_gap: assert (f_high1 >= ref_gap(c1));
      // F-A3
      as_a3_cs_onehot: assert (w_cs_n != 2'b00);
      // F-A4: bus ownership.
      if (!w_any)
        as_a4_oe_idle: assert ((w_dq_oe == '0) && (w_rwds_oe == '0));
      if (w_any && (f_low >= (w_css + 16'd3)) && w_rd_now)
        as_a4_dq_read: assert (w_dq_oe == '0);
      if (w_rwds_oe != '0)
        as_a4_rwds_owner: assert (!w_rd_now && !w_reg_now &&
                                  (f_low >= (w_css + 16'd1 + ref_lat(w_c))));
      // F-A5: CK is LOW without CS# and starts t_css periods after CS# fell.
      if (w_ck)
        as_a5_ck_in_cs: assert (w_any && (f_low >= w_css));
      as_a5_ck_n: assert (w_ck_n == (f_ck_diff ? !w_ck : 1'b1));
      // F-A6: guarantee for AM-4.
      if (w_rd_rdy) as_a6_rd_take: assert (i_rd_v && !w_abort);
      if (w_wr_rdy) as_a6_wr_take: assert (i_wr_v && !w_abort);
      if (w_rdv)    as_a6_rd_units: assert (f_ru != 16'd0);
      if (w_pop)    as_a6_wr_units: assert (f_wu != 16'd0);
      if (w_done)   as_a6_done_cnt: assert (f_ws != 16'd0);
      if (w_done && f_tag && (f_tag_seg == 16'd0))
        as_a6_done_cs_high: assert (f_tag_csh || ((f_tag_u == 16'd0) && !w_any));
      if (w_abort)  as_a6_abort_noacc: assert (!w_accept_en);
      // F-D1
      if (w_accept_en) as_d1_accept: assert (w_init_done);
      // F-D2
      if (!f_ever_en) as_d2_rst_disabled: assert (!w_rst_mem_n);
      if (!f_pwr_q)   as_d2_rst_no_power: assert (!w_rst_mem_n);
      if (f_rstlow == 2'd3) as_d2_cs_in_reset: assert (!w_any);
      // F-D3: only an accepted enable starts the sequence.
      if (w_init_busy && !f_busy_q) as_d3_start: assert (f_armed);
      as_d3_cfg_valid: assert (w_cfg_valid == w_legal);
      // F-D4
      if (w_idle)
        as_d4_idle: assert (!w_any && !w_ck && w_init_done && !i_cmd_go && i_fe_idle &&
                            (f_wu == 16'd0) && (f_ru == 16'd0) && (f_ws == 16'd0));
    end
  end

  // -------------------------------------------------------------------------------------------
  // Covers
  // -------------------------------------------------------------------------------------------
  logic f_hit_csm;
  logic f_cs0_done;
  logic f_idle_low;
  always_ff @(posedge i_clk) begin
    if (!i_rst_n) begin
      f_hit_csm  <= 1'b0;
      f_cs0_done <= 1'b0;
      f_idle_low <= 1'b0;
    end else begin
      // Memory transfers only: a start-up register read can be as long as the limit.
      f_hit_csm  <= f_hit_csm | (w_init_done && !w_reg_now && w_tick && w_any &&
                                 ((f_low + 16'd2) == w_c.t_csm));
      f_cs0_done <= f_cs0_done | (f_used0 && w_cs_n[0]);
      f_idle_low <= f_idle_low | (w_init_done && w_any);
    end
  end

  always_ff @(posedge i_clk) begin
    if (f_v2 && i_rst_n) begin
      c_a1_cs_low_max: cover (f_hit_csm && w_tick && w_any && (f_low == 16'd0) && w_init_done);
      c_a2_cs0_gap: cover (w_tick && !w_cs_n[0] && !f_low0_q && f_used0 &&
                           (f_high0 == ref_gap(c0)));
      c_a2_cs1_gap: cover (w_tick && !w_cs_n[1] && !f_low1_q && f_used1 &&
                           (f_high1 == ref_gap(c1)));
      c_a3_both_cs: cover (f_cs0_done && !w_cs_n[1]);
      c_a4_read_data: cover (w_any && w_rd_now && !w_reg_now && w_ck &&
                             (f_low > (w_css + 16'd3 + ref_lat(w_c))));
      c_a4_write_rwds: cover ((w_rwds_oe != '0) && (w_dq_oe != '0));
      c_a5_ck_stops: cover (f_used0 && !w_any && !w_ck);
      c_a6_segments: cover (f_rdone && f_wdone);
      c_a6_tag: cover (w_done && f_tag && (f_tag_seg == 16'd0) && f_tag_csh);
      c_d1_accept: cover (w_accept_en);
      c_d2_reset: cover (f_rel_seen && !f_pwr_q && (f_rstlow == 2'd3));
      c_d3_refused: cover (f_refused && w_init_busy && !f_busy_q);
      c_d4_idle: cover (w_idle && f_idle_low);
    end
  end

endmodule

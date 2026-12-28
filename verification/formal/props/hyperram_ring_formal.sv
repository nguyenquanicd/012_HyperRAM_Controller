// Formal properties of the read-capture ring: F-C1 to F-C4 of hyperram_formal_test_plan.md.
// Formal use only. Both clocks are free inputs that are sampled on the global clock of the tool.
// f_wgray, f_rbin and f_wbin_s are connected to the RTL signals of the same name by the run script.
module hyperram_ring_formal (
  input        i_clk_wr,
  input        i_clk_rd,
  input        i_rst_n,
  input [15:0] i_wr_data,
  input        i_rd_en,
  input        i_flush,
  input        i_pick
);
  (* gclk *) reg gclk;

  wire [15:0] w_rd_data;
  wire        w_empty;
  wire        w_ovr;
  (* keep *) wire [2:0] f_wgray;    // reg_wgray
  (* keep *) wire [2:0] f_rbin;     // reg_rbin
  (* keep *) wire [2:0] f_wbin_s;   // w_wbin_s

  m_vlsit_cap_ring u_ring (
    .i_clk_wr(i_clk_wr), .i_rst_n_wr(i_rst_n), .i_wr_data(i_wr_data),
    .i_clk_rd(i_clk_rd), .i_rst_n_rd(i_rst_n), .i_rd_en(i_rd_en), .i_flush(i_flush),
    .o_rd_data(w_rd_data), .o_empty(w_empty), .o_overrun(w_ovr)
  );

  reg        f_v = 0;
  reg        f_v2 = 0;
  reg        q_cw;
  reg        q_cr;
  reg        q_rst;
  reg [15:0] q_wd;
  reg        q_en;
  reg        q_fl;
  reg [2:0]  q_gray;
  reg [4:0]  f_w = 0;        // number of the next write
  reg [4:0]  f_r = 0;        // number of the entry at the read side
  reg        f_bad = 0;      // unread entries were overwritten since the last clean flush
  reg        f_tag = 0;
  reg [4:0]  f_tag_n = 0;
  reg [15:0] f_tag_d = 0;
  reg [1:0]  f_quiet = 0;    // read clock edges without a write, flush or read
  reg        f_two = 0;      // a flush discarded two or more entries
  reg        f_got = 0;
  reg        f_wrap = 0;

  // The tool shows the new flop values in the same step as the clock edge. The reference therefore
  // uses the values of the step before the edge (q_*) and is itself new in the step of the edge (n_*).
  reg [2:0]  q_wbin_s;
  reg        q_empty;
  reg        q_pick;
  reg        f_seen = 1;
  reg        f_dead = 0;    // the marked entry was read, skipped or overwritten
  reg        n_dead;
  reg [4:0]  n_dist;
  reg [4:0]  n_w, n_r, n_tag_n;
  reg        n_bad, n_tag, n_two, n_got, n_wrap;
  reg [15:0] n_tag_d;
  reg [1:0]  n_quiet;
  wire       w_we   = f_v && !q_cw && i_clk_wr && q_rst;
  wire       w_re   = f_v && !q_cr && i_clk_rd && q_rst;
  wire [2:0] w_diff = q_gray ^ f_wgray;
  wire [2:0] w_lag  = f_w[2:0] - q_wbin_s;           // writes that the read side has not seen
  wire [4:0] w_occ  = f_w - f_r;                     // unread entries before the edge
  wire [4:0] n_occ  = n_w - n_r;                     // unread entries now
  wire       w_pop  = q_en && !q_empty && !q_fl;
  wire [4:0] w_fl_r = f_w - {2'b00, w_lag};

  always @* begin
    n_w = f_w; n_r = f_r; n_bad = f_bad; n_tag = f_tag; n_tag_n = f_tag_n; n_tag_d = f_tag_d;
    n_dead = f_dead; n_two = f_two; n_got = f_got; n_quiet = f_quiet;
    n_wrap = f_wrap | (f_w[2:0] == 3'd7 && w_we);
    if (w_we) begin
      n_w = f_w + 5'd1;
      if (w_occ >= 5'd4) n_bad = 1;
      if (!f_tag && q_pick) begin
        n_tag = 1; n_tag_n = f_w; n_tag_d = q_wd;
      end
    end
    if (w_re) begin
      if (q_fl) begin
        n_r   = w_fl_r;
        n_bad = ((f_w - w_fl_r) + {4'd0, w_we}) > 5'd4;
        if (w_occ >= 5'd2) n_two = 1;
      end else if (w_pop) begin
        n_r   = f_r + 5'd1;
        n_got = 1;
      end
    end
    n_dist = n_tag_n - n_r;
    if (n_tag && (f_bad || n_bad || n_dist >= 5'd16)) n_dead = 1;
    if (w_we || (w_re && (q_fl || q_en))) n_quiet = 0;
    else if (w_re && f_quiet != 2'd3)     n_quiet = f_quiet + 2'd1;
    if (!i_rst_n) begin
      n_w = 0; n_r = 0; n_bad = 0; n_tag = 0; n_dead = 0; n_quiet = 0; n_two = 0; n_got = 0; n_wrap = 0;
    end
  end

  always @(posedge gclk) begin
    f_v    <= 1;
    f_v2   <= f_v;
    q_cw   <= i_clk_wr;
    q_cr   <= i_clk_rd;
    q_rst  <= i_rst_n;
    q_wd   <= i_wr_data;
    q_en   <= i_rd_en;
    q_fl   <= i_flush;
    q_gray <= f_wgray;
    q_wbin_s <= f_wbin_s; q_empty <= w_empty; q_pick <= i_pick;
    f_w <= n_w; f_r <= n_r; f_bad <= n_bad; f_tag <= n_tag; f_tag_n <= n_tag_n; f_tag_d <= n_tag_d;
    f_dead <= n_dead; f_two <= n_two; f_got <= n_got; f_quiet <= n_quiet; f_wrap <= n_wrap;

    // AM-5 and AM-6: one reset at the start, released while the capture clock is quiet.
    if (!f_v2) am_r_rst_low: assume (!i_rst_n);
    if (f_v && q_rst) am_r_rst_high: assume (i_rst_n);
    if (f_v && !q_rst) am_r_cap_quiet: assume (!i_clk_wr && !q_cw);
    if (!f_v) am_r_cap_start: assume (!i_clk_wr);
    // The inputs change after the clock edge that samples them, not together with it.
    if (w_we) am_r_wd_stable: assume (i_wr_data == q_wd);
    if (w_re) am_r_rd_stable: assume (i_rd_en == q_en && i_flush == q_fl);
    // AM-9 (approved 2026-12-29): a capture clock period is not shorter than a core clock period.
    f_seen <= w_we ? 1'b0 : (f_seen | w_re);
    if (w_we) am_r_rate: assume (f_seen || w_re);

    if (f_v2 && i_rst_n && q_rst) begin
      // F-C1
      as_c1_gray: assert ((w_diff & (w_diff - 3'd1)) == 3'd0);
      // F-C2: an entry is shown only when it was written.
      if (!w_empty && !n_bad) as_c2_written: assert (n_occ != 5'd0 && n_occ <= 5'd4);
      as_c2_index: assert (f_rbin == n_r[2:0]);
      // F-C3
      if (!w_empty && !n_bad && n_tag && !n_dead && n_tag_n == n_r)
        as_c3_data: assert (w_rd_data == n_tag_d);
      // F-C4: 5 to 7 unread entries. Eight look like an empty ring, see the plan.
      if (n_quiet == 2'd3 && n_bad && n_occ >= 5'd5 && n_occ <= 5'd7)
        as_c4_overrun: assert (w_ovr);

      c_c1_wrap: cover (n_wrap && f_wgray == 3'd0);
      c_c2_read: cover (n_got && n_two);
      c_c3_tag: cover (n_wrap && !n_bad && n_tag && !n_dead && n_tag_n == n_r && n_tag_n >= 5'd4 && !w_empty);
      c_c4_overrun: cover (w_ovr && n_quiet == 2'd3);
    end
  end
endmodule

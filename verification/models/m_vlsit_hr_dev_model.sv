// Independent HyperRAM device model, written from the datasheets only (not from the controller RTL).
// One CK period carries one address unit: a 16-bit word on x8 (S80KS2562, W958D8NBYA, IS66WVH32M8DALL),
// a 32-bit double word on x16 (S80KS2564 Table 4, W958D6NBKX). Register data use DQ[7:0] only,
// RG[15:8] on the rising edge and RG[7:0] on the falling edge (S80KS2564 section 6.1 and note 29).
`timescale 1ns/1ps
module m_vlsit_hr_dev_model #(parameter integer DQ=8, parameter integer SIZE=1048576, parameter [15:0] ID0=16'h0E86) (
  input wire rst_n, input wire cs_n, input wire ck,
  input wire [DQ-1:0] dq_i, input wire [DQ-1:0] dq_ie, input wire [DQ/8-1:0] rwds_i,
  output reg [DQ-1:0] dq_o, output reg [DQ/8-1:0] rwds_o, output reg oe_dq, output reg oe_rwds);
  localparam integer UB = DQ/4;       // bytes per CK period
  localparam integer BB = DQ/8;       // bytes per edge
  reg [7:0] mem [0:SIZE-1];
  reg [15:0] cr0, cr1; reg dpd;
  // knobs, set by the testbench
  real tDSV, tCKD, tCKDSR; integer collide_mode; integer mute_reads; reg ignore_dpd; reg mute_all;
  // observations
  integer n_trans, n_mrd, n_mwr, n_rrd, n_rwr, n_oor, n_undriven, n_wrongstart; integer e, c, u, dstart, i; reg [47:0] ca;
  reg rd, rg, lin, collide, muted; reg [31:0] addr; reg [15:0] rgw, rgr; reg [31:0] ad; reg first_dsv;
  integer last_units; reg [31:0] last_addr; reg last_rd, last_rg, last_lin; integer n_dpd; integer n_col=0;
  integer L; time t_cs; reg [31:0] tok;
  function integer lat(input [3:0] x);
    case (x) 4'h0: lat=5; 4'h1: lat=6; 4'h2: lat=7; 4'h3: lat=8; 4'hE: lat=3; 4'hF: lat=4; default: lat=0; endcase
  endfunction
  function integer grp(input [1:0] x);
    case (x) 2'b00: grp=128; 2'b01: grp=64; 2'b10: grp=16; default: grp=32; endcase
  endfunction
  // unit address of the k-th data unit
  function [31:0] uaddr(input integer k);
    integer gu, off; reg [31:0] base;
    begin
      gu = grp(cr0[1:0]) / 2; /* x8: N bytes = N/2 words; x16: N 16-bit words = N/2 double words (S80KS2564 Table 9, "Wrap 16") */ base = addr - (addr % gu); off = addr % gu;
      if (lin) uaddr = addr + k;
      else if (cr0[2] || k < gu) uaddr = base + ((off + k) % gu);  // legacy wrap, or first pass of hybrid
      else uaddr = base + gu + (k - gu);                            // hybrid: linear from the next group
    end
  endfunction
  initial begin
    cr0=16'h8F2F; cr1=16'hFF81; dpd=0; tDSV=5.0; tCKD=3.0; tCKDSR=3.0; collide_mode=0; mute_reads=0; ignore_dpd=0; mute_all=0;
    n_trans=0;n_mrd=0;n_mwr=0;n_rrd=0;n_rwr=0;n_oor=0;n_undriven=0;n_dpd=0; e=0; oe_dq=0; oe_rwds=0; dq_o=0; rwds_o=0; tok=0; last_units=0;
    for (i=0;i<SIZE;i=i+1) mem[i]=8'h00;
  end
  always @(negedge rst_n) begin cr0=16'h8F2F; cr1=16'hFF81; dpd=0; end
  always @(negedge cs_n) if (rst_n && !dpd) begin
    e=0; ca=0; n_trans=n_trans+1; t_cs=$time; muted=0; u=0; tok=tok+1;
    collide = (collide_mode==1) ? 1'b1 : (collide_mode==2) ? ($urandom%2) : 1'b0; if (collide) n_col=n_col+1;
    oe_rwds=1; rwds_o=0;            // level not guaranteed before tDSV: the resting LOW is shown
    fork begin : dsv
      reg [31:0] me; me=tok; #(tDSV); if (me==tok && !cs_n && e<5) rwds_o={BB{collide | cr0[3]}};
    end join_none
  end
  always @(posedge cs_n) begin
    if (rst_n && !dpd && e>=6) begin
      last_units=u; last_addr=addr; last_rd=rd; last_rg=rg; last_lin=lin;
      if (rg && !rd && u>0) begin
        if (addr==32'h800) begin
          cr0=rgw;
          if (!rgw[15]) begin n_dpd=n_dpd+1; if (!ignore_dpd) dpd=1; end
        end else if (addr==32'h801) cr1=rgw;
      end
    end
    tok=tok+1; oe_dq <= #2 0; oe_rwds <= #2 0; rwds_o <= #2 0; e=0;
  end
  always @(ck) if (!cs_n && rst_n && !dpd && $time>0) begin
    if (e<6) ca = {ca[39:0], dq_i[7:0]};
    if (e==4) rwds_o <= #(tCKDSR) 0;
    if (e==5) begin
      rd=ca[47]; rg=ca[46]; lin=ca[45]; addr={ca[44:16],ca[2:0]};
      L = lat(cr0[7:4]);
      dstart = (rg && !rd) ? 3 : 2 + ((cr0[3] | collide) ? 2*L : L);
      if (rg) begin if (rd) n_rrd=n_rrd+1; else n_rwr=n_rwr+1; end else if (rd) n_mrd=n_mrd+1; else n_mwr=n_mwr+1;
      if (!rd) oe_rwds <= #(tCKD) 0;
      if (rd && mute_reads>0) begin muted=1; mute_reads=mute_reads-1; end
      rgr = (addr==0) ? ID0 : (addr==1) ? 16'h0001 : (addr==32'h800) ? cr0 : (addr==32'h801) ? cr1 : 16'h0;
    end
    if (e>=6) begin
      c = e/2;
      if (c>=dstart) begin
        u = c-dstart; ad = uaddr(u)*UB + ((e%2)?BB:0);
        if (rd && !muted && !mute_all) begin
          oe_dq <= #(tCKD) 1; rwds_o <= #(tCKD) (e%2) ? {BB{1'b0}} : {BB{1'b1}};
          if (rg) dq_o <= #(tCKD) (e%2) ? rgr[7:0] : rgr[15:8];
          else if (ad+BB<=SIZE) dq_o <= #(tCKD) rdw(ad);
          else begin dq_o <= #(tCKD) {BB{8'hEE}}; n_oor=n_oor+1; end
        end else if (!rd) begin
          if (dq_ie !== {DQ{1'b1}}) n_undriven=n_undriven+1;
          if (rg) begin if (e%2) rgw[7:0]=dq_i[7:0]; else rgw[15:8]=dq_i[7:0]; end
          else if (ad+BB<=SIZE) begin for (i=0;i<BB;i=i+1) if (!rwds_i[i]) mem[ad+i]=dq_i[8*i +: 8]; end
          else n_oor=n_oor+1;
        end
        u = u+1;
      end
    end
    e=e+1;
  end
  function [DQ-1:0] rdw(input [31:0] a); integer q; begin for (q=0;q<BB;q=q+1) rdw[8*q +: 8]=mem[a+q]; end endfunction
endmodule

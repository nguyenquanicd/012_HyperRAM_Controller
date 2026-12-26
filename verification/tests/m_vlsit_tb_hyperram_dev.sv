// Testbench of m_vlsit_hyperram_controller with the independent device model
// verification/models/m_vlsit_hr_dev_model.sv. AXI and APB masters, a byte-accurate reference
// memory and pin monitors. The test is selected with +T=<name>; verification/env/run_dev_tests.py
// holds the list of tests, options and configurations. Every run ends with one line
// "RESULT <test> PASS|FAIL errors=<n>".
`timescale 1ns/1ps
module m_vlsit_tb_hyperram_dev;
  parameter integer DQ=8, AW=32, NCS=1, ASYNC=0, RDB=256, WRB=256;
  localparam integer SZ=1048576, SB=AW/8, REF=NCS*SZ;
  reg ck_c=0, ck_a=0, ck_p=0, rc=1, ra=1, rp=1;
  always #1.25 begin ck_c=~ck_c; if (ASYNC==0) ck_a=~ck_a; end
  always #1.7 if (ASYNC!=0) ck_a=~ck_a;
  always #5 ck_p=~ck_p;
  reg psel=0,pen=0,pwr=0; reg [15:0] pa=0; reg [31:0] pd=0; wire prdy,perr; wire [31:0] prd;
  reg [3:0] awid=0,arid=0; reg [31:0] awa=0,ara=0; reg [7:0] awl=0,arl=0; reg [2:0] aws=0,ars=0; reg [1:0] awb=0,arb=0; reg awv=0,arv=0; wire awr,arr;
  reg [AW-1:0] wd=0; reg [SB-1:0] ws=0; reg wl=0,wv=0; wire wr;
  wire [3:0] bid,rid; wire [1:0] brs,rrs; wire bv,rl,rv; reg br=1,rr=1; wire [AW-1:0] rda;
  reg pg=1; wire mrst; wire [NCS-1:0] cs_n; wire ck,ckn; wire [DQ-1:0] dqo,dqoe; wire [DQ/8-1:0] rwo,rwoe; wire irq,idle;
  wire [DQ-1:0] d_dq [0:NCS-1]; wire [DQ/8-1:0] d_rw [0:NCS-1]; wire [NCS-1:0] d_oq,d_or;
  wire [DQ-1:0] dqi; wire [DQ/8-1:0] rwi; wire cap;
  generate if (NCS==2) begin : g2
    assign dqi = d_oq[1]?d_dq[1]:d_oq[0]?d_dq[0]:0; assign rwi = d_or[1]?d_rw[1]:d_or[0]?d_rw[0]:0;
  end else begin : g1
    assign dqi = d_oq[0]?d_dq[0]:0; assign rwi = d_or[0]?d_rw[0]:0;
  end endgenerate
  reg scanm=0;
  reg rwq=0; always @(rwi[0]) rwq <= #1.25 rwi[0]; reg xcap=0; assign cap=rwq^xcap;
  m_vlsit_hyperram_controller #(.PARA_AXI_DATA_W(AW),.PARA_MEM_DQ_W(DQ),.PARA_MEM_SIZE_BYTES(SZ),.PARA_AXI_CLK_ASYNC(ASYNC),
    .PARA_NUM_CS(NCS),.PARA_RD_BUF_BYTES(RDB),.PARA_WR_BUF_BYTES(WRB)) dut (
    .i_clk_core(ck_c),.i_clk_axi(ck_a),.i_clk_apb(ck_p),.i_rst_n_core(rc),.i_rst_n_axi(ra),.i_rst_n_apb(rp),
    .i_apb_psel(psel),.i_apb_penable(pen),.i_apb_pwrite(pwr),.i_apb_paddr(pa),.i_apb_pwdata(pd),.i_apb_pstrb(4'hF),.i_apb_pprot(3'b0),
    .o_apb_pready(prdy),.o_apb_prdata(prd),.o_apb_pslverr(perr),
    .i_axi_awid(awid),.i_axi_awaddr(awa),.i_axi_awlen(awl),.i_axi_awsize(aws),.i_axi_awburst(awb),.i_axi_awvalid(awv),.o_axi_awready(awr),
    .i_axi_wdata(wd),.i_axi_wstrb(ws),.i_axi_wlast(wl),.i_axi_wvalid(wv),.o_axi_wready(wr),
    .o_axi_bid(bid),.o_axi_bresp(brs),.o_axi_bvalid(bv),.i_axi_bready(br),
    .i_axi_arid(arid),.i_axi_araddr(ara),.i_axi_arlen(arl),.i_axi_arsize(ars),.i_axi_arburst(arb),.i_axi_arvalid(arv),.o_axi_arready(arr),
    .o_axi_rid(rid),.o_axi_rdata(rda),.o_axi_rresp(rrs),.o_axi_rlast(rl),.o_axi_rvalid(rv),.i_axi_rready(rr),
    .i_mem_pwr_good(pg),.o_rst_n_mem(mrst),.o_hb_cs_n(cs_n),.o_clk_hb(ck),.o_clk_hb_n(ckn),.i_hb_dq(dqi),.o_hb_dq(dqo),.o_hb_dq_oe(dqoe),
    .i_hb_rwds(rwi),.o_hb_rwds(rwo),.o_hb_rwds_oe(rwoe),.i_clk_cap(cap),.o_hb_rwds_dly_sel(),.o_int_hyperram(irq),.o_idle(idle)
`ifndef HR_NO_SCAN_PORT   // set by run_dev_tests.py for RTL older than the port (BUG-029)
    ,.i_scan_mode(scanm)
`endif
    );
  genvar g; generate for (g=0; g<NCS; g=g+1) begin : dev
    m_vlsit_hr_dev_model #(.DQ(DQ),.SIZE(SZ),.ID0(DQ==16?16'h0E76:16'h0E86)) m (.rst_n(mrst),.cs_n(cs_n[g]),.ck(ck),.dq_i(dqo),.dq_ie(dqoe),.rwds_i(rwo),
      .dq_o(d_dq[g]),.rwds_o(d_rw[g]),.oe_dq(d_oq[g]),.oe_rwds(d_or[g]));
  end endgenerate
  // ---------------- monitors: pins and AXI responses
  reg [7:0] refm [0:REF-1];
  integer err=0, i, j, k, rcnt=0, bcnt=0, rlc=0, shown=0; reg [1:0] rrsp [0:65535], brsp [0:65535]; reg [AW-1:0] rdat [0:65535]; reg [3:0] rids[0:65535], bids[0:65535];
  integer cslow=0, csmax=0; real tck; integer div=2; integer b_early=0, idle_early=0; real t_dq, su_min, hd_min, t_ck; reg meas=0; integer rst_falls=0, rst_rises=0;
  integer fixedl=1, lat=7, blen=0, hyb=1, csm=160, css=1, tmo=512, tact=0, merge=1, arbm=0, post=0, dlyen=1;
  integer rdburst=0;
  // Pin checkers in CK periods of the programmed divider: CS# low limit, CS# high time and the time
  // from the end of the CA to the next CA (tRWR); one device per chip select, one CS# low at a time.
  integer cshigh [0:NCS-1]; integer n_csm=0, n_cshi=0, n_multi=0, n_trwr=0, q0, q1; reg [NCS-1:0] csq='1; integer nce=0; real t_ca3=-1.0e9, tr; integer last_cs=0; reg pinchk=0;
  integer pinadj=0; initial if ($value$plusargs("PINADJ=%d",pinadj)); // stricter limits by this many CK: shows that the checkers can fail
  always @(posedge ck_c) begin
    q1=0; for (q0=0;q0<NCS;q0=q0+1) begin
      if (cs_n[q0]===1'b0) begin q1=q1+1; if (csq[q0] && pinchk && cshigh[q0]<(2+pinadj)*div) n_cshi=n_cshi+1; cshigh[q0]=0; end else cshigh[q0]=cshigh[q0]+1; end
    if (q1>1) n_multi=n_multi+1; csq=cs_n; if (pinchk && cslow==(csm-pinadj)*div+1) n_csm=n_csm+1; end
  always @(cs_n) nce=0;
  always @(posedge ck) if (!(&cs_n)) begin nce=nce+1;
    if (nce==1) begin tr=$realtime-t_ca3; if (pinchk && last_cs==((cs_n[0]===1'b0) ? 0 : 1) && tr<(7+pinadj)*div*2.5-0.01) n_trwr=n_trwr+1; end
    if (nce==3) begin t_ca3=$realtime-div*1.25; last_cs=(cs_n[0]===1'b0) ? 0 : 1; end end
  always @(posedge ck_a) begin
    if (rv && rr) begin rdat[rcnt]=rda; rrsp[rcnt]=rrs; rids[rcnt]=rid; rcnt=rcnt+1; if (rl) rlc=rlc+1; end
    if (bv && br) begin brsp[bcnt]=brs; bids[bcnt]=bid; bcnt=bcnt+1; if (&cs_n!==1'b1) b_early=b_early+1; end
  end
  always @(posedge ck_c) if (&cs_n===1'b1) cslow=0; else begin cslow=cslow+1; if (cslow>csmax) csmax=cslow; end
  always @(posedge idle) if (rc && &cs_n!==1'b1) idle_early=idle_early+1;
  always @(negedge mrst) rst_falls=rst_falls+1;
  always @(posedge mrst) rst_rises=rst_rises+1;
  always @(dqo) begin t_dq=$realtime; if (meas && !(&cs_n) && (&dqoe) && ($realtime-t_ck)<hd_min) hd_min=$realtime-t_ck; end
  always @(ck) begin t_ck=$realtime; if (meas && !(&cs_n) && (&dqoe) && ($realtime-t_dq)<su_min) su_min=$realtime-t_dq; end
  // ---------------- tasks
  task fail(input [8*90:1] s); begin err=err+1; if (shown<6) $display("  ERR %0t %0s",$time,s); shown=shown+1; end endtask
  task aw32(input [15:0] a,input [31:0] d); begin @(posedge ck_p); #0.2 psel=1;pwr=1;pa=a;pd=d;pen=0; @(posedge ck_p); #0.2 pen=1; @(posedge ck_p); while(!prdy) @(posedge ck_p); #0.2 psel=0;pen=0; end endtask
  reg [31:0] v; reg [8*12:1] T;
  task ar32(input [15:0] a); begin @(posedge ck_p); #0.2 psel=1;pwr=0;pa=a;pen=0; @(posedge ck_p); #0.2 pen=1; @(posedge ck_p); while(!prdy) @(posedge ck_p); v=prd; #0.2 psel=0;pen=0; end endtask
  task cfg; integer d; begin
    for (d=0; d<NCS; d=d+1) begin
      aw32(16'h100+d*256, (blen<<15)|(hyb<<14)|(fixedl<<10)|(lat<<5)); aw32(16'h104+d*256,32'h00040004); aw32(16'h108+d*256,8); aw32(16'h10c+d*256,20);
      aw32(16'h110+d*256,(css<<16)|(7<<8)|2); aw32(16'h114+d*256,csm); aw32(16'h120+d*256,tmo);
    end
    aw32(16'h10,div|32'h100);
  end endtask
  function [31:0] cw(input en); cw = {25'd0,1'b0,tact[0],merge[0],arbm[1:0],post[0],en}; endfunction
  reg ok;
  task waitinit(input integer n); begin ok=0; for (k=0;k<n && !ok;k=k+1) begin ar32(4); if (v[1]) ok=1; end end endtask
  task start; begin aw32(0,0); repeat(400) @(posedge ck_c); cfg; aw32(0,cw(1)); waitinit(1500); if (!ok) begin fail("init_done never set"); if (T!="ftmo") begin $display("  start-up failed: CR0 in device=%h dpd_requests=%0d",dev[0].m.cr0,dev[0].m.n_dpd); $display("RESULT %0s FAIL errors=%0d",T,err); $finish; #1; end end end endtask
  task axi_ar(input [31:0] a,input integer l,input integer s,input integer b,input [3:0] id); integer to; begin
    @(posedge ck_a); #0.2 ara=a;arl=l;ars=s;arb=b;arid=id;arv=1; to=0; @(posedge ck_a); while(!arr && to<20000) begin to=to+1; @(posedge ck_a); end #0.2 arv=0; end endtask
  task axi_aw(input [31:0] a,input integer l,input integer s,input integer b,input [3:0] id); integer to; begin
    @(posedge ck_a); #0.2 awa=a;awl=l;aws=s;awb=b;awid=id;awv=1; to=0; @(posedge ck_a); while(!awr && to<20000) begin to=to+1; @(posedge ck_a); end #0.2 awv=0; end endtask
  function [31:0] baddr(input [31:0] a,input integer l,input integer s,input integer b,input integer n); reg [31:0] w,lo; begin
    if (b==2) begin w=(l+1)<<s; lo=a-(a%w); baddr=lo+((a-lo+(n<<s))%w); end else baddr=(n==0)?a:((a>>s)<<s)+(n<<s); end endfunction
  integer strbmode=0;
  task axi_w(input [31:0] a,input integer l,input integer s,input integer b); integer n,q,to; reg [31:0] x,x0; reg [SB-1:0] st; begin
    @(posedge ck_a); #0.2;
    for (n=0;n<=l;n=n+1) begin
      x=baddr(a,l,s,b,n); x0=(x>>s)<<s; st=0;
      for (q=0;q<SB;q=q+1) begin wd[8*q +: 8]=$urandom; if ((x-(x%SB)+q)>=x && (x-(x%SB)+q)<x0+(1<<s)) st[q]=(strbmode==0)||($urandom%4!=0); if (st[q]) refm[(x-(x%SB)+q)%REF]=wd[8*q +: 8]; end
      ws=st; wl=(n==l); wv=1; to=0; @(posedge ck_a); while(!wr && to<20000) begin to=to+1; @(posedge ck_a); end #0.2;
    end wv=0; wl=0; end endtask
  reg tout;
  task wrt(input [31:0] a,input integer l,input integer s,input integer b); integer b0,to; begin b0=bcnt; tout=0;
    fork axi_aw(a,l,s,b,1); axi_w(a,l,s,b); join
    to=0; while (bcnt==b0 && to<20000) begin to=to+1; @(posedge ck_a); end
    if (bcnt==b0) begin tout=1; fail("write response never came"); end else if (brsp[b0]!=0) fail("BRESP not OKAY"); end endtask
  integer bad;
  task chk(input integer r0,input [31:0] a,input integer l,input integer s,input integer b); integer n,q; reg [31:0] x,x0,y; begin bad=0;
    for (n=0;n<=l;n=n+1) begin x=baddr(a,l,s,b,n); x0=(x>>s)<<s;
      for (q=0;q<SB;q=q+1) begin y=x-(x%SB)+q; if (y>=x && y<x0+(1<<s) && rdat[r0+n][8*q +: 8]!==refm[y%REF]) bad=bad+1; end
      if (rrsp[r0+n]!=0) bad=bad+1; end end endtask
  task rdt(input [31:0] a,input integer l,input integer s,input integer b); integer r0,l0,to; begin r0=rcnt; l0=rlc; tout=0;
    axi_ar(a,l,s,b,2); to=0; while (rlc==l0 && to<20000) begin to=to+1; @(posedge ck_a); end
    if (rlc==l0) begin tout=1; bad=999; fail("read data never came"); end
    else begin chk(r0,a,l,s,b); if (bad!=0) begin err=err+1; if (shown<6) $display("  ERR %0t read addr=%0h len=%0d size=%0d burst=%0d: %0d bad bytes",$time,a,l,s,b,bad); shown=shown+1; end end end endtask
  localparam integer MS = (AW==64)?3:2;
  task fill(input [31:0] a,input integer n); integer q; begin for (q=0;q<n;q=q+64) wrt(a+q,(64/SB)-1,MS,1); end endtask
  integer x1,x2,x3,n0,n1,e0; real t0,t1; reg f;
  // ---------------- tests
  integer dsv10; integer nr=100, x0f=0, x0t=60; reg [31:0] adr; integer ln,sz;
  integer cs1rwr, cnt1=0;
`include "m_vlsit_tb_hyperram_dev_tests.svh"
endmodule

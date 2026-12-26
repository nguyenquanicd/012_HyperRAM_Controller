// Test sequences of m_vlsit_tb_hyperram_dev.sv, included inside that module.
  initial begin
    if (!$value$plusargs("T=%s",T)) T="basic";
    if ($value$plusargs("DIV=%d",div)); if ($value$plusargs("FIX=%d",fixedl)); if ($value$plusargs("CSM=%d",csm)); if ($value$plusargs("HYB=%d",hyb));
    if ($value$plusargs("BLEN=%d",blen)); if ($value$plusargs("CSS=%d",css)); if ($value$plusargs("LAT=%d",lat)); dsv10=50; if ($value$plusargs("NR=%d",nr)); if ($value$plusargs("POST=%d",post)); if ($value$plusargs("FROM=%d",x0f)); if ($value$plusargs("TO=%d",x0t)); if ($value$plusargs("DSV10=%d",dsv10));
    if ($value$plusargs("TMO=%d",tmo)); if ($value$plusargs("ARB=%d",arbm)); if ($value$plusargs("MERGE=%d",merge));
    for (i=0;i<REF;i=i+1) refm[i]=0; su_min=1000; hd_min=1000; t_dq=0; t_ck=0; #0.1 rc=0; ra=0; rp=0; #0.1;
    dev[0].m.tDSV=dsv10/10.0; if ($test$plusargs("NODPD")) dev[0].m.ignore_dpd=1; if ($value$plusargs("COL=%d",x1)) dev[0].m.collide_mode=x1;
    #20 rp=1; @(posedge ck_c); #0.1 rc=1; @(posedge ck_a); #0.1 ra=1; #100;
    if (T!="ftmo" && T!="resume" && T!="refen") begin start; $display("  start-up: CR0 in device=%h dpd_requests=%0d",dev[0].m.cr0,dev[0].m.n_dpd); ar32(16'h124); $display("  id0_act=%h (device ID0=%h)",v[15:0],DQ==16?16'h0E76:16'h0E86); if (v[15:0]!==(DQ==16?16'h0E76:16'h0E86)) fail("ID0 wrong"); end
    if (T=="basic") begin
      wrt(0,255/SB,MS,1); $display("  after a 256-byte write at 0: device bytes 80..83 = %h %h %h %h, reference %h %h %h %h",dev[0].m.mem[128],dev[0].m.mem[129],dev[0].m.mem[130],dev[0].m.mem[131],refm[128],refm[129],refm[130],refm[131]);
      n0=err; rdt(0,255/SB,MS,1); $display("  read at 0 (same start as the write): %0d bad bytes",bad); rdt(128,31/SB,MS,1); $display("  read at 0x80: %0d bad bytes",bad);
      wrt(4,0,2,1); rdt(4,0,2,1); wrt(8,7,2,1); rdt(0,63/SB,MS,1);
      wrt(SZ-1024,1023/SB>255?255:1023/SB,MS,1); rdt(SZ-1024,31/SB,MS,1); rdt(SZ-512,31/SB,MS,1); $display("  out-of-range device accesses=%0d",dev[0].m.n_oor);
    end
    if (T=="rand") begin
      fill(0,4096); strbmode=1;
      for (x3=0;x3<300;x3=x3+1) begin sz=$urandom%(MS+1); x2=$urandom%3; ln=(x2==2)?((2<<($urandom%4))-1):$urandom%40; adr=$urandom%3000; if (x2==2) adr=(adr>>sz)<<sz; else x2=1;
        if ($urandom%2) wrt(adr,ln,sz,x2); else rdt(adr,ln,sz,x2); if (tout) begin $display("  stopped at transfer %0d: addr=%0h len=%0d size=%0d burst=%0d never finished",x3,adr,ln,sz,x2); x3=300; end end
      $display("  300 random transfers; undriven write edges=%0d max CS# low=%0d CK",dev[0].m.n_undriven,(csmax+div-1)/div);
      if (dev[0].m.n_undriven!=0) fail("host did not drive DQ");
    end
    if (T=="wrap") begin   // every start offset of a matching WRAP, front-door written memory
      fill(0,1024); x3=(blen==0)?128:(blen==1)?64:(blen==2)?16:32; if ($value$plusargs("GRP=%d",x3)); e0=err; n0=0; n1=0; csmax=0; sz=MS; if (x3/SB>16) sz=MS; ln=x3/SB-1; if (ln>15) begin $display("SKIP group too large for this bus"); end
      else begin for (x1=0;x1<x3;x1=x1+SB) begin rdt(256+x1,ln,sz,2); if (bad!=0) n0=n0+1; if (tout) x1=x3; end
        for (x1=0;x1<x3 && !tout;x1=x1+SB) begin fill(256,128); wrt(256+x1,ln,sz,2); if (!tout) begin x2=err; rdt(256,63/SB,MS,1); rdt(256+64,63/SB,MS,1); if (err!=x2) n1=n1+1; end end end
      if (!tout && x3==16) for (x1=0;x1<16;x1=x1+1) begin rdt(256+x1,15,0,2); if (bad!=0) n0=n0+1; end
      $display("  group=%0d bytes t_csm=%0d hybrid0=%0d: bad wrap reads=%0d bad wrap writes=%0d max CS# low=%0d CK",x3,csm,hyb==0,n0,n1,(csmax+div-1)/div); if ((csmax+div-1)/div>csm) fail("CS# low longer than t_csm");
    end
    if (T=="oddwr") begin fill(0,1024); n0=0; e0=0; for (x1=1;x1<16;x1=x1+2) begin fill(256,128); wrt(256+x1,15,0,2); x2=err; rdt(256,63/SB,MS,1); e0=e0+bad; if (err!=x2) n0=n0+1; end
      $display("  16 x 1 byte WRAP writes at odd starts, hybrid0=%0d: wrong=%0d of 8, bad bytes in total=%0d",hyb==0,n0,e0); end
    if (T=="arbw") begin fill(0,4096); f=0; fork for (x1=0;x1<nr;x1=x1+1) axi_aw((x1%512)*32,7,2,1,1); for (x3=0;x3<nr;x3=x3+1) axi_w((x3%512)*32,7,2,1); begin wait(bcnt>70); j=bcnt; k=rlc; axi_ar(32'h8000,7,2,1,1); wait(rlc>k); n0=bcnt-j; end join
      $display("  one waiting read against a write stream: 32-byte writes answered before it=%0d of %0d",n0,nr); if (n0>24) fail("read starved"); end
    // A device command (read of ID0) during a stream of merging reads: it must start soon.
    if (T=="cmdmrg") begin fill(0,4096); n1=dev[0].m.n_rrd;
      fork
        for (x1=0;x1<nr;x1=x1+1) axi_ar((x1%128)*32,7,2,1,1);
        begin wait(rlc>5); aw32(16'h18,0); aw32(16'h14,1); j=rlc; while (dev[0].m.n_rrd==n1 && rlc<nr) @(posedge ck_c); n0=rlc-j; end
      join
      repeat(4000) @(posedge ck_c); ar32(16'h20); $display("  device command in a read stream: %0d of %0d reads answered before it, done=%0d err=%0d rdata=%h",n0,nr,v[16],v[17],v[15:0]);
      if (n0>16) fail("device command starved"); if (!v[16] || v[17]) fail("device command not completed"); if (v[15:0]!==(DQ==16?16'h0E76:16'h0E86)) fail("wrong ID0"); if (rlc<nr) fail("reads lost"); end
    if (T=="wrwrap") begin wrt(256,15,MS,2); $display("  128-byte WRAP write finished=%0d",!tout); end
    if (T=="csmin") begin csmax=0; wrt(0,63/SB,MS,1); rdt(0,63/SB,MS,1); ar32(4); $display("  t_csm=%0d cfg_valid=%0d max CS# low=%0d CK",csm,v[3],(csmax+div-1)/div); if ((csmax+div-1)/div>csm) fail("CS# low longer than t_csm"); end
    if (T=="stop") begin fill(0,512); x1=rlc; for (i=0;i<4;i=i+1) axi_ar(i*128,31,2,1,i);
      if ($test$plusargs("NOCMD")); else aw32(16'h14,1); aw32(0,cw(0)); repeat(20000) @(posedge ck_c); ar32(4);
      $display("  50 us after en=0: responses %0d of 4, hr_sts=%h",rlc-x1,v); if (rlc-x1!=4) fail("accepted reads not finished"); if (v[1]) fail("controller did not stop");
      ar32(16'h14); $display("  hr_cmd.go=%0d",v[0]); aw32(16'h14,0); repeat(4000) @(posedge ck_c); $display("  after software clears go: responses %0d of 4",rlc-x1); end
    if (T=="abort") begin   // rejected read swept over the clock of the timeout
      n0=0; n1=0; fill(0,1024);
      for (x1=x0f;x1<x0t;x1=x1+1) begin
        start; dev[0].m.mute_all=1; x2=rlc; axi_ar(0,7,2,1,1);
        repeat(x1+2*tmo+20) @(posedge ck_c); axi_ar(32'h4000_0000,0,2,1,3); repeat(3000) @(posedge ck_c); dev[0].m.mute_all=0;
        aw32(0,cw(1)|32'h40); repeat(400) @(posedge ck_c); shown=100; x3=err; rdt(32'h40,7,2,1); shown=shown>100?100:shown;
        if (tout) begin n0=n0+1; if (n0==1) begin $display("  first hang at offset %0d clocks",x1); // four reads refill the queue slot
            j=rcnt; k=rlc; for (i=0;i<3;i=i+1) axi_ar(32'h80+i*32,7,2,1,4+i); repeat(4000) @(posedge ck_c); $display("  with 4 reads outstanding: %0d of 4 answered",rlc-k);
            if (rcnt>j) begin chk(j,32'h40,7,2,1); $display("  data returned for the first read: %0d bad bytes",bad); end end
          aw32(0,0); rc=0; ra=0; repeat(20) @(posedge ck_c); #0.1 rc=1; ra=1; repeat(20) @(posedge ck_c); end
        else if (bad!=0) n1=n1+1; err=x3; end
      $display("  offsets %0d..%0d: hang after recovery=%0d wrong data=%0d",x0f,x0t-1,n0,n1); if (n0+n1!=0) begin shown=0; fail("read path lost after an abort"); end end
    if (T=="ftmo") begin tact=1; dev[0].m.mute_reads=1; start; end
    if (T=="ftmo") begin ar32(4); $display("  tmo_act=1, first ID0 read ignored: RESET# pulses=%0d hr_sts=%h (hold=%0d init_done=%0d)",rst_rises,v,v[14],v[1]); if (v[14]) fail("entered HOLD on the first timeout"); end
    if (T=="resume") begin dev[0].m.mute_reads=1; cfg; aw32(0,cw(1)); waitinit(300); ar32(4); $display("  after ID0 timeout: hold=%0d init_done=%0d",v[14],v[1]);
      aw32(16'h18,0); aw32(16'h14,1); repeat(600) @(posedge ck_c); ar32(16'h20); $display("  device command in HOLD: done=%0d err=%0d",v[16],v[17]); if (v[17]||!v[16]) fail("device command refused in HOLD");
      dev[0].m.n_rwr=dev[0].m.n_rwr; aw32(0,cw(1)|32'h40); repeat(2000) @(posedge ck_c); ar32(4); cs1rwr=devrwr1(0); $display("  after resume: init_done=%0d, register writes seen by device 1=%0d",v[1],cs1rwr); if (v[1] && cs1rwr==0) fail("init_done=1 but device 1 never configured"); end
    if (T=="refen") begin i=csm; csm=0; cfg; csm=i; aw32(0,cw(1)); ar32(16'h24); $display("  enable with t_csm=0: cfg_err=%0d",v[1]); x1=rst_rises; aw32(16'h114,csm); repeat(1500) @(posedge ck_c); ar32(4);
      $display("  t_csm corrected, en not written again: RESET# releases=%0d init_busy=%0d init_done=%0d",rst_rises-x1,v[0],v[1]); if (v[1]||rst_rises!=x1) fail("start-up ran without a new enable"); end
    if (T=="latersv") begin fill(0,1024); n0=0; dev[0].m.mute_reads=0; for (x1=0;x1<60;x1=x1+1) begin adr=($urandom%30)*32; if (x1%2) begin wrt(adr,7,2,1); end rdt(adr,7,2,1); if (bad!=0) n0=n0+1; end
      $display("  tDSV=%0d.%0d ns t_css=%0d: bad reads=%0d of 60, collisions injected=%0d of %0d transactions",dsv10/10,dsv10%10,css,n0,dev[0].m.n_col,dev[0].m.n_trans); end
    if (T=="idle") begin b_early=0; idle_early=0; for (x1=0;x1<10;x1=x1+1) begin wrt(x1*64,63/SB,MS,1); repeat(30*div) @(posedge ck_c); end x2=b_early; x3=idle_early;
      aw32(16'h18,32'h801); aw32(16'h1c,32'hFF81); aw32(16'h14,3); repeat(100*div) @(posedge ck_c); $display("  ck_div=%0d: B while CS# low=%0d of 10, o_idle while CS# low after memory writes=%0d, after a register write=%0d",div,x2,x3,idle_early-x3); if (x2!=0||idle_early!=0) fail("completion reported while CS# is low"); end
    if (T=="idasync") begin fill(0,256); repeat(200) @(posedge ck_c); x1=rlc; axi_ar(0,7,2,1,1); $display("  read accepted at the AXI port, o_idle=%0d",idle); if (idle) begin fail("o_idle=1 with an accepted read"); rc=0; ra=0; repeat(20) @(posedge ck_c); #0.1 rc=1; ra=1; start; repeat(4000) @(posedge ck_c); $display("  core and AXI reset applied on o_idle=1: read responses=%0d of 1",rlc-x1); end end
    if (T=="ckctr") begin meas=1; for (x1=0;x1<8;x1=x1+1) wrt(x1*64,63/SB,MS,1); meas=0; $display("  ck_div=%0d (half period %0.2f ns): DQ setup before CK=%0.2f ns, hold after CK=%0.2f ns",div,div*1.25,su_min,hd_min); if (su_min<hd_min-0.01||hd_min<su_min-0.01) fail("CK edge not centred in the data"); end
    if (T=="errcnt") begin fork axi_ar(32'h4000_0000,0,2,1,1); begin axi_aw(32'h4000_0000,0,2,1,1); end axi_w(0,0,2,1); join repeat(200) @(posedge ck_c); ar32(16'h34); $display("  AR and AW rejected in one clock: decerr_cnt=%0d",v[15:0]); if (v[15:0]!=2) fail("two rejects counted wrong"); end
    if (T=="perf") begin ln=256; if ($value$plusargs("BYTES=%d",ln)); x3=0;
      for (x2=($test$plusargs("RDONLY")?1:0);x2<2;x2=x2+1) begin x1=0; n0=rlc; n1=bcnt; j=rcnt; i=dev[0].m.n_mrd+dev[0].m.n_mwr; f=0;
        fork
          for (x1=0;x1<100;x1=x1+1) if (x2==0) axi_aw(x1*ln,ln/SB-1,MS,1,1); else axi_ar(x1*ln,ln/SB-1,MS,1,1);
          if (x2==0) for (x3=0;x3<100;x3=x3+1) axi_w(x3*ln,ln/SB-1,MS,1);
          begin wait((x2==0)?(bcnt>=n1+10):(rlc>=n0+10)); t0=$realtime; wait((x2==0)?(bcnt>=n1+90):(rlc>=n0+90)); t1=$realtime; f=1; end
          begin : wdog integer q; for (q=0;q<400000 && !f;q=q+1) @(posedge ck_c); if (!f) fail("performance run hangs"); end
        join
        wait((x2==0)?(bcnt==n1+100):(rlc==n0+100)); if (x2==1) begin n1=0; for (x1=0;x1<100;x1=x1+1) begin chk(j+x1*(ln/SB),x1*ln,ln/SB-1,MS,1); n1=n1+bad; end if (n1!=0) fail("wrong data"); end
        $display("  PERF %0s %0d bytes x100 fixed=%0d t_csm=%0d buf=%0d: efficiency %0.1f percent, %0.1f CK per request, %0d transactions",x2==0?"write":"read ",ln,fixedl,csm,RDB,100.0*80*ln/(DQ/4)*(2.5*div)/(t1-t0),(t1-t0)/80/(2.5*div),dev[0].m.n_mrd+dev[0].m.n_mwr-i); end end
    if (T=="arb") begin fill(0,4096); f=0; n1=0; fork begin for (x1=0;x1<nr;x1=x1+1) axi_ar((x1%512)*32,7,2,1,1); end begin wait(rlc>5); j=rlc; k=bcnt; fork axi_aw(32'h8000,7,2,1,1); axi_w(32'h8000,7,2,1); join wait(bcnt>k); n0=rlc-j; end join
      $display("  read priority, one waiting write: 32-byte reads answered before it=%0d",n0); if (n0>12) fail("more than 8 segments (plus 4 already queued) passed"); end
    $display("RESULT %0s %0s errors=%0d",T,err==0?"PASS":"FAIL",err); $finish;
  end
  function integer devrwr1(input integer d); devrwr1 = NCS==2 ? cnt1 : -1; endfunction
  generate if (NCS==2) begin : c1 always @(dev[1].m.n_rwr) cnt1=dev[1].m.n_rwr; end endgenerate
  initial begin #40_000_000 $display("RESULT %0s TIMEOUT",T); $finish; end

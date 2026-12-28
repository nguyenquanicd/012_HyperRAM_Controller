// Test sequences of m_vlsit_tb_hyperram_dev.sv, included inside that module.
  initial begin
    if (!$value$plusargs("T=%s",T)) T="basic";
    if ($value$plusargs("DIV=%d",div)); if ($value$plusargs("FIX=%d",fixedl)); if ($value$plusargs("CSM=%d",csm)); if ($value$plusargs("HYB=%d",hyb));
    if ($value$plusargs("BLEN=%d",blen)); if ($value$plusargs("CSS=%d",css)); if ($value$plusargs("LAT=%d",lat)); dsv10=50; if ($value$plusargs("NR=%d",nr)); if ($value$plusargs("POST=%d",post)); if ($value$plusargs("FROM=%d",x0f)); if ($value$plusargs("TO=%d",x0t)); if ($value$plusargs("DSV10=%d",dsv10));
    if ($value$plusargs("TMO=%d",tmo)); if ($value$plusargs("ARB=%d",arbm)); if ($value$plusargs("MERGE=%d",merge));
    for (i=0;i<REF;i=i+1) refm[i]=0; su_min=1000; hd_min=1000; t_dq=0; t_ck=0; #0.1 rc=0; ra=0; rp=0; #0.1;
    dev[0].m.tDSV=dsv10/10.0; if ($test$plusargs("NODPD")) dev[0].m.ignore_dpd=1; if ($value$plusargs("COL=%d",x1)) dev[0].m.collide_mode=x1;
    #20 rp=1; @(posedge ck_c); #0.1 rc=1; @(posedge ck_a); #0.1 ra=1; #100;
    if (T!="ftmo" && T!="resume" && T!="refen" && T!="csbad" && T!="stopen") begin pinchk=1; start; $display("  start-up: CR0 in device=%h dpd_requests=%0d",dev[0].m.cr0,dev[0].m.n_dpd); ar32(16'h124); $display("  id0_act=%h (device ID0=%h)",v[15:0],DQ==16?16'h0E76:16'h0E86); if (v[15:0]!==(DQ==16?16'h0E76:16'h0E86)) fail("ID0 wrong"); end
    if (T=="basic") begin
      wrt(0,255/SB,MS,1); $display("  after a 256-byte write at 0: device bytes 80..83 = %h %h %h %h, reference %h %h %h %h",dev[0].m.mem[128],dev[0].m.mem[129],dev[0].m.mem[130],dev[0].m.mem[131],refm[128],refm[129],refm[130],refm[131]);
      n0=err; rdt(0,255/SB,MS,1); $display("  read at 0 (same start as the write): %0d bad bytes",bad); rdt(128,31/SB,MS,1); $display("  read at 0x80: %0d bad bytes",bad);
      wrt(4,0,2,1); rdt(4,0,2,1); wrt(8,7,2,1); rdt(0,63/SB,MS,1);
      wrt(SZ-1024,1023/SB>255?255:1023/SB,MS,1); rdt(SZ-1024,31/SB,MS,1); rdt(SZ-512,31/SB,MS,1); $display("  out-of-range device accesses=%0d",dev[0].m.n_oor);
    end
    // Scan bypass of the capture clock inverter: which edge of i_clk_cap writes the ring, then a normal read.
    if (T=="scan") begin fill(0,256); rdt(0,63/SB,MS,1); repeat(200) @(posedge ck_c); x2=0; x3=0;
      for (i=0;i<2;i=i+1) begin
        scanm=(i==0); #20;
        for (x1=0;x1<8;x1=x1+1) begin
          n0=dut.u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin; #10 xcap=1; #1 n1=dut.u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin;
          if (n1!=((i==0)?(n0+1)%8:n0)) x2=x2+1;
          #10 xcap=0; #1 if (dut.u_vlsit_hyperbus_phy.u_vlsit_cap_ring.reg_wbin!=(n0+1)%8) x3=x3+1; end end
      $display("  scan mode, then function mode, 8 pulses each: wrong after the rising edge=%0d, after the falling edge=%0d",x2,x3);
      if (x2+x3!=0) fail("capture clock edge wrong"); rdt(0,63/SB,MS,1); end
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
      $display("  t_csm corrected, en not written again: RESET# releases=%0d init_busy=%0d init_done=%0d",rst_rises-x1,v[0],v[1]); if (v[1]||rst_rises!=x1) fail("start-up ran without a new enable"); aw32(0,cw(0)); aw32(0,cw(1)); waitinit(1500); $display("  en written 0 and 1: init_done=%0d",ok); if (!ok) fail("new enable did not start"); end
    // Enable written while the controller still stops: legal fields start after the stop, illegal fields raise cfg_err.
    if (T=="stopen") begin pinchk=1; start; fill(0,512); for (i=0;i<4;i=i+1) axi_ar(i*128,31,2,1,i); x1=rst_rises; aw32(0,cw(0)); aw32(0,cw(1)); waitinit(3000); repeat(3000) @(posedge ck_c); ar32(4); $display("  en 0 then 1 during a stop: new start-ups=%0d init_done=%0d",rst_rises-x1,v[1]); if (rst_rises!=x1+1||!v[1]) fail("enable during a stop was lost");
      fill(0,512); for (i=0;i<4;i=i+1) axi_ar(i*128,31,2,1,i); aw32(16'h24,32'h7ff); x1=rst_rises; i=csm; aw32(0,cw(0)); aw32(16'h114,900); aw32(0,cw(1)); repeat(4000) @(posedge ck_c); ar32(16'h24); $display("  illegal t_csm written during a stop: cfg_err=%0d",v[1]); if (!v[1]) fail("refused enable not reported"); aw32(16'h114,i); repeat(3000) @(posedge ck_c); ar32(4); if (v[1]||rst_rises!=x1) fail("start-up ran without a new enable"); end
    // t_csm below the shortest transaction is refused.
    if (T=="csbad") begin cfg; aw32(16'h24,32'h7ff); aw32(0,cw(1)); repeat(3000) @(posedge ck_c); ar32(16'h24); x1=v[1]; ar32(4); $display("  t_csm=%0d t_css=%0d init_lat=%0d: cfg_valid=%0d cfg_err=%0d init_done=%0d",csm,css,lat,v[3],x1,v[1]); if (v[3]||!x1||v[1]) fail("t_csm shorter than one data unit accepted"); end
    if (T=="latersv") begin fill(0,1024); n0=0; dev[0].m.mute_reads=0; for (x1=0;x1<60;x1=x1+1) begin adr=($urandom%30)*32; if (x1%2) begin wrt(adr,7,2,1); end rdt(adr,7,2,1); if (bad!=0) n0=n0+1; end
      $display("  tDSV=%0d.%0d ns t_css=%0d: bad reads=%0d of 60, collisions injected=%0d of %0d transactions",dsv10/10,dsv10%10,css,n0,dev[0].m.n_col,dev[0].m.n_trans); end
    if (T=="idle") begin b_early=0; idle_early=0; for (x1=0;x1<10;x1=x1+1) begin wrt(x1*64,63/SB,MS,1); repeat(30*div) @(posedge ck_c); end x2=b_early; x3=idle_early;
      aw32(16'h18,32'h801); aw32(16'h1c,32'hFF81); aw32(16'h14,3); repeat(100*div) @(posedge ck_c); $display("  ck_div=%0d: B while CS# low=%0d of 10, o_idle while CS# low after memory writes=%0d, after a register write=%0d",div,x2,x3,idle_early-x3); if (x2!=0||idle_early!=0) fail("completion reported while CS# is low"); end
    // One read across the AXI clock crossing, held by the manager: o_idle must stay 0 from the synchronizer delay after the
    // acceptance until the last R beat is taken, also while the data wait in the bridge.
    if (T=="idasync") begin fill(0,256); repeat(200) @(posedge ck_c); x3=idle; x1=rlc; n0=0; rr=0; axi_ar(0,0,2,1,1); repeat(2) @(posedge ck_a); repeat(4) @(posedge ck_c); for (x2=0;x2<1000;x2=x2+1) begin @(posedge ck_c); #0.1 if (idle) n0=n0+1; end
      rr=1; repeat(60) @(posedge ck_c); $display("  o_idle before=%0d; clocks with o_idle=1 while the read is open=%0d of 1000; after the last beat: responses=%0d o_idle=%0d",x3,n0,rlc-x1,idle); if (n0!=0) fail("o_idle=1 with an accepted read"); if (!x3||!idle||rlc!=x1+1) fail("o_idle does not come back"); end
    if (T=="ckctr") begin meas=1; for (x1=0;x1<8;x1=x1+1) wrt(x1*64,63/SB,MS,1); meas=0; $display("  ck_div=%0d (half period %0.2f ns): DQ setup before CK=%0.2f ns, hold after CK=%0.2f ns",div,div*1.25,su_min,hd_min); if (su_min<hd_min-0.01||hd_min<su_min-0.01) fail("CK edge not centred in the data"); end
    // A manager that does not take B: a fifth write must wait (BUG-031). Then a write stream with a slow manager.
    if (T=="fifthwr") begin br=0; f=0; n0=bcnt; n1=0;
      fork
        begin for (x1=0;x1<6;x1=x1+1) begin axi_aw(x1*32,7,2,1,x1); if (!f) n1=n1+1; end end
        for (x3=0;x3<6;x3=x3+1) axi_w(x3*32,7,2,1);
        begin repeat(6000) @(posedge ck_c); ar32(4); $display("  BREADY=0: writes accepted=%0d, hr_sts=%h, wr_out=%0d",n1,v,v[12:10]); if (n1!=4) fail("more or fewer than four writes accepted"); if (v[12:10]!=4) fail("wr_out is not 4"); f=1; br=1; end
      join
      repeat(3000) @(posedge ck_c); if (bcnt!=n0+6) fail("write responses lost"); for (x1=0;x1<6;x1=x1+1) if (bids[n0+x1]!=x1 || brsp[n0+x1]!=0) fail("B out of order or not OKAY");
      ar32(4); if (v[12:10]!=0) fail("wr_out does not come back to 0"); rdt(0,47,2,1); n0=bcnt; f=0;
      fork
        begin for (x1=0;x1<nr;x1=x1+1) axi_aw(1024+x1*32,7,2,1,x1); end
        for (x3=0;x3<nr;x3=x3+1) axi_w(1024+x3*32,7,2,1);
        begin while (!f) begin @(posedge ck_a); #0.2 br=($urandom%64==0); if (bcnt==n0+nr) f=1; end br=1; end
      join
      for (x1=0;x1<nr;x1=x1+1) begin if (bids[n0+x1]!=x1%16) fail("B out of order in the stream"); rdt(1024+x1*32,7,2,1); end
      $display("  slow manager: %0d of %0d writes answered",bcnt-n0,nr); end
    // FIXED burst: every beat uses the same address, so only that beat decides about DECERR (BUG-032).
    if (T=="fixend") begin axi_ar(REF-4,3,2,0,1); repeat(200) @(posedge ck_c); x1=rrsp[rcnt-1]; axi_ar(REF,3,2,0,1); repeat(200) @(posedge ck_c); x2=rrsp[rcnt-1];
      fork axi_aw(REF-4,3,2,0,1); axi_w(REF-4,3,2,0); join repeat(200) @(posedge ck_c); n0=brsp[bcnt-1]; fork axi_aw(REF,3,2,0,1); axi_w(REF,3,2,0); join repeat(200) @(posedge ck_c); n1=brsp[bcnt-1];
      $display("  FIXED burst in the last word: RRESP=%0d BRESP=%0d (expected 2 2); behind the end: RRESP=%0d BRESP=%0d (expected 3 3)",x1,n0,x2,n1); if (x1!=2||n0!=2||x2!=3||n1!=3) fail("wrong response of a FIXED burst"); end
    if (T=="errcnt") begin fork axi_ar(32'h4000_0000,0,2,1,1); begin axi_aw(32'h4000_0000,0,2,1,1); end axi_w(0,0,2,1); join repeat(200) @(posedge ck_c); ar32(16'h34); $display("  AR and AW rejected in one clock: decerr_cnt=%0d",v[15:0]); if (v[15:0]!=2) fail("two rejects counted wrong"); end
    // Other work under way: an APB transfer and a requested device command.
    if (T=="idapb") begin repeat(200) @(posedge ck_c); x1=idle; fork ar32(4); begin repeat(6) @(posedge ck_p); x2=idle; end join x3=v[2]; repeat(20) @(posedge ck_c); $display("  o_idle before=%0d, during an APB transfer=%0d, after=%0d; hr_sts.idle=%0d",x1,x2,idle,x3); if (!x1||x2||!idle||!x3) fail("o_idle does not follow the APB transfer");
      n0=0; f=0; fork begin aw32(16'h18,0); aw32(16'h14,1); repeat(600) @(posedge ck_c); f=1; end while (!f) begin @(posedge ck_c); #0.1 if (idle && dut.w_hr_cmd_go) n0=n0+1; end join $display("  clocks with o_idle=1 and hr_cmd.go=1: %0d",n0); if (n0!=0) fail("o_idle ignores a requested command"); end
    // Extra RWDS strobes in the read data phase overrun the capture ring.
    if (T=="capovr") begin fill(0,256); aw32(16'h24,32'h7ff); aw32(16'h28,32'h200); rdt(0,31,2,1); ar32(16'h24); x1=v; fork axi_ar(0,31,2,1,1); begin wait(!(&cs_n)); wait(rwoe==0 && nce>14); #20; for (k=0;k<14;k=k+1) #0.15 xcap=~xcap; end join repeat(3000) @(posedge ck_c); ar32(16'h24); $display("  hr_irq_raw after a clean read=%h, after 7 extra strobes=%h, interrupt=%0d",x1[15:0],v[15:0],irq); if (x1[9]) fail("overrun reported on a clean read"); if (!v[9]||!irq) fail("overrun not reported"); end
    // A posted write answered with OKAY and dropped by a timeout of an earlier read.
    if (T=="wrlost") begin fill(0,512); aw32(0,cw(1)|32'h2); wrt(32'h200,7,2,1); repeat(200) @(posedge ck_c); aw32(16'h24,32'h7ff); dev[0].m.mute_all=1; x2=bcnt; axi_ar(0,7,2,1,1); wrt(32'h400,7,2,1); $display("  posted write answered: BRESP=%0d",brsp[x2]); repeat(4000) @(posedge ck_c); dev[0].m.mute_all=0; ar32(16'h24); $display("  hr_irq_raw after the timeout=%h (tmo=%0d wr_lost=%0d)",v[15:0],v[8],v[10]); if (!v[8]) fail("no timeout"); if (!v[10]) fail("lost posted write not reported"); end
    if (T=="perf") begin x0f=0; if ($value$plusargs("MIN=%d",x0f)); nr=100; if ($value$plusargs("NQ=%d",nr)); ln=256; if ($value$plusargs("BYTES=%d",ln)); x3=0;
      for (x2=($test$plusargs("RDONLY")?1:0);x2<2;x2=x2+1) begin x1=0; n0=rlc; n1=bcnt; j=rcnt; i=dev[0].m.n_mrd+dev[0].m.n_mwr; f=0;
        fork
          for (x1=0;x1<nr;x1=x1+1) if (x2==0) axi_aw(x1*ln,ln/SB-1,MS,1,1); else axi_ar(x1*ln,ln/SB-1,MS,1,1);
          if (x2==0) for (x3=0;x3<nr;x3=x3+1) axi_w(x3*ln,ln/SB-1,MS,1);
          begin wait((x2==0)?(bcnt>=n1+nr/10):(rlc>=n0+nr/10)); t0=$realtime; wait((x2==0)?(bcnt>=n1+nr-nr/10):(rlc>=n0+nr-nr/10)); t1=$realtime; f=1; end
          begin : wdog integer q; for (q=0;q<400000 && !f;q=q+1) @(posedge ck_c); if (!f) fail("performance run hangs"); end
        join
        wait((x2==0)?(bcnt==n1+nr):(rlc==n0+nr)); if (x2==1) begin n1=0; for (x1=0;x1<nr;x1=x1+1) begin chk(j+x1*(ln/SB),x1*ln,ln/SB-1,MS,1); n1=n1+bad; end if (n1!=0) fail("wrong data"); end
        $display("  PERF %0s %0d bytes x%0d fixed=%0d t_csm=%0d buf=%0d: efficiency %0.1f percent, %0.1f CK per request, %0d transactions",x2==0?"write":"read ",ln,nr,fixedl,csm,RDB,100.0*(nr-2*(nr/10))*ln/(DQ/4)*(2.5*div)/(t1-t0),(t1-t0)/(nr-2*(nr/10))/(2.5*div),dev[0].m.n_mrd+dev[0].m.n_mwr-i); if (100.0*(nr-2*(nr/10))*ln/(DQ/4)*(2.5*div)/(t1-t0) < x0f) fail("efficiency below the target"); end end
    // Time from the AR handshake to the first R beat of a 32-byte read with an idle controller (REQ-PERF-002), 40 phases.
    if (T=="arlat") begin fill(0,256); x3=0; for (i=0;i<40;i=i+1) begin repeat(100+i) @(posedge ck_c); j=rcnt; axi_ar((i%8)*32,31/SB,MS,1,1); t0=$realtime; while (rcnt==j) @(posedge ck_a); t1=$realtime; if ((t1-t0)*10>x3) x3=(t1-t0)*10; repeat(60) @(posedge ck_c); end
      $display("  AR handshake to first R beat, largest of 40: %0d.%0d ns",x3/10,x3%10); if (x3>1000) fail("read latency above 100 ns"); end
    if (T=="arb") begin fill(0,4096); f=0; n1=0; fork begin for (x1=0;x1<nr;x1=x1+1) axi_ar((x1%512)*32,7,2,1,1); end begin wait(rlc>5); j=rlc; k=bcnt; fork axi_aw(32'h8000,7,2,1,1); axi_w(32'h8000,7,2,1); join wait(bcnt>k); n0=rlc-j; end join
      $display("  read priority, one waiting write: 32-byte reads answered before it=%0d",n0); if (n0>12) fail("more than 8 segments (plus 4 already queued) passed"); end
    if (n_csm+n_cshi+n_multi+n_trwr!=0) begin $display("  pin checks: t_csm=%0d t_cshi=%0d t_rwr=%0d two CS# low=%0d",n_csm,n_cshi,n_trwr,n_multi); fail("pin timing"); end
    $display("RESULT %0s %0s errors=%0d",T,err==0?"PASS":"FAIL",err); $finish;
  end
  function integer devrwr1(input integer d); devrwr1 = NCS==2 ? cnt1 : -1; endfunction
  generate if (NCS==2) begin : c1 always @(dev[1].m.n_rwr) cnt1=dev[1].m.n_rwr; end endgenerate
  initial begin #40_000_000 $display("RESULT %0s TIMEOUT",T); $finish; end

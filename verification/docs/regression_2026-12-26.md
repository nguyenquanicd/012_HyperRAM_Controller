# Regression result, 2026-12-26

RTL: commit `3a50c42` with the scan bypass of BUG-029. Command: `make verify` (Icarus Verilog). Result: **72 runs, 72 passed, 0 failed**; parameter check: 20 elaborations, all as expected.

The column "Before" gives the result on older RTL: commit `7b32743` for BUG-008 and later (BUG-014, 017 and 020 excepted), commit `3a50c42` for BUG-029, and commit `8e1f9db` for the other bugs and for the regression rows. A dash means that this row was not run on the older RTL in this session.

| Bug | Configuration | Test | Before | Now | Measured |
|---|---|---|---|---|---|
| BUG-001 | x16 | `basic +NODPD` | FAIL | PASS | out-of-range device accesses=0 |
| BUG-001 | x16 | `rand` | FAIL | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| BUG-001 | x16w64b64 | `rand` | FAIL | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| BUG-001 | x16cs2 | `rand` | FAIL | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| BUG-002 | x16 | `basic` | FAIL | PASS | out-of-range device accesses=0 |
| BUG-020 | x16 | `wrap +BLEN=3` | FAIL | PASS | group=32 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-020 | x16 | `wrap +BLEN=2` | - | PASS | group=16 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-020 | x16 | `wrap +BLEN=2 +GRP=32` | FAIL | PASS | group=32 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-006 | x8w64b64 | `wrap +BLEN=0` | FAIL | PASS | group=128 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=82 CK |
| BUG-006 | x8w64b64 | `wrwrap +BLEN=0` | FAIL | PASS | 128-byte WRAP write finished=1 |
| BUG-014 | x8 | `oddwr +BLEN=2 +HYB=0` | FAIL | PASS | 16 x 1 byte WRAP writes at odd starts, hybrid0=1: wrong=0 of 8, bad bytes in total=0 |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=50` | FAIL | PASS | group=64 bytes t_csm=50 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=49 CK |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=50 +HYB=0` | FAIL | PASS | group=64 bytes t_csm=50 hybrid0=1: bad wrap reads=0 bad wrap writes=0 max CS# low=49 CK |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=30` | FAIL | PASS | group=64 bytes t_csm=30 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=29 CK |
| BUG-003 | x8w64 | `wrap +BLEN=0 +CSM=60` | FAIL | PASS | group=128 bytes t_csm=60 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=59 CK |
| BUG-003 | x16 | `wrap +BLEN=3 +GRP=64 +CSM=30` | FAIL | PASS | group=64 bytes t_csm=30 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=29 CK |
| BUG-003 | x8 | `wrap +BLEN=1` | PASS | PASS | group=64 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=50 CK |
| BUG-007 | x8 | `latersv +FIX=0 +COL=1 +DSV10=120 +CSS=1` | FAIL | PASS | tDSV=12.0 ns t_css=1: bad reads=0 of 60, collisions injected=109 of 109 transactions |
| BUG-007 | x8 | `latersv +FIX=0 +COL=1 +DSV10=170 +CSS=2` | FAIL | PASS | tDSV=17.0 ns t_css=2: bad reads=0 of 60, collisions injected=109 of 109 transactions |
| BUG-007 | x8 | `latersv +FIX=0 +COL=2 +DSV10=50 +CSS=1` | PASS | PASS | tDSV=5.0 ns t_css=1: bad reads=0 of 60, collisions injected=54 of 109 transactions |
| BUG-007 | x8 | `rand +LAT=3 +FIX=0 +COL=2` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=88 CK |
| BUG-004 | x8 | `stop +MERGE=0` | FAIL | PASS | after software clears go: responses 4 of 4 |
| BUG-004 | x8 | `stop` | PASS | PASS | after software clears go: responses 4 of 4 |
| BUG-004 | x8 | `stop +MERGE=0 +NOCMD` | PASS | PASS | after software clears go: responses 4 of 4 |
| BUG-005 | x8 | `abort +TMO=32 +FROM=18 +TO=22` | FAIL | PASS | offsets 18..21: hang after recovery=0 wrong data=0 |
| BUG-005 | x8 | `abort +TMO=32 +FROM=22 +TO=27` | PASS | PASS | offsets 22..26: hang after recovery=0 wrong data=0 |
| BUG-017 | x8 | `arb +ARB=0` | FAIL | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arb +ARB=1` | FAIL | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arb +ARB=2` | FAIL | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arbw +ARB=0 +NR=300` | PASS | PASS | one waiting read against a write stream: 32-byte writes answered before it=1 of 300 |
| BUG-017 | x8 | `cmdmrg +NR=300` | PASS | PASS | device command in a read stream: 0 of 300 reads answered before it, done=1 err=0 rdata=0e86 |
| BUG-008 | x8 | `ftmo` | FAIL | PASS | tmo_act=1, first ID0 read ignored: RESET# pulses=2 hr_sts=0000006e (hold=0 init_done=1) |
| BUG-009 | x8 | `refen` | FAIL | PASS | en written 0 and 1: init_done=1 |
| BUG-009 | x8 | `stopen` | FAIL | PASS | illegal t_csm written during a stop: cfg_err=1 |
| BUG-010 | x8cs2 | `resume` | FAIL | PASS | after resume: init_done=1, register writes seen by device 1=2 |
| BUG-011 | x8async | `idasync` | FAIL | PASS | o_idle before=1; clocks with o_idle=1 while the read is open=0 of 1000; after the last beat: responses=1 o_idle=1 |
| BUG-011 | x8 | `idapb` | FAIL | PASS | clocks with o_idle=1 and hr_cmd.go=1: 0 |
| BUG-012 | x8 | `idle` | FAIL | PASS | ck_div=2: B while CS# low=0 of 10, o_idle while CS# low after memory writes=0, after a register write=0 |
| BUG-012 | x8 | `idle +DIV=8` | FAIL | PASS | ck_div=8: B while CS# low=0 of 10, o_idle while CS# low after memory writes=0, after a register write=0 |
| BUG-013 | x8 | `csbad +CSM=19` | FAIL | PASS | t_csm=19 t_css=1 init_lat=7: cfg_valid=0 cfg_err=1 init_done=0 |
| BUG-013 | x8 | `csbad +CSM=17 +LAT=5 +CSS=3` | FAIL | PASS | t_csm=17 t_css=3 init_lat=5: cfg_valid=0 cfg_err=1 init_done=0 |
| BUG-013 | x8 | `csmin +CSM=20` | PASS | PASS | t_csm=20 cfg_valid=1 max CS# low=19 CK |
| BUG-013 | x16 | `csmin +CSM=20` | PASS | PASS | t_csm=20 cfg_valid=1 max CS# low=19 CK |
| BUG-015 | x8 | `perf +BYTES=32 +FIX=0 +MIN=50` | PASS | PASS | PERF read  32 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.9 percent, 17.6 CK per request, 11 transactions |
| BUG-015 | x8 | `perf +BYTES=64 +FIX=0 +MIN=65` | PASS | PASS | PERF read  64 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.4 percent, 35.4 CK per request, 22 transactions |
| BUG-015 | x8 | `perf +BYTES=256 +FIX=0 +MIN=90` | FAIL | PASS | PERF read  256 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.3 percent, 141.8 CK per request, 87 transactions |
| BUG-015 | x8 | `perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90` | FAIL | PASS | PERF read  1024 bytes x40 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 567.5 CK per request, 139 transactions |
| BUG-015 | x8w64 | `perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90` | FAIL | PASS | PERF read  1024 bytes x40 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 567.5 CK per request, 139 transactions |
| BUG-015 | x16 | `perf +BYTES=1024 +NQ=160 +FIX=0 +MIN=90` | FAIL | PASS | PERF read  1024 bytes x160 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 283.8 CK per request, 277 transactions |
| BUG-016 | x8 | `errcnt` | FAIL | PASS | AR and AW rejected in one clock: decerr_cnt=2 |
| BUG-018 | x8 | `ckctr +DIV=2` | PASS | PASS | ck_div=2 (half period 2.50 ns): DQ setup before CK=1.25 ns, hold after CK=1.25 ns |
| BUG-018 | x8 | `ckctr +DIV=4` | FAIL | PASS | ck_div=4 (half period 5.00 ns): DQ setup before CK=2.50 ns, hold after CK=2.50 ns |
| BUG-018 | x8 | `ckctr +DIV=6` | FAIL | PASS | ck_div=6 (half period 7.50 ns): DQ setup before CK=3.75 ns, hold after CK=3.75 ns |
| BUG-018 | x8 | `ckctr +DIV=8` | FAIL | PASS | ck_div=8 (half period 10.00 ns): DQ setup before CK=5.00 ns, hold after CK=5.00 ns |
| BUG-018 | x8 | `rand +DIV=6` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| BUG-019 | x8 | `capovr` | FAIL | PASS | hr_irq_raw after a clean read=0000, after 7 extra strobes=0200, interrupt=1 |
| BUG-026 | x8 | `wrlost` | FAIL | PASS | hr_irq_raw after the timeout=0500 (tmo=1 wr_lost=1) |
| REGRESSION | x8 | `arlat +FIX=0` | PASS | PASS | AR handshake to first R beat, largest of 40: 99.8 ns |
| REGRESSION | x8 | `rand +POST=1` | - | PASS | 300 random transfers; undriven write edges=0 max CS# low=145 CK |
| REGRESSION | x16w64 | `rand` | - | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8 | `rand +CSM=800 +FIX=0` | - | PASS | 300 random transfers; undriven write edges=0 max CS# low=89 CK |
| REGRESSION | x8 | `basic` | PASS | PASS | out-of-range device accesses=0 |
| REGRESSION | x8 | `rand` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8w64 | `rand` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=159 CK |
| REGRESSION | x8 | `rand +FIX=0 +COL=2` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8w64b64 | `rand` | NO RESULT | PASS | 300 random transfers; undriven write edges=0 max CS# low=159 CK |
| BUG-029 | x8 | `scan` | FAIL | PASS | scan mode, then function mode, 8 pulses each: wrong after the rising edge=0, after the falling edge=0 |
| BUG-029 | x16 | `scan` | FAIL | PASS | scan mode, then function mode, 8 pulses each: wrong after the rising edge=0, after the falling edge=0 |
| REGRESSION | x8cs2 | `rand` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8async | `rand` | PASS | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x16 | `rand +FIX=0 +COL=2` | FAIL | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| REGRESSION | x16 | `rand +BLEN=2 +CSM=40` | FAIL | PASS | 300 random transfers; undriven write edges=0 max CS# low=39 CK |

## Pin checkers

The checkers for `t_csm`, `t_cshi`, `t_rwr` and one CS# at a time run in every test above. To show that they can fail, `rand +CSM=60 +PINADJ=8` tightens the limits by 8 CK: the test then fails with 108, 285 and 2 reported events. Without the option it passes.

## Coverage

`make cov`, four configurations (x8; x16; x8 with AXI 64 and asynchronous clock; x16 with AXI 64 and two chip selects), no error. Merged: line 93.9 percent (1951 of 2077), toggle 73.2 percent (41891 of 57192). Branch coverage was not collected. `i_scan_mode` is 0 in this bench. No coverage target is approved, and the open points were not analysed one by one.

## Not done

No formal run, no vendor device model, no gate-level simulation, no timing analysis. The test IDs without a complete test are listed in [README.md](README.md).

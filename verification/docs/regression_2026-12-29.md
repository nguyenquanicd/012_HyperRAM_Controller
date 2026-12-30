# Regression result, 2026-12-29

RTL: commit `31e6428` with the corrections of BUG-031 and BUG-032 in `rtl/m_vlsit_axi4_frontend.sv`. Command: `make verify` (Icarus Verilog). Result: **77 runs, 77 passed, 0 failed**; parameter check: 20 elaborations, all as expected.

The 72 runs of [2026-12-26](regression_2026-12-26.md) were repeated. The new runs fail on the RTL of commit `31e6428` and pass now:

| Bug | Configuration | Test | Before | Now | Measured |
|---|---|---|---|---|---|
| BUG-031 | x8 | `fifthwr +NR=40` | FAIL | PASS | slow manager: 40 of 40 writes answered |
| BUG-031 | x8 | `fifthwr +NR=40 +POST=1` | FAIL | PASS | slow manager: 40 of 40 writes answered |
| BUG-031 | x16w64 | `fifthwr +NR=40` | FAIL | PASS | slow manager: 40 of 40 writes answered |
| BUG-032 | x8 | `fixend` | FAIL | PASS | FIXED burst in the last word: RRESP=2 BRESP=2 (expected 2 2); behind the end: RRESP=3 BRESP=3 (expected 3 3) |
| BUG-032 | x16cs2 | `fixend` | FAIL | PASS | FIXED burst in the last word: RRESP=2 BRESP=2 (expected 2 2); behind the end: RRESP=3 BRESP=3 (expected 3 3) |

- `fifthwr` keeps BREADY LOW and offers six writes: four are accepted and `hr_sts.wr_out` is 4 (before: five). Then 40 writes run with a slow manager, and all data are read back.
- `fixend` sends FIXED bursts in the last word of the aperture (SLVERR) and behind it (DECERR).

All other runs:

| Bug | Configuration | Test | Now | Measured |
|---|---|---|---|---|
| BUG-001 | x16 | `basic +NODPD` | PASS | out-of-range device accesses=0 |
| BUG-001 | x16 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| BUG-001 | x16w64b64 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| BUG-001 | x16cs2 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| BUG-002 | x16 | `basic` | PASS | out-of-range device accesses=0 |
| BUG-020 | x16 | `wrap +BLEN=3` | PASS | group=32 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-020 | x16 | `wrap +BLEN=2` | PASS | group=16 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-020 | x16 | `wrap +BLEN=2 +GRP=32` | PASS | group=32 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=34 CK |
| BUG-006 | x8w64b64 | `wrap +BLEN=0` | PASS | group=128 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=82 CK |
| BUG-006 | x8w64b64 | `wrwrap +BLEN=0` | PASS | 128-byte WRAP write finished=1 |
| BUG-014 | x8 | `oddwr +BLEN=2 +HYB=0` | PASS | 16 x 1 byte WRAP writes at odd starts, hybrid0=1: wrong=0 of 8, bad bytes in total=0 |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=50` | PASS | group=64 bytes t_csm=50 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=49 CK |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=50 +HYB=0` | PASS | group=64 bytes t_csm=50 hybrid0=1: bad wrap reads=0 bad wrap writes=0 max CS# low=49 CK |
| BUG-003 | x8 | `wrap +BLEN=1 +CSM=30` | PASS | group=64 bytes t_csm=30 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=29 CK |
| BUG-003 | x8w64 | `wrap +BLEN=0 +CSM=60` | PASS | group=128 bytes t_csm=60 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=59 CK |
| BUG-003 | x16 | `wrap +BLEN=3 +GRP=64 +CSM=30` | PASS | group=64 bytes t_csm=30 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=29 CK |
| BUG-003 | x8 | `wrap +BLEN=1` | PASS | group=64 bytes t_csm=160 hybrid0=0: bad wrap reads=0 bad wrap writes=0 max CS# low=50 CK |
| BUG-007 | x8 | `latersv +FIX=0 +COL=1 +DSV10=120 +CSS=1` | PASS | tDSV=12.0 ns t_css=1: bad reads=0 of 60, collisions injected=109 of 109 transactions |
| BUG-007 | x8 | `latersv +FIX=0 +COL=1 +DSV10=170 +CSS=2` | PASS | tDSV=17.0 ns t_css=2: bad reads=0 of 60, collisions injected=109 of 109 transactions |
| BUG-007 | x8 | `latersv +FIX=0 +COL=2 +DSV10=50 +CSS=1` | PASS | tDSV=5.0 ns t_css=1: bad reads=0 of 60, collisions injected=54 of 109 transactions |
| BUG-007 | x8 | `rand +LAT=3 +FIX=0 +COL=2` | PASS | 300 random transfers; undriven write edges=0 max CS# low=88 CK |
| BUG-004 | x8 | `stop +MERGE=0` | PASS | after software clears go: responses 4 of 4 |
| BUG-004 | x8 | `stop` | PASS | after software clears go: responses 4 of 4 |
| BUG-004 | x8 | `stop +MERGE=0 +NOCMD` | PASS | after software clears go: responses 4 of 4 |
| BUG-005 | x8 | `abort +TMO=32 +FROM=18 +TO=22` | PASS | offsets 18..21: hang after recovery=0 wrong data=0 |
| BUG-005 | x8 | `abort +TMO=32 +FROM=22 +TO=27` | PASS | offsets 22..26: hang after recovery=0 wrong data=0 |
| BUG-017 | x8 | `arb +ARB=0` | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arb +ARB=1` | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arb +ARB=2` | PASS | read priority, one waiting write: 32-byte reads answered before it=2 |
| BUG-017 | x8 | `arbw +ARB=0 +NR=300` | PASS | one waiting read against a write stream: 32-byte writes answered before it=1 of 300 |
| BUG-017 | x8 | `cmdmrg +NR=300` | PASS | device command in a read stream: 0 of 300 reads answered before it, done=1 err=0 rdata=0e86 |
| BUG-008 | x8 | `ftmo` | PASS | tmo_act=1, first ID0 read ignored: RESET# pulses=2 hr_sts=0000006e (hold=0 init_done=1) |
| BUG-009 | x8 | `refen` | PASS | en written 0 and 1: init_done=1 |
| BUG-009 | x8 | `stopen` | PASS | illegal t_csm written during a stop: cfg_err=1 |
| BUG-010 | x8cs2 | `resume` | PASS | after resume: init_done=1, register writes seen by device 1=2 |
| BUG-011 | x8async | `idasync` | PASS | o_idle before=1; clocks with o_idle=1 while the read is open=0 of 1000; after the last beat: responses=1 o_idle=1 |
| BUG-011 | x8 | `idapb` | PASS | clocks with o_idle=1 and hr_cmd.go=1: 0 |
| BUG-012 | x8 | `idle` | PASS | ck_div=2: B while CS# low=0 of 10, o_idle while CS# low after memory writes=0, after a register write=0 |
| BUG-012 | x8 | `idle +DIV=8` | PASS | ck_div=8: B while CS# low=0 of 10, o_idle while CS# low after memory writes=0, after a register write=0 |
| BUG-013 | x8 | `csbad +CSM=19` | PASS | t_csm=19 t_css=1 init_lat=7: cfg_valid=0 cfg_err=1 init_done=0 |
| BUG-013 | x8 | `csbad +CSM=17 +LAT=5 +CSS=3` | PASS | t_csm=17 t_css=3 init_lat=5: cfg_valid=0 cfg_err=1 init_done=0 |
| BUG-013 | x8 | `csmin +CSM=20` | PASS | t_csm=20 cfg_valid=1 max CS# low=19 CK |
| BUG-013 | x16 | `csmin +CSM=20` | PASS | t_csm=20 cfg_valid=1 max CS# low=19 CK |
| BUG-015 | x8 | `perf +BYTES=32 +FIX=0 +MIN=50` | PASS | PERF read  32 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.9 percent, 17.6 CK per request, 11 transactions |
| BUG-015 | x8 | `perf +BYTES=64 +FIX=0 +MIN=65` | PASS | PERF read  64 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.4 percent, 35.4 CK per request, 22 transactions |
| BUG-015 | x8 | `perf +BYTES=256 +FIX=0 +MIN=90` | PASS | PERF read  256 bytes x100 fixed=0 t_csm=160 buf=256: efficiency 90.3 percent, 141.8 CK per request, 87 transactions |
| BUG-015 | x8 | `perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90` | PASS | PERF read  1024 bytes x40 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 567.5 CK per request, 139 transactions |
| BUG-015 | x8w64 | `perf +BYTES=1024 +NQ=40 +FIX=0 +MIN=90` | PASS | PERF read  1024 bytes x40 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 567.5 CK per request, 139 transactions |
| BUG-015 | x16 | `perf +BYTES=1024 +NQ=160 +FIX=0 +MIN=90` | PASS | PERF read  1024 bytes x160 fixed=0 t_csm=160 buf=256: efficiency 90.2 percent, 283.8 CK per request, 277 transactions |
| BUG-016 | x8 | `errcnt` | PASS | AR and AW rejected in one clock: decerr_cnt=2 |
| BUG-018 | x8 | `ckctr +DIV=2` | PASS | ck_div=2 (half period 2.50 ns): DQ setup before CK=1.25 ns, hold after CK=1.25 ns |
| BUG-018 | x8 | `ckctr +DIV=4` | PASS | ck_div=4 (half period 5.00 ns): DQ setup before CK=2.50 ns, hold after CK=2.50 ns |
| BUG-018 | x8 | `ckctr +DIV=6` | PASS | ck_div=6 (half period 7.50 ns): DQ setup before CK=3.75 ns, hold after CK=3.75 ns |
| BUG-018 | x8 | `ckctr +DIV=8` | PASS | ck_div=8 (half period 10.00 ns): DQ setup before CK=5.00 ns, hold after CK=5.00 ns |
| BUG-018 | x8 | `rand +DIV=6` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| BUG-019 | x8 | `capovr` | PASS | hr_irq_raw after a clean read=0000, after 7 extra strobes=0200, interrupt=1 |
| BUG-026 | x8 | `wrlost` | PASS | hr_irq_raw after the timeout=0500 (tmo=1 wr_lost=1) |
| REGRESSION | x8 | `arlat +FIX=0` | PASS | AR handshake to first R beat, largest of 40: 99.8 ns |
| REGRESSION | x8 | `rand +POST=1` | PASS | 300 random transfers; undriven write edges=0 max CS# low=145 CK |
| REGRESSION | x16w64 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8 | `rand +CSM=800 +FIX=0` | PASS | 300 random transfers; undriven write edges=0 max CS# low=89 CK |
| REGRESSION | x8 | `basic` | PASS | out-of-range device accesses=0 |
| REGRESSION | x8 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8w64 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=159 CK |
| REGRESSION | x8 | `rand +FIX=0 +COL=2` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8w64b64 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=159 CK |
| BUG-029 | x8 | `scan` | PASS | scan mode, then function mode, 8 pulses each: wrong after the rising edge=0, after the falling edge=0 |
| BUG-029 | x16 | `scan` | PASS | scan mode, then function mode, 8 pulses each: wrong after the rising edge=0, after the falling edge=0 |
| REGRESSION | x8cs2 | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x8async | `rand` | PASS | 300 random transfers; undriven write edges=0 max CS# low=96 CK |
| REGRESSION | x16 | `rand +FIX=0 +COL=2` | PASS | 300 random transfers; undriven write edges=0 max CS# low=57 CK |
| REGRESSION | x16 | `rand +BLEN=2 +CSM=40` | PASS | 300 random transfers; undriven write edges=0 max CS# low=39 CK |

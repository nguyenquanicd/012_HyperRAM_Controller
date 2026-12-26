| Area | Weight | Score | Justification |
|---|---:|---:|---|
| application_fit | 1.0 | 3 | x8 targets fit; both x16 targets are unusable (PB-01, PB-02) |
| features | 1.0 | 3 | All listed features exist in RTL, but the x16 width does not work and automatic recovery fails on the first start-up (PB-08) |
| functions | 1.5 | 2 | Several High defects in wrap splitting, stop and abort (PB-03, PB-04, PB-05) |
| interfaces | 1.5 | 1 | Two Critical x16 defects, the wrong x16 wrap group and the missing x16 contract (PB-01, PB-02, PB-20, F-002) |
| clock_reset_cdc | 1.5 | 2 | Structure is sound by reading; RWDS sample point and o_idle are defective and no CDC or RDC run exists |
| parameters | 1.0 | 2 | No parameter check (F-005) and a legal buffer size that hangs (PB-06) |
| data_representation | 0.5 | 4 | x8 byte order is correct; one corner case in hybrid wrap (PB-14) |
| asic_feasibility | 1.5 | 2 | No latch in four elaborated configurations and lint without errors, but no timing or library synthesis (F-004) |
| sdc_timing | 1.5 | 1 | No executable SDC and no timing report (F-004) |
| area_power | 1.0 | 1 | No area or power result exists; only a proxy gate count (F-011) |
| performance | 1.5 | 2 | Long sequential requests miss the hard target (PB-15) and a merged stream starves the other direction (PB-17) |
| software_ease | 1.0 | 4 | Clear CSR map; enable and resume behaviour can surprise software (PB-09, PB-10) |
| dft | 1.0 | 1 | Open by the specification; the strobe clock has no test path (F-011) |
| security_ras | 1.0 | 3 | Timeout detection exists; a lost posted write is silent and no safety level is set |
| verification_quality | 1.5 | 1 | No reproducible result and models that copy the design (F-001, F-003, F-013) |
| documentation | 0.5 | 4 | Detailed and traceable, with several contradictions (F-006) |
| integration_effort | 1.0 | 4 | Ports match exactly; the file list is incomplete (F-010) |
| market_position | 1.0 | 3 | Not assessed against an external source; neutral score |
| **Weighted** | **20.5** | **2.17** | **Verdict: Not ready** |

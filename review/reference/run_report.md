# Run report - implementation review of HyperRAM_Controller, 2026-12-26

- Baseline: commit `c3f7be7`. RTL, specification and verification sources were not changed.
- Specification inventory: 44 requirements, 21 open items. The script reports 24 requirements without a test, but the specification has a TEST row for each; this is a limit of the script.
- RTL inventory: 21 modules, 793 ports.
- Static cross-check: `vlsit_crosscheck.py` picked the wrong top and gave no valid result. A separate comparison of the 60 top-level ports found no mismatch.
- Structural check: 30 reports. The two High reports are false positives (exclusive generate branches). The others are flops without reset on data paths, external reset release and divisions by constants.
- Artefact scan: no lint, CDC, RDC, SDC, synthesis or simulation report existed in the repository, so no artefact could be dated or marked stale.
- Verdict: 2.17 is below 2.5, so the schema gives Not ready. `vlsit_scorecard.py` prints Conditional, because it tests for a Blocker before the score; the table in `scorecard.md` was corrected by hand to the schema rule.
- Gate: FAIL as expected, because Critical items are open. See `gate_metrics.json`.
- Approved test plan: all 8 steps were run on 2026-12-26. The results are in section 5 of `../vlsit_impl_2026-12-26.md`; model, testbench and logs are in `C:/AIUsage/sessions/2026-12-26_hyperram-review`.

## Not assessed

- No CDC, RDC or STA tool was run. The Yosys mapping has no cell library, and its optimization step was stopped at the time limit.
- The device model has ideal pads and no timing checks for tCSHI, tRWR or tCSM; only the length of CS# low was measured. No vendor model was used for comparison.
- PB-20 and the x16 results behind PB-01 were obtained on a scratch copy of the RTL. x16 variable latency, the write stream against a waiting read, and the abort sweep beyond offset 31 were not run.
- The CSR workbook (.xlsx) and most of the generated register file were not read; CSR_GENERATED.md was read in full. The two files were not compared.
- The smoke testbench, the coverage report script and the documents under verification/docs were not read in full.
- Pad, board and process timing are not available, so PB-07, PB-18 and F-009 use datasheet and clock numbers only.
- The market position was not compared with an external source.
- The library modules of 000_Common, 001_AsyncGrayFIFO and 003_AsyncAXI4Bridge are outside this review.

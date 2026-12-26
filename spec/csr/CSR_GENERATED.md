# Generated CSR block

Do not edit these files by hand (rule R-073). Change the workbook and run `vlsit_csr_generate.py generate` again (R-074).

| Item | Value |
|---|---|
| Generator | APB-CSR-Generator, `CSR_Generation.py` |
| Generator commit | d71c729 (the later commit a5ec92e lets a hardware clear win over a software write of an `rwi` field, which contradicts section 11.3 of the specification) |
| Workbook | spec/HyperRAM_Controller_CSR_Specification.xlsx |
| Workbook SHA-256 | 939d61e4249083be9c66de99da3a3bf81ac141c63a1dc518d04d0adfa1c9fdd2 |
| Sheet | ASYNC_CSR |
| Module | m_vlsit_csr_regfile |
| Synchronizer module | m_vlsit_csr_sync (the generator calls it m_csr_sync; renamed for the m_vlsit_ prefix) |
| Generator version | 3.6 |
| PARA_ASYNCHRONOUS default | 1 (register clock i_clk_reg) |
| Registers | 40 |
| Generated | 2026-12-26T15:31:35 |
| Ports | 179 (checked against the workbook) |

| File | SHA-256 |
|---|---|
| m_vlsit_csr_regfile.sv | c896ea183ff196b2f4e075c3a59717414c972c551c863376f8bc249e0253dd0b |
| m_vlsit_csr_sync.sv | 2d824cc2b1c0beb5c01a294beaabbc936c925e87df5978d6104a1e6d4329cc77 |

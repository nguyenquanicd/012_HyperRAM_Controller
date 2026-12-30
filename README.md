# HyperRAM Controller

## IP overview and status

HyperBus/HyperRAM controller with AXI4 access, configuration registers, and verification collateral.

**Status (2026-12-30):** the 30 bugs of the implementation review are fixed; the first formal run found two more RTL bugs (BUG-031, BUG-032), which are corrected; area in um2 and power wait for a cell library (TBD-007). Results: `bug_report/`, 77 of 77 device-model runs pass (`verification/docs/regression_2026-12-29.md`). Formal verification is not complete: 26 of 56 checks are proven, none fail and 30 have no conclusive result (`verification/formal/hyperram_formal_report.md`). There is no timing, power or sign-off CDC result and no hardware test. The IP has one test-mode input, `i_scan_mode` (tie it LOW without scan), and no safety target.

## Standard directory structure

~~~text
<IP>/
├── README.md             Overall IP description and current status
├── LICENSE               Usage terms and retained upstream notices
├── spec/
│   ├── README.md          Index of key specifications, registers, and figures
│   └── spec/figures/           Block diagrams, waveforms, and specification figures
├── rtl/                   Active synthesizable RTL; the sole filelist is filelist.f
├── lint/                  Lint setup and retained lint evidence
├── cdc/                   Clock-domain-crossing analysis and reports
├── rdc/                   Reset-domain-crossing analysis and reports
├── sdc/                   Timing constraints and timing collateral
├── syn/                   Synthesis setup and evidence
├── research/              Source research and external references
├── verification/          Exactly five direct categories
│   ├── docs/              Flat folder for plans, reports, and documentation
│   ├── tests/             Reusable testcase sources and generators
│   ├── models/            Independent reference models
│   ├── env/               Testbench, BFMs, scripts, and configuration
│   └── sim/               Isolated runs and preserved run archives
├── review/
│   ├── reference/         Supporting review evidence
│   └── *.md               One Markdown report per review step
└── archive/               Historical source snapshots and inactive collateral
~~~

000_Common is a shared-library exception and does not use this per-IP layout. Existing self-contained simulation workspaces remain atomic under verification/sim/ where moving their internal files would invalidate recorded run inputs or relative-path assumptions. formal/ is used when a standalone formal environment can be separated safely; otherwise formal collateral remains inside that self-contained verification package.

## Tổng quan IP và trạng thái

HyperBus/HyperRAM controller with AXI4 access, configuration registers, and verification collateral.

**Trạng thái (2026-12-30):** 30 bug của bản review implementation đã được sửa; lần chạy formal đầu tiên tìm thêm hai bug RTL (BUG-031, BUG-032) và đã được sửa; diện tích um2 và công suất chờ thư viện cell (TBD-007). Kết quả: `bug_report/`, 77/77 lượt chạy với model thiết bị đạt (`verification/docs/regression_2026-12-29.md`). Formal chưa hoàn tất: 26 trong 56 kiểm tra đã được chứng minh, không có kiểm tra nào lỗi và 30 kiểm tra chưa có kết luận (`verification/formal/hyperram_formal_report.md`). Chưa có kết quả timing, power hay CDC sign-off và chưa thử trên phần cứng. IP có một ngõ vào test mode, `i_scan_mode` (nối LOW nếu không dùng scan), và không có mục tiêu safety.

## Cấu trúc thư mục chuẩn

~~~text
<IP>/
├── README.md             Mô tả IP và trạng thái có bằng chứng
├── LICENSE               Điều khoản sử dụng và thông báo nguồn
├── spec/
│   ├── README.md          Chỉ mục đặc tả, thanh ghi và hình vẽ chính
│   └── spec/figures/           Sơ đồ khối, waveform và hình của đặc tả
├── rtl/                   RTL tổng hợp được; filelist duy nhất là filelist.f
├── lint/                  Cấu hình lint và bằng chứng lint
├── cdc/                   Phân tích và báo cáo crossing clock domain
├── rdc/                   Phân tích và báo cáo crossing reset domain
├── sdc/                   Ràng buộc và tài liệu timing
├── syn/                   Cấu hình và bằng chứng synthesis
├── research/              Nghiên cứu nguồn và tài liệu tham khảo
├── verification/          Đúng năm loại thư mục trực tiếp
│   ├── docs/              Thư mục phẳng chứa plan, report và tài liệu
│   ├── tests/             Testcase và script sinh testcase
│   ├── models/            Reference model độc lập
│   ├── env/               Testbench, BFM, script và cấu hình
│   └── sim/               Run mô phỏng và archive được giữ lại
├── review/
│   ├── reference/         Bằng chứng hỗ trợ review
│   └── *.md               Mỗi bước review có một report Markdown
└── archive/               Snapshot RTL cũ và tài liệu không còn hoạt động
~~~


## Scope

This folder contains the design specification and research for one structural AXI4-to-HyperRAM controller top. The top has six functional RTL child modules (APB4 interface, CSR register file, AXI4 clock crossing, AXI4 frontend, HyperBus controller, and HyperBus PHY) plus the interrupt glue `m_vlsit_hyperram_irq`, the parameter check `m_vlsit_hyperram_param_chk`, the capture clock inverter with scan bypass `m_vlsit_clk_inv_scan` and two library tie cells. APB4 connects directly to the generated CSR register file, which implements the APB/core CDC handshake internally.

- One clock `CLK-CORE`, at twice the CK frequency (400 MHz for a 200 MHz CK), drives AXI4, the control logic and the PHY; CK is derived from it without a PLL, and a SoC delay line positions the read capture. The AXI4 clock is the same as `CLK-CORE` or asynchronous to it, selected by `PARA_AXI_CLK_ASYNC` (the clock and reset inputs `i_clk_axi` and `i_rst_n_axi` always exist). APB4 uses a separate asynchronous `CLK-APB` domain.
- DQ/RWDS cross the RTL top as separate input, output, and active-high output-enable ports; the SoC pad wrapper connects physical bidirectional pads.
- Reset values are safe for all five target OPNs, and software programs the device fields (there is no hardware preset, DEC-048) before it sets enable for a 200 MHz CK. Enable runs the RESET#-low wait, the startup waits, the CR0 and CR1 writes and an ID0 read before AXI requests are accepted.
- One elaboration-time parameter selects HyperBus x8 or Extended-I/O x16. AXI data width is 32 or 64 bits. The default is CFG-X8-32.
- The approved AXI profile uses 32-bit byte addresses, 4-bit IDs, INCR/WRAP bursts, partial writes with WSTRB, and up to four outstanding reads and writes. USER, QOS, REGION, and exclusive transactions are excluded.
- APB4 can reset independently when the bus is idle and no APB/core CSR handshake is pending. A core reset resets HyperRAM and invalidates its data; `o_idle` reports a fully drained, pin-idle controller.
- Every device timing is a CSR field counted in CK periods, per chip select (one or two), programmed by software. Fixed and variable latency, posted writes, request merging, and a software command port for the device registers are supported.
- Five device OPNs are approved as initial qualification targets, at up to 200 MHz. This is not a completed qualification claim.

## Files

| Path | Purpose |
|---|---|
| `HyperRAM_Controller_Design_Specification.md` | VLSIT design contract and open decisions in Section 20. |
| `HyperRAM_Controller_CSR_Specification.xlsx` | VLSIT CSR workbook. The `ASYNC_CSR` sheet contains the 40-register map with the prefix `hr_` (2026-10-31) for configuration, status, device commands, diagnostics, interrupts and one timing group per chip select; it is pending designer approval. Unmapped addresses return APB `PSLVERR` through the decode of the APB interface module. |
| `rtl/` | Synthesizable RTL; `rtl/filelist.f` names every file, library cells included. The register file is generated by APB-CSR-Generator v3.6. |
| `sdc/`, `syn/`, `lint/` | Block-level SDC; trial synthesis with CDC/RDC structure lists; lint and rule-check result with the reason for each remaining warning. |
| `research/hyperram_protocol_and_product_research.md` | Protocol scope, target devices, and reference-source audit. |
| `research/repair_pdf_md_pages.py` | Rebuilds selected converted document pages from their PDF text layer. |
| `research/reference/md_doc/` | Locally converted standards and selected-device datasheets. Redistribution restrictions are recorded and enforced by `.gitignore`. |
| `verification/` | Independent x8 and x16 device model, directed and random tests, parameter check and coverage bench. `make verify` runs the tests; `verification/docs/README.md` maps them to the test plan and names what is missing. |
| `spec/figures/block_diagram/` | Editable six-module block diagram and rendered SVG/PNG. |
| `spec/figures/waveforms/` | Nineteen WaveDrom figures (`.svg`), offline viewers (`.html`), and editable sources (`.json`); the plan was confirmed on 2026-10-28 and extended on 2026-10-31. Timing is illustrative where noted. |

## Status

The specification is version 0.8 (2026-12-29), extended up to DEC-072; the decisions DEC-058 to DEC-066 came with the bug fixes and were approved by the designer on 2026-12-27. Lint: 61 to 65 warnings by configuration, no new ones, each explained in `lint/lint_2026-12-26.md`. Rule check: 9 errors, all for the `$error` of the parameter check, which are on purpose (DEC-066). With variable latency the performance targets are met with a small margin: 90.2 percent or more for sequential requests and at most 99.8 ns read latency; fixed latency, the reset default, reaches 86 percent at `t_csm` = 160. Open: delay-line characteristics (ASM-010), technology data (TBD-007), and the approval of the register map.

On 2026-12-26 ten RTL bugs were fixed (BUG-001 to BUG-007, BUG-014, BUG-017 and BUG-020 in `bug_report/`): x16 address and register format, wrapped bursts, RWDS sample time, stop with a pending device command, abort with a rejected read, and arbitration under merging. The fixes change no port, parameter or register. The plan and its limits are in `review/FIX_PLAN_2026-12-26.md`. The other 20 bugs were handled on the same day: 12 changes of the RTL (start and resume rules, `o_idle`, smallest `t_csm`, buffer use, error counter, CK centring, two new interrupt events, parameter check), the rest in the tests, the constraints and the specification. New for software: `hr_irq_raw.cap_ovr` and `wr_lost`, and a refused enable needs `en` = 0 and then 1.

---

# Bộ điều khiển HyperRAM

## Phạm vi

Thư mục này chứa đặc tả thiết kế và tài liệu nghiên cứu cho một module top cấu trúc, chuyển tiếp AXI4 tới HyperRAM. Top có sáu module RTL con chức năng (giao diện APB4, bộ thanh ghi CSR, cầu clock AXI4, AXI4 frontend, bộ điều khiển HyperBus và PHY HyperBus) cùng module keo interrupt `m_vlsit_hyperram_irq`, module kiểm tra tham số `m_vlsit_hyperram_param_chk`, bộ đảo clock capture có scan bypass `m_vlsit_clk_inv_scan` và hai cell tie của thư viện. APB4 nối trực tiếp tới CSR được sinh tự động; CSR tự xử lý handshake CDC giữa APB và core.

- Một clock `CLK-CORE` bằng hai lần tần số CK (400 MHz cho CK 200 MHz) cấp cho AXI4, phần điều khiển và PHY; CK được tạo từ nó, không cần PLL, và delay line của SoC đặt vị trí lấy mẫu dữ liệu đọc. Clock AXI4 trùng `CLK-CORE` hoặc bất đồng bộ với nó, chọn bằng `PARA_AXI_CLK_ASYNC` (cổng `i_clk_axi` và `i_rst_n_axi` luôn có). APB4 dùng miền `CLK-APB` bất đồng bộ riêng.
- DQ/RWDS qua top RTL bằng các cổng input, output và output-enable active-high riêng; SoC pad wrapper nối tới pad vật lý hai chiều.
- Giá trị reset an toàn cho cả năm OPN mục tiêu; phần mềm lập trình các trường của thiết bị (không có preset phần cứng, DEC-048) rồi mới bật enable với CK 200 MHz. Enable chạy thời gian RESET#-low, các startup wait, ghi CR0 và CR1 rồi đọc ID0 trước khi nhận request AXI.
- Một parameter lúc elaboration chọn HyperBus x8 hoặc Extended-I/O x16. Độ rộng data AXI là 32 hoặc 64 bit. Cấu hình mặc định là CFG-X8-32.
- Profile AXI đã duyệt dùng địa chỉ byte 32 bit, ID 4 bit, burst INCR/WRAP, ghi từng byte bằng WSTRB và tối đa bốn giao dịch đọc, bốn giao dịch ghi đang chờ. USER, QOS, REGION và exclusive không thuộc phạm vi.
- APB4 có thể reset độc lập khi bus idle và không có handshake APB/core CSR đang chờ. Reset core reset HyperRAM và làm mất hiệu lực dữ liệu; `o_idle` báo controller đã drain và các chân bộ nhớ đã idle.
- Mọi timing của thiết bị là trường CSR tính theo chu kỳ CK, riêng cho từng chip select (một hoặc hai), do phần mềm lập trình. Hỗ trợ fixed và variable latency, ghi posted, gộp request liên tiếp và cổng lệnh phần mềm tới thanh ghi của thiết bị.
- Năm mã OPN được duyệt làm mục tiêu qualification ban đầu, tối đa 200 MHz. Đây chưa phải kết quả qualification.

## Tệp

| Đường dẫn | Mục đích |
|---|---|
| `HyperRAM_Controller_Design_Specification.md` | Đặc tả thiết kế VLSIT; các quyết định còn mở nằm ở Mục 20. |
| `HyperRAM_Controller_CSR_Specification.xlsx` | Workbook CSR theo mẫu VLSIT. Sheet `ASYNC_CSR` có 40 thanh ghi (2026-10-31) cho cấu hình, trạng thái, lệnh thiết bị, chẩn đoán, interrupt và một nhóm timing cho mỗi chip select; đang chờ người thiết kế duyệt. Địa chỉ chưa ánh xạ trả APB `PSLVERR` nhờ bộ giải mã của module giao diện APB. |
| `research/hyperram_protocol_and_product_research.md` | Phạm vi protocol, linh kiện mục tiêu và kiểm tra nguồn tham chiếu. |
| `research/repair_pdf_md_pages.py` | Dựng lại một số trang tài liệu đã chuyển đổi từ text layer của PDF. |
| `research/reference/md_doc/` | Bản Markdown cục bộ của chuẩn và datasheet đã chọn. `.gitignore` áp dụng giới hạn tái phân phối. |
| `verification/` | Model thiết bị x8 và x16 độc lập, các test có hướng và ngẫu nhiên, kiểm tra tham số và testbench coverage. `make verify` chạy các test; `verification/docs/README.md` ánh xạ chúng với kế hoạch test và nêu phần còn thiếu. |
| `spec/figures/block_diagram/` | Sơ đồ sáu module có thể sửa và bản render SVG/PNG. |
| `spec/figures/waveforms/` | Mười chín waveform WaveDrom, gồm ảnh (`.svg`), viewer offline (`.html`) và tệp nguồn chỉnh sửa được (`.json`); kế hoạch được xác nhận ngày 2026-10-28. Timing có tính minh họa tại các mục được ghi chú. |

## Trạng thái

Đặc tả ở phiên bản 0.8 (2026-12-29), mở rộng đến DEC-072; các quyết định DEC-058 đến DEC-066 đi cùng việc sửa bug và đã được người thiết kế duyệt ngày 2026-12-27. Lint: 61 đến 65 cảnh báo tùy cấu hình, không có cảnh báo mới, từng loại được giải thích trong `lint/lint_2026-12-26.md`. Rule check: 9 lỗi, đều do `$error` của phần kiểm tra tham số và là chủ ý (DEC-066). Với variable latency, các mục tiêu hiệu năng đạt với biên nhỏ: từ 90,2 phần trăm cho request liên tiếp và độ trễ đọc tối đa 99,8 ns; fixed latency (mặc định sau reset) đạt 86 phần trăm khi `t_csm` = 160. Còn mở: đặc tính delay line (ASM-010), dữ liệu công nghệ (TBD-007) và việc duyệt bản đồ thanh ghi.

Ngày 2026-12-26 đã sửa mười bug RTL (BUG-001 đến BUG-007, BUG-014, BUG-017 và BUG-020 trong `bug_report/`): địa chỉ và định dạng thanh ghi x16, burst wrap, thời điểm lấy mẫu RWDS, dừng khi còn lệnh thiết bị đang chờ, abort cùng lúc với read bị từ chối, và phân xử khi gộp request. Các sửa đổi không thay đổi port, parameter hay thanh ghi. Kế hoạch và giới hạn nằm trong `review/FIX_PLAN_2026-12-26.md`. 20 bug còn lại được xử lý cùng ngày: 12 thay đổi RTL (quy tắc start và resume, `o_idle`, `t_csm` nhỏ nhất, cách dùng buffer, bộ đếm lỗi, căn giữa CK, hai sự kiện interrupt mới, kiểm tra tham số), phần còn lại ở test, constraint và đặc tả. Điểm mới cho phần mềm: `hr_irq_raw.cap_ovr` và `wr_lost`; enable bị từ chối cần ghi `en` = 0 rồi 1.

# 012_HyperRAM_Controller - lint, rule check, regression, coverage and structure check.
# Run with GNU make (MSYS2 or Git Bash on Windows). OSSCAD is the OSS CAD Suite folder (Icarus Verilog,
# Verilator, Yosys); leave it empty when the tools are on PATH. OUT takes all generated files.
PY       ?= python
OSSCAD   ?= C:/Tools/oss-cad-suite
OUT      ?= build
# Rule checker of the VLSIT RTL generator skill, needed by "make rule" only.
SKILL    ?= $(HOME)/.claude/skills/vlsit-rtl-generator/scripts
JOBS     ?= 4
export OSSCAD

FLIST    := rtl/filelist.f
TOP      := m_vlsit_hyperram_controller

.PHONY: help lint rule verify param cov syn

help:
	@echo "make verify  - all device-model tests and the parameter check (Icarus Verilog)"
	@echo "make param   - legal and illegal parameter values only"
	@echo "make lint    - Verilator lint of $(FLIST)"
	@echo "make rule    - VLSIT RTL rule check"
	@echo "make cov     - coverage simulation, four configurations (Verilator, MSYS2 g++)"
	@echo "make syn     - trial synthesis, CDC/RDC structure and SDC object check (Yosys)"

verify: param
	$(PY) verification/env/run_dev_tests.py --out $(OUT)/dev --jobs $(JOBS)

param:
	$(PY) verification/env/run_param_check.py --out $(OUT)/param

lint:
	$(PY) $(SKILL)/vlsit_lint_rtl.py lint $(FLIST) --top $(TOP) --tool verilator

rule:
	$(PY) $(SKILL)/vlsit_rtl_check.py check rtl

cov:
	COV_WORK=$(abspath $(OUT))/cov sh verification/env/run_cov.sh x8
	COV_WORK=$(abspath $(OUT))/cov sh verification/env/run_cov.sh x16 PARA_DQ=16
	COV_WORK=$(abspath $(OUT))/cov sh verification/env/run_cov.sh x8w64async PARA_AXI_W=64 PARA_ASYNC=1
	COV_WORK=$(abspath $(OUT))/cov sh verification/env/run_cov.sh x16w64cs2 PARA_DQ=16 PARA_AXI_W=64 PARA_NCS=2

syn:
	$(PY) syn/run_structure_check.py --out $(OUT)/syn

/*
 * Project      : HyperRAM Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Elaboration checks of the top-level parameters (section 8 of the specification).
 *                Every generate block below exists only for an illegal value and stops the
 *                elaboration with $error. With legal values the module is empty: it has no port,
 *                no cell and no simulation activity. $error is used in this file only.
 */
`timescale 1ns/1ps

module m_vlsit_hyperram_param_chk #(
  // Parameter Description: AXI4 data width, value of the top module.
  // Parameter values: 32 or 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_AXI_DATA_W = 32'd32,
  // Parameter Description: HyperRAM data width, value of the top module.
  // Parameter values: 8 or 16; default is 8.
  // Parameter unit: bit
  parameter logic [31:0] PARA_MEM_DQ_W = 32'd8,
  // Parameter Description: Byte capacity of one chip select, value of the top module.
  // Parameter values: Multiple of PARA_PAGE_BYTES up to 33554432; default is 33554432.
  // Parameter unit: byte
  parameter logic [31:0] PARA_MEM_SIZE_BYTES = 32'd33554432,
  // Parameter Description: Clock relation of the AXI4 interface, value of the top module.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_AXI_CLK_ASYNC = 32'd0,
  // Parameter Description: Number of chip selects, value of the top module.
  // Parameter values: 1 or 2; default is 1.
  // Parameter unit: count
  parameter logic [31:0] PARA_NUM_CS = 32'd1,
  // Parameter Description: Width of the delay-line tap select, value of the top module.
  // Parameter values: 1 to 8; default is 4.
  // Parameter unit: bit
  parameter logic [31:0] PARA_DLY_TAP_W = 32'd4,
  // Parameter Description: Size of the write buffer, value of the top module.
  // Parameter values: Power of two from 64 to 2048; default is 256.
  // Parameter unit: byte
  parameter logic [31:0] PARA_WR_BUF_BYTES = 32'd256,
  // Parameter Description: Size of the read buffer, value of the top module.
  // Parameter values: Power of two from 64 to 2048; default is 256.
  // Parameter unit: byte
  parameter logic [31:0] PARA_RD_BUF_BYTES = 32'd256,
  // Parameter Description: Page size of the device, value of the top module.
  // Parameter values: Power of two from 128 to 4096; default is 1024.
  // Parameter unit: byte
  parameter logic [31:0] PARA_PAGE_BYTES = 32'd1024,
  localparam logic [31:0] LPARA_AXI_W_MIN = 32'd32,
  localparam logic [31:0] LPARA_AXI_W_MAX = 32'd64,
  localparam logic [31:0] LPARA_DQ_W_X8   = 32'd8,
  localparam logic [31:0] LPARA_DQ_W_X16  = 32'd16,
  localparam logic [31:0] LPARA_SIZE_MAX  = 32'd33554432,
  localparam logic [31:0] LPARA_CS_MAX    = 32'd2,
  localparam logic [31:0] LPARA_TAP_W_MAX = 32'd8,
  localparam logic [31:0] LPARA_BUF_MIN   = 32'd64,
  localparam logic [31:0] LPARA_BUF_MAX   = 32'd2048,
  localparam logic [31:0] LPARA_PAGE_MIN  = 32'd128,
  localparam logic [31:0] LPARA_PAGE_MAX  = 32'd4096
) ();

  // AXI4 data width.
  if (PARA_AXI_DATA_W != LPARA_AXI_W_MIN &&
      PARA_AXI_DATA_W != LPARA_AXI_W_MAX) begin : gen_chk_axi_data_w
    $error("PARA_AXI_DATA_W shall be 32 or 64");
  end

  // HyperRAM data width.
  if (PARA_MEM_DQ_W != LPARA_DQ_W_X8 && PARA_MEM_DQ_W != LPARA_DQ_W_X16) begin : gen_chk_mem_dq_w
    $error("PARA_MEM_DQ_W shall be 8 or 16");
  end

  // Byte capacity of one chip select.
  if (PARA_MEM_SIZE_BYTES == 32'd0 || PARA_MEM_SIZE_BYTES > LPARA_SIZE_MAX ||
      (PARA_MEM_SIZE_BYTES & (PARA_PAGE_BYTES - 32'd1)) != 32'd0) begin : gen_chk_mem_size_bytes
    $error("PARA_MEM_SIZE_BYTES shall be multiple of PARA_PAGE_BYTES up to 33554432");
  end

  // Clock relation of the AXI4 interface.
  if (PARA_AXI_CLK_ASYNC > 32'd1) begin : gen_chk_axi_clk_async
    $error("PARA_AXI_CLK_ASYNC shall be 0 or 1");
  end

  // Number of chip selects.
  if (PARA_NUM_CS == 32'd0 || PARA_NUM_CS > LPARA_CS_MAX) begin : gen_chk_num_cs
    $error("PARA_NUM_CS shall be 1 or 2");
  end

  // Width of the delay-line tap select.
  if (PARA_DLY_TAP_W == 32'd0 || PARA_DLY_TAP_W > LPARA_TAP_W_MAX) begin : gen_chk_dly_tap_w
    $error("PARA_DLY_TAP_W shall be 1 to 8");
  end

  // Size of the write buffer.
  if ($countones(PARA_WR_BUF_BYTES) != 1 || PARA_WR_BUF_BYTES < LPARA_BUF_MIN ||
      PARA_WR_BUF_BYTES > LPARA_BUF_MAX) begin : gen_chk_wr_buf_bytes
    $error("PARA_WR_BUF_BYTES shall be power of two from 64 to 2048");
  end

  // Size of the read buffer.
  if ($countones(PARA_RD_BUF_BYTES) != 1 || PARA_RD_BUF_BYTES < LPARA_BUF_MIN ||
      PARA_RD_BUF_BYTES > LPARA_BUF_MAX) begin : gen_chk_rd_buf_bytes
    $error("PARA_RD_BUF_BYTES shall be power of two from 64 to 2048");
  end

  // Page size of the device.
  if ($countones(PARA_PAGE_BYTES) != 1 || PARA_PAGE_BYTES < LPARA_PAGE_MIN ||
      PARA_PAGE_BYTES > LPARA_PAGE_MAX) begin : gen_chk_page_bytes
    $error("PARA_PAGE_BYTES shall be power of two from 128 to 4096");
  end

endmodule

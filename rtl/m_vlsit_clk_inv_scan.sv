/*
 * Project      : HyperRAM Controller
 * Author       : Nguyen Quan (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-26
 * Description  : Clock inverter with scan bypass (DEC-067). With i_scan_mode = 0 the output is the
 *                inverse of i_clk_in, made by the library wrapper m_vlsit_clk_inv. With
 *                i_scan_mode = 1 the output is i_clk_in itself, so that the flops behind this
 *                module and the flops on i_clk_in use the same edge of one clock and can be placed
 *                in one scan chain. i_scan_mode is a static test-mode signal: it changes only
 *                while i_clk_in is quiet and it is tied to 0 when the product has no scan. The
 *                multiplexer is the library clock multiplexer cell, named
 *                u_dont_touch_scan_ckmux, so that synthesis keeps it as one cell on the clock
 *                tree (HIE-07); simulation uses the model of the same cell.
 */
`timescale 1ns/1ps

module m_vlsit_clk_inv_scan (
  // Clock input, static scan mode and clock output
  input  wire  i_clk_in,
  input  wire  i_scan_mode,
  output logic o_clk_out
);

  // Internal signal declarations
  logic w_clk_n;

  // Inverted clock of the function mode.
  m_vlsit_clk_inv u_vlsit_clk_inv (
    .i_clk_in (i_clk_in),
    .o_clk_n  (w_clk_n)
  );

  // Scan bypass multiplexer cell: I1 (the clock itself) is selected when i_scan_mode = 1.
  VLSIT_CELL_CKMUX2 u_dont_touch_scan_ckmux (
    .I0 (w_clk_n),
    .I1 (i_clk_in),
    .S  (i_scan_mode),
    .Z  (o_clk_out)
  );

endmodule

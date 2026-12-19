// Auto-generated integration macro: tt_um_rongbin99_happyredmapleleaf_audio_chip (clk_a domain) + tt_um_bennett_miller_4_bit_arc_angel_alu (clk_b domain) + async FIFO A->B.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module cx_rongbin99_ha_bennett_mill (
    // ---- domain A: block tt_um_rongbin99_happyredmapleleaf_audio_chip, clocked by clk_a ----
    input  wire       clk_a,
    input  wire       rst_a_n,
    input  wire       ena_a,
    input  wire [7:0] a_ui_in,
    output wire [7:0] a_uo_out,
    input  wire [7:0] a_uio_in,
    output wire [7:0] a_uio_out,
    output wire [7:0] a_uio_oe,
    // ---- domain B: block tt_um_bennett_miller_4_bit_arc_angel_alu, clocked by clk_b ----
    input  wire       clk_b,
    input  wire       rst_b_n,
    input  wire       ena_b,
    input  wire [7:0] b_ui_in,
    output wire [7:0] b_uo_out,
    input  wire [7:0] b_uio_in,
    output wire [7:0] b_uio_out,
    output wire [7:0] b_uio_oe,
    // ---- FIFO from domain A to domain B ----
    input  wire [7:0] f_wdata,   // domain A
    input  wire       f_push,    // domain A
    output wire       f_full,    // domain A
    input  wire       f_pop,     // domain B
    output wire [7:0] f_rdata,   // domain B
    output wire       f_empty    // domain B
);
  a_tt_um_rongbin99_happyredmapleleaf_audio_chip u_a (.ui_in(a_ui_in), .uo_out(a_uo_out), .uio_in(a_uio_in), .uio_out(a_uio_out), .uio_oe(a_uio_oe),
      .ena(ena_a), .clk(clk_a), .rst_n(rst_a_n));
  b_tt_um_bennett_miller_4_bit_arc_angel_alu u_b (.ui_in(b_ui_in), .uo_out(b_uo_out), .uio_in(b_uio_in), .uio_out(b_uio_out), .uio_oe(b_uio_oe),
      .ena(ena_b), .clk(clk_b), .rst_n(rst_b_n));
  cx_async_fifo #(.DW(8), .AW(2)) u_fifo (
      .wclk(clk_a), .wrst_n(rst_a_n), .winc(f_push), .wdata(f_wdata), .wfull(f_full),
      .rclk(clk_b), .rrst_n(rst_b_n), .rinc(f_pop), .rdata(f_rdata), .rempty(f_empty));
endmodule

`default_nettype none
`timescale 1ns / 1ps
module tb ();
  initial begin $dumpfile("tb.vcd"); $dumpvars(0, tb); #1; end
  reg clk_a, clk_b, rst_a_n, rst_b_n, push, pop;
  reg [7:0] wdata;
  wire [7:0] rdata;
  wire full, empty;
  `ifdef GL_TEST
  wire gl_vpwr = 1'b1;
  wire gl_vgnd = 1'b0;
`endif
  cx_gurtej_randh_rongbin99_ha user_project (
`ifdef GL_TEST
      .VPWR(gl_vpwr), .VGND(gl_vgnd),
`endif
      .clk_a(clk_a), .rst_a_n(rst_a_n), .ena_a(1'b1), .a_ui_in(8'h00), .a_uio_in(8'h00),
      .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .clk_b(clk_b), .rst_b_n(rst_b_n), .ena_b(1'b1), .b_ui_in(8'h00), .b_uio_in(8'h00),
      .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(wdata), .f_push(push), .f_full(full), .f_pop(pop), .f_rdata(rdata), .f_empty(empty));
endmodule

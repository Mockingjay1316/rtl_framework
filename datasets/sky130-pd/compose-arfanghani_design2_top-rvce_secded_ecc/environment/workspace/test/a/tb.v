`default_nettype none
`timescale 1ns / 1ps

module tb;

  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;

  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

  cx_arfanghani_d_rvce_secded dut (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
      .a_ui_in(ui_in),
      .a_uio_in(uio_in),
      .a_uo_out(uo_out),
      .a_uio_out(uio_out),
      .a_uio_oe(uio_oe),
      .ena_a(ena),
      .clk_a(clk),
      .rst_a_n(rst_n)
  );

  always #5 clk = ~clk;

  // waveform dump
  initial begin
    $dumpfile("tb.vcd");
    $dumpvars(0, tb);
    $dumpvars(1, dut);
  end

  initial begin
    clk = 0;
    rst_n = 0;
    ena = 0;
    ui_in = 0;
    uio_in = 0;

    #20;
    rst_n = 1;
    ena = 1;

    ui_in = 8'b00000010; uio_in = 8'b00000100; #40;
    ui_in = 8'b00000001; uio_in = 8'b00000001; #40;
    ui_in = 8'b00000100; uio_in = 8'b00000000; #40;
    ui_in = 8'b00000011; uio_in = 8'b00000001; #40;

   end

endmodule

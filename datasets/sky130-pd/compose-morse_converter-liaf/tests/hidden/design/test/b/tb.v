`timescale 1ns / 1ps

module tb;

  // 8-bit Inputs and Outputs
  reg [7:0] ui_in;
  reg clk;
  reg rst_n;
  reg ena;

  // 8-bit Outputs
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

  // Instantiate the Device Under Test (DUT)
  cx_morse_conver_liaf dut (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
    .b_ui_in(ui_in),
    .b_uo_out(uo_out),
    .b_uio_out(uio_out),
    .b_uio_oe(uio_oe),
    .ena_b(ena),
    .clk_b(clk),
    .rst_b_n(rst_n)
  );

  // Clock generation
  initial begin
    clk = 0;
    forever #5 clk = ~clk;  // 100MHz clock
  end

  // Test sequence
  initial begin
    // Initialize inputs
    ui_in = 8'b00000000;
    ena = 1;
    rst_n = 0;

    // Apply reset
    #10 rst_n = 1;

    // Apply input stimulus after reset is released
    #10 ui_in = 8'b00001111;
    #20 ui_in = 8'b11110000;
    #20 ui_in = 8'b10101010;

    // Finish the test after some time
    #100 $finish;
  end

  // Monitor output for debugging
  initial begin
    $monitor("Time = %0t | clk = %b | rst_n = %b | ena = %b | ui_in = %b | uo_out = %b | uio_out = %b",
             $time, clk, rst_n, ena, ui_in, uo_out, uio_out);
  end

endmodule



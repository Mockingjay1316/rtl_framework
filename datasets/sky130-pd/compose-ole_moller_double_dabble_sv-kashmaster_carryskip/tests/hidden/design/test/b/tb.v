`default_nettype none
`timescale 1ns / 1ps

module tb ();

  // Dump the signals to a VCD file. You can view it with gtkwave.
  initial begin
    $dumpfile("tb.vcd");
    $dumpvars(0, tb);
  end

  // Wire up the inputs and outputs:
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

  // Clock generation
  initial begin
    clk = 0;
    forever #10 clk = ~clk; // 100 MHz clock
  end

  // Declare power supply signals
  supply1 VPWR;
  supply0 VGND;

  // Instantiate the design under test (DUT)
  cx_ole_moller_d_kashmaster_c user_project (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
  `ifdef GL_TEST
        .VPWR(VPWR),
        .VGND(VGND),
  `endif
        .b_ui_in  (ui_in),    // Dedicated inputs
        .b_uo_out (uo_out),   // Dedicated outputs
        .b_uio_in (uio_in),   // IOs: Input path
        .b_uio_out(uio_out),  // IOs: Output path
        .b_uio_oe (uio_oe),   // IOs: Enable path (active high: 0=input, 1=output)
        .ena_b    (ena),      // enable - goes high when design is selected
        .clk_b    (clk),      // clock
        .rst_b_n  (rst_n)     // active low reset
    );

endmodule

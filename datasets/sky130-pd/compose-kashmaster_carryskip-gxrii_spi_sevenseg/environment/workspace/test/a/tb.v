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
  cx_kashmaster_c_gxrii_spi_se user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
  `ifdef GL_TEST
        .VPWR(VPWR),
        .VGND(VGND),
  `endif
        .a_ui_in  (ui_in),    // Dedicated inputs
        .a_uo_out (uo_out),   // Dedicated outputs
        .a_uio_in (uio_in),   // IOs: Input path
        .a_uio_out(uio_out),  // IOs: Output path
        .a_uio_oe (uio_oe),   // IOs: Enable path (active high: 0=input, 1=output)
        .ena_a    (ena),      // enable - goes high when design is selected
        .clk_a    (clk),      // clock
        .rst_a_n  (rst_n)     // active low reset
    );

endmodule

`default_nettype none
`timescale 1ns / 1ps

/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();

  // Clock and reset signals
  reg clk;
  reg rst_n;

  // Inputs and outputs for the top module
  reg [7:0] ui_in;         // Dedicated inputs
  reg [7:0] uio_in;        // IOs: Input path
  wire [7:0] uo_out;       // Dedicated outputs
  wire [7:0] uio_out;      // IOs: Output path

  // Initialize clock and reset
  initial begin
    clk = 0;
    forever #5 clk = ~clk;  // 100 MHz clock
  end

  initial begin
    // Reset sequence
    rst_n = 0;
    #20;           // Hold reset low for 20 ns
    rst_n = 1;     // Release reset
  end

  // Dump the signals to a VCD file for viewing in GTKWave
  initial begin
    $dumpfile("tb.vcd");
    $dumpvars(0, tb);
  end

  // Instantiate tt_um_anislam module
  cx_anislam_kentrane_tin uut (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
    .a_ui_in(ui_in),
    .a_uo_out(uo_out),
    .a_uio_in(uio_in),
    .a_uio_out(uio_out),
    .clk_a(clk),
    .rst_a_n(rst_n)
  );

endmodule

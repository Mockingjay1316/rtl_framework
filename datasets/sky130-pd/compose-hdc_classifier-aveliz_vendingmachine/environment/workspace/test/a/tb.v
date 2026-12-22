`default_nettype none
`timescale 1ns / 1ps

/* This testbench instantiates the module and sets up wires
   that can be driven/tested by the cocotb test.py script.
*/
module tb ();

  // Dump the signals to an FST file for GTKWave or Surfer waveform viewing
  initial begin
    $dumpfile("tb.fst");
    $dumpvars(0, tb);
    #1;
  end

  // Signal declarations
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

`ifdef GL_TEST
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
`endif

  // Instantiation of HDC Classifier module
  cx_hdc_classifi_aveliz_vendi user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),

`ifdef GL_TEST
      .VPWR(VPWR),
      .VGND(VGND),
`endif

      .a_ui_in   (ui_in),    // Dedicated inputs
      .a_uo_out  (uo_out),   // Dedicated outputs
      .a_uio_in  (uio_in),   // IOs: Input path
      .a_uio_out (uio_out),  // IOs: Output path
      .a_uio_oe  (uio_oe),   // IOs: Enable path
      .ena_a     (ena),      // Design enable signal
      .clk_a     (clk),      // Clock
      .rst_a_n   (rst_n)     // Active-low reset
  );

endmodule

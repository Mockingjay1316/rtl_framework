`default_nettype none
`timescale 1ns / 1ps


/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();

  // Dump the signals to a VCD file. You can view it with gtkwave or surfer.
  initial begin
    $dumpfile("tb.vcd");
    $dumpvars(0, tb);
    #1;
  end

  // Wire up the inputs and outputs:
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;
`ifdef GL_TEST
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
`endif

reg cs, wr, demux_ena;
reg [4:0] set_ch;
reg [7:0] uo_out_internal;
assign demux_ena=uo_out_internal[0];
assign wr = uo_out_internal[1];
assign cs = uo_out_internal[2];
assign set_ch = uo_out_internal[7:3];

  // Replace tt_um_example with your module name:
  cx_andyshor_dem_nicholas_ls1 tt_um_andyshor_demux (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),

      // Include power ports for the Gate Level test:
`ifdef GL_TEST
      .VPWR(VPWR),
      .VGND(VGND),
`endif

      .a_ui_in  (8'b00000000),    // Dedicated inputs
      .a_uo_out (uo_out_internal),   // Dedicated outputs
      .a_uio_in (uio_in),   // IOs: Input path
      .a_uio_out(uio_out),  // IOs: Output path
      .a_uio_oe (uio_oe),   // IOs: Enable path (active high: 0=input, 1=output)
      .ena_a    (ena),      // enable - goes high when design is selected
      .clk_a    (clk),      // clock
      .rst_a_n  (rst_n)     // not reset
  );

endmodule

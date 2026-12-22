`default_nettype none
`timescale 1ns / 1ps

/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();
  // Wire up the inputs and outputs:
  reg clk;
   reg monitor_clk; // for viewing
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

  // Replace tt_um_example with your module name:
  cx_bartu_kripto_axc1271_tiny uut (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),

      // Include power ports for the Gate Level test:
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
      .rst_b_n  (rst_n)     // not reset
  );

   // clock generation: 25 MHz = 40 ns period
    initial clk = 0;
    always #20 clk = ~clk;

    initial monitor_clk = 0;
    always #10000000 monitor_clk = ~monitor_clk;

    // manually reset
    initial begin
        rst_n = 0; // active low
        ena = 1;
        ui_in = 8'b0;
        uio_in = 8'b0;
        #200;
        rst_n = 1;
    end

    initial begin
        // wait a few frames
        #20000000;

        // simulate pressing the up button
        ui_in[0] = 1;
        #50000000;
        ui_in[0] = 0;

        // simulate pressing the down button
        #1000000;
        ui_in[1] = 1;
        #50000000;
        ui_in[1] = 0;

        // run for a while to let ball move
        #100000000000;
        $stop;
    end

    // optional: monitor some outputs
    // always @(posedge monitor_clk) begin
    // simple VGA signal monitor
    //    $display("Frame start: Ball=(%0d,%0d), Paddle_y=%0d, HSYNC=%b, VSYNC=%b",
    //    uut.ball_x, uut.ball_y, uut.paddle_y, uo_out[0], uo_out[1]);
    // end
   
endmodule

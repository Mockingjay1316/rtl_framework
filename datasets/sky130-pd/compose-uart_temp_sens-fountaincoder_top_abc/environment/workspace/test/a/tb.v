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
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;
`ifdef GL_TEST
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
`endif

  reg [10:0] no_of_clks;
  reg [31:0] i;
  reg [31:0] j;


  // Replace tt_um_example with your module name:
  cx_uart_temp_se_fountaincode user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),

      // Include power ports for the Gate Level test:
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
      .rst_a_n  (rst_n)     // not reset
  );

  //assign ui_in[7:1] = 7'b0;


  // 50 MHz clock frequency
  // Clock period = 20ns
  initial
    begin
      clk = 1'b0;
      forever #10 clk = ~ clk;
    end

  // Initial start of simulation
  initial
    begin
      rst_n = '0;
      no_of_clks = '0;
      i = '0;
      j = '0;
      ui_in = '0;
      repeat (5) @(posedge clk);
      rst_n = '1;

       @(posedge clk) ui_in[0]  = '1;

      repeat (5) @(posedge clk);

      for ( i = 0; i < 100; i = i + 1 )
        begin

          no_of_clks = $random;

          for ( j = 0; j < no_of_clks ; j = j + 1 )
            begin
               ui_in[0]  = '0;
              @(posedge clk);
            end

           @(posedge clk) ui_in[0]  = '1;
          repeat (25) @(posedge clk);
           //@(posedge clk) ui_in[0]  = '0;

        end

      #1000;
      $stop;

    end

endmodule

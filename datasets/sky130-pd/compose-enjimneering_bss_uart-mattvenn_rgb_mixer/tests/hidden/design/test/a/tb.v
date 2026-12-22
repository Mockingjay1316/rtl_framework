`default_nettype none `timescale 1ns / 1ps

/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();

  // Dump the signals to a FST file. You can view it with gtkwave or surfer.
  initial begin
    $dumpfile("tb.fst");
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

  wire       tx;
  reg        rx;
  wire       rx_ready;
  wire       tx_ready;

  reg  [2:0] baud_sel_f;
  reg        parity_en_f;
  reg        rx_valid_f;
  reg        tx_valid_f;
  reg  [7:0] tx_data_f;

  always @(*) begin
    uio_in[4:2] = baud_sel_f;
    uio_in[5]   = parity_en_f;
    uio_in[6]   = rx_valid_f;
    ui_in[7]    = tx_valid_f;
    uio_in[0]   = rx;
    ui_in[6:0]  = tx_data_f;
    ui_in[7]    = tx_valid_f;
  end

  assign rx_ready = uo_out[1];
  assign tx_ready = uo_out[0];
  assign tx       = uio_out[1];

  // Replace tt_um_example with your module name:
  cx_enjimneering_mattvenn_rgb user_project (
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

endmodule

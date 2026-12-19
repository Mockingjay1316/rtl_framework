`default_nettype none
`timescale 1ns / 1ps

/* This testbench just instantiates the module and makes some convenient wires
   that can be driven / tested by the cocotb test.py.
*/
module tb ();

  // Wire up the inputs and outputs:
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_in;
  wire [7:0] uio_oe;

  wire qspi_sel = ui_in[3];
  wire spi_clk = qspi_sel ? uio_out[1] : uio_out[3];
  wire spi_cs = uio_out[0];
  wire spi_mosi = qspi_sel ? uio_out[2] : uio_out[1];
  wire [3:0] spi_miso;

  reg [3:0] spi_miso_buf [0:5];
  genvar i;
  generate
  for (i = 0; i < 5; i = i + 1) begin
    always @(posedge clk or negedge clk) begin
      spi_miso_buf[i+1] <= spi_miso_buf[i];
    end

    wire [3:0] spi_miso_peek = spi_miso_buf[i];
  end
  endgenerate
  reg [2:0] latency;
  initial latency = 3'd1;

  assign spi_miso = spi_miso_buf[latency];

  assign uio_in = qspi_sel ? {2'b00, spi_miso[3:0], 2'b00} : {2'b00, spi_miso[3:2], 1'b0, spi_miso[1:0], 1'b0};

  wire [5:0] colour = {uo_out[0], uo_out[4], uo_out[1], uo_out[5], uo_out[2], uo_out[6]};
  wire hsync = uo_out[7];
  wire vsync = uo_out[3];
  wire pwm = uio_out[7];

`ifdef GL_TEST
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
`endif  

  // Replace tt_um_example with your module name:
  cx_tmkong_rgb_m_MichaelBell_ user_project (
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

endmodule

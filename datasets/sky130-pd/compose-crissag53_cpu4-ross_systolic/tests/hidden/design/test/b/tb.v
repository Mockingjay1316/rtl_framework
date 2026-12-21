// Standard Tiny Tapeout testbench
// Instantiates the DUT and exposes all pins for cocotb to drive/read.
// Do NOT edit the port list; cocotb identifies signals by name.

`default_nettype none
`timescale 1ns/1ps

module tb ();

    // Clock & reset
    reg clk;
    reg rst_n;
    reg ena;

    // Dedicated inputs/outputs
    reg  [7:0] ui_in;
    wire [7:0] uo_out;

    // Bidirectional IOs
    reg  [7:0] uio_in;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif

    // DUT
    cx_crissag53_cp_ross_systoli user_project (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
`ifdef GL_TEST
        .VPWR   (VPWR),
        .VGND   (VGND),
`endif
        .b_ui_in  (ui_in),
        .b_uo_out (uo_out),
        .b_uio_in (uio_in),
        .b_uio_out(uio_out),
        .b_uio_oe (uio_oe),
        .ena_b    (ena),
        .clk_b    (clk),
        .rst_b_n  (rst_n)
    );

    // Dump VCD for GTKWave / Vivado
    initial begin
        $dumpfile("tb.vcd");
        $dumpvars(0, tb);
        #1;
    end

endmodule


`default_nettype none
`timescale 1ns / 1ps

module tb ();

    // Waveform generation
    initial begin
        $dumpfile("tb.fst");
        $dumpvars(0, tb);
        #1;
    end

    // Input signals
    reg clk;
    reg rst_n;
    reg ena;
    reg [7:0] ui_in;
    reg [7:0] uio_in;

    // Output signals
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

    // Power connections for gate-level simulation
`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif

    // Instantiate PWM design
    cx_configurable_ultrasage_da user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),

`ifdef GL_TEST
        .VPWR(VPWR),
        .VGND(VGND),
`endif

        .a_ui_in   (ui_in),
        .a_uo_out  (uo_out),
        .a_uio_in  (uio_in),
        .a_uio_out (uio_out),
        .a_uio_oe  (uio_oe),
        .ena_a     (ena),
        .clk_a     (clk),
        .rst_a_n   (rst_n)
    );

endmodule

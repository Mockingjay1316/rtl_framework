`default_nettype none

`timescale 1ns / 1ps

module tb;

    // =========================================================
    // Tiny Tapeout signals
    // =========================================================

    reg         clk;
    reg         rst_n;
    reg         ena;

    reg  [7:0]  ui_in;
    wire [7:0]  uo_out;

    reg  [7:0]  uio_in;
    wire [7:0]  uio_out;
    wire [7:0]  uio_oe;

    // =========================================================
    // Gate-level power pins
    //
    // VPWR and VGND are INOUT ports in the gate-level netlist.
    // Therefore they must be connected to wires and driven
    // using continuous assignments.
    // =========================================================

    wire VPWR;
    wire VGND;

    assign VPWR = 1'b1;
    assign VGND = 1'b0;

    // =========================================================
    // DUT
    // =========================================================

    cx_lfsr_stevej_vaishnavipat user_project (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
        .b_ui_in   (ui_in),
        .b_uo_out  (uo_out),

        .b_uio_in  (uio_in),
        .b_uio_out (uio_out),
        .b_uio_oe  (uio_oe),

        .ena_b     (ena),
        .clk_b     (clk),
        .rst_b_n   (rst_n)

`ifdef GL_TEST
        ,
        .VPWR    (VPWR),
        .VGND    (VGND)
`endif
    );

    // =========================================================
    // Waveform dump
    // =========================================================

    initial begin
        $dumpfile("tb.fst");
        $dumpvars(0, tb);
    end

endmodule

`default_nettype wire

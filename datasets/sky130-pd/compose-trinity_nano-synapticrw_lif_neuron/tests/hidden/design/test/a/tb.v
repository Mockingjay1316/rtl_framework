`default_nettype none
`timescale 1ns / 1ps

// TRI-1 Nano cocotb-compatible testbench wrapper.
// Apache-2.0
// Mirrors the Mid (tt-trinity-gf16) tb.v shape so the TinyTapeout
// GL test harness can drop in a gate-level netlist via VERILOG_SOURCES.

module tb ();

    // Dump waves
    initial begin
        $dumpfile("tb.vcd");
        $dumpvars(0, tb);
        #1;
    end

    // Top-level signals
    reg  clk;
    reg  rst_n;
    reg  ena;
    reg  [7:0] ui_in;
    reg  [7:0] uio_in;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif

    cx_trinity_nano_synapticrw_l dut (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
`ifdef GL_TEST
        .VPWR   (VPWR),
        .VGND   (VGND),
`endif
        .a_ui_in  (ui_in),
        .a_uo_out (uo_out),
        .a_uio_in (uio_in),
        .a_uio_out(uio_out),
        .a_uio_oe (uio_oe),
        .ena_a    (ena),
        .clk_a    (clk),
        .rst_a_n  (rst_n)
    );

endmodule

`default_nettype wire

`default_nettype none
`timescale 1ns / 1ps

module tb ();

    reg clk = 0;
    reg rst_n = 0;
    reg ena = 1;
    reg [7:0] ui_in = 8'b0;
    reg [7:0] uio_in = 8'b0;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

`ifdef GL_TEST
    wire VPWR = 1'b1;
    wire VGND = 1'b0;
`endif

    // Instantiate your top module
    cx_DelosReyesJo_delta_liafn user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
`ifdef GL_TEST
        .VPWR(VPWR),
        .VGND(VGND),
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

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    // Initial block for reset and input stimulus
    initial begin
        $dumpfile("tb.vcd");
        $dumpvars(0, tb);

        // Hold reset for a few cycles
        rst_n = 0;
        #20;
        rst_n = 1;

        // Example stimulus (can be replaced/extended in Cocotb)
        ui_in = 8'b00000001; // Press start button
        #100;
        ui_in = 8'b00000000;
        #500;

        // End simulation after some time
        $finish;
    end

endmodule

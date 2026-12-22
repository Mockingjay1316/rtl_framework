`default_nettype none
`timescale 1ns / 1ps

module tb ();

  initial begin
    $dumpfile("tb.fst");
    $dumpvars(0, tb);
    #1;
  end

  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in;
  reg [7:0] uio_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;
`ifdef GL_TEST
  supply1 VPWR;
  supply0 VGND;
`endif

  cx_fc_pong_ai_Richard28277 user_project (
      .clk_b(1'b0), .rst_b_n(1'b0), .ena_b(1'b0), .b_ui_in(8'h00), .b_uio_in(8'h00), .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
      .a_ui_in(ui_in),
      .a_uo_out(uo_out),
      .a_uio_in(uio_in),
      .a_uio_out(uio_out),
      .a_uio_oe(uio_oe),
      .ena_a(ena),
      .clk_a(clk),
      .rst_a_n(rst_n)
`ifdef GL_TEST
      ,
      .VPWR(VPWR),
      .VGND(VGND)
`endif
  );

  initial begin
    clk = 0;
    forever #20 clk = ~clk;  // 25 MHz
  end

  initial begin
    ena = 1'b1;
    uio_in = 8'h00;
    ui_in = 8'h00;
    rst_n = 1'b0;
    #400;
    rst_n = 1'b1;

    // Start the game, enable AI, and serve
    ui_in[3] = 1'b1;  // START
    #80;
    ui_in[3] = 1'b0;
    ui_in[6] = 1'b1;  // SERVE
    ui_in[2] = 1'b1;  // AI ENABLE
    #80;
    ui_in[6] = 1'b0;

    // Let simulation run for a while
    #2000000;
    $finish;
  end

endmodule

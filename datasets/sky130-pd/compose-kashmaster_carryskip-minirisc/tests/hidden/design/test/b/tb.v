`default_nettype none
`timescale 1ns / 1ps

module tb ();

  // Dump signals for GTKWave
  initial begin
    $dumpfile("tb.vcd");
    $dumpvars(0, tb);
    $dumpvars(1, user_project);
  end

  // Signals
  reg clk;
  reg rst_n;
  reg ena;
  reg [7:0] ui_in_reg;
  reg [7:0] uio_in_reg;

  wire [7:0] ui_in;
  wire [7:0] uio_in;
  wire [7:0] uo_out;
  wire [7:0] uio_out;
  wire [7:0] uio_oe;

  assign ui_in  = ui_in_reg;
  assign uio_in = uio_in_reg;

  // Clock 50 MHz
  initial begin
    clk = 0;
    forever #10 clk = ~clk;
  end

  // Gate-level power pins: tie constants when performing GL simulation
`ifdef GL_TEST
  wire VPWR = 1'b1;
  wire VGND = 1'b0;
  // If the netlist uses other names (VPB, VNB, VDD, VSS) add those here similarly.
`endif

  // DUT instantiation
  cx_kashmaster_c_minirisc user_project (
      .clk_a(1'b0), .rst_a_n(1'b0), .ena_a(1'b0), .a_ui_in(8'h00), .a_uio_in(8'h00), .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),
`ifdef GL_TEST
    .VPWR(VPWR), // <-- only if top-level wrapper has VPWR
    .VGND(VGND), // <-- only if top-level wrapper has VGND
`endif
    .clk_b(clk),
    .rst_b_n(rst_n),
    .ena_b(ena),
    .b_ui_in(ui_in),
    .b_uio_in(uio_in),
    .b_uo_out(uo_out),
    .b_uio_out(uio_out),
    .b_uio_oe(uio_oe)
  );

  // Test stimulus
  initial begin
    rst_n = 0;
    ena = 1;
    ui_in_reg = 8'd0;
    uio_in_reg = 8'd0;
    #25;  // ensure reset is held slightly over one clock period
    rst_n = 1;

    // Program sequence
    ui_in_reg = 8'h01; #20;  // LOAD
    ui_in_reg = 8'h02; #20;  // ADD
    ui_in_reg = 8'h03; #20;  // SUB
    ui_in_reg = 8'h04; #20;  // STORE
    ui_in_reg = 8'h00; #20;  // IDLE

    #100;
    $display("Simulation finished. Final uo_out=%02x", uo_out);
  end

  // Monitor outputs
  initial begin
    $monitor("Time=%0t | ui_in=%02x | uo_out=%02x | uio_out=%02x | uio_oe=%02x",
             $time, ui_in, uo_out, uio_out, uio_oe);
  end

endmodule

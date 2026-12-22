/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module b_tt_um_CFG_WDT (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);
  wire WDTEN;
  wire WDTTO;
  wire OE;
  wire AE;
  wire [1:0] div;
  wire tick;
  wire [31:0] WDTLOAD;
  wire [1:0] pwd_sel;
  wire [7:0] PWD;
  wire [2:0] time_sel;
  wire WDTFEED;
  // All output pins must be assigned. If not used, assign to 0.
  assign uo_out [7:4]   = 4'b1;  // Example: ou_out is the sum of ui_in and uio_in
  assign uio_out = 0;
  assign uio_oe  = 0;

  assign WDTEN = ui_in [0];
  assign pwd_sel = ui_in [2:1];
  assign time_sel = ui_in [5:3];
  assign div = ui_in [7:6];

  assign PWD = uio_in [7:0];
  assign uo_out [0] = WDTEN;
  assign uo_out [1] = OE;
  assign uo_out [2] = AE;
  assign uo_out [3] = OE || AE;

  b_time_setting inst_time_setting (
    .div (div),
    .time_sel (time_sel),

    .WDTLOAD (WDTLOAD)
  );

  b_check_access inst_check_access (
    .clk (clk),
    .rst_n (rst_n),  
    .pwd_feed (PWD),
    .pwd_sel (pwd_sel),

    .WDTFEED (WDTFEED),
    .AE (AE)
  );

  b_clk_div inst_clk_div (
    .clk (clk),
    .rst_n (rst_n),    
    .div (div),

    .tick (tick)
  );

  b_WDT32_core inst_WDT_core (
    .clk (clk),
    .rst_n (rst_n),
    .WDTEN (WDTEN),
    .WDTLOAD (WDTLOAD),
    .WDTFEED (WDTFEED),
    .tick (tick),

    .WDTTO (OE)
  );
  // List all unused inputs to prevent warnings
  wire _unused = &{ena, 1'b0};

endmodule

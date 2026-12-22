/*
 * Copyright (c) 2026 Alex Hegedus-Adkin
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module a_tt_um_alex_ha_192 (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  logic high_half;

  always @(posedge clk) begin
    if (!rst_n) begin
      high_half = 0;
    end
    else begin
      high_half = ~high_half;
    end
  end

  logic [15:0] register;

  assign register = ui_in * uio_in;

  assign uo_out = (high_half) ? register[15:8] : register[7:0];
  assign uio_out = 0;
  assign uio_oe  = 0;

  // List all unused inputs to prevent warnings
  wire _unused = &{ena, clk, rst_n, 1'b0};

endmodule

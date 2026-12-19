/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none
`timescale 1ns / 1ps

module tt_um_bpaiz_multiplier (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire signed [3:0] a;
    wire signed [3:0] b;

    wire signed [7:0] product;

    assign a = ui_in[3:0];
    assign b = ui_in[7:4];

    assign product = a * b;

    assign uo_out = product;

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused = &{ena, clk, rst_n, uio_in, 1'b0};

endmodule


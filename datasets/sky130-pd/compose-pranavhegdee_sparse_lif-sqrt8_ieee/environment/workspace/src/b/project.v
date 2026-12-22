/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module b_tt_um_sqrt8_ieee (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // All output pins must be assigned. If not used, assign to 0.
    assign uio_out[6:0]= 0;
    assign uio_oe[6:0]  = 0;// input-start signal
    assign uio_oe[7] = 1;//done signal as output
  // List all unused inputs to prevent warnings
    wire _unused = &{ena, uio_in[7],uio_in[6],uio_in[5],uio_in[4],uio_in[3],uio_in[2],uio_in[1],1'b0};

    b_sqrt8 core(
        .clk(clk),
        .reset(!rst_n),
        .start(uio_in[0]),
        .data_in(ui_in),   // Integer input
        .data_out(uo_out),  // Q4.4 Fixed-point output
        .done(uio_out[7]) //done
);

endmodule

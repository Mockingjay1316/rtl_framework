/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */
`default_nettype none

module a_tt_um_crypto_otp (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire rst       = !rst_n;
    wire load_seed = ui_in[0];
    wire next_code = ui_in[1];

    reg  [7:0] lfsr_reg;
    reg  [3:0] sbox_out;

    always @(posedge clk) begin
        if (rst)
            lfsr_reg <= 8'hAC;
        else if (load_seed)
            lfsr_reg <= (uio_in == 8'h00) ? 8'hAC : uio_in;
        else if (next_code)
            lfsr_reg <= {lfsr_reg[6:0], lfsr_reg[7] ^ lfsr_reg[5] ^ lfsr_reg[4] ^ lfsr_reg[3]};
    end

    always @(*) begin
        case (lfsr_reg[3:0])
            4'h0: sbox_out = 4'hC;
            4'h1: sbox_out = 4'h5;
            4'h2: sbox_out = 4'h6;
            4'h3: sbox_out = 4'hB;
            4'h4: sbox_out = 4'h9;
            4'h5: sbox_out = 4'h0;
            4'h6: sbox_out = 4'hA;
            4'h7: sbox_out = 4'hD;
            4'h8: sbox_out = 4'h3;
            4'h9: sbox_out = 4'hE;
            4'hA: sbox_out = 4'hF;
            4'hB: sbox_out = 4'h8;
            4'hC: sbox_out = 4'h4;
            4'hD: sbox_out = 4'h7;
            4'hE: sbox_out = 4'h1;
            default: sbox_out = 4'h2;
        endcase
    end

    assign uo_out  = {4'b0, sbox_out};
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused = &{ena, ui_in[7:2], 1'b0};

endmodule

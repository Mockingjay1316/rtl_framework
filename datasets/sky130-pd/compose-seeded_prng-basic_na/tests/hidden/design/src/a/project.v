
/*
 * Copyright (c) 2026
 * SPDX-License-Identifier: Apache-2.0
 *
 * 8-bit LFSR Pseudo-Random Number Generator
 *
 * Features:
 * 1. Default seed register
 * 2. User-programmable updated seed
 * 3. Manual reseeding
 * 4. Automatic reseeding after N generations
 * 5. Zero-seed protection
 *
 * LFSR:
 * Fibonacci, right shift
 * Feedback = s[0] ^ s[2] ^ s[3] ^ s[4]
 *
 * Polynomial: x^8 + x^4 + x^3 + x^2 + 1
 * Maximum period: 255 non-zero states
 *
 * Pin mapping:
 * ui_in[7:0]  : Updated seed value
 *
 * uio_in[0]   : LOAD
 * uio_in[1]   : RUN
 * uio_in[2]   : AUTO
 * uio_in[3]   : RESEED
 * uio_in[6:4] : N_SEL
 *
 * uo_out[7:0] : Current LFSR state
 * uio_out[7]  : SEED_SRC
 */

`default_nettype none

module a_tt_um_seeded_prng (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire ena,
    input  wire clk,
    input  wire rst_n
);

    // ------------------------------------------------
    // 1. Default seed values
    // ------------------------------------------------

    localparam [7:0] DEFAULT_SEED_VAL = 8'hA7;
    localparam [7:0] UPDATED_SEED_RST = 8'h5C;

    // ------------------------------------------------
    // 2. Control inputs
    // ------------------------------------------------

    wire load_seed = uio_in[0];
    wire run       = uio_in[1] & ena;
    wire auto_en   = uio_in[2];
    wire reseed    = uio_in[3];

    wire [2:0] n_sel = uio_in[6:4];

    // N = (N_SEL + 1) * 16 generations
    // Possible intervals: 16, 32, 48 ... 128

    wire [7:0] gen_limit =
        ({5'b00000, n_sel} + 8'd1) << 4;

    // ------------------------------------------------
    // 3. Registers
    // ------------------------------------------------

    reg [7:0] default_seed;
    reg [7:0] updated_seed;
    reg [7:0] lfsr;

    // 8 bits required to represent 128
    reg [7:0] gen_count;

    reg seed_src;

    // ------------------------------------------------
    // 4. LFSR feedback and next state
    // ------------------------------------------------

    wire feedback =
        lfsr[0] ^ lfsr[2] ^ lfsr[3] ^ lfsr[4];

    wire [7:0] lfsr_next =
        {feedback, lfsr[7:1]};

    // ------------------------------------------------
    // 5. Zero seed protection
    // ------------------------------------------------

    wire [7:0] safe_seed =
        (updated_seed == 8'h00)
        ? default_seed
        : updated_seed;

    // ------------------------------------------------
    // 6. Automatic reseed condition
    // ------------------------------------------------

    // Reseed on the clock after exactly N generations
    wire auto_hit =
        run & auto_en & (gen_count == gen_limit);

    // ------------------------------------------------
    // 7. Default seed register
    // ------------------------------------------------

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n)
            default_seed <= DEFAULT_SEED_VAL;

    end

    // ------------------------------------------------
    // 8. Updated seed register
    // ------------------------------------------------

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n)
            updated_seed <= UPDATED_SEED_RST;

        else if (load_seed)
            updated_seed <= ui_in;

        else if (auto_hit)
            updated_seed <=
                {updated_seed[6:0], updated_seed[7]} ^ lfsr;

    end

    // ------------------------------------------------
    // 9. LFSR, generation counter and seed source
    // ------------------------------------------------

    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            lfsr      <= DEFAULT_SEED_VAL;
            gen_count <= 8'd0;
            seed_src  <= 1'b0;

        end

        else if (reseed || auto_hit) begin

            lfsr      <= safe_seed;
            gen_count <= 8'd0;
            seed_src  <= 1'b1;

        end

        else if (run) begin

            lfsr      <= lfsr_next;
            gen_count <= gen_count + 8'd1;

        end

    end

    // ------------------------------------------------
    // 10. Output assignments
    // ------------------------------------------------

    assign uo_out = lfsr;

    assign uio_out = {
        seed_src,
        7'b0000000
    };

    // uio_out[7] is output
    // uio_out[6:0] are inputs

    assign uio_oe = 8'b10000000;

    // ------------------------------------------------
    // 11. Unused input
    // ------------------------------------------------

    wire _unused = &{uio_in[7], 1'b0};

endmodule

`default_nettype wire

/*
 * Copyright (c) 2024 Eren Kaçmaz
 * SPDX-License-Identifier: Apache-2.0
 *
 * basic_national_anthem_buzzer
 * Plays the Turkish National Anthem (İstiklâl Marşı) as a square-wave melody.
 * First 2 stanzas, based on Osman Zeki Üngör's arrangement.
 * Connect a piezo buzzer to uo_out[0] through a 100Ω resistor.
 *
 * Architecture:
 *   50 MHz clk --> [9-bit prescaler] --> ~97.6 kHz tick
 *     tick --> [8-bit tone divider]  --> square wave audio out
 *     tick --> [13-bit tempo cnt]    --> ~12 Hz tempo tick (~8 ticks/beat at 120 BPM)
 *     tempo_tick --> [duration cnt]  --> note sequencer --> melody ROM
 */

`default_nettype none

module a_tt_um_basic_na (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

    // ----- control inputs -----
    wire btn_start = ui_in[0];  // rising edge restarts melody
    wire sw_loop   = ui_in[1];  // 1 = loop, 0 = play once

    // ----- button edge detector (1 DFF) -----
    reg btn_prev;
    wire btn_rise = btn_start & ~btn_prev;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            btn_prev <= 1'b0;
        else if (ena)
            btn_prev <= btn_start;
    end

    // ----- prescaler: 50 MHz / 512 ≈ 97 656 Hz (9 DFF) -----
    reg [8:0] prescaler;
    wire tick = (prescaler == 9'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            prescaler <= 9'd0;
        else if (ena)
            prescaler <= prescaler + 9'd1;
    end

    // ----- tempo counter (13 DFF) -----
    // 97 656 / 8192 ≈ 11.92 Hz → ~84 ms per tick
    // At 120 BPM: quarter note ≈ 500 ms ≈ 6 ticks, so dur=5 → quarter
    // dur=1 → eighth (168ms), dur=3 → quarter (336ms), dur=7 → half (672ms)
    reg [12:0] tempo_cnt;
    wire tempo_tick = tick & (tempo_cnt == 13'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            tempo_cnt <= 13'd0;
        else if (ena && tick)
            tempo_cnt <= tempo_cnt + 13'd1;
    end

    // ----- melody ROM interface (7-bit addr for up to 128 notes) -----
    reg  [6:0] note_addr;
    wire [3:0] note_code;
    wire [3:0] note_dur;
    wire       melody_end;

    a_melody_rom rom_inst (
        .addr     (note_addr),
        .note     (note_code),
        .duration (note_dur),
        .done     (melody_end)
    );

    // ----- note decoder: 4-bit code → 8-bit divider (comb) -----
    reg [7:0] note_div;

    always @(*) begin
        case (note_code)
            4'd0:  note_div = 8'd0;    // REST
            4'd1:  note_div = 8'd198;  // B3   247 Hz
            4'd2:  note_div = 8'd186;  // C4   262 Hz
            4'd3:  note_div = 8'd166;  // D4   294 Hz
            4'd4:  note_div = 8'd157;  // D#4  311 Hz
            4'd5:  note_div = 8'd148;  // E4   330 Hz
            4'd6:  note_div = 8'd140;  // F4   349 Hz
            4'd7:  note_div = 8'd132;  // F#4  370 Hz
            4'd8:  note_div = 8'd125;  // G4   392 Hz
            4'd9:  note_div = 8'd118;  // G#4  415 Hz
            4'd10: note_div = 8'd111;  // A4   440 Hz
            4'd11: note_div = 8'd105;  // A#4  466 Hz
            4'd12: note_div = 8'd99;   // B4   494 Hz
            4'd13: note_div = 8'd93;   // C5   523 Hz
            4'd14: note_div = 8'd83;   // D5   587 Hz
            4'd15: note_div = 8'd74;   // E5   659 Hz
            default: note_div = 8'd0;
        endcase
    end

    // ----- sequencer state (1+7+4 = 12 DFF) -----
    reg       playing;
    reg [3:0] dur_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            playing   <= 1'b1;   // auto-play after reset
            note_addr <= 7'd0;
            dur_cnt   <= 4'd0;
        end else if (ena) begin
            if (btn_rise) begin
                // restart melody from the beginning
                playing   <= 1'b1;
                note_addr <= 7'd0;
                dur_cnt   <= 4'd0;
            end else if (playing && tempo_tick) begin
                if (melody_end) begin
                    if (sw_loop) begin
                        note_addr <= 7'd0;
                        dur_cnt   <= 4'd0;
                    end else begin
                        playing <= 1'b0;
                    end
                end else if (dur_cnt >= note_dur) begin
                    dur_cnt   <= 4'd0;
                    note_addr <= note_addr + 7'd1;
                end else begin
                    dur_cnt <= dur_cnt + 4'd1;
                end
            end
        end
    end

    // ----- tone generator (8+1 = 9 DFF) -----
    reg [7:0] tone_cnt;
    reg       tone_out;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tone_cnt <= 8'd0;
            tone_out <= 1'b0;
        end else if (ena && tick) begin
            if (note_div == 8'd0 || !playing) begin
                tone_cnt <= 8'd0;
                tone_out <= 1'b0;
            end else if (tone_cnt >= note_div) begin
                tone_cnt <= 8'd0;
                tone_out <= ~tone_out;
            end else begin
                tone_cnt <= tone_cnt + 8'd1;
            end
        end
    end

    // ----- output assignments -----
    assign uo_out[0]   = tone_out;           // square-wave audio
    assign uo_out[1]   = playing;            // playing indicator LED
    assign uo_out[7:2] = note_addr[5:0];     // current note index (debug)

    assign uio_out = 8'd0;
    assign uio_oe  = 8'd0;   // all bidirectional pins as inputs

    // List all unused inputs to prevent warnings
    wire _unused = &{ui_in[7:2], uio_in, note_addr[6], 1'b0};

endmodule

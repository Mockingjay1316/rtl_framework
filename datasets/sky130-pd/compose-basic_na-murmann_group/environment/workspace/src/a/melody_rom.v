/*
 * a_melody_rom.v — İstiklâl Marşı note table (first 2 stanzas)
 * Based on: kemancilar.net/istiklal-marsi-notalari/
 * Arrangement by Ali Rıfat Çağatay / Zeki Üngör, E minor, 120 BPM, 4/4
 *
 * Each entry: {note_code[3:0], duration[3:0]}
 *   note_code: 0=REST 1=B3 2=C4 3=D4 4=D#4 5=E4 6=F4 7=F#4
 *              8=G4 9=G#4 10=A4 11=A#4 12=B4 13=C5 14=D5 15=E5
 *   duration:  note plays for (duration+1) tempo ticks
 *              1 tick ≈ 125 ms at 50 MHz clock (tempo ≈ 120 BPM)
 *
 * Duration guide at 120 BPM (quarter = 500ms = 4 ticks):
 *   0 → 125ms (sixteenth)   1 → 250ms (eighth)
 *   3 → 500ms (quarter)     7 → 1000ms (half)
 *   15 → 2000ms (whole)
 */

`default_nettype none

module a_melody_rom (
    input  wire [6:0] addr,
    output reg  [3:0] note,
    output reg  [3:0] duration,
    output wire       done
);

    localparam MELODY_LEN = 7'd90;

    assign done = (addr >= MELODY_LEN);

    // Note name aliases
    localparam REST = 4'd0,
               B3   = 4'd1,
               C4   = 4'd2,
               D4   = 4'd3,
               Ds4  = 4'd4,   // D#4 / Eb4
               E4   = 4'd5,
               F4   = 4'd6,
               Fs4  = 4'd7,   // F#4
               G4   = 4'd8,
               Gs4  = 4'd9,   // G#4
               A4   = 4'd10,
               As4  = 4'd11,  // A#4 / Bb4
               B4   = 4'd12,
               C5   = 4'd13,
               D5   = 4'd14,
               E5   = 4'd15;

    always @(*) begin
        case (addr)
            // ================================================================
            // STANZA 1 (1. Kıta):
            //   "Korkma, sönmez bu şafaklarda yüzen al sancak;
            //    Sönmeden yurdumun üstünde tüten en son ocak.
            //    O benim milletimin yıldızıdır, parlayacak;
            //    O benimdir, o benim milletimindir ancak."
            //
            // Melody: Sİ Mİ FA# SOL RE# FA# Mİİİ — Mİ LA Sİ DO Sİ SOL# Sİ
            //         LAAA Sİ LA# Sİ — FA# FA# LA SOL RE# Mİ FA# SOL LA Sİ
            //         DO RE Mİ — İ.RE K.RE DO# Sİ LA SOOOL K.Sİ LA# Sİ —
            //         FA# K.Sİ İ.Sİ LA SOL FA# SOL Mİ — Mİİ RE DO Sİ LA SOL
            //         FA# Mİ Sİ Sİ Mİİİ
            // ================================================================

            // --- Line 1: "Korkma, sönmez bu şafaklarda yüzen al sancak" ---
            7'd0:  {note, duration} = {B4,   4'd3};   // "Kork-" (quarter)
            7'd1:  {note, duration} = {REST,  4'd0};   // "-ma!" breath
            7'd2:  {note, duration} = {E4,   4'd1};   // "Sön-"
            7'd3:  {note, duration} = {Fs4,  4'd1};   // "-mez"
            7'd4:  {note, duration} = {G4,   4'd3};   // "bu"
            7'd5:  {note, duration} = {Ds4,  4'd1};   // "şa-"
            7'd6:  {note, duration} = {Fs4,  4'd1};   // "-fak-"
            7'd7:  {note, duration} = {E4,   4'd7};   // "-lar-" (half, held)
            7'd8:  {note, duration} = {REST,  4'd0};   // articulation
            7'd9:  {note, duration} = {E4,   4'd1};   // "-da"
            7'd10: {note, duration} = {A4,   4'd1};   // "yü-"
            7'd11: {note, duration} = {B4,   4'd1};   // "-zen"
            7'd12: {note, duration} = {C5,   4'd3};   // "al"
            7'd13: {note, duration} = {B4,   4'd1};   // "san-"
            7'd14: {note, duration} = {Gs4,  4'd1};   // "-"
            7'd15: {note, duration} = {B4,   4'd1};   // "-cak"
            7'd16: {note, duration} = {A4,   4'd7};   // (held)
            7'd17: {note, duration} = {REST,  4'd0};   // articulation
            7'd18: {note, duration} = {B4,   4'd1};   //
            7'd19: {note, duration} = {As4,  4'd1};   //
            7'd20: {note, duration} = {B4,   4'd3};   //
            7'd21: {note, duration} = {REST,  4'd1};   // phrase break

            // --- Line 2: "Sönmeden yurdumun üstünde tüten en son ocak" ---
            7'd22: {note, duration} = {Fs4,  4'd1};   // "Sön-"
            7'd23: {note, duration} = {Fs4,  4'd1};   // "-me-"
            7'd24: {note, duration} = {A4,   4'd3};   // "-den"
            7'd25: {note, duration} = {G4,   4'd1};   // "yur-"
            7'd26: {note, duration} = {Ds4,  4'd1};   // "-du-mun"
            7'd27: {note, duration} = {E4,   4'd1};   // "üs-"
            7'd28: {note, duration} = {Fs4,  4'd1};   // "-tün-"
            7'd29: {note, duration} = {G4,   4'd1};   // "-de"
            7'd30: {note, duration} = {A4,   4'd1};   // "tü-"
            7'd31: {note, duration} = {B4,   4'd1};   // "-ten"
            7'd32: {note, duration} = {C5,   4'd1};   // "en"
            7'd33: {note, duration} = {D5,   4'd1};   // "son"
            7'd34: {note, duration} = {E5,   4'd3};   // "o-cak"
            7'd35: {note, duration} = {REST,  4'd1};   // phrase break

            // --- Line 3: "O benim milletimin yıldızıdır, parlayacak" ---
            7'd36: {note, duration} = {D5,   4'd1};   // "O"
            7'd37: {note, duration} = {D4,   4'd1};   // "be-"
            7'd38: {note, duration} = {D5,   4'd1};   // *octave jump*
            7'd39: {note, duration} = {B4,   4'd1};   // "-nim"
            7'd40: {note, duration} = {A4,   4'd3};   // "mil-"
            7'd41: {note, duration} = {G4,   4'd7};   // "-le-ti-min" (half)
            7'd42: {note, duration} = {REST,  4'd0};   // articulation
            7'd43: {note, duration} = {B3,   4'd1};   // "yıl-"
            7'd44: {note, duration} = {As4,  4'd1};   // "-dı-"
            7'd45: {note, duration} = {B4,   4'd3};   // "-zı-dır"
            7'd46: {note, duration} = {REST,  4'd1};   // breath

            // --- Line 4: "O benimdir, o benim milletimindir ancak" ---
            7'd47: {note, duration} = {Fs4,  4'd3};   // "O"
            7'd48: {note, duration} = {B3,   4'd1};   // "be-"
            7'd49: {note, duration} = {B4,   4'd1};   // "-nim-"
            7'd50: {note, duration} = {A4,   4'd1};   // "-dir"
            7'd51: {note, duration} = {G4,   4'd1};   // "o"
            7'd52: {note, duration} = {Fs4,  4'd1};   // "be-"
            7'd53: {note, duration} = {G4,   4'd1};   // "-nim"
            7'd54: {note, duration} = {E4,   4'd3};   // "mil-"
            7'd55: {note, duration} = {REST,  4'd0};   // articulation
            7'd56: {note, duration} = {E4,   4'd1};   // "-le-"
            7'd57: {note, duration} = {D5,   4'd1};   // "-ti-"
            7'd58: {note, duration} = {C5,   4'd1};   // "-min-"
            7'd59: {note, duration} = {B4,   4'd1};   // "-dir"
            7'd60: {note, duration} = {A4,   4'd1};   // "an-"
            7'd61: {note, duration} = {G4,   4'd1};   // "-"
            7'd62: {note, duration} = {Fs4,  4'd1};   // "-cak"
            7'd63: {note, duration} = {E4,   4'd3};   //
            7'd64: {note, duration} = {B4,   4'd1};   //
            7'd65: {note, duration} = {B4,   4'd1};   //
            7'd66: {note, duration} = {E4,   4'd7};   // (held, end of stanza 1)
            7'd67: {note, duration} = {REST,  4'd7};   // long break between stanzas

            // ================================================================
            // STANZA 2 (2. Kıta) — same melody, different lyrics:
            //   "Çatma, kurban olayım, çehreni ey nazlı hilal!
            //    Kahraman ırkıma bir gül; ne bu şiddet, bu celal?
            //    Ne bu giddet bu celal Sana olmaz dökülen kanlarımız;
            //    da hak-ka ta-pan milletimindir in istiklal."
            // ================================================================

            // --- Line 1 repeat ---
            7'd68: {note, duration} = {B4,   4'd3};
            7'd69: {note, duration} = {REST,  4'd0};
            7'd70: {note, duration} = {E4,   4'd1};
            7'd71: {note, duration} = {Fs4,  4'd1};
            7'd72: {note, duration} = {G4,   4'd3};
            7'd73: {note, duration} = {Ds4,  4'd1};
            7'd74: {note, duration} = {Fs4,  4'd1};
            7'd75: {note, duration} = {E4,   4'd7};
            7'd76: {note, duration} = {REST,  4'd0};
            7'd77: {note, duration} = {E4,   4'd1};
            7'd78: {note, duration} = {A4,   4'd1};
            7'd79: {note, duration} = {B4,   4'd1};
            7'd80: {note, duration} = {C5,   4'd3};
            7'd81: {note, duration} = {B4,   4'd1};
            7'd82: {note, duration} = {Gs4,  4'd1};
            7'd83: {note, duration} = {B4,   4'd1};
            7'd84: {note, duration} = {A4,   4'd7};
            7'd85: {note, duration} = {REST,  4'd0};
            7'd86: {note, duration} = {B4,   4'd1};
            7'd87: {note, duration} = {As4,  4'd1};
            7'd88: {note, duration} = {B4,   4'd3};
            7'd89: {note, duration} = {REST,  4'd15};  // end

            default: {note, duration} = {REST, 4'd15};
        endcase
    end

endmodule

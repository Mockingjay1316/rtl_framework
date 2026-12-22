`default_nettype none

module a_time_setting (
    input  wire [1:0] div,
    input  wire [2:0] time_sel,
    output reg  [31:0] WDTLOAD
);

    reg [31:0] tick_per_sec;

    always @(*) begin
        case (div)
            2'b00: tick_per_sec = 32_000_000;
            2'b01: tick_per_sec = 16_000_000;
            2'b10: tick_per_sec = 8_000_000;
            2'b11: tick_per_sec = 1_000_000;
            default: tick_per_sec = 1_000_000;
        endcase
    end

    always @(*) begin
        case (time_sel)
            3'b000: WDTLOAD = tick_per_sec / 10;
            3'b001: WDTLOAD = tick_per_sec;
            3'b010: WDTLOAD = tick_per_sec * 10;
            3'b011: WDTLOAD = tick_per_sec * 100;
            default: WDTLOAD = tick_per_sec;
        endcase
    end

endmodule
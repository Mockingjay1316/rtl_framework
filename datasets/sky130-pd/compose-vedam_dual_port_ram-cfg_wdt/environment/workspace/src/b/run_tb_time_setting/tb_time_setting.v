`timescale 1ns/1ps
`default_nettype none

module b_tb_time_setting;

    reg [1:0] div;
    reg [2:0] time_sel;
    wire [31:0] WDTLOAD;

    b_time_setting dut (
        .div(div),
        .time_sel(time_sel),
        .WDTLOAD(WDTLOAD)
    );

    reg [31:0] expected;
    reg [31:0] tick_per_sec;

    task calc_expected;
        begin
            case (div)
                2'b00: tick_per_sec = 32_000_000;
                2'b01: tick_per_sec = 16_000_000;
                2'b10: tick_per_sec = 8_000_000;
                2'b11: tick_per_sec = 1_000_000;
            endcase

            case (time_sel)
                3'b000: expected = tick_per_sec / 10;
                3'b001: expected = tick_per_sec;
                3'b010: expected = tick_per_sec * 10;
                3'b011: expected = tick_per_sec * 100;
                default: expected = tick_per_sec;
            endcase
        end
    endtask

    integer i, j;
    integer pass_count;
    integer fail_count;

    initial begin
        $display("=== TIME SETTING TEST START ===");

        pass_count = 0;
        fail_count = 0;

        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin

                div = i[1:0];
                time_sel = j[2:0];

                #1;
                calc_expected;

                if (WDTLOAD == expected) begin
                    pass_count = pass_count + 1;
                    $display("PASS div=%b time_sel=%b -> %0d",
                        div, time_sel, WDTLOAD);
                end else begin
                    fail_count = fail_count + 1;
                    $display("FAIL div=%b time_sel=%b -> got=%0d expected=%0d",
                        div, time_sel, WDTLOAD, expected);
                end
            end
        end

        $display("=================================");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("✅ ALL TEST PASS");
        else
            $display("❌ TEST FAIL");

        $finish;
    end

endmodule
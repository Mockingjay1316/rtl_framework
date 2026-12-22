`timescale 1ns/1ps
`default_nettype none

module b_tb_wdt_level_bug;

    reg clk;
    reg rst_n;
    reg WDTEN;
    reg WDTFEED;
    reg tick;

    wire WDTTO;

    b_WDT32_core dut (
        .clk(clk),
        .rst_n(rst_n),
        .WDTEN(WDTEN),
        .WDTLOAD(10),
        .WDTFEED(WDTFEED),
        .tick(tick),
        .WDTTO(WDTTO)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    reg [31:0] prev_WDTMR;
    integer dec_count;

    initial begin
        $display("=== TEST LEVEL BUG START ===");

        rst_n = 0;
        WDTEN = 1;
        WDTFEED = 0;
        tick = 0;

        #20 rst_n = 1;

        prev_WDTMR = dut.WDTMR;
        dec_count = 0;

        repeat (5) begin
            tick = 1;

            
            repeat (5) begin
                @(posedge clk);
                if (dut.WDTMR < prev_WDTMR) begin
                    dec_count = dec_count + 1;
                    $display("Time=%0t BUG: WDTMR decreased! %0d -> %0d",
                        $time, prev_WDTMR, dut.WDTMR);
                end
                prev_WDTMR = dut.WDTMR;
            end

            tick = 0;
            #50;
        end

        $display("Total decrement while tick HIGH = %0d", dec_count);

        if (dec_count > 5) begin
            $display("❌ FAIL: decremented multiple times when tick=1");
        end else begin
            $display("✅ PASS");
        end

        $finish;
    end

endmodule
`timescale 1ns/1ps
`default_nettype none

module a_tb_wdt_pulse_ok;

    reg clk;
    reg rst_n;
    reg WDTEN;
    reg WDTFEED;
    reg tick;

    wire WDTTO;

    localparam WDTLOAD = 10;

    a_WDT32_core dut (
        .clk(clk),
        .rst_n(rst_n),
        .WDTEN(WDTEN),
        .WDTLOAD(WDTLOAD),
        .WDTFEED(WDTFEED),
        .tick(tick),
        .WDTTO(WDTTO)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    reg [31:0] prev_WDTMR;
    integer dec_count;
    integer pulse_count;

    initial begin
        $display("=== TEST PULSE OK START ===");

        rst_n = 0;
        WDTEN = 1;
        WDTFEED = 0;
        tick = 0;

        #20 rst_n = 1;

        prev_WDTMR = dut.WDTMR;
        dec_count = 0;
        pulse_count = 0;

        repeat (10) begin
            
            @(posedge clk);
            tick = 1;
            pulse_count = pulse_count + 1;

            @(posedge clk);
            tick = 0;

            
            @(posedge clk);

            
            if (dut.WDTMR == prev_WDTMR - 1) begin
                dec_count = dec_count + 1;
                $display("Time=%0t OK: decrement %0d -> %0d",
                    $time, prev_WDTMR, dut.WDTMR);
            end
            
            else if (prev_WDTMR == 1 && dut.WDTMR == WDTLOAD) begin
                dec_count = dec_count + 1;
                $display("Time=%0t OK: TIMEOUT + RELOAD %0d -> %0d",
                    $time, prev_WDTMR, dut.WDTMR);
            end
            else begin
                $display("Time=%0t ❌ ERROR: %0d -> %0d",
                    $time, prev_WDTMR, dut.WDTMR);
            end

            prev_WDTMR = dut.WDTMR;
        end

        $display("Pulse count = %0d, Decrement count = %0d",
            pulse_count, dec_count);

        if (dec_count == pulse_count) begin
            $display("✅ PASS: correct behavior (decrement + reload)");
        end else begin
            $display("❌ FAIL: incorrect processing count");
        end

        $finish;
    end

endmodule
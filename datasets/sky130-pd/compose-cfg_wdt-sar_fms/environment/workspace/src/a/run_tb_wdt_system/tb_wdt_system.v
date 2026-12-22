`timescale 1ns/1ps
`default_nettype none

module a_tb_wdt_system;

    reg clk;
    reg rst_n;
    reg WDTEN;
    reg WDTFEED;
    reg [1:0] div;

    wire tick;
    wire WDTTO;

    localparam WDTLOAD = 10;

    
    a_clk_div u_clk_div (
        .clk(clk),
        .rst_n(rst_n),
        .div(div),
        .tick(tick)
    );

    a_WDT32_core u_wdt (
        .clk(clk),
        .rst_n(rst_n),
        .WDTEN(WDTEN),
        .WDTLOAD(WDTLOAD),
        .WDTFEED(WDTFEED),
        .tick(tick),
        .WDTTO(WDTTO)
    );

    
    initial clk = 0;
    always #7.8125 clk = ~clk; 

    
    reg tick_d;
    reg [31:0] prev_WDTMR;

    integer tick_count;
    integer action_count;
    integer timeout_count;

    initial begin
        $display("=== WDT SYSTEM TEST (64MHz) START ===");

        rst_n = 0;
        WDTEN = 1;
        WDTFEED = 0;
        div = 2'b00; 

        #50 rst_n = 1;

        tick_d = 0;
        prev_WDTMR = WDTLOAD;

        tick_count = 0;
        action_count = 0;
        timeout_count = 0;

        
        repeat (120) begin
            @(posedge clk);

            
            if (tick && !tick_d) begin
                tick_count = tick_count + 1;

                
                @(posedge clk);

                
                if (u_wdt.WDTMR == prev_WDTMR - 1) begin
                    action_count = action_count + 1;
                    $display("Time=%0t TICK[%0d]: DEC %0d -> %0d",
                        $time, tick_count, prev_WDTMR, u_wdt.WDTMR);
                end
                else if (prev_WDTMR == 1 && u_wdt.WDTMR == WDTLOAD) begin
                    action_count = action_count + 1;
                    timeout_count = timeout_count + 1;
                    $display("Time=%0t TICK[%0d]: TIMEOUT + RELOAD",
                        $time, tick_count);
                end
                else begin
                    $display("Time=%0t ❌ ERROR: %0d -> %0d",
                        $time, prev_WDTMR, u_wdt.WDTMR);
                end

                prev_WDTMR = u_wdt.WDTMR;
            end

            tick_d <= tick;
        end

        
        $display("=================================");
        $display("Total tick     = %0d", tick_count);
        $display("Total action   = %0d", action_count);
        $display("Total timeout  = %0d", timeout_count);

        if (action_count == tick_count)
            $display("✅ PASS: system works correctly @64MHz");
        else
            $display("❌ FAIL: mismatch tick vs action");

        $finish;
    end

    
    always @(posedge clk) begin
        if (tick)
            $display("MONITOR: t=%0t | tick=1 | WDTMR=%0d | WDTTO=%b",
                $time, u_wdt.WDTMR, WDTTO);
    end

endmodule
`timescale 1ns/1ps
`default_nettype none

module a_tb_check_access;

    reg clk;
    reg rst_n;
    reg [7:0] uio_in;
    reg [1:0] pwd_sel;

    wire WDTFEED;
    wire AE;

    
    a_check_access dut (
        .clk(clk),
        .rst_n(rst_n),
        .uio_in(uio_in),
        .pwd_sel(pwd_sel),
        .WDTFEED(WDTFEED),
        .AE(AE)
    );

    
    always #5 clk = ~clk;

    
    integer total_cnt = 0;
    integer pass_cnt  = 0;

    
    
    
    task do_check;
        input exp_feed;
        input exp_ae;
        begin
            total_cnt = total_cnt + 1;
            #1; 
            if (WDTFEED === exp_feed && AE === exp_ae) begin
                pass_cnt = pass_cnt + 1;
                $display("[PASS] t=%0t | SEL=%b | IN=%b | DUT_FIB=%d | F=%b AE=%b", 
                          $time, pwd_sel, uio_in, dut.fib, WDTFEED, AE);
            end else begin
                $display("[FAIL] t=%0t | SEL=%b | IN=%b | DUT_FIB=%d | Expected(F=%b AE=%b) Got(F=%b AE=%b)", 
                          $time, pwd_sel, uio_in, dut.fib, exp_feed, exp_ae, WDTFEED, AE);
            end
        end
    endtask

    
    
    
    initial begin
        
        clk = 0;
        rst_n = 0;
        uio_in = 0;
        pwd_sel = 0;

        
        repeat(2) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
        $display("\n--- SYSTEM RESET DONE ---\n");

        
        
        
        $display("Testing Mode 00: Direct Access...");
        pwd_sel = 2'b00;
        uio_in  = 8'b0000_0001; do_check(1, 0); 
        uio_in  = 8'b1111_1110; do_check(0, 0); 
        @(posedge clk);

        
        
        
        $display("\nTesting Mode 01: Static Password (Default=86)...");
        pwd_sel = 2'b01;
        
        
        uio_in = 8'b1010_1101; do_check(1, 0);
        
        
        uio_in = 8'b0000_0001; do_check(0, 1);
        
        
        uio_in = 8'b0000_0000; do_check(0, 0);
        @(posedge clk);

        
        
        
        $display("\nTesting Mode 11: Fibonacci Sequence...");
        pwd_sel = 2'b11;

        
        
        repeat (10) begin
            @(negedge clk); 
            uio_in = {dut.fib, 1'b1}; 
            do_check(1, 0);
            
            uio_in = {~dut.fib, 1'b1}; 
            do_check(0, 1);
            
            @(posedge clk); 
        end

        
        
        
        $display("\n==================================");
        $display("FINAL REPORT");
        $display("TOTAL TESTS: %0d", total_cnt);
        $display("PASSED     : %0d", pass_cnt);
        $display("FAILED     : %0d", total_cnt - pass_cnt);
        $display("==================================\n");
        
        $finish;
    end

endmodule
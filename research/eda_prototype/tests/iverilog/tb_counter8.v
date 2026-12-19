`timescale 1ns/1ps
module tb_counter8;
    reg clk = 0, rst_n = 0, en = 0;
    wire [7:0] count; wire tc;
    counter8 dut(.clk(clk), .rst_n(rst_n), .en(en), .count(count), .tc(tc));
    always #5 clk = ~clk;
    integer errors = 0;
    initial begin
        $dumpfile("tb_counter8.vcd"); $dumpvars(0, tb_counter8);
        #12 rst_n = 1;
        @(negedge clk) en = 1;
        repeat (255) @(negedge clk);
        if (count !== 8'hFF || tc !== 1'b1) begin errors = errors + 1; $display("FAIL: count=%h tc=%b", count, tc); end
        @(negedge clk);
        if (count !== 8'h00 || tc !== 1'b0) begin errors = errors + 1; $display("FAIL wrap: count=%h", count); end
        en = 0; repeat (3) @(negedge clk);
        if (count !== 8'h00) begin errors = errors + 1; $display("FAIL hold: count=%h", count); end
        if (errors == 0) $display("PASS"); else $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule

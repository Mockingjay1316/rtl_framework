`timescale 1ns/1ps
`default_nettype none

module a_tb_clk_div;

    reg clk;
    reg rst_n;
    reg [1:0] div;
    wire tick;

    
    a_clk_div uut (
        .clk(clk),
        .rst_n(rst_n),
        .div(div),
        .tick(tick)
    );

    
    initial clk = 0;
    always #7.8125 clk = ~clk;

    
    real t_prev, t_now, period;

    always @(posedge tick) begin
        t_now = $realtime;
        period = t_now - t_prev;
        t_prev = t_now;

        if (t_prev > 0) begin
            $display("Time=%0t ns | div=%b | period=%0f ns | freq=%0f MHz",
                     $time, div, period, 1000.0/period);
        end
    end

    
    initial begin
        $dumpfile("tb_clk_div.vcd");
        $dumpvars(0, a_tb_clk_div);

        rst_n = 0;
        div   = 2'b00;

        #50 rst_n = 1;

        #500 div = 2'b00;
        #1000 div = 2'b01;
        #1000 div = 2'b10;
        #2000 div = 2'b11;

        #3000;
        $finish;
    end

endmodule
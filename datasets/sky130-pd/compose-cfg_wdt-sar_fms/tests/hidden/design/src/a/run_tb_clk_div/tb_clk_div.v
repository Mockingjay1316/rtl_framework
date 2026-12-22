`timescale 1ns/1ps
`default_nettype none

module a_tb_clk_div;

    reg clk;
    reg rst_n;
    reg [1:0] div;
    wire tick;

    a_clk_div dut (
        .clk(clk),
        .rst_n(rst_n),
        .div(div),
        .tick(tick)
    );

    
    initial clk = 0;
    always #7.8125 clk = ~clk;

    integer last_tick_time;
    integer period;

    initial begin
        $dumpfile("tb_clk_div.vcd");
        $dumpvars(0, a_tb_clk_div);

        rst_n = 0;
        div = 0;
        #100;
        rst_n = 1;

        last_tick_time = 0;

        repeat (50) begin
            @(posedge tick);
            if (last_tick_time != 0) begin
                period = $time - last_tick_time;
                $display("Time=%0t | div=%b | tick_period=%0d ns | freq=%f MHz",
                    $time, div, period, 1000.0/period);
            end
            last_tick_time = $time;
        end

        div = 2'b01;
        repeat (30) @(posedge tick);

        div = 2'b10;
        repeat (30) @(posedge tick);

        div = 2'b11;
        repeat (30) @(posedge tick);

        $finish;
    end

endmodule
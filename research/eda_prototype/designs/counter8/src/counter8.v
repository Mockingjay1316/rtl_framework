// 8-bit up counter with synchronous enable, async active-low reset and terminal-count flag
module counter8 (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,
    output reg  [7:0] count,
    output wire       tc
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= 8'd0;
        else if (en)
            count <= count + 8'd1;
    end
    assign tc = (count == 8'hFF);
endmodule

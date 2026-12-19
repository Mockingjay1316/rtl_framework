module counter8_fv (input clk, input rst_n, input en);
    wire [7:0] count; wire tc;
    counter8 dut(.clk(clk), .rst_n(rst_n), .en(en), .count(count), .tc(tc));
    reg init = 1;
    always @(posedge clk) init <= 0;
    always @(*) if (init) assume(!rst_n);
    reg [7:0] prev; reg prev_valid = 0;
    always @(posedge clk) begin prev <= count; prev_valid <= rst_n; end
    always @(*) begin
        assert(tc == (count == 8'hFF)); assert(count != 8'd5); // deliberately false
    end
    always @(posedge clk) if (prev_valid && rst_n && $past(rst_n) && $past(en)) assert(count == prev + 8'd1);
    always @(posedge clk) if (prev_valid && rst_n && $past(rst_n) && !$past(en)) assert(count == prev);
endmodule

module a_clk_div (
    input  wire clk,
    input  wire rst_n,
    input  wire [1:0] div,
    output reg tick
);

    reg [5:0] cnt;
    reg sel, sel_d;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt   <= 0;
            sel   <= 0;
            sel_d <= 0;
            tick  <= 0;
        end else begin
            cnt <= cnt + 1;

            case (div)
                2'b00: sel <= cnt[0];
                2'b01: sel <= cnt[1];
                2'b10: sel <= cnt[2];
                2'b11: sel <= cnt[5];
            endcase

            sel_d <= sel;
            tick  <= sel & ~sel_d; 
        end
    end

endmodule
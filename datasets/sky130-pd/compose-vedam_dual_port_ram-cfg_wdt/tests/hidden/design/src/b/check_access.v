`default_nettype none

module b_check_access (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  pwd_feed,     // [0]=feed, [7:1]=password
    input  wire [1:0]  pwd_sel,

    output reg         WDTFEED,
    output reg         AE
);

    wire feed_in;
    wire [6:0] pwd_in;

    assign feed_in = pwd_feed[0];
    assign pwd_in  = pwd_feed[7:1];

    // default password
    wire [6:0] default_pwd = 7'b1010_110;

    // =========================
    // Fibonacci generator
    // =========================
    reg [6:0] fib_prev, fib;
    wire [7:0] fib_sum;

    assign fib_sum = {1'b0, fib} + {1'b0, fib_prev};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fib_prev <= 7'd0;
            fib      <= 7'd1;
        end else begin
            if (fib_sum > 8'd89) begin
                fib_prev <= 7'd0;
                fib      <= 7'd1;
            end else begin
                fib_prev <= fib;
                fib      <= fib_sum[6:0];
            end
        end
    end

    // =========================
    // Access control logic
    // =========================
    always @(*) begin
        WDTFEED = 1'b0;
        AE      = 1'b0;

        case (pwd_sel)

            2'b00, 2'b10: begin
                WDTFEED = feed_in;
                AE      = 1'b0;
            end

            2'b01: begin
                if (feed_in && (pwd_in == default_pwd)) begin
                    WDTFEED = 1'b1;
                    AE      = 1'b0;
                end else begin
                    WDTFEED = 1'b0;
                    AE      = feed_in;
                end
            end

            2'b11: begin
                if (feed_in && (pwd_in == fib)) begin
                    WDTFEED = 1'b1;
                    AE      = 1'b0;
                end else begin
                    WDTFEED = 1'b0;
                    AE      = feed_in;
                end
            end

            default: begin
                WDTFEED = 1'b0;
                AE      = 1'b0;
            end

        endcase
    end

endmodule
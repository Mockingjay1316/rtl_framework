`default_nettype none

module b_configurable_mac (
    input  wire        clk,
    input  wire        rst,
    input  wire        enable,
    input  wire        mode,
    input  wire [7:0]  A,
    input  wire [7:0]  B,
    output reg  [31:0] accum,
    output wire [15:0] selected_product
);

    wire [15:0] exact_product;
    wire [15:0] approx_product;

    b_exact_multiplier u_exact (
        .A(A),
        .B(B),
        .P(exact_product)
    );

    b_proposed_mul1_candidate u_approx (
        .A(A),
        .B(B),
        .P(approx_product)
    );

    assign selected_product =
        mode ? approx_product : exact_product;

    always @(posedge clk) begin
        if (rst)
            accum <= 32'd0;
        else if (enable)
            accum <= accum + {16'd0, selected_product};
    end

endmodule

module b_exact_multiplier (
    input  wire [7:0]  A,
    input  wire [7:0]  B,
    output wire [15:0] P
);

    assign P = A * B;

endmodule

module b_proposed_mul1_candidate (
    input  wire [7:0]  A,
    input  wire [7:0]  B,
    output wire [15:0] P
);

    wire [15:0] exact_product;

    assign exact_product = A * B;

    // Round to nearest multiple of 16
    assign P = (exact_product + 16'd8) & 16'hFFF0;

endmodule

`default_nettype wire

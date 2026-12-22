`default_nettype none

module a_tt_um_vaishnavipatil5_configurable_multiplier_mac (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // =========================================
    // INPUT CONTROL MAPPING
    // =========================================
    //
    // ui_in[7:0]  = Operand data
    //
    // uio_in[0]   = Operand select: 0=A, 1=B
    // uio_in[1]   = Load operand (one clock pulse)
    // uio_in[2]   = Mode: 0=Exact, 1=Approximate
    // uio_in[3]   = Accumulate enable (one clock pulse)
    // uio_in[4]   = Accumulator reset (active high)
    // uio_in[5]   = Output select: 0=Product, 1=Accumulator
    // uio_in[7:6] = Output byte select
    //
    // =========================================

    reg [7:0] operand_a;
    reg [7:0] operand_b;

    wire rst;
    wire mode;
    wire load_operand;
    wire accumulate_enable;

    assign rst = (~rst_n) | uio_in[4];

    assign mode = uio_in[2];
    assign load_operand = uio_in[1];
    assign accumulate_enable = uio_in[3];

    // =========================================
    // OPERAND REGISTERS
    // =========================================

   always @(posedge clk) begin
    if (!rst_n) begin
        operand_a <= 8'd0;
        operand_b <= 8'd0;
    end
    else if (load_operand) begin
        if (uio_in[0] == 1'b0)
            operand_a <= ui_in;
        else
            operand_b <= ui_in;
    end
end

    // =========================================
    // CONFIGURABLE MAC
    // =========================================

    wire [31:0] accum;
    wire [15:0] selected_product;

    a_configurable_mac mac_core (
        .clk(clk),
        .rst(rst),
        .enable(accumulate_enable),
        .mode(mode),
        .A(operand_a),
        .B(operand_b),
        .accum(accum),
        .selected_product(selected_product)
    );

    // =========================================
    // OUTPUT BYTE SELECTION
    // =========================================

    reg [7:0] output_data;

    always @(*) begin
        if (uio_in[5] == 1'b0) begin
            // Product output
            case (uio_in[7:6])
                2'b00: output_data = selected_product[7:0];
                2'b01: output_data = selected_product[15:8];
                default: output_data = 8'd0;
            endcase
        end
        else begin
            // Accumulator output
            case (uio_in[7:6])
                2'b00: output_data = accum[7:0];
                2'b01: output_data = accum[15:8];
                2'b10: output_data = accum[23:16];
                2'b11: output_data = accum[31:24];
            endcase
        end
    end

    assign uo_out = output_data;

    // Bidirectional pins used only as inputs
    assign uio_out = 8'b00000000;
    assign uio_oe  = 8'b00000000;

    wire _unused;
    assign _unused = &{ena, 1'b0};

endmodule

`default_nettype wire

//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.10.2026 11:08:45
// Design Name: 
// Module Name: b_prefix_adder
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
module b_prefix_adder #(parameter ancho = 8)
(
    input  logic [ancho-1:0] a,
    input  logic [ancho-1:0] b,
    input  logic             cin,
    output logic [ancho-1:0] sum,
    output logic             cout
);
    localparam estados = $clog2(ancho);

    // Flat 1D vectors avoid Yosys memory notices and Icarus 2D packed limitations;
    // split_var lets Verilator analyze each prefix stage independently (no UNOPTFLAT).
    logic [(estados+1)*ancho-1:0] g /* verilator split_var */;
    logic [(estados+1)*ancho-1:0] p /* verilator split_var */;
    logic [ancho:0]               c;

    // Stage 0: bit-level generate and propagate
    assign g[ancho-1:0] = a & b;
    assign p[ancho-1:0] = a ^ b;

    // Kogge-Stone prefix tree stages
    genvar s, i;
    generate
        for (s = 0; s < estados; s = s + 1) begin : gen_estados
            localparam int offset = (1 << s);
            for (i = 0; i < ancho; i = i + 1) begin : gen_bits
                if (i >= offset) begin : gen_black
                    assign g[(s+1)*ancho + i] = g[s*ancho + i] | (p[s*ancho + i] & g[s*ancho + i - offset]);
                    assign p[(s+1)*ancho + i] = p[s*ancho + i] & p[s*ancho + i - offset];
                end else begin : gen_buf
                    assign g[(s+1)*ancho + i] = g[s*ancho + i];
                    assign p[(s+1)*ancho + i] = p[s*ancho + i];
                end
            end
        end
    endgenerate

    // Final carry and sum
    assign c[0] = cin;
    generate
        for (i = 0; i < ancho; i = i + 1) begin : gen_sum
            assign c[i+1] = g[estados*ancho + i] | (p[estados*ancho + i] & cin);
            assign sum[i] = p[i] ^ c[i];
        end
    endgenerate

    assign cout = c[ancho];

endmodule
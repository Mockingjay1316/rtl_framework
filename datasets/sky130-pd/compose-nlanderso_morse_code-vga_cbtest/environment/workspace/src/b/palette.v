`default_nettype none
module b_palette (
    input  wire [2:0] color_index,
    output wire [5:0] rrggbb
);

  reg [5:0] b_palette[7:0];

  initial begin
    b_palette[0] = 6'b111000;
    b_palette[1] = 6'b110110;  
    b_palette[2] = 6'b101101; 
    b_palette[3] = 6'b111000;  
    b_palette[4] = 6'b110011;  
    b_palette[5] = 6'b011111;   
    b_palette[6] = 6'b001011;  
    b_palette[7] = 6'b000000;  // black
  end

  assign rrggbb = b_palette[color_index];

endmodule

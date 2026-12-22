// Temporal coincidence detector - single-bit outputs.
// Outputs pulse high each clock cycle the corresponding input condition holds.
//   A  : only X2 high
//   B  : only X1 high
//   C1, C2 : both X1 and X2 high (coincidence)
`define b_default_netname none

module b_ABC
(
	input  clk,
	input  enable,
	input  reset,
	input  X1,
	input  X2,
	output reg A,
	output reg B,
	output reg C1,
	output reg C2
);

	always @ (posedge clk)
	begin
		if (reset) begin
			A  <= 0;
			B  <= 0;
			C1 <= 0;
			C2 <= 0;
		end else if (enable) begin
			A  <= (!X1 &&  X2);
			B  <= ( X1 && !X2);
			C1 <= ( X1 &&  X2);
			C2 <= ( X1 &&  X2);
		end
	end

endmodule


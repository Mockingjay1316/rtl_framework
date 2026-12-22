
`default_nettype    none

module a_WDT32_core (
		input wire          clk,
		input wire          rst_n,
		input wire          WDTEN, // = 1 Enable
		input wire [31:0]   WDTLOAD, //Reload Value
		input wire			WDTFEED,
		input wire			tick,

		output reg         WDTTO //TimeOut
		//output reg [31:0]   WDTMR //Timer

);

	//assign	WDTTO = WDTEN & (WDTMR == 32'd0);
	// WDTimer
reg [31:0]   WDTMR;
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        WDTMR <= 32'd0;  
        WDTTO <= 1'b0;
    end
    else begin
        if (tick) begin
            if(WDTEN == 1'b0)
                WDTMR <= WDTLOAD;
            else if (WDTFEED == 1'b1)
                WDTMR <= WDTLOAD;
            else if(WDTMR == 32'd1) begin
                WDTMR <= WDTLOAD;
                WDTTO <= 1'b1;
            end
            else begin
                WDTMR <= WDTMR - 1;
                WDTTO <= 1'b0;
            end
        end
        else begin
            WDTTO <= 1'b0; 
        end
    end
end

endmodule

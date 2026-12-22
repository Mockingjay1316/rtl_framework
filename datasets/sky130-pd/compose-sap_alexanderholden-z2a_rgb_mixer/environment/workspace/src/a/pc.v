module a_programcounter(
    input  wire        C_P,        // increment enable
    input  wire        nCLK,       // active-low clock
    input  wire        rst_n,       // active-low clear
    input  wire        E_P,        // enable output to bus
    input  wire [3:0]  pc_bus_in,  // input bus (optional for top-level)
    output wire [7:0]  pc_bus_out  // 8-bit bus output
);

    reg [3:0] programcounter_reg = 4'b0;

    // Counter process
    always @(negedge nCLK or negedge rst_n) begin
        if (!rst_n)
            programcounter_reg <= 4'b0;
        else if (C_P)
            programcounter_reg <= programcounter_reg + 1;
    end

    // Output with zero-extended upper bits
    assign pc_bus_out = {4'b0000, programcounter_reg};

endmodule
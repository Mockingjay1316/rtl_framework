`ifndef a_CONSTANTS_VH
`define a_CONSTANTS_VH

// ALU operation codes
`define a_ALL_ZERO            5'b00000
`define a_OUTPUT_A            5'b00001
`define a_OUTPUT_NOT_A        5'b10001
`define a_OUTPUT_A_AND_B      5'b01000
`define a_OUTPUT_A_OR_B       5'b01001
`define a_OUTPUT_A_XOR_B      5'b01010
`define a_OUTPUT_A_PLUS_B     5'b01011
`define a_OUTPUT_A_MINUS_B    5'b01100

// Bit width definitions
`define a_DATA_WIDTH 8
`define a_MUX_WIDTH 3
`define a_CONTROL_WIDTH 5

// ALU status flag
`define a_DEFAULT_FLAG 2'b00
`define a_ZERO_FLAG 2'b01
`define a_NEGATIVE_FLAG 2'b10
`define a_OVERFLOW_FLAG 2'b11

// ALU overflow flag
`define a_NO_OVERFLOW 1'b0
`define a_OVERFLOW 1'b1
`define a_NO_BOROROW 1'b0
`define a_BORROW  1'b1

`define a_CARRY_BORROW_OUT_BIT 7

`endif
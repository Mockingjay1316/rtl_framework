`ifndef b_CONSTANTS_VH
`define b_CONSTANTS_VH

// ALU operation codes
`define b_ALL_ZERO            5'b00000
`define b_OUTPUT_A            5'b00001
`define b_OUTPUT_NOT_A        5'b10001
`define b_OUTPUT_A_AND_B      5'b01000
`define b_OUTPUT_A_OR_B       5'b01001
`define b_OUTPUT_A_XOR_B      5'b01010
`define b_OUTPUT_A_PLUS_B     5'b01011
`define b_OUTPUT_A_MINUS_B    5'b01100

// Bit width definitions
`define b_DATA_WIDTH 8
`define b_MUX_WIDTH 3
`define b_CONTROL_WIDTH 5

// ALU status flag
`define b_DEFAULT_FLAG 2'b00
`define b_ZERO_FLAG 2'b01
`define b_NEGATIVE_FLAG 2'b10
`define b_OVERFLOW_FLAG 2'b11

// ALU overflow flag
`define b_NO_OVERFLOW 1'b0
`define b_OVERFLOW 1'b1
`define b_NO_BOROROW 1'b0
`define b_BORROW  1'b1

`define b_CARRY_BORROW_OUT_BIT 7

`endif
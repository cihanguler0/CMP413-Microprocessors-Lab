// alu.v
// Assignment 10 - CG-8 processor: the ALU, shared by both designs.
// It only does the work; the CPU decides when to keep the flags.

`timescale 1ns/1ps

module alu (
    input  [3:0] op,      // the opcode of the instruction
    input  [7:0] a,       // first operand (Rd)
    input  [7:0] b,       // second operand (Rs)
    output [7:0] y,       // result
    output       carry    // carry out of ADD, borrow of SUB
);

    reg [8:0] wide;       // one extra bit for the carry

    always @(*) begin
        case (op)
            4'h2:    wide = {1'b0, b};        // MOV: pass Rs
            4'h3:    wide = {1'b0, a} + b;    // ADD
            4'h4:    wide = {1'b0, a} - b;    // SUB, bit 8 = borrow
            4'h5:    wide = {1'b0, a & b};    // AND
            4'h6:    wide = {1'b0, a | b};    // OR
            4'h7:    wide = {1'b0, a ^ b};    // XOR
            default: wide = {1'b0, b};
        endcase
    end

    assign y     = wide[7:0];
    assign carry = wide[8];

endmodule

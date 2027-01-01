// regfile.v
// Assignment 10 - CG-8 processor: four 8-bit registers R0-R3,
// two read ports and one write port. Shared by both designs.

`timescale 1ns/1ps

module regfile (
    input        clk,
    input        rst,
    input  [1:0] ra,      // read port A: register number
    input  [1:0] rb,      // read port B: register number
    output [7:0] da,      // value of register ra
    output [7:0] db,      // value of register rb
    input        we,      // write enable
    input  [1:0] wa,      // register to write
    input  [7:0] wd       // value to write
);

    reg [7:0] r [0:3];

    assign da = r[ra];    // reads are combinational
    assign db = r[rb];

    always @(posedge clk) begin
        if (rst) begin
            r[0] <= 8'h00;
            r[1] <= 8'h00;
            r[2] <= 8'h00;
            r[3] <= 8'h00;
        end else if (we) begin
            r[wa] <= wd;
        end
    end

endmodule

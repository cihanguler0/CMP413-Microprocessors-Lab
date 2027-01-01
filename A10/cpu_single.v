// cpu_single.v
// Assignment 10 - CG-8 processor, single-cycle design.
// Every instruction takes one clock. Program memory and data memory
// are separate (Harvard), because one cycle reads both an instruction
// and data. The memories are outside the core (in the testbench).

`timescale 1ns/1ps

module cpu_single (
    input            clk,
    input            rst,
    // program memory: the byte at PC and the byte after it
    output     [7:0] pc_out,
    input      [7:0] ibyte0,
    input      [7:0] ibyte1,
    // data memory
    output     [7:0] daddr,
    input      [7:0] drdata,
    output     [7:0] dwdata,
    output           dwe,
    // I/O ports
    input      [7:0] in_port,
    output reg [7:0] out_port,
    output           out_we,      // 1 in the cycle an OUT runs
    output reg       halted
);

    reg  [7:0] pc;
    reg        zf, cf;            // flags: zero, carry

    // --- Decode the first byte: oooo ddss ---
    wire [3:0] op = ibyte0[7:4];
    wire [1:0] rd = ibyte0[3:2];
    wire [1:0] rs = ibyte0[1:0];
    wire [7:0] k  = ibyte1;       // constant or address

    wire two_bytes = (op == 4'h1) || (op == 4'h8) || (op == 4'h9) ||
                     (op == 4'hA) || (op == 4'hB) || (op == 4'hC);
    wire is_alu    = (op >= 4'h3) && (op <= 4'h7);

    // --- Registers and ALU ---
    wire [7:0] vd, vs;            // values of Rd and Rs
    wire [7:0] alu_y;
    wire       alu_c;
    reg  [7:0] wd;                // value written back to Rd
    reg        reg_we;

    regfile regs (.clk(clk), .rst(rst), .ra(rd), .rb(rs), .da(vd), .db(vs),
                  .we(reg_we), .wa(rd), .wd(wd));
    alu     u_alu (.op(op), .a(vd), .b(vs), .y(alu_y), .carry(alu_c));

    // --- Data memory ---
    assign daddr  = (op == 4'h0) ? vs : k;   // LDR uses Rs, LD/ST use k
    assign dwdata = vs;
    assign dwe    = (op == 4'h9) && !halted;

    // --- Write back ---
    always @(*) begin
        reg_we = !halted;
        case (op)
            4'h0:    wd = drdata;                // LDR Rd,[Rs]
            4'h1:    wd = k;                     // LDI Rd,k
            4'h2:    wd = vs;                    // MOV Rd,Rs
            4'h8:    wd = drdata;                // LD  Rd,[k]
            4'hD:    wd = in_port;               // IN  Rd
            default: begin
                wd = alu_y;                      // ADD .. XOR
                reg_we = !halted && is_alu;
            end
        endcase
    end

    // --- Next PC ---
    wire [7:0] pc_step = pc + (two_bytes ? 8'd2 : 8'd1);
    wire take_jump = (op == 4'hA) || (op == 4'hB && zf) || (op == 4'hC && !zf);
    wire [7:0] pc_next = take_jump ? k : pc_step;

    assign pc_out = pc;
    assign out_we = (op == 4'hE) && !halted;

    always @(posedge clk) begin
        if (rst) begin
            pc <= 8'h00;  zf <= 1'b0;  cf <= 1'b0;
            out_port <= 8'h00;  halted <= 1'b0;
        end else if (!halted) begin
            if (op == 4'hF)
                halted <= 1'b1;                  // HLT: PC stays
            else
                pc <= pc_next;
            if (is_alu)
                zf <= (alu_y == 8'h00);
            if (op == 4'h3 || op == 4'h4)
                cf <= alu_c;
            if (op == 4'hE)
                out_port <= vs;                  // OUT Rs
        end
    end

endmodule

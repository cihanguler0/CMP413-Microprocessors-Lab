// cpu_multi.v
// Assignment 10 - CG-8 processor, multi-cycle design.
// One shared memory (von Neumann, like the 80286) and a state machine:
// FETCH -> (FETCH2) -> EXEC -> (MEM). Each state does one memory access
// at most, so each clock is shorter than in the single-cycle design.

`timescale 1ns/1ps

module cpu_multi (
    input            clk,
    input            rst,
    // the one memory
    output reg [7:0] maddr,
    input      [7:0] mrdata,
    output     [7:0] mwdata,
    output           mwe,
    // I/O ports
    input      [7:0] in_port,
    output reg [7:0] out_port,
    output           out_we,      // 1 in the cycle an OUT runs
    output           fetching,    // 1 in each FETCH (counts instructions)
    output           halted
);

    localparam FETCH  = 3'd0,     // read the first byte, PC + 1
               FETCH2 = 3'd1,     // read the second byte, PC + 1
               EXEC   = 3'd2,     // ALU, MOV, LDI, IN, OUT, jumps, HLT
               MEM    = 3'd3,     // LDR, LD, ST: the data access
               HALT   = 3'd4;

    reg  [2:0] state;
    reg  [7:0] pc;
    reg  [7:0] ir;                // instruction register (first byte)
    reg  [7:0] k;                 // second byte: constant or address
    reg        zf, cf;

    wire [3:0] op = ir[7:4];
    wire [1:0] rd = ir[3:2];
    wire [1:0] rs = ir[1:0];

    // two_bytes looks at the byte being fetched, so FETCH can choose
    // the next state in the same cycle
    wire [3:0] op_in     = mrdata[7:4];
    wire       two_bytes = (op_in == 4'h1) || (op_in == 4'h8) || (op_in == 4'h9) ||
                           (op_in == 4'hA) || (op_in == 4'hB) || (op_in == 4'hC);
    wire       is_alu    = (op >= 4'h3) && (op <= 4'h7);
    wire       uses_mem  = (op == 4'h0) || (op == 4'h8) || (op == 4'h9);

    // --- Registers and ALU ---
    wire [7:0] vd, vs;
    wire [7:0] alu_y;
    wire       alu_c;
    reg  [7:0] wd;
    reg        reg_we;

    regfile regs (.clk(clk), .rst(rst), .ra(rd), .rb(rs), .da(vd), .db(vs),
                  .we(reg_we), .wa(rd), .wd(wd));
    alu     u_alu (.op(op), .a(vd), .b(vs), .y(alu_y), .carry(alu_c));

    // --- Memory address: PC while fetching, data address in MEM ---
    always @(*) begin
        case (state)
            MEM:     maddr = (op == 4'h0) ? vs : k;
            default: maddr = pc;
        endcase
    end
    assign mwdata = vs;
    assign mwe    = (state == MEM) && (op == 4'h9);

    // --- Register write: in EXEC for most, in MEM for loads ---
    always @(*) begin
        reg_we = 1'b0;
        wd     = alu_y;
        if (state == EXEC) begin
            case (op)
                4'h1:    begin wd = k;       reg_we = 1'b1; end  // LDI
                4'h2:    begin wd = vs;      reg_we = 1'b1; end  // MOV
                4'hD:    begin wd = in_port; reg_we = 1'b1; end  // IN
                default: begin wd = alu_y;   reg_we = is_alu; end
            endcase
        end else if (state == MEM && (op == 4'h0 || op == 4'h8)) begin
            wd = mrdata;                                       // LDR, LD
            reg_we = 1'b1;
        end
    end

    assign out_we   = (state == EXEC) && (op == 4'hE);
    assign fetching = (state == FETCH);
    assign halted   = (state == HALT);

    // --- State machine ---
    always @(posedge clk) begin
        if (rst) begin
            state <= FETCH;  pc <= 8'h00;  ir <= 8'h00;  k <= 8'h00;
            zf <= 1'b0;  cf <= 1'b0;  out_port <= 8'h00;
        end else begin
            case (state)
                FETCH: begin
                    ir    <= mrdata;
                    pc    <= pc + 8'd1;
                    state <= two_bytes ? FETCH2 : EXEC;
                end
                FETCH2: begin
                    k     <= mrdata;
                    pc    <= pc + 8'd1;
                    state <= EXEC;
                end
                EXEC: begin
                    state <= FETCH;
                    if (is_alu)
                        zf <= (alu_y == 8'h00);
                    if (op == 4'h3 || op == 4'h4)
                        cf <= alu_c;
                    case (op)
                        4'hA: pc <= k;                       // JMP
                        4'hB: if (zf)  pc <= k;              // JZ
                        4'hC: if (!zf) pc <= k;              // JNZ
                        4'hE: out_port <= vs;                // OUT
                        4'hF: state <= HALT;                 // HLT
                        default: ;
                    endcase
                    if (uses_mem)
                        state <= MEM;
                end
                MEM:     state <= FETCH;
                default: state <= HALT;
            endcase
        end
    end

endmodule

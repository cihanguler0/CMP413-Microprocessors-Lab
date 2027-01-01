// tb.v
// Assignment 10 - CG-8 processor: testbench.
// Runs the same four programs on both designs, checks the results,
// and prints the clock cycles, the instructions and the CPI.

`timescale 1ns/1ps

module tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;                 // 10 ns clock (only for the waveform)

    reg  [7:0] in_port;

    // --- Single-cycle design and its two memories ---
    reg  [7:0] s_imem [0:255];            // program memory
    reg  [7:0] s_dmem [0:255];            // data memory
    wire [7:0] s_pc, s_daddr, s_dwdata, s_out;
    wire       s_dwe, s_out_we, s_halted;

    cpu_single s (.clk(clk), .rst(rst),
                  .pc_out(s_pc), .ibyte0(s_imem[s_pc]), .ibyte1(s_imem[s_pc + 8'd1]),
                  .daddr(s_daddr), .drdata(s_dmem[s_daddr]), .dwdata(s_dwdata), .dwe(s_dwe),
                  .in_port(in_port), .out_port(s_out), .out_we(s_out_we), .halted(s_halted));

    always @(posedge clk) if (s_dwe) s_dmem[s_daddr] <= s_dwdata;

    // --- Multi-cycle design and its one memory ---
    reg  [7:0] m_mem [0:255];
    wire [7:0] m_addr, m_wdata, m_out;
    wire       m_we, m_out_we, m_fetching, m_halted;

    cpu_multi m (.clk(clk), .rst(rst),
                 .maddr(m_addr), .mrdata(m_mem[m_addr]), .mwdata(m_wdata), .mwe(m_we),
                 .in_port(in_port), .out_port(m_out), .out_we(m_out_we),
                 .fetching(m_fetching), .halted(m_halted));

    always @(posedge clk) if (m_we) m_mem[m_addr] <= m_wdata;

    // --- Counters and the record of OUT values ---
    integer s_cycles, m_cycles, s_instr, m_instr;
    integer s_nout, m_nout;
    reg [7:0] s_outs [0:31];
    reg [7:0] m_outs [0:31];

    always @(posedge clk) if (!rst) begin
        if (!s_halted) begin
            s_cycles = s_cycles + 1;
            s_instr  = s_instr + 1;           // one instruction per cycle
        end
        if (!m_halted) begin
            m_cycles = m_cycles + 1;
            if (m_fetching) m_instr = m_instr + 1;
        end
        if (s_out_we) begin s_outs[s_nout] = s.regs.r[s.rs]; s_nout = s_nout + 1; end
        if (m_out_we) begin m_outs[m_nout] = m.regs.r[m.rs]; m_nout = m_nout + 1; end
    end

    // --- Helpers ---
    integer i, errors, total_errors;
    reg [7:0] prog [0:255];               // program and data, loaded into both designs

    task clear_prog;
        for (i = 0; i < 256; i = i + 1) prog[i] = 8'h00;
    endtask

    task run_prog (input integer num);
        begin
            for (i = 0; i < 256; i = i + 1) begin
                s_imem[i] = prog[i];  s_dmem[i] = prog[i];  m_mem[i] = prog[i];
            end
            s_cycles = 0; m_cycles = 0; s_instr = 0; m_instr = 0;
            s_nout = 0; m_nout = 0;
            rst = 1;  @(posedge clk);  @(posedge clk);  #1 rst = 0;
            i = 0;
            while (!(s_halted && m_halted) && i < 5000) begin
                @(posedge clk);  i = i + 1;
            end
            #1;
            if (i >= 5000) $display("P%0d: TIMEOUT", num);
        end
    endtask

    task check (input integer num, input [7:0] addr, input [7:0] want);
        begin
            if (s_dmem[addr] !== want || m_mem[addr] !== want) begin
                $display("  P%0d FAIL mem[%h]: single %h, multi %h, want %h",
                         num, addr, s_dmem[addr], m_mem[addr], want);
                errors = errors + 1;
            end
        end
    endtask

    task check_out (input integer num, input integer idx, input [7:0] want);
        begin
            if (s_outs[idx] !== want || m_outs[idx] !== want) begin
                $display("  P%0d FAIL OUT #%0d: single %h, multi %h, want %h",
                         num, idx, s_outs[idx], m_outs[idx], want);
                errors = errors + 1;
            end
        end
    endtask

    task report (input integer num, input [8*16-1:0] name);
        begin
            $display("P%0d %0s: %0s", num, name, (errors == 0) ? "PASS" : "FAIL");
            $display("   single-cycle: %0d cycles, %0d instructions, CPI %0.2f",
                     s_cycles, s_instr, s_cycles * 1.0 / s_instr);
            $display("   multi-cycle : %0d cycles, %0d instructions, CPI %0.2f",
                     m_cycles, m_instr, m_cycles * 1.0 / m_instr);
            total_errors = total_errors + errors;
        end
    endtask

    // --- The four programs ---
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb);
        total_errors = 0;
        in_port = 8'h00;

        // P1: sum of the 8 bytes at 80H-87H -> [90H] and OUT (expected B4H)
        clear_prog;  errors = 0;
        {prog[8'h00],prog[8'h01]} = 16'h10_80;    // LDI R0,80H   pointer
        {prog[8'h02],prog[8'h03]} = 16'h18_00;    // LDI R2,0     sum
        {prog[8'h04],prog[8'h05]} = 16'h1C_01;    // LDI R3,1
        prog[8'h06] = 8'h04;                      // LOOP: LDR R1,[R0]
        prog[8'h07] = 8'h39;                      // ADD R2,R1
        prog[8'h08] = 8'h33;                      // ADD R0,R3    pointer + 1
        {prog[8'h09],prog[8'h0A]} = 16'h14_88;    // LDI R1,88H   end address
        prog[8'h0B] = 8'h74;                      // XOR R1,R0    Z = 1 at the end
        {prog[8'h0C],prog[8'h0D]} = 16'hC0_06;    // JNZ LOOP
        {prog[8'h0E],prog[8'h0F]} = 16'h92_90;    // ST [90H],R2
        prog[8'h10] = 8'hE2;                      // OUT R2
        prog[8'h11] = 8'hF0;                      // HLT
        for (i = 0; i < 8; i = i + 1) prog[8'h80 + i] = 5 * (i + 1);   // 5,10,..,40
        run_prog(1);
        check(1, 8'h90, 8'hB4);  check_out(1, 0, 8'hB4);
        report(1, "array sum");

        // P2: IN x 11 by repeated addition -> [90H] and OUT (13 x 11 = 8FH)
        clear_prog;  errors = 0;  in_port = 8'd13;
        prog[8'h00] = 8'hD0;                      // IN R0
        {prog[8'h01],prog[8'h02]} = 16'h14_0B;    // LDI R1,11    counter
        {prog[8'h03],prog[8'h04]} = 16'h18_00;    // LDI R2,0     product
        {prog[8'h05],prog[8'h06]} = 16'h1C_01;    // LDI R3,1
        prog[8'h07] = 8'h38;                      // LOOP: ADD R2,R0
        prog[8'h08] = 8'h47;                      // SUB R1,R3
        {prog[8'h09],prog[8'h0A]} = 16'hC0_07;    // JNZ LOOP
        prog[8'h0B] = 8'hE2;                      // OUT R2
        {prog[8'h0C],prog[8'h0D]} = 16'h92_90;    // ST [90H],R2
        prog[8'h0E] = 8'hF0;                      // HLT
        run_prog(2);
        check(2, 8'h90, 8'h8F);  check_out(2, 0, 8'h8F);
        report(2, "multiply");

        // P3: first 12 Fibonacci numbers on the output port
        clear_prog;  errors = 0;
        {prog[8'h00],prog[8'h01]} = 16'h10_01;    // LDI R0,1     a
        {prog[8'h02],prog[8'h03]} = 16'h14_01;    // LDI R1,1     b
        prog[8'h04] = 8'hE0;                      // LOOP: OUT R0
        prog[8'h05] = 8'h28;                      // MOV R2,R0
        prog[8'h06] = 8'h39;                      // ADD R2,R1    R2 = a + b
        prog[8'h07] = 8'h21;                      // MOV R0,R1    a = b
        prog[8'h08] = 8'h26;                      // MOV R1,R2    b = a + b
        {prog[8'h09],prog[8'h0A]} = 16'h88_A0;    // LD R2,[A0H]  counter
        {prog[8'h0B],prog[8'h0C]} = 16'h8C_A1;    // LD R3,[A1H]  1
        prog[8'h0D] = 8'h4B;                      // SUB R2,R3
        {prog[8'h0E],prog[8'h0F]} = 16'h92_A0;    // ST [A0H],R2
        {prog[8'h10],prog[8'h11]} = 16'hC0_04;    // JNZ LOOP
        prog[8'h12] = 8'hF0;                      // HLT
        prog[8'hA0] = 8'd12;  prog[8'hA1] = 8'd1;
        run_prog(3);
        check_out(3, 0, 8'h01); check_out(3, 1, 8'h01); check_out(3, 2, 8'h02);
        check_out(3, 3, 8'h03); check_out(3, 4, 8'h05); check_out(3, 5, 8'h08);
        check_out(3, 6, 8'h0D); check_out(3, 7, 8'h15); check_out(3, 8, 8'h22);
        check_out(3, 9, 8'h37); check_out(3,10, 8'h59); check_out(3,11, 8'h90);
        if (s_nout != 12 || m_nout != 12) begin
            $display("  P3 FAIL: %0d / %0d OUTs, want 12", s_nout, m_nout);
            errors = errors + 1;
        end
        report(3, "Fibonacci");

        // P4: the other instructions: AND, OR, carry, JZ, JMP
        clear_prog;  errors = 0;
        {prog[8'h00],prog[8'h01]} = 16'h10_F0;    // LDI R0,F0H
        {prog[8'h02],prog[8'h03]} = 16'h14_3C;    // LDI R1,3CH
        prog[8'h04] = 8'h28;                      // MOV R2,R0
        prog[8'h05] = 8'h59;                      // AND R2,R1    -> 30H
        {prog[8'h06],prog[8'h07]} = 16'h92_B0;    // ST [B0H],R2
        prog[8'h08] = 8'h28;                      // MOV R2,R0
        prog[8'h09] = 8'h69;                      // OR R2,R1     -> FCH
        {prog[8'h0A],prog[8'h0B]} = 16'h92_B1;    // ST [B1H],R2
        prog[8'h0C] = 8'h31;                      // ADD R0,R1    -> 2CH, C = 1
        {prog[8'h0D],prog[8'h0E]} = 16'h90_B2;    // ST [B2H],R0
        prog[8'h0F] = 8'h45;                      // SUB R1,R1    -> 0, Z = 1
        {prog[8'h10],prog[8'h11]} = 16'hB0_14;    // JZ 14H
        prog[8'h12] = 8'hE1;                      // OUT R1       (skipped)
        prog[8'h13] = 8'hF0;                      // HLT          (skipped)
        {prog[8'h14],prog[8'h15]} = 16'hA0_18;    // JMP 18H
        prog[8'h16] = 8'hE0;                      // OUT R0       (skipped)
        prog[8'h17] = 8'hF0;                      // HLT          (skipped)
        {prog[8'h18],prog[8'h19]} = 16'h1C_77;    // LDI R3,77H
        prog[8'h1A] = 8'hE3;                      // OUT R3
        prog[8'h1B] = 8'hF0;                      // HLT
        run_prog(4);
        check(4, 8'hB0, 8'h30);  check(4, 8'hB1, 8'hFC);  check(4, 8'hB2, 8'h2C);
        check_out(4, 0, 8'h77);
        if (s.cf !== 1'b0 || m.cf !== 1'b0) begin    // SUB R1,R1 cleared C
            $display("  P4 FAIL: C flag"); errors = errors + 1;
        end
        if (s_nout != 1 || m_nout != 1) begin
            $display("  P4 FAIL: %0d / %0d OUTs, want 1", s_nout, m_nout);
            errors = errors + 1;
        end
        report(4, "other instr.");

        $display("%0s", (total_errors == 0) ? "ALL TESTS PASSED" : "SOME TESTS FAILED");
        $finish;
    end

endmodule

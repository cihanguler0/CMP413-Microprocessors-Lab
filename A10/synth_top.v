// synth_top.v
// Assignment 10 - CG-8 processor: wrappers used only for the timing
// measurement with yosys. Each wrapper puts the core together with its
// memories (256 x 8, asynchronous read), so the longest path includes
// the memory reads, as in a real clock cycle. The load port fills the
// memories, so yosys cannot remove them.

`timescale 1ns/1ps

module top_single (
    input        clk, rst,
    input        load_we,            // load port: fills both memories
    input  [7:0] load_addr, load_data,
    input  [7:0] in_port,
    output [7:0] out_port,
    output       halted
);
    reg  [7:0] imem [0:255];
    reg  [7:0] dmem [0:255];
    wire [7:0] pc, daddr, dwdata;
    wire       dwe, out_we;

    cpu_single core (.clk(clk), .rst(rst),
                     .pc_out(pc), .ibyte0(imem[pc]), .ibyte1(imem[pc + 8'd1]),
                     .daddr(daddr), .drdata(dmem[daddr]), .dwdata(dwdata), .dwe(dwe),
                     .in_port(in_port), .out_port(out_port), .out_we(out_we),
                     .halted(halted));

    always @(posedge clk) begin
        if (load_we) begin
            imem[load_addr] <= load_data;
            dmem[load_addr] <= load_data;
        end else if (dwe) begin
            dmem[daddr] <= dwdata;
        end
    end
endmodule

module top_multi (
    input        clk, rst,
    input        load_we,
    input  [7:0] load_addr, load_data,
    input  [7:0] in_port,
    output [7:0] out_port,
    output       halted
);
    reg  [7:0] mem [0:255];
    wire [7:0] addr, wdata;
    wire       we, out_we, fetching;

    cpu_multi core (.clk(clk), .rst(rst),
                    .maddr(addr), .mrdata(mem[addr]), .mwdata(wdata), .mwe(we),
                    .in_port(in_port), .out_port(out_port), .out_we(out_we),
                    .fetching(fetching), .halted(halted));

    always @(posedge clk) begin
        if (load_we)
            mem[load_addr] <= load_data;
        else if (we)
            mem[addr] <= wdata;
    end
endmodule

# CG-8: an 8-bit processor in Verilog

CG-8 is a small instruction set with 16 instructions and four 8-bit registers. It is implemented as two processors that share the same ALU and register file:

- **Single-cycle** (`cpu_single.v`): every instruction takes one clock, with separate program and data memories.
- **Multi-cycle** (`cpu_multi.v`): a state machine (FETCH, FETCH2, EXEC, MEM) with one shared memory.

| File | Content |
| --- | --- |
| `alu.v` | The ALU, shared by both cores |
| `regfile.v` | Four 8-bit registers, shared by both cores |
| `cpu_single.v` | The single-cycle core |
| `cpu_multi.v` | The multi-cycle core |
| `tb.v` | Testbench with four test programs |
| `synth_top.v` | The cores with their memories, for the yosys timing measurement |

## Simulation

```sh
iverilog -g2012 -o sim tb.v alu.v regfile.v cpu_single.v cpu_multi.v
vvp sim
```

The testbench prints PASS or FAIL and the cycle counts for each program, and writes `dump.vcd`.

## Results

The single-cycle design needs 1 cycle per instruction and the multi-cycle design 2.4 to 2.7. The clock period of the multi-cycle design is about 21 % shorter, so the single-cycle design runs the programs about 2 times faster. The multi-cycle design needs only one memory and is less than half the size with its memory. These are simulation and gate-level synthesis results, not measurements on an FPGA.

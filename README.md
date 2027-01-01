# CMP413 Microprocessors Lab

80286 assembly programs for the DIGIAC 2000 PAT board (Applications Module), written for the CMP413 Microprocessors Lab at Hacettepe University. The assembly programs (A3 to A9) were written and tested with [workbench86](https://natozenbilek.github.io/workbench86/).

| Folder | Program |
| --- | --- |
| [A3](A3/a3.asm) | 1 Hz binary counter on the Port 2 LEDs, controlled by the ultrasonic proximity detector |
| [A4](A4/a4.asm) | Piezo sounder alarm (about 1 kHz, beeping) while an object is above the proximity detector |
| [A5](A5/a5.asm) | Motor speed set by the potentiometer (ADC to DAC), value shown as `P xx` |
| [A7](A7/a7.asm) | Keypad organ: keys 1 to F play 15 notes on the piezo, each 300 ms |
| [A8](A8/a8.asm) | 8259 interrupts: the display shows `NO INT`, `IR0 INT` or `IR1 INT` |
| [A9](A9/a9.asm) | Motor speed from the potentiometer, revolutions per second measured with MUART Timer 1 |
| [A10](A10) | CG-8: an 8-bit processor in Verilog, single-cycle and multi-cycle (simulation only, not for the PAT board) |

## Running on the board

1. Connect the PAT board to the computer with a USB to RS-232 adapter.
2. Open workbench86 in Chrome or Edge and click **Device**.
3. Press **PAT RESET** and wait for the `PAT:` prompt.
4. Open a program and click **Upload and Run**.

The programs end in an endless loop, because EXIT resets the MUART ports. Press PAT RESET before the next upload.

# V0: reconstruction contract

Source: preceding NSTU team's presentation "Проектирование HDL-модели микроконтроллера", slides 13–25 (not redistributed). This is an independently authored reconstruction, not recovered original RTL. Do not label its measured results as measurements of the original implementation.

## Preserved facts
- One shared memory, 128 x 16 bits; PC 6 bits, MAR 12 bits, IR 16 bits, OPC 5 bits, OPR 7 bits, accumulator 16 bits.
- Slide 14: fetch phases 0–1, decode 2, read operand 3–4, ALU 5, write 6, PC update 7.
- Instruction fields [11:7] opcode, [6:0] address, upper four bits ignored by decode (slide 14).
- Slide 18: wrap from PC=3 to 0; output vga updated on wrap or HALT. Intentionally retain the four-instruction limitation.
- Slide 21: opcodes 00 NOP, 01 INC, 02 DEC, 03 LOAD, 04 STORE, 05 ADD, 06 SUB, 07 SHL, 08 SHR, 09 NOT, 0a AND, 0b OR, 0c XOR, 1f HALT (hex).
- 100 MHz is the simulation clock, not a measured achievable hardware frequency.

## Decisions necessitated by missing source
- Slide 14 appears to use nonblocking IR <= instr_in and OPC <= IR[11:7] in the same phase, which would decode old IR if these are ordinary registers. We decode the freshly latched instruction in the reconstruction. Need original code to settle actual behavior.
- Memory is modeled as a shared synchronous port with separate instruction/data capture latches and a write at phase 6. Original memory module not available.
- Synchronous active-high reset clears architectural/control registers but does not erase memory. Initial contents are optional readmemh, otherwise undefined; testbench explicitly loads memory. Original init/reset details incomplete.
- ADC source selection not specified. Default reads memory only; optional ADC_ADDR parameter enables an illustrative memory-mapped ADC (not claimed original). Exposed halt_flag for testing. Reserved opcodes act as NOP (assumption).
- Unsigned 16-bit arithmetic wraps modulo 65536; logical right shift. vga is a 16-bit result signal, not video timing.

## Validation
Self-checking testbench covers all documented opcodes, wrap, overflow/underflow, halt, phase and address signals. ADC extension not covered by this initial test. Run with:
    iverilog -g2012 -s tb_v0 -o /tmp/v0 rtl/baseline/microcontroller_v0.v tests/tb_v0.v
    vvp /tmp/v0
    yosys -p 'read_verilog rtl/baseline/microcontroller_v0.v; synth -top microcontroller_v0; stat'

Yosys generic cell counts are not FPGA timing or utilization. Compare V1 under same instruction/memory behavior, same benchmark and target FPGA. At 100 MHz assumed, 8 clocks/instruction implies 80 ns and 12.5 MIPS. No physical measurement claimed.

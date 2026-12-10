# Experiment: shorten instruction cycle

V0 reconstruction remains unchanged. V1 uses one shared memory and the same 14 opcodes, four-word PC wrap, 16-bit arithmetic, HALT and result semantics. Changes are internal, with comparison at instruction retirement rather than identical clock-by-clock debug signals.

## Schedule
- V0: eight cycles for every instruction.
- V1: cycle 1 fetch (synchronous read); cycle 2 decode and either retire (NOP, INC, DEC, STORE, shifts, NOT, HALT, reserved codes) or capture operand; cycle 3 execute/retire only for LOAD, ADD, SUB, AND, OR, XOR.
- STORE writes during cycle 2; no other memory access in that cycle. Self-modifying programs are supported under the same architectural rules.
- Read address selection, instruction decoding and register update can introduce longer critical paths. 100 MHz remains hypothetical.
- ADC reads sample at different physical times; equivalence is scoped to a constant ADC value during each instruction. Debug signals and mid-instruction reset timing are not equivalent by design.

If p is the fraction of retired instructions requiring an operand read, CPI=2+p; same-frequency speedup=8/(2+p), between 8/3 and 4. A LOAD/ADD/HALT program takes 8 versus 24 clocks (3x). Neither cycle counts nor generic synthesis establish frequency or physical speedup.

## Verification
Differential test against unchanged V0 at every retirement checks full memory, PC, accumulator, output, HALT and decoded instruction. Covers 4096 opcode/address pairs with deterministic randomized data, upper instruction bits, self-modifying code, random streams, ADC stable per instruction, and halt/reset. This is finite testing, not formal equivalence. Actual test count and cycle totals in CI logs.

Generic Yosys synthesis is a synthesizability check only: different debug outputs and uninitialized memory mean cell counts should not be used as an apples-to-apples area metric. Next step: same initialized hardware workload and same external interface, FPGA-specific mapping and place-and-route timing.

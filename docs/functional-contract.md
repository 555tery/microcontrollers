# Frozen functional contract (reconstructed student architecture)
Source: NSTU student presentation "Проектирование HDL-модели микроконтроллера", slides 14–25, and frozen V0 RTL at commit 19f61c5828100323a3e88b10dd2ac9b4ad3da96a. Original source unavailable; not a proven exact specification of original hardware.

## Mandatory behavior
- One 16-bit accumulator, 128 x 16-bit unified program/data address space, writable code, 6-bit PC with implemented wrap at address 3, 16-bit instruction with opcode [11:7], address [6:0], upper four bits ignored.
- 14 instructions: 00 NOP, 01 INC, 02 DEC, 03 LOAD, 04 STORE, 05 ADD, 06 SUB, 07 SHL, 08 SHR, 09 NOT, 0a AND, 0b OR, 0c XOR, 1f HALT. No additional instructions, cores, vector lanes or application-specific shortcuts. Reserved codes treated as NOP (V0 assumption).
- Arithmetic modulo 65536, logical shifts one bit; STORE writes accumulator into unified memory including program words. PC advances modulo four; HALT freezes until reset. vga captures accumulator on wrap/HALT. Synchronous active-high reset resets architectural registers but not memory; optional ADC mapped address is a reconstruction assumption.
- Compare PC, full memory, accumulator, vga, halted state and last decoded instruction at retirement. ADC stable within instruction; reset comparisons at retirement boundaries. No claim of identical debug waveforms or exact ADC sampling times.

## Objective
Maximize retired instructions per second on fixed programs: Fmax/CPI; report program execution time. NOP and HALT are instructions, not arithmetic operations. Fixed benchmark LOAD/ADD/STORE/NOP plus differential random and all opcode/address pairs. Same ECP5-25F speed grade 6, I/O wrapper and memory contents, matched seed sweep. Primary and sole optimization objective: maximize MIPS. Area is a hard feasibility constraint only: every resource type must fit the fixed ECP5-25F device, and placement/routing must succeed. No area minimization or MIPS/area ranking. Duplicate logic, memory read ports and internal registers if throughput improves and the architectural state remains equivalent. Record resource usage and eventually energy for characterization only; no power claim without valid power model. No physical measurements.
- Physical read ports, cache/prefetch, ALU and placement may vary as disclosed microarchitectural parameters; unified architectural memory semantics preserved. Single-port and multi-read results separate. Single-issue CPI>=1, global optimum not established.
- Preserve main and baseline; use only experiment/optimization.

- Mandatory acceptance gate for new generic throughput records: [anti-specialization policy](anti-specialization.md). Fixed-image scores are historical candidates only, not universal throughput claims.

# RISC-V AI Accelerator

This project develops RTL components for a RISC-V-based system with dedicated
hardware acceleration for AI workloads. Current work focuses on CPU building
blocks and their verification, laying the groundwork for an integrated
accelerator system.

## Progress

Based on the project history and current files:

- Implemented a 32-bit register file and directed plus UVM verification.
- Implemented an ALU with arithmetic, logical, shift, and comparison operations.
- Added an immediate generator and a directed testbench.
- Added a decoder for common RV32I arithmetic, load, store, branch, and jump
  instructions.
- Implemented the program counter with reset, stall, redirect, and configurable
  reset address support.
- Implemented next-PC logic for sequential execution, branches, JAL, and JALR.
- Implemented instruction memory and the instruction-fetch integration module.
- Added directed testbenches for the program counter, next-PC logic, instruction
  memory, and instruction fetch.

Together, these components form a foundation for the processor and accelerator
system described by this project.

## Repository layout

- `rtl/cpu/` - CPU building blocks: ALU, decoder, immediate generator, register
  file, program counter, next-PC logic, instruction memory, and instruction fetch.
- `rtl/accelerator/` - planned accelerator RTL.
- `rtl/soc/` and `rtl/peripherals/` - planned system and peripheral RTL.
- `tb/` - directed testbenches.
- `verification/uvm/` - UVM verification environments.
- `model/` - planned reference model and test vectors.
- `sw/` - planned firmware and drivers.
- `docs/` - project documentation and design decisions.

## Verification

Verification includes directed testbenches for the ALU-related CPU building
blocks and UVM environments for the ALU and register file.

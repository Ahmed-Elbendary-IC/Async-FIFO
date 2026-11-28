# Async FIFO

An asynchronous FIFO (First-In, First-Out) buffer in SystemVerilog, written as a learning project for digital IC design and verification.

The design follows Clifford Cummings' classic paper "Simulation and Synthesis Techniques for Asynchronous FIFO Design" (SNUG San Jose 2002) — FIFO Style #1 (combinational/async read memory, Gray-code pointers, two-flop synchronizers).

## Structure

One file per module:

- `bin2gray.sv` — binary-to-Gray conversion (`bin2gray`)
- `empty_logic.sv` — empty-flag logic (`check_empty`)
- `fifo_memory.sv` — 16x8 distributed memory, combinational (async) read (`memory_fifo`)
- `full_logic.sv` — full-flag logic (`check_full`, full = top two Gray bits inverted)
- `reset_synchronizer.sv` — reset synchronizer (`reset_sync`, async assert, synchronous release)
- `synchronizer.sv` — two-flop synchronizer for crossing clock domains (`synchronizer`)
- `top_async_fifo.sv` — top level (`top_async_fifo`, write clock `wclk`, read clock `rclk`)
- `tb_async_fifo.sv` — directed testbench
  - reset check, fill-to-full, write-while-full, read-all with data compare,
    read-while-empty, partial write/read, simultaneous read/write,
    pointer wraparound (2 rounds = 32 increments)
- `wave.png` — ModelSim waveform screenshot
- `transcript.png` — ModelSim transcript showing all tests passing

## Parameters

- Data width: 8 bits
- Depth: 16 entries (address width 4, pointer width 5 — the extra bit is the lap bit that distinguishes full from empty)
- Write clock: 10 ns, read clock: 14 ns (truly asynchronous)

## How to run

### ModelSim (Intel FPGA Edition)

```tcl
vlib work
vmap work work
vlog -sv bin2gray.sv empty_logic.sv fifo_memory.sv full_logic.sv reset_synchronizer.sv synchronizer.sv top_async_fifo.sv tb_async_fifo.sv
vsim work.tb_async_fifo
add wave /tb_async_fifo/wclk /tb_async_fifo/rclk /tb_async_fifo/wr_en /tb_async_fifo/rd_en /tb_async_fifo/w_data /tb_async_fifo/r_data /tb_async_fifo/wfull /tb_async_fifo/rempty
run -all
```

### Icarus Verilog 12

```bash
iverilog -g2012 -o async_fifo.vvp bin2gray.sv empty_logic.sv fifo_memory.sv full_logic.sv reset_synchronizer.sv synchronizer.sv top_async_fifo.sv tb_async_fifo.sv
vvp async_fifo.vvp
```

Expected output: all phases pass, ending with `----all test are finished----`.

## Waveform

ModelSim simulation — write/read clocks, enables, data buses, and the `wfull` / `rempty` flags:

![ModelSim waveform](wave.png)

## Simulation output

The directed testbench passes all phases in ModelSim, ending with `----all test are finished----`:

![ModelSim transcript](transcript.png)

## Key ideas

- **Why Gray code:** a binary pointer changes several bits at once; sampling it across clock domains can read a third, wrong value. Gray code changes one bit per step, so the synchronized value is always the old or the new one — never a third.
- **Why the extra bit:** with 4-bit pointers, full and empty both look like `wptr == rptr`. The 5th (lap) bit tells which lap the writer is on: equal pointers = empty, lower 4 equal + MSB different = full.
- **Why the flags use the NEXT pointers:** the flags are registered, so computing them from the current pointer would lag one cycle and let a 17th write enter a full FIFO.
- **Why the flags can be pessimistic:** the synchronized pointer is 2 cycles stale, so the full/empty flags can say "full"/"empty" early — they only ever err in the "wait" direction, never in the dangerous one. Losing two slots is better than losing data.

## Coming next

A randomized scoreboard test (random stimulus + a queue reference model) as a separate testbench — to catch the interleavings directed tests can't reach.

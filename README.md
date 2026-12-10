# Synchronous FIFO Buffer in Verilog

A 4-bit wide, 16-entry synchronous FIFO (First-In, First-Out) memory buffer implemented in synthesizable Verilog, with a self-checking testbench using Icarus Verilog.

This project was built to demonstrate core digital design concepts including memory array indexing, pointer management, full/empty flag generation, and handling overflow/underflow edge cases.

## Features

- **Parameterized design**: Default parameters are set to `DATA_WIDTH = 4` and `DEPTH = 16`.
- **Single clock domain**: Common `clk` for read and write operations with an active-high synchronous reset (`rst`).
- **Pointers & Occupancy Count**: Uses separate write (`wr_ptr`) and read (`rd_ptr`) pointers alongside a counter (`count`) for accurate full and empty flag generation.
- **Overflow & Underflow Protection**: Ignores invalid write requests when full and invalid read requests when empty.
- **Simultaneous Read & Write**: Correctly updates pointers and memory when `wr_en` and `rd_en` are asserted in the same clock cycle.
- **Self-checking testbench**: Runs automated tests and random stimulus against a simple reference model.

## Project Structure

```text
├── rtl/
│   └── sync_fifo.v        # FIFO RTL design module
├── tb/
│   └── tb_sync_fifo.v     # Self-checking testbench
├── docs/
│   └── architecture.md    # Block diagram and design notes
├── sim/                   # Simulation files and waveform dumps (.vcd)
├── Makefile               # Simulation shortcuts
└── README.md
```

## Module Port Description

| Signal | Type | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Clock signal |
| `rst` | Input | 1 | Synchronous active-high reset |
| `wr_en` | Input | 1 | Write enable |
| `rd_en` | Input | 1 | Read enable |
| `din` | Input | `DATA_WIDTH` | Input data |
| `dout` | Output | `DATA_WIDTH` | Output data |
| `full` | Output | 1 | High when FIFO is full (`count == DEPTH`) |
| `empty` | Output | 1 | High when FIFO is empty (`count == 0`) |

## FIFO Operation Details

- **Write**: Data is written into `mem[wr_ptr]` and `wr_ptr` increments when `wr_en && !full`.
- **Read**: Data from `mem[rd_ptr]` is assigned to `dout` and `rd_ptr` increments when `rd_en && !empty`.
- **Simultaneous R/W**: When both `wr_en` and `rd_en` are asserted, data is written and read at the same time. The occupancy count stays unchanged while both pointers advance.
- **Overflow & Underflow**: Any write command while `full` is ignored (pointers do not advance and existing data is not overwritten). Any read command while `empty` is ignored.

## How to Run Simulation

### Prerequisites
Make sure **Icarus Verilog** (`iverilog`) and **VVP** are installed.

### Using Make
```bash
make sim
```

### Manual Command
```bash
iverilog -g2012 -o sim/fifo_tb rtl/sync_fifo.v tb/tb_sync_fifo.v
vvp sim/fifo_tb
```

### Viewing Waveforms
The testbench dumps a VCD waveform file to `sim/fifo.vcd`. You can view it in GTKWave:
```bash
gtkwave sim/fifo.vcd
```

## Simulation Output

```text
Running synchronous FIFO tests...

Basic Reset Test     : PASS
Basic Write/Read test: PASS
Full condition test  : PASS
Overflow test        : PASS
Empty condition test : PASS
Underflow test       : PASS
Simultaneous R/W test: PASS
Wraparound test      : PASS
Randomized test      : PASS

TEST PASSED
```

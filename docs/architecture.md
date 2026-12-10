# Synchronous FIFO Architecture Specification

## Overview

This document specifies the internal architecture, control logic, state management, and edge-case handling for the parameterized synchronous First-In-First-Out (`sync_fifo`) buffer.

## Block Diagram

```text
                +---------------------------------------+
                |              sync_fifo                |
   din -------->| [DATA_WIDTH-1:0]                      |
   wr_en ------->|                                       |----> dout [DATA_WIDTH-1:0]
   rd_en ------->|                                       |----> full
   clk --------->|                                       |----> empty
   rst --------->|                                       |
                |                                       |
                |  +---------------------------------+  |
                |  | Memory Array [0:DEPTH-1]        |  |
                |  +---------------------------------+  |
                |  | Write Pointer (wr_ptr)          |  |
                |  | Read Pointer  (rd_ptr)          |  |
                |  | Occupancy Counter (count)       |  |
                |  +---------------------------------+  |
                +---------------------------------------+
```

## Parameters & Ports

### Generics / Parameters

| Parameter | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `DATA_WIDTH` | Integer | 4 | Bit width of input and output data words. |
| `DEPTH` | Integer | 16 | Number of entries in the FIFO memory array (power of 2 recommended). |

### Interface Signals

| Signal | Direction | Width | Description |
| :--- | :--- | :--- | :--- |
| `clk` | Input | 1 | Single common clock signal. |
| `rst` | Input | 1 | Active-high synchronous reset. |
| `wr_en` | Input | 1 | Write enable request. |
| `rd_en` | Input | 1 | Read enable request. |
| `din` | Input | `DATA_WIDTH` | Input data word to be written. |
| `dout` | Output | `DATA_WIDTH` | Output data word read from FIFO. |
| `full` | Output | 1 | Flag indicating FIFO is at maximum capacity (`count == DEPTH`). |
| `empty` | Output | 1 | Flag indicating FIFO is empty (`count == 0`). |

---

## Control Logic & Pointers

### Internal Registers
- **Memory Array (`mem`)**: Depth `DEPTH`, width `DATA_WIDTH`.
- **Write Pointer (`wr_ptr`)**: Address pointer of width `$clog2(DEPTH)`. Points to the memory location for the next write operation.
- **Read Pointer (`rd_ptr`)**: Address pointer of width `$clog2(DEPTH)`. Points to the memory location for the next read operation.
- **Occupancy Counter (`count`)**: Counter of width `$clog2(DEPTH + 1)`. Tracks current number of valid entries stored in the FIFO (range: `0` to `DEPTH`).

### Status Flags
- `full = (count == DEPTH)`
- `empty = (count == 0)`

---

## Transaction Acceptance Rules

An operation is executed if and only if the valid condition is satisfied:

- **Accepted Write (`wr_valid`)**: `wr_en && !full`
- **Accepted Read (`rd_valid`)**: `rd_en && !empty`

### State Transitions Matrix

| `wr_valid` | `rd_valid` | Write Pointer | Read Pointer | Counter | Description |
| :---: | :---: | :---: | :---: | :---: | :--- |
| 0 | 0 | Unchanged | Unchanged | Unchanged | Idle state. |
| 1 | 0 | `wr_ptr + 1` | Unchanged | `count + 1` | Single write operation. |
| 0 | 1 | Unchanged | `rd_ptr + 1` | `count - 1` | Single read operation. |
| 1 | 1 | `wr_ptr + 1` | `rd_ptr + 1` | Unchanged | Simultaneous read and write. |

---

## Edge Case Handling

### Overflow Protection
When `full == 1` (`count == DEPTH`):
- `wr_valid` evaluates to `0` regardless of `wr_en`.
- `wr_ptr` does not advance.
- Memory array contents are preserved without overwrite.
- Occupancy count does not exceed `DEPTH`.

### Underflow Protection
When `empty == 1` (`count == 0`):
- `rd_valid` evaluates to `0` regardless of `rd_en`.
- `rd_ptr` does not advance.
- `dout` retains its previous state.
- Occupancy count does not drop below `0`.

### Synchronous Reset
When `rst` is asserted on `posedge clk`:
- `wr_ptr` reset to `0`.
- `rd_ptr` reset to `0`.
- `count` reset to `0`.
- `dout` reset to `{DATA_WIDTH{1'b0}}`.
- `empty` asserts to `1`, `full` deasserts to `0`.
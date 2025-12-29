# VHDL Cache Memory Hierarchy

This repository contains the implementation of a **single-level cache memory hierarchy** developed in **VHDL**.

The project implements and compares two cache architectures:

- **Direct-Mapped Cache**
- **4-Way Set-Associative Cache**, with **LRU** and **RANDOM** replacement policies

Alternative versions with **offset support** are also provided, allowing access to multiple words within the same cache line.

---

## Project Goals

- Simulate cache **read and write operations**
- Detect **hits** and **misses**
- Implement and evaluate **replacement policies**
- Compare architectural trade-offs between direct-mapped and associative caches

All modules are written in VHDL and validated using testbenches and waveform analysis.

---

## Repository Structure

```
.
├── direct_mapped/
├── direct_mapped_offset/
├── 4way_associative/
├── 4way_associative_offset/
```

Each folder contains:
- `src/` – VHDL source files
- `test/` – Testbenches
- `Makefile` – Build and simulation automation

---

## Technical Overview

### Direct-Mapped Cache
- Address width: 32 bits
- Cache size: 256 lines
- Word size: 32 bits
- Write policy: **Write-through**

### 4-Way Set-Associative Cache
- Address width: 32 bits
- Cache size: 64 sets × 4 ways
- Word size: 32 bits
- Write policy: **Write-through**
- Replacement policies:
  - **LRU (Least Recently Used)**
  - **RANDOM**

---

## Changing the Replacement Policy (4-Way Cache)

In the associative cache implementations, the replacement policy is defined in the testbench:

```
4way_associative/test/cache_4way_associative_tb.vhd
```

Change:

```vhdl
REPLACEMENT_POLICY => "LRU"
```

to:

```vhdl
REPLACEMENT_POLICY => "RANDOM"
```

Then rerun `make`.

---

## Testing Strategy

The testbenches cover:
- Read and write operations
- Offset variations within the same cache line
- Tag conflicts (same index, different tags)
- Full set occupation and forced replacements (4-way cache)

Key signals (`hit`, `miss`, `data_out`) and internal states can be analyzed in GTKWave.

---

## References

- Patterson, D. A., Hennessy, J. L. *Computer Organization and Design*


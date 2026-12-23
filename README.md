# 4×4 INT8 Systolic-Array Accelerator

A Verilog hardware accelerator for matrix multiplication, the main operation in neural networks. It includes ReLU and **zero-skipping**, which avoids useless multiplications by zero to reduce switching activity.

**Status:** in progress. The complete design is verified in simulation with 102 test jobs. Extended verification and synthesis are next.

## Architecture

```mermaid
flowchart LR
    A[Matrix A] --> SA[Row skew]
    B[Matrix B] --> SB[Column skew]
    SA --> ARR[4x4 array of 16 PEs]
    SB --> ARR
    ARR --> R[ReLU]
    R --> OUT[16 results]
    FSM[Controller FSM] --> ARR
```

Each PE multiplies, accumulates, and passes A to the right and B down. Each PE holds one element of the result (output-stationary).

## Specifications

| Feature | Value |
|---|---|
| Array size | 4×4 (16 PEs) |
| Inputs | Signed 8-bit (INT8) |
| Accumulator | Signed 20-bit, cannot overflow for a 4×4 multiply |
| Time per 4×4 multiply | 12 clock cycles (1 load + 11 compute) |
| Activation | ReLU, can be switched on or off |
| Zero-skipping | Can be switched on or off for comparison |
| Clock and reset | Single clock, active-low reset |

## Zero-skipping

If either input is 0, the PE holds the old multiplier inputs and adds nothing. In the PE test, both modes give the same results:

| | Skip OFF | Skip ON |
|---|---|---|
| Multiplier input changes | 8 | 4 |

This is a small directed test, not a power measurement. Power will be measured after synthesis.

![Zero-skipping waveform](docs/images/pe_zeroskip.png)

## Array waveform

Each `go` signal belongs to one PE on the diagonal. The staircase on the right shows the data moving through the array.

![Array waveform](docs/images/array_wave.png)

## Run the tests

Needs [Icarus Verilog](https://github.com/steveicarus/iverilog).

```bash
bash scripts/run_tests.sh
```

All commands are listed in [docs/commands.md](docs/commands.md).

## Repository structure

| Folder | Contents |
|---|---|
| `rtl/` | Design files |
| `tb/` | Self-checking testbenches |
| `scripts/` | Test script |
| `docs/` | Commands and waveform images |

## Roadmap

- [x] PE with zero-skipping
- [x] 4×4 array with input skew
- [x] ReLU
- [x] Controller FSM
- [x] Top module
- [ ] Full verification
- [ ] Synthesis (Yosys)
- [ ] Power comparison: zero-skipping ON vs OFF
- [ ] Layout to GDSII (OpenLane)

## Background

The systolic array is a known architecture (Kung and Leiserson, 1978; Google TPU). The focus of this project is a full implementation with measured zero-skipping savings.

## Author

Om Rana ([omrana-vlsi](https://github.com/omrana-vlsi))

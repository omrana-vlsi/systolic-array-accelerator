# 4×4 INT8 Systolic-Array Accelerator

A Verilog hardware accelerator for matrix multiplication, the main operation in neural networks. It includes ReLU and **zero-skipping**, which avoids useless multiplications by zero to reduce switching activity.

**Status:** in progress. The design is verified in simulation and synthesized to gates. Power is measured on the gates. Layout is next.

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
| Clock gating | 2 clock gates per PE stop the clock of idle registers |
| Clock and reset | Single clock, active-low reset |

## Zero-skipping

If either input is 0, the PE holds the old multiplier inputs and adds nothing. In the PE test, both modes give the same results:

| | Skip OFF | Skip ON |
|---|---|---|
| Multiplier input changes | 8 | 4 |

This is a small directed test, not a power measurement. See [Power results](#power-results).

![Zero-skipping waveform](docs/images/pe_zeroskip.png)

## Array waveform

Each `go` signal belongs to one PE on the diagonal. The staircase on the right shows the data moving through the array.

![Array waveform](docs/images/array_wave.png)

## Controller waveform

One job: IDLE (`00`), LOAD (`01`), COMPUTE (`10`) for 11 clocks, then DONE (`11`).

![Controller waveform](docs/images/controller_wave.png)

## Full-design waveform

One `start` pulse loads both matrices, feeds them for 4 clocks, and raises `done` when the 16 results are ready.

![Full-design waveform](docs/images/top_wave.png)

## Verification results

1,833 jobs were compared with software-calculated answers, with 0 errors. They cover extreme values, recovery after a reset at every clock of a job, `start` while busy, and 1,000 random jobs.

Effect of zero-skipping, using the same 100 jobs with skipping OFF and ON for each row:

| Zeros in A | Multiplies done | Multiplier input bit flips, OFF → ON | Reduction |
|---|---|---|---|
| 0% | 6400 of 6400 | 63524 → 50712 | 20% |
| 25% | 4800 of 6400 | 61000 → 38553 | 37% |
| 50% | 3200 of 6400 | 54309 → 25939 | 52% |
| 75% | 1600 of 6400 | 44429 → 13128 | 70% |

These are switching counts at the multiplier inputs, not power. At 0% zeros in A, the reduction comes from holding the inputs still between jobs.

![Verification output](docs/images/verification.png)

## Synthesis results

Yosys turned the Verilog into real gates from the free SkyWater 130 nm library. The gate-level version was simulated again and gives correct answers.

| | This design | 32-bit ALU (reference) | Ratio |
|---|---|---|---|
| Gates | 10065 | 1099 | 9x |
| Flip-flops (included above) | 1210 | 99 | 12x |
| Gate area (µm²) | 102896 | 8065 | 13x |

This is gate area only, before layout. The reference is a simple 32-bit ALU with 8 operations and no multiplier (`synth/alu_ref.v`).

One PE, drawn from the Verilog:

![PE schematic](docs/images/pe_schematic.png)

The controller as real gates:

![Controller gates](docs/images/controller_gates.png)

## Power results

Total power of the gate-level design at 100 MHz, for the same 20 jobs with zero-skipping OFF and ON:

| Zeros in A | Skip OFF (mW) | Skip ON (mW) | Power saved |
|---|---|---|---|
| 0% | 8.80 | 7.14 | 19% |
| 25% | 8.46 | 6.47 | 24% |
| 50% | 8.00 | 5.63 | 30% |
| 75% | 7.40 | 4.61 | 38% |

![Power chart](docs/images/power_chart.png)

**Why clock gating was added.** The first version only froze the multiplier inputs. Its registers still received the clock, and it saved much less:

| Zeros in A | Saved without clock gating | Saved with clock gating |
|---|---|---|
| 0% | 1% | 19% |
| 25% | 3% | 24% |
| 50% | 5% | 30% |
| 75% | 9% | 38% |

How to read these numbers:
- They are estimates from OpenSTA with the Sky130 typical library, before layout. Wires, the clock tree and glitches are not included.
- With 0% zeros there is still a saving, because the PEs also stop during idle clocks, when their inputs are 0.

## Run the tests

Needs [Icarus Verilog](https://github.com/steveicarus/iverilog).

```bash
bash scripts/run_tests.sh
```

New to Verilog? Start with the [step-by-step build guide](docs/build_guide.md).

All commands are listed in [docs/commands.md](docs/commands.md).

## Repository structure

| Folder | Contents |
|---|---|
| `rtl/` | Design files |
| `tb/` | Self-checking testbenches |
| `synth/` | Synthesis and power scripts, gate-level netlist |
| `reports/` | Synthesis and power reports |
| `scripts/` | Scripts for tests, synthesis and power |
| `docs/` | Commands and waveform images |

## Roadmap

- [x] PE with zero-skipping
- [x] 4×4 array with input skew
- [x] ReLU
- [x] Controller FSM
- [x] Top module
- [x] Full verification
- [x] Synthesis (Yosys)
- [x] Power comparison: zero-skipping ON vs OFF
- [ ] Layout to GDSII (OpenLane)

## Background

The systolic array is a known architecture (Kung and Leiserson, 1978; Google TPU). The focus of this project is a full implementation with measured zero-skipping savings.

## Author

Om Rana ([omrana-vlsi](https://github.com/omrana-vlsi))

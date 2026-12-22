# 4×4 INT8 Systolic-Array Neural-Network Accelerator

A small hardware accelerator for matrix multiplication, the main operation in neural networks. Written in Verilog, with the goal of going from RTL to GDSII using free tools.

**Status:** work in progress

## Planned design
- 4×4 output-stationary array with 16 processing elements (PEs)
- Signed INT8 inputs and 20-bit accumulators
- ReLU on the final results
- Zero-skipping: skip the multiply when an input is 0, to save power

## Progress
- [x] Single PE: multiply, accumulate, pass data on
- [x] Zero-skipping in the PE
- [ ] 4×4 array with input skew
- [ ] ReLU and controller FSM
- [ ] Full verification
- [ ] Synthesis (Yosys)
- [ ] Power comparison: zero-skip ON vs OFF
- [ ] Layout to GDSII (OpenLane)

## Latest result
PE checked in GTKWave. The accumulator gives 12, -18, 38, 16167, then returns to 0 on clear.

## Run the PE test
```bash
mkdir -p sim
iverilog -o sim/pe_sim rtl/pe.v tb/tb_pe.v
vvp sim/pe_sim
```

## Folders
- `rtl/`: design files
- `tb/`: testbenches

## Background
The systolic array is a known architecture (Kung & Leiserson, 1978; Google TPU). This project's focus is a full implementation plus measured power savings from zero-skipping.
## Zero-skipping waveform
Upper `a_m` and `b_m`: skip ON (values held on zeros). Lower: skip OFF. Both `acc` results match.

[Zero-skipping waveform](docs/images/pe_zeroskip.png)

## Commands
All commands used are in [docs/commands.md](docs/commands.md).

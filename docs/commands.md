# Commands used in this project

Environment: Ubuntu VM with free, open-source tools.

## 1. Install the tools
```bash
sudo apt update
sudo apt install -y iverilog gtkwave yosys git
```

## 2. Simulate the PE
Run from the project's main folder.
```bash
mkdir -p sim
cd sim
iverilog -o pe_sim ../rtl/pe.v ../tb/tb_pe.v   # compile the design and testbench
vvp pe_sim                                     # run the simulation
```
Expected output:
```
PASS: ON=16167 OFF=16167
Multiplier input changes: ON=4 OFF=8
PASS: ON=0 OFF=0
PASS: ON=16384 OFF=16384
```

## 3. View the waveform
```bash
gtkwave pe.vcd &
```
Add the signals from `dut_on` and `dut_off`, then compare `a_m`, `b_m` and `acc`.

## 4. Simulate the 4x4 array
```bash
cd sim
iverilog -o array_sim ../rtl/pe.v ../rtl/skew.v ../rtl/systolic_array.v ../tb/tb_array.v
vvp array_sim
```
Expected last line: `ALL TESTS PASSED`

## 5. Synthesis (Yosys)
To be added.

## 6. Layout to GDSII (OpenLane)
To be added.

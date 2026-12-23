# Commands used in this project

Environment: Ubuntu VM with free, open-source tools.

## Install the tools
```bash
sudo apt update
sudo apt install -y iverilog gtkwave yosys git
```
| Tool | Used for |
|---|---|
| `iverilog` | Compiles the Verilog files |
| `vvp` | Runs the compiled simulation (comes with `iverilog`) |
| `gtkwave` | Shows waveforms |
| `yosys` | Synthesis |
| `git` | Saves versions of the project |

## Get the project
```bash
git clone https://github.com/omrana-vlsi/systolic-array-accelerator.git
cd systolic-array-accelerator
mkdir -p sim        # simulation outputs go here (not uploaded)
```

The folders were first created with:
```bash
mkdir -p rtl tb sim synth pnr scripts reports docs/images
```

## Run every test at once
From the project's main folder:
```bash
bash scripts/run_tests.sh
```
Each block should print `PASS`. The full output of each test is saved in `sim/<name>.log`.

---

**The simulation commands below run inside the `sim` folder:**
```bash
cd sim
```

## PE with zero-skipping
```bash
iverilog -o pe_sim ../rtl/clk_gate.v ../rtl/pe.v ../tb/tb_pe.v   # compile
vvp pe_sim                                     # run
gtkwave pe.vcd &                               # view the waveform
```
Expected output:
```
PASS: ON=16167 OFF=16167
Multiplier input changes: ON=4 OFF=8
PASS: ON=0 OFF=0
PASS: ON=16384 OFF=16384
```
Signals to view: `clk`, `a_in`, `b_in`, `a_m`, `b_m`, `go`, `acc` from `dut_on` and `dut_off`.

## 4x4 array
```bash
iverilog -o array_sim ../rtl/clk_gate.v ../rtl/pe.v ../rtl/skew.v ../rtl/systolic_array.v ../tb/tb_array.v
vvp array_sim
gtkwave array.vcd &
```
Expected last result: `ALL TESTS PASSED`

Signals to view: `go` from the diagonal PEs, `row[0]/col[0]` to `row[3]/col[3]`, between 148 ns and 196 ns.

## ReLU
```bash
iverilog -o relu_sim ../rtl/relu.v ../tb/tb_relu.v
vvp relu_sim
gtkwave relu.vcd &
```
Expected last result: `ALL RELU TESTS PASSED`

Signals to view: `relu_en`, `x`, `y`.

## Controller FSM
```bash
iverilog -o controller_sim ../rtl/controller.v ../tb/tb_controller.v
vvp controller_sim
gtkwave controller.vcd &
```
Expected last result: `ALL CONTROLLER TESTS PASSED`

Signals to view: `clk`, `start`, `state`, `load`, `feed`, `count`, `busy`, `done` from `dut`, between 12 ns and 84 ns.

## Top module
```bash
iverilog -o top_sim ../rtl/*.v ../tb/tb_top.v
vvp top_sim
gtkwave top.vcd &
```
Expected last result: `ALL TOP TESTS PASSED`

Signals to view: `clk`, `start`, `load`, `feed`, `a_row`, `b_col`, `busy`, `done`, `result` from `dut`, between 0 ns and 60 ns.

## Full verification
```bash
iverilog -o verify_sim ../rtl/*.v ../tb/tb_verify.v
vvp verify_sim
```
Expected last result: `ALL VERIFICATION TESTS PASSED`

## Open waveforms with the signals already added
```bash
gtkwave controller.vcd ../scripts/waves/controller.gtkw &
gtkwave top.vcd ../scripts/waves/top.gtkw &
```

## GTKWave tips
- Add signals: select them, then click **Append**.
- Show negative numbers: select the signals in the middle column, then right-click, **Data Format**, **Signed Decimal**.
- Zoom to a time range: type the times in **From** and **To**, pressing Enter after each.

---

## Synthesis (Yosys)
Synthesis turns the Verilog into real logic gates. Run these from the project's main folder:
```bash
sudo apt install -y yosys graphviz wget    # once
bash scripts/get_library.sh                # download the gate library (once)
bash scripts/run_synth.sh                  # run everything below
```
Expected: `PASS  gate-level test`, then a table with the number of gates and the area.

What the script runs:

| Command | Result |
|---|---|
| `yosys synth/synth.ys` | The design as gates (`synth/netlist.v`) and `reports/synth_area.txt` |
| `yosys synth/alu.ys` | A 32-bit ALU for the size comparison, `reports/alu_area.txt` |
| `yosys synth/pictures.ys` | The schematic pictures in `docs/images/` |
| `yosys synth/cells.ys` | Simulation models of the gates |
| `iverilog` and `vvp` | Test of the gate-level design with 12 jobs |

The gate counts can change a little with the Yosys version.

## Power (OpenSTA)
Install the tools once. This needs about 4 GB of free space. OpenROAD is used later for the layout:
```bash
sudo apt install -y wget bzip2 python3-matplotlib
mkdir -p ~/eda && cd ~/eda
wget -q https://conda.anaconda.org/conda-forge/linux-64/micromamba-1.5.8-0.tar.bz2
tar xjf micromamba-1.5.8-0.tar.bz2 bin/micromamba
./bin/micromamba create -y -r ~/eda/mm -n eda --channel-priority flexible \
  -c litex-hub -c conda-forge -c https://conda.anaconda.org/main \
  "openroad=2.0_12381" "fmt=8" "python=3.10.*=*_cpython"
~/eda/mm/envs/eda/bin/sta -version         # prints 2.5.0
```
Then, from the project's main folder, after the synthesis:
```bash
bash scripts/run_power.sh
```
Expected: a table with the power for 0, 25, 50 and 75% zeros.

What the script does, for each amount of zeros, with skipping OFF and ON:

| Step | Result |
|---|---|
| `iverilog` and `vvp` run `tb/tb_power.v` on the gates | Checks the answers and records every signal in `power.vcd` |
| `sta` runs `synth/power.tcl` | Power reports, `reports/power_*.txt` |
| `scripts/plot_power.py` | The chart `docs/images/power_chart.png` |

## Layout to GDSII (OpenROAD and KLayout)
OpenROAD was installed in the power stage. Install KLayout once, for the final file and the checks:
```bash
cd ~/eda
./bin/micromamba create -y -r ~/eda/mm -n klayout --channel-priority flexible \
  -c litex-hub -c conda-forge -c https://conda.anaconda.org/main \
  "klayout=0.28.17_212_gfa14afbbf=*py37" "ruby=2.5.*"
~/eda/mm/envs/eda/bin/python -m pip install "klayout==0.28.17.post1"
QT_QPA_PLATFORM=offscreen ~/eda/mm/envs/klayout/bin/klayout -v      # prints KLayout 0.28.17
```
The KLayout 0.26.2 package of Ubuntu 22.04 (`apt`) crashes when it runs these checks, so do not use it here.

Then, from the project's main folder, after the synthesis:
```bash
bash scripts/get_pdk.sh              # download the Sky130 layout files (once)
bash scripts/run_layout.sh           # floorplan to GDSII, with all checks
bash scripts/run_power.sh layout     # power with the real wires
```
Expected: a table with 0 routing errors, 0 antenna errors, 0 DRC errors and LVS `Match`.

What the script runs:

| Step | File | Result |
|---|---|---|
| Floorplan, power lines, placement, clock tree | `pnr/place.tcl` | `pnr/runs/4_clock.odb` |
| Routing, wire extraction, timing | `pnr/route.tcl` | `pnr/runs/5_route.odb`, `final.def`, `final.spef` |
| Simple names for the power tool | `pnr/clean_names.py` | `final.v`, `final.spef` |
| Pictures | `pnr/pictures.tcl`, `scripts/plot_layout.py`, `pnr/gds_picture.py` | `docs/images/layout_*.png` |
| Final chip drawing | `pnr/make_gds.py` | `pnr/runs/systolic_top.gds` |
| DRC and LVS | KLayout with the Sky130 rules | `drc.lyrdb` and `lvs.lvsdb` in `pnr/runs/` |

Open the finished chip and zoom in:
```bash
~/eda/mm/envs/klayout/bin/klayout -l pnr/pdk/sky130hd.lyp pnr/runs/systolic_top.gds
```

---

## Save work with Git
First-time setup:
```bash
git init
git branch -M main
git remote add origin https://github.com/omrana-vlsi/systolic-array-accelerator.git
git add .
git commit -m "First commit"
git push -u origin main
```
After each stage, from the project's main folder:
```bash
git add .                              # choose the changed files
git status                             # check what will be saved
git commit -m "Describe the change"    # save a snapshot
git push                               # upload to GitHub
```

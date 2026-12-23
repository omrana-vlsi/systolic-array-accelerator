# Build this project from zero

This guide is for complete beginners. It explains the order of the work. The exact commands for each step are in [commands.md](commands.md).

## What you need
- A computer with Ubuntu Linux. On Windows, install Ubuntu in VirtualBox (free).
- The free tools under "Install the tools" in [commands.md](commands.md).

## What you are building
A circuit that multiplies two 4×4 matrices. Each answer is a row of A times a column of B:
```
A = 1 2    B = 5 6    Answer = 19 22      19 = 1x5 + 2x7
    3 4        7 8             43 50
```
Sixteen small calculators, called processing elements (PEs), work together. Each PE works out one answer.

## Words used here
| Word | Meaning |
|---|---|
| Verilog | A language that describes hardware |
| RTL | The Verilog code of the design, in `rtl/` |
| Testbench | Code that tests the design, in `tb/`. It is not part of the chip |
| Simulation | Running the design on a computer to check it |
| Waveform | A graph of the signals over time |
| Accumulator | A register that keeps a running sum |

## Quick check
Get the project and run every test, using "Get the project" and "Run every test at once" in [commands.md](commands.md). If every line says `PASS`, your setup works.

## Build it step by step
Write or read the files in this order. Test each block before starting the next one.

| Step | Design files (`rtl/`) | Testbench (`tb/`) | What it does |
|---|---|---|---|
| 1 | `clk_gate.v`, `pe.v` | `tb_pe.v` | Multiplies two numbers and adds to a running sum. Skips the work if a number is 0 |
| 2 | `skew.v`, `systolic_array.v` | `tb_array.v` | Connects 16 PEs. Row and column i start i clocks late, so the right numbers meet |
| 3 | `relu.v` | `tb_relu.v` | Changes negative final answers to 0 |
| 4 | `controller.v` | `tb_controller.v` | Runs the steps: IDLE, LOAD, COMPUTE (11 clocks), DONE |
| 5 | `systolic_top.v` | `tb_top.v` | Stores A and B, and connects all the blocks |
| 6 | none | `tb_verify.v` | Tries to break the finished design with 1,833 jobs |

For every step:
1. Write the design file and its testbench.
2. Compile with `iverilog`.
3. Run with `vvp`, and compare with the expected output in [commands.md](commands.md).
4. Open the waveform with `gtkwave`, if the test creates one.
5. Save the work with Git.

## Common problems
| Message | Fix |
|---|---|
| `command not found` | Install the tools again |
| `No such file or directory` | You are in the wrong folder. Run `pwd`, then go to the folder named in commands.md |
| `Unknown module type` | A design file is missing from the `iverilog` command |
| `syntax error` | The file was not copied fully. Check the line number in the message |
| A signal shows red `x` | It has no value yet. Check that reset is applied first |

## Synthesis: from Verilog to gates
Verilog only describes what the circuit does. Synthesis builds it from real gates, such as NAND gates and flip-flops, taken from a **gate library**. We use SkyWater 130 nm, which is free. The library file is downloaded and never uploaded to this repository.

1. Download the library and run the synthesis script, using "Synthesis (Yosys)" in [commands.md](commands.md).
2. The script runs the test again on the gates. The answers must still be correct.
3. Read `reports/synth_summary.md`. More gates means a larger chip.

## Power: how much energy the gates use
A gate uses energy mostly when its signals change. So we run the design on the gates, record every change, and give the recording to OpenSTA, which adds up the power.

1. Install the tools and run the script, using "Power (OpenSTA)" in [commands.md](commands.md).
2. The same jobs run twice, with zero-skipping OFF and ON. The answers are checked both times.
3. Read `reports/power_summary.md`. A larger saving at more zeros means zero-skipping works.

**Clock gating:** a register uses energy at every clock, even when its value stays the same. `clk_gate.v` stops the clock of a register that has nothing to do. Each PE has two: one for the multiplier inputs and one for the accumulator.

## Layout: from gates to a chip drawing
Synthesis gives a list of gates and connections. Layout decides where each gate sits and draws every wire. The result is a **GDSII** file, which is what a chip factory receives.

| Step | What happens |
|---|---|
| Floorplan | Choose the chip size, and put the pins around the edge |
| Power lines | Draw a grid of metal that brings VDD and VSS to every gate |
| Placement | Put the gates in rows, close to the gates they are connected to |
| Clock tree | Add buffers, so that the clock reaches all flip-flops at about the same time |
| Routing | Draw the wires, on 5 layers of metal |
| GDSII | Join the wires with the drawings of the gates |

Then the drawing is checked:

| Check | Question it answers |
|---|---|
| Setup slack | Is every path fast enough for the clock? It must be 0 or more |
| Hold slack | Does any signal arrive too early? It must be 0 or more |
| Antenna | Can a long wire damage a gate during manufacturing? Small diodes prevent this |
| DRC (design rule check) | Are the wires wide enough and far enough apart to be manufactured? |
| LVS (layout versus schematic) | Does the drawing contain exactly the same circuit as the netlist? |

Run it with "Layout to GDSII (OpenROAD and KLayout)" in [commands.md](commands.md). Routing is the longest step. The computer works on it for a while without printing anything, so check that it is alive with `tail -f pnr/runs/route.log` in a second terminal (stop with Ctrl + C).

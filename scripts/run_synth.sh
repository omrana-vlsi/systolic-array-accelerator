#!/bin/bash
# Synthesis, gate-level test and size comparison. Usage: bash scripts/run_synth.sh
cd "$(dirname "$0")/.." || exit 1
mkdir -p sim reports

step() {                                # step <message> <yosys script>
    echo "$1"
    yosys "synth/$2.ys" > "sim/$2.log" 2>&1 || { echo "FAIL  (see sim/$2.log)"; exit 1; }
}
step "1. Turning the design into gates..."        synth
step "2. Doing the same for a 32-bit ALU..."      alu
step "3. Drawing the schematics..."               pictures
step "4. Making simulation models of the gates..." cells

echo "5. Testing the gate-level design (1 to 3 minutes)..."
sed 's/n < 100/n < 10/' tb/tb_top.v > sim/tb_gate.v     # 12 jobs, because gates run slowly
( cd sim && iverilog -o gate_sim ../synth/netlist.v ../synth/cells.v ../synth/cg_cell.v tb_gate.v \
  && vvp gate_sim > gate.log )
grep -q "ALL TOP TESTS PASSED" sim/gate.log || { echo "FAIL  (see sim/gate.log)"; exit 1; }
echo "PASS  gate-level test"

# Read the last matching number of a report
cells() { awk '/Number of cells/ {n=$NF} END {print n}' "$1"; }
area()  { awk '/Chip area/ {n=$NF} END {printf "%.0f", n}' "$1"; }
ffs()   { awk '/===/ {n=0} /_df|_edf/ {n+=$NF} END {print n}' "$1"; }
S=reports/synth_area.txt; A=reports/alu_area.txt
{
echo "| | This design | 32-bit ALU (reference) | Ratio |"
echo "|---|---|---|---|"
echo "| Gates | $(cells $S) | $(cells $A) | $(( ($(cells $S) + $(cells $A)/2) / $(cells $A) ))x |"
echo "| Flip-flops (included above) | $(ffs $S) | $(ffs $A) | $(( ($(ffs $S) + $(ffs $A)/2) / $(ffs $A) ))x |"
echo "| Gate area (µm²) | $(area $S) | $(area $A) | $(( ($(area $S) + $(area $A)/2) / $(area $A) ))x |"
} > reports/synth_summary.md
echo; cat reports/synth_summary.md

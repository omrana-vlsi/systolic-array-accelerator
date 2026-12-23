#!/bin/bash
# Power with zero-skipping OFF and ON. Usage: bash scripts/run_power.sh
cd "$(dirname "$0")/.." || exit 1
STA=${STA:-$HOME/eda/mm/envs/eda/bin/sta}
[ -x "$STA" ] || { echo "OpenSTA not found at $STA"; exit 1; }
[ -f synth/cells.v ] || { echo "Run scripts/run_synth.sh first"; exit 1; }
mkdir -p sim reports

( cd sim && iverilog -o power_sim ../synth/netlist.v ../synth/cells.v \
      ../synth/cg_cell.v ../tb/tb_power.v ) || exit 1

power() {                               # power <zeros> <skip>: prints mW
    name=z$1_skip$2; mkdir -p "sim/$name"
    ( cd "sim/$name" && vvp ../power_sim +zeros=$1 +skip=$2 > power.log )
    grep -q PASS "sim/$name/power.log" || { echo "FAIL  wrong answers ($name)" >&2; return 1; }
    VCD="sim/$name/power.vcd" "$STA" -no_splash -exit synth/power.tcl > "reports/power_$name.txt" 2>&1
    rm -f "sim/$name/power.vcd"         # large file, no longer needed
    awk '/^Total/ {printf "%.2f", $5*1000; ok=1} END {exit !ok}' "reports/power_$name.txt" \
        || { echo "FAIL  see reports/power_$name.txt" >&2; return 1; }
}

echo "zeros,off_mW,on_mW" > reports/power.csv
{
echo "| Zeros in A | Skip OFF (mW) | Skip ON (mW) | Power saved |"
echo "|---|---|---|---|"
} > reports/power_summary.md
for z in 0 25 50 75; do
    echo "Measuring with $z% zeros..."
    power $z 0 > sim/off.txt & pid=$!       # OFF and ON run side by side
    power $z 1 > sim/on.txt || exit 1
    wait $pid || exit 1
    off=$(cat sim/off.txt); on=$(cat sim/on.txt)
    echo "$z,$off,$on" >> reports/power.csv
    echo "| $z% | $off | $on | $(awk "BEGIN {printf \"%.0f\", 100*($off-$on)/$off}")% |" >> reports/power_summary.md
done
/usr/bin/python3 scripts/plot_power.py || exit 1
echo; cat reports/power_summary.md

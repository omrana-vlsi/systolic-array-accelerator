#!/bin/bash
# Power with zero-skipping OFF and ON. Usage:
#   bash scripts/run_power.sh           before layout
#   bash scripts/run_power.sh layout    after layout, with the real wires
cd "$(dirname "$0")/.." || exit 1
STA=${STA:-$HOME/eda/mm/envs/eda/bin/sta}
[ -x "$STA" ] || { echo "OpenSTA not found at $STA"; exit 1; }
export NETLIST=synth/netlist.v SPEF=
T=power                                 # start of the report names
if [ "$1" = layout ]; then
    export NETLIST=pnr/runs/final.v SPEF=pnr/runs/final.spef
    T=layout_power
fi
[ -f "$NETLIST" ] || { echo "Missing $NETLIST"; exit 1; }
[ -f synth/cells.v ] || { echo "Run scripts/run_synth.sh first"; exit 1; }
mkdir -p sim reports

( cd sim && iverilog -o power_sim "../$NETLIST" ../synth/cells.v \
      ../synth/cg_cell.v ../tb/tb_power.v ) || exit 1

power() {                               # power <zeros> <skip>: prints mW
    name=z$1_skip$2; mkdir -p "sim/$name"
    ( cd "sim/$name" && vvp ../power_sim +zeros=$1 +skip=$2 > power.log )
    grep -q PASS "sim/$name/power.log" || { echo "FAIL  wrong answers ($name)" >&2; return 1; }
    VCD="sim/$name/power.vcd" "$STA" -no_splash -exit synth/power.tcl > "reports/${T}_$name.txt" 2>&1
    rm -f "sim/$name/power.vcd"         # large file, no longer needed
    if grep -q "not found" "reports/${T}_$name.txt"; then
        echo "FAIL  some wires were not matched, see reports/${T}_$name.txt" >&2; return 1
    fi
    awk '/^Total/ {printf "%.2f", $5*1000; ok=1} END {exit !ok}' "reports/${T}_$name.txt" \
        || { echo "FAIL  see reports/${T}_$name.txt" >&2; return 1; }
}

echo "zeros,off_mW,on_mW" > reports/$T.csv
{
echo "| Zeros in A | Skip OFF (mW) | Skip ON (mW) | Power saved |"
echo "|---|---|---|---|"
} > reports/${T}_summary.md
for z in 0 25 50 75; do
    echo "Measuring with $z% zeros..."
    power $z 0 > sim/off.txt & pid=$!       # OFF and ON run side by side
    power $z 1 > sim/on.txt || exit 1
    wait $pid || exit 1
    off=$(cat sim/off.txt); on=$(cat sim/on.txt)
    echo "$z,$off,$on" >> reports/$T.csv
    echo "| $z% | $off | $on | $(awk "BEGIN {printf \"%.0f\", 100*($off-$on)/$off}")% |" >> reports/${T}_summary.md
done
/usr/bin/python3 scripts/plot_power.py $T || exit 1
echo; cat reports/${T}_summary.md

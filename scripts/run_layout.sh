#!/bin/bash
# Layout from gates to GDSII, with all checks. Usage: bash scripts/run_layout.sh
cd "$(dirname "$0")/.." || exit 1
ENVS=${ENVS:-$HOME/eda/mm/envs}
BIN=$ENVS/eda/bin                      # OpenROAD and Python
KLAYOUT=$ENVS/klayout/bin/klayout      # DRC and LVS
R=pnr/runs; L=pnr/pdk; I=docs/images
export QT_QPA_PLATFORM=offscreen        # draw pictures without opening windows
[ -x "$KLAYOUT" ]         || { echo "Install KLayout first, see docs/commands.md"; exit 1; }
[ -f $L/sky130hd.lylvs ] || { echo "Run scripts/get_pdk.sh first"; exit 1; }
[ -f synth/cells.v ]     || { echo "Run scripts/run_synth.sh first"; exit 1; }
mkdir -p $R reports

road() {                                # road <script> <log name>
    "$BIN/openroad" -no_splash -exit -threads "$(nproc)" "$1" > "$R/$2.log" 2>&1 \
        || { echo "FAIL  (see $R/$2.log)"; exit 1; }
}
picture() { STEP=$1 road pnr/pictures.tcl "picture_$1"; }

echo "1. Floorplan, power lines, placement, clock tree..."
road pnr/place.tcl place
picture 2_floorplan; picture 4_clock
/usr/bin/python3 scripts/plot_layout.py || exit 1

echo "2. Routing (the longest step, 10 to 60 minutes)..."
rm -f $R/antenna_nets.txt
for try in 1 2 3; do
    road pnr/route.tcl route
    grep "^Net: " $R/route.log | cut -d' ' -f2 | sort -u > $R/new_nets.txt
    [ -s $R/new_nets.txt ] || break
    echo "   $(wc -l < $R/new_nets.txt) wires break the antenna rule (try $try of 3)"
    cat $R/new_nets.txt >> $R/antenna_nets.txt      # protect them in the next try
done
picture 5_route
/usr/bin/python3 pnr/clean_names.py $R/final.v $R/final.spef || exit 1

echo "3. Writing the GDSII file..."
"$BIN/python" pnr/make_gds.py $L $R/final.def $R/systolic_top.gds > $R/gds.log 2>&1 \
    || { echo "FAIL  (see $R/gds.log)"; exit 1; }
"$BIN/python" pnr/gds_picture.py $R/systolic_top.gds $I || exit 1

echo "4. DRC: checking the metal rules..."
rm -f $R/drc.lyrdb $R/lvs.lvsdb
"$KLAYOUT" -b -rd in_gds="$PWD/$R/systolic_top.gds" -rd report_file="$PWD/$R/drc.lyrdb" \
    -r $L/sky130hd.lydrc > $R/drc.log 2>&1
[ -f $R/drc.lyrdb ] || { echo "FAIL  (see $R/drc.log)"; exit 1; }
drc=$(grep -c "<item>" $R/drc.lyrdb)

echo "5. LVS: comparing the drawing with the circuit..."
/usr/bin/python3 pnr/make_lvs.py $L/sky130hd.cdl $R/final.cdl $R/lvs.cdl
"$KLAYOUT" -b -rd in_gds="$PWD/$R/systolic_top.gds" -rd report_file="$PWD/$R/lvs.lvsdb" \
    -rd cdl_file="$PWD/$R/lvs.cdl" -rd target_netlist="$PWD/$R/extracted.cir" \
    -r $L/sky130hd.lylvs > $R/lvs.log 2>&1
grep -q "Netlists match" $R/lvs.log && lvs="Match" || lvs="FAIL"

# Collect the results from the log
val() { grep -A1 "^$1" $R/route.log | awk '/worst slack/ {print $NF}'; }
size=$(grep -oE "[0-9]+ x [0-9]+ um" $R/gds.log)
route=$(grep "Number of violations" $R/route.log | tail -1 | sed 's/.*= //; s/\.//')
ant=$(grep "net violations" $R/route.log | tail -1 | grep -oE "[0-9]+ net" | cut -d' ' -f1)
wire=$(grep "Total wire length = " $R/route.log | tail -1 | grep -oE "[0-9]+" | head -1)
{
echo "| Check | Result |"
echo "|---|---|"
echo "| Chip size | ${size/um/µm} |"
echo "| Total wire length | $wire µm |"
echo "| Clock | 100 MHz (10 ns) |"
echo "| Setup slack | $(val SETUP) ns |"
echo "| Hold slack | $(val HOLD) ns |"
echo "| Routing errors | $route |"
echo "| Antenna errors | $ant |"
echo "| DRC errors (metal and grid rules) | $drc |"
echo "| LVS (drawing compared with circuit) | $lvs |"
} > reports/layout_summary.md
echo; cat reports/layout_summary.md

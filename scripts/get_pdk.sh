#!/bin/bash
# Download the free Sky130 layout files. Usage: bash scripts/get_pdk.sh
cd "$(dirname "$0")/.." || exit 1
mkdir -p pnr/pdk && cd pnr/pdk || exit 1
url=https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/v3.0/flow/platforms
for f in sky130hd/lef/sky130_fd_sc_hd.tlef sky130hd/lef/sky130_fd_sc_hd_merged.lef \
         sky130hd/gds/sky130_fd_sc_hd.gds sky130hd/cdl/sky130hd.cdl \
         sky130hd/drc/sky130hd.lydrc sky130hd/lvs/sky130hd.lylvs \
         sky130hd/sky130hd.lyt sky130hd/sky130hd.lyp \
         sky130hd/make_tracks.tcl sky130hd/setRC.tcl sky130hd/pdn.tcl sky130hd/tapcell.tcl \
         sky130hs/rcx_patterns.rules; do
    wget -q -O "$(basename $f)" "$url/$f" || { echo "Download failed: $f"; exit 1; }
done

# Two small fixes in the LVS rules: save the report in the right format, and
# connect the chip's base (substrate) to VSS through the tap cells
sed -i 's/^  report(\$report_file)/  report_lvs($report_file)/
        s/^connect_global(SUB, "VNB")/&\nconnect_global(PTAP, "VNB")/' sky130hd.lylvs
echo "Layout files ready: $(ls | wc -l)"

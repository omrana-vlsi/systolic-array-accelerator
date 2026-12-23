#!/bin/bash
# Download the free Sky130 gate library. Usage: bash scripts/get_library.sh
cd "$(dirname "$0")/.." || exit 1
mkdir -p synth reports
url=https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
wget -q --show-progress -O synth/full.lib "$url" || { echo "Download failed"; exit 1; }

# Leave out the special low-power cells (lpflow), which this design must not use
awk '/^ *cell ?\(/ && /lpflow/ {skip=1; depth=0}
     skip { depth += gsub(/{/,"{") - gsub(/}/,"}"); if (depth==0) skip=0; next }
     {print}' synth/full.lib > synth/sky130.lib
rm synth/full.lib
echo "Gates in the library: $(grep -cE '^ *cell ?\(' synth/sky130.lib)"

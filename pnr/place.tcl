# Layout part 1: floorplan, power lines, placement and clock tree
set P pnr/pdk
set R pnr/runs
read_lef $P/sky130_fd_sc_hd.tlef
read_lef $P/sky130_fd_sc_hd_merged.lef
read_liberty synth/sky130.lib
read_verilog synth/netlist.v
link_design systolic_top
source pnr/constraints.sdc
source $P/setRC.tcl
set_dont_use {*probe* *lpflow*}

# 1. Floorplan: chip size (45% full at the start), pins around the edge
initialize_floorplan -utilization 45 -aspect_ratio 1 -core_space 10 -site unithd
source $P/make_tracks.tcl
place_pins -hor_layers met3 -ver_layers met2 -random
source $P/tapcell.tcl

# 2. Power lines: VDD and VSS stripes on metal 4 and 5, rails on metal 1
source $P/pdn.tcl
pdngen
write_db $R/2_floorplan.odb

# 3. Placement: put every gate in a row, close to the gates it talks to
set_routing_layers -signal met1-met5 -clock met3-met5
set_global_routing_layer_adjustment met1-met5 0.5
global_placement -density 0.6 -skip_io
place_pins -hor_layers met3 -ver_layers met2
buffer_ports
global_placement -density 0.6 -routability_driven
estimate_parasitics -placement
repair_design
repair_tie_fanout sky130_fd_sc_hd__conb_1/LO
detailed_placement
check_placement
write_db $R/3_place.odb

# 4. Clock tree: buffers that bring the clock to all flip-flops at about the same time
repair_clock_inverters
clock_tree_synthesis -root_buf sky130_fd_sc_hd__clkbuf_8 \
    -buf_list "sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_8" -sink_clustering_enable
set_propagated_clock [all_clocks]
repair_clock_nets
detailed_placement
estimate_parasitics -placement
repair_timing -setup
repair_timing -hold -hold_margin 0.1
detailed_placement
check_placement
report_worst_slack -max
report_worst_slack -min
write_db $R/4_clock.odb

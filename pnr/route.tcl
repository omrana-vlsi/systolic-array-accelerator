# Layout part 2: routing, wire extraction and final timing
set P pnr/pdk
set R pnr/runs
read_liberty synth/sky130.lib
read_db $R/4_clock.odb
source pnr/constraints.sdc
set_propagated_clock [all_clocks]
source $P/setRC.tcl

# Antenna protection: during manufacturing, a long wire collects charge that can
# damage a gate. A diode next to the gate lets the charge out safely.
# Protected: chip inputs, wires over 80 um, and wires that failed in an earlier try
set failed {}
if {[file exists $R/antenna_nets.txt]} {
    set f [open $R/antenna_nets.txt]; set failed [split [read $f] "\n"]; close $f
}
set diode [[ord::get_db] findMaster sky130_fd_sc_hd__diode_2]
set n 0
foreach net [[ord::get_db_block] getNets] {
    if {[$net getSigType] ne "SIGNAL"} continue
    set box [$net getTermBBox]
    set long [expr {[$box dx] + [$box dy] > 80000}]
    if {!$long && [$net getBTermCount] == 0 && [$net getName] ni $failed} continue
    foreach pin [$net getITerms] {
        if {![$pin isInputSignal]} continue
        set at [[$pin getInst] getBBox]
        set d [odb::dbInst_create [ord::get_db_block] $diode "protect_[incr n]"]
        [$d findITerm DIODE] connect $net
        $d setOrigin [$at xMax] [$at yMin]
        $d setPlacementStatus PLACED
    }
}
puts "Protection diodes: $n"
global_connect
detailed_placement

# 5. Routing: plan the wires, add diodes where still needed, then draw them
set_routing_layers -signal met1-met5 -clock met3-met5
set_global_routing_layer_adjustment met1-met5 0.5
global_route -allow_congestion
repair_antennas sky130_fd_sc_hd__diode_2 -iterations 5 -ratio_margin 25
check_placement
filler_placement "sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8"
global_connect
detailed_route -output_drc $R/route_drc.rpt -output_maze $R/maze.log -verbose 1
write_db $R/5_route.odb
check_antennas

# 6. Measure the real wires, then check the timing again
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $P/rcx_patterns.rules
write_spef $R/final.spef
read_spef $R/final.spef
write_def $R/final.def
write_cdl -masters $P/sky130hd.cdl $R/final.cdl
write_verilog -remove_cells "sky130_fd_sc_hd__tapvpwrvgnd_1 sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8" $R/final.v
puts "SETUP"; report_worst_slack -max
puts "HOLD";  report_worst_slack -min
report_check_types -max_slew -max_cap -max_fanout -violators
report_checks -path_delay max
report_design_area

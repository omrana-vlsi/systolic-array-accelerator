# OpenSTA: power of the gates, using the recorded activity
read_liberty synth/sky130.lib
read_verilog $::env(NETLIST)
link_design systolic_top
create_clock -name clk -period 10 [get_ports clk]
if {$::env(SPEF) ne ""} {            ;# after layout: real wires and clock tree
    set_propagated_clock [all_clocks]
    read_spef $::env(SPEF)
}
read_power_activities -scope tb_power/dut -vcd $::env(VCD)
report_power
exit

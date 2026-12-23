# OpenSTA: power of the gates, using the recorded activity
read_liberty synth/sky130.lib
read_verilog synth/netlist.v
link_design systolic_top
create_clock -name clk -period 10 [get_ports clk]
read_power_activities -scope tb_power/dut -vcd $::env(VCD)
report_power
exit

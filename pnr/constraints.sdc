# Timing targets: 10 ns clock (100 MHz)
create_clock -name clk -period 10 [get_ports clk]
set_clock_uncertainty 0.1 [get_clocks clk]
set data_in {rst_n start zs_en relu_en a_flat[*] b_flat[*]}
set_input_delay  2 -clock clk [get_ports $data_in]
set_output_delay 2 -clock clk [all_outputs]
set_load 0.03 [all_outputs]
set_max_fanout 20 [current_design]

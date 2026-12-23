// For synthesis: use the library's own clock-gating cell for clk_gate
module clk_gate (input clk, input en, output gclk);
    sky130_fd_sc_hd__dlclkp_1 cell_i (.CLK(clk), .GATE(en), .GCLK(gclk));
endmodule

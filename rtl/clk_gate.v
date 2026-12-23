// Clock gate: lets the clock through only when en = 1
module clk_gate (
    input  clk,
    input  en,      // 1 = pass this clock, 0 = keep the output at 0
    output gclk     // the gated clock
);
    reg en_l;                      // copy of en, held steady while clk = 1

    always @(clk or en)
        if (!clk) en_l = en;       // latch: follows en only while clk = 0

    assign gclk = clk & en_l;      // so gclk can never have a half pulse
endmodule

// Delay line: output = input from D clocks ago
module skew #(parameter D = 0) (
    input        clk,
    input        rst_n,
    input  [7:0] d,
    output [7:0] q
);
    generate
        if (D == 0) begin : no_delay
            assign q = d;                    // row 0 / column 0: no waiting
        end else begin : delay
            reg [8*D-1:0] sr;                // D registers, 8 bits each
            always @(posedge clk or negedge rst_n)
                if (!rst_n) sr <= 0;
                else        sr <= {sr, d};   // shift in the new value
            assign q = sr[8*D-1 -: 8];       // take the oldest value
        end
    endgenerate
endmodule

// Processing Element with zero-skipping and clock gating
module pe (
    input                    clk,
    input                    rst_n,   // active-low reset (0 = reset)
    input                    clr,     // 1 = clear accumulator for a new job
    input                    zs_en,   // 1 = zero-skip ON, 0 = OFF
    input  signed [7:0]      a_in,    // from the left
    input  signed [7:0]      b_in,    // from above
    output reg signed [7:0]  a_out,   // to the right (1 clock later)
    output reg signed [7:0]  b_out,   // to below    (1 clock later)
    output reg signed [19:0] acc      // 20-bit running sum
);
    // skip = 1 when the feature is ON and either input is zero
    wire skip = zs_en && ((a_in == 8'sd0) || (b_in == 8'sd0));
    wire work = !skip && !clr;   // 1 = these two numbers must be multiplied

    reg signed [7:0] a_m, b_m;   // these two registers feed the multiplier
    reg              go;         // 1 = the product is new, so add it

    wire signed [15:0] prod = a_m * b_m;   // 8x8 signed multiply

    // Registers with nothing to do get no clock, which saves power
    wire clk_m, clk_acc;
    clk_gate cg_m   (.clk(clk), .en(work),      .gclk(clk_m));
    clk_gate cg_acc (.clk(clk), .en(clr || go), .gclk(clk_acc));

    // Always running: pass data on, even zeros
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            a_out <= 8'sd0;
            b_out <= 8'sd0;
            go    <= 1'b0;
        end else begin
            a_out <= a_in;
            b_out <= b_in;
            go    <= work;                 // remember if this is real work
        end

    // Multiplier inputs: clocked only for real work, otherwise frozen
    always @(posedge clk_m or negedge rst_n)
        if (!rst_n) begin
            a_m <= 8'sd0;
            b_m <= 8'sd0;
        end else begin
            a_m <= a_in;
            b_m <= b_in;
        end

    // Accumulator: clocked only to clear or to add a new product
    always @(posedge clk_acc or negedge rst_n)
        if (!rst_n)   acc <= 20'sd0;
        else if (clr) acc <= 20'sd0;       // start a new job
        else          acc <= acc + prod;   // add the new product
endmodule

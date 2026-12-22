// Processing Element with zero-skipping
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

    reg signed [7:0] a_m, b_m;   // these two registers feed the multiplier
    reg              go;         // 1 = the product is new, so add it

    wire signed [15:0] prod = a_m * b_m;   // 8x8 signed multiply

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin                  // reset: clear everything
            a_out <= 8'sd0;
            b_out <= 8'sd0;
            a_m   <= 8'sd0;
            b_m   <= 8'sd0;
            go    <= 1'b0;
            acc   <= 20'sd0;
        end else begin
            a_out <= a_in;                 // ALWAYS pass data on, even zeros
            b_out <= b_in;

            go <= !skip && !clr;           // remember if this is real work

            if (!skip && !clr) begin       // real work: load new numbers
                a_m <= a_in;
                b_m <= b_in;
            end                            // skip: a_m, b_m keep old values

            if (clr)
                acc <= 20'sd0;             // start a new job
            else if (go)
                acc <= acc + prod;         // add only a new product
        end
    end
endmodule

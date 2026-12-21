// Processing Element: multiply-accumulate + pass-through
module pe (
    input                    clk,
    input                    rst_n,   // active-low reset (0 = reset)
    input                    clr,     // 1 = clear accumulator for a new job
    input  signed [7:0]      a_in,    // from the left
    input  signed [7:0]      b_in,    // from above
    output reg signed [7:0]  a_out,   // to the right (1 clock later)
    output reg signed [7:0]  b_out,   // to below    (1 clock later)
    output reg signed [19:0] acc      // 20-bit running sum
);
    wire signed [15:0] prod = a_in * b_in;   // 8x8 signed multiply = 16 bits

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin                     // reset: clear everything
            a_out <= 8'sd0;
            b_out <= 8'sd0;
            acc   <= 20'sd0;
        end else begin
            a_out <= a_in;                    // pass A right
            b_out <= b_in;                    // pass B down
            if (clr) acc <= 20'sd0;           // start a new result
            else     acc <= acc + prod;       // MAC
        end
    end
endmodule
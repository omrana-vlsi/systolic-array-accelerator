// 4x4 systolic array: skew buffers + 16 PEs
module systolic_array (
    input          clk,
    input          rst_n,
    input          clr,       // clear all 16 accumulators
    input          zs_en,     // zero-skip ON/OFF
    input  [31:0]  a_row,     // 4 values, one per row    (row 0 = bits 7:0)
    input  [31:0]  b_col,     // 4 values, one per column (col 0 = bits 7:0)
    output [319:0] acc_flat   // 16 results x 20 bits (PE(0,0) = bits 19:0)
);
    // Wires between PEs. 5 per line: 1 entering + 4 leaving
    wire [7:0] a_w [0:3][0:4];   // a_w[i][j] enters PE(i,j) from the left
    wire [7:0] b_w [0:4][0:3];   // b_w[i][j] enters PE(i,j) from above

    genvar i, j;
    generate
        // Skew: row i and column i wait i clocks
        for (i = 0; i < 4; i = i + 1) begin : sk
            skew #(.D(i)) sa (.clk(clk), .rst_n(rst_n),
                              .d(a_row[8*i +: 8]), .q(a_w[i][0]));
            skew #(.D(i)) sb (.clk(clk), .rst_n(rst_n),
                              .d(b_col[8*i +: 8]), .q(b_w[0][i]));
        end

        // The 4x4 grid: the same PE, copied 16 times
        for (i = 0; i < 4; i = i + 1) begin : row
            for (j = 0; j < 4; j = j + 1) begin : col
                pe u_pe (
                    .clk(clk), .rst_n(rst_n), .clr(clr), .zs_en(zs_en),
                    .a_in (a_w[i][j]),   .b_in (b_w[i][j]),
                    .a_out(a_w[i][j+1]),          // to the right neighbour
                    .b_out(b_w[i+1][j]),          // to the neighbour below
                    .acc  (acc_flat[20*(4*i+j) +: 20])
                );
            end
        end
    endgenerate
endmodule

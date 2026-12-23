// Top module: stores A and B, then controller -> array -> ReLU
module systolic_top (
    input          clk,
    input          rst_n,     // active-low reset
    input          start,     // 1 for one clock = begin a new job
    input          zs_en,     // zero-skip ON/OFF
    input          relu_en,   // ReLU ON/OFF
    input  [127:0] a_flat,    // matrix A: 16 values x 8 bits (A[0][0] = bits 7:0)
    input  [127:0] b_flat,    // matrix B: same layout, row by row
    output [319:0] result,    // 16 answers x 20 bits, valid when done = 1
    output         busy,      // 1 = working
    output         done       // 1 = answers are ready
);
    wire         load, feed;
    wire [3:0]   count;
    wire [319:0] acc_flat;
    reg  [127:0] a_reg, b_reg;     // our own copy of A and B
    reg          zs_reg, relu_reg; // our own copy of the settings
    reg  [31:0]  a_row, b_col;     // the 4 + 4 numbers entering the array
    integer      i;

    // The manager
    controller u_ctrl (.clk(clk), .rst_n(rst_n), .start(start), .load(load),
                       .feed(feed), .count(count), .busy(busy), .done(done));

    // Store the inputs during LOAD, so they may change afterwards
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_reg    <= 128'd0;
            b_reg    <= 128'd0;
            zs_reg   <= 1'b0;
            relu_reg <= 1'b0;
        end else if (load) begin
            a_reg    <= a_flat;
            b_reg    <= b_flat;
            zs_reg   <= zs_en;
            relu_reg <= relu_en;
        end
    end

    // On feed clock k: send column k of A and row k of B, otherwise zeros
    always @(*) begin
        a_row = 32'd0;
        b_col = 32'd0;
        if (feed)
            for (i = 0; i < 4; i = i + 1) begin
                a_row[8*i +: 8] = a_reg[8*(4*i + count[1:0]) +: 8];  // A[i][k]
                b_col[8*i +: 8] = b_reg[8*(4*count[1:0] + i) +: 8];  // B[k][i]
            end
    end

    // 16 PEs. load also clears the old answers
    systolic_array u_array (.clk(clk), .rst_n(rst_n), .clr(load), .zs_en(zs_reg),
                            .a_row(a_row), .b_col(b_col), .acc_flat(acc_flat));

    // Negative answers become 0 when ReLU is ON
    relu u_relu (.relu_en(relu_reg), .in_flat(acc_flat), .out_flat(result));
endmodule

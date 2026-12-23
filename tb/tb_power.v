`timescale 1ns/1ps
// Runs 20 jobs on the gates and records every signal, for the power tool.
// Settings: +zeros=0/25/50/75 (percent of zeros in A), +skip=0/1
module tb_power;
    reg          clk, rst_n, start, zs_en;
    reg  [127:0] a_flat, b_flat;
    wire [319:0] result;
    wire         busy, done;
    reg signed [7:0]  A [0:15], B [0:15];
    reg signed [19:0] got;
    integer i, j, k, s, want, errors, seed, zeros, skip;

    systolic_top dut (.clk(clk), .rst_n(rst_n), .start(start), .zs_en(zs_en),
                      .relu_en(1'b0), .a_flat(a_flat), .b_flat(b_flat),
                      .result(result), .busy(busy), .done(done));

    always #5 clk = ~clk;                   // 10 ns clock = 100 MHz

    initial begin
        if (!$value$plusargs("zeros=%d", zeros)) zeros = 50;
        if (!$value$plusargs("skip=%d", skip))   skip = 1;
        clk = 0; rst_n = 0; start = 0; zs_en = skip; errors = 0; seed = 7;
        a_flat = 0; b_flat = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;
        $dumpfile("power.vcd"); $dumpvars(0, dut);     // start recording
        for (s = 0; s < 20; s = s + 1) begin
            for (i = 0; i < 16; i = i + 1) begin
                A[i] = $random(seed); if (A[i] == 0) A[i] = 1;
                B[i] = $random(seed); if (B[i] == 0) B[i] = 1;
                if (((i*5 + s) % 16) * 100 < zeros * 16) A[i] = 0;
                a_flat[8*i +: 8] = A[i]; b_flat[8*i +: 8] = B[i];
            end
            start = 1; @(negedge clk); start = 0;
            while (!done) @(negedge clk);
            for (i = 0; i < 4; i = i + 1)              // check the 16 answers
                for (j = 0; j < 4; j = j + 1) begin
                    want = 0;
                    for (k = 0; k < 4; k = k + 1) want = want + A[4*i + k] * B[4*k + j];
                    got = result[20*(4*i + j) +: 20];
                    if (got !== want) errors = errors + 1;
                end
        end
        if (errors == 0) $display("PASS"); else $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule

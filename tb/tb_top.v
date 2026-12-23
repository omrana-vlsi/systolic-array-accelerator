`timescale 1ns/1ps
module tb_top;
    reg          clk, rst_n, start, zs_en, relu_en;
    reg  [127:0] a_flat, b_flat;
    wire [319:0] result;
    wire         busy, done;

    reg signed [7:0]  A [0:15];    // matrix A: A[4*row + col]
    reg signed [7:0]  B [0:15];    // matrix B
    reg signed [19:0] got;
    integer i, j, k, n, want, clocks, errors, seed;

    systolic_top dut (.clk(clk), .rst_n(rst_n), .start(start), .zs_en(zs_en),
                      .relu_en(relu_en), .a_flat(a_flat), .b_flat(b_flat),
                      .result(result), .busy(busy), .done(done));

    always #2 clk = ~clk;          // 4 ns clock

    // Run one job, then compare all 16 answers with normal maths
    task job(input zs, input rl, input show);
        begin
            for (i = 0; i < 16; i = i + 1) begin
                a_flat[8*i +: 8] = A[i];
                b_flat[8*i +: 8] = B[i];
            end
            zs_en = zs; relu_en = rl;
            start = 1; @(negedge clk); start = 0;   // press start
            @(negedge clk);                         // LOAD is finished
            a_flat = {4{$random(seed)}};            // garbage on the inputs now:
            b_flat = {4{$random(seed)}};            // the chip must use its own copy
            zs_en = !zs; relu_en = !rl;
            clocks = 1;
            while (!done && clocks < 50) begin      // 50 = safety limit
                @(negedge clk); clocks = clocks + 1;
            end
            if (clocks !== 12) begin                // 1 LOAD + 11 COMPUTE
                errors = errors + 1;
                $display("FAIL: took %0d clocks, expected 12", clocks);
            end
            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    want = 0;
                    for (k = 0; k < 4; k = k + 1)
                        want = want + A[4*i + k] * B[4*k + j];
                    if (rl && want < 0) want = 0;   // expected ReLU
                    got = result[20*(4*i + j) +: 20];
                    if (show) $write("%8d", got);
                    if (got !== want) begin
                        errors = errors + 1;
                        $display("  FAIL: expected %0d, got %0d", want, got);
                    end
                end
                if (show) $write("\n");
            end
        end
    endtask

    initial begin
        $dumpfile("top.vcd");
        $dumpvars(0, tb_top);
        clk = 0; rst_n = 0; start = 0; zs_en = 0; relu_en = 0;
        a_flat = 0; b_flat = 0; errors = 0; seed = 1;
        @(negedge clk); rst_n = 1;

        for (i = 0; i < 16; i = i + 1) begin        // negatives and zeros
            A[i] = (i % 3 == 0) ? 0 : i - 8;
            B[i] = (i % 4 == 1) ? 0 : 5 - i;
        end
        $display("Job 1: ReLU OFF"); job(1, 0, 1);
        $display("Job 2: same matrices, ReLU ON"); job(1, 1, 1);

        for (n = 0; n < 100; n = n + 1) begin       // 100 random jobs
            for (i = 0; i < 16; i = i + 1) begin
                A[i] = $random(seed);
                B[i] = $random(seed);
                if ($random(seed) % 3 == 0) A[i] = 0;   // extra zeros
            end
            job(n[0], n[1], 0);                     // all ON/OFF combinations
        end
        $display("Random jobs finished: %0d", n);

        if (errors == 0) $display("ALL TOP TESTS PASSED");
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule

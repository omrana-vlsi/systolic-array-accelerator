`timescale 1ns/1ps
module tb_array;
    reg clk, rst_n, clr, zs_en;
    reg  [31:0]  a_row, b_col;
    wire [319:0] acc_flat;

    reg signed [7:0] A [0:15];     // matrix A: A[4*row + col]
    reg signed [7:0] B [0:15];     // matrix B
    integer i, j, k, want, errors, total;
    reg signed [19:0] got;

    systolic_array dut (.clk(clk), .rst_n(rst_n), .clr(clr), .zs_en(zs_en),
                        .a_row(a_row), .b_col(b_col), .acc_flat(acc_flat));

    always #2 clk = ~clk;          // 4 ns clock

    // Multiply A x B in the array, then compare with normal maths
    task run(input zs);
        begin
            zs_en = zs; errors = 0;
            clr = 1; a_row = 0; b_col = 0; @(negedge clk); clr = 0;

            for (k = 0; k < 4; k = k + 1) begin     // 4 clocks of data
                for (i = 0; i < 4; i = i + 1) begin
                    a_row[8*i +: 8] = A[4*i + k];   // column k of A
                    b_col[8*i +: 8] = B[4*k + i];   // row k of B
                end
                @(negedge clk);
            end
            a_row = 0; b_col = 0;
            repeat (7) @(negedge clk);              // 4 + 7 = 11 clocks

            for (i = 0; i < 4; i = i + 1) begin
                for (j = 0; j < 4; j = j + 1) begin
                    want = 0;                       // the expected answer
                    for (k = 0; k < 4; k = k + 1)
                        want = want + A[4*i + k] * B[4*k + j];
                    got = acc_flat[20*(4*i + j) +: 20];
                    $write("%8d", got);
                    if (got !== want) errors = errors + 1;
                end
                $write("\n");
            end
            if (errors == 0) $display("PASS (zero-skip=%0d)\n", zs);
            else             $display("FAIL: %0d wrong (zero-skip=%0d)\n", errors, zs);
            total = total + errors;
        end
    endtask

    initial begin
        $dumpfile("array.vcd");
        $dumpvars(0, tb_array);
        clk = 0; rst_n = 0; clr = 0; zs_en = 1; a_row = 0; b_col = 0; total = 0;
        @(negedge clk); rst_n = 1;

        $display("Test 1: A = 1..16, B = identity, so the answer is A");
        for (i = 0; i < 16; i = i + 1) begin
            A[i] = i + 1;
            B[i] = (i % 5 == 0) ? 1 : 0;            // 1s on the diagonal
        end
        run(1);

        $display("Test 2: negative numbers and zeros");
        for (i = 0; i < 16; i = i + 1) begin
            A[i] = (i % 3 == 0) ? 0 : i - 8;
            B[i] = (i % 4 == 1) ? 0 : 5 - i;
        end
        run(1);
        run(0);                                     // same data, skip OFF

        $display("Test 3: biggest case, all -128");
        for (i = 0; i < 16; i = i + 1) begin A[i] = -128; B[i] = -128; end
        run(1);

        if (total == 0) $display("ALL TESTS PASSED");
        else            $display("TOTAL ERRORS: %0d", total);
        $finish;
    end
endmodule

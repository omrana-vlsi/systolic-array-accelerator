`timescale 1ns/1ps
module tb_verify;
    reg          clk, rst_n, start, zs_en, relu_en;
    reg  [127:0] a_flat, b_flat;
    wire [319:0] result;
    wire         busy, done;

    reg signed [7:0]  A [0:15], B [0:15];   // A[4*row + col]
    reg signed [19:0] got;
    integer i, j, k, n, p, s, want, clocks, errors, jobs, seed;
    integer mults, flips, f_off, seed_p, z;
    reg     counting;

    systolic_top dut (.clk(clk), .rst_n(rst_n), .start(start), .zs_en(zs_en),
                      .relu_en(relu_en), .a_flat(a_flat), .b_flat(b_flat),
                      .result(result), .busy(busy), .done(done));

    always #2 clk = ~clk;                   // 4 ns clock

    // Collect the multiplier inputs and "go" of all 16 PEs
    wire [15:0]  go;
    wire [255:0] m_in;
    reg  [255:0] m_old;
    genvar r, c;
    generate
        for (r = 0; r < 4; r = r + 1) begin : gr
            for (c = 0; c < 4; c = c + 1) begin : gc
                assign go[4*r + c] = dut.u_array.row[r].col[c].u_pe.go;
                assign m_in[16*(4*r + c) +: 16] =
                    {dut.u_array.row[r].col[c].u_pe.a_m,
                     dut.u_array.row[r].col[c].u_pe.b_m};
            end
        end
    endgenerate

    // Every clock: count multiplies, and multiplier input bits that flipped
    integer q;
    always @(negedge clk) if (counting) begin
        for (q = 0; q < 16; q = q + 1)  if (go[q] && busy && !dut.load) mults = mults + 1;
        for (q = 0; q < 256; q = q + 1) if (m_in[q] !== m_old[q]) flips = flips + 1;
        m_old = m_in;
    end

    task fail(input integer id);
        begin errors = errors + 1; $display("  FAIL in check %0d", id); end
    endtask

    // Fill both matrices with one value each
    task fill(input signed [7:0] x, input signed [7:0] y);
        for (i = 0; i < 16; i = i + 1) begin A[i] = x; B[i] = y; end
    endtask

    task press_start(input zs, input rl);
        begin
            for (i = 0; i < 16; i = i + 1) begin
                a_flat[8*i +: 8] = A[i]; b_flat[8*i +: 8] = B[i];
            end
            zs_en = zs; relu_en = rl;
            start = 1; @(negedge clk); start = 0;
        end
    endtask

    // Wait for done, then compare all 16 answers with normal maths
    task finish_job(input rl);
        begin
            clocks = 0;
            while (!done && clocks < 50) begin @(negedge clk); clocks = clocks + 1; end
            if (clocks !== 12) fail(1);     // 1 LOAD + 11 COMPUTE
            for (i = 0; i < 4; i = i + 1)
                for (j = 0; j < 4; j = j + 1) begin
                    want = 0;
                    for (k = 0; k < 4; k = k + 1) want = want + A[4*i + k] * B[4*k + j];
                    if (rl && want < 0) want = 0;
                    got = result[20*(4*i + j) +: 20];
                    if (got !== want) fail(2);
                end
            jobs = jobs + 1;
        end
    endtask

    // Same matrices with every zero-skip / ReLU setting
    task all_modes;
        for (n = 0; n < 4; n = n + 1) begin press_start(n[0], n[1]); finish_job(n[1]); end
    endtask

    initial begin
        clk = 0; rst_n = 0; start = 0; zs_en = 0; relu_en = 0;
        a_flat = 0; b_flat = 0; errors = 0; jobs = 0; seed = 7;
        mults = 0; flips = 0; m_old = 0; counting = 0;
        @(negedge clk); rst_n = 1;

        // 1. Extreme values
        fill(-128, -128); all_modes;        // biggest answer:   65536
        fill(-128,  127); all_modes;        // most negative:   -65024
        fill( 127,  127); all_modes;
        fill(   0,    0); all_modes;
        fill(   0, -128); all_modes;
        $display("Extreme values:      errors=%0d", errors);

        // 2. Reset in the middle of a job, at every possible clock
        for (p = 0; p < 12; p = p + 1) begin
            fill(100, -50); press_start(1, 0);
            repeat (p) @(negedge clk);
            rst_n = 0; @(negedge clk); rst_n = 1;
            if (busy !== 0 || done !== 0 || result !== 320'd0) fail(3);
            fill(3, 4); press_start(1, 0); finish_job(0);   // must work normally again
        end
        $display("Reset during a job:  errors=%0d", errors);

        // 3. start held high while busy: must be ignored
        fill(-9, 11); press_start(1, 0);
        start = 1;                          // finish_job checks it still takes 12 clocks
        fork
            begin repeat (9) @(negedge clk); start = 0; end
            finish_job(0);
        join
        $display("start while busy:    errors=%0d", errors);

        // 4. Random jobs, all settings
        for (p = 0; p < 1000; p = p + 1) begin
            for (i = 0; i < 16; i = i + 1) begin A[i] = $random(seed); B[i] = $random(seed); end
            press_start(p[0], p[1]); finish_job(p[1]);
        end
        $display("1000 random jobs:    errors=%0d", errors);

        // 5. Different amounts of zeros in A: 100 jobs with skip OFF,
        //    then the same 100 jobs with skip ON
        $display("\nZeros in A | Multiplies done | Input bit flips OFF -> ON");
        for (p = 0; p <= 75; p = p + 25) begin
            seed_p = seed;
            for (z = 0; z < 2; z = z + 1) begin     // z = 0: skip OFF, 1: ON
                seed = seed_p; mults = 0; flips = 0; counting = 1;
                for (s = 0; s < 100; s = s + 1) begin
                    for (i = 0; i < 16; i = i + 1) begin
                        A[i] = $random(seed); if (A[i] == 0) A[i] = 1;
                        B[i] = $random(seed); if (B[i] == 0) B[i] = 1;
                        if (((i*5 + s) % 16) * 100 < p * 16) A[i] = 0;  // p% zeros
                    end
                    press_start(z[0], 0); finish_job(0);
                end
                counting = 0;
                if (z == 0) f_off = flips;
            end
            $display("   %2d%%     |  %4d of 6400   | %0d -> %0d (%0d%% fewer)",
                     p, mults, f_off, flips, (100*(f_off - flips) + f_off/2) / f_off);
        end

        $display("\nJobs checked: %0d", jobs);
        if (errors == 0) $display("ALL VERIFICATION TESTS PASSED");
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule

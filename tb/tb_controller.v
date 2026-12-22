`timescale 1ns/1ps
module tb_controller;
    reg        clk, rst_n, start;
    wire       load, feed, busy, done;
    wire [3:0] count;
    integer    n_load, n_feed, n_comp, errors;

    controller dut (.clk(clk), .rst_n(rst_n), .start(start), .load(load),
                    .feed(feed), .count(count), .busy(busy), .done(done));

    always #2 clk = ~clk;                      // 4 ns clock

    // Compare one value with what we expect
    task check(input integer got, input integer want);
        if (got !== want) begin
            errors = errors + 1;
            $display("  FAIL: got %0d, expected %0d", got, want);
        end
    endtask

    // Run one job and count how long each part takes
    task job;
        begin
            n_load = 0; n_feed = 0; n_comp = 0;
            start = 1; @(negedge clk); start = 0;
            while (busy === 1'b1 && n_comp < 50) begin   // 50 = safety limit
                if (load) n_load = n_load + 1;
                else      n_comp = n_comp + 1;
                if (feed) n_feed = n_feed + 1;
                start = (n_comp == 5);         // extra start: must be ignored
                @(negedge clk);
            end
            start = 0;
            $display("load=%0d feed=%0d compute=%0d done=%0d",
                     n_load, n_feed, n_comp, done);
            check(n_load, 1);
            check(n_feed, 4);
            check(n_comp, 11);
            check(done, 1);
        end
    endtask

    initial begin
        $dumpfile("controller.vcd");
        $dumpvars(0, tb_controller);
        clk = 0; rst_n = 0; start = 0; errors = 0;
        @(negedge clk); rst_n = 1;

        repeat (3) @(negedge clk);             // no start: must stay in IDLE
        check(busy, 0); check(done, 0);

        $display("Job 1:"); job;
        repeat (3) @(negedge clk);
        check(done, 1);                        // done must stay on
        $display("Job 2:"); job;               // a new job straight from DONE

        $display("Reset in the middle of a job:");
        start = 1; @(negedge clk); start = 0;
        repeat (5) @(negedge clk);
        check(busy, 1);                        // it was working
        rst_n = 0; @(negedge clk); rst_n = 1;
        check(busy, 0); check(done, 0);        // back in IDLE
        $display("busy=%0d done=%0d", busy, done);

        if (errors == 0) $display("ALL CONTROLLER TESTS PASSED");
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule

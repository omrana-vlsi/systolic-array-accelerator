`timescale 1ns/1ps
module tb_pe;
    reg clk, rst_n, clr;
    reg signed [7:0] a, b;
    wire signed [7:0]  ao_on, bo_on, ao_off, bo_off;
    wire signed [19:0] acc_on, acc_off;
    integer chg_on, chg_off;     // how often the multiplier inputs change

    // Two PEs with the same inputs: one skips zeros, one does not
    pe dut_on  (.clk(clk), .rst_n(rst_n), .clr(clr), .zs_en(1'b1),
                .a_in(a), .b_in(b), .a_out(ao_on), .b_out(bo_on), .acc(acc_on));
    pe dut_off (.clk(clk), .rst_n(rst_n), .clr(clr), .zs_en(1'b0),
                .a_in(a), .b_in(b), .a_out(ao_off), .b_out(bo_off), .acc(acc_off));

    always #2 clk = ~clk;        // 4 ns clock

    // count changes at each multiplier's inputs (after reset)
    always @(dut_on.a_m  or dut_on.b_m)  if (rst_n) chg_on  = chg_on  + 1;
    always @(dut_off.a_m or dut_off.b_m) if (rst_n) chg_off = chg_off + 1;

    // give one pair of inputs, then wait one clock
    task send(input signed [7:0] x, input signed [7:0] y);
        begin a = x; b = y; @(negedge clk); end
    endtask

    // both PEs must match the expected sum
    task check(input signed [19:0] want);
        if (acc_on === want && acc_off === want)
            $display("PASS: ON=%0d OFF=%0d", acc_on, acc_off);
        else
            $display("FAIL: ON=%0d OFF=%0d expected=%0d", acc_on, acc_off, want);
    endtask

    initial begin
        $dumpfile("pe.vcd");
        $dumpvars(0, tb_pe);
        clk = 0; rst_n = 0; clr = 0; a = 0; b = 0;
        chg_on = 0; chg_off = 0;
        @(negedge clk); rst_n = 1;

        send(3, 4);          //  12
        send(0, 9);          //  zero: skip
        send(-5, 6);         // -30 -> -18
        send(7, 0);          //  zero: skip
        send(0, 0);          //  zero: skip
        send(-7, -8);        //  56 -> 38
        send(127, 127);      //  16129 -> 16167
        send(0, 0);          //  one extra clock for the last add
        check(16167);
        $display("Multiplier input changes: ON=%0d OFF=%0d", chg_on, chg_off);

        clr = 1; send(0, 0); clr = 0;
        check(0);            // clear works

        send(-128, -128);    // most negative inputs
        send(0, 0);
        check(16384);
        $finish;
    end
endmodule

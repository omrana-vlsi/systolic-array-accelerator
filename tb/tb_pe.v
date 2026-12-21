`timescale 1ns/1ps
module tb_pe;
    reg clk = 0, rst_n = 0, clr = 0;
    reg  signed [7:0]  a = 0, b = 0;
    wire signed [7:0]  a_out, b_out;
    wire signed [19:0] acc;

    pe dut (.clk(clk), .rst_n(rst_n), .clr(clr), .a_in(a), .b_in(b),
            .a_out(a_out), .b_out(b_out), .acc(acc));

    always #2 clk = ~clk;                      // 4 ns clock

    initial begin
        $dumpfile("pe.vcd");                   // waveform file for GTKWave
        $dumpvars(0, tb_pe);                   // record all signals
        #5 rst_n = 1;                          // release reset
        @(negedge clk) begin a = 3;   b = 4;   end  // +12    -> 12
        @(negedge clk) begin a = -5;  b = 6;   end  // -30    -> -18
        @(negedge clk) begin a = -7;  b = -8;  end  // +56    -> 38
        @(negedge clk) begin a = 127; b = 127; end  // +16129 -> 16167
        @(negedge clk) begin a = 0;   b = 0;   end
        @(negedge clk) $display("acc = %0d (expected 16167) %s", acc, (acc==16167)?"PASS":"FAIL");
        clr = 1;
        @(negedge clk) clr = 0;
        $display("after clr acc = %0d (expected 0) %s", acc, (acc==0)?"PASS":"FAIL");
        $finish;
    end
endmodule

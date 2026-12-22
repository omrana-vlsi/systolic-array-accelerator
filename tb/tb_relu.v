`timescale 1ns/1ps
module tb_relu;
    reg          relu_en;
    reg  [319:0] in_flat;
    wire [319:0] out_flat;
    reg signed [19:0] x, y, want;
    integer i, errors;

    relu dut (.relu_en(relu_en), .in_flat(in_flat), .out_flat(out_flat));

    // Check all 16 outputs against the expected answer
    task check;
        begin
            #1;                                    // let the outputs settle
            $display("relu_en = %0d", relu_en);
            for (i = 0; i < 16; i = i + 1) begin
                x = in_flat[20*i +: 20];
                y = out_flat[20*i +: 20];
                want = (relu_en && x < 0) ? 0 : x;
                if (i < 5) $display("  %8d -> %8d", x, y);   // print the first 5
                if (y !== want) errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("relu.vcd");
        $dumpvars(0, tb_relu);
        errors = 0;
        for (i = 0; i < 16; i = i + 1)
            in_flat[20*i +: 20] = (i - 8) * 1000;  // mix of negative and positive
        in_flat[ 0 +: 20] = -18;                   // small negative
        in_flat[20 +: 20] = 38;                    // small positive
        in_flat[40 +: 20] = 0;                     // zero
        in_flat[60 +: 20] = -65024;                // most negative result possible
        in_flat[80 +: 20] = 65536;                 // biggest result possible
        relu_en = 1; check;
        relu_en = 0; check;
        if (errors == 0) $display("ALL RELU TESTS PASSED");
        else             $display("FAIL: %0d wrong", errors);
        $finish;
    end
endmodule

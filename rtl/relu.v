// ReLU on the 16 final results: negative -> 0, others unchanged
module relu (
    input          relu_en,   // 1 = ReLU ON, 0 = pass everything through
    input  [319:0] in_flat,   // 16 results x 20 bits, from the array
    output [319:0] out_flat   // same layout, after ReLU
);
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : r
            wire [19:0] x = in_flat[20*i +: 20];       // pick result number i
            // x[19] is the sign bit: 1 means negative
            assign out_flat[20*i +: 20] = (relu_en && x[19]) ? 20'd0 : x;
        end
    endgenerate
endmodule

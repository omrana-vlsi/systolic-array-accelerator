// Reference design for the size comparison: 32-bit ALU, 8 operations,
// registered inputs and outputs, no multiplier
module alu_ref (
    input             clk, rst_n,
    input      [31:0] a, b,
    input      [2:0]  op,
    output reg [31:0] y
);
    reg [31:0] a_r, b_r;
    reg [2:0]  op_r;
    always @(posedge clk or negedge rst_n)
        if (!rst_n) begin
            a_r <= 0; b_r <= 0; op_r <= 0; y <= 0;
        end else begin
            a_r <= a; b_r <= b; op_r <= op;
            case (op_r)
                3'd0: y <= a_r + b_r;
                3'd1: y <= a_r - b_r;
                3'd2: y <= a_r & b_r;
                3'd3: y <= a_r | b_r;
                3'd4: y <= a_r ^ b_r;
                3'd5: y <= ~a_r;
                3'd6: y <= a_r << b_r[4:0];
                3'd7: y <= a_r >> b_r[4:0];
            endcase
        end
endmodule

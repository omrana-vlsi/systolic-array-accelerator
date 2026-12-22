// Controller FSM: IDLE -> LOAD -> COMPUTE (11 clocks) -> DONE
module controller (
    input            clk,
    input            rst_n,   // active-low reset
    input            start,   // 1 for one clock = begin a new job
    output           load,    // 1 = store A and B, clear the accumulators
    output           feed,    // 1 = send numbers into the array
    output reg [3:0] count,   // which COMPUTE clock we are in: 0 to 10
    output           busy,    // 1 = working
    output           done     // 1 = answers are ready
);
    // A name for each state
    localparam IDLE    = 2'd0,
               LOAD    = 2'd1,
               COMPUTE = 2'd2,
               DONE    = 2'd3;

    localparam LAST = 4'd10;  // 11 clocks, counted 0 to 10

    reg [1:0] state;          // remembers the current state

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            count <= 4'd0;
        end else begin
            case (state)
                IDLE:    if (start) state <= LOAD;     // wait for start
                LOAD:    begin
                             state <= COMPUTE;         // LOAD takes 1 clock
                             count <= 4'd0;
                         end
                COMPUTE: if (count == LAST) state <= DONE;
                         else               count <= count + 4'd1;
                DONE:    if (start) state <= LOAD;     // hold until a new job
            endcase
        end
    end

    // The outputs depend only on the state and the counter
    assign load = (state == LOAD);
    assign feed = (state == COMPUTE) && (count < 4'd4);   // 4 clocks of data
    assign busy = (state == LOAD) || (state == COMPUTE);
    assign done = (state == DONE);
endmodule

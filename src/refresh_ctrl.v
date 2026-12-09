// Temperature-aware DRAM refresh controller (Mealy FSM)
// Intervals are in clock cycles. At 10 MHz: 78 cycles = 7.8 us, 39 cycles = 3.9 us.
module refresh_ctrl #(
    parameter NORMAL_INT = 78,  // refresh interval at normal temperature
    parameter HOT_INT    = 39,  // half the interval when hot (double refresh rate)
    parameter TRFC       = 4    // cycles to wait for a refresh to complete
)(
    input  wire       clk,
    input  wire       rst,       // synchronous, active-high
    input  wire       hot_raw,   // temperature sensor flag (asynchronous)
    input  wire       busy,      // memory busy with an access
    output reg        pre_cmd,   // precharge-all command
    output reg        ref_cmd,   // refresh command
    output wire [1:0] state_out, // current state, for observation
    output wire       hot_sync   // synchronized temperature flag
);
    localparam IDLE = 2'd0, PRE = 2'd1, WAIT = 2'd2;

    reg [1:0] state;
    reg [7:0] timer, wait_cnt;
    reg       hot_meta, hot;   // two-flip-flop synchronizer for the sensor

    wire expire = (timer == 0);

    assign state_out = state;
    assign hot_sync  = hot;

    // Mealy outputs: depend on the current state AND the inputs
    always @(*) begin
        pre_cmd = (state == IDLE) && expire && !busy;
        ref_cmd = (state == PRE);
    end

    always @(posedge clk) begin
        if (rst) begin
            hot_meta <= 1'b0;
            hot      <= 1'b0;
            state    <= IDLE;
            timer    <= NORMAL_INT - 1;
            wait_cnt <= 0;
        end else begin
            hot_meta <= hot_raw;
            hot      <= hot_meta;

            if (!expire) timer <= timer - 1;

            case (state)
                IDLE: if (pre_cmd) begin
                    // Reload value chosen by the temperature input
                    timer <= (hot ? HOT_INT : NORMAL_INT) - 1;
                    state <= PRE;
                end
                PRE: begin
                    wait_cnt <= TRFC - 1;
                    state    <= WAIT;
                end
                WAIT: if (wait_cnt == 0) state <= IDLE;
                      else               wait_cnt <= wait_cnt - 1;
                default: state <= IDLE;
            endcase
        end
    end
endmodule

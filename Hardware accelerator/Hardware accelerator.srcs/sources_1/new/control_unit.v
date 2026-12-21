`timescale 1ns / 1ps

// 5-state FSM sequencing rows 0..3 for Y = Activation(W*X + B)
module control_unit #(
    parameter NUM_MACS = 4
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    output reg        mac_clear,
    output reg        mac_en,
    output reg  [1:0] row_sel,
    output reg        y_wr_en,
    output reg  [1:0] y_wr_idx,
    output reg        busy,
    output reg        done
);

    localparam [2:0] S_IDLE    = 3'd0,
                     S_CLEAR   = 3'd1,
                     S_COMPUTE = 3'd2,
                     S_STORE   = 3'd3,
                     S_DONE    = 3'd4;

    reg [2:0] state, next_state;
    reg [1:0] row_idx;

    // State register and row counter
    always @(posedge clk) begin
        if (rst) begin
            state   <= S_IDLE;
            row_idx <= 2'd0;
        end else begin
            state <= next_state;

            if (state == S_IDLE && start) begin
                row_idx <= 2'd0;
            end else if (state == S_STORE) begin
                row_idx <= row_idx + 2'd1;
            end
        end
    end

    // Next-state transitions
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:    if (start) next_state = S_CLEAR;
            S_CLEAR:   next_state = S_COMPUTE;
            S_COMPUTE: next_state = S_STORE;
            S_STORE:   next_state = (row_idx == (NUM_MACS - 1)) ? S_DONE : S_CLEAR;
            S_DONE:    if (!start) next_state = S_IDLE;
            default:   next_state = S_IDLE;
        endcase
    end

    // Output control signals
    always @(*) begin
        mac_clear = 1'b0;
        mac_en    = 1'b0;
        row_sel   = row_idx;
        y_wr_en   = 1'b0;
        y_wr_idx  = row_idx;
        busy      = 1'b0;
        done      = 1'b0;

        case (state)
            S_IDLE:    busy = 1'b0;
            S_CLEAR:   begin mac_clear = 1'b1; busy = 1'b1; end
            S_COMPUTE: begin mac_en    = 1'b1; busy = 1'b1; end
            S_STORE:   begin y_wr_en   = 1'b1; busy = 1'b1; end
            S_DONE:    done = 1'b1;
            default: ;
        endcase
    end

endmodule

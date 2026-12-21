`timescale 1ns / 1ps

// Parallel array of NUM_MACS MAC units with combined dot-product output
module mac_array #(
    parameter NUM_MACS   = 4,
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 24
)(
    input  wire                              clk,
    input  wire                              rst,
    input  wire                              clear,
    input  wire                              en,
    input  wire [NUM_MACS*DATA_WIDTH-1:0]    a_vec,
    input  wire [NUM_MACS*DATA_WIDTH-1:0]    w_vec,
    output wire [NUM_MACS*ACC_WIDTH-1:0]     mac_out_vec,
    output wire signed [ACC_WIDTH-1:0]       sum_out
);

    wire signed [ACC_WIDTH-1:0] lane_acc [0:NUM_MACS-1];

    // Instantiate parallel MAC lanes
    genvar i;
    generate
        for (i = 0; i < NUM_MACS; i = i + 1) begin : gen_mac
            wire signed [DATA_WIDTH-1:0] a_lane;
            wire signed [DATA_WIDTH-1:0] w_lane;

            assign a_lane = a_vec[(i+1)*DATA_WIDTH-1 : i*DATA_WIDTH];
            assign w_lane = w_vec[(i+1)*DATA_WIDTH-1 : i*DATA_WIDTH];

            mac_unit #(
                .DATA_WIDTH(DATA_WIDTH),
                .ACC_WIDTH(ACC_WIDTH)
            ) u_mac (
                .clk     (clk),
                .rst     (rst),
                .clear   (clear),
                .en      (en),
                .a       (a_lane),
                .b       (w_lane),
                .acc_out (lane_acc[i])
            );

            assign mac_out_vec[(i+1)*ACC_WIDTH-1 : i*ACC_WIDTH] = lane_acc[i];
        end
    endgenerate

    // Adder tree summing all 4 MAC lanes
    wire signed [ACC_WIDTH-1:0] sum_01;
    wire signed [ACC_WIDTH-1:0] sum_23;

    assign sum_01  = lane_acc[0] + lane_acc[1];
    assign sum_23  = lane_acc[2] + lane_acc[3];
    assign sum_out = sum_01 + sum_23;

endmodule

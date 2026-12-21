`timescale 1ns / 1ps

// Top-level 4-MAC AI/ML accelerator: Y = Activation(W * X + B)
module accelerator #(
    parameter NUM_MACS   = 4,
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 24
)(
    input  wire                          clk,
    input  wire                          rst,
    input  wire                          start,
    input  wire                          relu_en,
    input  wire                          wr_en,
    input  wire [1:0]                    wr_sel,
    input  wire [1:0]                    wr_row,
    input  wire [1:0]                    wr_col,
    input  wire signed [DATA_WIDTH-1:0]  wr_data,
    input  wire [1:0]                    y_rd_idx,
    output wire signed [ACC_WIDTH-1:0]   y_rd_data,
    output wire                          busy,
    output wire                          done
);

    wire                           mac_clear;
    wire                           mac_en;
    wire [1:0]                     row_sel;
    wire                           y_wr_en;
    wire [1:0]                     y_wr_idx;
    wire [NUM_MACS*DATA_WIDTH-1:0] x_vec;
    wire [NUM_MACS*DATA_WIDTH-1:0] w_row_vec;
    wire signed [DATA_WIDTH-1:0]   b_val;
    wire [NUM_MACS*ACC_WIDTH-1:0]  mac_out_vec_unused;
    wire signed [ACC_WIDTH-1:0]    mac_sum_out;
    wire signed [ACC_WIDTH-1:0]    b_val_ext;
    wire signed [ACC_WIDTH-1:0]    pre_act_sum;
    wire signed [ACC_WIDTH-1:0]    act_out;

    // Control FSM
    control_unit #(
        .NUM_MACS(NUM_MACS)
    ) u_control (
        .clk       (clk),
        .rst       (rst),
        .start     (start),
        .mac_clear (mac_clear),
        .mac_en    (mac_en),
        .row_sel   (row_sel),
        .y_wr_en   (y_wr_en),
        .y_wr_idx  (y_wr_idx),
        .busy      (busy),
        .done      (done)
    );

    // Local storage for X, W, B, and Y
    reg_file #(
        .NUM_MACS  (NUM_MACS),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH)
    ) u_reg_file (
        .clk       (clk),
        .rst       (rst),
        .wr_en     (wr_en),
        .wr_sel    (wr_sel),
        .wr_row    (wr_row),
        .wr_col    (wr_col),
        .wr_data   (wr_data),
        .row_sel   (row_sel),
        .x_vec     (x_vec),
        .w_row_vec (w_row_vec),
        .b_val     (b_val),
        .y_wr_en   (y_wr_en),
        .y_wr_idx  (y_wr_idx),
        .y_wr_data (act_out),
        .y_rd_idx  (y_rd_idx),
        .y_rd_data (y_rd_data)
    );

    // Parallel 4-MAC compute array
    mac_array #(
        .NUM_MACS  (NUM_MACS),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH)
    ) u_mac_array (
        .clk         (clk),
        .rst         (rst),
        .clear       (mac_clear),
        .en          (mac_en),
        .a_vec       (x_vec),
        .w_vec       (w_row_vec),
        .mac_out_vec (mac_out_vec_unused),
        .sum_out     (mac_sum_out)
    );

    // Bias addition and optional ReLU activation
    assign b_val_ext   = {{(ACC_WIDTH - DATA_WIDTH){b_val[DATA_WIDTH-1]}}, b_val};
    assign pre_act_sum = mac_sum_out + b_val_ext;

    activation_relu #(
        .ACC_WIDTH(ACC_WIDTH)
    ) u_relu (
        .relu_en  (relu_en),
        .data_in  (pre_act_sum),
        .data_out (act_out)
    );

endmodule

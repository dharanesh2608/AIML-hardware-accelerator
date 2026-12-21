`timescale 1ns / 1ps

// ReLU activation: clamps negative values to 0 when relu_en is high
module activation_relu #(
    parameter ACC_WIDTH = 24
)(
    input  wire                        relu_en,
    input  wire signed [ACC_WIDTH-1:0] data_in,
    output wire signed [ACC_WIDTH-1:0] data_out
);

    wire is_negative;
    assign is_negative = data_in[ACC_WIDTH-1];

    assign data_out = (relu_en && is_negative) ? {ACC_WIDTH{1'b0}} : data_in;

endmodule

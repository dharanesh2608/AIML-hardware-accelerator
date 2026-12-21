`timescale 1ns / 1ps

// Single signed Multiply-Accumulate (MAC) unit: acc_out <= acc_out + (a * b)
module mac_unit #(
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 24
)(
    input  wire                         clk,
    input  wire                         rst,
    input  wire                         clear,
    input  wire                         en,
    input  wire signed [DATA_WIDTH-1:0] a,
    input  wire signed [DATA_WIDTH-1:0] b,
    output reg  signed [ACC_WIDTH-1:0]  acc_out
);

    wire signed [2*DATA_WIDTH-1:0] product;
    wire signed [ACC_WIDTH-1:0]    product_ext;

    // Signed multiply and sign-extend to ACC_WIDTH
    assign product     = a * b;
    assign product_ext = {{(ACC_WIDTH - 2*DATA_WIDTH){product[2*DATA_WIDTH-1]}}, product};

    // Accumulate on clock edge
    always @(posedge clk) begin
        if (rst) begin
            acc_out <= {ACC_WIDTH{1'b0}};
        end else if (clear) begin
            acc_out <= {ACC_WIDTH{1'b0}};
        end else if (en) begin
            acc_out <= acc_out + product_ext;
        end
    end

endmodule

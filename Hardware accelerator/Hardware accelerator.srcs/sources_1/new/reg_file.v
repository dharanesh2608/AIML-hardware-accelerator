`timescale 1ns / 1ps

// Local register file storing X, W (4x4), B, and Y
// wr_sel: 0 = X[wr_col], 1 = W[wr_row][wr_col], 2 = B[wr_col]
module reg_file #(
    parameter NUM_MACS   = 4,
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH  = 24
)(
    input  wire                              clk,
    input  wire                              rst,
    input  wire                              wr_en,
    input  wire [1:0]                        wr_sel,
    input  wire [1:0]                        wr_row,
    input  wire [1:0]                        wr_col,
    input  wire signed [DATA_WIDTH-1:0]      wr_data,
    input  wire [1:0]                        row_sel,
    output wire [NUM_MACS*DATA_WIDTH-1:0]    x_vec,
    output wire [NUM_MACS*DATA_WIDTH-1:0]    w_row_vec,
    output wire signed [DATA_WIDTH-1:0]      b_val,
    input  wire                              y_wr_en,
    input  wire [1:0]                        y_wr_idx,
    input  wire signed [ACC_WIDTH-1:0]       y_wr_data,
    input  wire [1:0]                        y_rd_idx,
    output wire signed [ACC_WIDTH-1:0]       y_rd_data
);

    localparam SEL_X = 2'd0;
    localparam SEL_W = 2'd1;
    localparam SEL_B = 2'd2;

    reg signed [DATA_WIDTH-1:0] mem_x [0:NUM_MACS-1];
    reg signed [DATA_WIDTH-1:0] mem_w [0:NUM_MACS-1][0:NUM_MACS-1];
    reg signed [DATA_WIDTH-1:0] mem_b [0:NUM_MACS-1];
    reg signed [ACC_WIDTH-1:0]  mem_y [0:NUM_MACS-1];

    integer r, c;

    // Synchronous write for X, W, B, and Y
    always @(posedge clk) begin
        if (rst) begin
            for (r = 0; r < NUM_MACS; r = r + 1) begin
                mem_x[r] <= {DATA_WIDTH{1'b0}};
                mem_b[r] <= {DATA_WIDTH{1'b0}};
                mem_y[r] <= {ACC_WIDTH{1'b0}};
                for (c = 0; c < NUM_MACS; c = c + 1) begin
                    mem_w[r][c] <= {DATA_WIDTH{1'b0}};
                end
            end
        end else begin
            if (wr_en) begin
                case (wr_sel)
                    SEL_X: mem_x[wr_col]         <= wr_data;
                    SEL_W: mem_w[wr_row][wr_col] <= wr_data;
                    SEL_B: mem_b[wr_col]         <= wr_data;
                    default: ;
                endcase
            end

            if (y_wr_en) begin
                mem_y[y_wr_idx] <= y_wr_data;
            end
        end
    end

    // Parallel readback of X and selected row of W
    genvar i;
    generate
        for (i = 0; i < NUM_MACS; i = i + 1) begin : gen_pack
            assign x_vec[(i+1)*DATA_WIDTH-1 : i*DATA_WIDTH]     = mem_x[i];
            assign w_row_vec[(i+1)*DATA_WIDTH-1 : i*DATA_WIDTH] = mem_w[row_sel][i];
        end
    endgenerate

    assign b_val     = mem_b[row_sel];
    assign y_rd_data = mem_y[y_rd_idx];

endmodule

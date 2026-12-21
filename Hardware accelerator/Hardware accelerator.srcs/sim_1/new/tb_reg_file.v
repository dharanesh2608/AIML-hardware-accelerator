`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_reg_file
// Description:
//   Self-checking testbench for reg_file.
//   Verifies loading X, W (4x4), B, parallel vector readback, and Y storage.
//////////////////////////////////////////////////////////////////////////////////

module tb_reg_file;

    localparam NUM_MACS   = 4;
    localparam DATA_WIDTH = 8;
    localparam ACC_WIDTH  = 24;
    localparam CLK_PERIOD = 10;

    reg                              clk;
    reg                              rst;
    reg                              wr_en;
    reg  [1:0]                       wr_sel;
    reg  [1:0]                       wr_row;
    reg  [1:0]                       wr_col;
    reg  signed [DATA_WIDTH-1:0]     wr_data;
    reg  [1:0]                       row_sel;
    wire [NUM_MACS*DATA_WIDTH-1:0]   x_vec;
    wire [NUM_MACS*DATA_WIDTH-1:0]   w_row_vec;
    wire signed [DATA_WIDTH-1:0]     b_val;
    reg                              y_wr_en;
    reg  [1:0]                       y_wr_idx;
    reg  signed [ACC_WIDTH-1:0]      y_wr_data;
    reg  [1:0]                       y_rd_idx;
    wire signed [ACC_WIDTH-1:0]      y_rd_data;

    integer error_count;
    integer i;

    reg_file #(
        .NUM_MACS  (NUM_MACS),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH)
    ) dut (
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
        .y_wr_data (y_wr_data),
        .y_rd_idx  (y_rd_idx),
        .y_rd_data (y_rd_data)
    );

    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    initial begin
        error_count = 0;
        rst       = 1'b1;
        wr_en     = 1'b0;
        wr_sel    = 2'd0;
        wr_row    = 2'd0;
        wr_col    = 2'd0;
        wr_data   = 8'sd0;
        row_sel   = 2'd0;
        y_wr_en   = 1'b0;
        y_wr_idx  = 2'd0;
        y_wr_data = 24'sd0;
        y_rd_idx  = 2'd0;

        @(posedge clk); #1;
        rst = 1'b0;

        // 1. Load X = [1, 2, 3, 4]
        wr_en  = 1'b1;
        wr_sel = 2'd0;
        for (i = 0; i < 4; i = i + 1) begin
            wr_col  = i[1:0];
            wr_data = i + 1;
            @(posedge clk); #1;
        end

        // 2. Load Row 2 of W = [-1, -2, 3, 4] and B[2] = 10
        wr_sel = 2'd1;
        wr_row = 2'd2;
        wr_col = 2'd0; wr_data = -8'sd1; @(posedge clk); #1;
        wr_col = 2'd1; wr_data = -8'sd2; @(posedge clk); #1;
        wr_col = 2'd2; wr_data =  8'sd3; @(posedge clk); #1;
        wr_col = 2'd3; wr_data =  8'sd4; @(posedge clk); #1;

        wr_sel = 2'd2;
        wr_col = 2'd2; wr_data = 8'sd10; @(posedge clk); #1;
        wr_en  = 1'b0;

        // 3. Verify X and Row 2 of W, B
        row_sel = 2'd2;
        #1;
        if (x_vec !== {8'sd4, 8'sd3, 8'sd2, 8'sd1}) begin
            $display("[FAIL] x_vec mismatch");
            error_count = error_count + 1;
        end else begin
            $display("[PASS] x_vec = [4, 3, 2, 1]");
        end

        if (w_row_vec !== {8'sd4, 8'sd3, -8'sd2, -8'sd1}) begin
            $display("[FAIL] w_row_vec mismatch");
            error_count = error_count + 1;
        end else begin
            $display("[PASS] w_row_vec(row 2) = [4, 3, -2, -1]");
        end

        if (b_val !== 8'sd10) begin
            $display("[FAIL] b_val mismatch");
            error_count = error_count + 1;
        end else begin
            $display("[PASS] b_val(row 2) = 10");
        end

        // 4. Write and read back Y[1] = 1234
        y_wr_en   = 1'b1;
        y_wr_idx  = 2'd1;
        y_wr_data = 24'sd1234;
        @(posedge clk); #1;
        y_wr_en   = 1'b0;

        y_rd_idx = 2'd1;
        #1;
        if (y_rd_data !== 24'sd1234) begin
            $display("[FAIL] y_rd_data mismatch");
            error_count = error_count + 1;
        end else begin
            $display("[PASS] y_rd_data(idx 1) = 1234");
        end

        $display("--------------------------------------------------");
        if (error_count == 0)
            $display("ALL REG_FILE TESTS PASSED!");
        else
            $display("REG_FILE TESTS FAILED: %0d error(s)", error_count);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule

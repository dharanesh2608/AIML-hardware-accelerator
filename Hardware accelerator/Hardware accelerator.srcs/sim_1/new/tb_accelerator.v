`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_accelerator
// Description:
//   End-to-end self-checking testbench for the 4-MAC AI/ML accelerator.
//   Computes Y = Activation(W * X + B) for a 4-neuron layer:
//     X = [1, 2, 3, 4]
//     W = [ [ 1,  2,  3,  4],
//           [-1, -2, -3, -4],
//           [ 2, -1,  0,  3],
//           [ 0,  0,  0,  0] ]
//     B = [5, 2, -4, -10]
//
//   Raw (W*X + B) = [35, -28, 8, -10]
//   With ReLU     = [35,   0, 8,   0]
//////////////////////////////////////////////////////////////////////////////////

module tb_accelerator;

    localparam NUM_MACS   = 4;
    localparam DATA_WIDTH = 8;
    localparam ACC_WIDTH  = 24;
    localparam CLK_PERIOD = 10;

    localparam SEL_X = 2'd0;
    localparam SEL_W = 2'd1;
    localparam SEL_B = 2'd2;

    reg                         clk;
    reg                         rst;
    reg                         start;
    reg                         relu_en;
    reg                         wr_en;
    reg  [1:0]                  wr_sel;
    reg  [1:0]                  wr_row;
    reg  [1:0]                  wr_col;
    reg  signed [DATA_WIDTH-1:0] wr_data;
    reg  [1:0]                  y_rd_idx;
    wire signed [ACC_WIDTH-1:0] y_rd_data;
    wire                        busy;
    wire                        done;

    integer error_count;
    integer cycle_count;

    accelerator #(
        .NUM_MACS  (NUM_MACS),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH)
    ) dut (
        .clk       (clk),
        .rst       (rst),
        .start     (start),
        .relu_en   (relu_en),
        .wr_en     (wr_en),
        .wr_sel    (wr_sel),
        .wr_row    (wr_row),
        .wr_col    (wr_col),
        .wr_data   (wr_data),
        .y_rd_idx  (y_rd_idx),
        .y_rd_data (y_rd_data),
        .busy      (busy),
        .done      (done)
    );

    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // Helper task to write one value into reg_file
    task write_mem;
        input [1:0]                   sel;
        input [1:0]                   row;
        input [1:0]                   col;
        input signed [DATA_WIDTH-1:0] val;
        begin
            wr_en   = 1'b1;
            wr_sel  = sel;
            wr_row  = row;
            wr_col  = col;
            wr_data = val;
            @(posedge clk); #1;
            wr_en   = 1'b0;
        end
    endtask

    // Helper task to check Y[idx]
    task check_y;
        input [1:0]                  idx;
        input signed [ACC_WIDTH-1:0] expected;
        begin
            y_rd_idx = idx;
            #1;
            if (y_rd_data !== expected) begin
                $display("[FAIL] Y[%0d] | Expected: %0d, Got: %0d", idx, expected, y_rd_data);
                error_count = error_count + 1;
            end else begin
                $display("[PASS] Y[%0d] = %0d", idx, y_rd_data);
            end
        end
    endtask

    // Helper task to run accelerator and count cycles
    task run_layer;
        begin
            cycle_count = 0;
            start = 1'b1;
            @(posedge clk); #1;
            start = 1'b0;
            while (!done) begin
                @(posedge clk); #1;
                cycle_count = cycle_count + 1;
            end
            $display("Computation finished in %0d clock cycles after start.", cycle_count);
        end
    endtask

    initial begin
        error_count = 0;
        rst      = 1'b1;
        start    = 1'b0;
        relu_en  = 1'b1;
        wr_en    = 1'b0;
        wr_sel   = 2'd0;
        wr_row   = 2'd0;
        wr_col   = 2'd0;
        wr_data  = 8'sd0;
        y_rd_idx = 2'd0;

        @(posedge clk); #1;
        rst = 1'b0;

        // ---------------------------------------------------------------------
        // Load X = [1, 2, 3, 4]
        // ---------------------------------------------------------------------
        write_mem(SEL_X, 2'd0, 2'd0, 8'sd1);
        write_mem(SEL_X, 2'd0, 2'd1, 8'sd2);
        write_mem(SEL_X, 2'd0, 2'd2, 8'sd3);
        write_mem(SEL_X, 2'd0, 2'd3, 8'sd4);

        // ---------------------------------------------------------------------
        // Load W (4x4)
        // ---------------------------------------------------------------------
        // Row 0: [1, 2, 3, 4]
        write_mem(SEL_W, 2'd0, 2'd0, 8'sd1);
        write_mem(SEL_W, 2'd0, 2'd1, 8'sd2);
        write_mem(SEL_W, 2'd0, 2'd2, 8'sd3);
        write_mem(SEL_W, 2'd0, 2'd3, 8'sd4);

        // Row 1: [-1, -2, -3, -4]
        write_mem(SEL_W, 2'd1, 2'd0, -8'sd1);
        write_mem(SEL_W, 2'd1, 2'd1, -8'sd2);
        write_mem(SEL_W, 2'd1, 2'd2, -8'sd3);
        write_mem(SEL_W, 2'd1, 2'd3, -8'sd4);

        // Row 2: [2, -1, 0, 3]
        write_mem(SEL_W, 2'd2, 2'd0, 8'sd2);
        write_mem(SEL_W, 2'd2, 2'd1, -8'sd1);
        write_mem(SEL_W, 2'd2, 2'd2, 8'sd0);
        write_mem(SEL_W, 2'd2, 2'd3, 8'sd3);

        // Row 3: [0, 0, 0, 0]
        write_mem(SEL_W, 2'd3, 2'd0, 8'sd0);
        write_mem(SEL_W, 2'd3, 2'd1, 8'sd0);
        write_mem(SEL_W, 2'd3, 2'd2, 8'sd0);
        write_mem(SEL_W, 2'd3, 2'd3, 8'sd0);

        // ---------------------------------------------------------------------
        // Load B = [5, 2, -4, -10]
        // ---------------------------------------------------------------------
        write_mem(SEL_B, 2'd0, 2'd0,  8'sd5);
        write_mem(SEL_B, 2'd0, 2'd1,  8'sd2);
        write_mem(SEL_B, 2'd0, 2'd2, -8'sd4);
        write_mem(SEL_B, 2'd0, 2'd3, -8'sd10);

        // ---------------------------------------------------------------------
        // Test 1: Run with ReLU enabled (Expected: [35, 0, 8, 0])
        // ---------------------------------------------------------------------
        $display("=== Test 1: Y = ReLU(W*X + B) ===");
        relu_en = 1'b1;
        run_layer();
        check_y(2'd0, 24'sd35);
        check_y(2'd1, 24'sd0);
        check_y(2'd2, 24'sd8);
        check_y(2'd3, 24'sd0);

        // Wait 1 cycle so FSM returns to S_IDLE
        @(posedge clk); #1;

        // ---------------------------------------------------------------------
        // Test 2: Run with ReLU disabled (Expected: [35, -28, 8, -10])
        // ---------------------------------------------------------------------
        $display("=== Test 2: Y = W*X + B (No ReLU) ===");
        relu_en = 1'b0;
        run_layer();
        check_y(2'd0, 24'sd35);
        check_y(2'd1, -24'sd28);
        check_y(2'd2, 24'sd8);
        check_y(2'd3, -24'sd10);

        $display("--------------------------------------------------");
        if (error_count == 0)
            $display("ALL ACCELERATOR TESTS PASSED!");
        else
            $display("ACCELERATOR TESTS FAILED: %0d error(s)", error_count);
        $display("--------------------------------------------------");
        $finish;
    end

endmodule

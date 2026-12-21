`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_mac_array
// Description:
//   Self-checking testbench for mac_array (4 parallel MAC units).
//   Tests:
//     1. Reset
//     2. Single-cycle 4-element parallel vector dot product
//     3. Multi-cycle accumulation across all 4 lanes (e.g., 8-element vector)
//     4. Clear and negative signed values
//////////////////////////////////////////////////////////////////////////////////

module tb_mac_array;

    localparam NUM_MACS   = 4;
    localparam DATA_WIDTH = 8;
    localparam ACC_WIDTH  = 24;
    localparam CLK_PERIOD = 10;

    reg                              clk;
    reg                              rst;
    reg                              clear;
    reg                              en;
    reg  [NUM_MACS*DATA_WIDTH-1:0]   a_vec;
    reg  [NUM_MACS*DATA_WIDTH-1:0]   w_vec;
    wire [NUM_MACS*ACC_WIDTH-1:0]    mac_out_vec;
    wire signed [ACC_WIDTH-1:0]      sum_out;

    integer error_count;

    // Convenience wires to inspect individual MAC lane outputs in waveform
    wire signed [ACC_WIDTH-1:0] mac0 = mac_out_vec[1*ACC_WIDTH-1 : 0*ACC_WIDTH];
    wire signed [ACC_WIDTH-1:0] mac1 = mac_out_vec[2*ACC_WIDTH-1 : 1*ACC_WIDTH];
    wire signed [ACC_WIDTH-1:0] mac2 = mac_out_vec[3*ACC_WIDTH-1 : 2*ACC_WIDTH];
    wire signed [ACC_WIDTH-1:0] mac3 = mac_out_vec[4*ACC_WIDTH-1 : 3*ACC_WIDTH];

    // Instantiate DUT
    mac_array #(
        .NUM_MACS  (NUM_MACS),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH (ACC_WIDTH)
    ) dut (
        .clk         (clk),
        .rst         (rst),
        .clear       (clear),
        .en          (en),
        .a_vec       (a_vec),
        .w_vec       (w_vec),
        .mac_out_vec (mac_out_vec),
        .sum_out     (sum_out)
    );

    // Clock generation
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    task check_sum;
        input signed [ACC_WIDTH-1:0] expected;
        input [8*45-1:0] test_name;
        begin
            if (sum_out !== expected) begin
                $display("[FAIL] %0s | Expected sum_out: %0d, Got: %0d (time=%0t)",
                         test_name, expected, sum_out, $time);
                error_count = error_count + 1;
            end else begin
                $display("[PASS] %0s | sum_out = %0d [lanes: %0d, %0d, %0d, %0d]",
                         test_name, sum_out, mac0, mac1, mac2, mac3);
            end
        end
    endtask

    initial begin
        error_count = 0;
        rst   = 1'b1;
        clear = 1'b0;
        en    = 1'b0;
        a_vec = {(NUM_MACS*DATA_WIDTH){1'b0}};
        w_vec = {(NUM_MACS*DATA_WIDTH){1'b0}};

        // 1. Reset
        @(posedge clk); #1;
        check_sum(24'sd0, "Reset");
        rst = 1'b0;

        // 2. Single-cycle 4-element parallel dot product:
        //    X = [1, 2, 3, 4], W = [5, 6, 7, 8]
        //    Y = (1*5) + (2*6) + (3*7) + (4*8) = 5 + 12 + 21 + 32 = 70
        en    = 1'b1;
        a_vec = {8'sd4, 8'sd3, 8'sd2, 8'sd1}; // {X3, X2, X1, X0}
        w_vec = {8'sd8, 8'sd7, 8'sd6, 8'sd5}; // {W3, W2, W1, W0}
        @(posedge clk); #1;
        check_sum(24'sd70, "4-element parallel dot product");

        // 3. Multi-cycle accumulation (second batch of 4 elements):
        //    X_next = [-2, 3, -4, 5], W_next = [2, -1, 3, 4]
        //    Batch 2 = (5*4) + (-4*3) + (3*-1) + (-2*2) = 20 - 12 - 3 - 4 = 1
        //    Total sum_out = 70 + 1 = 71
        a_vec = {-8'sd2, 8'sd3, -8'sd4, 8'sd5};
        w_vec = { 8'sd2, -8'sd1, 8'sd3, 8'sd4};
        @(posedge clk); #1;
        check_sum(24'sd71, "Multi-cycle accumulation (8 elements)");

        // 4. Clear and test all-negative dot product
        en    = 1'b0;
        clear = 1'b1;
        @(posedge clk); #1;
        check_sum(24'sd0, "Clear array");
        clear = 1'b0;

        en    = 1'b1;
        a_vec = {-8'sd10, 8'sd5, -8'sd3, 8'sd2};
        w_vec = { 8'sd4, -8'sd6,  8'sd7, -8'sd8};
        // (-10*4) + (5*-6) + (-3*7) + (2*-8) = -40 - 30 - 21 - 16 = -107
        @(posedge clk); #1;
        check_sum(-24'sd107, "Signed negative dot product");

        // Summary
        $display("--------------------------------------------------");
        if (error_count == 0) begin
            $display("ALL MAC_ARRAY TESTS PASSED!");
        end else begin
            $display("MAC_ARRAY TESTS FAILED: %0d error(s)", error_count);
        end
        $display("--------------------------------------------------");
        $finish;
    end

endmodule

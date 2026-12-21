`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: tb_mac_unit
// Description:
//   Self-checking testbench for mac_unit.
//   Tests reset, positive accumulation, negative numbers, hold (en=0), and clear.
//////////////////////////////////////////////////////////////////////////////////

module tb_mac_unit;

    localparam DATA_WIDTH = 8;
    localparam ACC_WIDTH  = 24;
    localparam CLK_PERIOD = 10; // 100 MHz clock

    reg                         clk;
    reg                         rst;
    reg                         clear;
    reg                         en;
    reg  signed [DATA_WIDTH-1:0] a;
    reg  signed [DATA_WIDTH-1:0] b;
    wire signed [ACC_WIDTH-1:0]  acc_out;

    integer error_count;

    // Instantiate Device Under Test (DUT)
    mac_unit #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk     (clk),
        .rst     (rst),
        .clear   (clear),
        .en      (en),
        .a       (a),
        .b       (b),
        .acc_out (acc_out)
    );

    // Clock generation
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // Helper task to check expected accumulator output
    task check_acc;
        input signed [ACC_WIDTH-1:0] expected;
        input [8*40-1:0] test_name;
        begin
            if (acc_out !== expected) begin
                $display("[FAIL] %0s | Expected: %0d, Got: %0d (time=%0t)",
                         test_name, expected, acc_out, $time);
                error_count = error_count + 1;
            end else begin
                $display("[PASS] %0s | acc_out = %0d (time=%0t)",
                         test_name, acc_out, $time);
            end
        end
    endtask

    initial begin
        error_count = 0;
        rst   = 1'b1;
        clear = 1'b0;
        en    = 1'b0;
        a     = 8'sd0;
        b     = 8'sd0;

        // 1. Test synchronous reset
        @(posedge clk);
        #1;
        check_acc(24'sd0, "Reset");

        rst = 1'b0;

        // 2. Test vector dot product: (3 * 4) + (-2 * 5) + (-4 * -6)
        //    = 12 - 10 + 24 = 26
        en = 1'b1;
        a  = 8'sd3;  b = 8'sd4;
        @(posedge clk); #1;
        check_acc(24'sd12, "3 * 4 = 12");

        a  = -8'sd2; b = 8'sd5;
        @(posedge clk); #1;
        check_acc(24'sd2, "12 + (-2 * 5) = 2");

        a  = -8'sd4; b = -8'sd6;
        @(posedge clk); #1;
        check_acc(24'sd26, "2 + (-4 * -6) = 26");

        // 3. Test hold when en = 0
        en = 1'b0;
        a  = 8'sd10; b = 8'sd10;
        @(posedge clk); #1;
        check_acc(24'sd26, "Hold (en=0)");

        // 4. Test clear
        clear = 1'b1;
        @(posedge clk); #1;
        check_acc(24'sd0, "Clear accumulator");
        clear = 1'b0;

        // 5. Test boundary values: -128 * 127 = -16256
        en = 1'b1;
        a  = -8'sd128; b = 8'sd127;
        @(posedge clk); #1;
        check_acc(-24'sd16256, "Boundary (-128 * 127)");

        // Summary
        $display("-----------------------------------------");
        if (error_count == 0) begin
            $display("ALL TESTS PASSED!");
        end else begin
            $display("TESTS FAILED: %0d error(s)", error_count);
        end
        $display("-----------------------------------------");
        $finish;
    end

endmodule

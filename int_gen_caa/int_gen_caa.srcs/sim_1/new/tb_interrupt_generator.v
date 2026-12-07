`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////
// Testbench: tb_interrupt_generator
// Tests required by the lab:
//   1. Reset asserted for 5 consecutive clock cycles at the start
//   2a. sig_in high for 5 clocks with int_en = 1 -> int_out goes high, ONE event
//   2b. sig_in high for 5 clocks with int_en = 0 -> int_out stays low
//   3. Once int_out is high, it stays high until int_clr
// Extra:
//   4. Reset while an interrupt is pending clears int_out (sys_rst is the
//      same line the SW_RST_REG pulse drives in the AXI wrapper)
//////////////////////////////////////////////////////////////////////////////

module tb_interrupt_generator;

    reg  sys_clk;
    reg  sys_rst;
    reg  int_en;
    reg  int_clr;
    reg  sig_in;
    wire int_out;

    integer errors = 0;

    // Instantiate the DUT
    interrupt_generator uut (
        .sys_clk (sys_clk),
        .sys_rst (sys_rst),
        .int_en  (int_en),
        .int_clr (int_clr),
        .sig_in  (sig_in),
        .int_out (int_out)
    );

    // 50 MHz clock (20 ns period)
    initial sys_clk = 0;
    always #10 sys_clk = ~sys_clk;

    // Simple checker: prints PASS/FAIL and counts errors
    task check;
        input            expected;
        input [8*64-1:0] msg;
    begin
        if (int_out !== expected) begin
            $display("[%0t] FAIL: %0s (int_out = %b, expected %b)", $time, msg, int_out, expected);
            errors = errors + 1;
        end else
            $display("[%0t] PASS: %0s", $time, msg);
    end
    endtask

    // Stimulus changes and checks happen on the FALLING edge, half a clock
    // away from the rising edge the DUT uses. This avoids TB/DUT races.
    initial begin
        // Initialize all inputs
        sys_rst = 1'b1;
        int_en  = 1'b0;
        int_clr = 1'b0;
        sig_in  = 1'b0;

        // ---------------------------------------------------------------
        // Test 1: Assert reset for 5 consecutive clock cycles
        // ---------------------------------------------------------------
        repeat (5) @(negedge sys_clk);
        check(1'b0, "Test 1: int_out is 0 during reset");

        sys_rst = 1'b0;
        @(negedge sys_clk);

        // ---------------------------------------------------------------
        // Test 2a: sig_in high for 5 cycles with int_en = 1
        // int_out goes high and only ONE event is detected
        // ---------------------------------------------------------------
        int_en = 1'b1;
        @(negedge sys_clk);

        sig_in = 1'b1;
        @(negedge sys_clk);                 // 1st clock with sig_in high
        check(1'b1, "Test 2a: int_out asserted on sig_in rising edge");

        // Clear while sig_in is STILL high: if the design were level-
        // sensitive, int_out would come back. Edge-sensitive -> stays 0.
        int_clr = 1'b1;
        @(negedge sys_clk);                 // 2nd clock
        int_clr = 1'b0;
        repeat (3) @(negedge sys_clk);      // 3rd, 4th, 5th clock
        check(1'b0, "Test 2a: only one event while sig_in held high 5 clocks");
        sig_in = 1'b0;
        @(negedge sys_clk);

        // ---------------------------------------------------------------
        // Test 2b: sig_in high for 5 cycles with int_en = 0
        // int_out must NOT go high
        // ---------------------------------------------------------------
        int_en = 1'b0;
        @(negedge sys_clk);

        sig_in = 1'b1;
        repeat (5) @(negedge sys_clk);
        check(1'b0, "Test 2b: int_out stays low when int_en = 0");
        sig_in = 1'b0;
        @(negedge sys_clk);

        // ---------------------------------------------------------------
        // Test 3: once asserted, int_out stays high until int_clr
        // ---------------------------------------------------------------
        int_en = 1'b1;
        @(negedge sys_clk);

        sig_in = 1'b1;
        @(negedge sys_clk);
        sig_in = 1'b0;

        // Wait several cycles without clearing, also drop int_en:
        // int_out must still hold
        int_en = 1'b0;
        repeat (5) @(negedge sys_clk);
        check(1'b1, "Test 3: int_out remains high without int_clr");

        int_clr = 1'b1;
        @(negedge sys_clk);
        int_clr = 1'b0;
        check(1'b0, "Test 3: int_out cleared by int_clr");
        @(negedge sys_clk);

        // ---------------------------------------------------------------
        // Test 4 (extra): 1-clock reset pulse clears a pending interrupt
        // ---------------------------------------------------------------
        int_en = 1'b1;
        sig_in = 1'b1;
        @(negedge sys_clk);
        sig_in = 1'b0;
        check(1'b1, "Test 4: interrupt pending before reset pulse");

        sys_rst = 1'b1;                     // one-clock pulse, like sw_rst
        @(negedge sys_clk);
        sys_rst = 1'b0;
        check(1'b0, "Test 4: 1-clock reset pulse clears int_out");

        repeat (3) @(negedge sys_clk);
        if (errors == 0)
            $display("All tests completed: ALL PASSED");
        else
            $display("All tests completed: %0d FAILURE(S)", errors);
        $finish;
    end

endmodule

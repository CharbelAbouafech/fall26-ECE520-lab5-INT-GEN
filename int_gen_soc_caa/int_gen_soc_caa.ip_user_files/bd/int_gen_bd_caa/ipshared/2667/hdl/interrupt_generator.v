`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////
// Module:  interrupt_generator
// Description: Converts a rising edge on sig_in into a level-triggered
//              interrupt output. The interrupt asserts only when int_en
//              is active and remains asserted until cleared by int_clr.
//
// Reset: sys_rst is ACTIVE HIGH and synchronous. At the AXI wrapper level
//        it is driven by (~S_AXI_ARESETN | sw_rst), where sw_rst is the
//        one-clock pulse from SW_RST_REG (offset 0x14).
//////////////////////////////////////////////////////////////////////////////

module interrupt_generator(
    input sys_clk,      // 50 MHz system clock from PS
    input sys_rst,      // Active-high synchronous reset (~AXI_RESET_N | sw_rst)
    input int_en,       // Interrupt enable from AXI register block
    input int_clr,      // Interrupt clear from AXI register block
    input sig_in,       // Event input (rising edge = new event)
    output reg int_out  // Level-triggered interrupt output
);

    // Delayed copy of sig_in for rising edge detection
    reg sig_in_d;

    always @(posedge sys_clk) begin
        if (sys_rst) begin
            // Synchronous reset: clear all registers
            sig_in_d <= 1'b0;
            int_out  <= 1'b0;
        end else begin
            // Capture previous value of sig_in for edge detection
            sig_in_d <= sig_in;

            // Interrupt control priority:
            //   1. Clear has highest priority (software acknowledge)
            //   2. Set on rising edge of sig_in when enabled
            //   3. Otherwise hold current value (latched output)
            if (int_clr)
                int_out <= 1'b0;
            else if (int_en && sig_in && !sig_in_d)
                int_out <= 1'b1;
        end
    end

endmodule

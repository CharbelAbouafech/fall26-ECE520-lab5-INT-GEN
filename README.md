<img width="734" height="1096" alt="Screenshot 2026-12-07 132052" src="https://github.com/user-attachments/assets/a717a7ab-2af9-4144-a4e2-014fd1b8c7ca" /># ECE 520/L - Lab 5: Interrupt Generator

**Author: Charbel Abou Afech**

## Overview

This lab makes a custom AXI4-Lite IP that creates interrupts on the Zybo Z7-10. The IP watches an input signal, and when it sees a rising edge it raises an interrupt to the Zynq processor. The interrupt stays on until software clears it. A C program in Vitis handles the interrupt and gives a simple menu on the serial terminal.

## Design

The interrupt_generator module finds the rising edge of its input, so one event gives only one interrupt even if the input stays high. The interrupt only happens when it is enabled, and it stays high until it is cleared.

The module was put inside an AXI4-Lite IP with six registers. They hold the FPGA revision, interrupt enable, interrupt clear, interrupt status, generate interrupt, and software reset. Writing 1 to clear, generate, or reset makes a one-clock pulse. The IP output is connected to the Zynq interrupt input in the block design.



## Software

The C program sets up the Zynq interrupt controller and then waits for a key in a loop. The keys can make an interrupt, enable or disable interrupts, clear them, print the registers, and reset the interrupt counter. When an interrupt happens, the interrupt routine adds one to the counter, prints a message, and clears the interrupt.

## Results

Two testbenches were used. The first one tests the module by itself and checks reset, one interrupt per event, no interrupt when disabled, and that the interrupt stays on until cleared. The second one tests the whole IP through the AXI bus, including the new software reset register. Both passed all their checks.

<img width="818" height="770" alt="Screenshot 2026-12-07 132037" src="https://github.com/user-attachments/assets/4a955b8c-1285-404b-a383-352d030cf944" />

<img width="734" height="1096" alt="Screenshot 2026-12-07 132052" src="https://github.com/user-attachments/assets/f57fd561-6092-4dd7-933a-5b7347a07064" />




On the board, every menu option worked. Each interrupt was received and cleared, the counter went up each time, and no interrupt happened when interrupts were disabled.



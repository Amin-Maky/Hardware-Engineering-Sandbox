`timescale 1ns / 1ps

module tb_top_mul_regs();

    // Input signals are defined as regs
    reg clk;
    reg rst;
    reg start;

    // Output signals are defined as wires
    wire done;

    // Instantiate the top module
    top_mul_regs uut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .done(done)
    );

    // Clock generation (10 ns period -> 100 MHz frequency)
    always #5 clk = ~clk;

    initial begin
        // Initialization
        clk = 0;
        rst = 1;
        start = 0;

        // Wait for a few clock cycles, then release reset
        #20;
        rst = 0;

        // Wait a bit for the system to stabilize, then assert start
        #20;
        start = 1;

        // Deassert the start signal after one or two clock cycles
        #20;
        start = 0;

        // Wait until the done signal goes high
        wait(done == 1'b1);

        // Wait for a few nanoseconds after completion, then stop the simulation
        #50;
        $stop; // or $finish
    end

endmodule


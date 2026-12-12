// ============================================================
// Step 7-B: Top-level testbench module
// File: tb/tb_<dut>.sv
// ============================================================
`timescale 1ns/1ps

import <dut>_tb_pkg::*;

module tb_<dut>;

    // ---- Clock -------------------------------------------------------
    // rst_n is internal to the interface; driver.reset_dut() drives it.
    // tb_top must NOT touch rst_n — single-driver rule.
    logic clk;
    initial  clk = 1'b0;
    always #(CLK_PERIOD / 2) clk = ~clk;

    // ---- Interface ---------------------------------------------------
    // <dut>_if takes only clk as a port; rst_n is declared inside.
    <dut>_if intf (.clk(clk));

    // ---- DUT ---------------------------------------------------------
    // Replace signal names with the actual DUT port list.
    <dut> dut_inst (
        .clk        (intf.clk),
        .rst_n      (intf.rst_n),
        .in_data    (intf.in_data),
        .start      (intf.start),
        .out_result (intf.out_result),
        .out_data   (intf.out_data),
        .done       (intf.done)
    );

    // ---- Global watchdog (independent thread) -----------------------
    // Fires if env.run() never returns — protects against deadlock.
    initial begin : watchdog
        repeat (WATCHDOG_LIMIT) @(posedge clk);
        $fatal(1, "[WATCHDOG] Timed out after %0d cycles!", WATCHDOG_LIMIT);
    end

    // ---- Main test ---------------------------------------------------
    initial begin : test_main
        <dut>_environment env;
        env = new(intf);
        env.run();      // blocks until drain completes
        $finish;
    end

endmodule


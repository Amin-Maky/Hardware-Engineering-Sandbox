//=============================================================================
// File Name   : tb_<dut_name>.sv
// DUT         : <dut_name>
// Simulator   : Vivado XSim / QuestaSim / VCS
// Description : Layered SystemVerilog Testbench (Interface + SVA + OOP + FCov)
//=============================================================================

`timescale 1ns / 1ps
`default_nettype none

//-----------------------------------------------------------------------------
// STEP 1: Verification Package (Shared Parameters, Types & Classes)
//-----------------------------------------------------------------------------
package <dut>_tb_pkg;

    // 1.1 Global DUT & TB Configuration Parameters
    // (If you need to change the data width or number of tests, modify them here only)
    parameter int DATA_WIDTH      = 16;
    parameter int RESULT_WIDTH    = $clog2(DATA_WIDTH + 1); // Automatic width calculation using $clog2
    parameter int PAYLOAD_LEN     = 16;

    // 1.2 Timing & Simulation Control Constants
    parameter time CLK_PERIOD     = 10ns; // 100 MHz
    parameter int  RESET_CYCLES   = 5;
    parameter int  NUM_RANDOM_RUNS= 20;
    parameter int  WATCHDOG_LIMIT = 50_000; // Using "_" for readability of large numbers

    // 1.3 Clean Data Type Aliases (Prevents repeating logic [WIDTH-1:0] throughout the code)
    typedef logic [DATA_WIDTH-1:0]   data_t;
    typedef logic [RESULT_WIDTH-1:0] result_t;

    // 1.4 Test Scenario Enumeration
    // (Combination of Directed Corner Cases and Constrained Random)
    typedef enum int unsigned {
        SCEN_CORNER_ZERO      = 0,
        SCEN_CORNER_MAX       = 1,
        SCEN_CORNER_ALTERNATE = 2, // e.g., 16'hAAAA / 16'h5555 for bit interference testing
        SCEN_RANDOM           = 3
    } scenario_e;

    //-----------------------------------------------------------------------------
    // STEP 4: Transaction Class & Constrained-Random Stimulus
    //-----------------------------------------------------------------------------
    // Note 1 (What is a Transaction?):
    // A Transaction bundles all signals of a single bus operation into one object.
    // Instead of thinking about individual pins toggling at every clock, the TB 
    // components communicate by passing these high-level packets via Mailboxes.
    class <dut>_transaction;

        //-------------------------------------------------------------------------
        // 4.1 Stimulus Fields (Inputs to DUT - Declared as 'rand' or 'randc')
        //-------------------------------------------------------------------------
        // - 'rand' : Standard random (like rolling a die; values can repeat).
        // - 'randc': Cyclic random (like dealing cards; doesn't repeat until all 
        //            possible values have been generated). Great for opcodes/modes!
        rand  data_t       in_data;
        randc op_mode_e    op_mode;     // Example enum from Step 1
        rand  int unsigned start_delay; // Random idle cycles between transactions

        //-------------------------------------------------------------------------
        // 4.2 Observed Fields (Outputs from DUT - MUST NOT be 'rand')
        //-------------------------------------------------------------------------
        // The Monitor fills these fields when sampling the interface.
        result_t out_result;
        data_t   out_data;
        logic    done;

        //-------------------------------------------------------------------------
        // 4.3 Constraints (Guiding the Random Solver towards Corner Cases)
        //-------------------------------------------------------------------------
        // Note 2 (Why weighted distributions 'dist'?):
        // Pure randomness rarely hits 32-bit/16-bit corner cases (e.g., 0x0000, 0xFFFF).
        // Using 'dist' forces the solver to hit critical edge cases frequently.
        //   ':=' assigns weight to EVERY single value in a range.
        //   ':/' divides the weight equally across the ENTIRE range.
        constraint c_data_corners {
            in_data dist {
                '0                  := 10,  // 10% weight: All zeros (Minimum)
                '1                  := 10,  // 10% weight: All ones  (Maximum)
                DATA_WIDTH'(16'hAAAA) := 5, //  5% weight: Alternating bits (1010...)
                DATA_WIDTH'(16'h5555) := 5, //  5% weight: Alternating bits (0101...)
                [1 : ('1 - 1)]      :/ 70   // 70% weight shared across all normal values (you can also use the below code)
                
                [1 : {DATA_WIDTH{1'b1}} - 1] :/ 70
                // OR using your clean typedef cast:
                [data_t'(1) : data_t'('1) - 1'b1] :/ 70

            };
        }
        

        // Controlling protocol timing (e.g., testing back-to-back vs. delayed starts)
        constraint c_timing {
            start_delay dist {
                0       := 50, // 50% chance of back-to-back transactions (stress test!)
                [1 : 5] :/ 50  // 50% chance of 1 to 5 idle cycles between transactions
            };
        }

        //-------------------------------------------------------------------------
        // 4.4 Utility Methods (Deep Copy & Print)
        //-------------------------------------------------------------------------
        // Note 3 (Why Deep Copy is critical):
        // Class variables are handles (pointers). If the Generator re-randomizes the 
        // same object handle in a loop without cloning it via copy(), it will overwrite 
        // the transactions already sitting in the Mailbox waiting for the Driver!
        function <dut>_transaction copy();
            copy = new();
            copy.in_data     = this.in_data;
            copy.op_mode     = this.op_mode;
            copy.start_delay = this.start_delay;
            copy.out_result  = this.out_result;
            copy.out_data    = this.out_data;
            copy.done        = this.done;
            return copy;
        endfunction : copy

        // Helper function for clean debug logs in the console
        function void display(string tag = "TR");
            $display("[%0t] [%s] op=%s | in_data=0x%0h (delay=%0d) | out_res=0x%0h | done=%0b",
                     $time, tag, op_mode.name(), in_data, start_delay, out_result, done);
        endfunction : display

    endclass : <dut>_transaction

    //=============================================================================
    // QUICK FIX FOR STEP 1 & STEP 4 (Update these lines in your existing pkg):
    // 1. In Step 1.4, add 'op_mode_e' or use 'scenario_e' consistently:
    //    typedef enum logic [1:0] { OP_ADD = 2'b00, OP_SUB = 2'b01, OP_AND = 2'b10, OP_OR = 2'b11 } op_mode_e;
    // 2. In Step 4.3 (line 82), replace [1 : ('1 - 1)] with XSim-safe syntax:
    //    [data_t'(1) : data_t'('1) - 1'b1] :/ 70
    //=============================================================================


    //-----------------------------------------------------------------------------
    // STEP 5: Stimulus Generation & Pin Driving (Generator & Driver Classes)
    //-----------------------------------------------------------------------------
    
    //=========================================================================
    // 5.1 Generator Class (The Producer)
    //=========================================================================
    // Note 1 (Separation of Concerns):
    // The Generator operates purely at the transaction level. It has NO access 
    // to the virtual interface or clock, meaning you can change the physical pin 
    // protocol without ever touching the stimulus generation logic.
    class <dut>_generator;

        // Parameterized Mailbox for type-safe communication with the Driver
        mailbox #(<dut>_transaction) gen2drv_mbx;
        
        // Total number of transactions to generate
        int num_transactions;

        // Blueprint object handle
        <dut>_transaction blueprint_tr;

        // Constructor: Connects the shared mailbox handle from the Environment
        function new(mailbox #(<dut>_transaction) gen2drv_mbx, int num_transactions = NUM_RANDOM_RUNS);
            this.gen2drv_mbx      = gen2drv_mbx;
            this.num_transactions = num_transactions;
            this.blueprint_tr     = new();
        endfunction : new

        // Helper Task: Randomize with inline constraints, clone, and send
        // Note 2 (Why clone via copy()?):
        // Calling gen2drv_mbx.put(blueprint_tr) directly would pass the SAME memory 
        // handle every time, overwriting previous transactions in the FIFO queue!
        task send_Corner_or_Rand(scenario_e scen);
            case (scen)
                SCEN_CORNER_ZERO: begin
                    if (!blueprint_tr.randomize() with { in_data == '0; start_delay == 0; })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_ZERO!");
                end
                SCEN_CORNER_MAX: begin
                    if (!blueprint_tr.randomize() with { in_data == '1; start_delay == 0; })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_MAX!");
                end
                SCEN_CORNER_ALTERNATE: begin
                    if (!blueprint_tr.randomize() with { in_data == DATA_WIDTH'(16'hAAAA); })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_ALTERNATE!");
                end
                default: begin // SCEN_RANDOM (Uses default class constraints)
                    if (!blueprint_tr.randomize())
                        $fatal(1, "[GEN] Standard randomization failed!");
                end
            endcase

            // CRITICAL: Always put a deep copy into the mailbox!
            gen2drv_mbx.put(blueprint_tr.copy());
        endtask : send_Corner_or_Rand

        // Main Generator Execution Task
        task run();
            $display("[%0t] [GEN] Starting generation of %0d transactions...", $time, num_transactions);

            // Phase A: Deterministic Directed Corner Cases (Guaranteed hits early in sim)
            send_Corner_or_Rand(SCEN_CORNER_ZERO);
            send_Corner_or_Rand(SCEN_CORNER_MAX);
            send_Corner_or_Rand(SCEN_CORNER_ALTERNATE);

            // Phase B: Constrained-Random Stress Testing for the remaining runs
            for (int i = 3; i < num_transactions; i++) begin
                send_Corner_or_Rand(SCEN_RANDOM);
            end

            $display("[%0t] [GEN] All %0d transactions queued into Mailbox.", $time, num_transactions);
        endtask : run

    endclass : <dut>_generator


    //=========================================================================
    // 5.2 Driver Class / Bus Functional Model (The Consumer)
    //=========================================================================
    // Note 3 (Bridging Dynamic OOP to Static Hardware):
    // Classes are dynamic objects, while interfaces are static modules. The Driver 
    // uses a 'virtual interface' pointer restricted to the .DRV modport to drive 
    // physical pins safely via the clocking block (@vif.drv_cb).
    class <dut>_driver;

        // Virtual interface handle with DRV modport access control
        virtual <dut>_if.DRV vif;

        // Shared Mailbox handle to pull transactions from the Generator
        mailbox #(<dut>_transaction) gen2drv_mbx;

        // Constructor
        function new(virtual <dut>_if.DRV vif, mailbox #(<dut>_transaction) gen2drv_mbx);
            this.vif         = vif;
            this.gen2drv_mbx = gen2drv_mbx;
        endfunction : new

        //---------------------------------------------------------------------
        // Task 1: Standard Hardware Reset Sequence
        //---------------------------------------------------------------------
        // Initializes all TB-driven pins to known values ('0) to prevent X-propagation
        // into the DUT at time 0.
        task reset_dut();
            $display("[%0t] [DRV] Asserting Hardware Reset for %0d cycles...", $time, RESET_CYCLES);
            vif.drv_cb.rst_n   <= 1'b0;
            vif.drv_cb.start   <= 1'b0;
            vif.drv_cb.in_data <= '0;
            
            repeat (RESET_CYCLES) @(vif.drv_cb);
            
            vif.drv_cb.rst_n   <= 1'b1;
            @(vif.drv_cb); // Wait one stabilization cycle after reset release
            $display("[%0t] [DRV] Hardware Reset Released.", $time);
        endtask : reset_dut

        //---------------------------------------------------------------------
        // Task 2: Single Transaction Pin-Level Handshake
        //---------------------------------------------------------------------
        task drive_transaction(<dut>_transaction tr);
            // 1. Apply randomized idle cycles before starting (0 = back-to-back stress)
            repeat (tr.start_delay) @(vif.drv_cb);

            // 2. Drive payload and assert 'start' trigger synchronously
            @(vif.drv_cb);
            vif.drv_cb.in_data <= tr.in_data;
            vif.drv_cb.start   <= 1'b1;

            // 3. De-assert 'start' on the very next clock edge (Single-cycle pulse)
            @(vif.drv_cb);
            vif.drv_cb.start   <= 1'b0;

            // 4. Wait for DUT completion handshake:
            // - For Multi-Cycle DUTs: Wait in a loop until 'done' is strictly 1'b1.
            //   (Note: SVA timeout or Global Watchdog will catch hangs if 'done' never arrives).
            // - For Single-Cycle Combinational/Registered DUTs where 'done' pulses 
            //   immediately on the cycle after 'start', this check resolves immediately.
            while (vif.drv_cb.done !== 1'b1) begin
                @(vif.drv_cb);
            end
        endtask : drive_transaction

        //---------------------------------------------------------------------
        // Task 3: Main Driver Loop (Runs continuously in fork...join_none)
        //---------------------------------------------------------------------
        task run();
            <dut>_transaction tr;
            forever begin
                // Blocking call: Suspends Driver execution until a packet arrives in Mailbox
                gen2drv_mbx.get(tr);
                
                // Drive the packet onto the physical interface
                drive_transaction(tr);
            end
        endtask : run

    endclass : <dut>_driver

endpackage : <dut>_tb_pkg

`default_nettype wire

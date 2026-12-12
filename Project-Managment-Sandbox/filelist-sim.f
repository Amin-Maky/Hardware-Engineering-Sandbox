// =============================================================================
// File        : sim.f
// Description : Master filelist for RTL Simulation and Verification.
//               Inherits synthesizable files from rtl.f and adds testbench/VIPs.
// Prerequisite: Environment variable $PROJ_ROOT must be set to repository root.
// =============================================================================

// -----------------------------------------------------------------------------
// 1. Simulation-Specific Macros (+define+)
// -----------------------------------------------------------------------------
+define+SIMULATION
+define+ASSERT_ON
// +define+DUMP_VCD
// +define+FAULT_INJECTION_EN


// -----------------------------------------------------------------------------
// 2. Testbench & VIP Include Directories (+incdir+)
// -----------------------------------------------------------------------------
+incdir+${PROJ_ROOT}/tb/include
+incdir+${PROJ_ROOT}/tb/vip/axi_vip/include


// -----------------------------------------------------------------------------
// 3. Import Synthesizable RTL Filelist (-f)
// -----------------------------------------------------------------------------
// Pulls in all RTL packages, interfaces, and design modules in exact order
-f ${PROJ_ROOT}/filelists/rtl.f


// -----------------------------------------------------------------------------
// 4. Simulation Models & Behavioral Wrappers (Non-Synthesizable)
// -----------------------------------------------------------------------------
// Behavioral models for memories, PLLs, or FPGA hard blocks
${PROJ_ROOT}/tb/wrappers/sim_sram_model.sv
${PROJ_ROOT}/tb/wrappers/clk_rst_gen.sv


// -----------------------------------------------------------------------------
// 5. Verification Packages & VIPs (Verification IP)
// -----------------------------------------------------------------------------
${PROJ_ROOT}/tb/pkgs/tb_utils_pkg.sv
${PROJ_ROOT}/tb/vip/axi_vip/axi_vip_pkg.sv
${PROJ_ROOT}/tb/vip/axi_vip/axi_vip_if.sv


// -----------------------------------------------------------------------------
// 6. Testbench Components & Top-Level Testbench
// -----------------------------------------------------------------------------
// C/C++ DPI-C or Verilator harness files (if passed directly via .f)
// ${PROJ_ROOT}/tb/cpp/dpi_functions.cpp

// SystemVerilog Top Testbench
${PROJ_ROOT}/tb/sv/top_tb.sv


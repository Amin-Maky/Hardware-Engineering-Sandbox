// =============================================================================
// File        : rtl.f
// Description : Master filelist for synthesizable RTL design ONLY.
//               Used by both Simulation (Verilator/Questa/VCS) and Synthesis.
// Prerequisite: Environment variable $PROJ_ROOT must be set to repository root.
//               Note: Compile order strictly matters (Packages -> Modules -> Top).
// =============================================================================

// -----------------------------------------------------------------------------
// 1. Global Compile-Time Macros (+define+)
// -----------------------------------------------------------------------------
// Un-comment or pass via command line/Makefile to configure the design
// +define+SYNTHESIS
// +define+DATA_WIDTH=32
// +define+USE_CUSTOM_ALU


// -----------------------------------------------------------------------------
// 2. Include Directories (+incdir+)
// -----------------------------------------------------------------------------
// Directories searched when the compiler encounters `include "filename.svh"
// Do NOT put specific file names here; only directory paths.
+incdir+${PROJ_ROOT}/rtl/include
+incdir+${PROJ_ROOT}/ips/axi/include


// -----------------------------------------------------------------------------
// 3. Nested / External IP Filelists (-f / -F)
// -----------------------------------------------------------------------------
// -f : Paths inside the sub-filelist are resolved relative to current directory
//      (Safe when using ${PROJ_ROOT} inside all .f files).
// -F : Paths inside the sub-filelist are resolved relative to that .f file's location.
// -f ${PROJ_ROOT}/ips/common_cells/cells.f


// -----------------------------------------------------------------------------
// 4. Library Directories (-y and +libext+) - Optional
// -----------------------------------------------------------------------------
// Tells the compiler where to automatically look for unresolved module names
// without listing every single file manually (Great for standard cells or primitives).
// -y ${PROJ_ROOT}/rtl/lib/primitives
// +libext+.sv+.v


// -----------------------------------------------------------------------------
// 5. SystemVerilog Packages (*_pkg.sv) - MUST BE COMPILED FIRST!
// -----------------------------------------------------------------------------
// Order matters if one package imports another package.
${PROJ_ROOT}/rtl/pkgs/global_config_pkg.sv
${PROJ_ROOT}/rtl/pkgs/isa_pkg.sv
${PROJ_ROOT}/rtl/pkgs/core_types_pkg.sv


// -----------------------------------------------------------------------------
// 6. SystemVerilog Interfaces (*_if.sv)
// -----------------------------------------------------------------------------
${PROJ_ROOT}/rtl/interfaces/axi_bus_if.sv
${PROJ_ROOT}/rtl/interfaces/mem_if.sv


// -----------------------------------------------------------------------------
// 7. RTL Design Modules (Bottom-Up Hierarchy: Leaf modules -> Sub-systems)
// -----------------------------------------------------------------------------
// --- Primitives & Tech-Wrapper Modules ---
${PROJ_ROOT}/rtl/common/fifo_sync.sv
${PROJ_ROOT}/rtl/common/sram_wrapper.sv

// --- Core / Datapath Modules ---
${PROJ_ROOT}/rtl/core/alu.sv
${PROJ_ROOT}/rtl/core/regfile.sv
${PROJ_ROOT}/rtl/core/decoder.sv
${PROJ_ROOT}/rtl/core/controller.sv

// --- Peripherals ---
${PROJ_ROOT}/rtl/periph/uart_rx.sv
${PROJ_ROOT}/rtl/periph/uart_tx.sv


// -----------------------------------------------------------------------------
// 8. Top-Level Synthesizable Wrapper
// -----------------------------------------------------------------------------
${PROJ_ROOT}/rtl/top_system.sv


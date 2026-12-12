#!/usr/bin/env bash
# =============================================================================
# File        : env.sh
# Description : Master environment setup script for Hardware/RTL projects.
#               Sets directory anchors, updates PATH/PYTHONPATH, activates
#               Python venv, and configures EDA/Cross-compiler toolchains.
# Usage       : MUST BE SOURCED ->  source env.sh   (or:  . env.sh)
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Execution Guard (Prevent running as ./env.sh instead of sourcing)
# -----------------------------------------------------------------------------
# In Bash/Zsh, 'return' only succeeds inside a sourced script or function.
if ! (return 0 2>/dev/null); then
    echo "[ERROR] Do NOT execute this script directly (./env.sh)!"
    echo "        Please source it instead:  source env.sh"
    exit 1
fi

# -----------------------------------------------------------------------------
# 2. Resolve Repository Root ($PROJ_ROOT) - Compatible with Bash & Zsh
# -----------------------------------------------------------------------------
if [ -n "${BASH_SOURCE[0]}" ]; then
    _SCRIPT_PATH="${BASH_SOURCE[0]}"
elif [ -n "${ZSH_VERSION}" ]; then
    _SCRIPT_PATH="${(%):-%x}"
else
    _SCRIPT_PATH="$0"
fi

export PROJ_ROOT="$(cd "$(dirname "${_SCRIPT_PATH}")" && pwd)"
unset _SCRIPT_PATH

# -----------------------------------------------------------------------------
# 3. Project Directory Anchors (1-to-1 match with Master Directory Template)
# -----------------------------------------------------------------------------
export DOCS_DIR="${PROJ_ROOT}/docs"
export RTL_DIR="${PROJ_ROOT}/rtl"
export IPS_DIR="${PROJ_ROOT}/ips"
export FILELISTS_DIR="${PROJ_ROOT}/filelists"
export TB_DIR="${PROJ_ROOT}/tb"
export SW_DIR="${PROJ_ROOT}/sw"
export MODEL_DIR="${PROJ_ROOT}/model"
export SCRIPTS_DIR="${PROJ_ROOT}/scripts"
export SIM_DIR="${PROJ_ROOT}/sim"
export FPGA_DIR="${PROJ_ROOT}/fpga"
export ASIC_DIR="${PROJ_ROOT}/asic"

# Centralized Build / Output Directories (Out-of-tree build targets)
export SW_BUILD_DIR="${SW_DIR}/build"
export SIM_BUILD_DIR="${SIM_DIR}/build"
export FPGA_BUILD_DIR="${FPGA_DIR}/build"
export ASIC_BUILD_DIR="${ASIC_DIR}/build"

# -----------------------------------------------------------------------------
# 4. Helper Function: Idempotent PATH/PYTHONPATH Prepend
# -----------------------------------------------------------------------------
# Prevents duplicate entries if 'source env.sh' is run multiple times.
_prepend_path() {
    local var_name="$1"
    local new_dir="$2"
    eval "local current_val=\"\${${var_name}:-}\""
    if [ -d "${new_dir}" ] && [[ ":${current_val}:" != *":${new_dir}:"* ]]; then
        export "${var_name}=${new_dir}${current_val:+:${current_val}}"
    fi
}

# Add scripts/ to system PATH (run cosim_runner.py or log_parser.py anywhere)
_prepend_path PATH "${SCRIPTS_DIR}"

# Add model/ and scripts/ to PYTHONPATH (for Cocotb, ISS, Fault Injector, etc.)
_prepend_path PYTHONPATH "${MODEL_DIR}"
_prepend_path PYTHONPATH "${SCRIPTS_DIR}"
_prepend_path PYTHONPATH "${TB_DIR}/cocotb"

# -----------------------------------------------------------------------------
# 5. Python Virtual Environment Auto-Activation (Optional)
# -----------------------------------------------------------------------------
# Automatically activates .venv if present in the project root
if [ -f "${PROJ_ROOT}/.venv/bin/activate" ]; then
    # shellcheck disable=SC1091
    source "${PROJ_ROOT}/.venv/bin/activate"
fi

# -----------------------------------------------------------------------------
# 6. EDA Tools & Cross-Compiler Toolchain Configuration
# -----------------------------------------------------------------------------
# Use ':=' or ':-' so user/server pre-configured paths are not overwritten.

# Software Cross-Compiler (e.g., RISC-V or MIPS GCC Toolchain)
export CROSS_COMPILE="${CROSS_COMPILE:-riscv64-unknown-elf-}"
# _prepend_path PATH "/opt/riscv/bin"

# EDA Tool Paths (Uncomment and adjust for local workstation / university server)
# _prepend_path PATH "/tools/Xilinx/Vivado/2023.2/bin"
# _prepend_path PATH "/tools/questasim/bin"
# _prepend_path PATH "/tools/synopsys/vcs/bin"

# EDA License Servers (For commercial tools like Questa, VCS, Synopsys DC)
# export LM_LICENSE_FILE="${LM_LICENSE_FILE:-27000@license-server.univ.edu}"

unset -f _prepend_path

# -----------------------------------------------------------------------------
# 7. Quick Navigation Aliases (Quality-of-Life for Terminal Workflow)
# -----------------------------------------------------------------------------
alias cdroot='cd "${PROJ_ROOT}"'
alias cdrtl='cd "${RTL_DIR}"'
alias cdtb='cd "${TB_DIR}"'
alias cdsim='cd "${SIM_DIR}"'
alias cdsw='cd "${SW_DIR}"'
alias cdfpga='cd "${FPGA_DIR}"'

# -----------------------------------------------------------------------------
# 8. Environment Summary & Sanity Check
# -----------------------------------------------------------------------------
echo "=================================================================="
echo " Project Environment Initialized"
echo "------------------------------------------------------------------"
echo " PROJ_ROOT   : ${PROJ_ROOT}"
echo " PYTHON      : $(command -v python3 || echo 'NOT FOUND')"
echo " VERILATOR   : $(command -v verilator || echo 'NOT FOUND')"
echo " VIVADO      : $(command -v vivado || echo 'NOT FOUND')"
echo " GCC PREFIX  : ${CROSS_COMPILE} ($(command -v "${CROSS_COMPILE}gcc" || echo 'NOT FOUND'))"
echo "=================================================================="


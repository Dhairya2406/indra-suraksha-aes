# =============================================================================
# run_synthesis.tcl — Cadence Genus Synthesis Script
# Design  : aes128_engine (AES-128 Hardware Encryption Engine)
# PDK     : SKY130 (or substitute your college's available library)
# Tool    : Cadence Genus (tested on Genus 21.x+)
# Usage   : genus -f run_synthesis.tcl
#           genus -f run_synthesis.tcl | tee synthesis.log
# =============================================================================

# -----------------------------------------------------------------------------
# STEP 0: Configuration — EDIT THESE PATHS FOR YOUR SETUP
# -----------------------------------------------------------------------------

# Path to your standard cell library (.lib file)
# For SKY130:  set LIB_PATH "/path/to/sky130_fd_sc_hd__tt_025C_1v80.lib"
# For college library: ask your lab admin for the .lib path
set LIB_PATH   "/path/to/your/library.lib"

# Path to your RTL files directory
set RTL_DIR    "./rtl"

# Output directory for reports and netlists
set OUT_DIR    "./output"
file mkdir $OUT_DIR

# Target clock period in nanoseconds (20 ns = 50 MHz)
# Change to 10.0 for 100 MHz after confirming 50 MHz passes
set CLK_PERIOD 20.0

# -----------------------------------------------------------------------------
# STEP 1: Set up libraries
# -----------------------------------------------------------------------------
set_db init_lib_search_path [file dirname $LIB_PATH]
read_libs $LIB_PATH

# -----------------------------------------------------------------------------
# STEP 2: Read RTL source files
# -----------------------------------------------------------------------------
# Read in dependency order (bottom-up: primitives first, top-level last)
read_hdl -language v2001 ${RTL_DIR}/xtime.v
read_hdl -language v2001 ${RTL_DIR}/sbox.v
read_hdl -language v2001 ${RTL_DIR}/subbytes.v
read_hdl -language v2001 ${RTL_DIR}/shiftrows.v
read_hdl -language v2001 ${RTL_DIR}/mix_single_col.v
read_hdl -language v2001 ${RTL_DIR}/mixcolumns.v
read_hdl -language v2001 ${RTL_DIR}/addroundkey.v
read_hdl -language v2001 ${RTL_DIR}/key_expansion.v
read_hdl -language v2001 ${RTL_DIR}/uart_tx.v
read_hdl -language v2001 ${RTL_DIR}/aes_datapath.v
read_hdl -language v2001 ${RTL_DIR}/aes_fsm.v
read_hdl -language v2001 ${RTL_DIR}/aes128_engine.v

# Elaborate the top-level module
elaborate aes128_engine

# -----------------------------------------------------------------------------
# STEP 3: Apply timing constraints
# -----------------------------------------------------------------------------
read_sdc ./constraints/aes128_engine.sdc

# Verify constraints were read correctly
check_timing_intent

# -----------------------------------------------------------------------------
# STEP 4: Synthesize — three passes
# -----------------------------------------------------------------------------

# Pass 1: Generic synthesis (technology-independent)
# Maps RTL to generic Boolean gates
syn_generic

puts "\n=== Generic synthesis complete ===\n"

# Pass 2: Technology mapping
# Maps generic gates to cells from your standard cell library
syn_map

puts "\n=== Technology mapping complete ===\n"

# Pass 3: Optimization
# Fixes timing violations, reduces area, improves power
# Effort: medium is a good starting point; use high for final run
syn_opt -effort medium

puts "\n=== Optimization complete ===\n"

# -----------------------------------------------------------------------------
# STEP 5: Generate reports
# -----------------------------------------------------------------------------

# --- Timing Report ---
puts "\n========================================="
puts "TIMING REPORT (aes128_engine)"
puts "=========================================\n"
report_timing \
    -unconstrained \
    -num_paths 10 \
    > ${OUT_DIR}/timing_report.txt
report_timing -num_paths 10

# --- Area Report ---
puts "\n========================================="
puts "AREA REPORT (aes128_engine)"
puts "=========================================\n"
report_area > ${OUT_DIR}/area_report.txt
report_area

# --- Power Report ---
puts "\n========================================="
puts "POWER REPORT (aes128_engine)"
puts "=========================================\n"
report_power > ${OUT_DIR}/power_report.txt
report_power

# --- QoR Summary ---
puts "\n========================================="
puts "QoR SUMMARY"
puts "=========================================\n"
report_qor > ${OUT_DIR}/qor_report.txt
report_qor

# --- Design Rule Check ---
report_design_rules > ${OUT_DIR}/drc_report.txt

# -----------------------------------------------------------------------------
# STEP 6: Write output netlists
# -----------------------------------------------------------------------------

# Gate-level Verilog netlist (for Innovus P&R)
write_hdl > ${OUT_DIR}/aes128_engine_netlist.v
puts "Gate-level netlist written: ${OUT_DIR}/aes128_engine_netlist.v"

# SPEF (parasitics — optional at this stage, Innovus will redo this)
# write_spef ${OUT_DIR}/aes128_engine.spef

# SDC for Innovus (re-export with actual achieved constraints)
write_sdc ${OUT_DIR}/aes128_engine_genus.sdc
puts "SDC written: ${OUT_DIR}/aes128_engine_genus.sdc"

# -----------------------------------------------------------------------------
# STEP 7: Print key numbers summary
# -----------------------------------------------------------------------------
puts "\n"
puts "============================================================"
puts "  SYNTHESIS COMPLETE — KEY RESULTS"
puts "============================================================"
puts "  Design        : aes128_engine"
puts "  Target clock  : ${CLK_PERIOD} ns ([expr 1000.0/$CLK_PERIOD] MHz)"
puts "  "
puts "  Check the following in the reports above:"
puts "    WNS  (Worst Negative Slack)  — must be >= 0 to meet timing"
puts "    TNS  (Total Negative Slack)  — must be 0 to fully meet timing"
puts "    Area — total cell area in um^2 and gate equivalents"
puts "    Power — dynamic + leakage in uW or mW"
puts "  "
puts "  Critical path expected through:"
puts "    subbytes (sbox lookup) -> mixcolumns (xtime chain) -> addroundkey"
puts "============================================================"
puts "\n"

# Keep session open to inspect results interactively (comment out to auto-exit)
# exit

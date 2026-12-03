# =============================================================================
# aes128_engine.sdc — Synopsys Design Constraints
# Design  : aes128_engine (AES-128 Hardware Encryption Engine)
# Target  : SKY130 130nm / Cadence Genus
# Clock   : clk @ 50 MHz (20 ns period) — conservative starting point
# Author  : INDRA Suraksha Team
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Clock Definition
# -----------------------------------------------------------------------------
# Primary clock on port clk, 50 MHz, 50% duty cycle
# To push to 100 MHz later, change period to 10.0
create_clock -name clk \
             -period 20.0 \
             -waveform {0 10.0} \
             [get_ports clk]

# Clock uncertainty: accounts for clock skew + jitter
# Typical value for 130nm: 0.5–1.0 ns
set_clock_uncertainty 0.5 [get_clocks clk]

# Clock transition time (slew): realistic for 130nm standard cell library
set_clock_transition 0.3 [get_clocks clk]

# -----------------------------------------------------------------------------
# 2. Input Delays
# -----------------------------------------------------------------------------
# All inputs are assumed to arrive 2 ns after the rising clock edge
# (i.e., launched by an external register with 2 ns clock-to-Q)

set_input_delay -clock clk -max 2.0 [get_ports plaintext]
set_input_delay -clock clk -max 2.0 [get_ports key]
set_input_delay -clock clk -max 2.0 [get_ports start]
set_input_delay -clock clk -max 2.0 [get_ports rst]

# Min input delay (hold time analysis)
set_input_delay -clock clk -min 0.5 [get_ports plaintext]
set_input_delay -clock clk -min 0.5 [get_ports key]
set_input_delay -clock clk -min 0.5 [get_ports start]
set_input_delay -clock clk -min 0.5 [get_ports rst]

# -----------------------------------------------------------------------------
# 3. Output Delays
# -----------------------------------------------------------------------------
# Outputs must be stable 2 ns before the next clock edge
# (i.e., must be captured by an external register with 2 ns setup time)

set_output_delay -clock clk -max 2.0 [get_ports done]
set_output_delay -clock clk -max 2.0 [get_ports busy]
set_output_delay -clock clk -max 2.0 [get_ports uart_tx_line]

set_output_delay -clock clk -min 0.0 [get_ports done]
set_output_delay -clock clk -min 0.0 [get_ports busy]
set_output_delay -clock clk -min 0.0 [get_ports uart_tx_line]

# -----------------------------------------------------------------------------
# 4. Driving Cell & Load (I/O environment model)
# -----------------------------------------------------------------------------
# Model the driving strength of external inputs
# Using a generic medium-drive inverter as driver — replace with actual
# library cell name if your PDK differs (e.g., sky130_fd_sc_hd__inv_2)
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 \
                 -pin Y \
                 [all_inputs]

# Model output load: 0.05 pF is typical for a medium fanout on 130nm
set_load 0.05 [all_outputs]

# -----------------------------------------------------------------------------
# 5. False Paths
# -----------------------------------------------------------------------------
# Reset is an asynchronous/quasi-static signal — not a timing-critical path
# No need to meet setup/hold through the reset tree
set_false_path -from [get_ports rst]

# UART TX output is a slow serial signal (115200 baud = 8.68 µs per bit)
# Far slower than the 20 ns clock — no meaningful timing constraint needed
set_false_path -to [get_ports uart_tx_line]

# -----------------------------------------------------------------------------
# 6. Multicycle Paths
# -----------------------------------------------------------------------------
# The AES datapath is fully pipelined with ONE operation per clock cycle.
# The combinational path through subbytes (16 parallel S-boxes) →
# shiftrows (wires only) → mixcolumns (xtime chains) → addroundkey
# is the longest combinational path and must meet single-cycle timing.
# No multicycle exceptions needed for the main datapath.

# Key expansion internal FSM: each state takes exactly one clock cycle.
# No multicycle exceptions.

# -----------------------------------------------------------------------------
# 7. Clock Groups (single clock domain — no CDC)
# -----------------------------------------------------------------------------
# This design is fully synchronous with a single clock domain.
# No set_clock_groups needed.

# -----------------------------------------------------------------------------
# 8. Design Rule Constraints
# -----------------------------------------------------------------------------
# Maximum fanout: prevent any single net from driving too many cells
set_max_fanout 20 [current_design]

# Maximum transition time on any net
set_max_transition 1.0 [current_design]

# Maximum capacitance per net
set_max_capacitance 0.5 [current_design]

# =============================================================================
# Notes for Genus run:
#   1. At 50 MHz this design should have positive WNS (plenty of slack)
#   2. To find max frequency: set_clock_uncertainty 0; run; check WNS;
#      max_freq = 1 / (period - WNS)
#   3. Critical path expected through: subbytes S-box lookup →
#      mixcolumns xtime → addroundkey XOR
#   4. To push to 100 MHz: change period to 10.0 and re-run synthesis
# =============================================================================

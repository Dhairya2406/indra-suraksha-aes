// =============================================================================
// aes_assertions.sv — SystemVerilog Assertion (SVA) checker for aes128_engine
//
// Usage (Icarus Verilog / Xcelium):
//   Compile alongside RTL with -g2012 (Icarus) or -sv (Xcelium/VCS).
//   The `bind` statement at the bottom automatically attaches this module
//   to every instance of aes128_engine without modifying the RTL.
//
// Assertions checked:
//   1. FSM state validity     — fsm_state stays in 0–9
//   2. done only in DONE_STATE — done==1 only when fsm_state==8
//   3. MixColumns bypass       — round 10 SHIFT_ROWS transitions to ADD_RND_KEY
//   4. key_exp_start gating    — key_exp_start==1 only when fsm_state==LOAD
//   5. round_counter bound     — round_counter never exceeds 10
//   6. done pulse width        — done is high for exactly 1 cycle
//   7. busy/done mutual excl.  — done==1 implies busy==0
//   8. start ignored when busy — busy suppresses re-entry to LOAD
//   9. reset -> IDLE           — rst clears fsm_state to IDLE within 1 cycle
// =============================================================================

module aes_assertions (
    input        clk,
    input        rst,
    input        start,
    input        done,
    input        busy,
    input        key_exp_start,
    input [3:0]  round_counter,
    input [3:0]  fsm_state,
    input        uart_start
);

    // ── State encodings (must match aes_fsm.v) ───────────────────────────
    localparam IDLE        = 4'd0;
    localparam LOAD        = 4'd1;
    localparam KEY_EXP     = 4'd2;
    localparam INIT_XOR    = 4'd3;
    localparam SUB_BYTES   = 4'd4;
    localparam SHIFT_ROWS  = 4'd5;
    localparam MIX_COLS    = 4'd6;
    localparam ADD_RND_KEY = 4'd7;
    localparam DONE_STATE  = 4'd8;
    localparam UART_TX     = 4'd9;

    // =========================================================================
    // 1. FSM STATE VALIDITY
    //    fsm_state must always be a legal state (0–9); values 10–15 are illegal.
    // =========================================================================
    property p_fsm_valid_state;
        @(posedge clk) disable iff (rst)
        fsm_state <= 4'd9;
    endproperty

    ap_fsm_valid_state: assert property (p_fsm_valid_state)
        else $error("[SVA FAIL] ap_fsm_valid_state: illegal fsm_state=%0d at time %0t",
                    fsm_state, $time);

    // =========================================================================
    // 2. DONE ONLY IN DONE_STATE
    //    The done output must be 1 only when the FSM is in DONE_STATE (8).
    // =========================================================================
    property p_done_only_in_done_state;
        @(posedge clk) disable iff (rst)
        done |-> (fsm_state == DONE_STATE);
    endproperty

    ap_done_only_in_done_state: assert property (p_done_only_in_done_state)
        else $error("[SVA FAIL] ap_done_only_in_done_state: done=1 but fsm_state=%0d (expected %0d) at time %0t",
                    fsm_state, DONE_STATE, $time);

    // =========================================================================
    // 3. MIXCOLUMNS BYPASS ON ROUND 10
    //    When round_counter==10 and FSM is in SHIFT_ROWS, the next state must
    //    be ADD_RND_KEY (7), not MIX_COLS (6).
    // =========================================================================
    property p_mixcols_bypass_round10;
        @(posedge clk) disable iff (rst)
        ((fsm_state == SHIFT_ROWS) && (round_counter == 4'd10))
        |=> (fsm_state == ADD_RND_KEY);
    endproperty

    ap_mixcols_bypass_round10: assert property (p_mixcols_bypass_round10)
        else $error("[SVA FAIL] ap_mixcols_bypass_round10: round 10 did not skip MixColumns; fsm_state=%0d at time %0t",
                    fsm_state, $time);

    // =========================================================================
    // 4. KEY_EXP_START SINGLE-CYCLE GATING
    //    key_exp_start may only be asserted when the FSM is in LOAD state.
    //    It must never be high outside LOAD (prevents restarting key expansion).
    // =========================================================================
    property p_key_exp_start_only_in_load;
        @(posedge clk) disable iff (rst)
        key_exp_start |-> (fsm_state == LOAD);
    endproperty

    ap_key_exp_start_gating: assert property (p_key_exp_start_only_in_load)
        else $error("[SVA FAIL] ap_key_exp_start_gating: key_exp_start=1 outside LOAD; fsm_state=%0d at time %0t",
                    fsm_state, $time);

    // =========================================================================
    // 5. ROUND COUNTER BOUND
    //    round_counter must never exceed 10 during active encryption.
    // =========================================================================
    property p_round_counter_bound;
        @(posedge clk) disable iff (rst)
        round_counter <= 4'd10;
    endproperty

    ap_round_counter_bound: assert property (p_round_counter_bound)
        else $error("[SVA FAIL] ap_round_counter_bound: round_counter=%0d (max 10) at time %0t",
                    round_counter, $time);

    // =========================================================================
    // 6. DONE PULSE WIDTH — EXACTLY 1 CYCLE
    //    done is a single-cycle pulse: if it is high this cycle, it must be
    //    low on the next cycle (FSM transitions DONE_STATE -> UART_TX).
    // =========================================================================
    property p_done_single_cycle;
        @(posedge clk) disable iff (rst)
        done |=> !done;
    endproperty

    ap_done_single_cycle: assert property (p_done_single_cycle)
        else $error("[SVA FAIL] ap_done_single_cycle: done held high for more than 1 cycle at time %0t",
                    $time);

    // =========================================================================
    // 7. BUSY / DONE MUTUAL EXCLUSION
    //    done==1 and busy==1 at the same time violates the Moore FSM spec
    //    (DONE_STATE sets done=1 and busy=0).
    // =========================================================================
    property p_busy_done_mutex;
        @(posedge clk) disable iff (rst)
        !(done && busy);
    endproperty

    ap_busy_done_mutex: assert property (p_busy_done_mutex)
        else $error("[SVA FAIL] ap_busy_done_mutex: done and busy both asserted at time %0t",
                    $time);

    // =========================================================================
    // 8. START IGNORED WHILE BUSY
    //    When the engine is busy, asserting start must not cause the FSM to
    //    jump back to LOAD; FSM must remain in its current state.
    // =========================================================================
    property p_start_ignored_when_busy;
        @(posedge clk) disable iff (rst)
        (busy && start) |=> (fsm_state != LOAD);
    endproperty

    ap_start_ignored_when_busy: assert property (p_start_ignored_when_busy)
        else $error("[SVA FAIL] ap_start_ignored_when_busy: FSM jumped to LOAD while busy at time %0t",
                    $time);

    // =========================================================================
    // 9. RESET CLEARS FSM TO IDLE WITHIN 1 CYCLE
    //    One cycle after rst is asserted, fsm_state must be IDLE (0).
    // =========================================================================
    property p_reset_to_idle;
        @(posedge clk)
        rst |=> (fsm_state == IDLE);
    endproperty

    ap_reset_to_idle: assert property (p_reset_to_idle)
        else $error("[SVA FAIL] ap_reset_to_idle: fsm_state=%0d (expected IDLE=0) one cycle after rst at time %0t",
                    fsm_state, $time);

    // =========================================================================
    // COVER PROPERTIES — ensure interesting scenarios are exercised
    // =========================================================================
    cp_encryption_completes: cover property (
        @(posedge clk) disable iff (rst)
        $rose(start) ##[1:500] $rose(done)
    );

    cp_round10_seen: cover property (
        @(posedge clk) disable iff (rst)
        (round_counter == 4'd10) && (fsm_state == SHIFT_ROWS)
    );

    cp_full_key_expansion: cover property (
        @(posedge clk) disable iff (rst)
        $rose(key_exp_start) ##[1:50] (fsm_state == INIT_XOR)
    );

endmodule

// =============================================================================
// BIND STATEMENT
// Attaches aes_assertions to aes128_engine automatically at elaboration.
// No changes to aes128_engine.v needed.
// Note: internal signals u_fsm.key_exp_start, u_fsm.fsm_state and
//       u_fsm.uart_start are accessed hierarchically through the bind.
// =============================================================================
bind aes128_engine aes_assertions u_assert (
    .clk           (clk),
    .rst           (rst),
    .start         (start),
    .done          (done),
    .busy          (busy),
    .key_exp_start (u_fsm.key_exp_start),
    .round_counter (round_counter),
    .fsm_state     (u_fsm.fsm_state),
    .uart_start    (u_fsm.uart_start)
);

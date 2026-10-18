module tb_aes_fsm;
    reg        clk, rst, start, key_exp_done;
    reg  [3:0] round_counter;
    wire       load_en, key_exp_start, init_xor_en;
    wire       sub_bytes_en, shift_rows_en, mix_cols_en;
    wire       add_rnd_key_en, done, busy, uart_start;
    wire [3:0] fsm_state;

    aes_fsm uut (
        .clk(clk), .rst(rst), .start(start),
        .key_exp_done(key_exp_done),
        .round_counter(round_counter),
        .load_en(load_en), .key_exp_start(key_exp_start),
        .init_xor_en(init_xor_en), .sub_bytes_en(sub_bytes_en),
        .shift_rows_en(shift_rows_en), .mix_cols_en(mix_cols_en),
        .add_rnd_key_en(add_rnd_key_en), .done(done),
        .busy(busy), .uart_start(uart_start),
        .fsm_state(fsm_state)
    );

    // Clock: 10ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // State name for display
    function [63:0] state_name;
        input [3:0] s;
        case(s)
            4'd0: state_name = "IDLE    ";
            4'd1: state_name = "LOAD    ";
            4'd2: state_name = "KEY_EXP ";
            4'd3: state_name = "INIT_XOR";
            4'd4: state_name = "SUB_BYTE";
            4'd5: state_name = "SHFTROWS";
            4'd6: state_name = "MIX_COLS";
            4'd7: state_name = "ADD_RNDK";
            4'd8: state_name = "DONE    ";
            4'd9: state_name = "UART_TX ";
            default: state_name = "UNKNOWN ";
        endcase
    endfunction

    integer i;

    initial begin
        $dumpfile("sim/fsm.vcd");
        $dumpvars(0, tb_aes_fsm);

        // Initialise
        rst = 1; start = 0;
        key_exp_done = 0;
        round_counter = 0;
        @(posedge clk); #1;
        rst = 0;

        $display("--- FSM State Transition Test ---");
        $display("Cycle | State    | busy | done | signals");

        // Check IDLE
        @(posedge clk); #1;
        $display("  %0t  | %s | %b    | %b    | load=%b sub=%b mix=%b",
            $time, state_name(fsm_state),
            busy, done, load_en, sub_bytes_en, mix_cols_en);
        if (fsm_state !== 4'd0) $display("FAIL: expected IDLE");
        else $display("PASS: in IDLE");

        // Assert start
        start = 1;
        @(posedge clk); #1;
        start = 0;

        // Should now be LOAD
        $display("  %0t  | %s | %b    | %b",
            $time, state_name(fsm_state), busy, done);
        if (fsm_state !== 4'd1) $display("FAIL: expected LOAD, got %0d", fsm_state);
        else $display("PASS: in LOAD, busy=%b load_en=%b", busy, load_en);

        // KEY_EXP (should stay until key_exp_done=1)
        @(posedge clk); #1;
        if (fsm_state !== 4'd2) $display("FAIL: expected KEY_EXP");
        else $display("PASS: in KEY_EXP");

        // Hold in KEY_EXP for 3 cycles, then signal done
        @(posedge clk); #1;
        @(posedge clk); #1;
        key_exp_done = 1;
        @(posedge clk); #1;
        key_exp_done = 0;

        // INIT_XOR
        if (fsm_state !== 4'd3) $display("FAIL: expected INIT_XOR");
        else $display("PASS: in INIT_XOR, init_xor_en=%b", init_xor_en);

        // Run through 9 full rounds (Sub→Shift→Mix→Add)
        for (i = 1; i <= 9; i = i+1) begin
            round_counter = i;

            @(posedge clk); #1; // SUB_BYTES
            if (fsm_state !== 4'd4)
                $display("FAIL round %0d: expected SUB_BYTES", i);

            @(posedge clk); #1; // SHIFT_ROWS
            if (fsm_state !== 4'd5)
                $display("FAIL round %0d: expected SHIFT_ROWS", i);

            @(posedge clk); #1; // MIX_COLS
            if (fsm_state !== 4'd6)
                $display("FAIL round %0d: expected MIX_COLS", i);

            @(posedge clk); #1; // ADD_RND_KEY
            if (fsm_state !== 4'd7)
                $display("FAIL round %0d: expected ADD_RND_KEY", i);
        end
        $display("PASS: Rounds 1-9 complete");

        // Round 10 — should skip MIX_COLS
        round_counter = 10;
        @(posedge clk); #1; // SUB_BYTES
        @(posedge clk); #1; // SHIFT_ROWS
        // Next should be ADD_RND_KEY directly (no MIX_COLS)
        @(posedge clk); #1;
        if (fsm_state !== 4'd7)
            $display("FAIL: round 10 should skip MIX_COLS, go to ADD_RND_KEY");
        else
            $display("PASS: round 10 skipped MIX_COLS correctly");

        // After ADD_RND_KEY with counter=11 → DONE
        round_counter = 11;
        @(posedge clk); #1;
        if (fsm_state !== 4'd8)
            $display("FAIL: expected DONE_STATE");
        else
            $display("PASS: in DONE, done=%b busy=%b", done, busy);

        // UART_TX
        @(posedge clk); #1;
        if (fsm_state !== 4'd9)
            $display("FAIL: expected UART_TX");
        else
            $display("PASS: in UART_TX, uart_start=%b", uart_start);

        // Back to IDLE
        @(posedge clk); #1;
        if (fsm_state !== 4'd0)
            $display("FAIL: expected back to IDLE");
        else
            $display("PASS: returned to IDLE");

        $display("--- FSM test complete ---");
        $finish;
    end
endmodule
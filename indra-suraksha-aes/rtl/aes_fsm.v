module aes_fsm (
    input        clk,
    input        rst,
    input        start,
    input        key_exp_done,
    input  [3:0] round_counter,
    output reg   load_en,
    output reg   key_exp_start,
    output reg   init_xor_en,
    output reg   sub_bytes_en,
    output reg   shift_rows_en,
    output reg   mix_cols_en,
    output reg   add_rnd_key_en,
    output reg   done,
    output reg   busy,
    output reg   uart_start,
    output reg [3:0] fsm_state
);
    // State encoding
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

    // ── Sequential: state register ──
    always @(posedge clk) begin
        if (rst) begin
            fsm_state <= IDLE;
        end
        else begin
            case (fsm_state)
                IDLE:        fsm_state <= start ? LOAD : IDLE;
                LOAD:        fsm_state <= KEY_EXP;
                KEY_EXP:     fsm_state <= key_exp_done ? INIT_XOR : KEY_EXP;
                INIT_XOR:    fsm_state <= SUB_BYTES;
                SUB_BYTES:   fsm_state <= SHIFT_ROWS;
                SHIFT_ROWS:  fsm_state <= (round_counter == 4'd10) ?
                                           ADD_RND_KEY : MIX_COLS;
                MIX_COLS:    fsm_state <= ADD_RND_KEY;
                ADD_RND_KEY: fsm_state <= (round_counter == 4'd11) ?
                                           DONE_STATE : SUB_BYTES;
                DONE_STATE:  fsm_state <= UART_TX;
                UART_TX:     fsm_state <= IDLE;
                default:     fsm_state <= IDLE;
            endcase
        end
    end

    // ── Combinational: Moore outputs (depend only on current state) ──
    always @(*) begin
        // Default everything off
        load_en        = 1'b0;
        key_exp_start  = 1'b0;
        init_xor_en    = 1'b0;
        sub_bytes_en   = 1'b0;
        shift_rows_en  = 1'b0;
        mix_cols_en    = 1'b0;
        add_rnd_key_en = 1'b0;
        done           = 1'b0;
        busy           = 1'b0;
        uart_start     = 1'b0;

        case (fsm_state)
            IDLE:        begin busy = 1'b0;              end
            LOAD:        begin busy = 1'b1; load_en        = 1'b1; end
            KEY_EXP:     begin busy = 1'b1; key_exp_start  = 1'b1; end
            INIT_XOR:    begin busy = 1'b1; init_xor_en    = 1'b1; end
            SUB_BYTES:   begin busy = 1'b1; sub_bytes_en   = 1'b1; end
            SHIFT_ROWS:  begin busy = 1'b1; shift_rows_en  = 1'b1; end
            MIX_COLS:    begin busy = 1'b1; mix_cols_en    = 1'b1; end
            ADD_RND_KEY: begin busy = 1'b1; add_rnd_key_en = 1'b1; end
            DONE_STATE:  begin busy = 1'b0; done           = 1'b1; end
            UART_TX:     begin busy = 1'b1; uart_start     = 1'b1; end
        endcase
    end

endmodule
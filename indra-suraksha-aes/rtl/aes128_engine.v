module aes128_engine (
    input         clk, rst, start,
    input  [127:0] plaintext, key,
    output        done, busy,
    output        uart_tx_line
);
    wire load_en, key_exp_start, init_xor_en;
    wire sub_bytes_en, shift_rows_en, mix_cols_en, add_rnd_key_en;
    wire uart_start;
    wire [3:0] fsm_state;
    wire key_exp_done;
    wire [127:0] ciphertext;
    wire [7:0]   uart_byte;
    wire [3:0]   byte_index;

    // Round counter: increments on add_rnd_key_en, resets on load
    reg [3:0] round_counter;
    always @(posedge clk) begin
        if (rst)             round_counter <= 0;
        else if (load_en)    round_counter <= 0;
        else if (init_xor_en) round_counter <= 1;
        else if (add_rnd_key_en) round_counter <= round_counter + 1;
    end

    // Latch key_exp_done so FSM can see it for one full cycle
    reg key_exp_done_r;
    always @(posedge clk) begin
        if (rst)          key_exp_done_r <= 0;
        else if (load_en) key_exp_done_r <= 0;
        else if (key_exp_done) key_exp_done_r <= 1;
    end

    aes_fsm u_fsm (
        .clk(clk), .rst(rst), .start(start),
        .key_exp_done(key_exp_done_r),
        .round_counter(round_counter),
        .load_en(load_en), .key_exp_start(key_exp_start),
        .init_xor_en(init_xor_en), .sub_bytes_en(sub_bytes_en),
        .shift_rows_en(shift_rows_en), .mix_cols_en(mix_cols_en),
        .add_rnd_key_en(add_rnd_key_en), .done(done), .busy(busy),
        .uart_start(uart_start), .fsm_state(fsm_state)
    );

    aes_datapath u_dp (
        .clk(clk), .rst(rst),
        .plaintext(plaintext), .key(key),
        .load_en(load_en), .init_xor_en(init_xor_en),
        .sub_bytes_en(sub_bytes_en), .shift_rows_en(shift_rows_en),
        .mix_cols_en(mix_cols_en), .add_rnd_key_en(add_rnd_key_en),
        .key_exp_start(key_exp_start),
        .round_counter(round_counter),
        .key_exp_done(key_exp_done),
        .ciphertext(ciphertext),
        .uart_byte(uart_byte),
        .byte_index(byte_index)
    );

    wire tx_busy;
    uart_tx u_uart (
        .clk(clk), .rst(rst),
        .tx_start(uart_start),
        .tx_data(uart_byte),
        .tx(uart_tx_line),
        .tx_busy(tx_busy)
    );

endmodule
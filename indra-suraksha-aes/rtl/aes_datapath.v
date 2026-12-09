module aes_datapath (
    input         clk, rst,
    input  [127:0] plaintext, key,
    input         load_en, init_xor_en,
    input         sub_bytes_en, shift_rows_en,
    input         mix_cols_en, add_rnd_key_en,
    input         key_exp_start,
    input  [3:0]  round_counter,
    output        key_exp_done,
    output [127:0] ciphertext,
    output [7:0]  uart_byte,
    output reg [3:0] byte_index
);
    reg [127:0] state;

    wire [1407:0] round_keys;
    wire [127:0] sub_out, shift_out, mix_out, ark_out;

    key_expansion u_kexp (
        .clk(clk), .rst(rst),
        .start(key_exp_start),
        .key(key),
        .round_keys(round_keys),
        .done(key_exp_done)
    );

    subbytes   u_sub (.state_in(state),     .state_out(sub_out));
    shiftrows  u_shr (.state_in(sub_out),   .state_out(shift_out));
    mixcolumns u_mix (.state_in(shift_out), .state_out(mix_out));

    // Final round: skip MixColumns, use shift_out directly
    addroundkey u_ark (
        .state_in((round_counter != 4'd10) ? mix_out : shift_out),
        .round_key(round_keys[round_counter*128 +: 128]),
        .state_out(ark_out)
    );

    always @(posedge clk) begin
        if (rst)
            state <= 0;
        else if (load_en)
            state <= plaintext;
        else if (init_xor_en)
            state <= plaintext ^ round_keys[0 +: 128];
        else if (add_rnd_key_en)
            state <= ark_out;
    end

    assign ciphertext = state;
    assign uart_byte  = state[127 - byte_index*8 -: 8];

    always @(posedge clk) begin
        if (rst) byte_index <= 0;
    end

endmodule
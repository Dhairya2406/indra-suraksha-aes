module key_expansion (
    input              clk, rst, start,
    input      [127:0] key,
    output reg [1407:0] round_keys,
    output reg         done
);
    reg  [7:0] sb_in;
    wire [7:0] sb_out;
    sbox u_sbox (.in(sb_in), .out(sb_out));

    reg [7:0] rcon [1:10];
    initial begin
        rcon[1]=8'h01; rcon[2]=8'h02; rcon[3]=8'h04; rcon[4]=8'h08;
        rcon[5]=8'h10; rcon[6]=8'h20; rcon[7]=8'h40; rcon[8]=8'h80;
        rcon[9]=8'h1b; rcon[10]=8'h36;
    end

    reg [31:0] w [0:43];
    reg [31:0] subword;
    reg [3:0]  round;
    reg [2:0]  phase;
    integer i;

    // States
    localparam IDLE=3'd0, LOAD=3'd1, SUB0=3'd2, SUB1=3'd3,
               SUB2=3'd4, SUB3=3'd5, W0=3'd6, W123=3'd7;
    reg [2:0] state;
    reg [1:0] wcnt; // counts w1, w2, w3

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; done <= 0;
        end else case (state)

            IDLE: begin
                done <= 0;
                if (start) begin
                    w[0]<=key[127:96]; w[1]<=key[95:64];
                    w[2]<=key[63:32];  w[3]<=key[31:0];
                    round <= 1;
                    // RotWord then feed first byte to sbox
                    sb_in <= w[3][23:16]; // after RotWord: byte index 1 of w[3]
                    state <= LOAD;
                end
            end

            LOAD: begin
                // w[3] is w[4*1-1] for round 1
                // RotWord(w[4r-1]): {w[23:16], w[15:8], w[7:0], w[31:24]}
                sb_in <= w[4*round-1][23:16];
                state <= SUB0;
            end

            SUB0: begin
                subword[31:24] <= sb_out; // byte0 of rotated word substituted
                sb_in <= w[4*round-1][15:8];
                state <= SUB1;
            end

            SUB1: begin
                subword[23:16] <= sb_out;
                sb_in <= w[4*round-1][7:0];
                state <= SUB2;
            end

            SUB2: begin
                subword[15:8] <= sb_out;
                sb_in <= w[4*round-1][31:24];
                state <= SUB3;
            end

            SUB3: begin
                subword[7:0] <= sb_out;
                state <= W0;
            end

            W0: begin
                // w[4r] = w[4r-4] XOR SubWord(RotWord(w[4r-1])) XOR Rcon
                w[4*round] <= w[4*round-4] ^
                              {subword[31:24] ^ rcon[round],
                               subword[23:16],
                               subword[15:8],
                               subword[7:0]};
                wcnt <= 1;
                state <= W123;
            end

            W123: begin
                // w[4r+1] = w[4r-3] ^ w[4r]
                // w[4r+2] = w[4r-2] ^ w[4r+1]
                // w[4r+3] = w[4r-1] ^ w[4r+2]
                case (wcnt)
                    2'd1: w[4*round+1] <= w[4*round-3] ^ w[4*round];
                    2'd2: w[4*round+2] <= w[4*round-2] ^ w[4*round+1];
                    2'd3: w[4*round+3] <= w[4*round-1] ^ w[4*round+2];
                endcase
                if (wcnt == 3) begin
                    if (round == 10) begin
                        done  <= 1;
                        state <= IDLE;
                    end else begin
                        round <= round + 1;
                        state <= LOAD;
                    end
                end else begin
                    wcnt <= wcnt + 1;
                end
            end

        endcase
    end

    always @(*) begin
        for (i = 0; i <= 10; i = i+1)
            round_keys[i*128 +: 128] = {w[4*i], w[4*i+1], w[4*i+2], w[4*i+3]};
    end

endmodule
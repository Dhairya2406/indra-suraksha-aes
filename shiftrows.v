module shiftrows (
    input  [127:0] state_in,
    output [127:0] state_out
);
    // b<row><col>, state is column-major: col0 = [127:96], col3 = [31:0]
    wire [7:0] b00 = state_in[127:120], b10 = state_in[119:112], b20 = state_in[111:104], b30 = state_in[103:96];
    wire [7:0] b01 = state_in[95:88],   b11 = state_in[87:80],   b21 = state_in[79:72],   b31 = state_in[71:64];
    wire [7:0] b02 = state_in[63:56],   b12 = state_in[55:48],   b22 = state_in[47:40],   b32 = state_in[39:32];
    wire [7:0] b03 = state_in[31:24],   b13 = state_in[23:16],   b23 = state_in[15:8],    b33 = state_in[7:0];

    // s'[r,c] = s[r,(c+r) mod 4]; output is also column-major
    assign state_out = {
        b00, b11, b22, b33,   // new col 0
        b01, b12, b23, b30,   // new col 1
        b02, b13, b20, b31,   // new col 2
        b03, b10, b21, b32    // new col 3
    };
endmodule

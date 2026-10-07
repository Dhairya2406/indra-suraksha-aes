module mix_single_col (
    input  [31:0] col_in,
    output [31:0] col_out
);
    wire [7:0] a0,a1,a2,a3;
    wire [7:0] x0,x1,x2,x3;

    assign a0 = col_in[31:24];
    assign a1 = col_in[23:16];
    assign a2 = col_in[15:8];
    assign a3 = col_in[7:0];

    xtime xt0(.in(a0),.out(x0));
    xtime xt1(.in(a1),.out(x1));
    xtime xt2(.in(a2),.out(x2));
    xtime xt3(.in(a3),.out(x3));

    assign col_out[31:24] = x0 ^ (x1^a1) ^ a2 ^ a3;
    assign col_out[23:16] = a0 ^ x1 ^ (x2^a2) ^ a3;
    assign col_out[15:8]  = a0 ^ a1 ^ x2 ^ (x3^a3);
    assign col_out[7:0]   = (x0^a0) ^ a1 ^ a2 ^ x3;
endmodule
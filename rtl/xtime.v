module xtime (
    input  [7:0] in,
    output [7:0] out
);
    assign out = in[7] ? ((in << 1) ^ 8'h1B) : (in << 1);
endmodule
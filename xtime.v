module xtime (
    input  [7:0] in,
    output [7:0] out
);
    // Multiply by {02} in GF(2^8), modulus x^8+x^4+x^3+x+1
    assign out = in[7] ? ({in[6:0], 1'b0} ^ 8'h1b) : {in[6:0], 1'b0};
endmodule

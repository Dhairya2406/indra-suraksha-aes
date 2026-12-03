module subbytes (
    input  [127:0] state_in,
    output [127:0] state_out
);
    // 16 S-boxes in parallel; byte 0 (in0) = MSB, matches FIPS byte order
    genvar i;
    generate
        for (i = 0; i < 16; i = i+1) begin : sbox_inst
            sbox s (
                .in  (state_in [127-i*8 -: 8]),
                .out (state_out[127-i*8 -: 8])
            );
        end
    endgenerate
endmodule

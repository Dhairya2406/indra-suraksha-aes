module tb_subbytes;
    reg  [127:0] state_in;
    wire [127:0] state_out;

    subbytes uut (.state_in(state_in), .state_out(state_out));

    // FIPS 197 Appendix B, round 1 (bytes in0..in15, column-major)
    localparam [127:0] START_R1 = 128'h193de3bea0f4e22b9ac68d2ae9f84808;
    localparam [127:0] AFTER_SB = 128'hd42711aee0bf98f1b8b45de51e415230;

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_subbytes);
        state_in = START_R1; #10;
        if (state_out === AFTER_SB) $display("PASS subbytes: %h", state_out);
        else $display("FAIL subbytes: got %h expected %h", state_out, AFTER_SB);
        $finish;
    end
endmodule

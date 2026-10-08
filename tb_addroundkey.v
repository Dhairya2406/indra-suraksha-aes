module tb_addroundkey;
    reg  [127:0] state_in, round_key;
    wire [127:0] state_out;
    addroundkey uut (.state_in(state_in), .round_key(round_key), .state_out(state_out));

    initial begin
        $dumpfile("dump.vcd"); $dumpvars(0, tb_addroundkey);

        // FIPS 197 App. B: input block ^ cipher key -> start of round 1
        state_in  = 128'h3243f6a8885a308d313198a2e0370734;
        round_key = 128'h2b7e151628aed2a6abf7158809cf4f3c; #10;
        if (state_out === 128'h193de3bea0f4e22b9ac68d2ae9f84808) $display("PASS App.B round 0");
        else $display("FAIL App.B round 0: got %h", state_out);

        // XOR with itself = 0
        state_in = 128'hdeadbeefdeadbeefdeadbeefdeadbeef; round_key = state_in; #10;
        if (state_out === 128'h0) $display("PASS x^x=0");
        else $display("FAIL x^x: got %h", state_out);

        // XOR with 0 = identity
        round_key = 128'h0; #10;
        if (state_out === state_in) $display("PASS x^0=x");
        else $display("FAIL x^0: got %h", state_out);
        $finish;
    end
endmodule

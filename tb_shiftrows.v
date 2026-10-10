module tb_shiftrows;
    reg  [127:0] state_in;
    wire [127:0] state_out;
    shiftrows uut (.state_in(state_in), .state_out(state_out));

    // FIPS 197 App. B round 1: after SubBytes -> after ShiftRows
    localparam [127:0] AFTER_SB = 128'hd42711aee0bf98f1b8b45de51e415230;
    localparam [127:0] AFTER_SR = 128'hd4bf5d30e0b452aeb84111f11e2798e5;

    initial begin
        $dumpfile("dump.vcd"); $dumpvars(0, tb_shiftrows);
        state_in = AFTER_SB; #10;
        if (state_out === AFTER_SR) $display("PASS shiftrows: %h", state_out);
        else $display("FAIL shiftrows: got %h expected %h", state_out, AFTER_SR);
        $finish;
    end
endmodule

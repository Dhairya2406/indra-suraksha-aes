`timescale 1ns/1ps

module tb_mixcolumns_full;
    reg  [127:0] state_in;
    wire [127:0] state_out;

    mixcolumns uut (
        .state_in(state_in),
        .state_out(state_out)
    );

    initial begin
        state_in = 128'h6353e08c0960e104cd70b751bacad0e7;
        #10;
        if (state_out === 128'h5f72641557f5bc92f7be3b291db9f91a)
            $display("PASS: full mixcolumns matches FIPS 197 round 1");
        else
            $display("FAIL: got %h, expected 5f72641557f5bc92f7be3b291db9f91a", state_out);
        $finish;
    end
endmodule
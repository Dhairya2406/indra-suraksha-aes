`timescale 1ns/1ps
module tb_key_expansion;
    reg         clk, rst, start;
    reg  [127:0] key;
    wire [127:0] round_keys [0:10];
    wire         done;

    key_expansion uut (
        .clk(clk), .rst(rst), .start(start),
        .key(key), .round_keys(round_keys), .done(done)
    );

    always #5 clk = ~clk;

    integer i;
    initial begin
        clk = 0; rst = 1; start = 0;
        key = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
        #20 rst = 0;
        #10 start = 1;
        #10 start = 0;

        wait(done);
        #10;

        $display("Round keys:");
        for (i = 0; i <= 10; i = i+1)
            $display("  rk[%02d] = %h", i, round_keys[i]);

        // Check round key 1 against FIPS 197 Appendix A
        if (round_keys[1] === 128'hA0FAFE1788542CB123A339392A6C7605)
            $display("PASS: round_key[1] correct");
        else
            $display("FAIL: round_key[1] = %h (expected A0FAFE1788542CB123A339392A6C7605)", round_keys[1]);

        $finish;
    end
endmodule
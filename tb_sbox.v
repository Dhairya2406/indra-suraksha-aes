module tb_sbox;
    reg  [7:0] in;
    wire [7:0] out;
    integer i, errors;
    reg seen [0:255];

    sbox uut (.in(in), .out(out));

    initial begin
        $dumpfile("dump.vcd");   // EDA Playground wants dump.vcd
        $dumpvars(0, tb_sbox);
        errors = 0;
        for (i = 0; i < 256; i = i+1) seen[i] = 0;

        in = 8'h00; #10; if (out !== 8'h63) begin $display("FAIL 0x00: got %h", out); errors = errors+1; end
        in = 8'h53; #10; if (out !== 8'hed) begin $display("FAIL 0x53: got %h", out); errors = errors+1; end
        in = 8'hff; #10; if (out !== 8'h16) begin $display("FAIL 0xFF: got %h", out); errors = errors+1; end
        in = 8'h0f; #10; if (out !== 8'h76) begin $display("FAIL 0x0F: got %h", out); errors = errors+1; end
        in = 8'hf0; #10; if (out !== 8'h8c) begin $display("FAIL 0xF0: got %h", out); errors = errors+1; end

        // sweep all inputs: S-box must be a permutation (no X, no duplicates)
        for (i = 0; i < 256; i = i+1) begin
            in = i[7:0]; #10;
            if (^out === 1'bx || seen[out]) begin $display("FAIL sweep at %h -> %h", in, out); errors = errors+1; end
            seen[out] = 1;
        end

        if (errors == 0) $display("S-box test PASSED");
        else             $display("S-box test FAILED: %0d errors", errors);
        $finish;
    end
endmodule

module tb_xtime;
    reg  [7:0] in;
    wire [7:0] out;
    xtime uut (.in(in), .out(out));

    task check(input [7:0] i, input [7:0] exp);
        begin
            in = i; #10;
            if (out === exp) $display("PASS xtime(%h) = %h", i, out);
            else $display("FAIL xtime(%h): got %h expected %h", i, out, exp);
        end
    endtask

    initial begin
        $dumpfile("dump.vcd"); $dumpvars(0, tb_xtime);
        // FIPS 197 Sec 4.2: {57}•{02}={ae}, •{04}={47}, •{08}={8e}, •{10}={07}
        check(8'h57, 8'hae);
        check(8'hae, 8'h47);
        check(8'h47, 8'h8e);
        check(8'h8e, 8'h07);
        check(8'h80, 8'h1b);
        check(8'h00, 8'h00);
        $finish;
    end
endmodule

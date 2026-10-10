module tb_xtime;
    reg  [7:0] in;
    wire [7:0] out;

    xtime uut (.in(in), .out(out));

    initial begin
        $dumpfile("sim/xtime.vcd");
        $dumpvars(0, tb_xtime);

        in = 8'h57; #10;
        if (out === 8'hae)
            $display("PASS: xtime(0x57) = 0xAE");
        else
            $display("FAIL: xtime(0x57) = %h", out);

        in = 8'h80; #10;
        if (out === 8'h1b)
            $display("PASS: xtime(0x80) = 0x1B");
        else
            $display("FAIL: xtime(0x80) = %h", out);

        in = 8'h01; #10;
        if (out === 8'h02)
            $display("PASS: xtime(0x01) = 0x02");
        else
            $display("FAIL: xtime(0x01) = %h", out);

        $display("xtime done");
        $finish;
    end
endmodule
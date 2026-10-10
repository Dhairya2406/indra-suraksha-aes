`timescale 1ns/1ps

module tb_mixcolumns;
    reg  [31:0] col_in;
    wire [31:0] col_out;

    mix_single_col uut (
        .col_in(col_in),
        .col_out(col_out)
    );

    initial begin
        col_in = 32'hd4bf5d30;
        #10;
        if (col_out === 32'h0466281e)
            $display("PASS: got %h, expected 0466281e", col_out);
        else
            $display("FAIL: got %h, expected 0466281e", col_out);
        $finish;
    end
endmodule
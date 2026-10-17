`timescale 1ns/1ps
module tb_aes128_engine;
    reg         clk, rst, start;
    reg  [127:0] plaintext, key;
    wire         done, busy, uart_tx_line;

    aes128_engine uut (
        .clk(clk), .rst(rst), .start(start),
        .plaintext(plaintext), .key(key),
        .done(done), .busy(busy),
        .uart_tx_line(uart_tx_line)
    );

    always #5 clk = ~clk;

 

    initial begin
        clk = 0; rst = 1; start = 0;
        plaintext = 128'h3243F6A8885A308D313198A2E0370734;
        key       = 128'h2B7E151628AED2A6ABF7158809CF4F3C;
        #20 rst = 0;
        #10 start = 1;
        #10 start = 0;

        // Wait longer
        #5000;

        $display("Ciphertext: %h", uut.u_dp.state);
        $finish;
    end
endmodule
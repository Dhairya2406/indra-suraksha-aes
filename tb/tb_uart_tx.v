`timescale 1ns/1ps

module tb_uart_tx;
    reg clk = 0;
    reg rst;
    reg tx_start;
    reg [7:0] tx_data;
    wire tx;
    wire tx_busy;

    uart_tx uut (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx(tx),
        .tx_busy(tx_busy)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);

        rst = 1;
        tx_start = 0;
        tx_data = 8'h00;
        #20;
        rst = 0;
        #20;

        tx_data = 8'h41;
        tx_start = 1;
        #10;
        tx_start = 0;

        #100000;
        $display("Simulation done. Check waveform for start/data/stop bits.");
        $finish;
    end
endmodule
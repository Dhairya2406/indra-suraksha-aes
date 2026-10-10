module uart_tx (
    input        clk,
    input        rst,
    input        tx_start,
    input  [7:0] tx_data,
    output reg   tx,
    output reg   tx_busy
);
    parameter BAUD_DIV = 868;
    reg [9:0]  baud_counter;
    reg [3:0]  bit_index;
    reg [9:0]  shift_reg;
    reg        sending;

    always @(posedge clk) begin
        if (rst) begin
            tx <= 1'b1;
            tx_busy <= 1'b0;
            sending <= 1'b0;
            baud_counter <= 0;
            bit_index <= 0;
        end
        else if (!sending && tx_start) begin
            shift_reg <= {1'b1, tx_data, 1'b0};
            sending <= 1'b1;
            tx_busy <= 1'b1;
            baud_counter <= 0;
            bit_index <= 0;
        end
        else if (sending) begin
            if (baud_counter == BAUD_DIV-1) begin
                baud_counter <= 0;
                tx <= shift_reg[bit_index];
                if (bit_index == 9) begin
                    sending <= 1'b0;
                    tx_busy <= 1'b0;
                    tx <= 1'b1;
                end
                else
                    bit_index <= bit_index + 1;
            end
            else
                baud_counter <= baud_counter + 1;
        end
    end
endmodule
`timescale 1ns / 1ps

module uart_loopback_tb;
    localparam int unsigned CLK_FREQ  = 1_000_000;
    localparam int unsigned BAUD_RATE = 100_000;

    logic       clk = 1'b0;
    logic       rst_n = 1'b0;

    logic       tx_valid = 1'b0;
    logic [7:0] tx_data  = 8'h00;
    logic       tx_ready;

    logic       serial_line;

    logic       rx_valid;
    logic [7:0] rx_data;

    uart_tx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_tx (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_valid (tx_valid),
        .tx_data  (tx_data),
        .tx_ready (tx_ready),
        .tx       (serial_line)
    );

    uart_rx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_rx (
        .clk      (clk),
        .rst_n    (rst_n),
        .rx       (serial_line),
        .rx_valid (rx_valid),
        .rx_data  (rx_data)
    );

    always #5 clk = ~clk;

    task automatic send_and_check(input logic [7:0] expected);
        wait (tx_ready == 1'b1);
        @(negedge clk);
        tx_data  = expected;
        tx_valid = 1'b1;
        @(negedge clk);
        tx_valid = 1'b0;

        @(posedge rx_valid);
        if (rx_data !== expected) begin
            $fatal(1, "FAIL: sent 0x%02h, received 0x%02h", expected, rx_data);
        end
        $display("PASS: TX->RX loopback 0x%02h ('%c')", rx_data, rx_data);
    endtask

    initial begin
        $dumpfile("loopback.vcd");
        $dumpvars(0, uart_loopback_tb);

        repeat (3) @(negedge clk);
        rst_n = 1'b1;

        send_and_check(8'h41);
        send_and_check(8'h5A);
        send_and_check(8'h0D);

        repeat (20) @(posedge clk);
        $display("All loopback tests passed!");
        $finish;
    end
endmodule

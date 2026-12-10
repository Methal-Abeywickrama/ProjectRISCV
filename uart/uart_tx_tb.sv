`timescale 1ns / 1ps

module uart_tx_tb;
    localparam  int unsigned CLK_FREQ = 1_000_000 ;
    localparam  int unsigned BAUD_RATE = 100_000 ;
    logic       clk = 1'b0;
    logic       rst_n = 1'b0;
    logic       tx_valid = 1'b0;
    logic [7:0] tx_data = 8'h00;
    logic       tx_ready;
    logic       tx;

    uart_tx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_valid (tx_valid),
        .tx_data  (tx_data),
        .tx_ready (tx_ready),
        .tx       (tx)
    );

    always #5 clk = ~clk;
    logic [7:0] captured;
    initial begin
        $dumpfile("sim.vcd");
        $dumpvars(0, uart_tx_tb);

        repeat (3) @(negedge clk);
        rst_n = 1'b1;
        @(negedge clk);

        tx_data = 8'h41;
        tx_valid = 1'b1;
        @(negedge clk);
        tx_valid = 1'b0;

        @(negedge tx);

        repeat (5) @(posedge clk);
        if (tx !== 1'b0) $fatal(1, "FAIL: Expected start bit 0");

        for (int i = 0; i < 8; i++) begin
            repeat (10) @(posedge clk);
            captured[i] = tx;
        end

        repeat (10) @(posedge clk);
        if (tx !== 1'b1) $fatal(1, "FAIL: Expected stop bit 1");

        if (captured !== 8'h41)
            $fatal(1, "FAIL: Expected 0x41 ('A'), got 0x%02h", captured);

        $display("PASS: Received 0x%02h ('%c')!", captured, captured);
        $finish;


    end
endmodule


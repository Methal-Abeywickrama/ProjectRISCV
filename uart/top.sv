module top (
    input  logic clk,
    input  logic uart_rx,
    output logic uart_tx,
    output logic led0
);
    localparam int unsigned CLK_FREQ  = 27_000_000;
    localparam int unsigned BAUD_RATE = 115_200;

    logic [3:0] por_cnt = 4'd0;
    logic       rst_n;
    assign rst_n = &por_cnt;

    always_ff @(posedge clk) begin
        if (!rst_n) por_cnt <= por_cnt + 4'd1;
    end

    logic       rx_valid;
    logic [7:0] rx_data;
    logic       tx_valid;
    logic [7:0] tx_data;
    logic       tx_ready;

    uart_rx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_rx (
        .clk      (clk),
        .rst_n    (rst_n),
        .rx       (uart_rx),
        .rx_valid (rx_valid),
        .rx_data  (rx_data)
    );

    uart_tx #(
        .CLK_FREQ (CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_tx (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_valid (tx_valid),
        .tx_data  (tx_data),
        .tx_ready (tx_ready),
        .tx       (uart_tx)
    );

    logic led_state;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            tx_valid  <= 1'b0;
            tx_data   <= '0;
            led_state <= 1'b0;
        end else begin
            tx_valid <= 1'b0;

            if (rx_valid && tx_ready) begin
                if (rx_data >= "a" && rx_data <= "z") begin
                    tx_data <= rx_data - 8'h20;
                end else begin
                    tx_data <= rx_data;
                end
                tx_valid  <= 1'b1;
                led_state <= ~led_state;
            end
        end
    end

    assign led0 = ~led_state;
endmodule

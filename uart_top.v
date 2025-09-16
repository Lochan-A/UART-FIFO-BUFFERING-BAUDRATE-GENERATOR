`include "baudrategen.v"
`include "tx_top.v"
`include "rx_top.v"

module uart_top #(
    parameter OVERSAMPLE = 16,
    parameter DATA_WIDTH = 8,
    parameter DATA_BITS  = $clog2(DATA_WIDTH)
)(
    input  clk,
    input reset,

    // Transmit side
    input   [DATA_WIDTH-1:0] w_data,
    input   w_uart,
    output  tx_full,
    output tx,

    // Receive side
    input   r_uart,
    input   rx,          
    output [DATA_WIDTH-1:0] r_data,
    output  rx_empty
);

    wire bclk;
    wire bits_incorrect;

    // Baud generator
    baudrategen baud_gen (.clk (clk),.reset (reset),.bclk  (bclk) );

    // Transmitter
    tx_top #(.OVERSAMPLE (OVERSAMPLE),.DATA_WIDTH (DATA_WIDTH)) tx_blk (.clk  (clk),.bclk (bclk),.reset (reset),
        .w_data(w_data),.w_uart(w_uart),.tx_full(tx_full),.tx (tx) );

    // Receiver
    rx_top #(
        .OVERSAMPLE (OVERSAMPLE),
        .DATA_WIDTH (DATA_WIDTH)
    ) rx_blk (
        .clk (clk),.bclk  (bclk),.reset (reset),.r_data (r_data),.r_uart (r_uart),.rx (tx),         
        .rx_empty (rx_empty),.bits_incorrect(bits_incorrect) );

endmodule

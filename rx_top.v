`include "receiver.v"


module rx_top (
    input  clk,   // read clock
    input  bclk,      // baud clock
    input  reset,
    input  rx,        // UART RX line
    input  r_uart,    // FIFO read enable
    output  [7:0] r_data,
    output  rx_empty,
    output  bits_incorrect
);

    parameter OVERSAMPLE = 16;
    parameter DATA_WIDTH = 8;

    wire rx_done;
    wire [DATA_WIDTH-1:0] rx_dout;
    wire full;

    // Receiver with rx_write input tied to FIFO full
    receiver rx_blk (
        .bclk (bclk),.reset(reset), .rx (rx),.rx_write(full),.rx_dout (rx_dout),.rx_done(rx_done),.bits_incorrect(bits_incorrect));

    // FIFO for received data
    fifo #(
        .DATA_WIDTH (DATA_WIDTH),
        .DATA_DEPTH (16)
    ) rx_fifo (
        .wclk (bclk), .rclk  (clk),.reset   (reset),.w_en    (rx_done & ~full), .r_en(r_uart),.data_in (rx_dout),.data_out(r_data),.full (full),.empty(rx_empty) );

endmodule

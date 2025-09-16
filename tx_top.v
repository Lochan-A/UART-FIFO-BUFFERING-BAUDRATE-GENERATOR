`include "fifo.v"
`include "transmitter.v"

module tx_top #( 
    parameter OVERSAMPLE = 16,
    parameter DATA_WIDTH = 8,
    parameter DATA_BITS  = $clog2(DATA_WIDTH)
)(
    input clk,        // system clock (write side)
    input bclk,         // baud tick clock (read side)
    input reset,
    input [DATA_WIDTH-1:0] w_data,
    input w_uart,       // write enable into FIFO
    output tx_full,
    output tx
);

    wire tx_done;         // "ready" from transmitter
    wire [DATA_WIDTH-1:0] tx_din;    // FIFO -> transmitter data
    wire empty;          // FIFO empty
    wire r_en;        // FIFO read enable
    wire tx_start;         // transmitter start strobe


    // FIFO instance
   
    fifo #(.DATA_WIDTH(DATA_WIDTH)) tx_fifo (.wclk(clk),.rclk(bclk),.w_en(w_uart), .r_en(r_en),
        .reset(reset),.data_in(w_data),.data_out(tx_din),.full(tx_full),.empty(empty));

 
   
    // Start transmitter only when:(this is a handshake between a fifo and a transmitter)
    //   1. FIFO has data (!empty)
    //   2. Transmitter is ready (tx_done = 1)
    assign tx_start = !empty && tx_done;
// Pop FIFO exactly when a new transmission is launched
    assign r_en = tx_start;

    // Transmitter instance
   transmitter #(.OVERSAMPLE(OVERSAMPLE), .DATA_WIDTH(DATA_WIDTH) ) tx_blk (.bclk(bclk),.reset(reset),.tx_din(tx_din),.tx_start(tx_start),
        .tx(tx),.tx_done(tx_done) );

endmodule

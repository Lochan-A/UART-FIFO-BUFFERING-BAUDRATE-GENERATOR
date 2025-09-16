module fifo #( 
    parameter DATA_WIDTH = 8,
    parameter DATA_DEPTH = 16,
    parameter DATA_BITS  = $clog2(DATA_DEPTH)
)(
    input  wclk, rclk, reset,
    input  w_en, r_en,
    input  [DATA_WIDTH-1:0] data_in,
    output [DATA_WIDTH-1:0] data_out,
    output full, empty
);

    reg [DATA_BITS-1:0] w_ptr, r_ptr;
    reg [DATA_WIDTH-1:0] fifo_reg [0:DATA_DEPTH-1];

    always @(posedge wclk or posedge reset) begin
        if (reset) begin
            w_ptr <= 0;
        end else if (w_en && !full) begin
            fifo_reg[w_ptr] <= data_in;
            w_ptr <= w_ptr + 1'b1;
        end
    end


    always @(posedge rclk or posedge reset) begin
        if (reset) begin
            r_ptr <= 0;
        end else if (r_en && !empty) begin
            r_ptr <= r_ptr + 1'b1;
        end
    end

    // =====================
    // Combinational output
    // =====================
    assign data_out = fifo_reg[r_ptr];

    // =====================
    // Status flags
    // =====================
    assign full  = ((w_ptr + 1'b1) == r_ptr);
    assign empty = (w_ptr == r_ptr);

endmodule

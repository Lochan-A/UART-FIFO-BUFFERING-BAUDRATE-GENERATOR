module baudrategen #( 
    parameter BAUD_RATE   = 921600,
    parameter OVERSAMPLE  = 16,
    parameter CLK_FREQ    = 100_000_000
)(
    input clk,
    input reset,
    output reg bclk   
);

    // Compute divisor (integer only)
    localparam integer DIVISOR = CLK_FREQ / (BAUD_RATE * OVERSAMPLE);

    reg [$clog2(DIVISOR)-1:0] counter;

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            bclk    <= 0;
            counter <= 0;
        end else if(counter == DIVISOR-1) begin
            bclk    <= 1;       // tick pulse
            counter <= 0;
        end else begin
            bclk    <= 0;
            counter <= counter + 1;
        end
    end

endmodule

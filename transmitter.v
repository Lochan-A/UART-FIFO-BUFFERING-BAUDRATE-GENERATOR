module transmitter #(
    parameter OVERSAMPLE    = 16,
    parameter DATA_WIDTH    = 8,
    parameter DATA_BITS     = $clog2(DATA_WIDTH),
    parameter IDLE          = 0,
    parameter START         = 1,
    parameter DATA          = 2,
    parameter PARITY        = 3,
    parameter STOP          = 4,
    parameter PARITY_ENABLE = 1,   // 1 = enable, 0 = disable
    parameter PARITY_TYPE   = 0    // 0 = even, 1 = odd
)(
    input bclk,  reset,
    input [DATA_WIDTH-1:0] tx_din,
    input  tx_start,
    output reg tx,
    output reg tx_done  
);

    // FSM states
    reg [2:0] state, next_state;

    // shift register & counters
    reg [DATA_WIDTH-1:0] shift_reg, next_shift_reg;
    reg [DATA_BITS-1:0]  bit_counter, next_bit_counter;
    reg [3:0]            baud_tick, next_baud_tick;

    // outputs inside combo logic
    reg tx_next;

    // latched parity bit
    reg parity_reg, next_parity_reg;
// Sequential logic
  always @(posedge bclk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            shift_reg <= 0;
            bit_counter<= 0;
            baud_tick <= 0;
            tx  <= 1'b1;   // idle line = high
            tx_done <= 1'b1;   // ready on reset
            parity_reg <= 1'b0;
        end else begin
            state  <= next_state;
            shift_reg  <= next_shift_reg;
            bit_counter <= next_bit_counter;
            baud_tick  <= next_baud_tick;
            tx  <= tx_next;
            parity_reg <= next_parity_reg;

            // --- tx_done handshake between fifo and transmitter
            if (state == STOP && baud_tick == OVERSAMPLE-1)
                tx_done <= 1;   // ready after stop bit finishes
            else if (state == IDLE && tx_start)
                tx_done <= 0;   // clear once new TX begins
        end
    end
    // Combinational next-state logic

    always @(*) begin
        // default values 
        next_state  = state;
        next_shift_reg= shift_reg;
        next_bit_counter= bit_counter;
        next_baud_tick = baud_tick + 1;
        tx_next = 1'b1;   // idle output of a transmitter 
        next_parity_reg = parity_reg;

        case (state)
            IDLE: begin
                tx_next   = 1'b1;
                next_baud_tick = 0;
                next_bit_counter= 0;
                if (tx_start) begin
                    next_state     = START;
                    next_shift_reg = tx_din;
                    // latch parity ONCE here
                    if (PARITY_ENABLE) begin
                        if (PARITY_TYPE == 0) // even
                            next_parity_reg = ^tx_din;
                        else                 // odd
                            next_parity_reg = ~^tx_din;
                    end else begin
                        next_parity_reg = 1'b0;
                    end
                end
            end

            START: begin
                tx_next = 1'b0; // start bit
                if (baud_tick == OVERSAMPLE-1) begin
                    next_state     = DATA;
                    next_baud_tick = 0;
                end
            end

            DATA: begin
                tx_next = shift_reg[0];
                if (baud_tick == OVERSAMPLE-1) begin
                    next_shift_reg   = {1'b0, shift_reg[DATA_WIDTH-1:1]};
                    next_bit_counter = bit_counter + 1;
                    next_baud_tick   = 0;
                    if (bit_counter == DATA_WIDTH-1) begin
                        if (PARITY_ENABLE)
                            next_state = PARITY;
                        else
                            next_state = STOP;
                    end
                end
            end

            PARITY: begin
                tx_next = parity_reg;  // use latched parity
                if (baud_tick == OVERSAMPLE-1) begin
                    next_state     = STOP;
                    next_baud_tick = 0;
                end
            end

            STOP: begin
                tx_next = 1'b1; // stop bit
                if (baud_tick == OVERSAMPLE-1) begin
                    next_state     = IDLE;
                    next_baud_tick = 0;
                end
            end
        endcase
    end
endmodule

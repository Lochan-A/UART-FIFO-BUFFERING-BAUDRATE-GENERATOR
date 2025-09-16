module receiver #( 
    parameter OVERSAMPLE = 16,
    parameter DATA_WIDTH = 8,
    parameter DATA_BITS  = $clog2(DATA_WIDTH),
    parameter IDLE   = 0,
    parameter START = 1,
    parameter DATA  = 2,
    parameter PARITY_CHECK = 3,
    parameter STOP  = 4,
    parameter PARITY_ENABLE= 1,
    parameter PARITY_TYPE = 0    // 0 = even, 1 = odd
)(
    input   bclk,
    input   reset,
    input  rx,
    input  rx_write,       

    output reg  [DATA_WIDTH-1:0] rx_dout,
    output reg                   rx_done,        // pulse when STOP→IDLE
    output reg                   bits_incorrect
);

    reg [DATA_WIDTH-1:0] shift_reg, shift_reg_val;
    reg [2:0] state, nstate;
    reg [DATA_BITS-1:0] bit_counter, bit_counter_val;
    reg [3:0] baud_tick;
    reg baud_tick_reset;

    reg parity, parity_value;

    // Sequential
    always @(posedge bclk or posedge reset) begin
        if (reset) begin
            rx_dout <= 0;
            rx_done <= 0;
            shift_reg <= 0;
            bit_counter <= 0;
            baud_tick <= 0;
            baud_tick_reset<= 1;
            bits_incorrect <= 0;
            state  <= IDLE;
            parity<= 0;
        end else begin
            state  <= nstate;
            shift_reg <= shift_reg_val;
            bit_counter<= bit_counter_val;
            parity <= parity_value;

            // baud tick counter
            if (baud_tick_reset)
                baud_tick <= 0;
            else
                baud_tick <= baud_tick + 1;

            // default
            rx_done <= 0;

            // latch data on STOP->IDLE transition
            if (state == STOP && nstate == IDLE && bits_incorrect == 0) begin
                if (rx_write) 
                    rx_dout <= 0;            // masked
                else 
                    rx_dout <= shift_reg;    // valid data
                rx_done <= 1;
            end
        end
    end
    // FSM

    always @(*) begin
        nstate   = state;
        shift_reg_val = shift_reg;
        bit_counter_val = bit_counter;
        baud_tick_reset = 1;
        parity_value  = parity;
        bits_incorrect= 0;

        case (state)
            IDLE: begin
                if (rx== 0)
                    nstate= START;
                else
                    nstate= IDLE;

                bit_counter_val= 0;
                shift_reg_val = 0;
                parity_value  = (PARITY_TYPE ? 1 : 0); 
            end

            START: begin
                if (baud_tick == (OVERSAMPLE/2)-1) begin
                    nstate = DATA;
                    baud_tick_reset = 1;
                end else begin
                    nstate = START;
                    baud_tick_reset = 0;
                end
            end

            DATA: begin
                if (baud_tick == OVERSAMPLE-1) begin
                    baud_tick_reset = 1;
                    shift_reg_val  = {rx, shift_reg[DATA_WIDTH-1:1]};
                    parity_value = parity_value ^ rx;
                    bit_counter_val = bit_counter + 1;
                    if (bit_counter == DATA_WIDTH-1) begin
                        if (PARITY_ENABLE)
                            nstate = PARITY_CHECK;
                        else
                            nstate = STOP;
                    end
                end else begin
                    baud_tick_reset = 0;
                    nstate = DATA;
                end
            end

            PARITY_CHECK: begin
                if (baud_tick == OVERSAMPLE-1) begin
                    baud_tick_reset = 1;
                    if (rx == parity_value)
                        nstate = STOP;
                    else begin
                        nstate = IDLE;
                        bits_incorrect = 1;
                    end
                end else begin
                    nstate = PARITY_CHECK;
                    baud_tick_reset = 0;
                end
            end

            STOP: begin
                if (baud_tick == OVERSAMPLE-1) begin
                    baud_tick_reset = 1;
                    if (rx != 1)
                        bits_incorrect = 1; // framing error
                    nstate = IDLE;
                end else begin
                    nstate = STOP;
                    baud_tick_reset = 0;
                end
            end

            default: nstate = IDLE;
        endcase
    end

endmodule

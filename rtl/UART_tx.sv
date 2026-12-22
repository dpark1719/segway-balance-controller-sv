module UART_tx (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       trmt,
    input  logic [7:0] tx_data,
    output wire        TX,
    output logic       tx_done
);
    // 50 MHz / 9600 baud, rounded to 5208 clocks per bit.
    localparam logic [12:0] BAUD_LAST = 13'd5207;

    typedef enum logic {IDLE, TRANSMIT} state_t;
    state_t state, next_state;
    logic [8:0] tx_shift_reg;
    logic [12:0] baud_cnt;
    logic [3:0] bit_cnt;
    logic load, transmitting, shift, set_done;
    wire baud_tick = (baud_cnt == BAUD_LAST);
    wire finished = (bit_cnt == 4'd9);

    assign TX = tx_shift_reg[0];

    // State register and combinational next-state/control logic.
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) state <= IDLE;
        else        state <= next_state;

    always_comb begin
        next_state = state;
        load = 1'b0;
        transmitting = 1'b0;
        shift = 1'b0;
        set_done = 1'b0;
        case (state)
            IDLE: begin
                if (trmt) begin
                    load = 1'b1;
                    next_state = TRANSMIT;
                end
            end
            TRANSMIT: begin
                transmitting = 1'b1;
                if (baud_tick) begin
                    shift = 1'b1;
                    if (finished) begin
                        set_done = 1'b1;
                        next_state = IDLE;
                    end
                end
            end
            default: next_state = IDLE;
        endcase
    end

    // Nine registers hold the start bit and data. Shifting in ones
    // supplies the stop bit and leaves TX high when idle.
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n)    tx_shift_reg <= 9'h1FF;
        else if (load) tx_shift_reg <= {tx_data, 1'b0};
        else if (shift) tx_shift_reg <= {1'b1, tx_shift_reg[8:1]};

    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n)                    baud_cnt <= 13'd0;
        else if (load || !transmitting || baud_tick)
                                       baud_cnt <= 13'd0;
        else                           baud_cnt <= baud_cnt + 13'd1;

    // 0=start, 1..8=data, 9=stop. Finish after a full stop period.
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n)    bit_cnt <= 4'd0;
        else if (load) bit_cnt <= 4'd0;
        else if (shift && !finished) bit_cnt <= bit_cnt + 4'd1;

    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n)        tx_done <= 1'b0;
        else if (load)     tx_done <= 1'b0;
        else if (set_done) tx_done <= 1'b1;
endmodule

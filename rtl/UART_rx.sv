module UART_rx (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       RX,
    input  logic       clr_rdy,
    output logic [7:0] rx_data,
    output logic       rdy
);

    // 50 MHz / 9600 baud is approximately 5208 clocks per bit.
    localparam logic [12:0] BAUD_RELOAD = 13'd5207;
    localparam logic [12:0] HALF_BAUD   = 13'd2603;

    typedef enum logic {IDLE, RECEIVE} state_t;
    state_t state, nxt_state;

    logic RX_meta, RX_sync, RX_prev;
    logic [12:0] baud_cnt;
    logic [3:0] bit_cnt;
    logic [8:0] rx_shft_reg;
    logic start, receiving, shift, finished, set_rdy;

    // RX is asynchronous. Reset to the UART idle level.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            RX_meta <= 1'b1;
            RX_sync <= 1'b1;
            RX_prev <= 1'b1;
        end else begin
            RX_meta <= RX;
            RX_sync <= RX_meta;
            RX_prev <= RX_sync;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= IDLE;
        else
            state <= nxt_state;
    end

    assign shift = receiving && (baud_cnt == 13'd0);
    assign finished = (bit_cnt == 4'd9);
    assign rx_data = rx_shft_reg[7:0];

    // State transitions and control outputs share one combinational block.
    always_comb begin
        nxt_state = state;
        start = 1'b0;
        receiving = 1'b0;
        set_rdy = 1'b0;

        case (state)
            IDLE: begin
                if (RX_prev && !RX_sync) begin
                    start = 1'b1;
                    nxt_state = RECEIVE;
                end
            end
            RECEIVE: begin
                receiving = 1'b1;
                if (shift && finished) begin
                    set_rdy = 1'b1;
                    nxt_state = IDLE;
                end
            end
            default: nxt_state = IDLE;
        endcase
    end

    // First sample is half a bit after start; later samples are a bit apart.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            baud_cnt <= 13'd0;
        else if (start)
            baud_cnt <= HALF_BAUD;
        else if (shift)
            baud_cnt <= BAUD_RELOAD;
        else if (receiving)
            baud_cnt <= baud_cnt - 1'b1;
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            bit_cnt <= 4'd0;
        else if (start)
            bit_cnt <= 4'd0;
        else if (shift)
            bit_cnt <= bit_cnt + 1'b1;
    end

    // Shift start, eight data bits (LSB first), then stop.
    // After ten shifts: bit 8 is stop, bits 7:0 are data, start has fallen off.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rx_shft_reg <= 9'h1FF;
        else if (shift)
            rx_shft_reg <= {RX_sync, rx_shft_reg[8:1]};
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rdy <= 1'b0;
        else if (start || clr_rdy)
            rdy <= 1'b0;
        else if (set_rdy)
            rdy <= 1'b1;
    end

endmodule

module Auth_blk (
    input  logic clk,
    input  logic rst_n,
    input  logic RX,
    input  logic rider_off,
    output logic pwr_up
);
    localparam logic [7:0] GO = 8'h47, STOP = 8'h53;
    typedef enum logic [1:0] {OFF, AUTHORIZED, STOP_PENDING} state_t;
    state_t state, next_state;
    wire [7:0] rx_data;
    wire rx_rdy;
    logic clr_rx_rdy;

    // Reuse the HW3 receiver; acknowledge every completed byte once.
    UART_rx iRX (.clk(clk), .rst_n(rst_n), .RX(RX),
        .clr_rdy(clr_rx_rdy), .rx_data(rx_data), .rdy(rx_rdy));

    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) state <= OFF;
        else        state <= next_state;

    always_comb begin
        next_state = state;
        pwr_up = 1'b0;
        clr_rx_rdy = rx_rdy;
        case (state)
            OFF: begin
                if (rx_rdy && rx_data == GO)
                    next_state = AUTHORIZED;
            end
            AUTHORIZED: begin
                pwr_up = 1'b1;
                if (rx_rdy && rx_data == STOP) begin
                    if (rider_off) next_state = OFF;
                    else           next_state = STOP_PENDING;
                end
            end
            STOP_PENDING: begin
                pwr_up = 1'b1;
                // Literal "last reception was S": a new non-S byte
                // cancels the pending stop, including a new G command.
                if (rx_rdy && rx_data != STOP)
                    next_state = AUTHORIZED;
                else if (rider_off)
                    next_state = OFF;
            end
            default: next_state = OFF;
        endcase
    end
endmodule

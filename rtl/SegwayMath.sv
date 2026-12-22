module SegwayMath (
    input  logic signed [11:0] PID_cntrl,
    input  logic        [7:0]  ss_tmr,
    input  logic        [11:0] steer_pot,
    input  logic               en_steer,
    input  logic               pwr_up,
    output logic signed [11:0] lft_spd,
    output logic signed [11:0] rght_spd,
    output logic               too_fast
);
    localparam logic signed [12:0] MIN_DUTY = 13'h0a8;
    localparam logic signed [12:0] LOW_TORQUE_BAND = 13'h02a;
    localparam logic signed [3:0]  GAIN_MULT = 4'sd4;

    logic signed [20:0] soft_start_product;
    logic signed [11:0] PID_ss;
    logic        [11:0] steer_pot_sat;
    logic signed [12:0] steer_offset;
    logic signed [15:0] steer_product;
    logic signed [12:0] steer_adjust;
    logic signed [12:0] lft_torque, rght_torque;
    logic signed [12:0] lft_shaped, rght_shaped;

    // The zero bit makes the unsigned timer a positive signed operand.
    assign soft_start_product = PID_cntrl * $signed({1'b0, ss_tmr});
    assign PID_ss = soft_start_product >>> 8;

    assign steer_pot_sat = steer_pot < 12'h200 ? 12'h200 :
                           steer_pot > 12'he00 ? 12'he00 : steer_pot;
    assign steer_offset = $signed({1'b0, steer_pot_sat}) - 13'sd2047;
    assign steer_product = steer_offset * 3'sd3;
    assign steer_adjust = steer_product >>> 4;

    assign lft_torque = $signed({PID_ss[11], PID_ss}) +
                        (en_steer ? steer_adjust : 13'sd0);
    assign rght_torque = $signed({PID_ss[11], PID_ss}) -
                         (en_steer ? steer_adjust : 13'sd0);

    function automatic logic signed [12:0] shape(input logic signed [12:0] torque);
        logic signed [12:0] magnitude;
        begin
            magnitude = torque < 0 ? -torque : torque;
            if (magnitude < LOW_TORQUE_BAND)
                shape = torque * GAIN_MULT;
            else if (torque < 0)
                shape = torque - MIN_DUTY;
            else
                shape = torque + MIN_DUTY;
        end
    endfunction

    function automatic logic signed [11:0] saturate(input logic signed [12:0] value);
        if (value > 13'sd2047)
            saturate = 12'sd2047;
        else if (value < -13'sd2048)
            saturate = -12'sd2048;
        else
            saturate = value[11:0];
    endfunction

    assign lft_shaped = pwr_up ? shape(lft_torque) : 13'sd0;
    assign rght_shaped = pwr_up ? shape(rght_torque) : 13'sd0;
    assign lft_spd = saturate(lft_shaped);
    assign rght_spd = saturate(rght_shaped);
    assign too_fast = (lft_spd > 12'sd1536) || (rght_spd > 12'sd1536);
endmodule

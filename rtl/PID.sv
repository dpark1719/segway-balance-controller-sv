module PID #(parameter fast_sim = 1) (
    input logic clk, rst_n, vld, pwr_up, rider_off,
    input logic signed [15:0] ptch, ptch_rt,
    output logic signed [11:0] PID_cntrl,
    output wire [7:0] ss_tmr
);
    logic signed [9:0] ptch_err_sat;
    logic signed [17:0] integrator, integrator_sum;
    logic integrator_overflow;
    logic signed [14:0] P_term, I_term;
    logic signed [12:0] D_term;
    logic signed [15:0] PID_sum;
    logic [26:0] long_tmr;

    always_comb begin
        if (ptch > 16'sd511) ptch_err_sat = 10'sd511;
        else if (ptch < -16'sd512) ptch_err_sat = -10'sd512;
        else ptch_err_sat = ptch[9:0];

        integrator_sum = integrator + {{8{ptch_err_sat[9]}}, ptch_err_sat};
        integrator_overflow = (integrator[17] == ptch_err_sat[9]) &&
                              (integrator_sum[17] != integrator[17]);
        P_term = ptch_err_sat * 5'sd9;
        D_term = -{{3{ptch_rt[15]}}, ptch_rt[15:6]};
        PID_sum = {P_term[14], P_term} + {I_term[14], I_term} +
                  {{3{D_term[12]}}, D_term};
        if (PID_sum > 16'sd2047) PID_cntrl = 12'sd2047;
        else if (PID_sum < -16'sd2048) PID_cntrl = -12'sd2048;
        else PID_cntrl = PID_sum[11:0];
    end

    // Exercise 14: accelerate integral response only for simulation.
    generate
        if (fast_sim) begin : g_fast
            assign I_term = (!integrator[17] && |integrator[16:15]) ? 15'sh3fff :
                            (integrator[17] && !(&integrator[16:15])) ? 15'sh4000 :
                            integrator[15:1];
        end else begin : g_normal
            assign I_term = {{3{integrator[17]}}, integrator[17:6]};
        end
    endgenerate

    // Freeze at the previous value on signed overflow, as specified.
    // Clearing for rider_off has priority over both vld and overflow.
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) integrator <= 18'sd0;
        else if (rider_off) integrator <= 18'sd0;
        else if (vld && !integrator_overflow) integrator <= integrator_sum;

    // One-shot soft start: freeze when the upper eight bits reach FF.
    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n) long_tmr <= 27'd0;
        else if (!pwr_up) long_tmr <= 27'd0;
        else if (!(&long_tmr[26:19])) long_tmr <= long_tmr + (fast_sim ? 27'd256 : 27'd1);
    assign ss_tmr = long_tmr[26:19];
endmodule

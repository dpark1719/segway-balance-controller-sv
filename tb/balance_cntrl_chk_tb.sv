module balance_cntrl_chk_tb;
    logic clk, rst_n, vld, pwr_up, rider_off, en_steer;
    logic [15:0] ptch, ptch_rt;
    logic [11:0] steer_pot;
    wire signed [11:0] lft_spd, rght_spd;
    wire too_fast;
    logic [48:0] stim [0:1499];
    logic [24:0] resp [0:1499];
    wire [24:0] actual;
    integer i, errors;

    balance_cntrl #(.fast_sim(1)) iDUT (
        .clk(clk), .rst_n(rst_n), .vld(vld), .ptch(ptch),
        .ptch_rt(ptch_rt), .pwr_up(pwr_up), .rider_off(rider_off),
        .steer_pot(steer_pot), .en_steer(en_steer),
        .lft_spd(lft_spd), .rght_spd(rght_spd), .too_fast(too_fast)
    );
    assign actual = {lft_spd, rght_spd, too_fast};

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        errors = 0;
        $readmemh("balance_cntrl_stim.hex", stim);
        $readmemh("balance_cntrl_resp.hex", resp);
        force iDUT.ss_tmr = 8'hff;
        for (i = 0; i < 1500; i = i + 1) begin
            // Inputs settle before the next rising clock edge.
            {rst_n, vld, ptch, ptch_rt, pwr_up, rider_off,
             steer_pot, en_steer} = stim[i];
            assert ((^stim[i] !== 1'bx) && (^resp[i] !== 1'bx))
            else $fatal(1, "Missing or unknown hex data at vector %0d", i);
            @(posedge clk);
            #1;
            if (actual !== resp[i]) begin
                errors = errors + 1;
                $display("FAIL vector %0d: expected %h, got %h", i, resp[i], actual);
            end
        end
        if (errors != 0)
            $fatal(1, "BALANCE CONTROL FAILED: %0d of 1500 vectors", errors);
        $display("ALL 1500 BALANCE CONTROL VECTORS PASSED");
        $finish;
    end

    initial begin
        #16000;
        $fatal(1, "Timeout before completing all 1500 vectors");
    end
endmodule

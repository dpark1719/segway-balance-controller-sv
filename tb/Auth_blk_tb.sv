module Auth_blk_tb;
    logic clk, rst_n, rider_off, trmt;
    logic [7:0] tx_data;
    wire RX, tx_done, pwr_up;
    integer frames, checks, source_state, byte_kind, off_value;
    integer coverage [0:2][0:2];
    integer old_state;
    logic expected_power, last_was_stop;

    Auth_blk dut (.clk(clk), .rst_n(rst_n), .RX(RX),
        .rider_off(rider_off), .pwr_up(pwr_up));
    UART_tx sender (.clk(clk), .rst_n(rst_n), .trmt(trmt),
        .tx_data(tx_data), .TX(RX), .tx_done(tx_done));
    initial clk = 0;
    always #10 clk = ~clk;

    // Independent history-based oracle; check every system clock.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            expected_power = 0;
            last_was_stop = 0;
        end else begin
            old_state = dut.state;
            if (dut.rx_rdy) begin
                last_was_stop = (dut.rx_data == 8'h53);
                if (dut.rx_data == 8'h47) expected_power = 1;
            end
            if (last_was_stop && rider_off) expected_power = 0;
            #1;
            if (pwr_up !== expected_power)
                $fatal(1, "Power mismatch at %0t: expected %b got %b",
                       $time, expected_power, pwr_up);
            if (dut.state > 2) $fatal(1, "Illegal authentication state");
            coverage[old_state][dut.state] = coverage[old_state][dut.state] + 1;
            checks = checks + 1;
        end
    end

    task automatic send_byte(input logic [7:0] data);
        integer timeout, receptions;
        begin
            @(negedge clk);
            tx_data = data;
            trmt = 1;
            @(negedge clk);
            trmt = 0;
            receptions = 0;
            for (timeout = 0; timeout < 53000 && tx_done !== 1;
                 timeout = timeout + 1) begin
                @(negedge clk);
                if (dut.rx_rdy) begin
                    receptions = receptions + 1;
                    if (dut.rx_data !== data)
                        $fatal(1, "UART expected %h received %h", data, dut.rx_data);
                end
            end
            if (tx_done !== 1 || receptions != 1)
                $fatal(1, "UART timeout or duplicate/missing reception: %0d", receptions);
            repeat (8) @(negedge clk);
            if (dut.rx_rdy !== 0) $fatal(1, "Receiver ready was not cleared");
            frames = frames + 1;
        end
    endtask

    task automatic reset_dut;
        begin
            @(negedge clk);
            rst_n = 0;
            trmt = 0;
            #1;
            if (pwr_up !== 0) $fatal(1, "Asynchronous reset did not remove power");
            repeat (4) @(negedge clk);
            rst_n = 1;
            repeat (4) @(negedge clk);
        end
    endtask

    initial begin
        rst_n = 0; rider_off = 0; trmt = 0; tx_data = 0;
        frames = 0; checks = 0;
        for (integer i = 0; i < 3; i = i + 1)
            for (integer j = 0; j < 3; j = j + 1) coverage[i][j] = 0;
        reset_dut();
        // Every state, byte class (G/S/other), and rider indication.
        for (source_state = 0; source_state < 3; source_state = source_state + 1)
            for (byte_kind = 0; byte_kind < 3; byte_kind = byte_kind + 1)
                for (off_value = 0; off_value < 2; off_value = off_value + 1) begin
                    reset_dut();
                    rider_off = 0;
                    if (source_state > 0) send_byte(8'h47);
                    if (source_state == 2) send_byte(8'h53);
                    // Change rider indication at the reception edge to also
                    // test precedence of a new byte over a pending stop.
                    fork
                        begin
                            case (byte_kind)
                                0: send_byte(8'h47);
                                1: send_byte(8'h53);
                                2: send_byte(8'h00);
                            endcase
                        end
                        begin
                            @(posedge dut.rx_rdy);
                            @(negedge clk);
                            rider_off = (off_value != 0);
                        end
                    join
                end
        // Delayed dismount, idle rider changes, reauthorization, repeated S.
        reset_dut(); rider_off = 0;
        send_byte(8'h47);
        rider_off = 1; repeat (10) @(negedge clk);
        if (pwr_up !== 1) $fatal(1, "Dismount without S removed power");
        rider_off = 0;
        send_byte(8'h53); send_byte(8'h53);
        repeat (20) @(negedge clk);
        if (pwr_up !== 1) $fatal(1, "S removed power with rider aboard");
        rider_off = 1; repeat (4) @(negedge clk);
        if (pwr_up !== 0) $fatal(1, "Delayed dismount did not remove power");
        rider_off = 0; send_byte(8'h47); send_byte(8'h53);
        send_byte(8'h47); rider_off = 1; repeat (4) @(negedge clk);
        if (pwr_up !== 1) $fatal(1, "New G failed to cancel pending S");
        // Reset aborts a partial UART frame; clean recovery must work.
        @(negedge clk); tx_data = 8'h53; trmt = 1;
        @(negedge clk); trmt = 0;
        repeat (1000) @(negedge clk);
        reset_dut();
        rider_off = 0; send_byte(8'h47);
        // All eight legal FSM arcs, including the three self loops.
        if (!coverage[0][0] || !coverage[0][1] ||
            !coverage[1][0] || !coverage[1][1] || !coverage[1][2] ||
            !coverage[2][0] || !coverage[2][1] || !coverage[2][2])
            $fatal(1, "Missing legal state transition coverage");
        $display("ALL AUTH BLOCK TESTS PASSED: %0d UART frames, %0d cycle checks, all 8 legal arcs", frames, checks);
        $finish;
    end
    initial begin
        #100000000;
        $fatal(1, "Global authentication timeout");
    end
endmodule

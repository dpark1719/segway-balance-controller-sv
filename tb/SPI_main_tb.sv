module SPI_main_tb;
    logic clk, rst_n, wrt;
    logic [15:0] wt_data;
    wire SS_n, SCLK, MOSI, MISO, done, INT;
    wire [15:0] rd_data;
    logic [15:0] commands [0:48];
    logic [7:0] expected [0:48];
    integer test_num, timeout, cycles, rises, falls, vector_num;
    logic [6:0] random_addr;
    logic [7:0] random_data;
    logic prev_sclk;
    logic [15:0] received;

    SPI_main dut (.clk(clk), .rst_n(rst_n), .wrt(wrt),
        .wt_data(wt_data), .MISO(MISO), .SS_n(SS_n),
        .SCLK(SCLK), .MOSI(MOSI), .done(done), .rd_data(rd_data));
    SPI_iNEMO1 sensor (.SS_n(SS_n), .SCLK(SCLK), .MISO(MISO),
        .MOSI(MOSI), .INT(INT));

    initial clk = 1'b0;
    always #10 clk = ~clk;

    initial begin
        rst_n = 1'b0;
        wrt = 1'b0;
        wt_data = 16'h0000;
        // WHO_AM_I, configure INT, read the configuration back.
        commands[0] = 16'h8F00; expected[0] = 8'h6A;
        commands[1] = 16'h0D02; expected[1] = 8'hA5;
        commands[2] = 16'h8D00; expected[2] = 8'h02;
        // First sample: 3524_5e81_d609_5663_7b0d_998d.
        commands[3] = 16'hA600; expected[3] = 8'h8D;
        commands[4] = 16'hA700; expected[4] = 8'h99;
        commands[5] = 16'hA200; expected[5] = 8'h63;
        commands[6] = 16'hA300; expected[6] = 8'h56;
        commands[7] = 16'hA400; expected[7] = 8'h0D;
        commands[8] = 16'hA500; expected[8] = 8'h7B;
        commands[9] = 16'hA800; expected[9] = 8'h24;
        commands[10] = 16'hA900; expected[10] = 8'h35;
        commands[11] = 16'hAA00; expected[11] = 8'h81;
        commands[12] = 16'hAB00; expected[12] = 8'h5E;
        commands[13] = 16'hAC00; expected[13] = 8'h09;
        commands[14] = 16'hAD00; expected[14] = 8'hD6;
        // Second sample: 8465_5212_e301_cd0d_f176_cd3d.
        commands[15] = 16'hA600; expected[15] = 8'h3D;
        commands[16] = 16'hA700; expected[16] = 8'hCD;
        // Week 8: constrain random stimulus to ordinary readable/writable
        // registers. Each write is followed by an independent readback check.
        for (vector_num = 17; vector_num < 49; vector_num = vector_num + 2) begin
            random_addr = $urandom_range(127, 64);
            random_data = $urandom_range(255, 0);
            commands[vector_num] = {1'b0, random_addr, random_data};
            expected[vector_num] = 8'hA5;
            commands[vector_num+1] = {1'b1, random_addr, 8'h00};
            expected[vector_num+1] = random_data;
        end
        repeat (6) @(negedge clk);
        if (SS_n !== 1'b1 || SCLK !== 1'b1 || done !== 1'b0) begin
            $display("FAIL: reset outputs"); $stop;
        end
        rst_n = 1'b1;

        for (test_num = 0; test_num < 49; test_num = test_num + 1) begin
            if (test_num == 3 || test_num == 15) begin
                // Model generates a sample every 4096 * 80 ns.
                for (timeout = 0; timeout < 17000 && INT !== 1'b1;
                     timeout = timeout + 1) @(negedge clk);
                if (INT !== 1'b1) begin
                    $display("FAIL: timeout waiting for INT"); $stop;
                end
            end
            @(negedge clk);
            wt_data = commands[test_num];
            wrt = 1'b1;
            @(negedge clk);
            if (done !== 1'b0 || SS_n !== 1'b0 || SCLK !== 1'b1) begin
                $display("FAIL: request did not start cleanly"); $stop;
            end
            wrt = 1'b0;
            // Change the input to verify the command was captured.
            wt_data = ~commands[test_num];
            cycles = 0;
            rises = 0;
            falls = 0;
            received = 16'h0000;
            prev_sclk = SCLK;
            for (timeout = 0; timeout < 300 && done !== 1'b1;
                 timeout = timeout + 1) begin
                @(negedge clk);
                cycles = cycles + 1;
                if (prev_sclk === 1'b1 && SCLK === 1'b0) begin
                    falls = falls + 1;
                    if (cycles != 5 + 16*(falls-1)) begin
                        $display("FAIL: SCLK fall timing"); $stop;
                    end
                end
                if (prev_sclk === 1'b0 && SCLK === 1'b1) begin
                    rises = rises + 1;
                    if (cycles != 13 + 16*(rises-1) || rises > 16) begin
                        $display("FAIL: SCLK rise timing"); $stop;
                    end
                    if (MOSI !== commands[test_num][16-rises]) begin
                        $display("FAIL: MOSI bit %0d", 16-rises); $stop;
                    end
                    received = {received[14:0], MISO};
                end
                prev_sclk = SCLK;
                if (done !== 1'b1 && SS_n !== 1'b0) begin
                    $display("FAIL: early deselect"); $stop;
                end
            end
            if (done !== 1'b1 || SS_n !== 1'b1 || SCLK !== 1'b1 ||
                falls != 16 || rises != 16 || cycles != 261) begin
                $display("FAIL: completion/timing cycles=%0d rises=%0d falls=%0d",
                         cycles, rises, falls); $stop;
            end
            // Immediate assertion as introduced in Testbench Constructs-1.
            assert (rd_data === received && rd_data[7:0] === expected[test_num])
            else begin
                $display("FAIL: command=%h received=%h expected low=%h sampled=%h",
                         commands[test_num], rd_data, expected[test_num], received);
                $stop;
            end
            if (test_num == 1 && sensor.NEMO_setup !== 1'b1) begin
                $display("FAIL: interrupt configuration"); $stop;
            end
            if ((test_num == 3 || test_num == 15) && INT !== 1'b0) begin
                $display("FAIL: yawL did not clear INT"); $stop;
            end
            repeat (4) begin
                @(negedge clk);
                if (done !== 1'b1 || SS_n !== 1'b1 || SCLK !== 1'b1 ||
                    rd_data !== received) begin
                    $display("FAIL: idle status/data did not hold"); $stop;
                end
            end
            $display("PASS: command %h response %h", commands[test_num], rd_data);
        end
        $display("ALL SPI MAIN TESTS PASSED");
        $finish;
    end

    initial begin
        #1000000;
        $display("FAIL: global simulation timeout");
        $stop;
    end
endmodule

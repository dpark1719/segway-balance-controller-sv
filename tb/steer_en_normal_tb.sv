// Extra validation of the real 26-bit timer; not required submission.
module steer_en_normal_tb;
  logic clk=0, rst_n=0;
  logic [11:0] lft_ld=0,rght_ld=0;
  wire en_steer,rider_off;
  steer_en #(.fast_sim(0)) iDUT(.*);
  always #10 clk=~clk;
  initial begin
    repeat(2) @(negedge clk);
    rst_n=1;
    @(negedge clk); lft_ld=400; rght_ld=400;
    @(posedge clk); #1;
    if(iDUT.tmr !== 26'd0) begin $display("FAIL: normal entry clear"); $finish; end
    // The fast-mode terminal count must NOT enable the normal-mode DUT.
    repeat(32767) @(posedge clk);
    #1;
    if(en_steer !== 0 || iDUT.tmr_full !== 0) begin
      $display("FAIL: normal timer incorrectly uses 15 bits"); $finish;
    end
    repeat(67108862-32767) @(posedge clk);
    #1;
    if(iDUT.tmr !== 26'd67108862 || en_steer !== 0) begin
      $display("FAIL: normal timer enables early"); $finish;
    end
    @(posedge clk); #1;
    if(iDUT.tmr !== 26'd67108863 || en_steer !== 1) begin
      $display("FAIL: normal terminal count"); $finish;
    end
    @(posedge clk); #1;
    if(en_steer !== 1 || rider_off !== 0) begin
      $display("FAIL: normal enabled state lost at timer rollover"); $finish;
    end
    $display("PASS: normal 26-bit timer - 67108863 actual clocks, early-enable rejection, rollover");
    $finish;
  end
  initial begin
    #1400000000;
    $display("FAIL: normal timer timeout"); $finish;
  end
endmodule

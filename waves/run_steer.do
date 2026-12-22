# Run from the folder containing the three SV source files.
if {![file exists work]} {vlib work}
vlog -sv -timescale 1ns/1ps steer_en_SM.sv steer_en.sv steer_en_tb.sv
vsim -t 1ps -voptargs=+acc work.steer_en_tb
log -r /steer_en_tb/*
add wave -divider {Stimulus and outputs}
add wave /steer_en_tb/clk /steer_en_tb/rst_n
add wave -radix unsigned /steer_en_tb/phase /steer_en_tb/lft_ld /steer_en_tb/rght_ld
add wave /steer_en_tb/en_steer /steer_en_tb/rider_off
add wave -divider {Datapath and timer}
add wave -radix unsigned /steer_en_tb/iDUT/sum /steer_en_tb/iDUT/abs_diff
add wave /steer_en_tb/iDUT/sum_gt_min /steer_en_tb/iDUT/sum_lt_min
add wave /steer_en_tb/iDUT/diff_gt_1_4 /steer_en_tb/iDUT/diff_gt_15_16
add wave /steer_en_tb/iDUT/clr_tmr /steer_en_tb/iDUT/tmr_full
add wave -radix unsigned /steer_en_tb/iDUT/tmr
add wave -radix symbolic /steer_en_tb/iDUT/iSM/state
configure wave -timelineunits ns
run 6 ms
wave zoom range 655950ns 656180ns

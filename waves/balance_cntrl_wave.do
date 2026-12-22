onerror {stop}
if {![file isdirectory work]} {vlib work}
vlog -sv -timescale 1ns/1ps PID.sv SegwayMath.sv balance_cntrl.sv balance_cntrl_chk_tb.sv
vsim -onfinish stop -voptargs=+acc -t 1ps work.balance_cntrl_chk_tb
log -r sim:/balance_cntrl_chk_tb/*
add wave sim:/balance_cntrl_chk_tb/clk sim:/balance_cntrl_chk_tb/rst_n
add wave -radix signed sim:/balance_cntrl_chk_tb/ptch sim:/balance_cntrl_chk_tb/ptch_rt
add wave sim:/balance_cntrl_chk_tb/vld sim:/balance_cntrl_chk_tb/pwr_up sim:/balance_cntrl_chk_tb/rider_off
add wave -radix unsigned sim:/balance_cntrl_chk_tb/steer_pot
add wave sim:/balance_cntrl_chk_tb/en_steer
add wave -radix signed sim:/balance_cntrl_chk_tb/lft_spd sim:/balance_cntrl_chk_tb/rght_spd
add wave sim:/balance_cntrl_chk_tb/too_fast
run 16 us
wave zoom range 0ns 200ns

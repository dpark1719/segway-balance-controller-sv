onerror {stop}
if {![file isdirectory work]} {vlib work}
vlog -sv -timescale 1ns/1ps UART_rx.sv UART_tx.sv Auth_blk.sv Auth_blk_tb.sv
vsim -t 1ps -onfinish stop -voptargs=+acc work.Auth_blk_tb
log -r sim:/Auth_blk_tb/*
add wave sim:/Auth_blk_tb/clk sim:/Auth_blk_tb/rst_n sim:/Auth_blk_tb/RX
add wave sim:/Auth_blk_tb/rider_off sim:/Auth_blk_tb/pwr_up
add wave sim:/Auth_blk_tb/dut/state sim:/Auth_blk_tb/dut/rx_rdy sim:/Auth_blk_tb/dut/clr_rx_rdy
add wave -radix hexadecimal sim:/Auth_blk_tb/tx_data sim:/Auth_blk_tb/dut/rx_data
run 46 ms
wave zoom range 980000ns 1060000ns

if {![file isdirectory work]} {vlib work}
vlog -sv -timescale 1ns/1ps SPI_main.sv SPI_iNEMO1.sv SPI_main_tb.sv
vsim -t 1ps -onfinish stop -voptargs=+acc work.SPI_main_tb
log -r /SPI_main_tb/*
add wave /SPI_main_tb/clk /SPI_main_tb/rst_n /SPI_main_tb/wrt
add wave -radix hexadecimal /SPI_main_tb/wt_data /SPI_main_tb/rd_data
add wave /SPI_main_tb/done /SPI_main_tb/SS_n /SPI_main_tb/SCLK
add wave /SPI_main_tb/MOSI /SPI_main_tb/MISO /SPI_main_tb/INT
add wave /SPI_main_tb/dut/state
add wave -radix hexadecimal /SPI_main_tb/dut/SCLK_div /SPI_main_tb/dut/bit_cntr /SPI_main_tb/dut/shft_reg
add wave /SPI_main_tb/dut/MISO_smpl /SPI_main_tb/dut/shft
add wave /SPI_main_tb/sensor/NEMO_setup
run 900 us
wave zoom range 0ns 6000ns

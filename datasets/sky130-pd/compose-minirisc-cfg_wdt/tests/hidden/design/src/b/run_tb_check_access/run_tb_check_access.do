vlib work
vlog ../check_access.v
vlog -sv tb_check_access.sv

vsim tb_check_access

run -all
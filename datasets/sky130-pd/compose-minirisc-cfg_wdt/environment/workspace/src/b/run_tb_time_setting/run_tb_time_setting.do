

vlib work


vlog ../time_setting.v
vlog tb_time_setting.v


vsim -voptargs=+acc work.tb_time_setting


add wave -r *


run -all

wave zoom full
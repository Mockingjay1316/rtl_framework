
vlib work


vlog ../clk_div.v
vlog tb_clk_div.v


vsim -voptargs=+acc work.tb_clk_div


add wave -r *


run -all


wave zoom full

vlib work
vlog ../clk_div.v tb_clk_div.v


vsim -voptargs=+acc work.tb_clk_div


add wave -divider "CLOCK"
add wave sim:/tb_clk_div/clk

add wave -divider "CONTROL"
add wave sim:/tb_clk_div/rst_n
add wave sim:/tb_clk_div/div

add wave -divider "OUTPUT"
add wave sim:/tb_clk_div/tick

add wave -divider "INTERNAL"
add wave sim:/tb_clk_div/uut/cnt


run -all
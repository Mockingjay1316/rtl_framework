

vlib work


vlog ../WDT32_core.v
vlog tb_wdt_level_bug.v


vsim -voptargs=+acc work.tb_wdt_level_bug


add wave -r *


add wave sim:/tb_wdt_level_bug/dut/WDTMR
add wave sim:/tb_wdt_level_bug/tick
add wave sim:/tb_wdt_level_bug/WDTTO


run -all

wave zoom full
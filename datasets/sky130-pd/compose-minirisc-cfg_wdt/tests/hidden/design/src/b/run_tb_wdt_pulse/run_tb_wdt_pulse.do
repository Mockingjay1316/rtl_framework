
vlib work


vlog ../WDT32_core.v
vlog tb_wdt_pulse_ok.v


vsim -voptargs=+acc work.tb_wdt_pulse_ok


add wave -r *


add wave sim:/tb_wdt_pulse_ok/dut/WDTMR
add wave sim:/tb_wdt_pulse_ok/tick
add wave sim:/tb_wdt_pulse_ok/WDTTO


run -all

wave zoom full
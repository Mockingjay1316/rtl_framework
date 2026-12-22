
if {[file exists work]} {
    vdel -all
}
vlib work


vlog ../clk_div.v
vlog ../WDT32_core.v
vlog tb_wdt_system.v


vsim -voptargs=+acc work.tb_wdt_system



add wave -r sim:/tb_wdt_system/*


add wave sim:/tb_wdt_system/clk
add wave sim:/tb_wdt_system/rst_n
add wave sim:/tb_wdt_system/div
add wave sim:/tb_wdt_system/tick
add wave sim:/tb_wdt_system/WDTTO
add wave sim:/tb_wdt_system/u_wdt/WDTMR


log -r sim:/tb_wdt_system/*


run -all

wave zoom full
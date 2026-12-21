# Reference constraints for closure-nay0805_detector_de_patrones_generados_aleatoreamente (tt_um_Nay0805_detector_de_patrones_generados_aleatoreamente).
# LibreLane 3.0.17 scripts/base.sdc with this task's values written in (CLOCK_PERIOD 20.0, IO_DELAY_CONSTRAINT
# 20%, sky130A defaults otherwise). This is exactly what the flow applies when no SDC file is given.
set clk_port [get_ports clk]
create_clock $clk_port -name clk -period 20.0
set clocks [get_clocks clk]
set all_inputs_wo_clk [lreplace [all_inputs] [lsearch [all_inputs] $clk_port] [lsearch [all_inputs] $clk_port]]
set_input_delay 4.0 -clock $clocks $all_inputs_wo_clk
set_output_delay 4.0 -clock $clocks [all_outputs]
set_max_fanout 10 [current_design]
set_max_transition 0.75 [current_design]
set_max_capacitance 0.2 [current_design]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $all_inputs_wo_clk
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $clk_port
set_load 0.033442 [all_outputs]
set_clock_uncertainty 0.25 $clocks
set_clock_transition 0.15 $clocks
set_timing_derate -early 0.95
set_timing_derate -late 1.05
set_propagated_clock [all_clocks]

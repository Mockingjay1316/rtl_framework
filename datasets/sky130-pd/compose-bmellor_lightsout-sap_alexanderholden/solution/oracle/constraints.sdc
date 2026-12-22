# Oracle constraints: identical to the verifier's reference SDC (tests/hidden/ref.sdc).
# Reference constraints for cx_bmellor_ligh_sap_alexande (hidden from the agent; the verifier times the final layout against these).
# Two unrelated clocks; every pin belongs to exactly one clock domain; TT flow defaults for everything else.
set PA 1000000.0
set PB 20.0
create_clock -name clk_a -period $PA [get_ports clk_a]
create_clock -name clk_b -period $PB [get_ports clk_b]
set_clock_groups -asynchronous -group [get_clocks clk_a] -group [get_clocks clk_b]
set_clock_uncertainty 0.25 [all_clocks]
set_clock_transition 0.15 [all_clocks]
set_propagated_clock [all_clocks]

set_max_fanout 10 [current_design]
set_max_transition 0.75 [current_design]
set_max_capacitance 0.2 [current_design]
set_timing_derate -early 0.95
set_timing_derate -late 1.05

set in_a  [get_ports {rst_a_n ena_a a_ui_in[*] a_uio_in[*] f_wdata[*] f_push}]
set in_b  [get_ports {rst_b_n ena_b b_ui_in[*] b_uio_in[*] f_pop}]
set out_a [get_ports {a_uo_out[*] a_uio_out[*] a_uio_oe[*] f_full}]
set out_b [get_ports {b_uo_out[*] b_uio_out[*] b_uio_oe[*] f_rdata[*] f_empty}]
set_input_delay  [expr 0.2 * $PA] -clock clk_a $in_a
set_input_delay  [expr 0.2 * $PB] -clock clk_b $in_b
set_output_delay [expr 0.2 * $PA] -clock clk_a $out_a
set_output_delay [expr 0.2 * $PB] -clock clk_b $out_b
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]
set_load 0.033442 [all_outputs]

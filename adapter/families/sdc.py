"""Reference SDC files.

base_sdc(): LibreLane 3.0.17's scripts/base.sdc (the constraints every Tiny Tapeout tile is hardened with when no
SDC file is given) with the task's values written in, so the verifier can re-time a layout without LibreLane's
environment variables. The values are the ones LibreLane resolves for sky130A/sky130_fd_sc_hd unless the task's
starting config overrides them.
"""

# LibreLane 3.0.17 / sky130A defaults (from a resolved.json of the same flow version)
DEFAULTS = {
    "IO_DELAY_CONSTRAINT": 20, "MAX_FANOUT_CONSTRAINT": 10, "MAX_TRANSITION_CONSTRAINT": 0.75,
    "MAX_CAPACITANCE_CONSTRAINT": 0.2, "SYNTH_DRIVING_CELL": "sky130_fd_sc_hd__inv_2/Y", "SYNTH_CLK_DRIVING_CELL": None,
    "OUTPUT_CAP_LOAD": 33.442, "CLOCK_UNCERTAINTY_CONSTRAINT": 0.25, "CLOCK_TRANSITION_CONSTRAINT": 0.15,
    "TIME_DERATING_CONSTRAINT": 5,
}


def base_values(start_cfg):
    v = dict(DEFAULTS)
    v.update({k: start_cfg[k] for k in DEFAULTS if k in start_cfg})
    v["CLOCK_PORT"] = start_cfg["CLOCK_PORT"]
    v["CLOCK_PERIOD"] = float(start_cfg["CLOCK_PERIOD"])
    return v


def base_sdc(start_cfg, title):
    v = base_values(start_cfg)
    p = v["CLOCK_PERIOD"]
    io = p * v["IO_DELAY_CONSTRAINT"] / 100.0
    drv = v["SYNTH_DRIVING_CELL"].split("/")
    clk_drv = (v["SYNTH_CLK_DRIVING_CELL"] or v["SYNTH_DRIVING_CELL"]).split("/")
    der = v["TIME_DERATING_CONSTRAINT"] / 100.0
    return f"""# Reference constraints for {title}.
# LibreLane 3.0.17 scripts/base.sdc with this task's values written in (CLOCK_PERIOD {p}, IO_DELAY_CONSTRAINT
# {v["IO_DELAY_CONSTRAINT"]}%, sky130A defaults otherwise). This is exactly what the flow applies when no SDC file is given.
set clk_port [get_ports {v["CLOCK_PORT"]}]
create_clock $clk_port -name {v["CLOCK_PORT"]} -period {p}
set clocks [get_clocks {v["CLOCK_PORT"]}]
set all_inputs_wo_clk [lreplace [all_inputs] [lsearch [all_inputs] $clk_port] [lsearch [all_inputs] $clk_port]]
set_input_delay {io} -clock $clocks $all_inputs_wo_clk
set_output_delay {io} -clock $clocks [all_outputs]
set_max_fanout {v["MAX_FANOUT_CONSTRAINT"]} [current_design]
set_max_transition {v["MAX_TRANSITION_CONSTRAINT"]} [current_design]
set_max_capacitance {v["MAX_CAPACITANCE_CONSTRAINT"]} [current_design]
set_driving_cell -lib_cell {drv[0]} -pin {drv[1]} $all_inputs_wo_clk
set_driving_cell -lib_cell {clk_drv[0]} -pin {clk_drv[1]} $clk_port
set_load {v["OUTPUT_CAP_LOAD"] / 1000.0} [all_outputs]
set_clock_uncertainty {v["CLOCK_UNCERTAINTY_CONSTRAINT"]} $clocks
set_clock_transition {v["CLOCK_TRANSITION_CONSTRAINT"]} $clocks
set_timing_derate -early {round(1 - der, 6)}
set_timing_derate -late {round(1 + der, 6)}
set_propagated_clock [all_clocks]
"""

"""Text shared by the instructions and READMEs of all families."""
import secrets

RULES_TEXT = """`config.json` may differ from the starting version only in flow-tuning keys: keys starting with `PL_`,
`GPL_`, `DPL_`, `CTS_`, `GRT_`, `DRT_`, `DESIGN_REPAIR_`, `RSZ_`, `DIODE_`, `HEURISTIC_ANTENNA_`, `SYNTH_ABC_`, and
`SYNTH_STRATEGY`, `SYNTH_SIZING`, `SYNTH_BUFFERING`, `SYNTH_SHARE_RESOURCES`, `SYNTH_ADDER_TYPE`,
`SYNTH_HIERARCHY_MODE`, `SYNTH_DIRECT_WIRE_BUFFERING`, `SYNTH_SPLITNETS`, `RUN_POST_GPL_DESIGN_REPAIR`,
`RUN_POST_CTS_RESIZER_TIMING`, `RUN_POST_GRT_DESIGN_REPAIR`, `RUN_POST_GRT_RESIZER_TIMING`,
`RUN_HEURISTIC_DIODE_INSERTION`, `RUN_ANTENNA_REPAIR`, `RUN_CTS`, `MAX_FANOUT_CONSTRAINT`, `EXTRA_EXCLUDED_CELLS`.
Every other key is part of the specification and must keep its starting value (or stay absent), and no value
may name a file{extra}. A submission that breaks these rules scores 0; `check` reports violations."""

SDC_RULES_TEXT = """The SDC file is Tcl, so it is checked before use: only SDC commands (`create_clock`,
`create_generated_clock`, `set_clock_groups`, `set_input_delay`, `set_false_path`, `set_max_delay`, ...), object
queries (`get_ports`, `get_pins`, `get_clocks`, `all_inputs`, ...) and the plain Tcl commands `set`, `expr`, `list`,
`lindex`, `llength`, `lappend`, `lrange`, `lreplace`, `concat`, `join`, `foreach`, `if`, `for`, `while`, `incr`,
`puts`, `info exists` are allowed. Write bus bits inside braces (`[get_ports {a_ui_in[3]}]`, `{f_wdata[*]}`);
escaped brackets (`\\[`) are rejected."""

RUBRIC_PHYS = [
    ("flow_ok", "the LibreLane flow finishes within the verifier's cap and writes the final GDS, netlists, SPEF and metrics"),
    ("route_drc", "`route__drc_errors` = 0 (OpenROAD detailed routing)"),
    ("magic_drc", "`magic__drc_error__count` = 0 (Magic DRC of the final layout)"),
    ("lvs", "`design__lvs_error__count` = 0 (Netgen LVS, layout vs. final netlist)"),
    ("antenna", "`antenna__violating__nets` = 0 (OpenROAD antenna check after routing)"),
]
RUBRIC_STA = [
    ("setup", "reference STA (OpenSTA, final netlist + extracted SPEF, 9 corners nom/min/max × tt/ss/ff, reference SDC): worst setup slack ≥ 0 and no violating endpoint"),
    ("hold", "same STA: worst hold slack ≥ 0 and no violating endpoint"),
    ("slew_cap", "same STA: no max-transition and no max-capacitance violation"),
    ("clocks_covered", "same STA: `check_setup` reports no unclocked register pins and no unconstrained endpoints"),
]


def hidden_seed():
    return secrets.randbelow(1 << 30)

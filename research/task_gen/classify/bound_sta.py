#!/usr/bin/env python3
"""Zero-wire timing bound of a synthesized netlist (run inside the EDA image).

The synthesis-only STA that LibreLane runs (STAPrePNR) has no wires but also no buffering: an unbuffered
reset or enable net with thousands of loads gets an enormous extrapolated delay, so that STA is *not*
optimistic and cannot prove infeasibility. This script takes the same netlist and constraints, keeps wire RC
at zero and clocks ideal, then lets the resizer buffer and size the netlist (repair_design, repair_timing)
before reading worst setup slack per corner. Placement, wires and clock skew only make things worse, so if
this bound is negative, no flow configuration that keeps the RTL can meet the spec.
(Useful skew could in principle win back a little; we ignore it.)

usage: bound_sta.py <runs/<tag> dir of a --to OpenROAD.STAPrePNR run> [--no-timing-repair] -> JSON line
"""
import glob, json, os, subprocess, sys, tempfile

BASE_SDC = "/opt/eda/python-site/librelane/scripts/base.sdc"


def main():
    run = sys.argv[1]
    step = sorted(glob.glob(os.path.join(run, "*-openroad-staprepnr")))[-1]
    c = json.load(open(os.path.join(step, "config.json")))
    nl = glob.glob(os.path.join(run, "final", "nl", "*.nl.v"))[0]
    libs = {k.strip("*_"): v for k, v in c["LIB"].items()}
    corners = [k for k in ("tt_025C_1v80", "ss_100C_1v60", "ff_n40C_1v95") if k in libs]
    excl = []
    if c.get("PNR_EXCLUDED_CELL_FILE"):
        excl += [l.strip() for l in open(c["PNR_EXCLUDED_CELL_FILE"]) if l.strip() and not l.startswith("#")]
    excl += c.get("EXTRA_EXCLUDED_CELLS") or []
    # give the resizer its best shot: no 1x / delay cells as repair buffers (they are what makes default runs slow)
    excl += ["sky130_fd_sc_hd__buf_1", "sky130_fd_sc_hd__clkbuf_1", "sky130_fd_sc_hd__clkdlybuf4s25_1",
             "sky130_fd_sc_hd__clkdlybuf4s50_1", "sky130_fd_sc_hd__dlygate*", "sky130_fd_sc_hd__dlymetal*"]
    env = {k: c[k] for k in ("CLOCK_PORT", "CLOCK_PERIOD", "IO_DELAY_CONSTRAINT", "MAX_FANOUT_CONSTRAINT",
                             "MAX_TRANSITION_CONSTRAINT", "MAX_CAPACITANCE_CONSTRAINT", "SYNTH_DRIVING_CELL",
                             "SYNTH_CLK_DRIVING_CELL", "OUTPUT_CAP_LOAD", "CLOCK_UNCERTAINTY_CONSTRAINT",
                             "CLOCK_TRANSITION_CONSTRAINT", "TIME_DERATING_CONSTRAINT") if c.get(k) is not None}
    # base.sdc computes delays with Tcl expr: integer inputs would truncate (8 * 20 / 100 = 1, not 1.6)
    for k in ("CLOCK_PERIOD", "IO_DELAY_CONSTRAINT", "OUTPUT_CAP_LOAD", "TIME_DERATING_CONSTRAINT"):
        if k in env:
            env[k] = float(env[k])
    if isinstance(env.get("CLOCK_PORT"), list):
        env["CLOCK_PORT"] = env["CLOCK_PORT"][0]
    x0, y0, x1, y1 = c["DIE_AREA"]
    tcl = []
    tcl.append("define_corners " + " ".join(corners))
    for k in corners:
        for lib in libs[k]:
            tcl.append(f"read_liberty -corner {k} {lib}")
    tcl.append(f"read_lef {c['TECH_LEFS']['nom_*']}")
    for lef in c["CELL_LEFS"]:
        tcl.append(f"read_lef {lef}")
    tcl.append(f"read_verilog {nl}")
    tcl.append(f"link_design {c['DESIGN_NAME']}")
    tcl.append(f'initialize_floorplan -die_area "{x0} {y0} {x1} {y1}" -core_area "{x0} {y0} {x1} {y1}" -site {c["PLACE_SITE"]}')
    for k, v in env.items():
        tcl.append(f"set ::env({k}) {{{v}}}")
    tcl.append("set ::env(OPENLANE_SDC_IDEAL_CLOCKS) 1")
    tcl.append(f"read_sdc {BASE_SDC}")
    # async set/reset recovery is a buffer-tree problem (no logic depth): always fixable, so not part of the bound
    tcl.append("set sta_recovery_removal_checks_enabled 0")
    # cells the flow may not use; the list has wildcards
    tcl.append("set dont {}")
    for e in excl:
        tcl.append(f"foreach lc [get_lib_cells -quiet */{e}] {{ lappend dont $lc }}")
    tcl.append("if {[llength $dont]} { set_dont_use $dont }")

    def report(tag):
        out = []
        for k in corners:
            out.append(f'puts "@@WS {tag} {k} [sta::format_time [sta::worst_slack_corner [sta::find_corner {k}] max] 4]"')
        return out
    tcl += report("pre")
    # wires stay (effectively) zero; the resizer needs some RC value to be set
    tcl.append("set_wire_rc -signal -resistance 1e-9 -capacitance 1e-9")
    tcl.append("set_wire_rc -clock -resistance 1e-9 -capacitance 1e-9")
    tcl.append("repair_design")
    tcl += report("design")
    if "--no-timing-repair" not in sys.argv:
        tcl.append("repair_timing -setup -setup_margin 0 -repair_tns 100 -sequence unbuffer,sizeup,swap,buffer,clone,split")
        tcl += report("timing")
    tcl.append('puts "@@CELLS [llength [get_cells *]]"')
    if "--path" in sys.argv:
        tcl.append("report_checks -path_delay max -format full_clock_expanded -fields {fanout cap slew} -digits 3 -corner ss_100C_1v60")
    with tempfile.NamedTemporaryFile("w", suffix=".tcl", delete=False) as fh:
        fh.write("\n".join(tcl) + "\nexit\n")
        tf = fh.name
    p = subprocess.run(["openroad", "-no_init", "-no_splash", "-exit", tf], capture_output=True, text=True)
    os.unlink(tf)
    ws, cells = {}, None
    for ln in p.stdout.splitlines():
        if ln.startswith("@@WS"):
            _, tag, k, v = ln.split()
            ws.setdefault(tag, {})[k] = float(v)
        elif ln.startswith("@@CELLS"):
            cells = int(ln.split()[1])
    if "--path" in sys.argv:
        print(p.stdout.split("@@CELLS")[-1][-6000:])
    res = {"run": run, "ws": {t: min(v.values()) for t, v in ws.items()}, "ws_corner": ws, "cells": cells,
           "rc": p.returncode}
    if p.returncode or not ws:
        res["err"] = (p.stdout + p.stderr)[-1500:]
    print(json.dumps(res))


if __name__ == "__main__":
    main()

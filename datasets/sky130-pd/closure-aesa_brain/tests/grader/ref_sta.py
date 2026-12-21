#!/usr/bin/env python3
"""Re-time a finished LibreLane layout against a given SDC at all 9 sky130 corners (run inside the EDA image).

The verifier uses this with the task's reference SDC, so a layout is judged against the real
constraints no matter what constraints the agent gave its own flow.

usage: ref_sta.py <run dir (runs/<tag>)> <sdc> [--corners all|<c1,c2>] [--json out.json]
Prints one JSON object: per corner worst setup/hold slack, violating endpoint counts, slew/cap violating
pins, and check_setup warnings (unclocked / unconstrained), plus an "all" summary.
"""
import glob, json, os, re, subprocess, sys, tempfile

PDK = os.environ.get("PDK_ROOT", "/opt/pdks")
LIBDIR = f"{PDK}/sky130A/libs.ref/sky130_fd_sc_hd/lib"
CORNERS = [f"{rc}_{lib}" for rc in ("nom", "min", "max") for lib in ("tt_025C_1v80", "ss_100C_1v60", "ff_n40C_1v95")]

TCL = r"""
read_liberty {lib}
read_verilog {nl}
link_design {top}
read_spef {spef}
read_sdc {sdc}
puts "@@WS_SETUP [sta::format_time [sta::worst_slack_cmd max] 4]"
puts "@@WS_HOLD [sta::format_time [sta::worst_slack_cmd min] 4]"
puts "@@CHK setup"
report_check_types -max_delay -violators -digits 4
puts "@@CHK hold"
report_check_types -min_delay -violators -digits 4
puts "@@CHK slew"
report_check_types -max_slew -violators -digits 4
puts "@@CHK cap"
report_check_types -max_capacitance -violators -digits 4
puts "@@CHK end"
puts "@@SETUP_BEGIN"
check_setup -verbose -unconstrained_endpoints -no_clock -multiple_clock -loops -generated_clocks
puts "@@SETUP_END"
puts "@@PATHS_BEGIN"
report_checks -path_delay max -group_path_count 3 -format end -digits 4
report_checks -path_delay min -group_path_count 3 -format end -digits 4
puts "@@PATHS_END"
"""


def run_corner(run, sdc, corner):
    top_nl = glob.glob(os.path.join(run, "final", "nl", "*.nl.v"))[0]
    top = os.path.basename(top_nl).split(".")[0]
    rc, lib = corner.split("_", 1)
    spef = glob.glob(os.path.join(run, "final", "spef", rc, "*.spef"))[0]
    tcl = TCL.format(lib=f"{LIBDIR}/sky130_fd_sc_hd__{lib}.lib", nl=top_nl, top=top, spef=spef, sdc=sdc)
    with tempfile.NamedTemporaryFile("w", suffix=".tcl", delete=False) as fh:
        fh.write(tcl)
    out = subprocess.run(["sta", "-no_init", "-no_splash", "-exit", fh.name], capture_output=True, text=True).stdout
    os.unlink(fh.name)
    r = {}
    for key in ("WS_SETUP", "WS_HOLD"):
        m = re.search(rf"@@{key} (\S+)", out)
        try:
            r[key.lower()] = float(m.group(1)) if m else None
        except ValueError:
            r[key.lower()] = None  # INF when nothing is constrained
    counts = {"setup": 0, "hold": 0, "slew": 0, "cap": 0}
    for sect in counts:
        body = out.split(f"@@CHK {sect}", 1)[-1].split("@@CHK", 1)[0]
        if sect in ("setup", "hold"):  # one "<group> <negative slack>" row per violating endpoint
            counts[sect] = sum(1 for ln in body.splitlines() if re.match(r"^\S+\s+-\d+\.\d+\s*$", ln.strip()))
        else:
            counts[sect] = body.count("VIOLATED")
    r.update({f"{k}_vio": v for k, v in counts.items()})
    st = out.split("@@SETUP_BEGIN", 1)[-1].split("@@SETUP_END", 1)[0]
    r["check_setup"] = {m.group(2): int(m.group(1)) for m in re.finditer(r"There (?:are|is) (\d+) (.+?)\.", st)}
    r["paths"] = out.split("@@PATHS_BEGIN", 1)[-1].split("@@PATHS_END", 1)[0].strip()[:4000]
    if r["ws_setup"] is None and "Error" in out:
        r["error"] = "\n".join(l for l in out.splitlines() if "Error" in l)[:1000]
    return r


def analyze(run, sdc, corners=CORNERS):
    """Re-time run's final netlist + SPEF against sdc at every corner; returns {"all": summary, "corners": ...}."""
    res = {c: run_corner(run, sdc, c) for c in corners}
    vals = lambda k: [v[k] for v in res.values() if v.get(k) is not None]
    summ = {
        "ws_setup": min(vals("ws_setup"), default=None), "ws_hold": min(vals("ws_hold"), default=None),
        **{f"{k}_vio": max(vals(f"{k}_vio"), default=0) for k in ("setup", "hold", "slew", "cap")},
        "unclocked": max((v["check_setup"].get("unclocked register/latch pins", 0) for v in res.values()), default=0),
        "unconstrained": max((v["check_setup"].get("unconstrained endpoints", 0) for v in res.values()), default=0),
        "errors": sum(1 for v in res.values() if v.get("error")),
    }
    summ["pass"] = bool(summ["ws_setup"] is not None and summ["ws_setup"] >= 0 and summ["ws_hold"] is not None
                        and summ["ws_hold"] >= 0 and not summ["errors"]
                        and not any(summ[f"{k}_vio"] for k in ("setup", "hold", "slew", "cap"))
                        and not summ["unclocked"] and not summ["unconstrained"])
    return {"run": run, "sdc": sdc, "all": summ, "corners": res}


def main():
    run, sdc = sys.argv[1], os.path.abspath(sys.argv[2])
    corners, jout = CORNERS, None
    a = sys.argv[3:]
    if "--corners" in a and a[a.index("--corners") + 1] != "all":
        corners = a[a.index("--corners") + 1].split(",")
    if "--json" in a:
        jout = a[a.index("--json") + 1]
    out = analyze(run, sdc, corners)
    if jout:
        json.dump(out, open(jout, "w"), indent=1)
    print(json.dumps({"all": out["all"]}))


if __name__ == "__main__":
    main()

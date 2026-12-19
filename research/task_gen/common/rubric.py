#!/usr/bin/env python3
"""Rubric items and failure signatures from one LibreLane run directory (runs/<tag>).

Everything here is read from tool outputs: final/metrics.json, the post-route STA step's per-corner
checks.rpt / violator_list.rpt, and the final netlist (to turn violating pins into nets and drivers).

usage: rubric.py <run dir> [...]      prints one JSON object per run
"""
import collections, glob, json, os, re, sys

BIG = 1e30


def load_metrics(run):
    f = os.path.join(run, "final", "metrics.json")
    return json.load(open(f)) if os.path.exists(f) else None


def _corner_vals(m, prefix):
    return [v for k, v in m.items() if k.startswith(prefix + "__corner:")
            and isinstance(v, (int, float)) and abs(v) < BIG]


def worst(m, prefix, fn=min):
    v = _corner_vals(m, prefix)
    return fn(v) if v else None


def rubric(m):
    """Pass/fail per signoff item, from metrics.json alone (pin-level counts as LibreLane reports them)."""
    if m is None:
        return {"flow_completed": False}
    g = lambda k: m.get(k)
    items = {
        "flow_completed": True,
        "setup_ws": worst(m, "timing__setup__ws"),
        "hold_ws": worst(m, "timing__hold__ws"),
        "setup_vio": worst(m, "timing__setup_vio__count", max),
        "hold_vio": worst(m, "timing__hold_vio__count", max),
        "slew_vio_pins": worst(m, "design__max_slew_violation__count", max),
        "cap_vio_pins": worst(m, "design__max_cap_violation__count", max),
        "antenna_nets": g("antenna__violating__nets"),
        "route_drc": g("route__drc_errors"),
        "magic_drc": g("magic__drc_error__count"),
        "klayout_drc": g("klayout__drc_error__count"),
        "lvs": g("design__lvs_error__count"),
    }
    zero = lambda k: (items[k] or 0) == 0
    items["pass"] = bool(
        (items["setup_ws"] is None or items["setup_ws"] >= 0) and (items["hold_ws"] is None or items["hold_ws"] >= 0)
        and all(zero(k) for k in ("setup_vio", "hold_vio", "slew_vio_pins", "cap_vio_pins", "antenna_nets",
                                  "route_drc", "magic_drc", "klayout_drc", "lvs")))
    return items


# ---------------------------------------------------------------- netlist + report parsing

_INST = re.compile(r"^\s*(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\);", re.S | re.M)
_OUT_PINS = {"X", "Y", "Q", "Q_N", "HI", "LO", "GCLK"}


def load_netlist(run):
    nl = glob.glob(os.path.join(run, "final", "nl", "*.nl.v"))
    if not nl:
        return None
    txt = open(nl[0]).read()
    pin_net, driver, loads = {}, {}, collections.Counter()
    for cell, name, body in _INST.findall(txt):
        name = name.lstrip("\\")
        for p, n in re.findall(r"\.(\w+)\(([^()]*)\)", body):
            n = n.strip()
            pin_net[(name, p)] = n
            if p in _OUT_PINS:
                driver[n] = (cell.replace("sky130_fd_sc_hd__", ""), name)
            else:
                loads[n] += 1
    return {"pin_net": pin_net, "driver": driver, "loads": loads}


def sta_dir(run):
    d = sorted(glob.glob(os.path.join(run, "*-openroad-stapostpnr")))
    return d[-1] if d else None


def _section(lines, title, stops=("max slew", "max cap", "max fanout", "report_", "check_")):
    out, on = [], False
    for ln in lines:
        if ln.strip() == title:
            on = True
            continue
        if on and any(ln.startswith(s) for s in stops) and ln.strip() != title:
            break
        if on and "VIOLATED" in ln:
            out.append(ln.split())
    return out


def drv_class(cell, inst, net):
    if cell is None:
        return "input_port"
    if cell.startswith(("dlygate", "dlymetal")):
        return "hold_delay_cell"
    if net.startswith("clknet") or inst.startswith("clkbuf_") or cell.startswith("clkbuf") and "clk" in net:
        return "clock_tree"
    if re.match(r"(fanout|max_cap|max_length|wire|split|rebuffer|input|output)\d+$", inst):
        return "repair_buffer_" + ("weak" if cell.endswith("_1") else "strong")
    if cell.startswith(("df", "edf", "sdf", "dlx", "dlr")):
        return "flop"
    if cell.startswith(("buf_", "clkbuf_", "clkdlybuf")):
        return "buffer_other"
    return "logic"


def signature(run):
    """What kind of failure: setup/hold path classes, net-level slew/cap with driver classes, check_setup warnings."""
    sd = sta_dir(run)
    sig = {"sta_dir": bool(sd)}
    if not sd:
        return sig
    nl = load_netlist(run)
    path_cls = collections.defaultdict(dict)  # kind -> {(start,end): worst slack}
    slew_nets, cap_nets, diode_nets, warns = {}, {}, set(), collections.Counter()
    for cdir in glob.glob(os.path.join(sd, "*_*_*")):
        if not os.path.isdir(cdir):
            continue
        vl = os.path.join(cdir, "violator_list.rpt")
        if os.path.exists(vl):
            for ln in open(vl):
                mm = re.match(r"\[(setup|hold) ([a-z]+-[a-z]+)\]\s+(\S+)\s+->\s+(\S+)\s*:\s*(-?[\d.]+)", ln.strip())
                if mm:
                    kind = f"{mm.group(1)}_{mm.group(2)}"
                    key = (mm.group(3), mm.group(4))
                    path_cls[kind][key] = min(path_cls[kind].get(key, 0.0), float(mm.group(5)))
        cr = os.path.join(cdir, "checks.rpt")
        if not os.path.exists(cr):
            continue
        lines = open(cr).read().splitlines()
        for title, store in (("max slew", slew_nets), ("max cap", cap_nets)):
            for f in _section(lines, title):
                pin = f[0]
                if "/" not in pin:
                    net = pin  # a port
                    inst = None
                else:
                    inst, p = pin.rsplit("/", 1)
                    net = nl["pin_net"].get((inst, p)) if nl else None
                if net is None:
                    continue
                slack = float(f[-2]) if f[-1] == "(VIOLATED)" else float(f[-1])
                store[net] = min(store.get(net, 0.0), slack)
                if inst and inst.startswith("ANTENNA"):
                    diode_nets.add(net)
        for ln in lines:
            mm = re.match(r"Warning: There (?:are|is) (\d+) (.+?)\.?$", ln.strip())
            if mm:
                warns[mm.group(2)] = max(warns[mm.group(2)], int(mm.group(1)))

    def nets_summary(store):
        by_cls = collections.Counter()
        for n in store:
            cell, inst = nl["driver"].get(n, (None, "")) if nl else (None, "")
            by_cls[drv_class(cell, inst, n)] += 1
        return {"nets": len(store), "worst_excess_ns": round(-min(store.values()), 4) if store else 0.0,
                "by_driver": dict(by_cls)}

    sig.update({
        "paths": {k: {"n": len(v), "worst": round(min(v.values()), 4)} for k, v in path_cls.items()},
        "slew": nets_summary(slew_nets),
        "cap": nets_summary(cap_nets),
        "slew_nets_with_diodes": len(diode_nets & set(slew_nets)),
        "check_setup": dict(warns),
    })
    return sig


if __name__ == "__main__":
    for r in sys.argv[1:]:
        m = load_metrics(r)
        print(json.dumps({"run": r, "rubric": rubric(m), "signature": signature(r)}))

"""Signoff numbers read from one LibreLane run directory (runs/<tag>): final/metrics.json plus the
post-route STA step's checks.rpt (check_setup warnings such as unclocked register pins)."""
import glob, json, os, re

BIG = 1e30


def load_metrics(run):
    f = os.path.join(run, "final", "metrics.json")
    try:
        return json.load(open(f))
    except (OSError, ValueError):
        return None


def worst(m, prefix, fn=min):
    v = [x for k, x in m.items() if k.startswith(prefix + "__corner:") and isinstance(x, (int, float)) and abs(x) < BIG]
    return fn(v) if v else None


def final_files(run, top):
    """The views the grader needs from a finished run (None when missing)."""
    def one(pat):
        g = sorted(glob.glob(os.path.join(run, "final", pat)))
        return g[0] if g else None
    return {"gds": one(f"gds/{top}.gds"), "nl": one(f"nl/{top}.nl.v"), "pnl": one(f"pnl/{top}.pnl.v"),
            "spef_nom": one(f"spef/nom/{top}.nom.spef")}


def physical(m):
    """Physical-verification numbers from the flow's own checkers (they do not depend on constraints)."""
    if m is None:
        return {}
    return {
        "route_drc_errors": m.get("route__drc_errors"),
        "magic_drc_errors": m.get("magic__drc_error__count"),
        "lvs_errors": m.get("design__lvs_error__count"),
        "antenna_violating_nets": m.get("antenna__violating__nets"),
        "flow_setup_ws_ns": worst(m, "timing__setup__ws"),
        "flow_hold_ws_ns": worst(m, "timing__hold__ws"),
        "flow_slew_vio": worst(m, "design__max_slew_violation__count", max),
        "flow_cap_vio": worst(m, "design__max_cap_violation__count", max),
        "flow_fanout_vio": worst(m, "design__max_fanout_violation__count", max),
        "stdcell_area_um2": m.get("design__instance__area__stdcell"),
        "instance_count": m.get("design__instance__count"),
        "power_total_w": m.get("power__total"),
    }


def check_setup_warnings(run):
    """Largest count per check_setup warning over the post-route STA corners of the flow's own run."""
    warns = {}
    for d in sorted(glob.glob(os.path.join(run, "*-openroad-stapostpnr")))[-1:]:
        for cr in glob.glob(os.path.join(d, "*", "checks.rpt")):
            for ln in open(cr, errors="replace"):
                mm = re.match(r"Warning: There (?:are|is) (\d+) (.+?)\.?$", ln.strip())
                if mm:
                    warns[mm.group(2)] = max(warns.get(mm.group(2), 0), int(mm.group(1)))
    return warns

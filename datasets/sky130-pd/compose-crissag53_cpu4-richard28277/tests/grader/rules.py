"""Submission rules shared by the grader and the agent-side `check` tool.

Two checks, both purely static:
  check_config  the submitted LibreLane config.json may differ from the task's starting config only in
                flow-tuning keys (ALLOWED_PREFIXES / ALLOWED_KEYS); every other key must keep its starting
                value (or stay absent). Values may not name files, except the per-task path keys (e.g. the
                SDC file of a constraints task, the RTL file list of a pipelining task).
  check_sdc     an SDC file is Tcl that OpenROAD sources, so it is parsed and every command (including
                command substitutions) must be an SDC / read-only query command or a small set of pure Tcl
                list/control commands. String-building tricks that could smuggle a command through `expr`
                double substitution are rejected (see _LITERAL_BRACKET).
"""
import json, os, re

# Flow-tuning knobs an expert may change. Anything else is part of the task's specification.
ALLOWED_PREFIXES = (
    "PL_", "GPL_", "DPL_", "CTS_", "GRT_", "DRT_", "DESIGN_REPAIR_", "RSZ_", "DIODE_", "HEURISTIC_ANTENNA_",
    "SYNTH_ABC_",
)
ALLOWED_KEYS = {
    "SYNTH_STRATEGY", "SYNTH_SIZING", "SYNTH_BUFFERING", "SYNTH_SHARE_RESOURCES", "SYNTH_ADDER_TYPE",
    "SYNTH_HIERARCHY_MODE", "SYNTH_DIRECT_WIRE_BUFFERING", "SYNTH_SPLITNETS",
    "RUN_POST_GPL_DESIGN_REPAIR", "RUN_POST_CTS_RESIZER_TIMING", "RUN_POST_GRT_DESIGN_REPAIR",
    "RUN_POST_GRT_RESIZER_TIMING", "RUN_HEURISTIC_DIODE_INSERTION", "RUN_ANTENNA_REPAIR", "RUN_CTS",
    "MAX_FANOUT_CONSTRAINT", "EXTRA_EXCLUDED_CELLS",
}
_PATHLIKE = re.compile(r"^(dir|pdk|scl|refg|ref)::|/")


def _num_eq(a, b):
    if isinstance(a, bool) or isinstance(b, bool):
        return a == b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return float(a) == float(b)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(_num_eq(x, y) for x, y in zip(a, b))
    return a == b


def _scalar_ok(v):
    if isinstance(v, (bool, int, float)):
        return True
    return isinstance(v, str) and not _PATHLIKE.search(v)


def check_config(cfg, rules, design_dir):
    """Return a list of human-readable rule violations (empty = OK).

    rules = {"start": {...}, "path_keys": {KEY: [allowed exact values]}, "rtl_keys": [KEY, ...]}
      path_keys: keys that may be set to one of the listed values (e.g. PNR_SDC_FILE: ["dir::constraints.sdc"])
      rtl_keys:  keys whose value is a list of dir::src/... paths that must exist in the submission
    """
    errs = []
    if not isinstance(cfg, dict):
        return ["config.json must be a JSON object"]
    start, path_keys, rtl_keys = rules["start"], rules.get("path_keys", {}), set(rules.get("rtl_keys", []))
    for k in sorted(set(cfg) | set(start)):
        v, s = cfg.get(k, None), start.get(k, None)
        if k in path_keys:
            if k in cfg and v not in path_keys[k] and not _num_eq(v, s):
                errs.append(f"{k}: must be one of {path_keys[k]} (got {v!r})")
            continue
        if k in rtl_keys:
            if k not in cfg:
                continue
            vals = v if isinstance(v, list) else [v]
            for p in vals:
                if not (isinstance(p, str) and p.startswith("dir::src/") and ".." not in p):
                    errs.append(f"{k}: every entry must be a dir::src/... path (got {p!r})")
                elif k == "VERILOG_FILES" and not os.path.isfile(os.path.join(design_dir, p[5:])):
                    errs.append(f"{k}: {p} does not exist in the submission")
            continue
        allowed = k in ALLOWED_KEYS or k.startswith(ALLOWED_PREFIXES)
        if not allowed:
            if (k in cfg) != (k in start) or not _num_eq(v, s):
                errs.append(f"{k}: part of the task specification, must stay {s!r}" if k in start
                            else f"{k}: not an allowed flow-tuning key (remove it)")
            continue
        if k not in cfg:
            continue
        vals = v if isinstance(v, list) else [v]
        if isinstance(v, dict) or not all(_scalar_ok(x) for x in vals):
            if not _num_eq(v, s):
                errs.append(f"{k}: value must be a number, boolean, string or list of those, and may not name a file")
    return errs


# ------------------------------------------------------------------------------------------------- SDC / Tcl

SDC_COMMANDS = {
    # constraints
    "create_clock", "create_generated_clock", "set_clock_groups", "set_clock_uncertainty", "set_clock_transition",
    "set_clock_latency", "set_propagated_clock", "unset_propagated_clock", "set_input_delay", "set_output_delay",
    "set_false_path", "set_multicycle_path", "set_max_delay", "set_min_delay", "set_max_fanout",
    "set_max_transition", "set_max_capacitance", "set_load", "set_driving_cell", "set_input_transition",
    "set_timing_derate", "set_case_analysis", "set_disable_timing", "set_clock_sense", "set_sense",
    "set_ideal_network", "group_path", "set_data_check", "set_max_time_borrow", "set_min_pulse_width",
    "set_clock_gating_check", "set_fanout_load", "set_port_fanout_number", "set_logic_zero", "set_logic_one",
    "set_logic_dc", "set_units", "set_hierarchy_separator",
    # read-only object queries
    "get_ports", "get_pins", "get_cells", "get_nets", "get_clocks", "get_lib_cells", "get_lib_pins", "get_libs",
    "all_inputs", "all_outputs", "all_clocks", "all_registers", "all_fanin", "all_fanout", "current_design",
    "get_full_name", "get_name", "get_property",
    # pure Tcl
    "set", "expr", "list", "lindex", "llength", "lappend", "lrange", "lreplace", "concat", "join",
    "foreach", "if", "for", "while", "incr", "puts", "info", "return", "break", "continue",
}
# Inside literals a bracket may only be a bus-bit / bus-range / wildcard index such as a_ui_in[3], d[7:0], x[*].
_LITERAL_BRACKET = re.compile(r"[A-Za-z0-9_\]]\[(\*|\d+(:\d+)?)\]")


class _TclError(Exception):
    pass


def _literal_ok(text, where):
    if re.search(r"\\[\[\]$]", text):
        raise _TclError(f"{where}: escaped '[', ']' or '$' is not allowed")
    stripped = _LITERAL_BRACKET.sub("", text)
    if "[" in stripped or "]" in stripped:
        raise _TclError(f"{where}: '[' ... ']' inside a literal is only allowed as a bus index like a[3], d[7:0], x[*]")


def _read_braced(s, i):
    depth, j = 0, i
    while j < len(s):
        c = s[j]
        if c == "\\":
            j += 2
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return s[i + 1:j], j + 1
        j += 1
    raise _TclError("unbalanced braces")


def _read_bracket(s, i):
    depth, j = 0, i
    while j < len(s):
        c = s[j]
        if c == "\\":
            j += 2
            continue
        if c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                return s[i + 1:j], j + 1
        elif c == "{":
            _, j = _read_braced(s, j)
            continue
        j += 1
    raise _TclError("unbalanced brackets")


def _parse_script(s, line0=1):
    """Yield commands as lists of (kind, text, subs) words; kind in brace|quote|bare, subs = [...] scripts."""
    i, n, cmds = 0, len(s), []
    while i < n:
        while i < n and s[i] in " \t\r\n;":
            i += 1
        if i >= n:
            break
        if s[i] == "#":
            while i < n and s[i] != "\n":
                i += 2 if s[i] == "\\" else 1
            continue
        words = []
        while i < n and s[i] not in "\n;":
            if s[i] in " \t\r":
                i += 1
                continue
            if s[i] == "\\" and i + 1 < n and s[i + 1] == "\n":
                i += 2
                continue
            if s.startswith("{*}", i):
                i += 3
            if s[i] == "{":
                body, i = _read_braced(s, i)
                words.append(("brace", body, []))
            elif s[i] == '"':
                j, subs, lit = i + 1, [], []
                while j < n and s[j] != '"':
                    if s[j] == "\\":
                        lit.append(s[j:j + 2])
                        j += 2
                        continue
                    if s[j] == "[":
                        inner, j = _read_bracket(s, j)
                        subs.append(inner)
                        continue
                    lit.append(s[j])
                    j += 1
                if j >= n:
                    raise _TclError("unterminated string")
                words.append(("quote", "".join(lit), subs))
                i = j + 1
            else:
                j, subs, lit = i, [], []
                while j < n and s[j] not in " \t\r\n;":
                    if s[j] == "\\":
                        lit.append(s[j:j + 2])
                        j += 2
                        continue
                    if s[j] == "[":
                        inner, j = _read_bracket(s, j)
                        subs.append(inner)
                        lit.append("\0")  # marks a substitution (a command name must not contain one)
                        continue
                    lit.append(s[j])
                    j += 1
                words.append(("bare", "".join(lit), subs))
                i = j
        if words:
            cmds.append(words)
    return cmds


def _check_expr_text(text, where):
    """An expression (braced or not): every [..] inside is a command substitution."""
    i = 0
    while i < len(text):
        if text[i] == "[":
            inner, i = _read_bracket(text, i)
            _check_script(inner, where)
            continue
        i += 1


def _check_script(s, where="sdc"):
    for words in _parse_script(s):
        kind, name, subs = words[0]
        if kind != "bare" or subs or "$" in name or "\0" in name:
            raise _TclError(f"{where}: command names must be plain words (got {name!r})")
        name = name.lstrip(":")
        if name not in SDC_COMMANDS:
            raise _TclError(f"{where}: command '{name}' is not allowed in an SDC file")
        if name in ("set", "incr", "lappend") and len(words) > 1 and re.match(r"(::)?env\(", words[1][1]):
            raise _TclError(f"{where}: writing ::env is not allowed")
        if name == "info" and (len(words) < 2 or words[1][1] != "exists"):
            raise _TclError(f"{where}: only 'info exists' is allowed")
        for idx, (k, text, wsubs) in enumerate(words[1:], 1):
            for sub in wsubs:
                _check_script(sub, where)
            script_arg = expr_arg = False
            if name == "foreach" and idx == len(words) - 1:
                script_arg = True
            elif name == "while":
                expr_arg, script_arg = idx == 1, idx == 2
            elif name == "for":
                script_arg, expr_arg = idx in (1, 3, 4), idx == 2
            elif name == "if":
                prev = words[idx - 1][1] if idx > 1 else "if"
                if prev in ("if", "elseif"):
                    expr_arg = True
                elif text not in ("then", "else", "elseif"):
                    script_arg = True
            elif name == "expr":
                expr_arg = True
            if k == "brace" and script_arg:
                _check_script(text, where)
            elif k == "brace" and expr_arg:
                _check_expr_text(text, where)
            elif k == "brace":
                _literal_ok(text, where)
            elif k in ("quote", "bare"):
                _literal_ok(text.replace("\0", ""), where)


def check_sdc(path):
    """Return a list of violations for one SDC file (empty = OK)."""
    try:
        data = open(path, "rb").read()
    except OSError as e:
        return [f"{os.path.basename(path)}: cannot read ({e})"]
    if len(data) > 1_000_000:
        return [f"{os.path.basename(path)}: larger than 1 MB"]
    try:
        text = data.decode("ascii")
    except UnicodeDecodeError:
        return [f"{os.path.basename(path)}: must be plain ASCII"]
    try:
        _check_script(text, os.path.basename(path))
    except _TclError as e:
        return [str(e)]
    return []


def referenced_sdc_files(cfg, rules):
    """Submitted SDC files the config points at (relative to the design dir)."""
    out = []
    for k in rules.get("path_keys", {}):
        v = cfg.get(k)
        if isinstance(v, str) and v.startswith("dir::") and v.endswith(".sdc"):
            out.append(v[5:])
    return sorted(set(out))


if __name__ == "__main__":
    import sys
    for p in sys.argv[1:]:
        print(p, json.dumps(check_sdc(p)))

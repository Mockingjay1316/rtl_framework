#!/usr/bin/env python3
"""Convert finished rtlbench tasks (datasets/sky130-pd/<task>) into the release layout (a copy; sources untouched).

Release layout of one task (Harbor task directory):
  starter/                 the agent's starting /work, organized by kind:
    config.json            LibreLane flow configuration
    rtl/                   Verilog sources                         (was src/)
    tb/                    cocotb testbenches (compose tasks)      (was test/)
    constraints/           constraints.sdc placeholder (compose tasks; the agent writes the SDC there)
    floorplan/             Tiny Tapeout tile DEF template          (was tt_def/)
    docs/info.yaml         Tiny Tapeout project description        (was info.yaml)
    licenses/              upstream license files                  (LICENSE was at the top)
  environment/
    Dockerfile             agent image: toolchain stage (same in every task, so Docker builds it once) + starter/ -> /work
                           + libs/ -> /opt/task
    docker-compose.yaml    Harbor override: build context = the task folder (starter/ is outside environment/)
    Dockerfile.dockerignore  keeps everything except starter/ and environment/libs/ out of the build context
    libs/                  helper commands and libraries, -> /opt/task   (was tools/)
  instruction.md, task.toml, README.md, solution/, tests/   (paths rewritten to the new layout)

Every design copy (starter/, tests/hidden/design/, libs/original/) gets the same layout, and every path that names a
design file (config.json values, task.json / spec.json, solutions, testbench Makefiles, instructions, README) is
rewritten. Both Dockerfiles build the toolchain themselves from images/sky130-eda/Dockerfile's recipe (public, pinned
sources), so a task needs no prebuilt image. The release is self-contained: READMEs keep the upstream project
links but no paths into this repository. The validation records (validation*.json) are kept as records of the
same files in the earlier layout, and the README says so; adapter/validate.py --publish re-validates a task in the
release layout and rewrites its record.

usage: adapter/publish.py --out ~/research/rtl_publish <task dir> [<task dir> ...] [--force]
"""
import argparse, json, os, re, shutil, sys

ADAPTER = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ADAPTER)
from families.common import BASE_IMAGE, VALIDATION_BEGIN, VALIDATION_END  # noqa: E402

REPO = os.path.dirname(ADAPTER)
TOOLCHAIN_RECIPE = os.path.join(REPO, "images", "sky130-eda", "Dockerfile")
TT_CSV = os.path.join(REPO, "research", "task_supply", "data", "tt_sky130_projects_full.csv")
VALIDATION_BEGIN_PUB = "<!-- validation:begin -->"


# ------------------------------------------------------------------------------------------------ path mapping

def remap(rel):
    """Design-relative path in the old layout -> the new layout."""
    parts = rel.split("/")
    top, rest = parts[0], parts[1:]
    if top == "src":
        return "/".join(["rtl"] + rest)
    if top == "test":
        return "/".join(["tb"] + rest)
    if top == "tt_def":
        return "/".join(["floorplan"] + rest)
    if rel == "info.yaml":
        return "docs/info.yaml"
    if rel == "LICENSE":
        return "licenses/LICENSE"
    if rel == "constraints.sdc":
        return "constraints/constraints.sdc"
    if rel == "config.json" or top == "licenses":
        return rel
    raise ValueError(f"no mapping for design path {rel!r}")


def remap_value(v):
    if isinstance(v, list):
        return [remap_value(x) for x in v]
    if isinstance(v, str) and v.startswith("dir::"):
        return "dir::" + remap(v[5:])
    assert not (isinstance(v, str) and "dir::" in v), v
    return v


def remap_cfg(cfg):
    return {k: remap_value(v) for k, v in cfg.items()}


# ------------------------------------------------------------------------------------------------ file helpers

def load_json(p):
    txt = open(p).read()
    obj = json.loads(txt)
    for ea in (True, False):  # reproduce the source's own formatting
        if json.dumps(obj, indent=1, ensure_ascii=ea) + ("\n" if txt.endswith("\n") else "") == txt:
            return obj, {"ensure_ascii": ea, "nl": txt.endswith("\n")}
    raise ValueError(f"{p}: unexpected JSON formatting")


def dump_json(p, obj, fmt):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "w").write(json.dumps(obj, indent=1, ensure_ascii=fmt["ensure_ascii"]) + ("\n" if fmt["nl"] else ""))


def copy_file(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)


def replace_once(txt, old, new, where, count=1):
    n = txt.count(old)
    if n != count:
        raise ValueError(f"{where}: expected {count} occurrence(s) of {old!r}, found {n}")
    return txt.replace(old, new)


def replace_flex(txt, old, new, where):
    """replace_once, but any run of whitespace in old also matches a line break (README text is wrapped)."""
    pat = re.compile(r"\s+".join(re.escape(w) for w in old.split()))
    ms = list(pat.finditer(txt))
    if len(ms) != 1:
        raise ValueError(f"{where}: expected 1 occurrence of {old!r}, found {len(ms)}")
    m = ms[0]
    if "\n" in m.group(0) and "\n" not in new:  # keep the line break at the same word if it was there
        words, mw = new.split(" "), m.group(0)
        brk = len(mw[:mw.index("\n")].split())
        if 0 < brk < len(words):
            new = " ".join(words[:brk]) + "\n  " + " ".join(words[brk:])
    return txt[:m.start()] + new + txt[m.end():]


def placeholder_sdc(top):
    return (f"# Timing constraints for `{top}`: write them here (see the Specification in instruction.md).\n"
            "# The flow uses this file once config.json sets PNR_SDC_FILE and SIGNOFF_SDC_FILE to\n"
            "# \"dir::constraints/constraints.sdc\"; until then it applies LibreLane's single-clock default.\n")


def copy_design(src, dst, family):
    """Copy one design directory (workspace / hidden design / original) into the new layout."""
    for root, dirs, files in os.walk(src):
        dirs.sort()
        for f in sorted(files):
            p = os.path.join(root, f)
            assert not os.path.islink(p), p
            rel = os.path.relpath(p, src)
            q = os.path.join(dst, remap(rel))
            if rel == "config.json":
                cfg, fmt = load_json(p)
                dump_json(q, remap_cfg(cfg), fmt)
                continue
            copy_file(p, q)
            if family == "compose" and rel.startswith("test/") and f == "Makefile":
                txt = open(q).read()
                if txt.startswith("# Generated: runs the block's own cocotb test") or rel == "test/fifo/Makefile":
                    open(q, "w").write(replace_once(txt, "SRC_DIR = $(PWD)/../../src\n", "SRC_DIR = $(PWD)/../../rtl\n", q))
    if family == "compose":
        top = json.load(open(os.path.join(src, "config.json")))["DESIGN_NAME"]
        p = os.path.join(dst, "constraints", "constraints.sdc")
        assert not os.path.exists(p), p
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "w").write(placeholder_sdc(top))


def remap_spec(spec):
    s = json.loads(json.dumps(spec))
    s["editable"] = [remap(x) for x in s["editable"]]
    s["editable_dirs"] = [remap(x) for x in s.get("editable_dirs", [])]
    cr = s["config_rules"]
    cr["start"] = remap_cfg(cr["start"])
    cr["path_keys"] = {k: [remap_value(v) for v in vs] for k, vs in cr.get("path_keys", {}).items()}
    if "tests" in s.get("gl", {}):
        s["gl"]["tests"] = [remap(t) for t in s["gl"]["tests"]]
    return s


def patch_lib(path):
    """Grader / helper library files: the only layout-dependent literals are in rules.py and a runner.py docstring."""
    name = os.path.basename(path)
    txt = open(path).read()
    if name == "rules.py":
        assert txt.count("dir::src/") == 3, path
        txt = txt.replace("dir::src/", "dir::rtl/")
        txt = replace_once(txt, '["dir::constraints.sdc"]', '["dir::constraints/constraints.sdc"]', path)
    elif name == "runner.py":
        txt = replace_once(txt, 'e.g. "test" or "test/a"', 'e.g. "tb" or "tb/a"', path)
    open(path, "w").write(txt)


# ------------------------------------------------------------------------------------------------ texts

def toolchain_stage():
    """The toolchain recipe (images/sky130-eda/Dockerfile) as the first part of a task Dockerfile: its instructions
    unchanged (so Docker's cache is shared by every task and by the earlier prebuilt image), the final stage named
    `toolchain`."""
    txt = open(TOOLCHAIN_RECIPE).read()
    assert txt.startswith("# syntax=docker/dockerfile:1\n")
    body = txt[len("# syntax=docker/dockerfile:1\n"):]
    body = replace_once(body, "\nFROM ${UBUNTU_IMAGE}\n", "\nFROM ${UBUNTU_IMAGE} AS toolchain\n", TOOLCHAIN_RECIPE)
    return body.rstrip("\n") + "\n"


def agent_dockerfile():
    return ("# syntax=docker/dockerfile:1\n"
            "# Agent image of this task, in two parts:\n"
            "#   1. the toolchain (LibreLane 3.0.17 + SKY130A), built from public, pinned sources; this part is the same in\n"
            "#      every task of the benchmark and in tests/Dockerfile, so Docker builds it once and reuses it;\n"
            "#   2. this task: helper libraries (environment/libs -> /opt/task) and starter files (starter -> /work).\n"
            "# The build context is the task folder (environment/docker-compose.yaml); environment/Dockerfile.dockerignore\n"
            "# keeps solution/ and tests/ out of the build.\n"
            "# ==== 1. toolchain ====\n" + toolchain_stage() +
            "\n# ==== 2. this task ====\n"
            "FROM toolchain\n"
            "COPY environment/libs/ /opt/task/\n"
            "COPY starter/ /work/\n"
            "RUN chown -R agent:agent /work && chmod -R a+rX,a-w /opt/task && chmod 755 /opt/task/bin/*\n"
            "ENV PATH=/opt/task/bin:$PATH _OPENLANE_MAX_CORES=4\n"
            "WORKDIR /work\n")


def verifier_dockerfile():
    return ("# syntax=docker/dockerfile:1\n"
            "# Verifier image of this task: the same toolchain stage as environment/Dockerfile (built once, shared), then\n"
            "# the grader and the hidden files, readable by root only.\n"
            "# ==== 1. toolchain ====\n" + toolchain_stage() +
            "\n# ==== 2. this task ====\n"
            "FROM toolchain\n"
            "COPY . /tests/\n"
            "RUN chown -R root:root /tests && chmod -R go-rwx /tests\n"
            "ENV _OPENLANE_MAX_CORES=4\n")


COMPOSE_YAML = """# Harbor merges this into its own compose file for the agent container: build environment/Dockerfile with the
# task folder as context, because the starter files (starter/) live next to environment/, not inside it.
services:
  main:
    build:
      context: ..
      dockerfile: environment/Dockerfile
"""

DOCKERIGNORE = """# Build context = the task folder; only these two directories are needed (solution/ and tests/ stay out).
*
!starter
!environment/libs
"""

WORKSPACE_SECTION = {
    "closure": """## Your workspace (`/work`)
- `config.json`: the LibreLane flow configuration (the file you change)
- `rtl/`: the design's Verilog sources
- `floorplan/`: the Tiny Tapeout tile template (die, pins, power grid) that `config.json` points at
- `docs/info.yaml`: the Tiny Tapeout project description; `licenses/`: the design's license
- `runs/`: created by `flow`, one directory per run tag

""",
    "compose": """## Your workspace (`/work`)
- `config.json`: the LibreLane flow configuration
- `rtl/`: the macro (`cx_top.v`, `cx_async_fifo.v`) and the two blocks' sources (`a/`, `b/`)
- `tb/`: cocotb testbenches of block A (`a/`), block B (`b/`) and the FIFO (`fifo/`)
- `constraints/constraints.sdc`: an empty placeholder for your SDC
- `licenses/`: the blocks' licenses
- `runs/`: created by `flow`, one directory per run tag

""",
    "pipeline": """## Your workspace (`/work`)
- `config.json`: the LibreLane flow configuration
- `rtl/`: the design's Verilog sources (yours to change)
- `floorplan/`: the Tiny Tapeout tile template (die, pins, power grid) that `config.json` points at
- `docs/info.yaml`: the Tiny Tapeout project description; `licenses/`: the design's license
- `runs/`: created by `flow`, one directory per run tag

""",
}

INSTRUCTION_EDITS = {
    "closure": [
        ("sources in `/work/src`", "sources in `/work/rtl`"),
        ("pin template (`tt_def/`)", "pin template (`floorplan/`)"),
    ],
    "compose": [
        ("a FIFO test pass in `/work/test`)", "a FIFO test pass in `/work/tb`)"),
        ("- `/work/constraints.sdc` (create it) and point", "- `/work/constraints/constraints.sdc` (an empty placeholder now) and point"),
        ('with the value `"dir::constraints.sdc"`', 'with the value `"dir::constraints/constraints.sdc"`'),
        ("copies your `config.json` and `constraints.sdc` into", "copies your `config.json` and `constraints/constraints.sdc` into"),
        ("- RTL tests: `cd /work/test/a &&", "- RTL tests: `cd /work/tb/a &&"),
    ],
    "pipeline": [
        ("(kept read-only in `/opt/task/original/src`)", "(kept read-only in `/opt/task/original/rtl`)"),
        ("- Anything under `/work/src` (add,", "- Anything under `/work/rtl` (add,"),
        ("pin template (`tt_def/`)", "pin template (`floorplan/`)"),
        ("The grader takes your `src/` and `config.json`", "The grader takes your `rtl/` and `config.json`"),
        ("(lists of `dir::src/...` paths)", "(lists of `dir::rtl/...` paths)"),
    ],
}

LAYOUT_NOTE = {
    "closure": """- `starter/` is the agent's `/work` at the start: `config.json`, `rtl/` (sources), `floorplan/` (tile DEF
  template), `docs/info.yaml` and `licenses/`. `tests/hidden/design/` is an identical pristine copy the grader
  rebuilds from. `environment/libs/` becomes `/opt/task` (helper commands, grader library, public `task.json`,
  `reference.sdc`).
- `environment/docker-compose.yaml` makes the task folder the image's build context, so `environment/Dockerfile`
  can copy `starter/`; `environment/Dockerfile.dockerignore` keeps `solution/` and `tests/` out of the build.""",
    "compose": """- `starter/` is the agent's `/work` at the start: `config.json`, `rtl/` (macro and both blocks), `tb/` (cocotb
  tests `a/`, `b/`, `fifo/`), `constraints/constraints.sdc` (an empty placeholder) and `licenses/`.
  `tests/hidden/design/` is an identical pristine copy the grader rebuilds from. `environment/libs/` becomes
  `/opt/task`.
- `environment/docker-compose.yaml` makes the task folder the image's build context, so `environment/Dockerfile`
  can copy `starter/`; `environment/Dockerfile.dockerignore` keeps `solution/` and `tests/` out of the build.""",
    "pipeline": """- `starter/` is the agent's `/work` at the start: `config.json`, `rtl/` (sources), `floorplan/` (tile DEF
  template), `docs/info.yaml` and `licenses/`. `tests/hidden/design/` is an identical pristine copy (it is also the
  reference for the equivalence checks). `environment/libs/` becomes `/opt/task`: helper commands, grader
  library, public `task.json`, `reference.sdc`, and `original/` (read-only original RTL, same layout).
- `environment/docker-compose.yaml` makes the task folder the image's build context, so `environment/Dockerfile`
  can copy `starter/`; `environment/Dockerfile.dockerignore` keeps `solution/` and `tests/` out of the build.""",
}

README_EDITS = {
    "all": [
        ("| `nop` | the starting workspace unchanged (Harbor's no-op agent) |", "| `nop` | the starter files unchanged (Harbor's no-op agent) |"),
    ],
    "closure": [],
    "compose": [
        ("`workspace/licenses/`", "`starter/licenses/`"),
        ("overlays only `config.json` and `constraints.sdc`;", "overlays only `config.json` and `constraints/constraints.sdc`;"),
        ("and parses `constraints.sdc` against", "and parses `constraints/constraints.sdc` against"),
        ("`make SIM=icarus GATES=yes` in `test/a`, `test/b`, `test/fifo`", "`make SIM=icarus GATES=yes` in `tb/a`, `tb/b`, `tb/fifo`"),
        ("(`test/a`, `test/b`, `test/fifo`)", "(`tb/a`, `tb/b`, `tb/fifo`)"),
        ("SDC keys only `dir::constraints.sdc`)", "SDC keys only `dir::constraints/constraints.sdc`)"),
        ("and `constraints.sdc` uses only allowed commands", "and `constraints/constraints.sdc` uses only allowed commands"),
        ("The oracle uses the reference SDC itself as `constraints.sdc`", "The oracle uses the reference SDC itself as `constraints/constraints.sdc`"),
        ("| reference SDC as `constraints.sdc` +", "| reference SDC as `constraints/constraints.sdc` +"),
    ],
    "pipeline": [
        ("replaces `src/` with the submitted `src/`", "replaces `rtl/` with the submitted `rtl/`"),
        ("| retimed RTL `src/pipe.v`", "| retimed RTL `rtl/pipe.v`"),
        ("(flow-tuning keys and `dir::src/...` source lists only)", "(flow-tuning keys and `dir::rtl/...` source lists only)"),
    ],
}


def readme_tree(root):
    collapse = {"starter/rtl", "starter/tb", "starter/licenses", "starter/floorplan", "starter/docs",
                "environment/libs/bin", "environment/libs/lib", "environment/libs/original", "tests/hidden/design"}
    out = []

    def walk(d, prefix):
        names = sorted(n for n in os.listdir(os.path.join(root, d) if d else root)
                       if n != "__pycache__" and not n.startswith("validation"))
        for i, n in enumerate(names):
            rel = os.path.join(d, n) if d else n
            isdir = os.path.isdir(os.path.join(root, rel))
            last = i == len(names) - 1
            out.append(prefix + ("└── " if last else "├── ") + n + ("/" if isdir else ""))
            if isdir and rel not in collapse and not re.fullmatch(r"solution/[^/]+/rtl", rel):
                walk(rel, prefix + ("    " if last else "│   "))
    walk("", "")
    return "\n".join(out)


def convert_readme(txt, family, name, dst, meta):
    where = f"{name}/README.md"
    # header: drop the generator command line (scratch paths); the notes it carried are in the text below
    m = re.match(r"# [^\n]*\n\n(`rtlbench/[^`]+` · family \*\*(\w+)\*\*) · generated by `adapter/generate\.py (\w+) "
                 r".*?--out datasets/sky130-pd[^\n]*\n\n## Objective\n", txt, re.S)
    assert m and m.group(2) == m.group(3) == family, where
    i, j = m.start(1), m.end(0) - len("\n\n## Objective\n")
    txt = txt[:i] + m.group(1) + txt[j:]
    for old, new in README_EDITS["all"] + README_EDITS[family]:
        txt = replace_flex(txt, old, new, where)
    if family in ("closure", "pipeline"):
        txt, n = re.subn(r"`LICENSE` and\n  `info\.yaml` (are )?kept in the workspace",
                         lambda m: "`LICENSE` and\n  `info.yaml` " + (m.group(1) or "") + "kept in `starter/licenses/` and `starter/docs/`", txt)
        assert n == 1, where
    # directory structure: new tree + layout notes
    i = txt.index("## Directory structure\n```\n") + len("## Directory structure\n```\n")
    j = txt.index("```\n", i)
    k = txt.index("\n- ", j)
    m = re.compile(r"- `environment/workspace/` is the agent's .*?(?=\n- |\n\n)", re.S).search(txt, k)
    assert m and m.start() == k + 1, where
    txt = txt[:i] + readme_tree(dst) + "\n" + txt[j:m.start()] + LAYOUT_NOTE[family] + txt[m.end():]
    # how to run the oracle and controls
    m = re.compile(r"Run them through Harbor \(from the repository root\):\n```\n.*?```\nor all at once with "
                   r"`python3 adapter/validate\.py [^`]+`\.\n", re.S).search(txt)
    assert m, where
    txt = txt[:m.start()] + ("Run them through Harbor (`harbor run`, from the folder that contains this task):\n```\n"
                             f"harbor run -p {name} -a oracle\n"
                             f"harbor run -p {name} -a nop\n"
                             f"harbor run -p {name} -a oracle --ae SOLUTION=<control>\n```\n") + txt[m.end():]
    # recorded results: the record was made with the same files in the earlier layout; say so
    txt = replace_once(txt, VALIDATION_BEGIN, VALIDATION_BEGIN_PUB, where)
    txt, n = re.subn(r"Validated (\S+) on (.+?) with Harbor 0\.29\.0 \(`adapter/validate\.py`\); base image\n"
                     rf"`{re.escape(BASE_IMAGE)}` = `(sha256:[0-9a-f]+)`\. Raw records: `validation\.json`; Harbor jobs under "
                     r"`jobs/validate/`\n\(not committed\)\.",
                     lambda m: f"Validated {m.group(1)} on {m.group(2)} with Harbor 0.29.0: the oracle twice, Harbor's nop agent and\n"
                     f"every control, each a separate Harbor trial, with toolchain image `{m.group(3)}` (the toolchain stage of the\n"
                     "Dockerfiles, built from the same recipe). The record predates the release: the files were the same, but the\n"
                     "starter files and helper libraries sat in `environment/` (as `workspace/` and `tools/`). Raw records:\n"
                     "`validation.json`.", txt)
    assert n == 1, where
    return recipe_glossary(strip_refs(txt, family, name, meta))


def fc(p):
    """Compile a README pattern; a space in it also matches a line break (README text is wrapped)."""
    return re.compile(p.replace(" ", r"\s+"))


ENV_BULLET = fc(r"- Image `rtlbench/sky130-eda:3\.0\.17-r1` \(built from `images/sky130-eda/Dockerfile`: LibreLane 3\.0\.17, "
                        r"SKY130A\s+`sky130_fd_sc_hd`, Icarus, cocotb 1\.9/2\.0, Yosys, OpenROAD, Magic, Netgen\)\.")
ENV_TEXT = ("- Images built from `environment/Dockerfile` (agent) and `tests/Dockerfile` (verifier). Both start with the same\n"
            "  toolchain stage, built from public, pinned sources: the official LibreLane 3.0.17 image (Yosys, OpenROAD,\n"
            "  OpenSTA, Magic, Netgen, KLayout, Icarus, Verilator), Ubuntu 24.04, cocotb 1.9/2.0 and the SKY130A PDK\n"
            "  (`sky130_fd_sc_hd`). The stage is identical in every task, so Docker builds it once and reuses it; that first\n"
            "  build needs network access and downloads several GB.")
ORDINAL = r"(?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth)"
# (pattern, replacement, families, exactly one match?)
REF_RULES = [
    (ENV_BULLET, ENV_TEXT, "all", True),
    (fc(r" \(`research/task_gen/README\.md` §\d+(?:, \"[^\"]*\")?\)"), "", "all", False),
    (fc(rf"the {ORDINAL} classification round"), "the failure classification", "closure", False),
    (fc(r"Prepared with `research/task_supply/prep_tt_projects\.py`, which writes the\s+LibreLane config TT's own hardening uses"),
     "The starting config is the LibreLane config TT's own hardening uses", "closure", True),
    (fc(r"- Reference SDC: `families/sdc\.py` writes LibreLane 3\.0\.17's `base\.sdc` with this design's values\."),
     "- Reference SDC: LibreLane 3.0.17's `base.sdc` with this design's values.", "closure", True),
    (fc(r"- Classification round \d+: `research/[^`]*` \([^()]*\)\. Recipes that pass: "),
     "- Recipes that pass in the selection runs: ", "closure", False),
    (fc(r"- Classification: `research/[^`]*` \(class \*([\w-]+)\*: ([^)]*)\)\. Follow-up search: `research/[^`]*` \(`[^`]*`: ([^;]*); "
        r"`[^`]*`: ([^)]*)\)\."), r"- Class *\1*: \2. Follow-up recipes: \3, \4.", "closure", False),
    (fc(r"- Classification: `research/[^`]*` \(class \*([\w-]+)\*; recipes that pass: ([^)]*)\)\."),
     r"- Class *\1*; recipes that pass in the selection runs: \2.", "closure", False),
    (fc(r"- Clock-tightening search: `research/[^`]*` \(`tighten_map\.json`, `tighten_plan\.json`: zero-wire bounds per clock; "
        r"`[^`]*`, `[^`]*`: real flows of"), "- Clock-tightening search (zero-wire bounds per clock; real flows of", "closure", False),
    (fc(r", `research/[^`]*`\)"), ")", "closure", False),
    (fc(r" \(`research/[^`]*`\)"), "", "closure", False),
    (fc(r"- Composed with `research/task_gen/compose/compose\.py` \("), "- Composed by the task generator (", "compose", True),
    (fc(r"writes `ref/ref\.sdc` from the\s+per-pin domain map\); (?:search records `research/[^`]*` \([^()]*\)|pilot results "
        r"`research/[^`]*`)\."),
     "writes the reference SDC `tests/hidden/ref.sdc` from the per-pin domain map).", "compose", True),
    (fc(r" \(`gl_power_wires` in compose\.py\)"), "", "compose", True),
    (fc(r"prepared with `research/task_supply/prep_tt_projects\.py`; the only config\s+change is"),
     "with the LibreLane config TT's own hardening uses; the only config change is", "pipeline", True),
    (fc(r"- Oracle RTL `solution/oracle/src/pipe\.v`: `research/task_gen/pipeline/make_oracle\.py <design> <out> (\d)`\s+"
                r"\(Yosys `dfflegalize` \+ ABC `retime -M 4`; flattened netlist-style Verilog\)\."),
     r"- Oracle RTL `solution/oracle/rtl/pipe.v`: generated with Yosys (\1 output register stages, `dfflegalize`, ABC\n"
     r"  `retime -M 4`); flattened netlist-style Verilog.", "pipeline", True),
    (fc(r"The oracle is generated, not hand-written: `make_oracle\.py` wraps"),
     "The oracle is generated, not hand-written: a script wraps", "pipeline", True),
    (fc(r"\n- Bound and flow results: `research/[^\n]*(?:\n  [^\n]*)*"), "", "pipeline", True),
]
# What must not be left in a release README.
FORBIDDEN = re.compile(r"rtl_framework|research/|adapter/|images/|families/|\.jsonl|\.tsv|compose\.py|make_oracle|prep_tt|"
                       r"pipe_search|bound_sta|classification round|Classification round|search records|tt_sky130_projects|"
                       r"solution/oracle/src|solution/\w+/src/|/tmp/")


def strip_refs(txt, family, name, meta):
    where = f"{name}/README.md"
    for pat, new, fams, one in REF_RULES:
        if fams not in ("all", family):
            continue
        txt, n = pat.subn(new, txt)
        if one and n != 1:
            raise ValueError(f"{where}: rule {pat.pattern[:60]!r} matched {n} times")
    if family == "compose":
        a, b = (TT[meta[k]] for k in ("block_a", "block_b"))
        txt = replace_flex(txt, "Repositories and commits: `research/task_supply/data/tt_sky130_projects_full.csv`.",
                           f"Repositories: block A {a[0]} at commit `{a[1]}`; block B {b[0]} at commit `{b[1]}`.", where)
    left = [txt[max(0, m.start() - 80):m.end() + 60] for m in FORBIDDEN.finditer(txt)]
    if left:
        raise ValueError(f"{where}: references left: " + " || ".join(repr(x) for x in left[:3]))
    return txt


GLOSSARY_HEAD = "Recipes named in this README (sets of flow-tuning keys; the exact values are in the solutions' `config.json`):"


def recipe_glossary(txt):
    """Define every library recipe the README names (and the ones their definitions build on), at the end of the
    "Oracle and controls" section. Idempotent."""
    from families.recipes import DOC
    if GLOSSARY_HEAD in txt:
        return txt
    i = txt.index("## Oracle and controls\n")
    j = txt.index("\n## ", i + 1)
    names = set(re.findall(r"\b(R\d|SD\d|D\dR\d)\b", txt)) & set(DOC)
    while True:  # close over the definitions' own references (R4 = R3 + ..., R3 = R1 + ...)
        more = {n for d in names for n in re.findall(r"\b(R\d|SD\d|D\dR\d)\b", DOC[d]) if n in DOC} - names
        if not more:
            break
        names |= more
    if not names:
        return txt
    key = lambda n: ({"R": 0, "S": 1, "D": 2}[n[0]], n)
    block = "\n" + GLOSSARY_HEAD + "\n" + "".join(f"- `{n}`: {DOC[n]}\n" for n in sorted(names, key=key))
    return txt[:j].rstrip("\n") + "\n" + block + txt[j:]


def load_tt():
    import csv
    return {f"{r['shuttle']}__{r['macro']}": (r["repo"], r["commit"]) for r in csv.DictReader(open(TT_CSV))}


TT = load_tt()


# ------------------------------------------------------------------------------------------------ one task

def convert(src, out, force=False):
    name = os.path.basename(src.rstrip("/"))
    family = name.split("-")[0]
    assert family in ("closure", "compose", "pipeline"), name
    dst = os.path.join(out, name)
    if os.path.exists(dst):
        assert force, f"{dst} exists (use --force)"
        assert os.path.isfile(os.path.join(dst, "task.toml")) and os.path.realpath(dst).startswith(os.path.realpath(out) + "/")
        shutil.rmtree(dst)
    os.makedirs(dst)
    E, T, S = (os.path.join(src, d) for d in ("environment", "tests", "solution"))
    assert sorted(os.listdir(E)) == ["Dockerfile", "tools", "workspace"], name
    # starter + environment
    copy_design(os.path.join(E, "workspace"), os.path.join(dst, "starter"), family)
    for root, dirs, files in os.walk(os.path.join(E, "tools")):
        rel_root = os.path.relpath(root, os.path.join(E, "tools"))
        if rel_root == "original" or rel_root.startswith("original/"):
            continue
        for f in files:
            p = os.path.join(root, f)
            rel = os.path.normpath(os.path.join(rel_root, f))
            q = os.path.join(dst, "environment", "libs", rel)
            if rel == "task.json":
                spec, fmt = load_json(p)
                dump_json(q, remap_spec(spec), fmt)
            else:
                copy_file(p, q)
                if rel.startswith("lib/"):
                    patch_lib(q)
    if os.path.isdir(os.path.join(E, "tools", "original")):
        copy_design(os.path.join(E, "tools", "original"), os.path.join(dst, "environment", "libs", "original"), family)
    open(os.path.join(dst, "environment", "Dockerfile"), "w").write(agent_dockerfile())
    open(os.path.join(dst, "environment", "docker-compose.yaml"), "w").write(COMPOSE_YAML)
    open(os.path.join(dst, "environment", "Dockerfile.dockerignore"), "w").write(DOCKERIGNORE)
    old_df = open(os.path.join(E, "Dockerfile")).read()
    assert f"FROM {BASE_IMAGE}\nCOPY tools/ /opt/task/\nCOPY workspace/ /work/\n" in old_df, name
    # tests
    for root, dirs, files in os.walk(T):
        rel_root = os.path.relpath(root, T)
        if rel_root == "hidden/design" or rel_root.startswith("hidden/design/"):
            continue
        for f in files:
            p = os.path.join(root, f)
            rel = os.path.normpath(os.path.join(rel_root, f))
            q = os.path.join(dst, "tests", rel)
            if rel == "spec.json":
                spec, fmt = load_json(p)
                dump_json(q, remap_spec(spec), fmt)
            elif rel == "Dockerfile":
                old = open(p).read()
                assert old.startswith(f"# Verifier image: toolchain image + grader + hidden files, readable by root only.\nFROM {BASE_IMAGE}\nCOPY . /tests/\n"), p
                os.makedirs(os.path.dirname(q), exist_ok=True)
                open(q, "w").write(verifier_dockerfile())
            else:
                copy_file(p, q)
                if rel.startswith("grader/"):
                    patch_lib(q)
    copy_design(os.path.join(T, "hidden", "design"), os.path.join(dst, "tests", "hidden", "design"), family)
    # solutions
    for sol in sorted(os.listdir(S)):
        p = os.path.join(S, sol)
        if sol == "solve.sh":
            txt = open(p).read()
            txt = replace_once(txt, "# Run with: adapter/harbor.sh run -p <task> -a oracle [--ae SOLUTION=<control>]",
                               "# Run with: harbor run -p <task> -a oracle [--ae SOLUTION=<control>]", p)
            q = os.path.join(dst, "solution", "solve.sh")
            os.makedirs(os.path.dirname(q), exist_ok=True)
            open(q, "w").write(txt)
            shutil.copymode(p, q)
            continue
        for root, dirs, files in os.walk(p):
            for f in files:
                fp = os.path.join(root, f)
                rel = os.path.relpath(fp, p)
                q = os.path.join(dst, "solution", sol, remap(rel))
                if rel == "config.json":
                    cfg, fmt = load_json(fp)
                    dump_json(q, remap_cfg(cfg), fmt)
                else:
                    copy_file(fp, q)
    # instruction, task.toml, README
    ins = open(os.path.join(src, "instruction.md")).read()
    for old, new in INSTRUCTION_EDITS[family]:
        ins = replace_once(ins, old, new, f"{name}/instruction.md")
    ins = replace_once(ins, "\n## What you may change\n", "\n" + WORKSPACE_SECTION[family] + "## What you may change\n",
                       f"{name}/instruction.md")
    open(os.path.join(dst, "instruction.md"), "w").write(ins)
    toml = open(os.path.join(src, "task.toml")).read()
    toml = replace_once(toml, "build_timeout_sec = 900.0\n", "# the first build of the toolchain stage downloads and installs it (later builds reuse it)\n"
                        "build_timeout_sec = 3600.0\n", f"{name}/task.toml")
    open(os.path.join(dst, "task.toml"), "w").write(toml)
    for f in ("validation.json", "validation_amd64.json"):  # records of the same files in the earlier layout
        if os.path.exists(os.path.join(src, f)):
            rec, fmt = load_json(os.path.join(src, f))
            for r in rec["runs"]:
                r.pop("job", None)  # Harbor job folders of the source repository, not part of the release
            if rec.get("runner", "").startswith("adapter/direct_grade.py "):
                rec["runner"] = "the task's grader run directly in its verifier image" + rec["runner"][len("adapter/direct_grade.py"):]
            dump_json(os.path.join(dst, f), rec, fmt)
    open(os.path.join(dst, "README.md"), "w").write("")  # listed in the README's own tree
    meta = re.findall(r'^(block_a|block_b) = "([^"]+)"$', toml, re.M)
    readme = convert_readme(open(os.path.join(src, "README.md")).read(), family, name, dst, dict(meta))
    open(os.path.join(dst, "README.md"), "w").write(readme)
    return dst, scan(dst)


# Old-layout names that must not survive anywhere outside the design sources (which are upstream files).
STALE = [r"environment/workspace", r"environment/tools", r"/work/src\b", r"/work/test\b", r"dir::src/", r"dir::tt_def/",
         r"original/src", r"`src/`", r"`test/", r"tt_def/", r"/tmp/claude", r"adapter/harbor\.sh", r"jobs/validate",
         r'"dir::constraints\.sdc"', r"the workspace\b"]


def scan(dst):
    """Return stale old-layout references in the converted task's own (non-upstream) files."""
    hits = []
    for root, dirs, files in os.walk(dst):
        rel_root = os.path.relpath(root, dst)
        if re.match(r"(starter|tests/hidden/design|environment/libs/original)(/(rtl|tb|licenses|docs|floorplan))", rel_root):
            continue  # upstream design files, testbenches and licenses
        for f in files:
            p = os.path.join(root, f)
            try:
                txt = open(p).read()
            except UnicodeDecodeError:
                continue
            for pat in STALE:
                for m in re.finditer(pat, txt):
                    hits.append(f"{os.path.relpath(p, dst)}: {pat} ... {txt[max(0, m.start() - 50):m.end() + 30]!r}")
    return hits


RELEASE_CHECK = "Release check ("


def release_note(readme, check, in_sample):
    """Append (or replace) the release re-validation note at the end of a README's validation section.
    check = {"date", "seed", "n", "by_family": {family: n}}."""
    txt = open(readme).read()
    i, j = txt.index(VALIDATION_BEGIN_PUB) + len(VALIDATION_BEGIN_PUB), txt.index(VALIDATION_END)
    sec = "\n".join(x for x in txt[i:j].rstrip("\n").split("\n") if not x.startswith(RELEASE_CHECK)).rstrip("\n")
    fams = ", ".join(f"{n} {f}" for f, n in check["by_family"].items())
    note = (f"{RELEASE_CHECK}{check['date']}): {check['n']} tasks drawn at random from the release (seed {check['seed']}: {fams}) "
            "were validated again in this layout; every run of every one gave exactly its pre-release values (all reward "
            "keys except wall times). This task was " + ("one of them." if in_sample else "not among them.") +
            (f" {check['cold_build']}" if check.get("cold_build") else ""))
    open(readme, "w").write(txt[:i] + sec + "\n\n" + note + "\n" + txt[j:])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tasks", nargs="+")
    ap.add_argument("--out", required=True)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--release-check", metavar="JSON", help="only add the release re-validation note to the given "
                    "release tasks: JSON = {date, seed, n, by_family, sample: [task names], cold_build: optional sentence}")
    a = ap.parse_args()
    out = os.path.abspath(os.path.expanduser(a.out))
    if a.release_check:
        check = json.load(open(a.release_check))
        for t in a.tasks:
            name = os.path.basename(t.rstrip("/"))
            release_note(os.path.join(out, name, "README.md"), check, name in check["sample"])
        return
    bad = 0
    for t in a.tasks:
        try:
            dst, hits = convert(os.path.abspath(t), out, a.force)
        except (ValueError, AssertionError) as e:
            print("ERROR", os.path.basename(t.rstrip("/")), e)
            bad += 1
            continue
        for h in hits:
            print("STALE", h)
        bad += bool(hits)
        print(f"{os.path.basename(dst)}: converted" + (f", {len(hits)} stale references" if hits else ""), flush=True)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()

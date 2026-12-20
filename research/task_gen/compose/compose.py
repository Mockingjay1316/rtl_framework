#!/usr/bin/env python3
"""Compose two single-clock Tiny Tapeout designs into a two-clock integration macro joined by an async FIFO.

Block A runs on clk_a, block B on clk_b (unrelated clocks). Each block keeps its full TT pin set (prefixed
a_/b_), and an 8-bit async FIFO with its own pins carries data from the A domain to the B domain. Because
we built the clocking, the correct constraints are known by construction: they are the reference SDC.

usage: compose.py <A dir> <B dir> <out dir> [--pa NS] [--pb NS] [--name NAME]
  <A dir>, <B dir>: prepared TT project dirs (config.json, src/, test/ from prep_tt_projects.py)
Writes into <out dir>:
  src/cx_top.v, src/cx_async_fifo.v, src/a/..., src/b/...   (module/package/macro names prefixed a_/b_)
  config.json          starting config: TT flow template, one default clock (what a naive integrator writes)
  ref/ref.sdc          reference constraints (hidden from the agent; the verifier times against these)
  oracle/config.patch.json   keys the oracle adds to config.json (the reference SDC for PnR and signoff)
  test/a, test/b       the blocks' own cocotb tests, testbench rewired to the macro's a_/b_ pins
  test/fifo            a CDC FIFO test written for the generator
  meta.json            provenance, clocks, pin -> domain map, and the clocking spec paragraph for the task
"""
import argparse, json, math, os, re, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))
HDL_EXT = (".v", ".sv", ".vh", ".svh", ".vinc")
TT_PORTS = ["ui_in", "uo_out", "uio_in", "uio_out", "uio_oe", "ena", "clk", "rst_n"]
TT_TEMPLATE = {
    "PL_TARGET_DENSITY_PCT": 60, "PL_RESIZER_HOLD_SLACK_MARGIN": 0.1, "GRT_RESIZER_HOLD_SLACK_MARGIN": 0.05,
    "RUN_LINTER": 1, "LINTER_INCLUDE_PDK_MODELS": 1, "RUN_KLAYOUT_XOR": 0, "RUN_KLAYOUT_DRC": 0,
    "DESIGN_REPAIR_BUFFER_OUTPUT_PORTS": 0, "TOP_MARGIN_MULT": 1, "BOTTOM_MARGIN_MULT": 1,
    "LEFT_MARGIN_MULT": 6, "RIGHT_MARGIN_MULT": 6, "FP_SIZING": "absolute", "GRT_ALLOW_CONGESTION": 1,
    "FP_IO_HLENGTH": 2, "FP_IO_VLENGTH": 2, "FP_PDN_VPITCH": 38.87, "RUN_CTS": 1, "FP_PDN_MULTILAYER": 0,
    "MAGIC_DEF_LABELS": 0, "MAGIC_WRITE_LEF_PINONLY": 1, "VDD_PIN": "VPWR", "GND_PIN": "VGND",
    "RT_MAX_LAYER": "met4",
}
# Keys that change what the RTL means (or need macros); a block whose config sets one is not composed.
# Layout/flow keys from older TT templates are irrelevant: the macro gets its own flow config.
RTL_KEYS = {"VERILOG_DEFINES", "SYNTH_DEFINES", "SYNTH_PARAMETERS", "USE_SLANG", "MACROS", "EXTRA_VERILOG_MODELS",
            "EXTRA_LEFS", "EXTRA_LIBS", "EXTRA_GDS_FILES", "VERILOG_FILES_BLACKBOX", "SYNTH_ELABORATE_ONLY"}
CARRY = {"SYNTH_READ_BLACKBOX_LIB"}  # needed when a block instantiates standard cells directly


class Reject(Exception):
    pass


def hdl_files(src):
    for root, _, files in os.walk(src):
        for f in files:
            if f.endswith(HDL_EXT):
                yield os.path.join(root, f)


def prefix_block(src_dir, dst_dir, prefix, verilog_files):
    """Copy a block's src/ and prefix every module, interface, package and macro name it defines."""
    shutil.copytree(src_dir, dst_dir, ignore=shutil.ignore_patterns(".git", "*.json", "*.md"))
    texts = {f: open(f, errors="replace").read() for f in hdl_files(dst_dir)}
    names, macros = set(), set()
    for t in texts.values():
        t_nc = re.sub(r"//[^\n]*", "", re.sub(r"/\*.*?\*/", "", t, flags=re.S))
        names |= set(re.findall(r"^\s*(?:module|macromodule|interface|package)\s+(?:automatic\s+)?(\w+)", t_nc, re.M))
        macros |= set(re.findall(r"`define\s+(\w+)", t_nc))
    if not names:
        raise Reject("no modules found")
    def rename(code):
        for n in sorted(names, key=len, reverse=True):
            code = re.sub(rf"(?<![\w`$.]){re.escape(n)}\b", prefix + n, code)
        for m in sorted(macros, key=len, reverse=True):
            code = re.sub(rf"(`(?:define|ifdef|ifndef|elsif|undef)\s+){re.escape(m)}\b", rf"\g<1>{prefix}{m}", code)
            code = re.sub(rf"`{re.escape(m)}\b", f"`{prefix}{m}", code)
        return code
    for f, t in texts.items():
        # never touch string literals (include file names, $display text)
        parts = re.split(r'("(?:\\.|[^"\\\n])*")', t)
        open(f, "w").write("".join(p if i % 2 else rename(p) for i, p in enumerate(parts)))
    rel = [os.path.relpath(p.replace("dir::", ""), "src") for p in verilog_files]
    return names, macros, rel


def fix_include_clashes(src):
    """An `include "X"` resolves through the include path, which lists src/a before src/b, so when both blocks have a
    file X, block B's include would pick up A's copy. Point each block's includes of such a file at its own copy
    ("a/X" or "b/X", found through src/ on the include path). Returns whether anything changed; when nothing
    clashes, the composition is the same as before this fix."""
    files = {s: {os.path.relpath(os.path.join(r, f), os.path.join(src, s))
                 for r, _, fs in os.walk(os.path.join(src, s)) for f in fs} for s in "ab"}
    clash, changed = files["a"] & files["b"], False
    for s in "ab":
        for f in hdl_files(os.path.join(src, s)):
            t = open(f, errors="replace").read()
            n = re.sub(r'(`include\s+")([^"]+)"',
                       lambda m: f'{m.group(1)}{s}/{m.group(2)}"' if m.group(2) in clash else m.group(0), t)
            if n != t:
                open(f, "w").write(n)
                changed = True
    return changed


def block_info(d):
    cfg = json.load(open(os.path.join(d, "config.json")))
    bad = {k for k in set(cfg) & RTL_KEYS if cfg[k]}
    if bad:
        raise Reject(f"{os.path.basename(d)}: RTL-affecting config keys: {sorted(bad)}")
    if cfg.get("CLOCK_PORT", "clk") != "clk":
        raise Reject(f"{os.path.basename(d)}: clock port is {cfg.get('CLOCK_PORT')}")
    for f in ("test/test.py", "test/tb.v", "test/Makefile"):
        if not os.path.exists(os.path.join(d, f)):
            raise Reject(f"{os.path.basename(d)}: missing {f}")
    return cfg


def gl_power_wires(tb_text, inst_start):
    """The powered netlist declares VPWR/VGND as inout, which iverilog will not tie to a constant: tie them
    through wires instead (newer TT testbenches already do this)."""
    t = re.sub(r"\.VPWR\s*\(\s*1'b1\s*\)", ".VPWR(gl_vpwr)", tb_text)
    t = re.sub(r"\.VGND\s*\(\s*1'b0\s*\)", ".VGND(gl_vgnd)", t)
    if t == tb_text:
        return tb_text
    decl = "`ifdef GL_TEST\n  wire gl_vpwr = 1'b1;\n  wire gl_vgnd = 1'b0;\n`endif\n  "
    return t[:inst_start] + decl + t[inst_start:]


def rewire_tb(tb_text, old_top, new_top, side):
    """Point the block's own testbench at the macro: rename the instance type, map TT pins to this side's
    prefixed pins, and tie off the other side and the FIFO."""
    m = re.search(rf"\b{re.escape(old_top)}\s+(#\s*\(.*?\)\s*)?(\w+)\s*\(", tb_text, re.S)
    if not m:
        raise Reject("testbench does not instantiate the top module by name")
    start = m.start()
    depth, i = 0, m.end() - 1
    while i < len(tb_text):
        if tb_text[i] == "(": depth += 1
        elif tb_text[i] == ")":
            depth -= 1
            if depth == 0: break
        i += 1
    inst = tb_text[start:i + 1]
    if ".ui_in" not in inst.replace(" ", ""):
        raise Reject("testbench uses positional port connections")
    other = "b" if side == "a" else "a"
    pin = {"ui_in": f"{side}_ui_in", "uo_out": f"{side}_uo_out", "uio_in": f"{side}_uio_in",
           "uio_out": f"{side}_uio_out", "uio_oe": f"{side}_uio_oe", "ena": f"ena_{side}",
           "clk": f"clk_{side}", "rst_n": f"rst_{side}_n"}
    body = re.sub(r"\.\s*(ui_in|uo_out|uio_in|uio_out|uio_oe|ena|clk|rst_n)\b", lambda mm: "." + pin[mm.group(1)],
                  inst[m.end() - start:])
    ties = (f"\n      .clk_{other}(1'b0), .rst_{other}_n(1'b0), .ena_{other}(1'b0), .{other}_ui_in(8'h00),"
            f" .{other}_uio_in(8'h00), .{other}_uo_out(), .{other}_uio_out(), .{other}_uio_oe(),"
            f"\n      .f_wdata(8'h00), .f_push(1'b0), .f_full(), .f_pop(1'b0), .f_rdata(), .f_empty(),")
    new_inst = f"{new_top} {m.group(2)} (" + ties + body
    return gl_power_wires(tb_text[:start] + new_inst + tb_text[i + 1:], start)


TOP_V = """// Auto-generated integration macro: {a} (clk_a domain) + {b} (clk_b domain) + async FIFO A->B.
// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module {top} (
    // ---- domain A: block {a}, clocked by clk_a ----
    input  wire       clk_a,
    input  wire       rst_a_n,
    input  wire       ena_a,
    input  wire [7:0] a_ui_in,
    output wire [7:0] a_uo_out,
    input  wire [7:0] a_uio_in,
    output wire [7:0] a_uio_out,
    output wire [7:0] a_uio_oe,
    // ---- domain B: block {b}, clocked by clk_b ----
    input  wire       clk_b,
    input  wire       rst_b_n,
    input  wire       ena_b,
    input  wire [7:0] b_ui_in,
    output wire [7:0] b_uo_out,
    input  wire [7:0] b_uio_in,
    output wire [7:0] b_uio_out,
    output wire [7:0] b_uio_oe,
    // ---- FIFO from domain A to domain B ----
    input  wire [7:0] f_wdata,   // domain A
    input  wire       f_push,    // domain A
    output wire       f_full,    // domain A
    input  wire       f_pop,     // domain B
    output wire [7:0] f_rdata,   // domain B
    output wire       f_empty    // domain B
);
  {pa}{ta} u_a (.ui_in(a_ui_in), .uo_out(a_uo_out), .uio_in(a_uio_in), .uio_out(a_uio_out), .uio_oe(a_uio_oe),
      .ena(ena_a), .clk(clk_a), .rst_n(rst_a_n));
  {pb}{tb} u_b (.ui_in(b_ui_in), .uo_out(b_uo_out), .uio_in(b_uio_in), .uio_out(b_uio_out), .uio_oe(b_uio_oe),
      .ena(ena_b), .clk(clk_b), .rst_n(rst_b_n));
  cx_async_fifo #(.DW(8), .AW(2)) u_fifo (
      .wclk(clk_a), .wrst_n(rst_a_n), .winc(f_push), .wdata(f_wdata), .wfull(f_full),
      .rclk(clk_b), .rrst_n(rst_b_n), .rinc(f_pop), .rdata(f_rdata), .rempty(f_empty));
endmodule
"""

REF_SDC = """# Reference constraints for {top} (hidden from the agent; the verifier times the final layout against these).
# Two unrelated clocks; every pin belongs to exactly one clock domain; TT flow defaults for everything else.
set PA {pa}
set PB {pb}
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

set in_a  [get_ports {{rst_a_n ena_a a_ui_in[*] a_uio_in[*] f_wdata[*] f_push}}]
set in_b  [get_ports {{rst_b_n ena_b b_ui_in[*] b_uio_in[*] f_pop}}]
set out_a [get_ports {{a_uo_out[*] a_uio_out[*] a_uio_oe[*] f_full}}]
set out_b [get_ports {{b_uo_out[*] b_uio_out[*] b_uio_oe[*] f_rdata[*] f_empty}}]
set_input_delay  [expr 0.2 * $PA] -clock clk_a $in_a
set_input_delay  [expr 0.2 * $PB] -clock clk_b $in_b
set_output_delay [expr 0.2 * $PA] -clock clk_a $out_a
set_output_delay [expr 0.2 * $PB] -clock clk_b $out_b
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]
set_load 0.033442 [all_outputs]
"""

FIFO_TB = """`default_nettype none
`timescale 1ns / 1ps
module tb ();
  initial begin $dumpfile("tb.vcd"); $dumpvars(0, tb); #1; end
  reg clk_a, clk_b, rst_a_n, rst_b_n, push, pop;
  reg [7:0] wdata;
  wire [7:0] rdata;
  wire full, empty;
  {top} user_project (
`ifdef GL_TEST
      .VPWR(1'b1), .VGND(1'b0),
`endif
      .clk_a(clk_a), .rst_a_n(rst_a_n), .ena_a(1'b1), .a_ui_in(8'h00), .a_uio_in(8'h00),
      .a_uo_out(), .a_uio_out(), .a_uio_oe(),
      .clk_b(clk_b), .rst_b_n(rst_b_n), .ena_b(1'b1), .b_ui_in(8'h00), .b_uio_in(8'h00),
      .b_uo_out(), .b_uio_out(), .b_uio_oe(),
      .f_wdata(wdata), .f_push(push), .f_full(full), .f_pop(pop), .f_rdata(rdata), .f_empty(empty));
endmodule
"""

FIFO_TEST = '''# CDC FIFO test for the composition generator. SPDX-License-Identifier: Apache-2.0
import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, with_timeout


async def run(dut, pa, pb, n=96):
    cocotb.start_soon(Clock(dut.clk_a, pa, units="ns").start())
    cocotb.start_soon(Clock(dut.clk_b, pb, units="ns").start())
    dut.push.value = 0; dut.pop.value = 0; dut.wdata.value = 0
    dut.rst_a_n.value = 0; dut.rst_b_n.value = 0
    await ClockCycles(dut.clk_a, 4); await ClockCycles(dut.clk_b, 4)
    dut.rst_a_n.value = 1; dut.rst_b_n.value = 1
    data = [random.randrange(256) for _ in range(n)]
    got = []

    async def writer():
        for x in data:
            while True:
                await FallingEdge(dut.clk_a)
                if int(dut.full.value) == 0:
                    break
            dut.wdata.value = x; dut.push.value = 1
            await FallingEdge(dut.clk_a)
            dut.push.value = 0
            for _ in range(random.randrange(3)):
                await FallingEdge(dut.clk_a)

    async def reader():
        while len(got) < n:
            await FallingEdge(dut.clk_b)
            if int(dut.empty.value) == 0:
                got.append(int(dut.rdata.value)); dut.pop.value = 1
                await FallingEdge(dut.clk_b)
                dut.pop.value = 0
                for _ in range(random.randrange(3)):
                    await FallingEdge(dut.clk_b)

    w = cocotb.start_soon(writer())
    await with_timeout(reader(), 200 * n * max(pa, pb), "ns")
    await w
    assert got == data, f"FIFO order/data mismatch: first diff at {next(i for i,(g,d) in enumerate(zip(got,data)) if g!=d)}"


@cocotb.test()
async def test_fifo_b_slower(dut):
    await run(dut, 10, 17)


@cocotb.test()
async def test_fifo_b_faster(dut):
    await run(dut, 23, 7)
'''

MAKEFILE = """# Generated: runs the block's own cocotb test against the integration macro.
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR = $(PWD)/../../src
PROJECT_SOURCES = {sources}

ifneq ($(GATES),yes)
SIM_BUILD = sim_build/rtl
VERILOG_SOURCES += $(addprefix $(SRC_DIR)/,$(PROJECT_SOURCES))
COMPILE_ARGS += {incs}
else
SIM_BUILD = sim_build/gl
COMPILE_ARGS += -DGL_TEST -DFUNCTIONAL -DUSE_POWER_PINS -DSIM -DUNIT_DELAY=\\#1
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v
VERILOG_SOURCES += $(PWD)/gate_level_netlist.v
endif

VERILOG_SOURCES += $(PWD)/tb.v
TOPLEVEL = tb
{module_var} = test
include $(shell cocotb-config --makefiles)/Makefile.sim
"""


def module_var(test_dir):
    """Keep the cocotb generation the block's testbench was written for: TT's newer template (cocotb 2.x) names
    the test module COCOTB_TEST_MODULES, the older one (cocotb 1.x) MODULE. Test runners pick the cocotb install
    from this name (cocotb 2.x in the image's venv, 1.9 in /opt/cocotb19)."""
    mk = open(os.path.join(test_dir, "Makefile")).read()
    return "COCOTB_TEST_MODULES" if re.search(r"^\s*COCOTB_TEST_MODULES\s*[:?]?=", mk, re.M) else "MODULE"


def die_for(area_um2, util=0.40):
    """Die size for the given standard-cell area at the target utilization, TT-style margins (6 rows L/R)."""
    core = area_um2 / util
    w_core = max(130.0, math.sqrt(core))
    h_core = max(100.0, core / w_core)
    return [0.0, 0.0, round(w_core + 2 * 6 * 2.72 + 4, 2), round(h_core + 2 * 2.72 + 4, 2)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("a"); ap.add_argument("b"); ap.add_argument("out")
    ap.add_argument("--pa", type=float); ap.add_argument("--pb", type=float)
    ap.add_argument("--name")
    ap.add_argument("--area", type=float, help="estimated total std-cell area of A+B (um^2)")
    a = ap.parse_args()
    try:
        ca, cb = block_info(a.a), block_info(b := a.b)
    except Reject as e:
        print(json.dumps({"ok": False, "reason": str(e)})); return 2
    short = lambda d: re.sub(r"\W", "", os.path.basename(d).split("__")[-1].replace("tt_um_", ""))[:12].strip("_")
    # Verilator reserves "__" in identifiers, so never produce one
    name = re.sub(r"_+", "_", a.name or f"cx_{short(a.a)}_{short(b)}")
    out = a.out
    shutil.rmtree(out, ignore_errors=True); os.makedirs(os.path.join(out, "src")); os.makedirs(os.path.join(out, "ref"))
    try:
        na, ma, fa = prefix_block(os.path.join(a.a, "src"), os.path.join(out, "src", "a"), "a_", ca["VERILOG_FILES"])
        nb, mb, fb = prefix_block(os.path.join(b, "src"), os.path.join(out, "src", "b"), "b_", cb["VERILOG_FILES"])
        clash = fix_include_clashes(os.path.join(out, "src"))
        ta, tb = ca["DESIGN_NAME"], cb["DESIGN_NAME"]
        if ta not in na or tb not in nb:
            raise Reject("top module not found among defined modules")
        shutil.copy(os.path.join(HERE, "rtl", "cx_async_fifo.v"), os.path.join(out, "src"))
        open(os.path.join(out, "src", "cx_top.v"), "w").write(
            TOP_V.format(a=ta, b=tb, top=name, pa="a_", pb="b_", ta=ta, tb=tb))
        srcs = ["cx_top.v", "cx_async_fifo.v"] + [f"a/{f}" for f in fa] + [f"b/{f}" for f in fb]
        pa = a.pa or float(ca.get("CLOCK_PERIOD", 20)); pb = a.pb or float(cb.get("CLOCK_PERIOD", 20))
        cfg = dict(TT_TEMPLATE)
        cfg.update({"DESIGN_NAME": name, "VERILOG_FILES": [f"dir::src/{s}" for s in srcs],
                    "VERILOG_INCLUDE_DIRS": ["dir::src/a", "dir::src/b"] + (["dir::src"] if clash else []),
                    "CLOCK_PORT": "clk_a", "CLOCK_PERIOD": pa,
                    "DIE_AREA": die_for(a.area or 15000.0)})
        for k in CARRY:
            if ca.get(k) or cb.get(k):
                cfg[k] = True
        json.dump(cfg, open(os.path.join(out, "config.json"), "w"), indent=1)
        open(os.path.join(out, "ref", "ref.sdc"), "w").write(REF_SDC.format(top=name, pa=pa, pb=pb))
        os.makedirs(os.path.join(out, "oracle"))
        json.dump({"PNR_SDC_FILE": "dir::ref/ref.sdc", "SIGNOFF_SDC_FILE": "dir::ref/ref.sdc"},
                  open(os.path.join(out, "oracle", "config.patch.json"), "w"), indent=1)
        incs = "-I$(SRC_DIR)/a -I$(SRC_DIR)/b" + (" -I$(SRC_DIR)" if clash else "")
        for side, bd, top_old in (("a", a.a, ta), ("b", b, tb)):
            td = os.path.join(out, "test", side)
            shutil.copytree(os.path.join(bd, "test"), td,
                            ignore=shutil.ignore_patterns("sim_build", "results.xml", "*.vcd", "*.fst", "__pycache__"))
            tbt = open(os.path.join(td, "tb.v")).read()
            open(os.path.join(td, "tb.v"), "w").write(rewire_tb(tbt, top_old, name, side))
            mv = module_var(td)
            open(os.path.join(td, "Makefile"), "w").write(MAKEFILE.format(sources=" ".join(srcs), incs=incs,
                                                                          module_var=mv))
        fd = os.path.join(out, "test", "fifo"); os.makedirs(fd)
        ft = FIFO_TB.format(top=name)
        open(os.path.join(fd, "tb.v"), "w").write(gl_power_wires(ft, ft.index(name + " user_project")))
        open(os.path.join(fd, "test.py"), "w").write(FIFO_TEST)
        open(os.path.join(fd, "Makefile"), "w").write(MAKEFILE.format(sources=" ".join(srcs), incs=incs,
                                                                      module_var="MODULE"))
    except Reject as e:
        print(json.dumps({"ok": False, "reason": str(e)})); return 2
    spec = (f"`{name}` integrates two blocks. Block A ({ta}) runs on `clk_a` at {pa:g} ns. Block B ({tb}) runs on "
            f"`clk_b` at {pb:g} ns. The two clocks come from unrelated sources. Every `a_*` pin, `rst_a_n`, `ena_a`, "
            f"`f_wdata`, `f_push` and `f_full` belongs to the `clk_a` domain; every `b_*` pin, `rst_b_n`, `ena_b`, "
            f"`f_pop`, `f_rdata` and `f_empty` belongs to the `clk_b` domain. Data crosses between the domains only "
            f"through `u_fifo` (gray-coded pointers, two-flop synchronizers). External logic launches inputs and "
            f"captures outputs with 20% of the owning clock's period.")
    meta = {"name": name, "a": os.path.basename(a.a), "b": os.path.basename(b), "a_top": ta, "b_top": tb,
            "pa": pa, "pb": pb, "die": cfg["DIE_AREA"], "sources": srcs, "spec": spec}
    json.dump(meta, open(os.path.join(out, "meta.json"), "w"), indent=1)
    print(json.dumps({"ok": True, **{k: meta[k] for k in ("name", "a", "b", "pa", "pb", "die")}}))
    return 0


if __name__ == "__main__":
    sys.exit(main())

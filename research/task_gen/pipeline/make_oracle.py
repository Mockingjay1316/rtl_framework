#!/usr/bin/env python3
"""Pipelining oracle by construction: add L output register stages to a TT block, then let ABC retime them
into the logic (delay-oriented retiming). The result computes exactly the original outputs delayed by L
cycles, with the registers placed to minimize logic depth: a proof that "close timing at P with latency L"
is feasible, without anyone hand-pipelining the design.

Also writes the naive alternative (register inputs and outputs, no retiming) used to show that the task
needs real pipelining at the chosen clock.

--iret: register the inputs (one stage, kept fixed), add L-1 output stages and retime only those. Retiming
all L stages balances AIG depth from the pins, which ignores the I/O delays and the fanout trees the flow
later builds on the inputs; a fixed input stage gives those trees a full clock period.

The design is elaborated on its own (hierarchy, proc, flatten) before its top is renamed and wrapped. Without
that, Yosys asserts ("modules_.count(module->name) == 0") on designs with parameterized submodules. The step
was added on 2026-12-19. Designs that are flat already give byte-identical output. LH_TapeoutMultiplier
(pilot task) has submodules, and its shipped ret2 pipe.v came from this script at commit dbf7e61: the same
logic, with different internal net numbers.

ABC retiming uses mode 4 (min-delay). If ABC aborts there (seen on some sequential designs), mode 6 (Pan's
optimum-delay retiming) is used instead. The mode used is written to <out>/retime.json.

usage (inside the EDA image): make_oracle.py <TT design dir> <out dir> <L> [--naive | --iret]
Writes <out>/src/pipe.v (flattened, retimed or naive) and <out>/config.json (same TT config, new sources).
"""
import json, os, re, shutil, subprocess, sys

WRAP = """`default_nettype none
module {top} (
    input  wire [7:0] ui_in, output wire [7:0] uo_out,
    input  wire [7:0] uio_in, output wire [7:0] uio_out, output wire [7:0] uio_oe,
    input  wire ena, input wire clk, input wire rst_n);
  wire [7:0] uo_c, uio_out_c, uio_oe_c;
  {inner} u_core (.ui_in({ui}), .uo_out(uo_c), .uio_in({uio}), .uio_out(uio_out_c), .uio_oe(uio_oe_c),
      .ena(ena), .clk(clk), .rst_n(rst_n));
{regs}
endmodule
"""


def pipe_regs(L, naive):
    """L stages on the outputs (naive: 1 input stage + L-1 output stages, never retimed)."""
    lines = []
    n_out = L - 1 if naive else L
    for sig in ("uo", "uio_out", "uio_oe"):
        src = f"{sig}_c" if sig != "uo" else "uo_c"
        if n_out == 0:
            lines.append(f"  assign {'uo_out' if sig == 'uo' else sig} = {src};")
            continue
        lines.append(f"  reg [7:0] {sig}_p [0:{n_out - 1}];")
        lines.append(f"  integer k_{sig};")
        lines.append(f"  always @(posedge clk) begin {sig}_p[0] <= {src}; "
                     f"for (k_{sig} = 1; k_{sig} < {n_out}; k_{sig} = k_{sig} + 1) {sig}_p[k_{sig}] <= {sig}_p[k_{sig}-1]; end")
        lines.append(f"  assign {'uo_out' if sig == 'uo' else sig} = {sig}_p[{n_out - 1}];")
    if naive:
        lines.insert(0, "  reg [7:0] ui_r, uio_r; always @(posedge clk) begin ui_r <= ui_in; uio_r <= uio_in; end")
    return "\n".join(lines)


IRET_TOP = """`default_nettype none
(* keep_hierarchy *)
module {top}_inreg (input wire clk, input wire [7:0] ui_in, input wire [7:0] uio_in, input wire ena,
    input wire rst_n, output reg [7:0] ui_r, output reg [7:0] uio_r, output reg ena_r, output reg rst_n_r);
  always @(posedge clk) begin ui_r <= ui_in; uio_r <= uio_in; ena_r <= ena; rst_n_r <= rst_n; end
endmodule
module {top} (
    input  wire [7:0] ui_in, output wire [7:0] uo_out,
    input  wire [7:0] uio_in, output wire [7:0] uio_out, output wire [7:0] uio_oe,
    input  wire ena, input wire clk, input wire rst_n);
  wire [7:0] ui_r, uio_r; wire ena_r, rst_n_r;
  {top}_inreg u_in (.clk(clk), .ui_in(ui_in), .uio_in(uio_in), .ena(ena), .rst_n(rst_n),
      .ui_r(ui_r), .uio_r(uio_r), .ena_r(ena_r), .rst_n_r(rst_n_r));
  {top}_pipe u_pipe (.ui_in(ui_r), .uo_out(uo_out), .uio_in(uio_r), .uio_out(uio_out), .uio_oe(uio_oe),
      .ena(ena_r), .clk(clk), .rst_n(rst_n_r));
endmodule
"""


def main():
    d, out, L = sys.argv[1], sys.argv[2], int(sys.argv[3])
    naive = "--naive" in sys.argv
    iret = "--iret" in sys.argv
    cfg = json.load(open(os.path.join(d, "config.json")))
    top = cfg["DESIGN_NAME"]
    files = [os.path.join(d, f.replace("dir::", "")) for f in cfg["VERILOG_FILES"]]
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(os.path.join(out, "src"))
    if os.path.isdir(os.path.join(d, "tt_def")):
        shutil.copytree(os.path.join(d, "tt_def"), os.path.join(out, "tt_def"))
    wrap = os.path.join(out, "wrap.v")
    if iret:
        body = WRAP.format(top=top + "_pipe", inner=top + "_core", ui="ui_in", uio="uio_in",
                           regs=pipe_regs(L - 1, False)).replace("`default_nettype none\n", "")
        open(wrap, "w").write(IRET_TOP.format(top=top) + body)
    else:
        open(wrap, "w").write(WRAP.format(top=top, inner=top + "_core",
                                          ui="ui_r" if naive else "ui_in", uio="uio_r" if naive else "uio_in",
                                          regs=pipe_regs(L, naive)))
    # ABC delay-aware retiming. Mode 4 (min-delay) is tried first; on some sequential designs ABC aborts in it
    # (return code 134), and mode 6 (Pan's optimum-delay retiming) is tried next. The default dretime would leave
    # the registers at the outputs. Sync-reset/enable flops become plain DFF + logic first, so ABC can move
    # them too (async-reset flops stay fixed).
    legal = "dfflegalize -cell $_DFF_P_ x -cell $_DFF_PN0_ x -cell $_DFF_PN1_ x -cell $_DFF_PP0_ x -cell $_DFF_PP1_ x;"
    # elaborate the design on its own first (parameterized submodules are derived here, once), then rename
    incs = " ".join(f"-I{os.path.join(d, x.replace('dir::', ''))}" for x in cfg.get("VERILOG_INCLUDE_DIRS") or [])
    modes = [None] if naive else os.environ.get("RETIME_M", "4,6").split(",")
    for m in modes:
        retime = "" if naive else f"techmap; opt -fast; {legal} abc -dff -script +strash;retime,-M,{m};map; opt_clean;"
        if iret:  # retime inside u_pipe only, then flatten the fixed input stage in
            retime += f" setattr -mod -unset keep_hierarchy {top}_inreg; flatten; opt_clean;"
        script = (f"read_verilog -sv -DSYNTHESIS {incs} {' '.join(files)}; hierarchy -check -top {top}; proc; flatten; "
                  f"rename {top} {top}_core; "
                  f"read_verilog -sv {wrap}; hierarchy -top {top}; proc; flatten; opt; {retime} "
                  f"opt_clean -purge; rename -enumerate; write_verilog -noattr {out}/src/pipe.v; stat")
        p = subprocess.run(["yosys", "-q", "-p", script], capture_output=True, text=True)
        if p.returncode == 0:
            break
    if p.returncode:
        print(json.dumps({"ok": False, "err": p.stderr[-800:]})); return 1
    json.dump({"retime_mode": None if naive else int(m)}, open(os.path.join(out, "retime.json"), "w"))
    src = open(f"{out}/src/pipe.v").read()
    n_ff = len(re.findall(r"always\s*@\s*\(\s*posedge", src))
    cfg["VERILOG_FILES"] = ["dir::src/pipe.v"]
    json.dump(cfg, open(os.path.join(out, "config.json"), "w"), indent=1)
    print(json.dumps({"ok": True, "L": L, "naive": naive, "iret": iret, "always_blocks": n_ff,
                      "retime_mode": None if naive else int(m)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())

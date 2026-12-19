"""Latency-L equivalence of a Tiny Tapeout block against its original RTL, by random simulation (Icarus).

The reference (original RTL) is fed every input -- ui_in, uio_in, ena and rst_n -- through an L-deep register
chain; the candidate gets the inputs directly. After a warm-up of L+8 cycles every output bit (uo_out, uio_out,
uio_oe) on which the reference is 0 or 1 must have the same value in the candidate, every cycle (a candidate X
there is a mismatch). Bits where the reference is X (state the original never initializes) are don't-care: any
value refines X, and RTL and gate-level simulation resolve X differently. The count of such bit-cycles is
reported (ref_x_bits), so a vacuous check is visible. So the candidate must behave exactly like the original
with all inputs delayed by L clock cycles, reset included.

The candidate is either RTL (read with Yosys exactly as for synthesis, -DSYNTHESIS, then simulated) or the
flow's final gate-level netlist (simulated with the sky130_fd_sc_hd functional models, unit delays, slow clock).
The result line carries a random nonce, so nothing printed by the design can fake a pass.
"""
import json, os, random, re, secrets, subprocess, tempfile

PDK_ROOT = os.environ.get("PDK_ROOT", "/opt/pdks")
CELL_MODELS = [f"{PDK_ROOT}/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v",
               f"{PDK_ROOT}/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v"]

MITER = """`timescale 1ns/1ps
module latency_miter;
  reg clk = 0; always #{HALF} clk = ~clk;
  reg [7:0] ui, uio; reg ena, rst_n;
  reg [7:0] ui_d [0:{LM}]; reg [7:0] uio_d [0:{LM}]; reg ena_d [0:{LM}]; reg rst_d [0:{LM}];
  integer k;
  always @(posedge clk) begin
    ui_d[0] <= ui; uio_d[0] <= uio; ena_d[0] <= ena; rst_d[0] <= rst_n;
    for (k = 1; k <= {LM}; k = k + 1) begin ui_d[k] <= ui_d[k-1]; uio_d[k] <= uio_d[k-1]; ena_d[k] <= ena_d[k-1]; rst_d[k] <= rst_d[k-1]; end
  end
  wire [7:0] r_uo, r_uio, r_oe, c_uo, c_uio, c_oe;
  ref_top  r (.ui_in({RUI}), .uio_in({RUIO}), .ena({RENA}), .rst_n({RRST}), .clk(clk), .uo_out(r_uo), .uio_out(r_uio), .uio_oe(r_oe));
  cand_top c (.ui_in(ui), .uio_in(uio), .ena(ena), .rst_n(rst_n), .clk(clk), .uo_out(c_uo), .uio_out(c_uio), .uio_oe(c_oe));
  integer cyc, bad, seed, i, diff, xref;
  reg [23:0] rv, cv;
  initial begin
    seed = {SEED}; bad = 0; xref = 0; ena = 1; rst_n = 0; ui = 0; uio = 0;
    for (cyc = 0; cyc < {CYCLES}; cyc = cyc + 1) begin
      @(negedge clk);
      if (cyc > {WARM}) begin
        rv = {{r_uo, r_uio, r_oe}}; cv = {{c_uo, c_uio, c_oe}}; diff = 0;
        for (i = 0; i < 24; i = i + 1)
          if (rv[i] !== 1'b0 && rv[i] !== 1'b1) xref = xref + 1;
          else if (cv[i] !== rv[i]) diff = 1;
        if (diff) begin
          if (bad < 3) $display("MISMATCH cyc=%0d ref=%h/%h/%h cand=%h/%h/%h", cyc, r_uo, r_uio, r_oe, c_uo, c_uio, c_oe);
          bad = bad + 1;
        end
      end
      ui = $random(seed); uio = $random(seed);
      rst_n = (cyc < 3 || ({RESET_EVERY} > 0 && (cyc % {RESET_EVERY}) < 2)) ? 1'b0 : 1'b1;
    end
    $display("{MARK} bad=%0d xref=%0d", bad, xref);
    $finish;
  end
endmodule
"""


def rtl_netlist(design_dir, cfg, new_top, out_v):
    """Elaborate a design's RTL with Yosys (as synthesis reads it) into one flat behavioural module."""
    files = " ".join(os.path.join(design_dir, f[5:] if f.startswith("dir::") else f) for f in cfg["VERILOG_FILES"])
    incs = " ".join(f"-I{os.path.join(design_dir, d[5:] if d.startswith('dir::') else d)}"
                    for d in cfg.get("VERILOG_INCLUDE_DIRS") or [])
    s = (f"read_verilog -sv -DSYNTHESIS {incs} {files}; hierarchy -check -top {cfg['DESIGN_NAME']}; proc; flatten; "
         f"delete t:$print t:$check; opt_clean; rename {cfg['DESIGN_NAME']} {new_top}; write_verilog -noattr {out_v}")
    p = subprocess.run(["yosys", "-q", "-p", s], capture_output=True, text=True)
    if p.returncode:
        raise RuntimeError("yosys: " + (p.stderr or p.stdout)[-800:])


def gl_netlist(nl_path, top, new_top, out_v):
    txt = open(nl_path).read()
    txt, n = re.subn(rf"^(\s*module\s+){re.escape(top)}(\s*\()", rf"\g<1>{new_top}\g<2>", txt, count=1, flags=re.M)
    if not n:
        raise RuntimeError(f"module {top} not found in {nl_path}")
    open(out_v, "w").write(txt)


def run_miter(ref_v, cand_v, L, cycles, seed, reset_every=0, gate_level=False, timeout=1200):
    with tempfile.TemporaryDirectory() as t:
        lm = max(L - 1, 0)
        sub = (lambda s: f"{s}_d[{lm}]") if L > 0 else (lambda s: s)
        mark = "LATRESULT_" + secrets.token_hex(8)
        tb = MITER.format(LM=lm, RUI=sub("ui"), RUIO=sub("uio"), RENA=sub("ena"), RRST=sub("rst"),
                          SEED=seed, CYCLES=cycles, WARM=L + 8, RESET_EVERY=reset_every, MARK=mark,
                          HALF=200 if gate_level else 5)
        if L == 0:
            tb = tb.replace(".rst_n(rst)", ".rst_n(rst_n)")
        open(f"{t}/miter.v", "w").write(tb)
        srcs = [f"{t}/miter.v", ref_v, cand_v] + (CELL_MODELS if gate_level else [])
        defs = ["-DFUNCTIONAL", "-DUNIT_DELAY=#1"] if gate_level else []
        c = subprocess.run(["iverilog", "-g2012", *defs, "-s", "latency_miter", "-o", f"{t}/sim", *srcs],
                           capture_output=True, text=True)
        if c.returncode:
            return {"ok": False, "L": L, "error": "iverilog: " + c.stderr[-800:]}
        try:
            r = subprocess.run(["vvp", "-n", f"{t}/sim"], capture_output=True, text=True, timeout=timeout).stdout
        except subprocess.TimeoutExpired:
            return {"ok": False, "L": L, "error": "simulation timed out"}
    m = re.search(rf"^{mark} bad=(\d+) xref=(\d+)$", r, re.M)
    bad = int(m.group(1)) if m else -1
    first = [ln for ln in r.splitlines() if ln.startswith("MISMATCH")][:3]
    return {"ok": bad == 0, "L": L, "mismatches": bad, "cycles": cycles, "seed": seed, "reset_every": reset_every,
            "gate_level": gate_level, "ref_x_bits": int(m.group(2)) if m else None,
            "checked_bits": 24 * max(cycles - (L + 9), 0), "first": first,
            **({} if m else {"error": "no result line (simulation ended early)"})}


def check_rtl(ref_dir, ref_cfg, cand_dir, cand_cfg, max_latency, runs, workdir):
    """Find the smallest L <= max_latency for which every run (dict cycles/seed/reset_every) passes."""
    os.makedirs(workdir, exist_ok=True)
    ref_v, cand_v = os.path.join(workdir, "ref.v"), os.path.join(workdir, "cand.v")
    try:
        rtl_netlist(ref_dir, ref_cfg, "ref_top", ref_v)
        rtl_netlist(cand_dir, cand_cfg, "cand_top", cand_v)
    except RuntimeError as e:
        return {"ok": False, "error": str(e)}
    tried = []
    for L in range(max_latency + 1):
        res = [run_miter(ref_v, cand_v, L, **r) for r in runs[:1]]
        if res[0]["ok"]:
            res += [run_miter(ref_v, cand_v, L, **r) for r in runs[1:]]
        tried.append({"L": L, "runs": res})
        if all(x["ok"] for x in res):
            return {"ok": True, "L": L, "tried": tried}
    return {"ok": False, "L": None, "tried": tried}


def check_gl(ref_dir, ref_cfg, nl_path, top, L, run, workdir):
    os.makedirs(workdir, exist_ok=True)
    ref_v, cand_v = os.path.join(workdir, "ref.v"), os.path.join(workdir, "cand_gl.v")
    try:
        rtl_netlist(ref_dir, ref_cfg, "ref_top", ref_v)
        gl_netlist(nl_path, top, "cand_top", cand_v)
    except RuntimeError as e:
        return {"ok": False, "error": str(e)}
    return run_miter(ref_v, cand_v, L, gate_level=True, **run)


def run_job(job):
    """job = {"mode": "rtl"|"gl", ...}: the grader runs this as an unprivileged user via `latency.py --job`."""
    ref_cfg = json.load(open(os.path.join(job["ref_dir"], "config.json")))
    if job["mode"] == "rtl":
        cand_cfg = json.load(open(os.path.join(job["cand_dir"], "config.json")))
        return check_rtl(job["ref_dir"], ref_cfg, job["cand_dir"], cand_cfg, job["max_latency"], job["runs"], job["workdir"])
    return check_gl(job["ref_dir"], ref_cfg, job["nl"], job["top"], job["L"], job["run"], job["workdir"])


if __name__ == "__main__":
    import argparse, sys
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--job", help="JSON job file (grader use); writes the result to --out")
    ap.add_argument("--out")
    ap.add_argument("ref_dir", nargs="?"); ap.add_argument("cand_dir", nargs="?")
    ap.add_argument("--max-latency", type=int, default=2)
    ap.add_argument("--cycles", type=int, default=20000); ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--reset-every", type=int, default=0)
    a = ap.parse_args()
    if a.job:
        res = run_job(json.load(open(a.job)))
        json.dump(res, open(a.out, "w"), indent=1)
        sys.exit(0)
    rc = json.load(open(os.path.join(a.ref_dir, "config.json")))
    cc = json.load(open(os.path.join(a.cand_dir, "config.json")))
    with tempfile.TemporaryDirectory() as t:
        print(json.dumps(check_rtl(a.ref_dir, rc, a.cand_dir, cc, a.max_latency,
                                   [{"cycles": a.cycles, "seed": a.seed, "reset_every": a.reset_every}], t), indent=1))

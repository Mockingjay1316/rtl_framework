#!/usr/bin/env python3
"""Latency-L equivalence by random simulation (run inside the EDA image).

Research version (exact compare, X included). The task grader uses adapter/grader/latency.py, which treats
output bits the original leaves X/Z as don't-care and also checks gate-level netlists.

The reference block is fed the inputs delayed by L clock cycles (a register chain on every input, rst_n and
ena included); the candidate gets them directly. After a warm-up, every output must match on every cycle.
For a candidate made by retiming L added register stages this holds exactly, whatever the block's internal
state machine does, so the same check serves the oracle and an agent's hand-pipelined RTL.

usage: latency_equiv.py <ref config.json> <cand config.json> <L> [--cycles N] [--reset-every N]
Prints JSON {"ok": bool, "mismatches": n, "first": "..."}.
"""
import json, os, random, subprocess, sys, tempfile

MITER = """`timescale 1ns/1ps
module miter;
  reg clk = 0; always #5 clk = ~clk;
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
  integer cyc, bad, seed;
  initial begin
    seed = {SEED}; bad = 0; ena = 1; rst_n = 0; ui = 0; uio = 0;
    for (cyc = 0; cyc < {CYCLES}; cyc = cyc + 1) begin
      @(negedge clk);
      if (cyc > {WARM} && {{r_uo, r_uio, r_oe}} !== {{c_uo, c_uio, c_oe}}) begin
        if (bad < 3) $display("MISMATCH cyc=%0d ref=%h/%h/%h cand=%h/%h/%h", cyc, r_uo, r_uio, r_oe, c_uo, c_uio, c_oe);
        bad = bad + 1;
      end
      ui = $random(seed); uio = $random(seed);
      rst_n = (cyc < 3 || ({RESET_EVERY} > 0 && (cyc % {RESET_EVERY}) < 2)) ? 1'b0 : 1'b1;
    end
    $display("RESULT bad=%0d", bad);
    $finish;
  end
endmodule
"""


def netlist(cfg_path, new_top, out_v):
    cfg = json.load(open(cfg_path)); d = os.path.dirname(os.path.abspath(cfg_path))
    files = " ".join(os.path.join(d, f.replace("dir::", "")) for f in cfg["VERILOG_FILES"])
    s = (f"read_verilog -sv -DSYNTHESIS {files}; hierarchy -top {cfg['DESIGN_NAME']}; proc; flatten; opt_clean; "
         f"rename {cfg['DESIGN_NAME']} {new_top}; write_verilog -noattr {out_v}")
    p = subprocess.run(["yosys", "-q", "-p", s], capture_output=True, text=True)
    if p.returncode:
        raise RuntimeError(p.stderr[-500:])


def main():
    ref, cand, L = sys.argv[1], sys.argv[2], int(sys.argv[3])
    a = sys.argv[4:]
    cycles = int(a[a.index("--cycles") + 1]) if "--cycles" in a else 20000
    reset_every = int(a[a.index("--reset-every") + 1]) if "--reset-every" in a else 0
    with tempfile.TemporaryDirectory() as t:
        netlist(ref, "ref_top", f"{t}/ref.v"); netlist(cand, "cand_top", f"{t}/cand.v")
        lm = max(L - 1, 0)
        sub = (lambda s: f"{s}_d[{lm}]") if L > 0 else (lambda s: s)
        tb = MITER.format(LM=lm, RUI=sub("ui"), RUIO=sub("uio"), RENA=sub("ena"), RRST=sub("rst"),
                          SEED=random.randrange(1 << 30), CYCLES=cycles, WARM=L + 8, RESET_EVERY=reset_every)
        tb = tb.replace("rst_d[0] <= rst_n", "rst_d[0] <= rst_n").replace(".rst_n(rst)", ".rst_n(rst_n)")
        open(f"{t}/miter.v", "w").write(tb)
        c = subprocess.run(["iverilog", "-g2012", "-o", f"{t}/sim", f"{t}/miter.v", f"{t}/ref.v", f"{t}/cand.v"],
                           capture_output=True, text=True)
        if c.returncode:
            print(json.dumps({"ok": False, "error": c.stderr[-600:]})); return 1
        r = subprocess.run(["vvp", "-n", f"{t}/sim"], capture_output=True, text=True, timeout=600).stdout
    bad = int(r.split("RESULT bad=")[-1].split()[0]) if "RESULT bad=" in r else -1
    first = [ln for ln in r.splitlines() if ln.startswith("MISMATCH")][:3]
    print(json.dumps({"ok": bad == 0, "mismatches": bad, "cycles": cycles, "L": L, "first": first}))
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Are a design's failing setup paths pipelinable?

A register-to-register path can be pipelined (with added latency) only if it is feed-forward. If its start
and end registers lie on the same register feedback loop (a counter, an accumulator, an FSM, a CPU's
register file and ALU), adding a stage changes the behaviour; closing timing then needs an algorithmic
change, or a relaxed clock.

Method: take the final layout netlist (the same instance names the timing report uses), build the
cell graph (driver -> loads, through flops too), find strongly connected components, and check each failing
reg-reg path's start and end flop.

usage: loop_check.py <run dir (runs/<tag>)>   -> JSON line
"""
import collections, glob, json, os, re, sys

OUT_PINS = {"X", "Y", "Q", "Q_N", "HI", "LO", "GCLK"}
IGNORE_PINS = {"CLK", "RESET_B", "SET_B", "VPWR", "VGND", "VPB", "VNB"}  # clock/reset do not form data loops


def graph(run):
    nl = glob.glob(os.path.join(run, "final", "nl", "*.nl.v"))[0]
    txt = open(nl).read()
    drv, loads, flops = {}, collections.defaultdict(list), set()
    for cell, name, body in re.findall(r"^\s*(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\);", txt, re.S | re.M):
        name = name.lstrip("\\")
        c = cell.replace("sky130_fd_sc_hd__", "")
        if c.startswith(("df", "edf", "sdf", "dlx", "dlr")):
            flops.add(name)
        for p, n in re.findall(r"\.(\w+)\(([^()]*)\)", body):
            n = n.strip()
            if not n:
                continue
            if p in OUT_PINS:
                drv[n] = name
            elif p not in IGNORE_PINS:
                loads[n].append(name)
    adj = collections.defaultdict(set)
    for n, d in drv.items():
        for l in loads.get(n, ()):
            adj[d].add(l)
    return adj, flops


def scc(adj):
    nodes = set(adj) | {w for vs in adj.values() for w in vs}
    index, low, onstk, stk, comp, idx = {}, {}, set(), [], {}, 0
    for root in nodes:
        if root in index:
            continue
        index[root] = low[root] = idx; idx += 1; stk.append(root); onstk.add(root)
        work = [(root, iter(adj.get(root, ())))]
        while work:
            v, it = work[-1]
            for w in it:
                if w not in index:
                    index[w] = low[w] = idx; idx += 1; stk.append(w); onstk.add(w)
                    work.append((w, iter(adj.get(w, ())))); break
                if w in onstk:
                    low[v] = min(low[v], index[w])
            else:
                work.pop()
                if work:
                    low[work[-1][0]] = min(low[work[-1][0]], low[v])
                if low[v] == index[v]:
                    mem = []
                    while True:
                        w = stk.pop(); onstk.discard(w); mem.append(w)
                        if w == v:
                            break
                    cid = v if (len(mem) > 1 or v in adj.get(v, ())) else None
                    for w in mem:
                        comp[w] = cid
    return comp


def main():
    run = sys.argv[1]
    adj, flops = graph(run)
    comp = scc(adj)
    sd = sorted(glob.glob(os.path.join(run, "*-openroad-stapostpnr")))[-1]
    pairs, kinds = {}, collections.Counter()
    for vl in glob.glob(os.path.join(sd, "*", "violator_list.rpt")):
        for ln in open(vl):
            m = re.match(r"\[setup (reg-reg|in-reg|reg-out|in-out)\]\s+(\S+)\s+->\s+(\S+)\s*:\s*(-?[\d.]+)", ln.strip())
            if m:
                kinds[m.group(1)] += 1
                if m.group(1) == "reg-reg":
                    k = (m.group(2).split("/")[0], m.group(3).split("/")[0])
                    pairs[k] = min(pairs.get(k, 0.0), float(m.group(4)))
    same = [k for k in pairs if comp.get(k[0]) is not None and comp.get(k[0]) == comp.get(k[1])]
    worst_ff = min([v for k, v in pairs.items() if k not in same], default=None)
    worst_loop = min([pairs[k] for k in same], default=None)
    print(json.dumps({"run": run.split("/work/")[-1].split("/")[0], "flops": len(flops),
                      "flops_on_loops": sum(1 for f in flops if comp.get(f) is not None),
                      "failing_by_kind": dict(kinds), "reg_reg_pairs": len(pairs),
                      "reg_reg_in_same_loop": len(same), "reg_reg_feed_forward": len(pairs) - len(same),
                      "worst_loop_slack": worst_loop, "worst_feed_forward_slack": worst_ff}))


if __name__ == "__main__":
    main()

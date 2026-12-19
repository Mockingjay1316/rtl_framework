#!/usr/bin/env python3
"""Classify the clocking of a synthesized design from a Yosys JSON netlist (after proc; flatten; opt).
For every flip-flop/latch cell, trace its clock/enable bit back through buffers/inverters to a driver:
primary input port, flop output (divided/ripple clock), or combinational logic (gated/muxed clock).
usage: clock_scan.py <yosys json> <top>  -> prints one JSON line"""
import json, sys
from collections import Counter, defaultdict
nl = json.load(open(sys.argv[1])); top = sys.argv[2]
mod = nl["modules"][top]
port_bits = {}
for pn, p in mod["ports"].items():
    if p["direction"] == "input":
        for i, b in enumerate(p["bits"]): port_bits[b] = f"{pn}[{i}]" if len(p["bits"]) > 1 else pn
driver = {}
for cn, c in mod["cells"].items():
    for pin, d in c.get("port_directions", {}).items():
        if d == "output":
            for b in c["connections"][pin]: driver[b] = (cn, c["type"])
SEQ_CLK = {"$dff": "CLK", "$adff": "CLK", "$sdff": "CLK", "$dffe": "CLK", "$adffe": "CLK", "$sdffe": "CLK", "$sdffce": "CLK",
           "$dffsr": "CLK", "$dffsre": "CLK", "$aldff": "CLK", "$aldffe": "CLK", "$dlatch": "EN", "$adlatch": "EN", "$dlatchsr": "EN", "$mem_v2": None}
BUF = {"$not", "$_NOT_", "$_BUF_", "$buf", "$pos"}
def origin(bit, depth=0):
    if isinstance(bit, str): return ("const", bit)
    if bit in port_bits: return ("port", port_bits[bit])
    if bit not in driver or depth > 20: return ("unknown", str(bit))
    cn, ct = driver[bit]
    if ct in BUF:
        c = mod["cells"][cn]; a = c["connections"].get("A", [None])[0]
        return origin(a, depth + 1)
    if ct in SEQ_CLK: return ("flop", cn)
    return ("logic", ct)
kinds = Counter(); domains = set(); n_seq = 0; n_latch = 0
for cn, c in mod["cells"].items():
    t = c["type"]
    if t not in SEQ_CLK or SEQ_CLK[t] is None: continue
    if "latch" in t: n_latch += 1
    n_seq += 1
    b = c["connections"][SEQ_CLK[t]][0]
    k, name = origin(b)
    kinds[k] += 1; domains.add((k, name))
print(json.dumps({"seq_cells": n_seq, "latches": n_latch, "clock_sources": dict(kinds),
                  "n_domains": len(domains), "domains": sorted(f"{k}:{n}" for k, n in domains)[:12]}))

#!/usr/bin/env python3
"""Which TT top-level pins does a design actually use? Reads a Yosys JSON (after proc; flatten; opt_clean).

A TT design "uses" an input bit if any cell or output port reads it, and "drives" an output bit if it is
connected to anything other than a constant.
usage: port_usage.py <design.json> <top>   -> JSON line
"""
import json, sys

j = json.load(open(sys.argv[1]))
top = j["modules"][sys.argv[2]]
read_bits = set()
for c in top["cells"].values():
    for pin, bits in c["connections"].items():
        if c.get("port_directions", {}).get(pin, "input") != "output":
            read_bits.update(b for b in bits if isinstance(b, int))
ports = top["ports"]
for p in ports.values():
    if p["direction"] == "output":
        read_bits.update(b for b in p["bits"] if isinstance(b, int))
out = {}
for name, p in ports.items():
    bits = p["bits"]
    if p["direction"] == "input":
        out[name] = [i for i, b in enumerate(bits) if b in read_bits]
    else:
        out[name] = [i for i, b in enumerate(bits) if isinstance(b, int)]
# an output bit that is just an input bit fed through still counts as driven (it is an int bit)
print(json.dumps({"used": out}))

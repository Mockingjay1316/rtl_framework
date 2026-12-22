#!/usr/bin/env python3
"""Static component checks on a yosys JSON netlist (after `proc; flatten; opt_clean`): count latches and list the
signals that clock flip-flops. A composite component must have no latches and clock every flip-flop from its `clk`
port, as the components of the first pool (data/compose/cands.txt) do.

usage: comp_static.py <netlist.json> <top>   prints {"latches": n, "ff": n, "clocks": [port or net names]}
"""
import json, sys

FF = {"$dff", "$dffe", "$adff", "$adffe", "$sdff", "$sdffe", "$sdffce", "$dffsr", "$dffsre", "$aldff", "$aldffe"}
LATCH = {"$dlatch", "$adlatch", "$dlatchsr"}


def main():
    nl, top = json.load(open(sys.argv[1])), sys.argv[2]
    m = nl["modules"][top]
    names = {}
    for n, p in m.get("ports", {}).items():
        for i, b in enumerate(p["bits"]):
            names.setdefault(b, n if len(p["bits"]) == 1 else f"{n}[{i}]")
    for n, x in m.get("netnames", {}).items():
        if x.get("hide_name"):
            continue
        for i, b in enumerate(x["bits"]):
            names.setdefault(b, n if len(x["bits"]) == 1 else f"{n}[{i}]")
    latches = ff = 0
    clocks = set()
    for c in m.get("cells", {}).values():
        t = c["type"]
        if t in LATCH or t.startswith("$_DLATCH"):
            latches += 1
        elif t in FF or t.startswith("$_DFF") or t.startswith("$_SDFF") or t.startswith("$_ALDFF"):
            ff += 1
            for b in c["connections"].get("CLK", c["connections"].get("C", [])):
                clocks.add(names.get(b, str(b)))
    print(json.dumps({"latches": latches, "ff": ff, "clocks": sorted(clocks)}))


if __name__ == "__main__":
    main()

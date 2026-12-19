#!/usr/bin/env python3
"""Insert generated tables into SURVEY.md between <!--NAME--> ... <!--/NAME--> markers (re-runnable).
usage: fill_survey.py <SURVEY.md> NAME=<file.md> [...]"""
import re, sys
p = sys.argv[1]; s = open(p).read()
for arg in sys.argv[2:]:
    name, f = arg.split("=", 1); body = open(f).read().strip()
    block = f"<!--{name}-->\n{body}\n<!--/{name}-->"
    pat = re.compile(rf"<!--{name}-->(.*?<!--/{name}-->)?", re.S)
    assert pat.search(s), name
    s = pat.sub(lambda m: block, s, count=1)
open(p, "w").write(s)
print("filled", [a.split("=")[0] for a in sys.argv[2:]])

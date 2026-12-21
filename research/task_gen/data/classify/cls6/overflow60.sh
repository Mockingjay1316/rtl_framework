#!/bin/bash
# (overflow60.sh: overflow.sh with a 60-minute flow cap, for round 6, whose large designs get 60 minutes)
# Move designs none of whose flows has started (no work dir yet) from the back of a stage's queue to an overflow
# twin, and run them there on other slots. round2.py reads <dir>, <dir>2, <dir>3, ... as one stage.
#   overflow.sh <src> <dst> <count|half> <slots> <recipes> [pid to wait for]
# e.g. overflow.sh cls3C cls3C2 half "8-11 12-15" R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
src=$1; dst=$2; n=$3; slots=$4; recipes=$5; pid=$6
[ -n "$pid" ] && while kill -0 "$pid" 2>/dev/null; do sleep 60; done
python3 - "$S" "$src" "$dst" "$n" <<'PY'
import fcntl, glob, json, os, shutil, sys
S, src, dst, n = sys.argv[1:5]
q = f"{S}/{src}/flows/queue"
with open(q + ".lock", "w") as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    lines = [l for l in open(q).read().splitlines() if l]
    designs = []
    for l in lines:
        d = l.split("__orig__")[0]
        if d not in designs and not glob.glob(f"{S}/{src}/flows/work/{d}__orig__*"):
            designs.append(d)
    k = len(designs) // 2 if n == "half" else min(int(n), len(designs))
    move = designs[len(designs) - k:]
    keep = [l for l in lines if l.split("__orig__")[0] not in move]
    open(q, "w").write("".join(x + "\n" for x in keep))
    fcntl.flock(lk, fcntl.LOCK_UN)
sp = json.load(open(f"{S}/{src}/plan.json"))
os.makedirs(f"{S}/{dst}/var", exist_ok=True)
pn = json.load(open(f"{S}/{dst}/plan.json")) if os.path.exists(f"{S}/{dst}/plan.json") else {}
for d in move:
    shutil.copytree(f"{S}/{src}/var/{d}/orig", f"{S}/{dst}/var/{d}/orig", dirs_exist_ok=True)
    pn[d] = sp.pop(d)
json.dump(pn, open(f"{S}/{dst}/plan.json", "w"), indent=1)
json.dump(sp, open(f"{S}/{src}/plan.json", "w"), indent=1)
print("moved", len(move), "designs to", dst + ";", len(keep), "jobs left in", src + "'s queue")
PY
TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/$dst --slots "$slots" --recipes "$recipes" \
  --control-recipes "" --also ""
echo "${dst}_DONE"

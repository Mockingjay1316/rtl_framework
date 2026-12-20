#!/bin/bash
# Round 3, stage-B overflow: move designs from the back of cls3B's queue (none of their flows started) to an
# overflow dir and run them there. round2.py reads cls3B, cls3B2, cls3B3, ... as one stage B.
#   cls3B_overflow.sh <dst> <count|half> <slots> [wait-for-pattern]
#   (the pattern must not match this script's own command line: write one letter as a class, e.g. cls3[l])
#   cls3B2: 10 designs on one floating slot (0-19) when the queue first backed up
#   cls3B3: 10 designs on one floating slot once cls3B2 was done
#   cls3B4: half of what is left, on stage A's two slots (16-19, 4-7) once local stage A (cls3l) ends
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
dst=$1; n=$2; slots=$3; pat=$4
[ -n "$pat" ] && while ps -eo args | grep -v grep | grep -q -- "$pat"; do sleep 60; done
python3 - "$S" "$dst" "$n" <<'PY'
import fcntl, json, os, shutil, sys
S, dst, n = sys.argv[1:4]
q = f"{S}/cls3B/flows/queue"
with open(q + ".lock", "w") as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    lines = [l for l in open(q).read().splitlines() if l]
    designs = []
    for l in lines:
        d = l.split("__orig__")[0]
        if d not in designs: designs.append(d)
    k = len(designs) // 2 if n == "half" else min(int(n), len(designs))
    move = designs[len(designs) - k:]
    keep = [l for l in lines if l.split("__orig__")[0] not in move]
    open(q, "w").write("".join(x + "\n" for x in keep))
    fcntl.flock(lk, fcntl.LOCK_UN)
bp = json.load(open(f"{S}/cls3B/plan.json"))
os.makedirs(f"{S}/{dst}/var", exist_ok=True)
pn = {}
for d in move:
    shutil.copytree(f"{S}/cls3B/var/{d}/orig", f"{S}/{dst}/var/{d}/orig", dirs_exist_ok=True)
    pn[d] = bp.pop(d)
json.dump(pn, open(f"{S}/{dst}/plan.json", "w"), indent=1)
json.dump(bp, open(f"{S}/cls3B/plan.json", "w"), indent=1)
print("moved", len(move), "designs to", dst + ";", len(keep), "jobs left in cls3B's queue")
PY
TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/$dst --slots "$slots" --recipes R1,R4,D4R4 \
  --control-recipes "" --also ""
echo "${dst}_DONE"

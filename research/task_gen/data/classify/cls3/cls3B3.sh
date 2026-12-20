#!/bin/bash
# When round 3's local stage A (cls3l) ends, move the back half of stage B's queued designs (none started) to
# cls3B3 and run them on cls3l's two slots (16-19, 4-7).
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
while ps -eo args | grep -v grep | grep -q 'pipe_search.py flows .*cls3l '; do sleep 60; done
python3 - <<'PY'
import fcntl, json, os, shutil
S = "/tmp/claude-1000/s/593711279443/scratchpad"
q = f"{S}/cls3B/flows/queue"
with open(q + ".lock", "w") as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    lines = [l for l in open(q).read().splitlines() if l]
    designs = []
    for l in lines:
        d = l.split("__orig__")[0]
        if d not in designs: designs.append(d)
    move = designs[len(designs) // 2:]
    keep = [l for l in lines if l.split("__orig__")[0] not in move]
    open(q, "w").write("".join(x + "\n" for x in keep))
    fcntl.flock(lk, fcntl.LOCK_UN)
bp = json.load(open(f"{S}/cls3B/plan.json"))
os.makedirs(f"{S}/cls3B3/var", exist_ok=True)
p3 = {}
for d in move:
    shutil.copytree(f"{S}/cls3B/var/{d}/orig", f"{S}/cls3B3/var/{d}/orig", dirs_exist_ok=True)
    p3[d] = bp.pop(d)
json.dump(p3, open(f"{S}/cls3B3/plan.json", "w"), indent=1)
json.dump(bp, open(f"{S}/cls3B/plan.json", "w"), indent=1)
print("moved", len(move), "designs;", len(keep), "jobs left in cls3B's queue")
PY
TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls3B3 --slots "16-19 4-7" --recipes R1,R4,D4R4 \
  --control-recipes "" --also ""
echo CLS3B3_DONE

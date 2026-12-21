#!/bin/bash
# Round 6: start stage B's twin cls6B2 now instead of waiting for cls6B_loop.sh's next pass (its flow run still has
# 5 jobs to go). round2.py stageb adds the stage-A designs that fail signoff to cls6B's plan; the designs it adds are
# not in cls6B's running queue, so they move at once (plan entry and var/ copy) to cls6B2, which runs them on CPUs
# 16-19 (free since cls6c finished) and one floating slot. round2.py reads cls6B2 as cls6B's twin from then on.
S=/tmp/claude-1000/s/593711279443/scratchpad
cd /home/mockingjay/research/rtl_framework
line=$(python3 research/task_gen/classify/round2.py stageb $S/cls6B $S/cls6g $S/cls6c 2>&1); echo "$(date +%T) $line (cls6B2_split.sh)" >> $S/cls6B_loop.log
python3 - "$S" <<'PY'
import fcntl, json, os, shutil, sys
S = sys.argv[1]
b, b2 = f"{S}/cls6B", f"{S}/cls6B2"
with open(f"{b}/flows/queue.lock", "w") as lk:
    fcntl.flock(lk, fcntl.LOCK_EX)
    queued = {l.split("__orig__")[0] for l in open(f"{b}/flows/queue") if l.strip()}
    started = {j.split("__orig__")[0] for j in os.listdir(f"{b}/flows/work")}
    plan = json.load(open(f"{b}/plan.json"))
    move = sorted(d for d in plan if d not in queued and d not in started)
    os.makedirs(f"{b2}/var", exist_ok=True)
    p2 = {}
    for d in move:
        p2[d] = plan.pop(d)
        shutil.move(f"{b}/var/{d}", f"{b2}/var/{d}")
    json.dump(p2, open(f"{b2}/plan.json", "w"), indent=1)
    json.dump(plan, open(f"{b}/plan.json", "w"), indent=1)
print(f"moved {len(move)} designs to cls6B2; {len(plan)} stay in cls6B")
PY
TIMEOUT=60m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls6B2 --slots "16-19 0-19" \
  --recipes R1,R4,D4R4 --control-recipes "" --also ""
echo cls6B2_DONE

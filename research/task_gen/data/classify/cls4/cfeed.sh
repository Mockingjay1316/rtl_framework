#!/bin/bash
# cfeed.sh: every 10 minutes, while stage C's loop is running its own flows on cls4C, add the stage-B designs that
# now have a passing recipe (round2.py stagec) and move them to the twin cls4C2, which runs them on its own floating
# slot. round2.py reads cls4C2 with cls4C, so the loop does not add them again.
S=/tmp/claude-1000/s/593711279443/scratchpad
R=R3,R5,SD4,D4R1,R6,R7,n-2,n-1,n+1,n+2
cd /home/mockingjay/research/rtl_framework
mkdir -p $S/cls4C2/var
[ -f $S/cls4C2/plan.json ] || echo '{}' > $S/cls4C2/plan.json
while ! grep -q CLS4C_DONE $S/cls4C_loop.log 2>/dev/null; do
  if ps -eo args | grep -q "^python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4C --"; then
    python3 - <<'PY' >> $S/cfeed.log 2>&1
import json, os, shutil, subprocess, time
S = "/tmp/claude-1000/s/593711279443/scratchpad"
before = set(json.load(open(f"{S}/cls4C/plan.json")))
line = subprocess.run(["python3", "research/task_gen/classify/round2.py", "stagec", f"{S}/cls4C", f"{S}/cls4B"],
                      capture_output=True, text=True).stdout.strip().splitlines()[-1:]
sp = json.load(open(f"{S}/cls4C/plan.json"))
new = [d for d in sp if d not in before]
pn = json.load(open(f"{S}/cls4C2/plan.json"))
for d in new:
    shutil.copytree(f"{S}/cls4C/var/{d}/orig", f"{S}/cls4C2/var/{d}/orig", dirs_exist_ok=True)
    pn[d] = sp.pop(d)
    shutil.rmtree(f"{S}/cls4C/var/{d}")
json.dump(pn, open(f"{S}/cls4C2/plan.json", "w"), indent=1)
json.dump(sp, open(f"{S}/cls4C/plan.json", "w"), indent=1)
print(time.strftime("%T"), line, "| moved", len(new), new)
PY
  fi
  if ! ps -eo args | grep -q "^python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4C2 --" && \
     [ "$(python3 -c "import json; print(len(json.load(open('$S/cls4C2/plan.json'))))")" -gt 0 ]; then
    TIMEOUT=30m MEM=8g python3 research/task_gen/pipeline/pipe_search.py flows $S/cls4C2 --slots "0-19" --recipes $R \
      --control-recipes "" --also "" >> $S/cls4C2.log 2>&1 &
  fi
  sleep 600
done
wait
echo cfeed_DONE >> $S/cfeed.log

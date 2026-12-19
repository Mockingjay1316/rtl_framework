#!/bin/bash
# local: oracle + R5 for composite instances whose oracle + R4 failed (stage 2 again, into the same pilot dir)
# usage: remote_r5.sh <pilot dir> <cpuset> <instance name> [...]
S=/tmp/claude-1000/s/593711279443/scratchpad/compose; TG=/home/mockingjay/research/rtl_framework/research/task_gen; cd $S
P=$1; C4=$2; shift 2
mkdir -p $P/flows_r5
for n in "$@"; do
  rm -rf "$P/flows_r5/${n}__oracle_R5"
  cp -r "$P/flows/${n}__oracle" "$P/flows_r5/${n}__oracle_R5"
  python3 -c "import json,sys; f=sys.argv[1]; c=json.load(open(f)); c.update(json.load(open('R5.json'))); json.dump(c, open(f,'w'), indent=1)" "$P/flows_r5/${n}__oracle_R5/config.json"
done
PRUNE=1 bash $TG/../task_supply/run_ladder.sh eda-test/sky130-librelane-tb:3.0.17 \
  $P/flows_r5 $P/flow_runs_r5 "$C4" $(for n in "$@"; do echo "${n}__oracle_R5"; done) > $P/flows_r5.log 2>&1
python3 $TG/compose/evaluate.py $P $P/flow_runs_r5 --cpuset $C4 --gl pass > $P/stage2_r5.log 2>&1
echo R5_DONE >> $P/stage2_r5.log

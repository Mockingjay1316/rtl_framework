#!/bin/bash
# local: oracle + one more recipe (R7, R5, ...) for composite instances whose oracle + R4 failed: stage 2 again,
# into the same pilot dir. Same as local_r5.sh with the recipe as an argument; <REC>.json holds its overrides.
# usage: local_rx.sh <REC> <pilot dir> <cpuset> <instance name> [...]
S=/tmp/claude-1000/s/593711279443/scratchpad/compose; TG=/home/mockingjay/research/rtl_framework/research/task_gen; cd $S
REC=$1; P=$2; C4=$3; shift 3
mkdir -p $P/flows_$REC
for n in "$@"; do
  rm -rf "$P/flows_$REC/${n}__oracle_$REC"
  cp -r "$P/flows/${n}__oracle" "$P/flows_$REC/${n}__oracle_$REC"
  python3 -c "import json,sys; f=sys.argv[1]; c=json.load(open(f)); c.update(json.load(open(sys.argv[2]))); json.dump(c, open(f,'w'), indent=1)" "$P/flows_$REC/${n}__oracle_$REC/config.json" "$REC.json"
done
PRUNE=1 bash $TG/../task_supply/run_ladder.sh eda-test/sky130-librelane-tb:3.0.17 \
  $P/flows_$REC $P/flow_runs_$REC "$C4" $(for n in "$@"; do echo "${n}__oracle_$REC"; done) > $P/flows_$REC.log 2>&1
python3 $TG/compose/evaluate.py $P $P/flow_runs_$REC --cpuset $C4 --gl pass > $P/stage2_$REC.log 2>&1
echo ${REC}_DONE >> $P/stage2_$REC.log

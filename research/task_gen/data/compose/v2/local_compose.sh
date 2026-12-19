#!/bin/bash
# local: one composite-pair pipeline (stage 1 -> flows -> stage 2) on its own CPU range.
# usage: local_compose.sh <pairs.tsv> <out dir> <cpuset for 1-thread tests> <cpuset for flows>
S=/tmp/claude-1000/s/593711279443/scratchpad/compose
TG=/home/mockingjay/research/rtl_framework/research/task_gen
cd $S
PAIRS=$1; OUT=$2; C1=$3; C4=$4
mkdir -p $OUT
python3 $TG/compose/pilot.py $PAIRS comp $OUT --cpuset $C1 > $OUT/stage1.log 2>&1
PRUNE=1 bash $TG/../task_supply/run_ladder.sh eda-test/sky130-librelane-tb:3.0.17 \
  $OUT/flows $OUT/flow_runs "$C4" $(cat $OUT/flows/jobs.txt) > $OUT/flows.log 2>&1
python3 $TG/compose/evaluate.py $OUT $OUT/flow_runs --cpuset $C4 --gl pass > $OUT/stage2.log 2>&1
echo PIPELINE_DONE >> $OUT/stage2.log

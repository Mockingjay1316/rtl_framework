#!/bin/bash
# post_chunk.sh <chunk, e.g. v24_04>: wait for the chunk's pipeline to finish, then (one chunk at a time, under a lock)
# select.py -> dedup.py -> r7_cands.py, generate the dedup tasks with build_batch3.sh and queue their validation in
# batches of five (vqueue6.sh). If r7_cands lists instances, run R7 on them (local_rx.sh, CPUs 0-19), then generate and
# validate the R7 rescues the same way. Everything goes to cx_<chunk>/post.log; the records are written by hand.
S=/tmp/claude-1000/s/593711279443/scratchpad; C=$S/compose; R=/home/mockingjay/research/rtl_framework
c=$1; P=$C/cx_$c; L=$P/post.log
until grep -q PIPELINE_DONE $P/stage2.log 2>/dev/null; do sleep 120; done
cd $R
queue() {  # queue() <tag> <task list>: split into batches of 5 and queue each
  local tag=$1 list=$2 i=0
  [ -s $list ] || { echo "$(date +%T) $tag: no tasks" >> $L; return; }
  split -l 5 -d $list $C/${tag}_b
  for f in $C/${tag}_b[0-9][0-9]; do
    i=$((i+1)); ($S/vqueue6.sh ${tag}_$i 2 $f < /dev/null > /dev/null 2>&1 8>&- &); sleep 3
  done
  echo "$(date +%T) $tag: $(wc -l < $list) tasks queued in $i batches" >> $L
}
exec 8> $C/post.lock; flock 8
echo "$(date +%T) $c: pipeline done" >> $L
python3 research/task_gen/compose/select.py $P/stage2.jsonl --stage1 $P/stage1.jsonl --tsv $P/select_$c.tsv > /dev/null 2>> $L
cut -f2 $P/select_$c.tsv | sort | uniq -c | tr '\n' ' ' >> $L; echo >> $L
python3 research/task_gen/compose/dedup.py $P/select_$c.tsv --stage1 $P/stage1.jsonl --out $P/select_${c}_dedup.tsv 2>&1 | tail -2 >> $L
python3 $C/r7_cands.py $P > $P/r7_cands.txt 2>> $L; cat $P/r7_cands.txt >> $L
echo "stage1 ok $(grep -c '"ok": true' $P/stage1.jsonl) rtl_ok $(grep -c '"rtl_ok": true' $P/stage1.jsonl)" >> $L
if grep -q VALID $P/select_${c}_dedup.tsv; then
  DATA=v3 adapter/build_batch3.sh $P/select_${c}_dedup.tsv > $P/build.log 2>&1
  grep '^datasets/' $P/build.log > $C/${c}_tasks.txt
  for t in $(cat $C/${c}_tasks.txt); do git ls-files --error-unmatch $t/task.toml > /dev/null 2>&1 && echo "TRACKED $t" >> $L; done
  queue $c $C/${c}_tasks.txt
fi
flock -u 8
cands=$(cut -d' ' -f2- -s $P/r7_cands.txt)
[ -z "$cands" ] && { echo "$(date +%T) $c: no R7 candidates; done" >> $L; exit 0; }
echo "$(date +%T) $c: R7 on $cands" >> $L
(cd $C && MEM=8g ./local_rx.sh R7 cx_$c 0-19 $cands 8>&-)
flock 8
python3 research/task_gen/compose/select.py $P/stage2.jsonl --stage1 $P/stage1.jsonl --tsv $P/select_all.tsv > /dev/null 2>> $L
(head -1 $P/select_all.tsv; awk -F'\t' '$3=="oracle_R7"' $P/select_all.tsv) > $P/select_${c}_r7.tsv
n=$(($(wc -l < $P/select_${c}_r7.tsv) - 1))
echo "$(date +%T) $c: R7 done, $n rescued" >> $L
tail -n +2 $P/select_${c}_r7.tsv | cut -f1-4 >> $L
if [ $n -gt 0 ]; then
  python3 research/task_gen/compose/dedup.py $P/select_${c}_r7.tsv --stage1 $P/stage1.jsonl --out $P/select_${c}_r7_dedup.tsv 2>&1 | tail -1 >> $L
  if [ $(($(wc -l < $P/select_${c}_r7_dedup.tsv) - 1)) -ne $n ]; then
    echo "$(date +%T) $c: dedup dropped an R7 rescue; not generated" >> $L
  else
    DATA=v3 adapter/build_batch3.sh $P/select_${c}_r7.tsv > $P/build_r7.log 2>&1
    grep '^datasets/' $P/build_r7.log > $C/${c}_r7_tasks.txt
    for t in $(cat $C/${c}_r7_tasks.txt); do git ls-files --error-unmatch $t/task.toml > /dev/null 2>&1 && echo "TRACKED $t" >> $L; done
    queue r7$c $C/${c}_r7_tasks.txt
  fi
fi
flock -u 8
echo "$(date +%T) $c: done" >> $L

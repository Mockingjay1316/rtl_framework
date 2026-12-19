#!/bin/bash
# cx_v1d started before run_ladder.sh had MEM: kill any of its flow containers above 12 GB (the cap elsewhere is 8 GB)
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
while ! grep -q PIPELINE_DONE $C/cx_v1d/stage2.log 2>/dev/null; do
  for c in $(docker ps -q); do
    m=$(docker inspect -f '{{range .Mounts}}{{.Source}} {{end}}' $c 2>/dev/null)
    case "$m" in *cx_v1d/flow_runs/work/*) ;; *) continue ;; esac
    u=$(docker stats --no-stream --format '{{.MemUsage}}' $c 2>/dev/null | awk '{print $1}')
    case "$u" in *GiB) g=${u%GiB}; if [ "${g%.*}" -ge 12 ]; then
      echo "$(date +%T) kill $c $u $(echo $m | grep -o 'work/[^ /]*' | head -1)" >> $C/watchdog_v1d.log; docker kill $c > /dev/null; fi ;; esac
  done
  sleep 15
done

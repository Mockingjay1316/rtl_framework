#!/bin/bash
# Swap round 6's stage-C loop cls6C_loop.sh (pid 2264542) for cls6C_loop2.sh, whose twin test skips files: wait until
# the old loop sleeps between iterations, stop it and its sleep, then run the new loop.
S=/tmp/claude-1000/s/593711279443/scratchpad
old=2264542
while :; do
  sp=$(pgrep -P $old -x sleep)
  [ -n "$sp" ] && break
  ps -p $old > /dev/null || break
  sleep 10
done
if ps -p $old > /dev/null; then kill $old; sleep 1; [ -n "$sp" ] && kill $sp 2>/dev/null; fi
echo "$(date +%T) swapped to cls6C_loop2.sh" >> $S/cls6C_loop.log
exec $S/cls6C_loop2.sh

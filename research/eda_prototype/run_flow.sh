#!/bin/sh
# Usage (inside container): run_flow.sh <design_dir> [extra librelane args]
# Runs the full LibreLane Classic flow and reports wall time + cgroup peak memory.
set -u
d=$1; shift
cd "$d"
start=$(date +%s.%N)
librelane --pdk-root "${PDK_ROOT:-/pdk}" --pdk sky130A --scl sky130_fd_sc_hd "$@" config.* 
rc=$?
end=$(date +%s.%N)
echo "FLOW_EXIT=$rc WALL_S=$(python3 -c "print(round($end-$start,1))") CGROUP_PEAK_MEM_MB=$(( $(cat /sys/fs/cgroup/memory.peak 2>/dev/null || echo 0) / 1048576 ))"
exit $rc

#!/usr/bin/env bash
# Run the full LibreLane flow on many designs, N at a time, each pinned to its own cpuset,
# with LibreLane's thread pools capped to the slot size (as a Harbor trial with cpus=K would need).
#
# usage: run_ladder.sh <image> <designs_src_dir> <out_dir> "<cpuset> <cpuset> ..." <design> [design ...]
#   e.g. run_ladder.sh eda-test/sky130-librelane:3.0.17 ./llci ./out "5-8 15-18" spm gcd
# Writes <out_dir>/results.tsv (design, slot, exit, wall_s) and per-design logs; run dirs stay in <out_dir>/work.
# Optional env LL_EXTRA: extra librelane arguments, e.g. LL_EXTRA="--to OpenROAD.STAPrePNR".
# Optional env PRUNE=1: after each run delete heavy intermediates (odb/def/gds/mag/spef/sdf/lib outside
# final/, and final gds/mag/lib/sdf/spice), keeping reports, metrics, netlists, final odb/def/spef.
# Optional env MEM: memory cap per run (docker --memory, e.g. MEM=8g; the Harbor tasks give the agent 8 GB). A run
# over the cap is killed (exit 137 in results.tsv) instead of exhausting the host; unset = no cap.
# Optional env TIMEOUT: wall-clock cap per run (timeout(1) duration, e.g. TIMEOUT=30m). A run over it is stopped
# and its container killed (exit 124 in results.tsv); unset = no cap.
set -u
IMG=$1; SRC=$(realpath "$2"); OUT=$3; SLOTS=($4); shift 4
mkdir -p "$OUT/work" "$OUT/logs"; OUT=$(realpath "$OUT")
Q="$OUT/queue"; : > "$Q"; for d in "$@"; do echo "$d" >> "$Q"; done
[ -f "$OUT/results.tsv" ] || printf 'design\tslot\texit\twall_s\n' > "$OUT/results.tsv"

pop() {  # atomically pop the first line of the queue
  exec 9>"$Q.lock"; flock 9
  local first; first=$(head -n1 "$Q"); [ -n "$first" ] && sed -i '1d' "$Q"
  flock -u 9; echo "$first"
}

worker() {
  local cs=$1 n
  n=$(( $(echo "$cs" | tr ',' '\n' | awk -F- '{s+= (NF==2? $2-$1+1 : 1)} END{print s}') ))
  while :; do
    local d; d=$(pop); [ -z "$d" ] && break
    rm -rf "$OUT/work/$d"; cp -r "$SRC/$d" "$OUT/work/$d"
    local cfg
    for c in config.json config.yaml config.tcl; do [ -f "$OUT/work/$d/$c" ] && { cfg=$c; break; }; done
    [ -z "${cfg:-}" ] && { printf '%s\t%s\t%s\t%s\n' "$d" "$cs" NOCFG 0 >> "$OUT/results.tsv"; continue; }
    local t0 t1 rc
    t0=$(date +%s.%N)
    local name="ladder_$$_${RANDOM}${RANDOM}" pre=()
    [ -n "${TIMEOUT:-}" ] && pre=(timeout --kill-after=60 "$TIMEOUT")
    "${pre[@]}" docker run --rm --name "$name" --network none --cpuset-cpus="$cs" ${MEM:+--memory="$MEM" --memory-swap="$MEM"} --user "$(id -u):$(id -g)" -e HOME=/tmp \
      -e _OPENLANE_MAX_CORES="$n" -v "$OUT/work/$d:/d" -w /d "$IMG" \
      librelane --pdk-root /opt/pdks --pdk sky130A --scl sky130_fd_sc_hd --run-tag ladder --overwrite ${LL_EXTRA:-} "$cfg" \
      > "$OUT/logs/$d.log" 2>&1
    rc=$?
    [ "$rc" = 124 ] || [ "$rc" = 137 ] && docker kill "$name" > /dev/null 2>&1
    t1=$(date +%s.%N)
    if [ "${PRUNE:-0}" = 1 ] && [ -d "$OUT/work/$d/runs" ]; then
      find "$OUT/work/$d/runs" -type f -not -path '*/final/*' \( -name '*.odb' -o -name '*.def' -o -name '*.gds' \
        -o -name '*.mag' -o -name '*.spef' -o -name '*.sdf' -o -name '*.lib' -o -name '*.spice' -o -name '*.v.gz' \) -delete
      rm -rf "$OUT/work/$d/runs"/*/final/{gds,mag,klayout_gds,lib,sdf,spice,mag_gds} "$OUT/work/$d/runs"/*/tmp
    fi
    printf '%s\t%s\t%s\t%.1f\n' "$d" "$cs" "$rc" "$(echo "$t1 - $t0" | bc)" >> "$OUT/results.tsv"
    unset cfg
  done
}

for s in "${SLOTS[@]}"; do worker "$s" & done
wait
echo ALL_DONE

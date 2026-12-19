#!/usr/bin/env bash
# Host-side smoke test of the EDA image: full RTL->GDS flow on each design + tool tests, offline, as the host user.
# Usage: ./run_matrix.sh <image> <out_dir> [design ...]      (default designs: counter8 spm picorv32)
# Writes <out_dir>/summary.tsv and per-design logs; prints one line per design.
set -uo pipefail
IMG=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); shift 2
if [ $# -gt 0 ]; then DESIGNS=("$@"); else DESIGNS=(counter8 spm picorv32); fi
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$OUT/work"; mkdir -p "$OUT/work"; cp -r "$HERE/designs" "$HERE/tests" "$HERE/run_flow.sh" "$OUT/work/"
RUN=(docker run --rm --network none --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$OUT/work:/work" -w /work "$IMG")

echo -e "design\texit\twall_s\tcells\tarea_um2\tsetup_ws_ns\thold_ws_ns\tpower_mW\tmagic_drc\tklayout_drc\tlvs\tantenna_nets\troute_drc" > "$OUT/summary.tsv"
for d in "${DESIGNS[@]}"; do
  t0=$(date +%s.%N)
  "${RUN[@]}" sh /work/run_flow.sh "/work/designs/$d" > "$OUT/flow_$d.log" 2>&1; rc=$?
  wall=$(python3 -c "print(round($(date +%s.%N)-$t0,1))")
  m=$(ls -t "$OUT"/work/designs/"$d"/runs/*/final/metrics.json 2>/dev/null | head -1)
  row=$(python3 - "$m" <<'EOF'
import json, sys
try: m = json.load(open(sys.argv[1]))
except Exception: print("\t".join(["NA"] * 10)); sys.exit()
g = lambda k, s=1: (round(m[k] * s, 3) if isinstance(m.get(k), (int, float)) else "NA")
print("\t".join(map(str, [g("design__instance__count__stdcell"), g("design__instance__area__stdcell"),
  g("timing__setup__ws"), g("timing__hold__ws"), g("power__total", 1000), g("magic__drc_error__count"),
  g("klayout__drc_error__count"), g("design__lvs_error__count"), g("antenna__violating__nets"), g("route__drc_errors")])))
EOF
)
  echo -e "$d\t$rc\t$wall\t$row" | tee -a "$OUT/summary.tsv"
done

gds=$(ls -t "$OUT"/work/designs/counter8/runs/*/final/gds/counter8.gds 2>/dev/null | head -1)
"${RUN[@]}" sh /work/tests/run_tool_tests.sh /tmp/tooltest "${gds:+/work/${gds#"$OUT/work/"}}" > "$OUT/tooltests.log" 2>&1
grep '^RESULT' "$OUT/tooltests.log"

#!/bin/sh
# usage (inside the EDA image): scan_one.sh <design dir with config.json>   -> prints JSON line
d=$1; cd "$d" || exit 1
top=$(python3 -c "import json;print(json.load(open('config.json'))['DESIGN_NAME'])")
files=$(python3 -c "import json;print(' '.join(f.replace('dir::','') for f in json.load(open('config.json'))['VERILOG_FILES']))")
yosys -q -l /tmp/scan_$$.log -p "read_verilog -sv -DSYNTHESIS $files; hierarchy -top $top; proc; flatten; opt_clean; write_json /tmp/scan_$$.json" >/dev/null 2>&1 \
  && python3 /scan/clock_scan.py /tmp/scan_$$.json "$top" || echo '{"error": "yosys"}'
rm -f /tmp/scan_$$.json /tmp/scan_$$.log

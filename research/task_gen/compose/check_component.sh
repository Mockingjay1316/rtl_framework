#!/bin/bash
# Inside the EDA image: for each TT design dir given, print one JSON line with pin usage and whether its own
# cocotb test passes at RTL.  usage: check_component.sh <tools dir> <design dir> [...]
TOOLS=$1; shift
for d in "$@"; do
  name=$(basename "$d")
  cd "$d" || continue
  top=$(python3 -c "import json;print(json.load(open('config.json'))['DESIGN_NAME'])")
  files=$(python3 -c "import json;print(' '.join(f.replace('dir::','') for f in json.load(open('config.json'))['VERILOG_FILES']))")
  pu='{"used": null}'
  if yosys -q -p "read_verilog -sv -DSYNTHESIS $files; hierarchy -top $top; proc; flatten; opt_clean; write_json /tmp/pu.json" >/dev/null 2>&1; then
    pu=$(python3 "$TOOLS/port_usage.py" /tmp/pu.json "$top")
  fi
  res=none
  if [ -f test/Makefile ] && [ -f test/test.py ]; then
    ( cd test && rm -rf sim_build results.xml && timeout 300 make SIM=icarus > /tmp/test_$name.log 2>&1 )
    if [ -f test/results.xml ]; then
      res=$(python3 - test/results.xml <<'EOF'
import sys, xml.etree.ElementTree as ET
t = ET.parse(sys.argv[1]).getroot()
cases = t.findall(".//testcase"); bad = [c for c in cases if c.find("failure") is not None or c.find("error") is not None]
print(f"{len(cases)-len(bad)}/{len(cases)}")
EOF
)
    else
      res="no_results:$(grep -m1 -oE 'Error[^\n]{0,80}|error[^\n]{0,80}' /tmp/test_$name.log | head -1 | tr -d '"')"
    fi
  fi
  python3 -c "import json,sys; pu=json.loads(sys.argv[3]); print(json.dumps({'name': sys.argv[1], 'top': sys.argv[2], 'test': sys.argv[4], **pu}))" "$name" "$top" "$pu" "$res"
done

#!/bin/bash
# Check one candidate component: copy its prepared dir to compose/comp3/<d>, then in the test image run its own cocotb
# test (cocotb 2.0.1 when the Makefile names COCOTB_TEST_MODULES, else 1.9.2) with compose/check_component.sh, and
# count latches and flip-flop clocks with compose/comp_static.py. Prints one JSON line.
S=/tmp/claude-1000/s/593711279443/scratchpad
C=$S/compose
TG=/home/mockingjay/research/rtl_framework/research/task_gen
d=$1
src=$(ls -d $S/tt_prep_r[3-7]/$d 2>/dev/null | head -1)
[ -n "$src" ] || { echo "{\"name\": \"$d\", \"error\": \"not prepared\"}"; exit 0; }
rm -rf $C/comp3/$d && cp -r $src $C/comp3/$d
timeout 900 docker run --rm --network none --cpus=1 --memory=4g --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v $C/comp3/$d:/c/$d -v $TG/compose:/tools:ro eda-test/sky130-librelane-tb:3.0.17 bash -c '
cd /c/'$d'
grep -q COCOTB_TEST_MODULES test/Makefile 2>/dev/null || export PATH=/opt/cocotb19/bin:$PATH
top=$(python3 -c "import json;print(json.load(open(\"config.json\"))[\"DESIGN_NAME\"])")
files=$(python3 -c "import json;print(\" \".join(f.replace(\"dir::\",\"\") for f in json.load(open(\"config.json\"))[\"VERILOG_FILES\"]))")
st="{}"
yosys -q -p "read_verilog -sv -DSYNTHESIS $files; hierarchy -top $top; proc; flatten; opt_clean; write_json /tmp/st.json" > /dev/null 2>&1 && st=$(python3 /tools/comp_static.py /tmp/st.json $top)
cc=$(bash /tools/check_component.sh /tools /c/'$d' 2>/dev/null | tail -1)
python3 -c "import json,sys; a=json.loads(sys.argv[1] or \"{}\"); a.update(json.loads(sys.argv[2])); print(json.dumps(a))" "$cc" "$st"
' 2>/dev/null || echo "{\"name\": \"$d\", \"error\": \"docker exit $?\"}"

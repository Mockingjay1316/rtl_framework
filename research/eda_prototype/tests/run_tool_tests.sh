#!/bin/sh
# Usage (inside container): sh /work/tests/run_tool_tests.sh <out_dir> [gds_path]
# Exercises iverilog, verilator (lint + sim), cocotb, SymbiYosys and KLayout batch mode.
T=/work/tests
OUT=${1:-/tmp/tooltest}; GDS=${2:-}
rm -rf "$OUT"; mkdir -p "$OUT"; cp -r $T/* "$OUT"/; cd "$OUT"
res() { echo "RESULT $1: $2"; }

echo "== iverilog"; (cd iverilog && iverilog -g2012 -o tb.vvp tb_counter8.v ../counter8.v && vvp -n tb.vvp | tee sim.log) && grep -q '^PASS' iverilog/sim.log && res iverilog PASS || res iverilog FAIL

echo "== verilator lint"; verilator --lint-only -Wall counter8.v && res verilator_lint PASS || res verilator_lint FAIL

echo "== verilator sim (--binary needs C++ compiler + make)"
(cd verilator && verilator --cc --exe --build -j 4 ../counter8.v sim_main.cpp --top-module counter8 -o Vsim >build.log 2>&1 && ./obj_dir/Vsim | tee run.log) && grep -q PASS verilator/run.log && res verilator_sim PASS || { tail -5 verilator/build.log; res verilator_sim FAIL; }

echo "== cocotb"
if command -v cocotb-config >/dev/null 2>&1; then
  (cd cocotb && make SIM=icarus > run.log 2>&1; tail -12 run.log) ; grep -qE "FAIL=0" cocotb/run.log && grep -qE "PASS=1" cocotb/run.log && res cocotb PASS || res cocotb FAIL
else res cocotb "MISSING (cocotb-config not found)"; fi

echo "== SymbiYosys (abc engines, no SMT solver required)"
(cd sby && sby -f counter8_abc.sby > abc.log 2>&1; grep -E "DONE|summary" abc.log | tail -4); grep -q "DONE (PASS" sby/counter8_abc_prove/logfile.txt 2>/dev/null && grep -q "DONE (PASS" sby/counter8_abc_bmc/logfile.txt && res sby_abc PASS || res sby_abc FAIL

echo "== SymbiYosys (smtbmc + yices)"
(cd sby && sby -f counter8.sby > smt.log 2>&1; grep -E "DONE|ERROR" smt.log | tail -4); grep -q "DONE (PASS" sby/counter8_prove/logfile.txt 2>/dev/null && res sby_smtbmc_yices PASS || res sby_smtbmc_yices FAIL

echo "== KLayout batch"
if [ -n "$GDS" ]; then
  klayout -b -r klayout/gds_info.py -rd gds="$GDS" -rd out="$OUT/klayout/out.oas" && res klayout_batch PASS || res klayout_batch FAIL
  klayout -zz -v >/dev/null 2>&1 && res klayout_zz PASS || res klayout_zz FAIL
fi

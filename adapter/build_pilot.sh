#!/usr/bin/env bash
# The exact generator calls behind datasets/sky130-pd-pilot. Inputs are research outputs (prepared Tiny Tapeout
# projects, a composition instance, make_oracle.py results); SRC points at where they were produced.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=${SRC:-/tmp/claude-1000/s/593711279443/scratchpad}
OUT=${OUT:-datasets/sky130-pd-pilot}
python3 adapter/generate.py closure --design "$SRC/tt_prep/ttsky25a__tt_um_axi4lite_top" --oracle R4 --controls R1 \
  --passing-recipes "R3, R4, R5" \
  --fail-note "the flow finishes but 4 nets violate max transition (by up to 0.13 ns; their drivers are weak 1x repair buffers)" \
  --oracle-flow-sec 65.7 --out "$OUT"
python3 adapter/generate.py pipeline --design "$SRC/pipe/LH/orig" --period 8 --max-latency 2 \
  --oracle-rtl "$SRC/pipe/LH/ret2/src/pipe.v" --oracle-recipe R1 --control "naive2=$SRC/pipe/LH/naive2/src/pipe.v:R1" \
  --bound-note "its zero-wire synthesis bound at 8 ns is −2.47 ns (best of four synthesis strategies, ideal clocks, no wire delay), so even perfect placement and routing would miss timing." \
  --oracle-flow-sec 59.0 --out "$OUT"
python3 adapter/generate.py compose --instance "$SRC/compose/pilot_v0/inst/cx_tmkong_rgb_m_MichaelBell_" \
  --comp-a "$SRC/compose/comp/tt08__tt_um_tmkong_rgb_mixer" --comp-b "$SRC/compose/comp/tt09__tt_um_MichaelBell_rle_vga" \
  --oracle R4 --controls R4 --oracle-flow-sec 95.8 --out "$OUT"

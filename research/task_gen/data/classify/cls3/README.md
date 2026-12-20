# Classification round 3 (cls3)

A fresh batch of Tiny Tapeout designs, prepared and classified the way round 2 (`../cls2/`) classified the 300
of the clock scan.

**Draw (`draw.json`, `set.txt`).** From the TT table (`research/task_supply/data/tt_sky130_projects_full.csv`):
Verilog or SystemVerilog, 9-corner metrics, repo reachable, a license in the table, not already prepared (the
clock scan's 300 and the first classification's designs), at most 8,000 cells, and dirty by TT's own metrics
(setup or hold violations or negative setup slack, max slew, max cap, antenna, or DRC). 701 designs qualify; 240
were drawn (sorted, then shuffled with `random.Random(20261220)`, first 240). Round 2 ran every dirty design of a
random eligible sample instead; drawing only dirty designs skips the clean ones that stage A would discard.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` cloned each repo at its taped-out commit
and wrote the TT-equivalent LibreLane config (into `tt_prep_r3`). 237 prepared; 3 tt07 repos without
`src/config.json` were skipped (the script now skips a repo without the TT layout instead of stopping).

**Stage A (`stageA_plan_l.json`, `stageA_plan_r.json`).** The default flow at each design's TT clock, 30-minute
cap: 158 designs locally (`cls3l`, CPUs 16-19 and 4-7) and 79 on amd64 (`cls3r`, `remote_cls3r.sh`, every third
design by cell count). Stages B and C follow as in round 2 (`cls3B_loop.sh` on CPUs 8-11 and 12-15,
`cls3C_loop.sh` on two floating slots once round 2's stage C is done).

**Duplicates (`skip.txt`).** The draw excluded the exact shuttle/macro names already prepared, but not the same
repo taped out on another shuttle. 22 of the 237 share a repo with a design prepared before (urish_simon,
rebeccargb_vga_pride and rebeccargb_hardware_utf8 each on several shuttles, and others). `round2.py` now skips the
designs listed in `<B>/skip.txt` at stages B and C; five of them had reached stage B before the list was added,
and two (meriac_play_tune, rebeccargb_hardware_utf8) went through stage C as well. None becomes a task.

**Flow records.** `stageA_flows.jsonl` (cls3l and cls3r), `stageB_plan.json` / `stageB_flows.jsonl`,
`stageB2_plan.json` / `stageB2_flows.jsonl` and `stageC_plan.json` / `stageC_flows.jsonl`, in the format of round 2.
They are snapshots while the round runs, refreshed with each commit that adds tasks. When stage B's queue backed up,
designs whose flows had not started moved from the back of it to overflow directories that run on other slots
(`cls3B_overflow.sh`): `stageB2` (10 designs, one floating slot), `stageB3` (10, one floating slot once stageB2
was done) and `stageB4` (half of the rest, on stage A's two slots once local stage A ends). `round2.py` reads them
together as stage B. Stage C does the same (`overflow.sh`, which moves only designs none of whose flows has
started): `stageC2` takes half of stage C's unstarted designs onto 8-11 and 12-15 once stage B's last pass there
ends.

**Gate-level screen.** Each oracle flow is checked with `../../../classify/gl_screen.py` (the grader's
gate-level check on the flow's final netlist, three seeds) before its task is generated, after ultra_tiny_cpu
failed that check at validation.

## Tasks (`adapter/build_batch7.sh`)

Defaults that ran on amd64 (cls3r) were rerun locally (`rerunA`) for the per-net slew detail when the host went
offline; each rerun gave the recorded values exactly.

| task | clock | oracle | passing recipes | default flow fails on |
|---|---|---|---|---|
| closure-dlfloatmac | 25 ns | D4R4 | D4R4 | setup and slew |
| closure-gamepad_pmod_demo | 20 ns | D4R4 | D4R1, D4R4 | slew |
| closure-ariamitragames | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (5 nets) |
| closure-tinytone | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (10 nets) |
| closure-mbist | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (4 nets) |
| closure-bad_ode_plotter_vga | 20 ns | R1 | R1, D4R4 | slew (7 nets) |
| closure-serdes | 20 ns | R1 | every repair recipe | slew (7 nets) |
| closure-simonsays | 20 ns | D4R4 | D4R1, D4R4 | slew (10 nets) |
| closure-sjsu | 20 ns | D4R4 | D4R4 | slew (21 nets) |
| closure-sjsu_vga_music | 20 ns | R1 | every repair recipe | slew (2 nets) |
| closure-melody_generator_jlanordhal | 20 ns | SD4 | SD4, R1, R5, R6, D4R1, D4R4 | slew (9 nets) |
| closure-bch_code_15_7_2 | 20 ns | R6 | R6, D4R4 | slew (4 nets); flows take 11-15 min |
| closure-chidam_secengine | 20 ns | D4R4 | D4R4 | slew (54 nets) and cap; perturbations clamped (80%), t+1..t+4 fail |
| closure-demoscenettsky | 20 ns | D4R4 | D4R4 | slew (26 nets); perturbations clamped (67%), t+1..t+4 fail |
| closure-present | 20 ns | D4R4 | D4R4 | slew (51 nets) and cap; perturbations clamped (75%), t+1..t+4 fail |
| closure-dheeeraaj_sine_chirp_beacon | 20 ns | R6 | R6, R3, R4, R5, R7, D4R4 | slew (5 nets) |
| closure-sriaxi4lite_top | 20 ns | D4R1 | D4R1, D4R4, R5 | slew (4 nets) |
| closure-cfg_wdt | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (5 nets) |
| closure-advun | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (13 nets) |
| closure-amin_hong_ooo_cpu | 20 ns | D4R4 | D4R4 | slew (26 nets) |
| closure-arfanghani_design2_top | 20 ns | R1 | every repair recipe | slew (9 nets) |
| closure-basic_na | 20 ns | R1 | every repair recipe but R5 (memory) | slew (8 nets) |
| closure-signal_detector | 20 ns | R1 | every repair recipe | slew (1 net) |
| closure-gen_onda | 20 ns | R1 | every repair recipe but D4R4 | slew (9 nets) |
| closure-jasonbrave_terre | 20 ns | R1 | R1, R3, R4, R6, R7, D4R4 | slew (21 nets) |
| closure-krv8_ieee | 20 ns | R4 | R4, R7, D4R4 | slew (11 nets) |

Not added: ultra_tiny_cpu (its R4 netlist fails the gate-level check at validation), enjimneering_tts_top (both
passing netlists, R5 and D4R4, fail the gate-level screen: 3,991 mismatches, the RTL leaves 25,108 output
bit-cycles X), lcd_controller_Andres078 (a density perturbation passes), meriac_play_tune and
rebeccargb_hardware_utf8 (duplicates), cycho (both passing netlists fail the gate-level screen), LFSR, advaittej_stopwatch and sap_alexanderholden (no clean control: every
recipe passes, SD4 included; only the density perturbations fail).

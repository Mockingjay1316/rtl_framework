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
They are snapshots while the round runs, refreshed with each commit that adds tasks. `stageB2` holds 10 designs
moved from stage B's queue to an overflow directory (`pipe_search.py flows ../cls3B2 --slots 0-19`) when that
queue backed up; no flow of theirs had started.

**Gate-level screen.** Each oracle flow is checked with `../../../classify/gl_screen.py` (the grader's
gate-level check on the flow's final netlist, three seeds) before its task is generated, after ultra_tiny_cpu
failed that check at validation.

## Tasks (`adapter/build_batch7.sh`)

| task | clock | oracle | passing recipes | default flow fails on |
|---|---|---|---|---|
| closure-dlfloatmac | 25 ns | D4R4 | D4R4 | setup and slew |
| closure-gamepad_pmod_demo | 20 ns | D4R4 | D4R1, D4R4 | slew |
| closure-ariamitragames | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (5 nets) |
| closure-tinytone | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (10 nets) |
| closure-mbist | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (4 nets) |

Not added: ultra_tiny_cpu (its R4 netlist fails the gate-level check at validation), lcd_controller_Andres078 (a
density perturbation passes), meriac_play_tune and rebeccargb_hardware_utf8 (duplicates).

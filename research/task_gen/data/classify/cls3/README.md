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

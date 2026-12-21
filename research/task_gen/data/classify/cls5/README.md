# Classification round 5 (cls5)

The last batch from the same pool as rounds 3 and 4 (`../cls3/`, `../cls4/`), classified the same way.

**Draw (`draw.json`, `set.txt`).** Round 4's draw rebuilt (same filter, `random.Random(20261220)`, repo
deduplication) reproduces round 3's first 240 and round 4's 240 exactly; of the 377 distinct-repo designs after
round 3, round 5 takes the 137 that round 4 left.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r5`: 134 of 137 prepared (tt07's
28add11_QOAdecode and calonso88_74181 have no `src/config.json`; ttsky25b's sleepy_module's layout does not parse).
Their git remotes match none of the 775 repos prepared before and none repeats within the round.

**Stage A (`stageA_plan_l.json`, `stageA_plan_m.json`, `cls5A.sh`).** The default flow at each design's TT clock,
30-minute cap: 89 designs on CPUs 8-11 and 12-15 (`cls5l`) and 45, every third by cell count, on CPUs 4-7
(`cls5m`). Stages B and C (`cls5B_loop.sh`, `cls5C_loop.sh`) follow as in round 4, each on one floating slot.

**Overflow.** Once round 4's stage-C loop finished, half of `cls5l`'s unstarted designs (27) moved to `cls5l2` on
a floating slot (`../cls4/overflow.sh`; `stageA_plan_l.json` is `cls5l`'s plan before the move, `stageA_plan_l2.json`
the moved part), and the stage-B loop was swapped for `cls5B_loop2.sh`, which also reads `cls5l2`. Once `cls5m` was
done and `cls5l` had one design left, half of stage B's unstarted designs moved to `cls5B2` on CPUs 4-7, 8-11 and 12-15, and the stage-C loop was swapped
for `cls5C_loop2.sh`, which also waits for `cls5B2`. After composite chunk v16a, half of stage B's unstarted
designs (7) moved to `cls5B3` on CPUs 16-19, and the stage-C loop was swapped again for `cls5C_loop3.sh`, which waits
for every stage-B twin.
Stage A is done: all 134 ran a default flow.
The stage-B loop reads new stage-A results only between its flow runs; when one run that had lasted from 06:25 to
10:02 ended, it added the last 39 stage-B designs, and half of them (19) moved to `cls5B4` on a floating slot
(`../cls4/overflow.sh`). Stage B is done (`CLS5B_DONE`, and every twin's log ends `<name>_DONE`).
Stage C is done: the 37 designs with a passing stage-B recipe ran its ten recipes (370 runs). `cls5C_loop3.sh`'s
twin test (`ls -d cls5B[0-9]*`) also matched the twins' log files (`cls5B2.log`, ...), whose `<name>_DONE` line never
comes, so the loop could not stop by itself; it was stopped by hand at 16:00 on 2026-12-21, after its stage-C step had
read all 85 stage-B designs and added none for an hour, and `CLS5C_DONE` was written to its log then. Every one of
the 37 is a task (`adapter/build_batch9.sh`) or is listed under "Not added".

**Checks before a task is made** are round 4's (`../cls4/README.md`).

## Tasks

`adapter/build_batch9.sh`.

| task | clock | oracle | passing recipes | failure |
|---|---|---|---|---|
| closure-mroblesh | 20 ns | SD4 | SD4, R5, R6, D4R1, D4R4 | slew (1 net); R3, R4 and R7 fix it but miss setup by 0.03-0.09 ns |
| closure-uartmain | 20 ns | R6 | R4, R5, R6, R7, D4R1, D4R4 | slew (3 nets) |
| closure-algofoogle_vga | 40 ns | R4 | R4, R7 | slew (38 nets); three perturbations clamped, t+2..t+4 for the noise test |
| closure-chiranjitpatel_multiplier | 20 ns | D4R1 | D4R1, D4R4 | setup on input-to-output paths (-0.38 ns); ttcad25a's tt_um_multiplier, named after its repo |
| closure-will_keen_solitaire | 20 ns | R7 | R7, D4R4 | slew (25 nets) |
| closure-mng2_2ncos | 20 ns | R1 | R1, R4, R7 | slew (9 nets); fills 68% of the core, t+1..t+4 for the noise test |
| closure-nebula | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (8 nets) |
| closure-bfd100_logic | 20 ns | R4 | R4, R5, R7, D4R1, D4R4 | slew (4 nets) |
| closure-fibonacci_joaobortolace | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (10 nets) |
| closure-katomata | 20 ns | R4 | R4 | slew (39 nets); fills 64.6% of the core, t+1..t+4 for the noise test |
| closure-median_mad | 20 ns | D4R4 | R5, D4R4 | slew (10 nets); R1, R3, R4, R6 and R7 reach the 7 GiB memory cap in post-GPL repair |
| closure-costinemanuelv_gps_daily_trigger | 20 ns | R4 | R4, R7 | slew (9 nets); fills 70.1% of the core, t+1..t+4 for the noise test |
| closure-gina_env_monitor | 20 ns | R7 | R7, D4R4 | slew (26 nets) and capacitance (1 pin); fills 70.9% of the core, t+1..t+4 for the noise test |
| closure-lukasdragoste_vga_patterns | 20 ns | D4R4 | D4R4 | setup on input-to-output paths (-0.73 ns) and slew (6 nets) |
| closure-markr_transientshaper | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (3 nets) |
| closure-yphoenixs_morse | 20 ns | R4 | R3, R4, R5, R7, D4R1 | slew (9 nets); ttsky25b's tt_um_morse, named after its repo |
| closure-sollysle_mac_8bits | 20 ns | R4 | R4 | slew (28 nets); fills 70.3% of the core, t+1..t+4 for the noise test; the DELAY recipes fail detailed placement |
| closure-salihomerongun_basic8 | 20 ns | D4R4 | D4R4 | slew (27 nets), setup met by only 1.07 ns; R4 and R7 miss setup by about 1 ns |
| closure-evangibsonsmith_bn_lif | 20 ns | D4R1 | D4R1, D4R4 | slew (11 nets), setup met by only 0.50 ns; R4, R5 and R7 fix the slew but miss setup |
| closure-snn_afib_detector | 20 ns | R4 | R3, R4, R7, D4R4 | slew (6 nets); fills 62.4% of the core, t+1..t+4 for the noise test |
| closure-vedam_dual_port_ram | 20 ns | R4 | R4, R7, D4R4 | slew (19 nets) |
| closure-jackthoene_nuplace3 | 20 ns | R1 | R1, R6, D4R4 | slew (2 nets); macro youweiterrylu, named after its repo |
| closure-ericpearson_pump_out | 20 ns | R6 | R6, D4R4 | slew (29 nets), setup met by only 1.32 ns; fills 63.3% of the core, t+1..t+4 for the noise test |
| closure-aveliz_vendingmachine | 20 ns | R4 | R3, R4, R5, R7 | slew (2 nets); D4R1 and D4R4 reach the 7 GiB memory cap |
| closure-bastian_pwmgen | 20 ns | SD4 | SD4, R3, R4, R5, R7, D4R1, D4R4 | slew (1 net); controls R1 and R6 |
| closure-richardvarens_maze | 20 ns | R1 | R1, R3, R4, R6, R7, D4R4 | slew (10 nets) |
| closure-sparkypaz_viterbi | 100 ns | R4 | R4, R7 | slew (14 nets); fills 59.5% of the core, so n-1 and n-2 place as the default; n+1, n+2 and t+3, t+4 fail |
| closure-vaishnavipatil5_configurable_cam | 20 ns | D4R4 | D4R4 | slew (4 nets) |
| closure-joeycastillo_lcd | 20 ns | R4 | R4, R5, R7, D4R1, D4R4 | slew (7 nets) |

## Not added

| design | why |
|---|---|
| tt09 Nishanth_RISCV (Nishanth2969/TT_RISCV) | a copy: KoushikCSN_RISCV's 14 RTL files but for the top module's name (`closure-koushikcsn_riscv`, round 4), with the same failure (`classify/dup_check.py`) |
| tt09 riscv_mini (RickGao/RISC-V-Mini) | the same design again: its top includes KoushikCSN_RISCV's `alu2.v` and `register2.v` (as `alu.v`, `register.v`), the only files that top uses, and every recipe gives the same result |
| ttsky26b morse_code (IsaiSHL/IEEE_NanoIPN_D3) | a copy: nlanderso_morse_code's 4 RTL files but for `tt_um_*` names (`closure-nlanderso_morse_code`, round 4); the same account's IEEE_NanoIPN_D1 was the copy of 8_bit_cpu removed earlier |
| ttsky26b theandelope_checkers (TheAndelope/tt_um_theandelope_checkers) | a copy of `closure-urish_rings` (round 4): the same `project.v` but for `tt_um_*` names, the same `hvsync_generator.v` but for CRLF line endings, the same config and the same 0.03 ns setup miss; `dup_check.py` now ignores line endings |
| ttsky26a cfar_nobuzzer, ttsky25a uart, ttsky26e rvce_2ff_sync | no clean control: every recipe passes, SD4 included |
| ttsky26b isalopez9_memory_game | every recipe but SD4 passes, but the R1, R4, R6 and D4R1 netlists all fail the gate-level screen the same way (seed 1: an X on `uo_out` at cycle 24 where the reference has 0) |

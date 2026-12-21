# Classification round 2 (cls2)

The 300 designs prepared for the clock scan (`tt_prep_scan`) do not overlap the 39 of the first classification.
TT's own metrics mark 211 of them dirty. All 211 ran the default flow at their TT clock, and
`research/task_gen/classify/round2.py` stages the rest (see `research/task_gen/README.md` §1, "Classification
round 2").

| File | What |
|---|---|
| `stageA_flows.jsonl` | default flow of each design (`pipe_search.py flows --recipes def`): 105 designs locally (`cls2l`), 106 on amd64 (`cls2r`, `remote_cls2r.sh`), 30-minute cap per flow |
| `stageB_plan.json`, `stageB_flows.jsonl` | R1, R4, D4R4 on each design whose default flow completes but fails signoff, minus designs without a LICENSE file and designs with unclocked register pins (`round2.py stageb`, `cls2B_only_loop.sh`) |
| `stageC_plan.json`, `stageC_flows.jsonl` | R3, R5, SD4, D4R1, R6, R7 and four density perturbations of the starting config (n-2..n+2) on each design where a stage-B recipe passes (`round2.py stagec`, `cls2C_loop.sh`) |

Each `*_flows.jsonl` line is one flow's signoff metrics (`pipe_search.py collect`); the job name is
`<design>__orig__P<clock>__<recipe>`. Stage A ran on both machines while stages B and C ran locally (arm64). Stage
B used two pinned 4-CPU slots, and stage C two 4-thread slots floating over all CPUs.

Notes:
- 49 of the 300 configs set the deprecated OpenLane 1 variable `PL_TARGET_DENSITY` (a fraction). LibreLane
  translates it and lets it override `PL_TARGET_DENSITY_PCT`, so density perturbations must move the old
  variable. The first runs of n-2..n+2 on SkyKing and uart_mvm moved only the new one; they were identical to
  the default and were re-run (`pipe_search.py recipe()` handles both). The first classification's 39 designs
  do not use the old variable.
- comm_ic_bhavuk passes D4R4 in stage B with 45 unclocked register pins. Fixing that needs constraints, not flow
  settings, so it is not a closure task (the filter that skips such designs was added after it ran).

Tasks so far (`adapter/build_batch6.sh`), all "tool-limited" (a library recipe passes, the density
perturbations fail):

| Task | Oracle | Also passes | Controls (fail) | Note |
|---|---|---|---|---|
| `closure-nicklausthompson_skyking` | R4 | R3, R7, D4R1, D4R4 | R1, R6, SD4, R5 | weak-buffer slew |
| `closure-uart_mvm` | R4 | R3, R5, R7, D4R1, D4R4 | R1, R6, SD4 | weak-buffer slew |
| `closure-customalu` | R4 | R3, R7, D4R1, D4R4 | R1, R6, SD4 | weak-buffer slew; R5 runs out of memory |
| `closure-8_bit_cpu` | R4 | R3, R7, D4R1, D4R4 | R1, R6, SD4, R5 | slew from logic cells and weak buffers |
| `closure-voting_machine` | SD4 | D4R1, D4R4 | R4, R1, R5 | every repair recipe on AREA 0 synthesis runs out of memory (7 GiB in post-placement repair) |
| `closure-top_axis_uart` | SD4 | R5, R7, D4R4 | R4, R6, R1, D4R1 | R4 is 4 slew violations short; R7 (R4 + post-GRT resizer timing) passes |
| `closure-alu_bns` | SD4 | R1, R6, D4R1, D4R4 | R4, R7, R5 | setup on input-to-output paths; the 1x-buffer exclusion costs them 0.03 ns |
| `closure-d_monteiro` | R1 | R6, D4R4 | R4, R7, SD4, D4R1 | the 1x-buffer exclusion leaves 3 slew violations; R5 runs out of memory |
| `closure-dff_mem` | R6 | R4, R7, D4R4 | R1, R3, SD4, D4R1 | every passing recipe leaves out heuristic diodes; R5 misses setup |
| `closure-purdue_socet_uart` | D4R4 | (none) | SD4, D4R1, R7, R4 | only the combination passes: SD4 leaves 6 slew violations, D4R1 10, and repair on AREA 0 synthesis trades slew for setup |
| `closure-rule30_vga` | SD4 | R1, R4, R6, R7, D4R1, D4R4 | R3, R5 | an easy one (40 ns clock); R3 and R5 still leave slew violations |
| `closure-scisneros29_bcr` | R4 | R5, R7, D4R4 | R1, R3, R6, SD4 | needs both the 1x-buffer exclusion and no heuristic diodes; each alone fails |
| `closure-benpayne_ps2_decoder` | SD4 | R3, R4, R5, R6, R7, D4R4 | R1, D4R1 | easy; only the recipes with heuristic diodes and no 1x-buffer exclusion fail |
| `closure-haydenevans_top` | D4R1 | D4R4 | SD4, R1, R6, R7, R4 | needs DELAY 4 synthesis plus repair; repair on AREA 0 synthesis trades slew for setup |
| `closure-meriac_play_tune` | SD4 | D4R1, R4, R5, R7 | D4R4, R1, R6, R3 | SD4 keeps +9.9 ns of setup slack; the AREA 0 recipes that exclude 1x buffers pass by 0.01-0.15 ns or miss (R3) |
| `closure-betz_morse_keyer` | R4 | R3, R5, R7 | R1, R6, SD4, D4R4 | the 1x-buffer exclusion fixes it; DELAY 4 synthesis does not |
| `closure-tc503_countdown_timer` | R4 | R3, R7, D4R4 | R1, R6, SD4, D4R1, R5 | weak-buffer slew |
| `closure-sai222777` | R4 | R7, D4R4 | R3, R1, R6, SD4, D4R1 | R3 (exclusion with diodes) leaves 96 slew violations; R5 fails in detailed placement |
| `closure-felixzhou_spi_slave_ctrl` | R1 | R4, R5, R6, R7, D4R4 | R3, SD4, D4R1 | one slew net at the start |
| `closure-rh_bf_top` | R4 | R7, D4R4 | R3, R1, R6, SD4, D4R1 | weak-buffer and logic-cell slew |
| `closure-barrylee911_adc3542_ddr` | D4R4 | (none) | SD4, D4R1, R5 | 12.5 ns; also misses setup at the start (-0.89 ns); AREA 0 repair recipes stop at the 8 GB cap; 460 s flow |
| `closure-rsa_simple` | R4 | R3, R7, D4R1, D4R4 | R1, R6, SD4, R5 | weak-buffer slew |
| `closure-ucl_display` | SD4 | every recipe but R1 | R1 | easy |
| `closure-chickenwhisperer_bb5` | SD4 | R3, R4, R7 | R1, R6, R5 | D4R1 and D4R4 stop at the 8 GB cap |
| `closure-chiuhanhui_bit_clock` | R4 | R3, R5, R7, D4R1, D4R4 | R1, R6, SD4 | one slew net at the start |
| `closure-jadonk_boris_minsky` | R4 | R3, R7 | R1, R6, SD4 | 40 ns; D4R1/D4R4 stop at the 8 GB cap, R5 in detailed placement |
| `closure-johnzzhang_prism` | R4 | R7 | R1, R3, R6 | 39.7 ns; DELAY 4 synthesis overflows the tile (100.9%) |
| `closure-lmdp0411_motor_ctrl` | R4 | R7 | R1, R3, R6 | DELAY 4 fails in detailed placement or runs over 30 min; R5 stops at the 8 GB cap |
| `closure-nguyenhuuhenry_vga_project` | R4 | R6, R7 | R1, R3, R5, SD4 | the recipes without heuristic diodes pass |
| `closure-mastensg_ttsky26a_demo` | R4 | R3, R6, R7, D4R4 | R1, SD4, D4R1 | weak-buffer slew |
| `closure-william_pll` | SD4 | every recipe but R5 | R5 | easy |
| `closure-bartu_kripto` | D4R4 | (none) | SD4, D4R1, R4, R7, R3 | only the combination passes; its DELAY 4 netlist passes the gate-level check |
| `closure-leongamboa_opensilicon_submissionchapterlogo` | SD4 | D4R1, D4R4, R5 | R1, R4, R6, R7 | on AREA 0 synthesis the 1x-buffer exclusion trades slew for setup |
| `closure-sumedh350_dot4` | D4R1 | D4R4 | SD4, R1, R6, R4 | also misses setup on input-to-register paths at the start; every AREA 0 repair recipe misses setup |
| `closure-bennett_miller_4_bit_arc_angel_alu` | R4 | R3, R5, R7, D4R4 | R1, R6, SD4, D4R1 | the recipes that exclude 1x buffers pass |
| `closure-howardlee_tinyscope32` | R4 | R3, R7, D4R4 | R1, R6, SD4, D4R1, R5 | weak-buffer slew |
| `closure-phaneeswar2006_prog` | R4 | R3, R5, R7, D4R1, D4R4 | R1, R6, SD4 | weak-buffer slew |
| `closure-rongbin99_happyredmapleleaf_audio_chip` | R4 | R3, R5, R7, D4R4 | R1, R6, SD4, D4R1 | the recipes that exclude 1x buffers pass |
| `closure-strasti` | R1 | every repair recipe | SD4 | easy |
| `closure-akim_tinydma` | R4 | R7, D4R4 | R3, R1, R6, SD4 | needs the 1x-buffer exclusion and no heuristic diodes |
| `closure-preethi8a_adaptive_lfsr_prng` | R1 | every repair recipe | SD4 | easy; its netlist passes the RTL-vs-GL miter (its own cocotb tests fail at gate level in composites) |
| `closure-alu_7bits` | R1 | every repair recipe | SD4 | easy |
| `closure-digit_serial_divider` | D4R4 | none | R4, R7, R1, SD4, D4R1 | hard: only DELAY 4 synthesis followed by R4 passes; R3 and R5 fail detailed placement |
| `closure-jonathanbytes_alu8_serial` | R4 | R3, R5, R7, D4R1, D4R4 | R1, R6, SD4 | weak-buffer slew |
| `closure-pro_clk` | R1 | R3, R4, R5, R6, R7, D4R4 | SD4, D4R1 | easy |
| `closure-rebeccargb_hardware_utf8` | D4R4 | none | R4, R7, R1, SD4, D4R1 | hard: the slew-clean AREA 0 recipes miss setup by 1.45-2.14 ns |
| `closure-arminkardovic_montenegro_securekey` | D4R4 | D4R1 | R4, R7, R1, SD4 | no AREA 0 recipe clears the slew (R4 and R7 leave 3) |
| `closure-poket_animal` | R1 | every repair recipe | SD4 | easy |
| `closure-rowles_fedmodel` | R1 | every repair recipe | SD4 | easy |
| `closure-rtfce` | R4 | R5, R6, R7, D4R4 | R3, R1, SD4, D4R1 | the recipes without heuristic diodes pass |
| `closure-smunigan_ipv4_filter` | R4 | R3, R7, D4R4 | R1, R6, SD4, D4R1 | weak-buffer slew |
| `closure-crissag53_cpu4` | R1 | R3, R4, R6, R7, SD4 | R5 | D4R1 and D4R4 stop at the memory cap |
| `closure-siameee_alu` | D4R4 | none | R4, R1, R6, SD4, D4R1 | hard: every AREA 0 recipe misses setup on register-to-output paths |
| `closure-so_reire_logic_lock` | R4 | R3, R5, R7, SD4, D4R1, D4R4 | R1, R6 | weak-buffer slew |
| `closure-configurable_pwm` | R4 | R5, R7, D4R4 | R3, R1, R6, SD4, D4R1 | needs the 1x-buffer exclusion and no heuristic diodes |
| `closure-mcap_rx_uart` | R4 | R3, R5, R7 | R1, R6, SD4 | D4R1 and D4R4 stop at the memory cap |
| `closure-rvce_uart_crc_cmd` | D4R4 | D4R1 | R4, R7, R1, SD4 | R4 and R7 miss setup on input paths by 0.33 ns |
| ~~`closure-8_bit_cpu_ttsky26b`~~ | R4 | R3, R7, D4R1, D4R4 | R1, R6, SD4, R5 | removed: ttsky26b's 8_bit_cpu has ttsky26a's RTL and config file for file, so it repeated `closure-8_bit_cpu` |

barrylee911 through lmdp0411 (eight), sumedh350_dot4 and bennett_miller ran stage B in the overflow dir; their READMEs
point at `stageB2_flows.jsonl`.

The oracle is the passing recipe with the fewest changes: SD4 (one variable) before R1/R4 (about ten).

Dropped at validation: rejunity_vga_logo. Only D4R4 passes timing, but its netlist fails the gate-level check
(3,189 of 95,784 checked output bits differ from the RTL, which drives no X), and so do SD4's and D4R1's; the
AREA 0 netlists pass it. Stage C does not run gate-level checks, so only validation catches this.

Skipped: SNPU. Only D4R4 passes, and its flow takes 30 minutes (detailed routing alone 28 min), at the stage's cap;
too slow for a task. Also not added: ttsky26a vga_clock, the same project as the first round's closure-vga_clock, and
jjy_spi_watchdog at 20 ns, where three density perturbations pass (noise). Dropped after validation:
sandsim_Alden_G878 (only D4R4 passes timing; its netlist fails the gate-level check in both oracle runs, because the
RTL leaves 37% of checked bits X and the netlist turns 1,983 more into X). Also not added: rohan_j_r_adaptive_adder (a density
perturbation passes), harshilkundety_ro_trng (a ring-oscillator TRNG), tinymppt (no clean control: every AREA 0
recipe passes and the DELAY 4 + repair recipes stop at the memory cap) and ttsky26c's rebeccargb_hardware_utf8 (the
same repo and commit as ttsky26b's). ttsky26b's 8_bit_cpu was taken for a different project from ttsky26a's (another
repo) and added as `closure-8_bit_cpu_ttsky26b`; its RTL and config are ttsky26a's file for file, so it repeated
`closure-8_bit_cpu` and is removed (`classify/dup_check.py`).

`stageB2_plan.json` / `stageB2_flows.jsonl`: 38 designs moved from stage B's queue (none of their flows had
started) to an overflow dir run on floating slots `0-19 0-19`, because stage B's pinned slots had fallen behind
on large designs. `round2.py` reads both dirs.

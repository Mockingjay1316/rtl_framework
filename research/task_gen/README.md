# Task generation: failure classes, composed tasks, pipelining tasks

Status: 2026-12-19. Everything here runs inside the LibreLane 3.0.17 image (plus a derived image with cocotb 1.9.2
for TT testbenches, `docker/Dockerfile.tb`). Raw results are in `data/`.

This continues `../task_supply/SURVEY.md`. It covers three things:

1. Sorting failing TinyTapeout designs by what it takes to fix them.
2. Making new tasks by joining two designs through an async FIFO.
3. Making pipelining tasks from designs that cannot meet a clock.

## Summary

<!--SUMMARY-->
- **Classification** (26 failing TT designs, 368 flow runs, 26 slot-hours):
  - **0** spec-infeasible, 0 marginal, **8** tool-limited (one recipe, R4, fixes all 8), **2** search-limited
    and **16** unresolved.
  - Random configs pass 8 of 63 runs, and only on designs a recipe or a lucky config already fixes.
  - Two corrections to the method: LibreLane's synthesis-only STA is not an optimistic bound (it reported four
    false "infeasible" designs; `bound_sta.py` replaces it), and a timing pass with unclocked registers is now a
    fail.
  - The unresolved designs split into concrete fix kinds: generated-clock SDC (5), DELAY synthesis plus slew
    repair (3), diode-loaded slew nets (4) and a handful of nets for an ECO (4).
- **Composition** (two TT blocks + async FIFO; the hidden reference is a two-clock STA):
  - 9 round-robin pairs gave 7 that compose and pass RTL tests, and **7 of 7 valid instances** (the oracle passes
    the reference and gate-level tests; the naive start fails).
  - About 20 slot-minutes per instance, no human time. ~70 usable components give ~4,800 ordered pairs.
  - In 5 of 7, a generic fix recipe makes the flow's own signoff pass while B's clock is undefined. The hidden
    reference sees multi-ns hold failures, so the task rewards writing correct constraints rather than making
    the flow say "pass".
  - Second round (62 seeded pairs): 38 valid instances (33 with an R4 oracle, 5 rescued by R5), all validated
    as Harbor tasks. In 33 of the 38 the generic fix passes the flow's own signoff and fails the reference.
  - Third round (65 pairs): 37 valid with R4 (v2a 14, v2b 13, v2c 10), all validated as Harbor tasks. A fourth
    round of 63 pairs is running.
- **Licenses**: a task redistributes the TT projects' files, so the generators now refuse a project without a
  LICENSE file. approximate_mac has none (at the submitted commit or at HEAD), and its 4 tasks (3 compose, 1
  pipeline) were removed on 2026-12-19. jeffadickson_tinytmr is MIT, not Apache-2.0 as one task's metadata said
  (fixed). See §2, Licenses.
- **Pipelining** (relaxed latency, tighter clock):
  - **LH_TapeoutMultiplier at 8 ns, latency ≤ 2** is a clean task. The original RTL is provably infeasible
    (bound −2.47 ns), naive input/output registers fail (−2.2 ns, even with L=3), and the automatically retimed
    oracle passes (+0.11 ns, latency-equivalent over 20k cycles).
  - 2048_vga_game shows the bound telling the cases apart: retiming does not help there, and the original is
    feasible with DELAY synthesis, so it is a flow task.
  - Which designs qualify: `loop_check.py` (feedback vs feed-forward failing paths) and reset style (ABC moves
    only flops without async reset: 148 of 291 designs are combinational or sync/no-reset).
  - The search over 16 combinational designs gave 8 tasks (6 in a first flow round, 2 more with R3/R5). A search
    over 68 sequential designs picked 11 and gave 2 tasks (approximate_mac, udxs; the approximate_mac task was
    later removed because the project has no license). Of the other 9:
    - 5 were dropped because the pipelined RTL does not fit the tile;
    - 1 was dropped because the random-stimulus check is vacuous there (outputs never depend on inputs);
    - 3 trade slew violations for setup under every generic recipe tried (R1–R7, two looser clocks).
<!--/SUMMARY-->

---

## 1. Classifying failures

### Method (`classify/`)

For each design whose default TT flow fails signoff, `make_jobs.py` generates a fixed set of flow runs. None of
them changes the spec: clock, die, I/O delays, slew/cap limits, corners and RTL are frozen (`SPEC_KEYS`). The
runs are:

| Runs | What they test |
|---|---|
| `n-2 n-1 n+1 n+2` | placement density ±1/±2 points (noise) |
| `R1 R3 R4 R5` | the same fixed recipes for every design (see `make_jobs.py`) |
| `rand0..rand2` | random configs from the allowed knob surface, seeded per design (the for-loop baseline) |
| `bAREA0 bDELAY0 bDELAY2 bDELAY4` | synthesis-only runs feeding the zero-wire bound |

`classify.py` puts each design in the first class that matches:

| Class | Test | Meaning for a task |
|---|---|---|
| spec-infeasible | the zero-wire bound misses setup for every synthesis strategy | no flow config can do it; change the RTL or the spec |
| marginal | a density-noise variant passes | a lucky seed; a poor task |
| tool-limited | a fixed recipe passes | a recipe answers it; it is worth points only if the agent has to diagnose which recipe |
| search-limited | a random config passes | a for-loop answers it; a poor task |
| unresolved | none of the above | needs a design-specific fix; the closest run's signature says what kind |

### Two corrections to the method found on the way

**LibreLane's synthesis-only STA is not a lower bound.** The plan was to use `STAPrePNR` (no wires, ideal clock)
as an optimistic bound. For josenbm it reports −69.6 ns, but the worst path is a 2,832-fanout reset net driven by
one `and2_2` (27 ns of extrapolated delay). The real flow buffers that net and ends at −3.3 ns.

`classify/bound_sta.py` builds a bound that is actually optimistic:

- the same netlist and constraints, with wire RC at zero and ideal clocks;
- the resizer is allowed to buffer and size it (`repair_design`, `repair_timing`), without 1× or delay cells;
- async-reset recovery checks are ignored, because that is a buffer-tree problem with no logic depth.

With the corrected bound, robot_controller goes from −9.65 to +2.42 ns and josenbm from −69.6 to +7.96 ns.
raycast and fractal_generator only miss with AREA synthesis; DELAY synthesis gives +3.2 ns and +1.4 ns, so they
are "change synthesis strategy" problems. Result: **none of the 26 failing designs is spec-infeasible at its own
clock.** (A Tcl detail: `base.sdc` computes I/O delays with integer `expr` when `CLOCK_PERIOD` is an integer, so
the script passes floats.)

**A timing pass with unclocked registers is not a pass.** Recipe R4 "closes" vga_example_directional_toggle and
llhtimlam_movingscreen, but both have registers on a divided clock that `base.sdc` never defines, so STA never
times them. The classifier now treats unclocked register pins (from `check_setup`) as a failure. Those designs
need a design-specific SDC with a generated clock. This is the same false pass the composed tasks below are
built around.

### Results

<!--CLASSIFY-->
The run: 26 TT designs whose default flow fails, 264 variant runs and 104 bound runs, 26.3 slot-hours
(4-CPU slots: arm64 local plus the amd64 box). Per-design detail is in `data/classify/cls_final.{md,json,csv}`.
To save time, `rand3`–`rand5` were dropped (`dropped_rand.txt`). Remaining runs for the five unclocked designs
were also dropped, since no config in the surface can define their missing clocks.

| Class | Designs | Which |
|---|---|---|
| spec-infeasible | **0** | – (all four earlier labels came from the broken bound) |
| marginal | **0** | no density-noise variant passes anything |
| tool-limited | **8** | axi4lite_top, sortaALUAriaMitra, stochastic_integrator, vga_clock, arfanghani_design1_top, dean_foulds_ai_accelerator, ternara_tau_seed, flex_mac |
| search-limited | **2** | mikael, LH_TapeoutMultiplier (1 of 3 random configs each) |
| unresolved | **16** | see below |

Recipe pass counts:

| Recipe | What it does | Passes |
|---|---|---|
| R4 | exclude 1× buffers, max fanout 6, no post-GRT resizer timing, no heuristic diodes | 8/25 |
| R5 | R4 + DELAY 1 synthesis + resizer margins | 5/25 |
| R3 | R1 + exclude 1× buffers, max fanout 6 | 4/25 |
| R1 | repair margins, post-GRT repair, antenna iterations, heuristic diodes | 1/23 |

R4 covers every tool-limited design.

**For-loop baseline:** 8 of 63 random-config runs pass, spread over 6 designs. All 6 are already tool-limited or
search-limited, so random search never solved an unresolved design.

57 runs ended abnormally:

| Ending | Runs |
|---|---|
| Hit the 30-minute cap | 18 |
| Crashed (exit 1; e.g. OpenROAD repair after DELAY 1 synthesis) | 11 |
| Aborted by a tool error (exit 2; mostly detailed placement out of room after resizing, or random densities above 100% utilization) | 28 |

R5 alone fails to finish on 7 designs.

**The 16 unresolved designs**, by what the closest run still lacks:

| Group | Designs | What is missing | Task family |
|---|---|---|---|
| unclocked registers | nitelich_riscyjr (259 pins), robot_controller (688), rishabhrkaushik_fractal (68), vga_example (16), llhtimlam (8) | an SDC with generated clocks for divided clocks; the timing of these registers is otherwise unchecked | C (constraints) |
| setup at fixed RTL, bound positive | josenbm (bound +7.96, post-route −3.3), raycast (+4.46 / −1.0), 2048_vga_game (+5.67 / −3.0) | DELAY-strategy synthesis plus slew repair that does not crash or overfill the die; the default AREA synthesis is the root cause | A (closure), needs an oracle search |
| slew on diode-loaded nets | fp8_fpu, neuropong, saltworks_ndf_c32, gigeresk_mocarabe | the closest run (R1) leaves 22–93 slew nets, almost all carrying diodes inserted after the last slew repair (e.g. 93 of 93 in saltworks) | A or D (flow order / post-route ECO) |
| a few slew nets left | delaychain (4 nets), tiny_hardware_auth (2 in the best run), polite_mini (1), dzoniss1 (44) | targeted resizing of named nets | D (post-route ECO) |

What this means for task design:

- **The tool-limited class is mostly one fix.** Starting configs that already include R4 remove 8 of 26 failures
  at once. If the starting config is LibreLane's default, a single "exclude 1× buffers" answer is a constant
  that scores on ~30% of slew-closure tasks, which the constant-answer screen should flag.
- **Unclocked registers are the most valuable natural task.** The flow reports a pass while registers go
  untimed, the evidence is one `check_setup` line, and the fix is design-specific.
- **The three "setup at fixed RTL" designs** need an oracle search (DELAY synthesis × repair settings × density)
  before they can be tasks. The bound already says one should exist.
<!--/CLASSIFY-->

---

### Wider search on unresolved designs

16 designs stayed unresolved: no recipe and none of three random configs passed. Five of them have
unclocked registers, which needs SDC changes, so they don't fit a closure task. Four others take 17–20 minutes
per flow, too slow for the task budget.

For the six remaining designs with flows under 9 minutes (`delaychain`, `tiny_hardware_authentication_engine`,
`polite_mini`, `neuropong`, `abhinavputhran_raycast`, `dzoniss1_game_paddle_and_ball`), eight more random configs
each were run. The search was stopped after 38 of 48 runs, and none passed:

| Outcome | Runs |
|---|---|
| Flow finished, setup or slew still failing | 17 |
| Placement error: GPL-0301, utilization above 100% | 9 |
| Placement error: DPL-0036, detailed placement failed | 12 |

The cells nearly fill the 1×1 tile, so the cell padding and density changes in the random space do not fit.
These designs are area-limited in their tile rather than tool-limited. They become closure tasks only with a
larger die, and that changes the spec. Records: `data/classify/wide_search.tsv`.

### Follow-up: recipes outside the ladder (`data/classify/clos4/`, 2026-12-19)

The 11 unresolved designs whose constraints are complete ran the recipes added later: R6, R7, SD0/SD4, and
R1/R4/R7 under DELAY 0 or DELAY 4 synthesis.

**tiny_hardware_authentication_engine passes with D4R4 and D4R7** (reference setup +8.11 ns, no slew). Its slew
violations are nets driven by cells that AREA 0 synthesis chose. Neither change alone removes them:
- R4 leaves 6 violations and SD4 leaves 108;
- D4R1 leaves 34, because R1's heuristic diodes load the nets again.

It became `closure-tiny_hardware_authentication_engine`; controls SD4, R4, R5 and D4R1 all fail, and it
validates. fp8_fpu was cut short: its R6 run left 207 slew violations, and R7 did not converge in routing.

The other six slew-limited designs (clos4a, complete) all still fail. DELAY 4 synthesis overflows the tile for
delaychain (122.7%) and dzoniss1 (100.9%), leaves gigeresk no room for antenna diodes, and makes slew worse for
neuropong and polite_mini. The closest miss is polite_mini with R6 (3 slew violations). The setup-limited
group (clos4b: josenbm, raycast, 2048_vga_game, on amd64) is still running.

### Classification round 2

The 300 designs prepared for the clock scan do not overlap the 39 classified above. TT's own metrics mark 211
of them dirty: slew 200, setup 50, cap 43, antenna 32. All 211 run the default flow at their TT clock
(`pipe_search.py flows --recipes def`, half on each machine, 30-minute cap per flow). `classify/round2.py`
then stages the rest:
- **Stage B** (`stageb`): every design whose default flow completes but fails signoff gets R1, R4 and D4R4.
  Two kinds of design are skipped first: designs without a LICENSE file (a task redistributes the design), and
  designs with register pins no clock reaches. For those, a timing pass is vacuous and the closure grader's
  `clocks_covered` check fails even for the oracle; fixing them is a constraints task (the method's second
  correction). comm_ic_bhavuk passed D4R4 with 45 unclocked register pins and is out for this reason.
- **Stage C** (`stagec`): every design where a stage-B recipe passes gets R3, R5, SD4, D4R1, R6 and R7, so its
  task can name the recipes that pass and use the ones that fail as controls.
- `diag` prints a finished flow's rubric and failure signature (slew/cap nets by driver class, diode-loaded
  nets), which a task's README quotes.

**First tasks (`adapter/build_batch6.sh`; records `data/classify/cls2/`).** R4 passes NicklausThompson_SkyKing,
uart_mvm and customalu, as do R3, R7, D4R1 and D4R4 (and R5 on uart_mvm). R1, R6, SD4 and all four density
perturbations fail. The three are tool-limited and become `closure-nicklausthompson_skyking`,
`closure-uart_mvm` and `closure-customalu`; all validate, with controls R1, R6 and SD4 (and R5 on SkyKing).
Their default flows fail the same way as the first round's tool-limited designs: 8–18 slew nets driven by
weak 1x repair buffers. So these three add more of a kind already in the dataset rather than a new kind.

Five more (`data/classify/cls2/README.md` has the table) are fixed by different recipes, all validated:
- voting_machine passes with DELAY 4 synthesis alone (SD4). Every repair recipe on the starting AREA 0
  synthesis runs out of memory in post-placement repair (7 GiB, against 0.3 GiB after DELAY 4 synthesis).
- top_axis_uart passes with SD4. R4 is 4 slew violations short; R7 (R4 + post-GRT resizer timing) passes.
- alu_bns misses setup on input-to-output paths. SD4, R1 and R6 pass, while the 1x-buffer exclusion
  (R3/R4/R7) costs those paths 0.03 ns.
- d_monteiro passes with R1 and R6 but not with R4/R7 (3 slew violations left).
- 8_bit_cpu is tool-limited like the first three.
The oracle is the passing recipe with the fewest changes (SD4 before the ten-variable repair recipes).
Four more, also validated: dff_mem (R6; every passing recipe leaves out heuristic diodes), purdue_socet_uart
(only D4R4 passes; either half alone fails), rule30_vga (SD4; easy, most recipes pass but R3, R5 and the density
perturbations fail) and scisneros29_BCR (R4; it needs both the 1x-buffer exclusion and no heuristic diodes).
Two more validate: benpayne_ps2_decoder (SD4; easy) and haydenevans_top (D4R1; DELAY 4 synthesis plus repair,
either alone fails). rejunity_vga_logo was dropped at validation: its only passing recipe, D4R4, gives a netlist
that fails the gate-level check (3,189 of 95,784 bits differ), as every DELAY 4 netlist of it does.
Six more validate: meriac_play_tune (SD4), betz_morse_keyer, tc503_countdown_timer, Sai222777 and rh_bf_top
(R4) and felixzhou_spi_slave_ctrl (R1). SNPU was skipped because its only passing flow (D4R4) takes 30 minutes.
Five more validate: barrylee911_adc3542_ddr (D4R4 only, at 12.5 ns; it also misses setup at the start, and the
repair recipes on AREA 0 synthesis stop at the 8 GB cap), rsa_simple and chiuhanhui_bit_clock (R4), and
ucl_display and chickenwhisperer_bb5 (SD4). Two more validate: jadonk_boris_minsky and johnzzhang_prism (R4;
DELAY 4 synthesis of johnzzhang_prism overflows the tile). Four more validate: lmdp0411_motor_ctrl,
NguyenHuuHenry_vga_project and mastensg_ttsky26a_demo (R4) and william_pll (SD4; easy). Four more: bartu_kripto
(D4R4 only), leongamboa_OpenSilicon (SD4), Sumedh350_dot4 (D4R1; it also misses setup on input paths at the start)
and bennett_miller_4_bit_arc_angel_alu (R4). Six more: howardlee_tinyscope32, phaneeswar2006_prog,
rongbin99_happyredmapleleaf_audio_chip and akim_tinydma (R4), and strasti and preethi8a_adaptive_lfsr_prng (R1; easy,
only SD4 and the density perturbations fail). Four more: alu_7bits and pro_clk (R1, easy), jonathanbytes_alu8_serial
(R4) and digit_serial_divider (D4R4, the only passing recipe; R4 and R7 leave 18-21 slew violations and R3 and R5
fail detailed placement). Three more: rebeccargb_hardware_utf8 (D4R4, the only passing recipe; the slew-clean
AREA 0 recipes miss setup by 1.45-2.14 ns), arminkardovic_montenegro_securekey (D4R4; no AREA 0 recipe clears the
slew) and poket_animal (R1, easy). sandsim_Alden_G878 was dropped like rejunity_vga_logo: its only passing netlist
(D4R4) fails the gate-level check. The last ten: rowles_fedmodel (R1, easy), rtfce, smunigan_ipv4_filter,
so_reire_logic_lock, configurable_pwm, mcap_rx_uart and ttsky26b's 8_bit_cpu (R4; taken for a different project
from ttsky26a's and added as `closure-8_bit_cpu_ttsky26b`, it is removed: its RTL and config are ttsky26a's, so it
repeated `closure-8_bit_cpu`; see "Copies in other repos" below), crissag53_cpu4 (R1), siameee_alu (D4R4 only; every AREA 0
recipe misses setup on register-to-output paths) and rvce_uart_crc_cmd (D4R4; R4 and R7 miss setup on input paths
by 0.33 ns).

**Round 2 in numbers.** 211 default flows: 3 pass, 52 stop with an error or hit the cap, 156 complete but fail
signoff. 147 of those reached stage B (the rest have no LICENSE file or unclocked register pins), and 67 had a
passing recipe and reached stage C. 58 became validated closure tasks. Of the other nine: two were dropped at
validation because the passing netlist fails the gate-level check (rejunity_vga_logo, sandsim_Alden_G878); two
fail only to noise, since a density perturbation passes (jjy_spi_watchdog at 20 ns, rohan_j_r_adaptive_adder);
two duplicate a task (ttsky26a vga_clock, ttsky26c rebeccargb_hardware_utf8); SNPU's only passing flow takes 30
minutes; harshilkundety_ro_trng is a ring oscillator; and tinymppt has no clean control.

Two corrections came up on the way:
- Density perturbations. 49 of the 300 configs set the deprecated `PL_TARGET_DENSITY`, which LibreLane lets
  override `PL_TARGET_DENSITY_PCT`. The first noise runs on two designs changed nothing and were redone
  (`pipe_search.py recipe()`). The first classification's designs do not use the old variable.
- Unclocked registers. comm_ic_bhavuk passed D4R4 with 45 unclocked register pins, and both stages now skip
  such designs.

### Classification round 3 (`data/classify/cls3/`)

Round 2's yield (48 closure tasks from 211 dirty designs) made a fresh batch worthwhile. 240 more designs were
drawn from the 701 dirty, licensed, eligible TT designs of at most 8,000 cells that were not prepared before
(seed 20261220); 237 prepared. They run the same stages: the default flow (158 locally, 79 on amd64), then
R1/R4/D4R4 on the ones that complete but fail signoff, then the remaining recipes and noise runs where one
passes.

First tasks (`adapter/build_batch7.sh`): dlfloatmac (D4R4 only; it also misses register-to-register setup at the
start) and gamepad_pmod_demo (D4R1/D4R4; on this design the recipes that exclude 1x buffers with fanout 6 turn +5
ns of setup slack into -0.6 to -1.0 ns). Then AriaMitraGames, tinytone and mbist (each: R4 and the other recipes that exclude 1x buffers
clear a handful of slew violations that weak 1x repair buffers cause), and bad_ode_plotter_vga, serdes, simonsays,
sjsu and sjsu_vga_music (10 tasks so far; table in `data/classify/cls3/README.md`). The gate-level screen kept
out enjimneering_tts_top, whose passing netlists fail the grader's gate-level check. ultra_tiny_cpu was dropped at validation: its
R4 netlist drives X on `uo_out` from cycle 12 where the RTL drives 0. Two other stage-C designs repeat a round-2 project on another
shuttle, which the draw did not exclude; `round2.py` now skips such designs (`skip.txt`, 22 of the 237).

The round finished on 2026-12-20 with **51 closure tasks** from 237 designs (round 2: 48 from 211). The amd64 host
went offline with 35 of its stage-A designs unreported, and they reran locally. Of the 234 default flows, 175 finish
but fail signoff; 150 of those (no unclocked registers, not duplicates) ran stage B, 66 had a passing recipe, and
51 became tasks. Of the 15 left out, 6 fail the gate-level screen or (tmartins_ro_trng_12x8, with ring oscillators
built from cell instances) cannot be simulated as the reference, 5 have no clean control (every recipe passes), 2
are noise (a density perturbation passes) and 2 are duplicates. Per design: `data/classify/cls3/README.md`.

### Classification round 4 (done, `data/classify/cls4/`)

The next 240 of round 3's shuffled candidate list, after dropping designs whose repo was prepared already (84 of
the 461 left); all 240 prepared. Stage A runs locally (160 designs on two floating slots, 80 on CPUs 4-7), with
stages B and C following as in round 3.
Stage A is done (all 240 ran a default flow); stages B and C ran on overflow twins as slots freed
(`data/classify/cls4/README.md`). Of the 148 designs stage B ran, 64 had a passing recipe and went through stage C:
50 became tasks and 14 were not added (copies, no clean control, failed gate-level screens, density perturbations
that pass). Both are listed there and in `adapter/build_batch8.sh`.

**Gate-level screen (`classify/gl_screen.py`).** Three designs reached validation with an oracle netlist that fails
the grader's gate-level check (rejunity_vga_logo, sandsim_Alden_G878, ultra_tiny_cpu); stage C does not simulate.
`gl_screen.py` runs the grader's own check (`latency.check_gl`, L = 0, 4,000 cycles) on a finished flow's netlist
with three seeds. On those three it fails with the mismatch counts validation saw (3,991, 1,983 and 3,189), and on
two validated tasks it passes. It now runs on each oracle flow before its task is generated.
Round 6's bmellor_lightsout passed the screen's 3 seeds but failed the grader's check with its task's hidden seed in
validation (1 of 11 seeds fails): the miter changes the inputs on the falling clock edge, and this RTL samples them
on that edge, so RTL and gate-level simulation can sample different values. From then on, a design with logic on
the falling clock edge is screened with 11 seeds. Four committed closure tasks have such logic (bn_lif,
chickenwhisperer_bb5, cfg_wdt, alu_secuencial); each validated with its own hidden seed.

**Vacuous density perturbations (`classify/noise_check.py`, `data/classify/noise_eff/`).** Where a design fills
more of the core than its configured placement density, global placement raises the target to fit (GPL-0302), and a
density perturbation that lands at or below that level places exactly as the starting config does: the noise test
does not test anything. Six round-2 and round-3 designs had all four perturbations identical; an audit of every
closure task found 15 committed tasks (rounds 1-3) with fewer than four perturbations that changed the placement.
Each ran more perturbations above the clamp (n+3..n+5, or the new recipe t+K: K points above the target placement
used) until it had four that change the placement; all of them fail, so no task changes, and the 15 READMEs now say
so. noise_check runs on each candidate from now on.

**Copies in other repos (`classify/dup_check.py`).** The draw drops designs whose repo gave a design before, but a
design copied into another repo gets through: tt09's Nishanth_RISCV is KoushikCSN_RISCV (`closure-koushikcsn_riscv`)
but for the top module's name, and ttsky26a's axi4lite_top is round 3's sriaxi4lite_top. `dup_check.py` hashes a
candidate's RTL files with `tt_um_*` names normalized and lists the closure tasks that hold half of them or more; it
runs on each candidate from round 4's axi4lite_top on. Run over the committed tasks, it finds one repeat, which is
removed: `closure-8_bit_cpu_ttsky26b` (round 2) has `closure-8_bit_cpu`'s RTL and config file for file. Other overlaps
are template files (the VGA playground's `hvsync_generator.v` and `palette.v`, TT's `project.v` wrapper, `gamepad_pmod.v`,
`cells.v`); three VGA tasks share one bitmap-display `project.v` but draw different bitmaps and fail differently. The
pipeline tasks have no two with the same RTL, and no two composite tasks have the same two blocks by content (a
block's copy on side `a` and `b` differs only in its `a_`/`b_` module prefixes).
Round 5's theandelope_checkers is round 4's urish_rings (`closure-urish_rings`) with the top renamed and CRLF line
endings in `hvsync_generator.v`, so only one of its two files matched; `dup_check.py` now also ignores line endings and
trailing whitespace, and flags as COPY a task that holds every one of a candidate's files. Rerun over the 201
committed closure tasks with that normalization, it finds no task whose RTL another holds.
Round 6's ttsky25a murmann_group (andreamurillomtz/tt09-decimation_filter) is tt09's (`closure-bmurmann_decimation_filter`)
with one copyright comment changed, so its one file did not match; `dup_check.py` now also strips comments and
collapses whitespace. Rerun over the 215 closure tasks then built (committed or validating), it again finds no task
whose RTL another holds.


### Classification round 5 (done, `data/classify/cls5/`)

The last 137 designs of the same order (the distinct-repo designs round 4 left), 134 prepared. Stage A ran on CPUs
8-11 and 12-15 (89 designs) and 4-7 (45), with stages B and C following as in round 4. All three stages are done. Of
the 85 designs stage B ran, 37 had a passing recipe and went through stage C: 29 became tasks and 8 were not
added. Both are listed in `data/classify/cls5/README.md` and `adapter/build_batch9.sh`.

### Classification round 6 (done, `data/classify/cls6/`)

The two parts of the pool rounds 3-5 left out: designs over 8,000 cells that TT's metrics mark as failing (46
prepared) and designs of at most 8,000 cells that TT's metrics mark clean (298), which LibreLane 3.0.17 can still
fail at the TT clock. One design per repo, none from a repo prepared before. Stage A runs the large ones on CPUs 4-7
and 8-11 (60-minute cap) and the clean ones on 12-15 and 16-19 (30-minute cap). All three stages are done. Of the 97
designs stage B ran, 74 had a passing recipe and went through stage C: 48 became tasks and 26 were not added.

### Classification round 7 (done, `data/classify/cls7/`)

What rounds 3-6 left: designs whose repo was prepared before but has given no closure task, one per repo (105
drawn, 104 prepared). 92 have the same RTL as a design prepared before from their repo, so only the 12 whose RTL
differs are classified: stages A, B and C in turn on CPUs 4-7 and 8-11 (`cls7_run.sh`). All three are done: 3 of the 12
designs reached stage B and 1 (rebeccargb_styler, D4R4 only) went through stage C and became a task
(`adapter/build_batch11.sh`).

## 2. Composed tasks: two TT blocks and an async FIFO (`compose/`)

### What an instance is

`compose.py A B` produces an integration macro:

- `u_a` (block A, on `clk_a`), `u_b` (block B, on `clk_b`) and `u_fifo` (`rtl/cx_async_fifo.v`, a
  Cummings-style FIFO with Gray pointers and two-flop synchronizers);
- each block keeps its full TT pin set, prefixed `a_` / `b_`, and the FIFO's push side is in A's domain and its
  pop side in B's.

All module names and macros of each block are prefixed. String literals, such as include file names, are left
alone.

The agent receives the RTL, a starting `config.json` (LibreLane defaults: one clock on `clk_a`, `base.sdc`) and a
one-paragraph spec, for example:

> Block A (tt_um_cejmu) runs on `clk_a` at 83.33 ns. Block B (tt_um_tmkong_rgb_mixer) runs on `clk_b` at 20 ns.
> The two clocks come from unrelated sources. Every `a_*` pin, … belongs to the `clk_a` domain; every `b_*`
> pin, … belongs to the `clk_b` domain. Data crosses between the domains only through `u_fifo`. External logic
> launches inputs and captures outputs with 20% of the owning clock's period.

The rubric has three parts:

1. The agent's own LibreLane signoff.
2. **A hidden reference STA** (`common/ref_sta.py` with `ref/ref.sdc`): both clocks, asynchronous clock groups,
   per-domain I/O delays, and TT's limits, uncertainty, derate and drive/load. It runs on the agent's final
   netlist and SPEFs at all 9 corners.
3. **Gate-level simulation** of each block's own TT cocotb testbench through the composite's pins, plus a FIFO
   test with two clock ratios.

The oracle is the reference SDC plus recipe R4, falling back to R5. It is generated, not written by hand.

### Generator (`pilot.py`, `evaluate.py`)

- **Stage 1** composes the pair and runs the three RTL test suites.
- **Stage 2** runs four flows (base, base+R4, oracle, oracle+R4), then the reference STA and the gate-level tests
  on each.
- An instance is valid when the oracle passes all three rubric parts and the naive starts fail the reference.

Candidate pool: 87 of the 300 scanned TT projects have a single clock on `clk`, no latches, a custom testbench
and 150–1,300 cells. Two generations of TT testbench exist:

- the older template sets `MODULE = test` and was written for cocotb 1.x;
- the newer one (most ttsky26 projects) sets `COCOTB_TEST_MODULES = test` (the cocotb 2.0 name), and under
  cocotb 1.9 no test is found ("No tests were discovered", reported as 0/0).

So every test runner (component check, `pilot.py`, `evaluate.py`, and the task grader) picks the install per test
directory: cocotb 2.0.1 from the image's venv when the Makefile names `COCOTB_TEST_MODULES`, cocotb 1.9.2 from
`/opt/cocotb19` otherwise. `compose.py` keeps the variable name of each block's original Makefile in the rewired
one. With that, **73 of 87** components pass their own tests (69 distinct designs; four appear on two shuttles).
The 14 that fail have compile errors under Icarus (`error: Unknown module` etc.), tests that need extra Python
modules, a testbench that fails as published (`thorsten_shiftregister`, 0/8), or a test slower than the cap
(`betz_morse_keyer`). Records: `data/compose/comp_checks.json`.

A bug found on the way: the comment stripper in `compose.py` used `//.*` with DOTALL, so a line comment
swallowed the rest of the file and any block with a `//` comment before its `module` line was rejected ("no
modules found"). The nine v0 pairs happened to have none.

### Results (9 round-robin pairs)

- **Stage 1:** 7 of 9 pairs compose and pass all RTL tests. Both failures involve one component
  (`tt09__tt_um_gmejiamtz`), whose test reads internal signal names (`dut.uut.uo_out`).
- **Stage 2:** all 7 give valid instances: 6 with oracle R4, 1 with R5.

Each cell below is the agent's own signoff / the hidden reference STA:

| Pair (A + B) | Clocks A/B (ns) | base | base + R4 | oracle |
|---|---|---|---|---|
| Electom_cla + Richard28277 | 20 / 20 | ✗ / ✗ (hold −0.44, slew 66) | **✓ / ✗ (hold −4.95)** | ✓ / ✓ [R4] |
| Richard28277 + cejmu | 20 / 83.33 | ✗ / ✗ (hold −0.94, slew 172) | ✗ / ✗ (hold −1.93) | ✓ / ✓ [R4] |
| cejmu + tmkong_rgb_mixer | 83.33 / 20 | ✗ / ✗ (hold −1.17, slew 230) | **✓ / ✗ (hold −3.10)** | ✓ / ✓ [R4] |
| lfsr_stevej + lif_sfiguerr | 20 / 20 | ✗ / ✗ (hold −0.56, slew 33) | **✓ / ✗ (hold −0.97)** | ✓ / ✓ [R4] |
| lif_sfiguerr + rebeccargb_styler | 20 / 20 | ✗ / ✗ (hold −0.28, slew 257) | **✓ / ✗ (setup −9.45, hold −3.72)** | ✓ / ✓ [R4] |
| rebeccargb_styler + Electom_cla | 20 / 20 | ✗ / ✗ (setup −0.09, slew 202) | ✗ / ✗ (setup −1.07) | ✓ / ✓ [R5] |
| tmkong_rgb_mixer + MichaelBell_rle_vga | 20 / 25 | ✗ / ✗ (hold −2.05, slew 269) | **✓ / ✗ (setup −0.84, hold −3.38)** | ✓ / ✓ [R4] |

Gate-level tests pass for every run, including the failing ones. They are unit-delay, so they check the netlist,
not its timing.

**What the task measures.** In 5 of 7 pairs a generic fix recipe gets the flow's own signoff to pass while B's
clock is still undefined. B then gets no clock tree, so the reference sees multi-ns hold failures, and B's
setup paths were never optimized (−9.45 ns in one pair). The evidence is in the agent's own reports: for
example, "124 unclocked register/latch pins" and "128 unconstrained endpoints" from `check_setup`. So the task
rewards reading the reports and writing a correct two-clock SDC, and a "make the flow say pass" loop scores
zero. A constant answer (one SDC template) does not transfer as-is: the port lists, clock names and periods
differ per pair.

**Cost.** Per instance, on one 4-CPU slot:

| Step | Time |
|---|---|
| RTL tests | 1–3 min |
| Four flows | 58–175 s each (mean 115 s) |
| Reference STA | seconds |
| Gate-level tests | ~2 min per run |

That is about 20 slot-minutes, or about 10 if gate-level tests run on the oracle only (`--gl pass`). No human
time is needed per instance.

With ~70 usable components there are ~4,800 ordered pairs. Clock periods and ratios, FIFO depth and the die
add more variants.

### Second round (62 seeded round-robin pairs, `data/compose/v1/`)

The second round uses the 73 components that pass their own tests (cocotb 1.9 or 2.x, picked per test
directory). Pairs come from a seeded round-robin (seed 20261219) over the 62 components not used in round 1,
keeping only pairs under 40,000 µm². That gives 62 pairs, run in four chunks of 12–19 (`pairs_v1{a,b,c,d}.tsv`,
one pipeline per chunk: `remote_compose.sh` / `local_compose.sh`). `compose/select.py` picks instances from the
stage-2 records. An instance is valid when an oracle variant passes its own signoff, the reference STA and the
gate-level tests, and both naive starts fail the reference STA.

**Chunk A (pairs 1–12, amd64): 7 valid, 5 without an oracle.**

| Pair (A + B) | base + R4 (own / reference) | oracle |
|---|---|---|
| Lukasseirl + nityashah1811_snn_mnist | **✓ / ✗ (hold −2.52)** | R4 |
| alu_7bits + rsa_simple | **✓ / ✗ (hold −2.33)** | R4 |
| bennett_miller_alu + dpmu | **✓ / ✗ (setup −0.30, hold −0.01)** | R4 |
| dpmu + Richard28277 | **✓ / ✗ (hold −0.07)** | R4 |
| htfab_checkers + Lukasseirl | **✓ / ✗ (hold −1.72)** | R4 |
| nityashah1811_snn_mnist + alu_7bits | ✗ / ✗ (setup −0.06, hold −0.95) | R4 |
| tinymppt + bennett_miller_alu | **✓ / ✗ (hold −1.94)** | R4 |

In 6 of the 7, the R4 trap passes the flow's own signoff and fails the reference. All 7 validate through Harbor
(`datasets/sky130-pd/compose-*`, built by `adapter/build_batch3.sh`).

The other 5 pairs miss setup even with the reference SDC: pyamnihc_dummy_counter pairs by −0.24 and −0.30 ns,
siameee_alu pairs by −1.2 and −2.0 ns. customalu + htfab_checkers has 304 slew violations, and its R4 flow
fails.

An R5 pass (`remote_r5.sh`) rescued none of the 5:
- **pyamnihc_dummy_counter + tinymppt** came closest: setup +0.25 ns, but 3 slew violations.
- **The other two** missed setup by −0.78 and −0.84 ns.
- **Both customalu pairs** made OpenROAD grow without bound. One process reached 23 GB and the kernel killed
  it; that starved the 23 GB WSL2 VM until it stopped answering ssh. The second was stopped by hand.

`run_ladder.sh` now takes `MEM=8g` (docker `--memory`), so such a run is killed alone (exit 137).

**Chunk C (pairs 25–43, arm64): 13 of 19 passed stage 1, giving 6 valid and 7 without an R4 oracle.** Stage 1
failures:
- seven_segment_games and jjy_spi_watchdog: their tests time out;
- jakedrew_qei: its testbench does not instantiate the top module by name.

| Pair (A + B) | base + R4 (own / reference) | oracle |
|---|---|---|
| approximate_mac + rebeccargb_styler | **✓ / ✗ (setup −7.49, hold −0.78)** | R4 |
| crissag53_cpu4 + willwhang | **✓ / ✗ (hold −3.25)** | R4 |
| rohan_j_r_adaptive_adder + configurable_pwm | **✓ / ✗ (hold −0.96)** | R4 |
| rowles_fedmodel + keszocze_ssmcl | **✓ / ✗ (hold −1.99)** | R4 |
| tc503_countdown_timer + rowles_fedmodel | **✓ / ✗ (hold −0.84)** | R4 |
| willwhang + approximate_mac | **✓ / ✗ (hold −0.01)** | R4 |

All 6 validate through Harbor. In every one, the generic fix passes the flow's own signoff and fails the
reference. The two with approximate_mac were later removed (no license; see Licenses below).

The 7 without an oracle:
- **Miss setup with the reference SDC and R4** (−0.38 to −1.22 ns): 8bitalu + phaneeswar2006_prog,
  configurable_pwm + 8bitalu, olaf8 + factory_test, so_reire_logic_lock + olaf8.
- **R4 flow exits on a hold check** (−0.05 and −0.15 ns): factory_test + tc503_countdown_timer,
  strasti + jeffadickson_tinytmr.
- **9 slew violations left:** jeffadickson_tinytmr + rohan_j_r_adaptive_adder.

An R5 pass (`local_r5.sh`) rescued 3 of the 7: olaf8 + factory_test, so_reire_logic_lock + olaf8, and
strasti + jeffadickson_tinytmr. All 3 validate as tasks, oracle R5. The selection is `select_c_r5.tsv`.

**Chunk B (pairs 13–24, amd64): 10 of 12 passed stage 1, giving 6 valid with R4 and 1 more with R5.**

| Pair (A + B) | base + R4 (own / reference) | oracle |
|---|---|---|
| cfib_demo + mcap_rx_uart | **✓ / ✗ (hold −1.40)** | R4 |
| chiuhanhui_bit_clock + jadonk_boris_minsky | **✓ / ✗ (hold −3.75)** | R4 |
| d_monteiro + cfib_demo | **✓ / ✗ (setup −1.48, hold −1.58)** | R4 |
| digit_serial_divider + so_reire_logic_lock | **✓ / ✗ (hold −1.80)** | R4 |
| mcap_rx_uart + digit_serial_divider (B at 69.45 ns) | **✓ / ✗ (hold −1.75)** | R4 |
| rvce_uart_crc_cmd + chiuhanhui_bit_clock | **✓ / ✗ (hold −2.38)** | R4 |
| rte_sine_synth + bartu_kripto | ✗ / ✗ (setup −0.34, hold −4.67) | R5 |

Of the other 3:
- Richard28277 + rte_sine_synth keeps 2 slew violations even with R5.
- jadonk_boris_minsky + d_monteiro and samuelm_pwm_generator + rvce_uart_crc_cmd: their oracle flows exit with
  an error under both R4 and R5.

**Chunk D (pairs 49–62, local): 15 of 19 reached stage 2, giving 10 valid with R4 and 1 more with R5.**
- R5 rescued ieee_pwd + Sumedh350_dot4: reference setup +1.85 ns, against −0.75 ns with R4.
- chickenwhisperer_bb5 + preethi8a_adaptive_lfsr_prng passes signoff and the reference with R4 but fails its gate-level tests
  (see below).
- poket_animal + rtfce: R4 sent OpenROAD's post-placement repair into a memory runaway, 110 GB on the 121 GB
  machine. This chunk had started before `run_ladder.sh` had `MEM`. That flow was killed, and a watchdog
  (`watchdog_v1d.sh`) killed the pair's oracle_R4 at 12 GB. Every later chunk runs with an 8 GB cap.

**Round 2 total: 38 valid instances from 62 pairs, all validated as Harbor tasks.** 33 have an R4 oracle and 5
are R5 rescues. In 33 of the 38 the generic fix (R4) passes the flow's own signoff and fails the reference.

### Third round (65 pairs, `data/compose/v2/`)

`compose/pairs.py` draws pairs reproducibly. The pool is the 70 components that passed stage 1 at least
once, minus:
- customalu (runaway OpenROAD);
- mcs4_cpu (slow gate-level tests);
- seven_segment_games and jjy_spi_watchdog (test timeouts);
- jakedrew_qei (testbench without the top module).

The draw uses seed 20261220 and round-robin offset 3 (A_i is paired with A_{i+3}), and skips every pair already
drawn in either order. That gives 65 pairs under 40,000 µm², run in three chunks: v2a and v2b local, v2c on
amd64.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R5 tried |
|---|---|---|---|---|
| v2a | 22 | 21 | 14 (13 trap the generic fix) | 3, none rescued |
| v2b | 22 | 20 | 13 (one later removed: approximate_mac, no license) | 3, none rescued |
| v2c (amd64) | 21 | 18 | 10 | 1, none rescued |

**preethi8a_adaptive_lfsr_prng fails at gate level.** All three pairs with it pass signoff and the reference
with R4, but fail the gate-level run of its cocotb tests (chunk D, v2a ×2). It is left out of v4.

**Fourth round (v3, 63 pairs)**: seed 20261221, offset 7, three local chunks of 21.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | Tasks |
|---|---|---|---|---|
| v3a | 21 | 15 | 13 | 13, all validate |
| v3b | 21 | 21 | 10 | 10, all validate |
| v3c | 21 | 21 | 9 | 8, all validate (bennett_miller + approximate_mac skipped: no license) |

Six v3a pairs fail stage 1. Each contains gmejiamtz, arminkardovic_montenegro_securekey or
harshilkundety_ro_trng, and over all rounds these three pass their composed RTL tests 0 times in 6 pairs each
(harshilkundety_ro_trng is a ring-oscillator TRNG). They are left out of v4.

**R7 for hold-only near misses.** Where oracle + R4 fails the reference only by a small hold violation
(> −0.3 ns, setup met, no slew or cap) or by 1–10 slew violations, one more oracle flow ran with R7
(R4 with `RUN_POST_GRT_RESIZER_TIMING` on; `compose/r7_cands.py`, `data/compose/v2/local_rx.sh`). Over all
chunks, 16 instances qualified (`data/compose/v2/r7_results.tsv`). R7 fixes all 6 hold-only ones and none of
the 10 slew-limited ones; their slew counts do not change. Each hold-only instance contains factory_test or
rte_sine_synth, and R4 leaves a hold slack of −0.12 to −0.15 ns. `select.py` takes oracle_R7 before oracle_R5.
The 6 become tasks (`select_*_r7.tsv`; their README says what R4 alone leaves) and all validate. From v4 on,
`r7_cands.py` lists only hold-only cases (`--with-slew` for both); v4 adds 2 more rescues, v5 2, v6 2, v8 3, v9 3, v10 2, v11 2, v12 3, v13 2, v14 2, v16 1, v17 3, v18 2, v19 2, v20 2, v22 1, v23 4 and v24 6 (50 of 51 so far; the miss, in v24_10, meets timing with R7 but fails a block's gate-level test).

**R5 rescues, third round (v2b, v2c)**: none. 8bitalu + tinymppt and bartu_kripto + 8bitalu are killed by the
8 GB memory cap in post-placement design repair (OpenROAD reaches 7 GiB; the Harbor environment has 8 GB too).
jadonk_boris_minsky + rebeccargb_styler and Richard28277 + Sumedh350_dot4 keep 20 and 16 slew violations.

**Fifth round (v4, 54 pairs)**: seed 20261222, offset 11, from 61 components (`data/compose/v2/README.md` has
the command and exclusions); three local chunks of 18.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v4a | 18 | 18 | 11 | 1 (Richard28277 + factory_test) | 12, all validate |
| v4b | 18 | 18 | 10 | 1 (factory_test + cejmu) | 11, all validate |
| v4c | 18 | 18 | 11 | 0 (no hold-only near miss) | 11, all validate |

**Sixth round (v5, 54 pairs)**: seed 20261223, offset 13, same pool; three local chunks of 18.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v5a | 18 | 17 (+1 after the include fix) | 9 | 1 (rongbin99_happyredmapleleaf + rte_sine_synth) | 10, all validate |
| v5b | 18 | 18 | 12 | 1 (rte_sine_synth + digit_serial_divider) | 13, all validate |
| v5c | 18 | 18 | 10 | 0 | 10, all validate |

**Include-name clash (v5a).** rongbin99_happyredmapleleaf_audio_chip and rte_sine_synth both have a `pwm.v`.
rte_sine_synth reads its copy with `` `include "pwm.v" ``, which went through the include path `src/a`, `src/b`
and found A's copy, so every stage-1 test failed to compile (`a_pwm` declared twice). `compose.py` now rewrites
such includes to name the block's own copy (`` `include "b/pwm.v" ``) and adds `src/` to the include path, both
only when a clash exists. Without a clash the output is unchanged: a v5a pair recomposes byte-identically. Rerun
by itself (`pairs_v5a_fix.tsv`), the pair passes stage 1 and misses the reference with R4 only on hold
(−0.098 ns), and R7 fixes it (9 of 9 hold-only cases so far). No earlier stage-1 failure had this cause.

**Seventh round (v6, 53 pairs)**: seed 20261224, offset 17, same pool. v6a and v6c ran on the amd64 host.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v6a (amd64) | 18 | 18 | 15 | 0 | 15, all validate (on arm64) |
| v6b | 18 | 18 | 10 | 1 (bennett_miller + factory_test) | 11, all validate |
| v6c (amd64) | 17 | 17 | 11 | 1 (rte_sine_synth + rebeccargb_styler; R7 run locally) | 12, all validate (on arm64) |

**Eighth round (v7, 50 pairs)**: seed 20261225, offset 19, same pool; chunks v7a/v7b/v7c (`queue_v7.sh`).

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v7a | 18 | 18 | 12 | 0 | 12, all validate |
| v7b | 18 | 18 | 13 | 0 | 13, all validate |
| v7c | 14 | 14 | 10 | 0 | 10, all validate |

**Ninth round (v8, 53 pairs)**: seed 20261226, offset 23, same pool; v8a and v8b locally (`queue_v8.sh`), v8c on
the amd64 host (`remote_v8c.sh`).

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v8a | 18 | 18 | 10 | 1 (rebeccargb_hardware_utf8 + factory_test) | 11, all validate |
| v8b | 18 | 18 | 11 | 2 (factory_test + program_counter_top_level, jonathanbytes_alu8_serial + rte_sine_synth) | 13, all validate |
| v8c (amd64) | 17 | 17 | 10 | 0 | 10, all validate (on arm64) |

**Tenth round (v9, 41 pairs)**: seed 20261227, offset 29, same pool; v9a locally (`queue_v9.sh`), v9b on the
amd64 host (`remote_v9.sh`, which went offline during it), v9c locally (`queue_v9c_local.sh`); running.

| Chunk | Pairs | Reached stage 2 | Valid (R4) | R7 rescues | Tasks |
|---|---|---|---|---|---|
| v9a | 14 | 14 | 9 | 1 (rte_sine_synth + lif_sfiguerr) | 10, all validate |
| v9b (local rerun) | 14 | 14 | 9 | 1 (z2a_rgb_mixer + factory_test) | 10, all validate |
| v9c (local) | 13 | 13 | 8 | 1 (ev_motor_control + rte_sine_synth) | 9, all validate |

**Eleventh round (v10, 44 pairs)**: seed 20261228, offset 30; three local chunks (`queue_v10.sh`).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v10a (local) | 15 | 15 | 9 | 0 | 9, all validate |
| v10b (local) | 15 | 15 | 10 | 0 | 10, all validate |
| v10c (local) | 14 | 14 | 10 | 2 | 12, all validate |

**Twelfth round (v11, 51 pairs)**: seed 20261229, offset 31; three local chunks (`queue_v11.sh`).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v11a (local) | 17 | 17 | 11 | 1 | 12, all validate |
| v11b (local) | 17 | 17 | 9 | 1 | 10, all validate |
| v11c (local) | 17 | 17 | 13 | 0 | 13, all validate |

**Thirteenth round (v12, 42 pairs)**: seed 20261230, offset 32; three local chunks (`queue_v12.sh`).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v12a (local) | 14 | 14 | 9 | 0 | 9, all validate |
| v12b (local) | 14 | 14 | 8 | 1 | 9, all validate |
| v12c (local) | 14 | 14 | 9 | 2 | 10, all validate (1 repeat dropped) |

**Fourteenth round (v13, 45 pairs)**: seed 20261231, offset 33; two local chunks (`queue_v13.sh`).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v13a (local) | 23 | 23 | 17 | 1 | 16, all validate (2 repeats dropped) |
| v13b (local) | 22 | 22 | 16 | 1 | 17, all validate |

**Fifteenth round (v14, 31 pairs)**: seed 20270101, offset 34, the first draw with `--dedup-by macro`; two local
chunks (`queue_v14.sh`).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v14a (local) | 16 | 16 | 8 | 1 | 9, all validate |
| v14b (local) | 15 | 15 | 11 | 1 | 12, all validate |

**Sixteenth round (v15, 34 pairs)**: seed 20270102, offset 35, `--dedup-by macro`; two local chunks (`queue_v15.sh`):
v15a on 0-3 after v14b, v15b on 16-19 after round 4's stage-B twin `cls4B6`.

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v15a (local) | 17 | 17 | 9 | 0 (no hold-only case; two slew-limited ones, run with R7 anyway, keep their 9 and 5 slew violations) | 9, all validate |
| v15b (local) | 17 | 17 | 16 | 0 (the one pair without an oracle stops in R4's post-GPL repair) | 16, all validate |

**Seventeenth round (v16, 40 pairs)**: seed 20270103, offset 36, `--dedup-by macro`; two local chunks
(`queue_v16.sh`): v16a on 16-19 after v15b, v16b on 0-3 after v15a.

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v16a (local) | 20 | 20 | 15 | 0 (no hold-only case: of the 5 without an oracle, 4 miss setup or hold by 3.3-13.1 ns, beyond `r7_cands.py`'s 0.3 ns, and in 1 R4's post-GPL repair stops with an error) | 15, all validate |
| v16b (local) | 20 | 20 | 12 | 1 (factory_test + htfab_checkers, hold −0.14 ns with R4; of the other 7, 4 miss setup by 0.41-11.0 ns, 2 leave 3 and 11 slew violations, and in 1 R4's flow stops with an error) | 13, all validate |

**Eighteenth round (v17, 42 pairs)**: seed 20270104, offset 37, `--dedup-by macro`; two local chunks
(`queue_v17.sh`): v17a on 0-3 after v16b, v17b on 12-15 after round 6's stage-A half `cls6c`. v17b is done: 21
pairs, 11 valid with an R4 oracle (all kept by `dedup.py`) and 2 R7 rescues. v17a is done: 21 pairs, 12 valid with an
R4 oracle (none dropped) and 1 R7 rescue (factory_test + rte_sine_synth).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v17b (local) | 21 | 21 | 11 | 2 (digit_serial_divider + factory_test and rte_sine_synth + z2a_rgb_mixer, hold-only with R4; of the other 8, R4 misses hold by 1.6-4.0 ns in 6, 5 of them setup too and 1 with 6 slew violations, and in 2 its flow stops with an error) | 13, all validate |
| v17a (local) | 21 | 21 | 12 | 1 (factory_test + rte_sine_synth, hold-only with R4; of the other 8, R4 misses hold by 1.8-4.7 ns in 7, 5 of them setup too by 1.3-32.6 ns and 2 with 14 and 32 slew violations, and in 1 its flow stops with an error) | 13, all validate |

**Nineteenth round (v18, 32 pairs)**: seed 20270105, offset 38, `pairs_v17.tsv` added to `--exclude-pairs`,
`--dedup-by macro`. Under 40,000 um2 the pool now gives 32 new pairs (v17 42). Two local chunks (`queue_v18.sh`,
split 1-16, 17-32): v18a on 12-15 after v17b, v18b on 0-3 after v17a. v18a is done (16 pairs, 9 valid with an R4
oracle, none dropped by `dedup.py`, no hold-only case for R7). v18b is done: 16 pairs, 8 valid with an R4 oracle
(none dropped) and 2 R7 rescues (configurable_pwm + rte_sine_synth, crissag53_cpu4 + factory_test).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v18a (local) | 16 | 16 | 9 | 0 (of the other 7, R4 misses hold by 0.6-3.2 ns and setup by 1.2-9.2 ns in 5, 1 of them with 3 slew violations, and in 2 its flow stops with an error in post-GPL repair) | 9, all validate |
| v18b (local) | 16 | 16 | 8 | 2 (configurable_pwm + rte_sine_synth and crissag53_cpu4 + factory_test, hold-only with R4; of the other 6, R4 misses hold by 1.8-3.4 ns in all 6, 5 of them setup too by 0.6-16.2 ns) | 10, all validate |

**Twentieth round (v19, 27 pairs)**: seed 20270106, offset 39, `pairs_v18.tsv` added to `--exclude-pairs`,
`--dedup-by macro`; two local chunks (`queue_v19.sh`, split 1-14, 15-27): v19a on 12-15 after v18a, v19b on 0-3
after v18b. v19a is done: 14 pairs, 9 valid with an R4 oracle (none dropped by `dedup.py`) and 1 R7 rescue
(rte_sine_synth + chickenwhisperer_bb5). v19b is done: 13 pairs, 6 valid with an R4 oracle (none dropped) and 1 R7
rescue (lukasseirl + rte_sine_synth).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v19a (local) | 14 | 14 | 9 | 1 (rte_sine_synth + chickenwhisperer_bb5, hold-only with R4; of the other 4, R4 misses hold by 0.8-3.0 ns in all 4, 3 of them setup too by 1.4-13.6 ns and with 3-28 slew violations) | 10, all validate |
| v19b (local) | 13 | 13 | 6 | 1 (lukasseirl + rte_sine_synth, hold-only with R4; of the other 6, R4 misses hold by 0.3-2.1 ns in all 6, 4 of them setup too by 0.3-28.1 ns) | 7, all validate |

**Twenty-first round (v20, 38 pairs)**: seed 20270107, offset 40, `pairs_v19.tsv` added to `--exclude-pairs`,
`--dedup-by macro`; two local chunks (`queue_v20.sh`, split 1-19, 20-38): v20a on 12-15 after v19a, v20b on 16-19
(started as round 6's stage C wound down). v20b is done: 19 pairs, 12 valid with an R4 oracle (none dropped by
`dedup.py`) and 2 R7 rescues (crissag53_cpu4 + rte_sine_synth, ieee_pwd + factory_test). v20a is done too (19 pairs, 12
valid with an R4 oracle, none dropped, no hold-only case).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v20b (local) | 19 | 19 | 12 | 2 (crissag53_cpu4 + rte_sine_synth and ieee_pwd + factory_test, hold-only with R4; of the other 5, R4 misses hold by 1.9-4.6 ns in 4, 1 of them setup too by 4.5 ns and 1 with 6 slew violations, and in 1 its flow stops with an error in post-GPL repair) | 14, all validate |
| v20a (local) | 19 | 19 | 12 | 0 (of the other 7, R4 misses hold by 0.9-3.2 ns in 6, 5 of them setup too by 0.2-30.4 ns and with 2-12 slew violations, and in 1 its flow stops with an error in post-GPL repair) | 12, all validate |

**Twenty-second round (v21, 29 pairs)**: seed 20270108, offset 41, `pairs_v20.tsv` added to `--exclude-pairs`,
`--dedup-by macro`; two local chunks (`queue_v21.sh`, split 1-15, 16-29): v21a on floating cores 0-19 (the load
had fallen to about 14), v21b on 0-3 after v19b. v21a is done: 15 pairs, 13 valid with an R4 oracle (none
dropped by `dedup.py`, no hold-only case). v21b is done: 14 pairs, 8 valid with an R4 oracle (none dropped, no
hold-only case).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v21a (local) | 15 | 15 | 13 | 0 (of the other 2, R4 misses setup by 27.4 ns and hold by 2.1 ns in 1, and in 1 its flow stops with an error in post-GPL repair) | 13, all validate |
| v21b (local) | 14 | 14 | 8 | 0 (of the other 6, R4 misses hold by 1.5-4.2 ns in 4, 3 of them setup too by 0.5-1.9 ns and 1 with 18 slew violations, and in 2 its flow stops with an error in post-GPL repair) | 8, all validate |

**Twenty-third round (v22, 24 pairs)**: seed 20270109, offset 42, `pairs_v21.tsv` added to `--exclude-pairs`,
`--dedup-by macro`; two local chunks (`queue_v22.sh`, split 1-12, 13-24): v22a on floating cores 0-19 (the load
had fallen to about 11), v22b on 16-19 after v20b. Both are done: v22a 12 pairs, 9 valid with an R4 oracle and 1 R7
rescue (keszocze_ssmcl + factory_test); v22b 12 pairs, 4 valid (none dropped by `dedup.py` in either).

| chunk | pairs | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|
| v22a (local, floating) | 12 | 12 | 9 | 1 (keszocze_ssmcl + factory_test, hold-only with R4; of the other 2, R4 misses setup by 1.0 and 2.7 ns and hold by 0.01 and 1.1 ns) | 10, all validate |
| v22b (local) | 12 | 12 | 4 | 0 (of the other 8, R4 misses hold by 1.3-3.9 ns in 5, 3 of them setup too by 1.0-4.4 ns and 1 with 4 slew violations, and in 3 its flow stops with an error in post-GPL repair) | 4, all validate |

**A wider component pool (v23 on, `data/compose/v3/`).** By v22 the 70-component pool gave only 24 new pairs, and
the same blocks kept coming back. The 1,071 TT designs prepared by closure rounds 3-7 were checked against the first
pool's rules: 150-1,300 cells, a testbench of their own (not TT's template) that passes at RTL, no latches, and every
flip-flop clocked from `clk` (`compose/comp_static.py`, new). 261 of 503 candidates pass and join (`pool_v3.txt`, 331
components). v23 draws 320 pairs from it (210 with two new blocks, 102 with one), run in 16 chunks of 20 by lane
workers (`lane_v23.sh`), one per 4-CPU range. After v23's stage 1, components whose own test failed in every composite
they were in, and those `compose.py` rejects, are dropped (`pool_v4.txt`, 295); v24 draws 277 pairs from it.
v24 stopped on 2026-12-22, when the disk filled with old run folders: 26 of its tasks had finished and validated before
then and were added. It resumed the same day at 12:29, after the cleanup: v24_01's 14 tasks are generated again from
its records, which ended before the disk filled, and v24_04 .. v24_14 run again from the start (see
`data/compose/v3/README.md`). v24 is done: of 277 pairs, 269 compose and pass their RTL tests in the composite, 178
have an R4 oracle and R7 rescues 6 of the 7 hold-only pairs: 184 tasks, all validate. Task generation ends here, at
1,254 tasks.
v23 is done: of 320 pairs, 301 compose, 245 pass their blocks' RTL tests in the composite (the composite renames
modules and wraps pins, so testbenches that read internal signals by name, use a top other than `tb` or need cell
models fail there), 172 have an R4 oracle and R7 rescues the 4 hold-only pairs: 176 tasks, all validate (table
per chunk in `data/compose/v3/README.md`).

**Duplicate pairs.** Two components of the composite pool were taped out on two shuttles each (Richard28277 on
tt08 and ttsky25a, rebeccargb_styler on tt09 and ttsky25a), and `pairs.py` compared `shuttle__macro` names, so a
pair could be drawn again with the other copy of a block, and a block paired with its own copy. Four committed
tasks were such repeats and are removed (each repeats an earlier task's two blocks in swapped order, except the
self-pair): compose-cejmu-richard28277 (v10c; compose-richard28277-cejmu stays), compose-rebeccargb_styler-cfib_demo
(v11c; compose-cfib_demo-rebeccargb_styler stays), compose-richard28277-rsa_simple (v7a; compose-rsa_simple-richard28277
stays) and compose-richard28277-richard28277 (v7c, both blocks the same design). Their chunks' task counts above are
as generated. `compose/dedup.py` now filters each select file before generation against the committed tasks'
blocks (macro names, either order); it drops two of v13a's pairs, and v12c (running) has one more, smunigan_ipv4_filter + tt08's Richard28277,
which v6a drew with ttsky25a's copy. `pairs.py --dedup-by macro`
draws without such repeats, from v14 on; its default reproduces the recorded draws v2-v13.

**Gaps.**

- The reference SDC cuts all cross-domain paths (`set_clock_groups -asynchronous`). An expert would also bound
  Gray-pointer skew with `set_max_delay -datapath_only`. Adding that to `ref.sdc` makes a harder variant.
- Testbenches that reach into the design hierarchy need a filter at stage 1.

### Licenses (2026-12-19)

Every task copies its TT projects' source files into the workspace, so each project must carry a license that
allows redistribution. Of the 70 components in the pool, 68 have Apache-2.0 LICENSE files (the TT template's),
jeffadickson_tinytmr has MIT, and approximate_mac (github.com/RVCE-ECE/Approximate-Mac) has no LICENSE file at
the submitted commit or at HEAD. Over all 2,596 TT SKY130 projects, `tt_sky130_projects_full.csv` lists 73 with
no license.

- `adapter/families/tt.py` reads the license from the project's LICENSE file (`license_kind`), and the closure,
  compose and pipeline generators refuse a project without one (`require_license`). The license goes into
  `task.toml` and the README, per component for compose (`Apache-2.0 (A), MIT (B)`).
- `build_batch3.sh` skips a pair with an unlicensed component, and `classify/round2.py` skips unlicensed failing
  designs before any recipe flow.
- Removed from the dataset: `compose-approximate_mac-jeffadickson_tinytmr`, `compose-approximate_mac-rebeccargb_styler`,
  `compose-willwhang-approximate_mac` and `pipeline-approximate_mac-6ns-l2`. Their records stay in `data/`.
- Fixed in place: `compose-strasti-jeffadickson_tinytmr` (README and `task.toml` now say MIT for block B; the
  grading files are unchanged, so its validation stands).

---

## 3. Pipelining tasks (`pipeline/`)

### Task contract

The task: "close timing at clock P; the outputs may lag the original by up to L cycles". It is checked by:

- the agent's signoff and the reference STA at P;
- `latency_equiv.py`: an iverilog miter that feeds the original RTL all inputs (including `rst_n` and `ena`)
  delayed by L cycles and compares every output after warm-up, over 20,000 random cycles. Wrong-L negative
  controls fail with hundreds to thousands of mismatches.
- Output bits on which the original is X or Z are don't-care (any value refines X); a candidate X where the
  original is 0/1 is a mismatch. The first version compared with `!==`, X included, and two valid closure
  oracles failed their gate-level check: `flex_mac` (an uninitialized accumulator is X in RTL for a few cycles
  after reset, while the gate-level cells resolve it to 0; 48 of 95,784 checked bit-cycles) and `mikael`
  (`uio_out`/`uio_oe` are undriven, Z in RTL and tied to 0 in the netlist). The task grader
  (`adapter/grader/latency.py`) reports the X bit-cycle count, so a vacuous check is visible.

The spec is set after the oracle, from two checks:

- the corrected bound (§1) proves the original RTL cannot meet P under any flow config;
- a constructed oracle does meet it.

### Oracle by construction (`make_oracle.py`)

The wrapper adds L output register stages, then Yosys/ABC retimes them into the logic. ABC needs
`abc -dff -script +strash;retime,-M,4;map`; the default `dretime` leaves the registers at the outputs. Sync-reset
and enable flops are first legalized to plain DFF + logic so ABC can move them too. Async-reset flops stay fixed.

Variants:

- `--iret`: keeps one input stage fixed and retimes only the rest;
- `--naive`: input + output registers, no retiming (the "just add flops" baseline).

Two fixes were needed for sequential designs (2026-12-19):

- **Parameterized submodules.** Yosys asserted (`modules_.count(module->name) == 0`) when the top was renamed
  before elaboration. The design is now elaborated on its own (`hierarchy`, `proc`, `flatten`) and then renamed.
  Flat designs give byte-identical output. LH_TapeoutMultiplier gives the same logic with different internal
  net numbers.
- **ABC abort.** ABC aborts (return code 134) in min-delay retiming (`retime -M 4`) on 44 variants of the
  sequential designs. On abort, `make_oracle.py` uses mode 6 (Pan's optimum-delay retiming) and records the mode
  in `retime.json`. Every shipped oracle still comes out of mode 4.

### Multiplier (LH_TapeoutMultiplier, combinational 8×8 Baugh-Wooley, TT clock 20 ns)

Corrected bound, best over synthesis strategies (ns):

| RTL | 20 ns | 12 ns | 10 ns | 8 ns |
|---|---|---|---|---|
| original | +3.44 | **−0.07** | **−1.27** | **−2.47** |
| output register (L=1) | +7.03 | +0.63 | +0.01 | −1.13 |
| input + output registers (L=2) | +11.11 | +3.11 | +1.11 | **+0.01** |
| retimed, L=2 | +11.77 | +5.37 | +3.77 | +2.17 |

<!--PIPE_LH-->
Real flows, best result over the configs tried (default, R1, R3, R4, R5). Each cell gives the outcome, the
config that produced it, and how many configs were tried:

| RTL | 12 ns | 10 ns | 8 ns | 6 ns |
|---|---|---|---|---|
| original | setup −2.78 (in-out) [def; 1] | setup −3.95 [def; 1] | setup −5.16 [def; 1] | setup −6.35 [def; 1] |
| in + out registers, L=2 | setup −0.43 (reg-reg) [R4; 2] | setup −0.22 [R1; 4] | **setup −2.23** [R1; 2] | setup −4.24 [def; 1] |
| in + out registers, L=3 | – | – | **setup −2.25** [R1; 1] | – |
| retimed, L=2 | PASS +2.65 [R1; 3] | PASS +1.05 [R1; 5] | **PASS +0.11** [R1; 3] | setup −0.25 [def; 1] |
| input-fixed retimed, L=3 | – | PASS +0.43 [R5; 3] | setup −0.18 [R5; 3] | setup −0.25 [R5; 4] |

**The task: LH_TapeoutMultiplier at 8 ns, latency ≤ 2.**

- The original RTL cannot do it: the bound is −2.47 ns.
- Registering the inputs and outputs is not enough: the bound is +0.01 ns before any wire, the real flow gives
  −2.2 ns, and a third cycle of latency does not help, because the whole multiplier is still between two
  registers.
- The retimed L=2 oracle passes with R1 and is checked latency-equivalent over 20,000 cycles.

So the agent has to split the array into balanced stages, then still close the layout (slew needs R1-style
repair settings). The 10 ns / L ≤ 2 version is an easier rung: naive registers miss by only 0.22 ns there.

Findings from building the oracle:

- Retiming all stages from the pins (`ret*`) balances AIG depth but ignores I/O delays and input fanout trees,
  so recipes that add buffers (R3–R5) push the input-to-register paths over budget. R1, which does not exclude
  1× cells, works best.
- Keeping the input stage fixed (`iret*`) helps at L=3.
- R5 crashed (exit 1) on one variant and repair_timing ran past the 30-minute cap on another. Oracle generation
  needs a small config ladder, not one recipe.
<!--/PIPE_LH-->

### A sequential design (2048_vga_game, 509 sync/no-reset flops, clock 20 ns)

<!--PIPE_2048-->
The default flow misses its 20 ns clock by −4.48 ns (reg-reg), and 110 of its 112 failing register pairs are
feed-forward. `make_oracle.py` produces L=0, 1 and 2 versions that are latency-equivalent over 20,000 cycles;
wrong-L controls fail with 159–204 mismatches. But the bound shows retiming does not help: the best over
strategies is +5.67 ns for the original and +5.10 / +5.10 / +3.98 ns for the L=1 / L=2 / L=0 versions, and the
L=0 flow gives −4.70 ns.

The original is already feasible with DELAY synthesis (+5.67 ns). Its post-route loss comes from the flow: AREA
synthesis plus 2,785 slew pins. So 2048 is a flow task ("change synthesis strategy, repair slew"), not a
pipelining task. The bound tells the two apart before any layout is run.

So the pipelining generator should take only designs where:

1. the corrected bound of the original is negative at the target clock;
2. the bound of the retimed version is positive;
3. a real flow of the oracle passes.

The flow check is the only expensive step.
<!--/PIPE_2048-->

### Search over the combinational designs (`pipe_search.py`)

There are 19 purely combinational designs among the 300 scanned. A ring oscillator, an async lock and a
`dff_mem` were dropped, which left 16. For each design, `pipe_search.py` made five variants (orig, naive2,
ret2, ret3 and iret3) and bounded each one at 4, 5, 6, 7, 8 and 10 ns under three synthesis strategies, about
1,700 synthesis runs of a few seconds each.

A clock P is picked when three conditions hold at P:

- the original's best bound is below −0.3 ns;
- a retimed variant's bound is at least +0.75 ns;
- the naive registering is at about 0 ns.

The bound then predicts that naive registering will fail once wires are added. Real flows followed at the
picked P: three retimed variants × {R1, R4, starting config}, plus naive2 with R1 and R4.

Outcomes:

- **No P found** (the design is too shallow to be infeasible at 4 ns, or too deep to fix): `chip_rom`,
  `onchip_adder_nm`, `prathiba_finite_sbox`, `spacewar`.
- **Dropped:** `snpu`; its variants fail Yosys checks (544 errors, from a combinational loop in its RNG).
- **Picked but no variant passed a real flow:** `alu_bns` (8 ns; best ret3/R1 +0.40 ns but 20 slew
  violations; R3, R4 and R5 all at −0.13 to −0.35 ns). Flow round 7 (DELAY 4 + repair, see below) later found
  an oracle: ret2 + D4R4, +1.30 ns.
- **Passed only in a second flow round** (R3 and R5 on ret2 / ret3 / iret3): `kb2ghz_xalu` (4 ns, ret3 + R3,
  +0.02 ns; ret2 + R5 −0.00) and `secd_8_array_mult` (4 ns, ret2 + R5, +0.04 ns; ret3 + R5 and iret3 + R5 pass
  too). Both became tasks.
- **Passed in the first round:** 8 designs. Five of them are the same tt09 class assignment (a 4-bit array multiplier by
  different students), so only two of those became tasks.

| Task | P | L | Original bound | Naive control (real flow) | Oracle (real flow) |
|---|---|---|---|---|---|
| `array_mult_structural_sectiond_group3` | 5 ns | 2 | −1.20 | −0.16 (R1) | ret2 + R1, +0.51 |
| `b_2_array_multiplier` | 4 ns | 2 | −0.71 | −0.13 (R1) | ret2, starting config, +0.15 |
| `bpaiz_multiplier` | 5 ns | 2 | −1.03 | −0.23 (R1) | ret2, starting config, +0.53 |
| `ieee_perceptron` | 4 ns | 3 | −0.39 | −0.21 (R1) | ret3 + R1, +0.03 (ret2 misses by ≤ 0.02) |
| `vedic_4x4` | 4 ns | 3 | −0.77 | −0.44 (R1) | ret3, starting config, +0.08 |
| `vedic_mult` | 4 ns | 3 | −0.80 | −0.58 (R1) | ret3 + R1, +0.07 |
| `kb2ghz_xalu` | 4 ns | 3 | −0.87 | −0.54 (R1), −0.76 (R4) | ret3 + R3, +0.02 |
| `secd_8_array_mult` | 4 ns | 2 | −0.85 | −0.85 (R1), −0.95 (R4) | ret2 + R5, +0.04 |

All eight validate through Harbor (`datasets/sky130-pd/pipeline-*`). Real flows lose 0.3–1.0 ns against the bound,
and naive registering lands at −0.1 to −0.6 ns. Several oracles pass by less than 0.1 ns, so these tasks
demonstrate feasibility, not a comfortable margin. Records: `data/pipeline/search_v1/`.

### Search over sequential designs (`pipe_search.py`, `data/pipeline/search_seq_v1/`)

**Candidates.** 70 sequential designs from the scan: ≤ 2,000 cells, clock ≤ 100 ns, critical path ≥ 6 ns, and
not used in another task. 68 prepare cleanly once the two `make_oracle.py` fixes above are in.

**Clock grid.** Three periods per design, at 0.45, 0.6 and 0.75 × its estimated critical path (rounded to
0.5 ns, at least 4 ns; `seq_periods.json`). Two synthesis strategies, DELAY 0 and DELAY 4. AREA 0 is dropped:
over the combinational search it moved the best bound by 0.009 ns on average and by 0.29 ns at most.
- **Round 1** bounded orig, ret2 and naive2: 1,224 synthesis runs.
- **Round 2** bounded ret3 and iret3 for the 19 designs where ret2 helped but fell short: 228 runs.

**Equivalence screen.** A new step, `pipe_search.py equiv`, runs the grader's miter with two 20k-cycle random
runs, one of them with resets every 1,000 cycles. It finds the smallest passing L. A variant that already
passes at L = 0 is vacuous: under random stimulus its outputs never depend on its inputs. That is how
smunigan_ipv4_filter was dropped. Every other pick is equivalent at exactly its latency (`equiv.jsonl`).

Outcomes so far:

| Design | P | Oracle (real flow) | Naive control (real flow) | Result |
|---|---|---|---|---|
| approximate_mac | 6 ns | ret2 + R1, +0.16 | −1.00 (R1), −1.14 (start) | **task**, later removed (no license) |
| udxs | 8 ns | ret2 + R1, +1.51 | −2.15 (R1), −2.12 (start) | **task** |
| strasti | 5.5, 6 ns | R1 +0.33 (ret2) / +0.81 (ret3) at 6 ns, with 22 slew vio; slew-clean recipes −0.02 to −0.17; **round 7: ret2 + D4R1 +0.12** | −1.36 (R1, 6 ns); −0.09 (D4R1) | **task** (round 7) |
| vga_ascii | 9 ns | R6 +1.10 (iret3) with 7 slew vio; slew-clean recipes −0.12 to −0.36; **round 7: ret2 + D4R4 +1.78** | −2.31 (R1); −1.16 (D4R4) | **task** (round 7) |
| sumedh350_dot4 | 9, 10 ns | R1 +1.98 (ret2, 10 ns) with 79 slew vio; slew-clean recipes −0.31 to −0.78; **round 7: iret3 + D4R4 +2.98** | −2.80 (R1, 10 ns); −3.74 (D4R4) | **task** (round 7, L = 3) |
| parakeet, rebeccargb_intercal_alu | 12.5, 10.5 ns | ret2 does not fit the tile (DPL-0036; 177% utilization) | | dropped |
| malex1269_rana_dorada, peterm_weebiano | 9.5, 13 ns | picked once ret3/iret3 were bounded; every variant overflows the tile (103–109%) | | dropped |
| vmm_bnn | 6.5 ns | even naive2 needs 117% utilization | | dropped |
| smunigan_ipv4_filter | 6.5 ns | vacuous equivalence check | | dropped |

Both tasks use only sync-reset flops (8 and 15), so ABC retimes every register. They validated through Harbor
(`datasets/sky130-pd/pipeline-udxs-8ns-l2`; `adapter/build_batch4.sh`). `pipeline-approximate_mac-6ns-l2` was
later removed because the project has no license; its generator call is kept, commented, in `build_batch4.sh`.

**The slew/setup trade-off.** In three designs the retimed RTL has setup slack to spare (up to +2 ns), but
10–120 pins exceed the 0.75 ns slew limit. The violators sit on high-fanout nets: diode-loaded nets from R1's
heuristic diodes, and nets driven by a 1x fanout buffer. Two extra generic recipes were tried; both are outside
the classification ladder (`make_jobs.EXTRA_RECIPES`):
- **R6** = R1 without heuristic diodes;
- **R7** = R3 without heuristic diodes, i.e. R4 with post-route timing repair kept on.

Every slew-clean flow (R4, R5, R7) gave up 0.3–0.6 ns of setup and missed. Two looser clocks were also tried:
sumedh350_dot4 at 10 ns, and strasti at 6 ns. Neither changed this. vga_ascii at 9.5 ns no longer counts as
infeasible as written: its original bound there is −0.11, above the −0.3 ns threshold.

**Flow round 7 (2026-12-20): DELAY 4 synthesis plus repair.** Classification round 2 showed that DELAY 4
synthesis followed by a repair recipe (D4R1, D4R4) fixes exactly this trade-off: DELAY 4 buys setup room and the
repair recipe then clears the slew. The three designs were rerun at the same clocks with D4R1, D4R4 and SD4 on
ret2, ret3 and iret3, plus naive2 with D4R1 and D4R4 (33 flows, `flows7` rows in `flows.jsonl`). All three now
have an oracle, and naive registering with the same recipes still fails:
- strasti @ 6 ns: ret2 passes with D4R1 (+0.12 ns) and D4R4 (+0.07); ret3 and iret3 pass too (+0.91, +0.14).
  naive2 misses by 0.09 (D4R1) and 0.08 ns (D4R4). Task `pipeline-strasti-6ns-l2` (ret2 + D4R1).
- vga_ascii @ 9 ns: ret2 + D4R4 +1.78 ns, ret3 + D4R1 +1.91, iret3 + SD4 +2.31; naive2 −0.62 / −1.16 ns.
  Task `pipeline-vga_ascii-9ns-l2` (ret2 + D4R4).
- sumedh350_dot4 @ 10 ns: only iret3 + D4R4 passes (+2.98 ns); no latency-2 variant does (ret2 + D4R4 fails in
  detailed placement, ret2 + D4R1 keeps 184 slew violations). naive2 −3.74 ns. Task
  `pipeline-sumedh350_dot4-10ns-l3` (iret3 + D4R4).
Each task has two controls: naive2 with the oracle's recipe, and the oracle RTL with SD4 (slew violations). All
three validate (`adapter/build_batch4.sh r7`). The same rerun on the combinational alu_bns (8 ns) gives ret2 +
D4R4 +1.30 ns against naive2 −2.09 ns: task `pipeline-alu_bns-8ns-l2` (`adapter/build_batch2.sh r7`), validated.

**Flow round 8 (2026-12-20): a lower pick margin.** With the oracle-variant margin lowered from 1.0 to 0.3 ns,
the pick adds two designs: int4_matrix_multiplier @ 6.5 ns and jonahsaunders_slsvga @ 12.5 ns (iret3 bounds +0.46
and +0.48 ns; `plan.json` now lists them, `plan_before_r8.json` is the plan without them). All their variants pass
the equivalence screen. Neither fits its tile, though. Of 42 flows (R1, R4, R7, SD4, D4R1, D4R4 on ret2, ret3 and
iret3, and naive2 with R1, D4R1 and D4R4), 30 stop at global placement with utilization of 115–145% (GPL-0301) and
11 in detailed placement (DPL-0036). The only completed flow (jonahsaunders ret2 + R1) misses setup by 3.99 ns.
No task. The pipeline registers' area is what this search cannot add to a tile already near full.

**Area.** Five of the 11 picks overflow the tile once registers are added. The pick step could screen for
this from the synthesized area it already has.

### Closure at a tightened clock (`pipeline/tighten.py`)

The original designs of the sequential search also make closure tasks: a clock where the starting config
cannot pass and a flow change can.

**A first attempt failed.** It used each design's feasibility edge on the coarse grid (12 designs, 60 flows on
amd64, `clos1`). It found no task. At those clocks the DELAY-synthesis bound said +0.4 to +2 ns, but real flows
missed by 0.3–2.7 ns under every recipe. One design (ag2048_tiny_calculator) does not fit its tile at all
(104%).

**What R5 showed.** R5 was usually the best recipe there, and R5 is the only recipe that changes synthesis
(DELAY 1). The starting config synthesizes with AREA 0, and the DELAY-vs-AREA 0 bound gap is large: 1.3–9 ns
in 55 of 68 designs.

**The refined search.**
- **AREA 0 bounds** for every original at every grid clock (210 runs).
- **`tighten.py window`** brackets each design's window. It runs between the loosest grid clock where DELAY
  synthesis has less than 1 ns of room and the tightest where AREA 0 is no longer infeasible. It then bounds a
  0.5 ns grid inside that bracket: 37 designs, 121 clocks, 363 runs.
- **What the measurements show:** the AREA 0 bound jumps to about 0 as soon as the resizer can meet the clock,
  and at that point DELAY synthesis is typically only +1.1 to +1.4 ns ahead.
- **`tighten.py plan`** keeps a clock where AREA 0 is provably infeasible (bound < −0.3 ns) and DELAY synthesis
  has ≥ 1 ns of room. 6 designs qualify: chaotic_rng @16, jjy_spi_watchdog @8, leongamboa @12, malex1269 @15,
  mayamelon_top @11.5 and sai222777 @6 ns.

**Flows: one task from 6 designs.**
- **Round 1 (`clos2`):** each of the 6 designs ran the starting config, R1, R4 and R5, plus SD0 and SD4, which
  change only the synthesis strategy.
- **Round 2 (`clos3`):** the 4 designs that came closest ran DELAY 0 / DELAY 4 variants of R1, R4 and R7.

| Design @ P | best AREA 0 synthesis | best DELAY synthesis | outcome |
|---|---|---|---|
| jjy_spi_watchdog @ 8 ns | R1 −0.14 | SD4 +1.41 with 11 slew; **D4R4 / D4R7 +0.96, clean** | **task** |
| sai222777 @ 6 ns | def −0.57 | D4R1 −0.11 with 44 slew; SD4 −0.27 | no |
| leongamboa @ 12 ns | R1 −1.12 | D4R7 −0.37; SD0 −0.38 | no |
| mayamelon_top @ 11.5 ns | def −0.99 | D4R1 −0.36 with 46 slew; others fail routing | no |
| chaotic_rng @ 16 ns | def −0.87 | DELAY synthesis overflows the tile (103%) | no |
| malex1269_rana_dorada @ 15 ns | every flow fails detailed placement | | no |

**The task, `closure-jjy_spi_watchdog-8ns`.** At 8 ns the AREA 0 bound is −0.63 ns, so no placement or routing
change can save the starting synthesis. DELAY 4 synthesis has the setup room, but it needs a recipe whose
last step is slew/cap repair. Controls: SD4, R4, R5 and D4R1, each fails one way. Oracle: D4R4.

**Why the yield is low.** A DELAY bound of +1.2 to +2.75 ns was not enough room for most designs: the real
flows lost 1.5–3 ns to wires and repair. Only jjy_spi_watchdog, a small design (3.2k cells), kept a margin.

### Which designs this applies to

`loop_check.py` takes each failing reg-to-reg path from the post-route timing report. It checks whether both ends
lie in the same strongly connected component of the gate-level netlist's register graph. If they do, the path is
on a feedback loop (an FSM, an accumulator, a CPU datapath), and adding latency would change the behaviour;
only retiming within the loop, or an algorithmic change, helps. If they don't, the path is feed-forward and can
be pipelined.

| Design | Failing reg-reg pairs | On a loop | Feed-forward | Verdict |
|---|---|---|---|---|
| nitelich_riscyjr (CPU) | 54 | 54 | 0 | not a pipelining task |
| abhinavputhran_raycast | 37 | 21 | 16 | mixed |
| robot_controller | 103 | 42 | 61 | mixed (also 427 in-reg paths) |
| rishabhrkaushik_fractal | 242 | 23 | 219 | mostly pipelinable |
| 2048_vga_game | 112 | 2 | 110 | pipelinable |
| josenbm | 939 | 0 | 939 | pipelinable (but async-reset flops) |
| mikael / LH_TapeoutMultiplier | – | – | – | I/O paths only (in-reg / in-out) |

**Reset style** limits the automatic oracle, because ABC only moves flops without async reset. Of 291
parseable designs among the 300 scanned:

| Kind | Designs |
|---|---|
| Purely combinational | 19 |
| Only sync-reset or reset-free flops (oracle applies directly) | 129 |
| Some async-reset flops (those stay fixed; the oracle covers the logic between them and the outputs) | 143 |

---

## 4. Files

| Path | What |
|---|---|
| `common/rubric.py` | metrics → pass/fail rubric; netlist parser; failure signature (path classes, slew/cap nets by driver class, `check_setup`) |
| `common/ref_sta.py` | reference STA of a finished run against any SDC, all corners (matches LibreLane's numbers on the same SDC) |
| `classify/make_jobs.py` | noise / recipe / random / bound variants per design; recipes R1–R5 |
| `classify/bound_sta.py` | zero-wire, resizer-repaired setup bound |
| `classify/classify.py` | class per design, closest run, hint |
| `compose/compose.py` | A + B + async FIFO → instance (RTL, config, spec, reference SDC, oracle patch, tests) |
| `compose/pilot.py`, `compose/evaluate.py` | stage 1 (compose + RTL tests) and stage 2 (flows → own / reference / gate-level) |
| `compose/select.py` | valid instances from stage-2 records (oracle passes everything, both naive starts fail the reference) |
| `compose/check_component.sh`, `compose/port_usage.py` | component screening |
| `pipeline/make_oracle.py` | retimed / input-fixed / naive pipelined variants |
| `pipeline/latency_equiv.py` | latency-L equivalence miter |
| `pipeline/loop_check.py` | feedback-loop vs feed-forward failing paths |
| `pipeline/pipe_search.py` | pipelining task search: variants → bound grid (periods × strategies) → pick P → flows |
| `docker/Dockerfile.tb` | adds cocotb 1.9.2 + pytest to the LibreLane image |
| `data/` | per-run results (JSON lines / CSV) behind every table here |

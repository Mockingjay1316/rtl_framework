# Classification round 6 (cls6)

Rounds 3-5 (`../cls3/`, `../cls4/`, `../cls5/`) drew every distinct-repo design that TT's own metrics mark as
failing and that has at most 8,000 cells. Round 6 takes the two parts of the pool they left out, and classifies them
the same way.

**Draw (`draw.json`, `set.txt`).** From `research/task_supply/data/tt_sky130_projects_full.csv`, with the base filter
of the earlier rounds (Verilog or SystemVerilog, 9 corners, accessible, a license), the designs not prepared in
rounds 1-5:

- **large**: TT's metrics show a failure (setup, hold, slew, capacitance, antenna or DRC) and the design has more
  than 8,000 cells;
- **clean**: TT's metrics show no failure and the design has at most 8,000 cells. TT hardened these with its own
  flow and versions, so LibreLane 3.0.17 at the TT clock can still fail them.

Large designs that TT's metrics mark clean are left out. Of the 431 candidates, 82 share a repo with a design
prepared before or with an earlier pick (`random.Random(20261221)` order, one design per repo); the other 349 are
drawn: 300 clean, 49 large. `draw.json` lists each with TT's failure flags, cell count, tiles and part.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r6`: 345 of 349 prepared (tt07's
chess and emern_top and tt08's faramire_rotary_ring_wrapper have no `src/config.json`; ttsky26e's mmalpha's layout
does not parse). ttsky25b's PseudoSM_ASIC sets no `CLOCK_PERIOD`, so 344 go on. Their git remotes match none of the
912 repos prepared before and none repeats within the round.

**Stage A (`stageA_plan_g.json`, `stageA_plan_c.json`, `cls6A.sh`, `cls6A_c.sh`).** The default flow at each
design's TT clock: the 46 large designs on CPUs 4-7 and 8-11 (`cls6g`) with a 60-minute cap, the 298 clean ones on
CPUs 12-15 and 16-19 (`cls6c`) with a 30-minute cap. The first try at `cls6c` stopped while copying sources, on a
dangling editor lock link (`src/.#project.v` in ttsky25a's brent_kung); the link was removed and `cls6A_c.sh` started
`cls6c` again. Stages B and C (`cls6B_loop.sh`, `cls6C_loop.sh`) follow as in rounds 4 and 5, each on one floating
slot, with a 60-minute cap for the large designs.

**Overflow.** The stage-B loop reads new stage-A results only between its flow runs, and its first run (11 designs)
was still going when `cls6c` finished. `cls6B2_split.sh` then ran `round2.py stageb` on `cls6B` and moved the 77
designs it added, none of them started, to the twin `cls6B2` (CPUs 16-19 and one floating slot); `../cls4/overflow.sh`
moved half of those (38) to `cls6B3` on two floating slots. `overflow.sh` runs its flows with a 30-minute cap and
`cls6B3` holds 4 large designs, so that run was stopped a minute in, its 4 started jobs were cleared, and
`cls6B3_run.sh` runs `cls6B3` with the 60-minute cap.
When floating slots and concurrent task validations took the load to 47-62 (20 cores), the
unstarted jobs of `cls6B2` (14) and `cls6B3` (84) were taken out of their queues; `cls6B2_pin.sh` then reran `cls6B2`
on CPUs 16-19 only, and `r6_more.sh`, once the 15-minute load was below 32, moved half of stage C's unstarted
designs (11) to `cls6C2` on one floating slot and later reran `cls6B3` on one floating slot (`pipe_search.py` rebuilds
a queue from the plan and skips jobs with results). `overflow60.sh` is `../cls4/overflow.sh` with a 60-minute cap.
Once `cls6g` was done, `r6_c3.sh` moved half of stage C's unstarted designs to `cls6C3` on CPUs 4-7 and 8-11; there
were only 2 then, and when they were done half of the designs then unstarted (10) moved to `cls6C4` on the same CPUs. `cls6C_loop.sh`'s twin
test also matches files such as `cls6B2.log`, so it would never stop; `swapC6.sh` replaces it, between two of its
iterations, with `cls6C_loop2.sh`, whose test skips them.

**Done.** All three stages finished at about 21:18 on 2026-12-21 (`CLS6B_DONE` in `cls6B_loop.log`, `CLS6C_DONE` in
`cls6C_loop.log`, both written by the loops themselves). Stage A ran 344 default flows (46 large, 298 clean),
stage B ran 97 designs, and the 74 with a passing stage-B recipe went through stage C (in `cls6C`, `cls6C2`, `cls6C3`
and `cls6C4`). Every one of the 74 is a task (48, `adapter/build_batch10.sh`) or is listed under "Not added" (26).

**Checks before a task is made** are round 4's (`../cls4/README.md`).

## Tasks

`adapter/build_batch10.sh`. TT's metrics mark a clean-part design as passing; for the clean-part tasks below,
LibreLane 3.0.17's default flow at the TT clock does not pass.

| task | part | clock | oracle | passing recipes | failure |
|---|---|---|---|---|---|
| closure-crispy_vga | clean | 20 ns | R4 | R4, R7, D4R1, D4R4 | slew (16 nets) |
| closure-yuri_panchul_sea_battle | clean | 20 ns | D4R4 | R3, R5, D4R4 | slew (20 nets), setup met by only 0.37 ns; R4 and R7 fix the slew but miss setup |
| closure-adder_accumulator_sathworld | clean | 20 ns | D4R1 | R5, D4R1, D4R4 | slew (2 nets) |
| closure-alf19185_alu | clean | 20 ns | R1 | every recipe but SD4 and R5 | slew (5 nets); one control (SD4) |
| closure-andrewsmith_alif | clean | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (14 nets); tt09's tt_um_alif, named after its repo's owner |
| closure-anislam | clean | 20 ns | R1 | every recipe but SD4 and R5 | slew (6 nets); R5 fixes the slew but misses setup |
| closure-fangameempire_cdc_test | clean | 20 ns | R4 | R3, R4, R7, D4R4 | slew (18 nets) |
| closure-chip4lyfe | clean | 20 ns | R6 | every recipe but SD4 and R1 | slew (1 net) |
| closure-katrogacheva_delta_liafn | clean | 20 ns | SD4 | SD4, R3, R4, R5, R7 | slew (1 net); D4R1 and D4R4 reach the 7 GiB memory cap |
| closure-arheidar_idann | clean | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (8 nets) |
| closure-kailinsley | clean | 20 ns | R1 | every recipe but SD4 | slew (5 nets); one control (SD4) |
| closure-kergsy_lif_tk | clean | 20 ns | R4 | R4, R7, D4R4 | slew (7 nets) |
| closure-bmurmann_decimation_filter | clean | 20 ns | D4R1 | D4R1, D4R4 | slew (7 nets); R4, R5, R7 and R3 fix the slew but miss setup |
| closure-favoritohjs_scroller | clean | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (4 nets) |
| closure-nomuwill | clean | 20 ns | R4 | R3, R4, R7 | slew (23 nets); fills 62.6% of the core, t+1..t+4 for the noise test |
| closure-jonathan_thing_vga | clean | 20 ns | D4R4 | R5, D4R4 | slew (6 nets) and 1 capacitance violation; R1, R3, R4, R6 and R7 reach the 7 GiB memory cap; fills 68.6% of the core, t+1..t+4 for the noise test |
| closure-suaislam_systoliclif | clean | 20 ns | R1 | every recipe but SD4 | slew (3 nets); one control (SD4) |
| closure-mac_spst_tiny | clean | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (10 nets) |
| closure-tobimckellar_led_driver | clean | 20 ns | SD4 | every recipe but D4R1 | slew (1 net); one control (D4R1) |
| closure-arfanghani_minirisc | clean | 20 ns | R1 | every recipe but SD4 | slew (2 nets); one control (SD4) |
| closure-jhern424_two_lif_stdp | clean | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (23 nets) |
| closure-flummer_ltc | clean | 20 ns | R6 | R4, R6, R7, D4R1, D4R4 | slew (12 nets) |
| closure-sc_bipolar_qif_neuron | clean | 20 ns | R1 | every recipe but SD4 and D4R1 | slew (2 nets) |
| closure-marvinbrth_huffman_coder | clean | 20 ns | R1 | every recipe but SD4 | slew (3 nets); one control (SD4) |
| closure-gcd_stephan | clean | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (8 nets) |
| closure-kentrane_tinyspectrum | clean | 20 ns | R4 | R3, R4, R5, R7, D4R1 | slew (3 nets); D4R4 reaches the 7 GiB memory cap |
| closure-mattvenn_spi_test | clean | 20 ns | SD4 | SD4, R3, R4, R5, R7, D4R4 | slew (3 nets) |
| closure-max00ker_traffic_light | clean | 20 ns | R1 | R1, R6 | slew (7 nets); fills 65.9% of the core, t+1..t+4 for the noise test |
| closure-tarik_attention_engine | clean | 20 ns | D4R4 | D4R4 | setup (-0.35 ns) and slew (16 nets); R4, R7 and R3 fix the slew but miss setup; fills 61.7% of the core, t+1..t+4 for the noise test |
| closure-aniruddharanade_vga_cbtest | clean | 20 ns | R4 | R4, R5, R7 | slew (23 nets); D4R4 reaches the 7 GiB memory cap |
| closure-axc1271_tinypong | clean | 20 ns | R1 | every recipe but SD4 and D4R1 | slew (9 nets) |
| closure-amonsuzuki_snn | clean | 20 ns | R4 | R4, R7 | slew (10 nets); fills 62.3% of the core, t+1..t+4 for the noise test |
| closure-mchen26_vga_crossyroad | clean | 40 ns | R4 | R4, R7 | slew (11 nets); fills 71.4% of the core, t+1..t+4 for the noise test |
| closure-emryscharcool_alu_4bit | clean | 20 ns | R1 | every recipe but SD4 | slew (6 nets); one control (SD4) |
| closure-tobiaspfaffeneder_dip_switch_game | clean | 1 ms | R4 | R3, R4, R7, D4R1, D4R4 | slew (3 nets); its info.yaml asks for 1 kHz |
| closure-stephen3011g_cache_controller | clean | 20 ns | SD4 | SD4, R3, R4, R5, R7, D4R1, D4R4 | slew (8 nets) |
| closure-chrishtet_lif | clean | 20 ns | R1 | every recipe but SD4 | slew (5 nets); one control (SD4) |
| closure-maxzgit_four_bit_cpu | clean | 20 ns | R4 | R4, R5, R7 | slew (7 nets) |
| closure-dteal_awg | clean | 20 ns | R7 | R7, D4R4 | slew (13 nets); R4 leaves 6 |
| closure-tapeoutcutm_lif_neuron_accelerator | clean | 20 ns | R1 | every recipe but SD4 | slew (2 nets); one control (SD4) |
| closure-cl123abc_stochastic_addmultiply | clean | 20 ns | SD4 | SD4, R3, R4, R7, D4R1, D4R4 | slew (7 nets) |
| closure-kercrafter_morse_w_serial | clean | 20 ns | R4 | R4, R7, D4R4 | slew (10 nets) |
| closure-pantelis300_nco | clean | 20 ns | D4R4 | D4R4 | setup (-0.25 ns) and slew (5 nets); every AREA 0 recipe fixes the slew but misses setup; D4R1 reaches the 7 GiB memory cap |
| closure-rebeccargb_arrow_board | clean | 20 ns | SD4 | SD4, R3, R4, R5, R7, D4R1, D4R4 | slew (3 nets) |
| closure-yorimichi_kittscanner | clean | 20 ns | R4 | R3, R4, R5, R7 | slew (8 nets) |
| closure-outrageousad608_richad | clean | 20 ns | SD4 | SD4, R4, R5, R7, D4R4 | slew (6 nets) |
| closure-amarjay_mini_cpu | clean | 20 ns | R6 | R6, R3, R4, R5, R7, D4R1, D4R4 | slew (2 nets); R1 (R6 plus diodes) fails |
| closure-sienahlee_tiny_nn | clean | 20 ns | R6 | R6, R3, R4, R5, R7, D4R1, D4R4 | slew (2 nets); R1 (R6 plus diodes) fails |

## Not added

| design | why |
|---|---|
| tt08 dpmunit, tt09 cellular_alchemist, tt09 lif1, tt09 lrc_stevej, tt09 senolgulgonul, ttsky25a marxkar_jtag, ttcad25a mattvenn_rgb_mixer, ttcad25a zedulo_spitest1, ttsky25b b2nch_DreiMann_top, ttsky25b classic_vga_clock | no clean control: every recipe passes, SD4 included |
| tt09 A_6_array_multiplier | noise: n-1 and n-2 pass |
| tt09 flyingfish800 | noise: n+2 and n-1 pass |
| ttcad25a MAC_Accelerator_OnSachinSharma | no failing recipe, and n+2 passes |
| ttcad25a atomNPU | every recipe and n-1..n+2 pass |
| ttsky25a murmann_group (andreamurillomtz/tt09-decimation_filter) | a copy of tt09's (closure-bmurmann_decimation_filter) but for its copyright comment; `dup_check.py` now ignores comments |
| tt09 uart_mvm_sys (SkillSurf/tt09-matmul-system) | a copy of closure-uart_mvm (all 7 RTL files) |
| ttsky25b strasti (StrasTi/8-Bit-ALU) | a copy of closure-strasti (all 12 RTL files), whose design came from another repo (Arshiasana/arsc12) |
| ttsky25a myprocessor | the R1, R4 and D4R1 netlists all fail the gate-level screen the same way (3,991 output bit-cycles X where the reference is 0 or 1) |
| ttcad25a monishvr_fifo | its reset is active while `rst_n` is high, so after the harness's reset the FIFO stays in reset and its 4 data outputs (`uo_out[5:2]`) are X in every cycle (16.7% of the output bit-cycles); `uo_out` cannot be checked at gate level |
| ttsky25b chrimenz_tinyturing | the R4 netlist fails the gate-level screen (about 2,900 mismatches); the RTL leaves about 28,000 output bit-cycles X (29%) |
| ttsky25b flappy_vga_cutout1 | the R4 netlist fails the gate-level screen (245 mismatches); the RTL leaves 12,784 output bit-cycles X (13%) |
| ttsky25b bmellor_lightsout | the R4 netlist passed the gate-level screen (3 seeds), but in validation the oracle's netlist failed the grader's gate-level check with the task's hidden seed (2,661 mismatches from cycle 1339; with 11 screen seeds, 1 fails). The grader's miter changes the inputs on the falling clock edge, the edge on which this RTL samples its buttons, so RTL and gate-level simulation can sample different values; a button acts only on a rare shift-register pattern (0x7FFF), so it shows only on some input sequences |
| tt09 tommythorn_workshop | the SD4, R4 and D4R1 netlists all fail the gate-level screen the same way (3,991 output bit-cycles X where the reference is 0 or 1) |
| ttsky25a markgarnold_pdp8 | no clean control: SD4 passes, and every other recipe passes or stops at the 7 GiB memory cap |
| tt09 rejunity_e2m0_x_i8_matmul | its RTL instantiates `sky130_fd_sc_hd__dlygate4sd3_1` cells, so the grader's RTL reference simulation cannot elaborate it |
| ttsky25a kishorenetheti_tt16_mips | the R7, D4R1 and D4R4 netlists all fail the gate-level screen the same way (X on `uo_out` from cycle 14, where the reference has 0x36) |

## Files

| file | what |
|---|---|
| `draw.json`, `set.txt` | the draw: design, TT failure flags, cells, tiles, part; and the prep arguments |
| `prep.log` | `prep_tt_projects.py`'s output |
| `stageA_plan_g.json`, `stageA_plan_c.json` | stage A's plans (large, clean) |
| `cls6A.sh`, `cls6A_c.sh`, `cls6B_loop.sh`, `cls6C_loop.sh`, `cls6C_loop2.sh`, `swapC6.sh`, `cls6B2_split.sh`, `cls6B3_run.sh`, `cls6B2_pin.sh`, `r6_more.sh`, `r6_c3.sh`, `overflow60.sh` | the drivers |
| `cls6B_loop.log`, `cls6C_loop.log` | the stage-B and stage-C loops' logs: one line per pass (designs read and added), ending `CLS6B_DONE` / `CLS6C_DONE` |
| `cls6_snapshot.sh` | copies the flow records and plans here before each commit |
| `stage*_flows.jsonl`, `stage*_plan.json` | the flow records and plans of stages A, B and C |

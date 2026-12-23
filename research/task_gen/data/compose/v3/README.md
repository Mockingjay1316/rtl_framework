# Composite rounds from v23 on: a wider component pool (`pool_v3.txt`)

Every composite round up to v22 drew from `../v2/pool_v2.txt`: 70 components from the first scan of 300 TT projects
(`../cands.txt`, 87 candidates). By v22 that pool gave only 24 new pairs under 40,000 µm², and the same blocks kept
coming back. Rounds 3-7 of closure classification prepared 1,071 more TT designs (`tt_prep_r3` .. `tt_prep_r7`), so
the pool is widened with those that meet the first pool's rules.

**Candidates (`comp3_cands.txt`, 503).** Prepared designs with 150-1,300 cells (TT's metrics), a `test/Makefile` and
`test/test.py`, a test that is not TT's template test (which asserts `uo_out == 50`), and a `LICENSE` file.

**Checks (`comp3_checks.jsonl`, one line per candidate).** `comp3_one.sh` copies each candidate and, in the test
image (`eda-test/sky130-librelane-tb:3.0.17`):
- runs its own cocotb test at RTL with `compose/check_component.sh` (cocotb 2.0.1 when its Makefile names
  `COCOTB_TEST_MODULES`, 1.9.2 otherwise, as `pilot.py` does), which also records the TT pins it uses;
- reads its RTL with yosys (`proc; flatten; opt_clean`) and counts latches and the signals that clock flip-flops
  with `compose/comp_static.py`.

A candidate joins the pool when its test passes (n/n, n > 0), it has no latches, it has flip-flops and every one is
clocked from `clk`, and its macro is not in `pool_v2.txt` already (on another shuttle). Of 502 checked (one test
was still running when the pool was cut): 110 fail or cannot run their test, 71 have no flip-flops, 26 clock
flip-flops from other signals, 4 do not elaborate, 2 have latches and 28 are already in the pool; **261 join**
(253 distinct macros). `pool_v3.txt` is `pool_v2.txt` plus those 261 (331 components; `pairs.py` keeps 322 of
them, after the exclusions below and the ones missing from TT's area table).

**v23 (320 pairs, `pairs_v23.tsv`).** Seed 20270110, offset 43, `--dedup-by macro`, every earlier draw in
`--exclude-pairs`, and the v4 exclusions:

```
X="--exclude-comps customalu,mcs4_cpu,seven_segment_games,jjy_spi_watchdog,preethi8a_adaptive_lfsr_prng,approximate_mac,gmejiamtz,arminkardovic_montenegro_securekey,harshilkundety_ro_trng"
E="../pairs_v0.tsv ../v1/pairs_v1.tsv ../v2/pairs_smoke.tsv ../v2/pairs_v2.tsv ... ../v2/pairs_v22.tsv"
python3 ../../../compose/pairs.py --pool pool_v3.txt --seed 20270110 --offset 43 --exclude-pairs $E $X \
  --dedup-by macro --out pairs_v23.tsv
```

210 of the 320 pairs have two new components, 102 one and 8 none. The pairs are split into 16 chunks of 20
(`pairs_v23_01.tsv` .. `pairs_v23_16.tsv`), run by lane workers (`lane_v23.sh <cpus> [<pipeline to wait for>]`),
each taking the next chunk from a queue and running `local_compose.sh` on its 4 CPUs: lanes 4-7, 8-11 and 12-15 from
22:07 on 2026-12-21, and 0-3 and 16-19 once v21b and v22b are done there. A sixth lane on floating cores 0-19 joined
at 23:02, as the load stayed near 19 on 20 cores, and a seventh, also floating, at 02:07 on 2026-12-22 (load about 13).

**Five components `compose.py` rejects.** The checks above did not read the config, and five of the new
components set RTL-affecting config keys, which `compose.py` refuses (`RTL_KEYS`): tt09 and ttsky25a
rebeccargb_tt09ball_gdsart (`MACROS`, `VERILOG_DEFINES`), ttsky26c obookstay_puf, ttsky26d
maxeland07_tiny_tiny_tapeout_macro_edition_1x1 and ttsky26d sr_ga1_srb2149 (`MACROS`). Their v23 pairs fail stage 1
with that reason; later draws leave them out with `--exclude-comps`. `compose/dedup.py` now skips the stage-1 records
of such pairs (they have no instance name).

**pool_v4 and v24.** After v23's stage 1, a new component whose own test failed in every composite it was in (30), and
the six components `compose.py` rejects (the five with RTL-affecting config keys and ttsky26c joram200, which has no
`test/tb.v`), are dropped (`pool_v4_dropped.txt`), as the first pool kept only components that had passed stage 1 at
least once. `pool_v4.txt` has the other 295 (221 new ones passed at least once; 4 were in no composed pair and stay).
v24 draws 277 pairs from it (seed 20270111, offset 44, the same exclusions plus `pairs_v23.tsv`; 174 with two new
blocks, 100 with one), in 14 chunks (`pairs_v24_01.tsv` .. `pairs_v24_14.tsv`, the last with 17). `lane.sh v24
<cpus> <pid>` waits for the v23 lane on the same CPUs to exit, then works through v24's queue; one follows each of
v23's seven lanes. The v23 command above, rerun, reproduces `pairs_v23.tsv` byte for byte. At 03:45 on 2026-12-22,
four of those seven v24 lanes, still waiting, were stopped: validation had become the bottleneck (a v23 task's
trials take about 10-13 minutes each, so about 8 tasks validate per hour against about 25 generated), so v24 runs
on three lanes (4-7, 8-11 and one floating) and validation may run five batches at once (the validation queue is a
scratch helper, not part of the records). At 05:27, with validation caught up (three batches left, load about 15), two more
v24 lanes started (12-15 and 16-19), five in all. At 05:48 (load about 12), two more (0-3 and one floating), seven in all.

## Results

Per chunk: pairs drawn; pairs `compose.py` builds; pairs whose three RTL test suites pass in the composite (only those
run flows); pairs `select.py` reads; valid with an R4 oracle; R7 rescues; tasks validated. A block's own test can fail
inside the composite even when it passes on its own (the composite renames modules and wraps the pins): testbenches
that read internal signals by name, a top module other than `tb`, tests that need cell models, and name clashes.

| chunk | pairs | composed | RTL tests pass | reached stage 2 | valid (R4) | R7 rescues | tasks |
|---|---|---|---|---|---|---|---|
| v23_01 | 20 | 18 | 16 | 16 | 13 | 0 | 13, all validate |
| v23_02 | 20 | 20 | 15 | 15 | 10 | 0 | 10, all validate |
| v23_03 | 20 | 18 | 13 | 13 | 11 | 0 | 11, all validate |
| v23_04 | 20 | 20 | 19 | 19 | 13 | 0 | 13, all validate |
| v23_05 | 20 | 19 | 15 | 15 | 8 | 1 (librelane3_test + audris123_4_bit_binary_counter) | 9, all validate |
| v23_06 | 20 | 20 | 18 | 18 | 13 | 0 | 13, all validate |
| v23_07 | 20 | 17 | 15 | 15 | 13 | 0 | 13, all validate |
| v23_08 | 20 | 18 | 14 | 14 | 13 | 0 | 13, all validate |
| v23_09 | 20 | 17 | 16 | 16 | 11 | 0 | 11, all validate |
| v23_10 | 20 | 20 | 14 | 14 | 11 | 0 | 11, all validate |
| v23_11 | 20 | 17 | 16 | 16 | 11 | 0 | 11, all validate |
| v23_12 | 20 | 19 | 12 | 12 | 7 | 0 | 7, all validate |
| v23_13 | 20 | 20 | 17 | 17 | 12 | 1 (monishvr_fifo + factory_test) | 13, all validate |
| v23_14 | 20 | 19 | 15 | 15 | 7 | 0 | 7, all validate |
| v23_15 | 20 | 19 | 17 | 17 | 12 | 1 (factory_test + lfsr_stevej) | 13, all validate |
| v23_16 | 20 | 20 | 13 | 13 | 7 | 1 (rte_sine_synth + tmkong_rgb_mixer) | 8, all validate |
| **v23** | 320 | 301 | 245 | 245 | 172 | 4 | 176, all validate |
| v24_01 | 20 | 19 | 19 | 19 | 14 | 1 (rte_sine_synth + nomuwill) | 15, all validate (the 14 after the restart, see below) |
| v24_02 | 20 | 20 | 20 | 20 | 11 | 1 (spacelizard_apu + factory_test) | 12, all validate |
| v24_03 | 20 | 19 | 19 | 19 | 12 | 1 (endecoder_workfefra + morse_converter) | 13, all validate |
| v24_04 | 20 | 20 | 20 | 20 | 15 | 1 (factory_test + aialaqili_updown_counter) | 16, all validate |
| v24_05 | 20 | 20 | 20 | 20 | 17 | 0 | 17, all validate |
| v24_06 | 20 | 20 | 20 | 20 | 17 | 0 | 17, all validate |
| v24_07 | 20 | 19 | 19 | 19 | 15 | 0 | 15, all validate |
| v24_08 | 20 | 18 | 18 | 18 | 9 | 1 (db_pwm + librelane3_test) | 10, all validate |
| v24_09 | 20 | 20 | 20 | 20 | 14 | 0 | 14, all validate |
| v24_10 | 20 | 17 | 17 | 17 | 7 | 0 (1 tried: librelane3_test + obstacle_avoid meets timing with R7, but obstacle_avoid's own test fails at gate level) | 7, all validate |
| v24_11 | 20 | 20 | 20 | 20 | 14 | 0 | 14, all validate |
| v24_12 | 20 | 20 | 20 | 20 | 12 | 0 | 12, all validate |
| v24_13 | 20 | 20 | 20 | 20 | 15 | 1 (fsm_haz + rte_sine_synth) | 16, all validate |
| v24_14 | 17 | 17 | 17 | 17 | 6 | 0 | 6, all validate |
| **v24 (added)** | 277 | 269 | 269 | 269 | 178 | 6 | 184, all validate |

**v24 stopped (2026-12-22).** At about 07:26 the machine's root disk filled: LibreLane run folders from every round
(1.35 TB in the session scratch) had never been deleted after their results were recorded here. Flows and
validations running then failed with "No space left on device", and task generation stopped there, as the dataset
(1,096 tasks) was large enough. What is kept from v24 is what finished before the disk filled: v24_02 and v24_03, and
the R7 rescues of v24_01, v24_02 and v24_03, 26 tasks in all. Their validations ended by 07:34; none of their trial
logs has a disk error, and each control trial in that last stretch failed on hold or setup violations in the
reference STA, not on a write. v24_01's records are here because its stage 1 and 2 ended at 06:12, before the disk
filled, and they back its rescue. Not added, with their generated task folders removed:

| chunk | state when the disk filled | then | after the restart (below) |
|---|---|---|---|
| v24_01 | stage 2 done; 14 pairs with an R4 oracle generated as tasks, validation cut off | not added | generated again from its records |
| v24_05 | stage 2 ended about 07:30, inside the window; 17 generated, validation cut off | not added | run again from the start |
| v24_04, v24_06 .. v24_11 | in stage 1 or 2, flows failing on the full disk | discarded | run again from the start |
| v24_12 .. v24_14 | not started | — | run |

The run folders were deleted afterwards (about 1.24 TB).

**v24 resumed (2026-12-22, 12:29).** After the cleanup, the unfinished part of v24 runs again. v24_01's stage 1 and 2
records are unchanged (they ended at 06:12), so its 14 tasks are generated again from `select_v24_01_dedup.tsv`
(added here); all 14 validate (13:08). v24_04 .. v24_14 run again from the start in fresh pilot folders (the partial
ones from before are not used), on five lanes at 12:29 and seven from 13:08 (`lane.sh`, which now takes no new chunk
while the root disk has under 400 GB free). `post_chunk.sh <chunk>` waits for a chunk's pipeline, then runs
`select.py`, `dedup.py` and `r7_cands.py`, generates the tasks, runs R7 on the candidates and generates the rescues,
one chunk at a time; validation and these records are done as before. Each chunk's run folders are deleted once its
tasks are committed.

**v24 done (18:42).** The last flows ended at 18:02 (v24_13) and the last validations at 18:42. Of v24's 277 pairs, 269
compose and pass their blocks' RTL tests in the composite, 178 have an R4 oracle, and R7 rescues 6 of the 7 hold-only
pairs (the miss, in v24_10, meets timing with R7 but one block's own test fails at gate level): 184 tasks, all
validate. Task generation ends here, at 1,254 tasks.

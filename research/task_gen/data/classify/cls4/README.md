# Classification round 4 (cls4)

The next batch from the same pool as round 3 (`../cls3/`), classified the same way.

**Draw (`draw.json`, `set.txt`).** Round 3's candidate list rebuilt with its own filter (TT table
`research/task_supply/data/tt_sky130_projects_full.csv`: Verilog or SystemVerilog, 9-corner metrics, repo reachable,
a license in the table, not prepared before round 3, at most 8,000 cells, dirty by TT's own metrics) gives the same
701 designs and, shuffled with `random.Random(20261220)`, the same first 240 as round 3's `draw.json`. Round 4 takes
the rest of that order (461 designs), drops the 84 whose repo (the table's `repo` column) was prepared already or
appeared earlier in the order (round 3 found such duplicates only at stage C, `../cls3/skip.txt`), and keeps the
first 240 of the 377 left.

**Prep (`prep.log`).** `research/task_supply/prep_tt_projects.py` into `tt_prep_r4`: all 240 prepared. Their git
remotes match none of the 535 repos prepared before and none repeats within the round, so `skip.txt` is empty. The
work copies leave out committed virtualenvs (`.venv*`, one repo's has dangling links) besides what round 3 left out.

**Stage A (`stageA_plan_l.json`, `stageA_plan_m.json`, `cls4A.sh`).** The default flow at each design's TT clock,
30-minute cap, all local: 160 designs on two slots floating over all CPUs (`cls4l`) and 80, every third by cell
count, on CPUs 4-7 (`cls4m`). Stages B and C (`cls4B_loop.sh`, `cls4C_loop.sh`) follow as in round 3, each on one
floating slot, with overflow directories as composite chunks free their slots.

**Overflow.** Once composite chunk v11c freed CPUs 16-19, half of `cls4l`'s unstarted designs (78) moved to `cls4l2`
there (`overflow.sh`; `stageA_plan_l.json` is `cls4l`'s plan before the move, `stageA_plan_l2.json` the moved part),
and the stage-B loop was restarted to read it. When stage B's queue backed up, half of its unstarted designs (22)
moved to `cls4B2` on a second floating slot. Later overflows, each taking designs none of whose flows had started:
`cls4m2` (half of `cls4m`'s, two floating slots, once `cls4l` was done), `cls4B3` (CPUs 8-11, after composite chunk
v13a), `cls4B4` (the 70 designs that stage A's later flows added to stage B, moved there at once, two floating
slots), `cls4B5` (half of `cls4B4`'s, CPUs 4-7, after `cls4m`), `cls4B6` (CPUs 16-19, after `cls4l2`), `cls4B7` (half
of `cls4B`'s, two floating slots) and `cls4B8` (half of `cls4B5`'s, one floating slot). `cfeed.sh` adds the stage-B
designs that gain a passing recipe to stage C while stage C's loop is busy and runs them in `cls4C2` on one more
floating slot; `cls4C3` took half of `cls4C2`'s unstarted designs on CPUs 4-7, and `cls4C4` one of its last two on a
floating slot. `round2.py` reads a stage-B or stage-C dir's twins `<dir>2`, `<dir>3`, ... with it (the stage-A dirs
are named on its command line, as in `cls4B_loop.sh`), so no design runs twice. `stageA_flows.jsonl` concatenates
`cls4l`, `cls4l2`, `cls4m` and `cls4m2` (`stageA_plan_m2.json` is the part moved to `cls4m2`; until commit 49118cc6
it left out `cls4m2`'s 24 flows, none of them a task's design); the
`stage*_flows.jsonl` files are snapshots, refreshed with each commit that adds tasks.

Round 4 is done: 148 designs ran stage B, the 64 with a passing recipe ran stage C, and every one of those is a task
(50) or a not-added row below (14).

**Checks before a task is made**, as in round 3: the repo has not given a task already and no task has the
same RTL (`classify/dup_check.py`, from axi4lite_top on: a copy in another repo differs at most in `tt_um_*` names), the density perturbations
change the placement (`noise_check.py`; where some do not, more perturbations above the raised target, kept in
`../noise_eff/`), the oracle netlist passes the grader's gate-level check (`gl_screen.py`), and the oracle flow's
peak memory is far from the 8 GB cap. Where the reference simulation leaves 10% or more of the output bit-cycles
X, the RTL is read to see which outputs: an undriven `uio_out` is harmless, but a design whose `uo_out` stays X
cannot be checked at gate level and is not added.

## Tasks (`adapter/build_batch8.sh`)

| task | clock | oracle | passing recipes | default flow fails on |
|---|---|---|---|---|
| closure-koushikcsn_riscv | 20 ns | D4R1 | D4R1, D4R4 | setup on an input-to-output path (-0.79 ns) and slew (11 nets) |
| closure-i2c | 20 ns | R4 | R4, R7, D4R1, D4R4 | slew (13 nets); n-2, n-1 vacuous (60%), n+1..n+4 fail |
| closure-digital_clock_example | 20 ns | R1 | every repair recipe but R5 | slew (6 nets) |
| closure-nlanderso_morse_code | 20 ns | R4 | R3, R4, R7, D4R4 | slew (2 nets) |
| closure-fp_id | 20 ns | R4 | R3, R4, R5, R7 | slew (10 nets) |
| closure-puf | 20 ns | R4 | R4, R7, D4R4 | slew (9 nets) |
| closure-quick_cpu | 20 ns | R1 | R1, R4, R6, R7, D4R4 | slew (6 nets) |
| closure-drum_goekce | 20 ns | D4R4 | D4R4 | slew (15 nets); fixing it costs setup on AREA 0 synthesis |
| closure-save_buffer_hash_table | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (6 nets) |
| closure-bnn | 20 ns | R1 | R1, R4, R5, R6, R7, D4R4 | slew (10 nets) |
| closure-jacob_kebaso_4bit_cpu | 20 ns | SD4 | all but R1, R6 | slew (4 nets); an easy one |
| closure-four_bit_nn_accel | 20 ns | R1 | R1, R3, R4, R6, R7, D4R4 | slew (4 nets); R5 runs out of memory |
| closure-bit_serial_cpu_top | 20 ns | D4R1 | D4R1, D4R4, R5 | slew (17 nets) |
| closure-dma | 20 ns | R1 | R1, R3, R4, R5, R6, R7, D4R4 | slew (2 nets, driven by logic) |
| closure-shiho_space_invaders | 20 ns | R4 | R4, R7, D4R1, D4R4 | slew (17 nets); n-2..n+2 vacuous (65%), t+1..t+4 fail |
| closure-galois_lfsr16 | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (13 nets) |
| closure-dinukuk_myvga_glider | 20 ns | SD4 | SD4, R7, D4R1, D4R4 | slew (3 nets); leaving out 1x buffers costs setup |
| closure-isa084_uart_servo | 20 ns | D4R4 | D4R4 | slew (14 nets); the AREA 0 repair recipes run out of memory |
| closure-prog_clk_router | 20 ns | R4 | R4, R5, R7, D4R1, D4R4 | slew (8 nets) |
| closure-janane2802_mac_unit | 20 ns | SD4 | all but R4 | slew (4 nets); an easy one |
| closure-nightplumeaki_tinypipcore | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (6 nets) |
| closure-ojas_sharma_imperial_ttcpu | 20 ns | R4 | R3, R4, R7, D4R4 | slew (6 nets) |
| closure-fabianpg3_comb_filter | 20 ns | R4 | R4, R5, R7, D4R4 | slew (9 nets) |
| closure-rowantylerr_rc_tdc | 20 ns | R4 | R4, R5, R7, D4R1, D4R4 | slew (19 nets) |
| closure-project_fpu | 40 ns | R1 | R1, R3, R4, R6, R7, D4R4 | slew (5 nets) |
| closure-erika24 | 20 ns | D4R4 | D4R4 | slew (26 nets); fixing it costs setup on AREA 0 synthesis |
| closure-reyhaha999_skykey | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (18 nets) |
| closure-lstm_wakeword | 20 ns | SD4 | all but R1, R6 | slew (10 nets); an easy one |
| closure-hdc_classifier | 20 ns | SD4 | all but R1, D4R1 | slew (6 nets); an easy one |
| closure-manasvibhat_bloom_filter | 20 ns | R7 | R7, D4R4 | slew (31 nets) |
| closure-joram200 | 20 ns | R4 | R4 | slew (11 nets); fills 78% of the core, so DELAY 4 synthesis does not fit; t+1..t+4 for the noise test |
| closure-aesa_brain | 20 ns | R4 | R4, R7, D4R4 | slew (22 nets) |
| closure-hazem_marar_apu | 20 ns | SD4 | all but R1 | slew (6 nets); an easy one; ttsky26a's tt_um_top, named after its repo |
| closure-usu_axis_mvmul | 20 ns | D4R4 | D4R4 | slew (15 nets); fixing it costs setup on AREA 0 synthesis |
| closure-duarte_diamantino_lifi_tx | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (3 nets) |
| closure-zenith_tx26 | 20 ns | R4 | R4, R5, R7, D4R1, D4R4 | slew (16 nets) |
| closure-ew_iqmag | 20 ns | R4 | R3, R4, R7, D4R4 | slew (21 nets) |
| closure-nay0805_detector_de_patrones_generados_aleatoreamente | 20 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (1 net) |
| closure-auth_dmac | 15.15 ns | R4 | R3, R4, R5, R7, D4R1, D4R4 | slew (4 nets) |
| closure-fc_pong_ai | 20 ns | R6 | R4, R6, R7, D4R4 | slew (31 nets); fills 62% of the core, t+1..t+4 for the noise test |
| closure-urish_rings | 20 ns | SD4 | SD4, D4R1, D4R4 | setup on a register-to-output path (-0.03 ns) |
| closure-spiralbl0ck_rot13_encoder | 20 ns | R4 | R3, R4, R5, R7, D4R4 | slew (6 nets) |
| closure-alu_secuencial | 20 ns | R4 | R4, R7, D4R4 | slew (9 nets); fills 63% of the core, t+1..t+4 for the noise test |
| closure-cesarjhf_calcuchiquita | 20 ns | R1 | all but SD4 | slew (2 nets); an easy one |
| closure-osrodas007_3shield_dycde_v1 | 20 ns | R1 | all but SD4 | slew (3 nets); an easy one |
| closure-sahil_qspi_sram | 20 ns | R4 | R4, R5, R7, D4R4 | slew (3 nets) |
| closure-trewlyvuive_4bitcomp | 50 ns | R4 | R4, D4R4 | slew (2 nets) |
| closure-justice_lif | 20 ns | D4R4 | D4R4 | slew (16 nets); fills 61% of the core, t+1..t+4 for the noise test |
| closure-sidisnotacoder_approx_mult | 20 ns | D4R1 | D4R1, D4R4 | slew (24 nets) |
| closure-nityashah1811_cnn_accel | 25 ns | R4 | R4, R7 | slew (46 nets) and capacitance (1 pin) |

## Not added

| design | why |
|---|---|
| tt09 tt_um_project (a LIF neuron) | its clock divider has no reset, so every `uo_out` bit is X in simulation after reset; the gate-level check would compare only the constant `uio_out` and `uio_oe` |
| ttcad25a wokwi_422960078645704705 | SD4 passes and only R5 fails; the SD4 netlist fails the gate-level screen (X from cycle 9) |
| roy1707018, traffic_ctrl, led_matrix_driver, namramazhar_popcnt_shiftreg, pmendoza_ieee_tinyscan, pulse_stretcher, happy_birthday, ALU_Porca, synapticrw_lif_neuron | no clean control: every recipe passes, SD4 included |
| bovi_cable_tester, stopwatchtop | noise: a density perturbation passes |
| ttsky26a axi4lite_top (cccir/ttsky-CCCIR_AXI_Lite) | a copy: its RTL is closure-sriaxi4lite_top's (round 3, another repo) file for file, with the same config and the same 4 slew violations (`dup_check.py`) |

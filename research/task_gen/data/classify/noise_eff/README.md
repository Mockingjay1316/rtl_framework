# Density perturbations that change the placement (noise_eff)

The classification calls a failing design "tool-limited" only if four density perturbations of its starting config
(n-2, n-1, n+1, n+2: `PL_TARGET_DENSITY_PCT` moved by that many points) fail as well, so the failure is not layout
noise that any small change fixes. That test is vacuous where the design fills more of the core than the
perturbed density: global placement then raises the target to fit (OpenROAD `GPL-0302`, "Target density ... is
too low for the available free area"; `GPL-0023` reports the density it used) and places exactly as it would at
that raised target. A perturbation that lands at or below the design's utilization, or on the target the starting
config itself was raised to, repeats the starting config's placement (tc503_countdown_timer's default and n+1 runs
give identical values).

`research/task_gen/classify/noise_check.py` reads each noise run's global-placement log and reports which runs
changed the placement: those whose target (GPL-0023) differs from the one the starting config used, max(configured,
raised). Until 2026-12-20 it counted every run without GPL-0302 as effective, which misses a perturbation that asks
for exactly the raised target; the audit below found those by hand (`noiseX2_*`), and rerunning the fixed script
over every closure task's design gives the same counts. Run over every closure task's design (rounds 1-3, December 2026), it found 15 committed tasks
with fewer than four perturbations that changed the placement. Each then ran more perturbations above the clamp
(`pipe_search.py` recipes n+3, n+4, n+5, or t+1..t+4: K points above the target global placement used, from the
plan's `gpl_target_pct`), until it had at least four that change the placement. **Every one of them fails**, so no
task's verdict changes; each task's README now says which perturbations were clamped and what the extra ones left.

| file | designs | runs |
|---|---|---|
| `clampR1_*` | stochastic_integrator_tt9_CL123abc (63%), tiny_hardware_authentication_engine (72%), flex_mac (62%), vga_clock (61%): first classification | t+1..t+4 |
| `clampC_*` | akim_tinydma (65%), digit_serial_divider (66%), lmdp0411_motor_ctrl (75%), rvce_uart_crc_cmd (65%): round 2; chidam_secengine (80%), demoscenettsky (67%): round 3, before their tasks were made | t+1..t+4 |
| `noiseX_*` | simonsays, tc503_countdown_timer, top_axis_uart, bch_code_15_7_2, rongbin99_happyredmapleleaf_audio_chip, arminkardovic_montenegro_securekey, haydenevans_top | n+3, n+4 |
| `clampC2_*` | present (75%): round 3, before its task was made | t+1..t+4 |
| `clampC3_*` | samyak_krish_morse_codec (63%): round 3, before its task was made | t+1..t+4 |
| `clampC4_*` | trinity_nano (47%; configured 45%, so n+2 asks for exactly the raised target): round 3, before its task was made | t+1..t+4 |
| `clampC5_*` | colbywonn_poly_synth (61%; configured 60%, so only n+2 changes the placement): round 3, before its task was made | t+2..t+4 (63-65%) |
| `clampC6_*` | priyaasuti_sea (67%): round 3, before its task was made | t+1..t+4 |
| `clampC7_*` | shiho_space_invaders (64.7%; configured 60%, raised to 65%): round 4, before its task was made | t+1..t+4 (66-69%) |
| `clampC8_*` | joram200 (78.2%; configured 60%, raised to 79%): round 4, before its task was made | t+1..t+4 (80-83%) |
| `clampC9_*` | fc_pong_ai (62.1%; configured 60%, raised to 63%): round 4, before its task was made | t+1..t+4 (64-67%) |
| `clampC10_*` | algofoogle_vga (ttcad25a, 61%; configured 60%, so only n+2 changes the placement): round 5, before its task was made | t+2..t+4 (63-65%) |
| `clampC11_*` | alu_secuencial (63.4%; configured 60%, raised to 64%): round 4, before its task was made | t+1..t+4 (65-68%) |
| `clampC12_*` | mng2_2ncos (ttsky26a, 68.2%; configured 60%, raised to 69%): round 5, before its task was made | t+1..t+4 (70-73%) |
| `clampC13_*` | justice_lif (61.0%; configured 60%, raised to 62%): round 4, before its task was made | t+1..t+4 (63-66%) |
| `clampC14_*` | katomata (64.6%; configured 60%, raised to 65%): round 5, before its task was made | t+1..t+4 (66-69%) |
| `clampC15_*` | costinemanuelv_gps_daily_trigger (70.1%; configured 60%, raised to 71%): round 5, before its task was made | t+1..t+4 (72-75%) |
| `clampC16_*` | gina_env_monitor (70.9%; configured 60%, raised to 71%): round 5, before its task was made | t+1..t+4 (72-75%) |
| `clampC17_*` | SollysLe_mac_8bits (70.3%; configured 60%, raised to 71%): round 5, before its task was made | t+1..t+4 (72-75%) |
| `clampC18_*` | snn_afib_detector (62.4%; configured 60%, raised to 63%): round 5, before its task was made | t+1..t+4 (64-67%) |
| `clampC19_*` | pump_out (63.3%; configured 60%, raised to 64%): round 5, before its task was made | t+1..t+4 (65-68%) |
| `clampC20_*` | nomuwill (62.6%; configured 60%, raised to 63%): round 6, before its task was made | t+1..t+4 (64-67%) |
| `clampC21_*` | jonathan_thing_vga (68.6%; configured 65%, raised to 69%): round 6, before its task was made | t+1..t+4 (70-73%) |
| `clampC22_*` | sparkypaz_viterbi (59.5%; configured 60%, so n-1 and n-2 are raised to 60% and only n+1 and n+2 change the placement): round 5, before its task was made | t+3, t+4 (63-64%) |
| `clampC23_*` | Max00Ker_Traffic_Light (65.9%; configured 60%, raised to 66%): round 6, before its task was made | t+1..t+4 (67-70%) |
| `clampC24_*` | attention_top (61.7%; configured 60%, raised to 62%): round 6, before its task was made | t+1..t+4 (63-66%) |
| `clampC25_*` | snn (ttsky25a, 62.3%; configured 60%, raised to 63%): round 6, before its task was made | t+1..t+4 (64-67%) |
| `clampC26_*` | 10_vga_crossyroad (71.4%; configured 66%, raised to 72%): round 6, before its task was made | t+1..t+4 (73-76%) |
| `noise4a_*` | I2C (tt09; 59.5% against a configured 60%, so n-2 and n-1 are raised to 60%): round 4, before its task was made | n+3, n+4 |
| `noiseX2_*` | tc503_countdown_timer, rongbin99_happyredmapleleaf_audio_chip, arminkardovic_montenegro_securekey (their starting config is itself clamped to 61%, so n+1 repeats it) | n+5 |

(percentages: the target global placement raised the density to.) Each `*_flows.jsonl` line is one flow's signoff
metrics (`pipe_search.py collect`), as in `../cls2/`. From round 3 on, `noise_check.py` runs on each candidate
before its task is made.

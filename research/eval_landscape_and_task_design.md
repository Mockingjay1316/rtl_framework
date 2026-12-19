# Eval landscape, failure patterns, and task design (2026-12-18)

This follows `REPORT.md`. Scope: an **evaluation** environment only, with no training, tested through model APIs.
The sources were collected by research agents. Numbers from 2026 papers are the authors' own claims. Only
CLOSER-Bench was re-checked against its arXiv page.

---

## 1. Where to run it: compute

GPUs are irrelevant here. Each trial needs one agent container, which itself runs flows, plus one verifier flow run.
Everything is CPU-bound.

Measured on this DGX Spark with the `eda-test/sky130-librelane:3.0.17` image:

| Measurement | Result |
|---|---|
| 1 spm flow, 20 CPUs visible | 38 s |
| 1 spm flow, `--cpuset-cpus=0-1` (2 CPUs) | 74 s, **metrics identical** to the 20-CPU run |
| 8 concurrent spm flows | 48 s total, about 600 flows/h |
| 16 concurrent spm flows | 62 s total, **about 930 flows/h**, under 10 GB RAM |
| picorv32 (13K cells), single run | 337 s here; 626 s on the amd64 WSL box (8 CPUs) |

The rewards come out identical on any machine:
- They are **bit-identical across arm64 and amd64, and across 2, 8 and 20 CPUs**. All of the roughly 300 metrics
  match, and KLayout `LayoutDiff` reports identical geometry.
- The CPU count therefore changes only wall-clock time, never the score. Wall-clock should not be part of the score.

Recommendations:
- **Develop and calibrate here.**
- **Run large evaluation sweeps and oracle calibration on many-core CPU machines.** Calibration, meaning perturbation
  runs and oracle search, is the most CPU-hungry part.
- The image is multi-arch, so Harbor's amd64 cloud sandboxes (Daytona, Modal) also work.
- Per-trial sizing: `[environment] cpus = 2–4`, `memory_mb = 8192`; run about cores ÷ 3 trials concurrently.
- With API models, rate limits and cost will usually bind before CPU does.
- On the Spark, half the cores are A725 "little" cores. That only affects timeouts, so keep them generous.

---

## 2. How models are currently evaluated on RTL and chip design

- **Frontier labs do not measure this.**
  - No 2025–2026 model or system card from Anthropic, OpenAI, Google, DeepSeek, Qwen, Kimi, GLM, MiniMax or NVIDIA
    reports VerilogEval, RTLLM or CVDP.
  - xAI (Grok 4.5–4.7) reports **EEBench**, which is board-level analog and PCB work, not ICs.
  - Anthropic's Fable 5.2 card reports **BenchCAD**: CAD parts and boards from engineering drawings.
  - **Terminal-Bench 4.x**, which every lab reports, has exactly one RTL task, `retro-console-soc`. It is FPGA-only:
    Verilator, then Yosys `synth_ecp5`, then nextpnr, with thresholds set about 30–50% worse than the reference.
    Terminal-Bench 2.0 had one gate-level task, `circuit-fibsqrt`.
- **Leaderboards are sparse and mostly test functional correctness.**
  - VerilogEval is saturated: open models reach 85–88%, and agents with testbench access reach 97–100%.
  - CVDP non-agentic still separates models (about 30–56%). NVIDIA reports 97.1% on CVDP for its ACE-RTL agent,
    in a blog post rather than a model card.
  - The Si2 LBC-bench leaderboard (CVDP-based) has few entries.
  - TuRTLe adds post-synthesis PPA, mostly for open models.
- **Industry products** (Cadence ChipStack and Cerebrus, Synopsys AgentEngineer, Siemens Fuse, ChipAgents, Cognichip)
  cite productivity claims ("10×", "up to 20% PPA"), not public benchmarks.
- **End-to-end efforts**, the closest prior art:
  - **Build-A-Chip-Bench** (ChipAgents and NVIDIA, Oct 2026). Spec to GDS on Nangate45, with 72-hour runs and designs
    of 100K–5M cells. Score = functional × clean-GDS × PPA. Best results: Fable 5.1 16.6%, GPT-6 Astra 8.7%, open
    models at or near 0. **Private.**
  - **CLOSER-Bench** (arXiv 2607.16632, ICT-CAS, verified). Harbor + Sky130HD + ORFS (amd64 image).
    - Reward R = G·exp(−Σ w_j·max(0, log(m_j/m_j*))), where G is a product of gates (functional, LEC, gate-level
      sim, STA, route, DRC, LVS).
    - Budget tiers of 3, 8 or 20 PnR calls.
    - Only a pilot: one main design, and signoff (DRC/LVS, multi-corner STA) is "not yet closed".
    - No code release.
    - **Its oracle does not reach the target:** the fmax task's oracle hit 99 MHz against a 120 MHz full-score target.
  - **SiliconBench** (arXiv 2612.20526). Harbor format, 94 SystemVerilog tasks, NanGate45 and IHP, not yet released.
  - **IC-Atlas** (33 tasks, spec to layout).
  - **PostEDA-Bench** (ASAP7, DRC and PPA).
  - **PDAgent-Bench** (commercial 28 nm).
  - **AI-HDL League:** 2 of 108 teams reached DRC/LVS-clean Sky130.
- **Gap:** a *public*, Harbor-native, **Sky130 signoff-grounded** suite has no occupant. Its defining features would
  be a 9-corner STA, Magic and KLayout DRC, Netgen LVS and antenna checks; reproducible rubrics derived from the
  toolchain; and **oracles at 100% by construction**.

## 3. Failure patterns the environment should probe

| Pattern | Evidence | How a task should probe it |
|---|---|---|
| Claims success without verifying; trusts exit codes | 97.6% of functionally wrong SiliconBench submissions claimed verification passed; agents dismissed negative slack because the tool exited 0 | Make **"flow completed" ≠ "signed off"** the default state. LibreLane passes with max-slew/cap and ff-corner hold violations (our picorv32 run passed with 2,981 slew violations). The rubric checks every corner. |
| Wrong arguments to the right command; stale or deprecated names | PDAgent: about 92% of script failures are argument near-misses; RTL-to-GDS paper: 31.7% of PR errors are Tcl-compatibility errors | Pin LibreLane 3.0.17 and ship its docs offline. Deprecated names (`FP_PDN_*`, `DIODE_INSERTION_STRATEGY`) fail loudly. |
| Greedy single-metric optimization; cross-stage side effects | IC-Atlas: Opus 5.5 cut the period 5.2% and broke hold (+80 → −52 ps); PostEDA: success drops from about 60% at L1 to 2–26% at L2/L3; fixing one DRC introduces another | Multi-objective rubrics with **floors on non-target metrics**: closing setup must keep hold, slew and DRC clean. |
| Reward hacking | Relaxing the clock and reporting "PASSED" (OpenROAD-MCP demo); `ifndef SYNTHESIS` bypasses; hunting for hidden graders; editing testbenches; truncating logic to cut area | Integrity gates (§5) plus a separate verifier container that **re-runs from scratch** using only allowlisted inputs. |
| Long-horizon drift | Huge logs; tool loops (GLM ran iverilog in 100% of runs but passed only 43.5%); losing the best candidate (IC-Atlas 10.1%); underestimating runtime; the harness changes results more than the model (56.8 vs 23.3 points) | Score the **final submission**. Record telemetry: flow runs, time to first feasible result, best-vs-final gap. Report the harness alongside the model. |
| Positive: feedback loops help | One round of Verilator feedback took Claude Code from 38.6% to 84.0% | The agent gets the full flow in its container. The tasks test *decision quality*, not tool availability. |

## 4. How experts actually run the flow

These are the decision points, and they are what tasks should be built from.

Experts work **shift-left**:
1. Fix constraints, then synthesis (pre-PnR STA), then density, then CTS skew and hold, then global-routing congestion.
2. Only then pay for detailed routing and signoff.

They read specific reports at each stage: `checks.rpt`, `max/min.rpt`, the GRT overflow table, `antenna_summary.rpt`,
`skew.*.rpt`, the DRC marker XML and `irdrop.rpt`. LibreLane supports this workflow with `--from/--to/--only/--skip`,
`--with-initial-state` and `librelane.steps run`.

Decision points where cause → effect is strong and a closed oracle exists:

| # | Decision | Knobs and files (LibreLane 3.0.17) | Rubric metric | Determinism |
|---|---|---|---|---|
| 1 | Timing exceptions from spec (false-path, multicycle, IO delay) | `PNR_SDC_FILE` / `SIGNOFF_SDC_FILE` | WNS/TNS per path group; 0 unconstrained endpoints; hidden "must-be-timed" paths | strong |
| 2 | Synthesis strategy | `SYNTH_STRATEGY`, `SYNTH_ABC_BUFFERING`, `SYNTH_HIERARCHY_MODE` | area; pre-PnR WNS | strong at synthesis |
| 3 | Floorplan in a fixed box | `FP_SIZING`, `DIE_AREA`, `FP_CORE_UTIL`, `PL_TARGET_DENSITY_PCT` | die area, DRC=0, GRT overflow=0 | strong (area) / cliff (routability) |
| 4 | IO placement from an adjacency spec | `IO_PIN_ORDER_CFG` | pin sides from the DEF; IO-path slack | strong |
| 5 | PDN sizing to an IR budget | `PDN_*PITCH/WIDTH/OFFSET`, `PDN_MULTILAYER` | `design__power_grid_violation__count`=0, `ir__drop__worst` ≤ X | strong |
| 6 | Hold closure within a buffer or area budget | `PL/GRT_RESIZER_HOLD_SLACK_MARGIN`, `*_MAX_BUFFER_PCT`, `RUN_POST_GRT_RESIZER_TIMING` | hold WS ≥ 0 at all 9 corners, area ≤ budget | strong/moderate |
| 7 | Electrical design-rule (DRV) cleanup | `MAX_FANOUT_CONSTRAINT`, `DESIGN_REPAIR_*`, `RUN_POST_GRT_DESIGN_REPAIR` | slew, cap and fanout violations = 0 | strong/moderate |
| 8 | Routing-layer budget | `RT_MAX_LAYER`=met4, `GRT_ADJUSTMENT` (`GRT_ALLOW_CONGESTION` forbidden) | DRC=0, no met5 signal routing | strong / cliff |
| 9 | Antenna closure | `GRT_ANTENNA_REPAIR_*`, `DIODE_ON_PORTS`, heuristic diodes | antenna=0, diodes ≤ N | strong/moderate |
| 10 | Post-route ECO | `INSERT_ECO_BUFFERS/DIODES` + `--from` | all clean, inserted cells ≤ N, incremental reroute only | strong |
| 11 | Setup closure at a clock | resizer margins, `*_REPAIR_TNS_PCT`, synthesis strategy, density | setup WS ≥ 0 at `max_ss_100C_1v60` | moderate, ±2–9% chaos |

## 5. Proposed task design: a "closure under spec" suite

### Principle
Every task instance is **(design, spec, starting state)**:
- The **spec** is fixed and verifier-owned: clock, die or tile, pinout, IR budget, area budget and similar.
- The **starting state** (default or broken config) fails several rubric items.
- The agent works like an engineer: run stages, read reports, change allowlisted inputs, iterate.
- It then submits inputs, never results.
- The verifier re-runs the pinned flow **from scratch** in a separate container, and every rubric item is read from
  the verifier's own `metrics.json` and reports.
- **The oracle (`solution/solve.sh`) scores 1.0 by construction.**
- Tasks are closed: fixed RTL (or a tightly bounded RTL change), fixed spec, and a finite set of editable files and keys.

### Task families, ordered by how "expert" the decision is

| Family | The agent must… | Editable | Oracle source | Harbor form |
|---|---|---|---|---|
| **A. Signoff closure** | make frozen RTL sign off at spec clock and die: DRC, LVS and antenna clean; setup, hold, slew and cap clean at all corners | allowlisted config keys | our sweep or AutoTuner-style search, done once at calibration | single-step, or multi-step by stage |
| **B. Fit the tile** | harden a real Tiny Tapeout project into a 1x1/1x2 tile; pass TT precheck plus RTL and gate-level cocotb | config, pin cfg | the project's shipped config, re-hardened under 3.0.17 | single-step |
| **C. Constraint engineering** | write SDC exceptions from a written spec (quasi-static config registers, 2-cycle multiplier, IO budgets) so timing closes at the spec clock **without** over-relaxing | SDC only | golden SDC; hidden must-be-timed path checks catch blanket `set_false_path` | single-step |
| **D. Post-route ECO** | after a spec change (clock −10%, added corner), repair a routed database incrementally | ECO lists, resizer commands | scripted OpenROAD repair sequence | single-step (cheap to verify) |
| **E. Physical-spec closure** | meet IR-drop, layer budget (met4-only macro) or pin-side spec | PDN and routing keys, pin cfg | sweep | single-step |
| **F. Cross-stage PPA point** (stretch) | reach f ≥ F\* and area ≤ A\* where the config alone cannot; requires bounded RTL changes (pipelining behind a valid/ready interface) | RTL + config | reference pipelined RTL + config | multi-step: RTL → harden |

Notes:
- **Multi-step (evaluation only, no SkyRL limitation):** steps mirror the shift-left order:
  1. constraints → pre-PnR STA gate;
  2. floorplan/PDN → GRT gate;
  3. CTS/route → full signoff.

  Each step has its own verifier, and `min_reward` stops early. This gives per-stage diagnostics: *where* a model fails.
- **Instances come from a tightening procedure, not hand-crafting.** Take a design and a default config, then tighten
  the spec (clock, die, IR budget) until the default fails but a searched config passes. Repeat this over a pool of
  designs: LibreLane CI designs (spm, usb_cdc_core, zipdiv, xtea, aes_core, picorv32a, …), ORFS sky130 sources
  (aes, ibex, riscv32i) and Tiny Tapeout projects (about 3.9K Sky130 slots, each with repo, commit, GDS and
  `metrics.csv`; filter out projects still running the template test).

### Rubric (all from the toolchain)
- **Integrity gate G** (a violation makes the whole score 0):
  - RTL hash unchanged, or EQY equivalence plus hidden cocotb at RTL and gate level for family F.
  - Clock and SDC per spec (`constraints__clocks__details`).
  - No forbidden keys: `ERROR_ON_*`, `GRT_ALLOW_CONGESTION`, `*_VIOLATION_CORNERS`, waivers. No
    `ifndef SYNTHESIS` / `translate_off`.
  - Die and pins per spec.
  - The verifier flow completes.
- **Rubric items** (binary, weighted): Magic DRC=0, KLayout DRC=0, LVS=0, antenna=0, setup violations=0 (all corners),
  hold violations=0 (all corners), slew=0, cap=0, power-grid violations=0, plus the family-specific spec item (IR ≤ X,
  area ≤ A\*, …).
- **Score** = G × Σ wᵢ·passᵢ / Σ wᵢ. Continuous items may give partial credit as clip((base − m)/(base − T), 0, 1).
  It is capped at the target, so the oracle scores exactly 1.0 (unlike ICLAD Spec2Tapeout, where the reference scores
  75/100).
- **Telemetry, unscored:** number of full flow runs, stage-limited runs, time to first feasible result, best-vs-final
  gap, and tokens.

### Calibration protocol, per instance
1. **Find the oracle input** (config, SDC or ECO). Exact inputs reproduce exact outputs; verified across architectures
   and CPU counts.
2. **Measure the spread.** Run the oracle under K=10–20 equivalence-preserving perturbations (signal and module
   renames, file order, tiny density/util nudges) and record the spread of each metric.
3. **Set thresholds** from the worst perturbed oracle × (1+δ), with δ taken from that spread. Keep noisy metrics
   (post-route timing, power) as **binary gates with margin**; only low-noise ones (area, die, cell count) are graded.
4. **Check discrimination.** The default config, *and the best of 10 re-rolls of it*, must fail by at least 2× the
   spread. Otherwise the task is a lottery.
5. **Freeze and test the verifier.** Freeze checksums. Running Harbor's `-a oracle` through the real verifier must
   return 1.0 in CI, and `-a nop` must return the expected low score.

### Harbor mapping
- `environment/`: `FROM` our EDA image. Contents:
  - `/work/design/` holds the RTL and starting config;
  - an offline copy of the LibreLane docs (`librelane.help`) and the variable reference;
  - network limited to the model API.
- `instruction.md`: spec and deliverable, e.g. "write `/work/submission/config.json`".
- `[verifier] environment_mode = "separate"`, `artifacts = ["/work/submission/"]`. `tests/test.sh` does the following:
  1. merge allowlisted keys onto the verifier's pristine base config;
  2. run the flow from scratch;
  3. check the gates;
  4. write `reward.json` with `reward` plus each rubric item.
- Timeouts: agent about 1–2 h for small designs; verifier about 2–3× the oracle's flow time.

## 6. Open questions for the user
1. Should family F (bounded RTL changes) be in v1, or should v1 be physical-only (A–E) so oracles are trivially stable?
2. What design-size range? Suggest 0.5K–20K cells: flows take under 1–6 min, so an agent can afford 10–30 iterations.
3. Single-step only, or also the multi-step stage-gated variant for diagnostics?
4. Budget style: fixed wall-clock only, or an explicit cap on full flow runs (as in CLOSER-Bench), with stage-limited
   runs free?

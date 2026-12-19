# Research report: Harbor + open-source RTL→GDSII toolchain (2026-12-18)

Four parallel investigations: (1) the Harbor framework, (2) the open-source EDA toolchain, (3) prior LLM/RL work on RTL,
(4) a hands-on Docker feasibility test on this machine. Prototype files are in `research/eda_prototype/`.

**Machine:** NVIDIA DGX Spark (GB10), **aarch64**, 20 cores (10× Cortex-X925 + 10× Cortex-A725), 121 GB RAM,
Docker 29.6 (no sudo). **No x86 emulation** is registered, so every image we use must be arm64-native.

---

## 1. Harbor (v0.29.0, `github.com/harbor-framework/harbor`, docs at `docs.harborframework.com`)

### Task format
```
my-task/
├── instruction.md        # prompt text (leading HTML comments stripped → canary strings go there)
├── task.toml             # schema_version = "1.4"
├── environment/          # Dockerfile | docker-compose.yaml | Apptainer.def  (or [environment].docker_image)
├── solution/solve.sh     # "oracle" agent (-a oracle) — use to validate a task is solvable
└── tests/test.sh         # verifier; optional tests/Dockerfile → separate verifier image
```
Key `task.toml` fields:
- `[agent]`: `timeout_sec`, `user`, and `network_mode` / `allowed_hosts`.
- `[verifier]`: `timeout_sec` (default 600), `env`, and `environment_mode = "shared" | "separate"`.
  - `[verifier.environment]` takes its own image and resources.
- `[environment]`:
  - Image: `docker_image` (a prebuilt tag), `build_timeout_sec` (default 600).
  - Resources: `cpus`, `memory_mb`, `storage_mb`, `gpus`.
  - Network: `network_mode = public | no-network | allowlist`.
  - Also `env`, `workdir`, `mcp_servers`, `healthcheck`.
- Top-level `artifacts = [...]`: the files copied out of the agent container.

**Reward:** `tests/test.sh` writes one of these:
- `/logs/verifier/reward.txt`: a single float.
- `/logs/verifier/reward.json`: a flat dict of finite numbers, e.g. `{"reward":0.7,"drc_clean":1,"area_norm":0.4}`.

Partial credit and multiple metrics are both supported. **SkyRL reads only the `reward` key**, so always emit it.

**Separate verifier container:** with `environment_mode = "separate"`, only the declared artifacts are copied into a
fresh verifier container. They are sanitized: setuid bits stripped, escaping symlinks blocked. This is the key
anti-reward-hacking feature for us. The agent cannot touch the hidden testbench, the PDK or the signoff scripts.

### Single-step vs multi-step: Harbor's own terms
- **Single-step task** (classic): one `instruction.md`, one agent run, one verifier run. The trial reward is that
  verifier's reward dict.
- **Multi-step task** (added 2026-04): no root `instruction.md`. Instead an ordered list of `[[steps]]` in
  `task.toml`, each with `steps/<name>/{instruction.md, tests/test.sh, solution/solve.sh, workdir/}`.
  - All steps run in **one persistent container**, so filesystem state carries over.
  - Each step goes through: setup → agent → artifacts → its own verifier.
  - `min_reward` per step (a float, or a dict like `{drc = 1.0, lvs = 1.0}`) **stops the trial early** if the step
    fails its gate.
  - `multi_step_reward_strategy = "mean" | "final"` sets how step rewards combine into the trial reward.
  - Each step can have its own timeouts and its own separate verifier image.
  - Each step starts a **fresh agent conversation**, unless `resume_trajectory` is set **and** the agent supports
    resume (Claude Code, Codex, etc.). Terminus-2 does not support resume.
  - Examples: `examples/tasks/hello-multi-step-advanced`, `separate-verifier-multi-step`.
- Not to be confused with *turns*. Every agent run is already a multi-turn tool loop: Terminus-2 `max_turns`, and
  SkyRL's step-wise trajectories.

```toml
multi_step_reward_strategy = "mean"
[[steps]]
name = "rtl"
min_reward = 1.0                       # functional tests must pass before hardening
[[steps]]
name = "harden"
min_reward = { drc = 1.0, lvs = 1.0 }
[steps.verifier]
timeout_sec = 1800
[steps.verifier.environment]
docker_image = "rtlenv/grader:0.1"
```

### RL integration
- **SkyRL** (`NovaSky-AI/SkyRL`, `integration/harbor`) runs Harbor trials in-process.
  - It uses `terminus-2` with `collect_rollout_details` and `max_turns: 32`, pointed at SkyRL's vLLM.
  - It trains with GRPO, 8 samples per prompt.
  - The reward is `rewards["reward"]`. Agent timeouts are masked out; context overflow scores 0.
  - Token IDs and logprobs come from `AgentContext.rollout_details`.
- **Tinker** works through `harbor serve` plus a relay or capture proxy.
- **Caveat (inferred from code, untested):** for multi-step tasks, `agent_result` lives on each `StepResult`, not on
  the trial. SkyRL's generator would therefore see multi-step trials as empty. For RL, either use single-step tasks
  or patch the generator to concatenate per-step rollouts.
- Trajectories use ATIF v1.8 (JSON). v2.0 (NDJSON) launched 2026-12-18.

### Practical notes for us
- **Large images:** no size cap. Use `docker_image = "tag"` on a pre-built local image so nothing is rebuilt per
  trial. Cleanup (`--rmi local`) does not delete named tags.
- **arm64:** local Docker builds for the native architecture, so arm64 works. Several cloud backends force amd64
  (SkyPilot, Runloop, …), so publish a multi-arch image if cloud scale-out is ever needed.
- **Long verifiers:** set `[verifier] timeout_sec` to something like 1800. There is no hard cap.
- **Offline environments:** bake tmux into the image (Terminus-2 needs it). Either pre-install the agent or allow
  network only during setup.
- **Existing RTL content:** Harbor has no RTL, synthesis or P&R adapters.
  - NVIDIA's CVDP ships an experimental Harbor exporter for Harbor 0.1.44. Its documented weakness is that the agent
    and verifier share one container; the separate-verifier mode now fixes that.
  - SiliconBench (arXiv 2612.20526) has 94 SystemVerilog tasks in Harbor format on NanGate45 and IHP, not SKY130.
    Its code is not yet released.

---

## 2. Open-source toolchain: status and arm64 support

**Background:** Efabless shut down in March 2025. **OpenLane 2 became LibreLane**, maintained under the FOSSi
Foundation by the original developers. It is the de facto flow, and Tiny Tapeout's GDS action uses LibreLane 3.0.17.

| Step | Tool | arm64 status |
|---|---|---|
| Simulation | Icarus Verilog, Verilator, cocotb | OK. cocotb has no aarch64 wheel; it builds from source with gcc |
| Lint | Verilator `--lint-only`, Verible, slang | OK |
| Formal / equivalence | SymbiYosys, EQY (+ yices / z3 / boolector) | OK |
| Synthesis | Yosys + ABC (built-in slang SystemVerilog frontend since 0.67) | OK |
| P&R + STA | OpenROAD (+ OpenSTA, OpenRCX, antenna repair) | OK through the LibreLane/Nix build. Upstream does not test arm64; it was building from source only after 2026-12-12 |
| Flow | **LibreLane 3.0.17** (3.1.0rc1 out) | **Multi-arch image** `ghcr.io/librelane/librelane:3.0.17` |
| Flow | ORFS (OpenROAD-flow-scripts), SiliconCompiler tool images | **amd64-only images**, so not usable here |
| Signoff | Magic (DRC / GDS), KLayout (DRC / XOR), Netgen (LVS) | OK in LibreLane |
| PDK manager | ciel (successor to volare) | Pure Python |
| All-in-one | `hpretl/iic-osic-tools:2026.12` | Multi-arch. 11.7 GB on disk, includes sky130 / gf180 / IHP PDKs |

**PDKs:**
- **SKY130A** with `sky130_fd_sc_hd` is the default. Its download is about 340 MB and it takes 1.1 GB on disk
  without sky130B.
- **GF180MCU-D** and **IHP SG13G2** are each one `ciel enable` away, and LibreLane supports both.

**Tapeout routes (all three PDKs active):**

| Route | PDK | Schedule | Cost / terms |
|---|---|---|---|
| Tiny Tapeout | IHP | TTIHP27a, open until 2027-03-08 | about €70/tile; GitHub template + GDS action + precheck |
| Tiny Tapeout | SKY130 | TTSKY27a, around 2027-05 | same as above |
| Tiny Tapeout | GF180 | TTGF27a, around 2027-04 | same as above |
| ChipFoundry chipIgnite | SKY130, Caravel harness | CI2705; commit by 2027-03-20 | $14,950; `cf-precheck` |
| wafer.space | GF180 | Run 3 closed; no Run 4 dates published | $3–8k per slot |
| IHP free MPW | IHP | No runs listed after 2025-09 (dates unclear) | Free for open designs |

**The realistic "tape it out" target for generated designs is a Tiny Tapeout tile.** TT's precheck (Magic + KLayout
DRC, LEF/pin checks) runs on arm64 and could double as a verifier.

**Reward-noise warning:** arXiv 2612.09567 ran about 1,900 ORFS and LibreLane runs. Functionally identical inputs
(seed, signal renames, module order) shifted the effective clock period by up to 8.7%, and by 32% in rare cases.
PPA rewards therefore need seed-averaging or paired comparison, plus a minimum-improvement threshold.

---

## 3. Hands-on result on this machine: works, natively, offline

Built `eda-test/sky130-librelane:3.0.17-arm64` (7.4 GB) from `research/eda_prototype/docker/Dockerfile`:
- **Stage 1:** the LibreLane 3.0.17 image, pinned by digest, plus yices / z3 / boolector from the same pinned nixpkgs.
- **Stage 2:** Ubuntu 24.04 (bash, apt, gcc / make, tmux) with `/nix` copied in, a venv with cocotb 2.0.1 and pytest,
  and SKY130A baked in at LibreLane's pinned revision.
- **Build time:** about 1.5 minutes after the pulls.

The bare LibreLane image has no bash, apt, gcc or pip, which breaks Harbor agent install and tmux; that is why stage 2
exists. An earlier version hard-coded arm64 `/nix/store` paths; that is fixed, see 3b.

| Design | Wall time | Peak memory | Cells | Area (µm²) | Setup WS | Power | DRC (Magic / KLayout) | LVS | Antenna |
|---|---|---|---|---|---|---|---|---|---|
| counter8 | 32 s | 0.9 GB | 63 | 681 | +3.98 ns | 0.32 mW | 0 / 0 | 0 | 0 |
| spm (LibreLane example) | 38 s | 0.7 GB | 423 | 4,547 | +3.59 ns | 1.48 mW | 0 / 0 | 0 | 0 |
| picorv32 (25 ns clock) | 5 min 38 s | 2.3 GB | 13,404 | 124,312 | +2.01 ns | 10.1 mW | 0 / 0 | 0 | 0 |

- All runs complete all 80 flow stages with 0 routing DRC errors and produce a GDS.
- The flow also passes with `--network none`.
- picorv32 has 2,981 max-slew warnings, which do not gate the default flow.
- Also verified in the image: iverilog testbench, Verilator lint and C++ sim, cocotb (icarus and verilator), SymbiYosys
  (abc pdr/bmc3 and smtbmc with yices, z3, boolector; a deliberately false assertion correctly fails), and KLayout
  batch mode. bitwuzla is incompatible with yosys-smtbmc 0.62, so it was dropped.

### 3b. Cross-architecture check (amd64, 2026-12-18)
The Dockerfile is now **architecture-independent**. Stage 1 exposes LibreLane's arch-specific `/nix/store` PATH
entries as stable directory symlinks, `/opt/eda/path/NN` and `/opt/eda/python-site`. The same file builds natively on
both machines, and `run_matrix.sh` runs the same matrix offline as a non-root user on each.

| Design | arm64 DGX Spark (20 cores) | amd64 WSL2 Ryzen 7 5800X (8 logical CPUs, 23 GB RAM) |
|---|---|---|
| counter8 | 31.8 s | 53.4 s |
| spm | 38.0 s | 62.8 s |
| picorv32 | 336.7 s | 625.7 s |
| tool tests (8) | all pass | all pass |

- **Cross-architecture determinism:** all 301–316 `metrics.json` keys are **bit-identical** between arm64 and amd64
  for every design, and KLayout `LayoutDiff` reports **identical geometry**. The GDS bytes differ only in embedded
  timestamps.
- **Consequence:** the reward is a deterministic function of the input files, so a mixed pool of arm64 and amd64
  verifier machines gives identical rewards.
- **The noise is elsewhere:** the "flow noise" in arXiv 2612.09567 comes from semantically irrelevant *input*
  changes (seeds, renames, module order), not from run-to-run nondeterminism.

**Where verifier time goes:** summed tool runtime from LibreLane `process_stats.json`, arm64.

| Stage | counter8 (30 s total) | picorv32 (389 s total) |
|---|---|---|
| Synthesis | 1.7% | 1.7% |
| Placement, CTS, routing (OpenROAD) | 51% | 45% |
| STA | 21% | 21% |
| Signoff (Magic/KLayout DRC, LVS, extraction) | 19% | 32% |

- Synthesis-only rewards are therefore about 50× cheaper than signoff-grounded ones.
- For tiny designs the full-flow cost is mostly fixed overhead: about 30 s even for 63 cells.

**Throughput estimate:**
- Small designs take about 30–60 s per full flow.
- A design of about 10K cells takes about 5–6 min at roughly 1–4 cores and 2–3 GB.
- On 20 cores / 121 GB, that gives roughly **8–12 concurrent small-design verifiers**.
- The CPU, not memory, is the binding constraint, and the mix of X925 and A725 cores means pinning matters for
  timing comparisons.

**Metrics:**
- Main file: `runs/RUN_*/final/metrics.json`, about 300 keys. Examples: `design__instance__area__stdcell`,
  `timing__setup__ws`, `timing__hold__ws`, `power__total`, `magic__drc_error__count`, `klayout__drc_error__count`,
  `design__lvs_error__count`, `antenna__violating__nets`, `route__drc_errors`, `design__xor_difference__count`.
- Per-corner STA: `55-openroad-stapostpnr/summary.rpt`.
- GDS: `final/gds/<top>.gds`.

---

## 4. Prior work: what exists and what is missing

- **Functional spec→RTL benchmarks:**
  - VerilogEval is saturated at about 95% or more.
  - RTLLM, CVDP (783 problems, 166 agentic), RealBench, ChipBench and NotSoTiny/LiveVerilogEval
    (contamination-resistant) are less saturated.
  - These are mostly single-turn and scored on a hidden testbench.
  - Known flaws:
    - Weak testbenches: in GateTruth's audit, 72% of RTLLM v2 testbenches kill fewer than 95% of mutants.
    - Wrong references.
    - Contamination.
- **RLVR for Verilog** (CodeV-R1, VeriReason, VeriRL, ChipSeek-R1, Alpha-RTL, ChipMATE):
  - Single-turn generation with rewards from a testbench, equivalence checking or synthesis PPA.
  - Weaknesses:
    - Synthesis-only area is a poor proxy for post-route results.
    - A PPA reward with no equivalence gate can be gamed by deleting logic.
- **Physical-design agents:**
  - ORFS-agent tunes flow parameters; no DRC/LVS.
  - PostEDA-Bench: ASAP7, DRC only.
  - PDAgent-Bench: commercial 28nm tools.
  - "Can AI agents complete RTL-to-GDS?": commercial 55nm, one design.
  - IC-Atlas: spec→layout, 33 tasks.
- **Gap:** no open, Dockerized, **agentic** RTL→GDS benchmark or RL environment on an open PDK that is **gated on real
  signoff** (DRC + LVS + antenna + multi-corner STA + post-layout functional check). There is also no multi-turn RL
  environment for flows at all. Reward hacking in EDA flows is largely unstudied; examples are relaxed SDC, false
  paths, disabled checks, editing the DRC deck, and forging logs.

### Lessons for reward design
1. Grade in a **separate verifier container** that copies in only whitelisted artifacts (RTL, permitted config keys)
   and **re-runs the flow from scratch**. Never trust logs or metrics the agent produced.
2. Make the PDK, SDC and clock constraints, signoff decks and hidden testbenches verifier-owned, and hash-check
   anything the agent can see.
3. Gate PPA rewards on functional correctness (hidden mutation-certified testbench and/or EQY equivalence, plus
   gate-level simulation of the post-PnR netlist) and on signoff cleanliness. Shape only above the gate.
4. Handle flow noise with seed-averaging or comparison against a baseline run on the same seed, and a minimum-delta
   threshold.
5. Keep designs under about 10K cells for RL throughput (minutes per rollout).

### Candidate task families (to discuss)
| # | Family | Single- or multi-step | Gate | Shaped reward |
|---|---|---|---|---|
| 1 | Spec → RTL (certified testbench + EQY) | single | hidden testbench | — |
| 2 | Harden verified RTL to signoff | multi | DRC / LVS / antenna / STA clean | area, power vs baseline |
| 3 | PPA optimization of correct RTL, post-route | multi | equivalence + signoff | Δ area / power / WNS |
| 4 | Timing closure with flow knobs (whitelisted keys, frozen SDC) | multi | WNS ≥ 0, clean | fewer flow runs |
| 5 | DRC / LVS / antenna repair (injected violations) | multi | 0 violations on a fresh run | bounded Δ area |
| 6 | RTL debug / ECO on a hardened design | multi | hidden testbench + LVS | displacement budget |
| 7 | Verification authoring (cocotb / SVA) | single or multi | golden passes | % mutants killed |
| 8 | Spec → Tiny Tapeout tile (capstone) | multi | TT precheck + post-layout testbench | PPA |

---

## Key sources
- Harbor: https://github.com/harbor-framework/harbor (`docs-mintlify/tasks/multi-step.mdx`, `src/harbor/trial/multi_step.py`), https://docs.harborframework.com
- SkyRL × Harbor: https://github.com/NovaSky-AI/SkyRL (`examples/train_integrations/harbor`)
- LibreLane: https://github.com/librelane/librelane, https://fossi-foundation.org/blog/2025-08-17-librelane
- IIC-OSIC-TOOLS: https://github.com/iic-jku/IIC-OSIC-TOOLS · ciel: https://github.com/fossi-foundation/ciel
- Tiny Tapeout: https://www.tinytapeout.com/runs, https://github.com/TinyTapeout/tt-support-tools (precheck)
- Flow noise: https://arxiv.org/abs/2612.09567
- CVDP: https://github.com/NVlabs/cvdp_benchmark (README_HARBOR.md) · PostEDA-Bench: https://arxiv.org/abs/2605.06936
- GateTruth (testbench strength): https://arxiv.org/abs/2608.12635 · ORFS-agent: https://arxiv.org/abs/2506.08332

Sources were gathered by research agents and not all were read in full. Treat 2026 paper numbers as the authors'
claims, not replicated results.

# Task supply survey: which open designs can become closure tasks A–E

2026-12-18. All flow runs use the pinned image `eda-test/sky130-librelane:3.0.17` (LibreLane 3.0.17,
sky130A, `sky130_fd_sc_hd`), as in `../eda_prototype/`. Scripts and raw data are in this directory; see
"Reproducing" at the end.

## Summary

- **Typical sizes.**
  - **Tiny Tapeout (TT):** the eligible pool has **1,427** designs (Verilog/SV, multi-corner metrics, repo
    reachable, no macros). Logic cells: median 1.1K, p90 4.4K, p99 21K, max 68K.
  - **LibreLane CI and ORFS sky130:** 13 to 74K cells measured.
  - **External pools:** Open MPW macros have a median of 4.6K cells; secworks crypto cores are about 3–30K.
  - **The useful band for v1 is about 0.3K–10K cells.**
    - 10–20K is possible when the die is small and the design is not congested.
    - Above that, one default flow takes 10–30+ minutes at 4 vCPUs.
- **Flow time depends on more than cell count** (§2).
  - At 4 CPUs a TT 1×1 tile (≤1.3K cells) runs one full flow, through signoff, in 50–210 s.
  - TT 2×2 to 8×2 designs (3.7–19K cells) take 4–20 min.
  - Congestion multiplies runtime. A 2.5K-cell TT design at 83% utilization spent 345 s in detailed routing
    alone, and 4 of 39 sampled TT designs did not finish within 30 min.
  - Die area drives signoff time: about 1 mm² of die adds 6–8 min of DRC.
  - Timing pressure drives repair time.
  - So budgets should be set per task from the measured oracle runtime, not per size class.
  - The amd64 4-vCPU box is a stable 1.57× slower than a Spark big-core slot, so budgets transfer
    across machines with a multiplier.
- **Tiny Tapeout is the backbone of the supply.**
  - **License:** 99% of reachable repos are Apache-2.0.
  - **Tests:** 930 eligible projects ship a real cocotb testbench, which runs on gate-level netlists.
  - **Already hardened:** every project was hardened with OpenLane 2 or LibreLane, and its metrics are archived.
  - **Many shipped dirty.** Of 2,300 multi-corner hardened submissions, only 54% are fully signoff-clean.
    11% have setup violations, 44% max-slew, 10% max-cap and 9% antenna violations. They taped out
    anyway because TT's precheck does not gate on timing or slew.
- **Dirty designs make discriminating closure tasks.**
  - Re-hardening 39 sampled projects under our pinned flow gives the same clean/dirty verdict for 25 of 31
    completed runs. TTSKY26 numbers are nearly identical.
  - All 6 disagreements are designs that shipped clean on older shuttles but come out slew-dirty under
    LibreLane 3.0.17. So we must baseline under our own flow.
  - A generic "turn every repair knob up" recipe fully fixes only **2 of 13** small dirty designs.
    Three hand-written recipes together fix 5 of 13.
  - The leftovers need diagnosis, for example an untimed divided clock (§3.5). That is where model skill
    shows, and also why each task's oracle must come from a real search.
- **Supply estimates by family** (before oracle-feasibility filtering):

  | Family | Main source | Raw candidates |
  |---|---|---|
  | A. Signoff closure | TT dirty designs + spec-tightened clean ones; CI/ORFS; secworks; Open MPW | ~970 natural TT + effectively unlimited tightened |
  | B. Fit the tile / area | TT multi-tile designs that fit the next smaller tile; die-shrink specs | 53 natural (at ≤70% util) + tightened |
  | C. Constraint engineering | TT designs with divided, gated or second clocks; I/O-budget specs; verilog-ethernet, MS_CLK_RST, async_fifo | ~16% of TT ≈ 230 + every TT design for I/O budgets |
  | D. Post-route ECO | Any design with a closed oracle layout | one per oracle × spec change |
  | E. Physical spec | Power-grid vs. routing trade-offs, pin/side specs, layer caps, keep-outs | congested designs for power-grid trade-offs; all for pins/layers |

---

## 1. The pools at a glance

| Pool | Usable designs | Logic cells (p10 / p50 / p90 / max) | HDL | License | Tests | Status in our flow |
|---|---|---|---|---|---|---|
| **Tiny Tapeout SKY130, TT06–TTSKY26e** | 1,427 eligible of 2,596 with metrics | 315 / 1,144 / 4,424 / 68K | Verilog 1,569, SV 155, Wokwi 799, VHDL 18, others ~40 (whole corpus) | Apache-2.0 in 2,514 of 2,540 reachable repos | Eligible pool: 930 custom cocotb, 272 minimal, 174 template-only | Re-hardened 39-design sample: 31 complete; verdict agrees on 25 of 31; 4 hit the 30-min cap; 4 errors (missing module, path bug, ring oscillator, custom flow plugin) |
| TT older shuttles (TT02–TT05) | ~900 | small, mostly 1×1 | Wokwi-heavy | Apache-2.0 | few | Needs re-hardening; no stats archived |
| **LibreLane CI designs** | ~40 single-macro | 13 – 74K (measured, §2) | Verilog | Per file, mixed | few | 33 complete; 7 fail on newer keys/paths, VHDL or intentional hold failures |
| **ORFS sky130hd** | 7 (gcd, aes, ibex, jpeg, riscv32i; chameleon and microwatt use macros) | riscv32i 5.4K, aes 8.8K, ibex 12K, jpeg 46.5K (synthesis); 0.5–182K after placement | V / SV | Per design, permissive | none | Ported to LibreLane configs; ibex needs slang, jpeg needs lint waivers |
| **Open MPW (Caravel, MPW-1…8)** | ~200 digital of 320 slots | median 4.6K per macro (IQR 1.4–10.9K) | mostly Verilog | 299 Apache, 11 MIT, 5 LGPL, 1 GPL, 1 CC-BY-NC-SA | 166 have DV, mostly Caravel firmware | OpenLane 1 configs only; ~15% use SRAM macros |
| **secworks crypto cores** | ~20 | ~3–30K (estimated) | Verilog-2001 | BSD-2 | self-checking iverilog TB per core | not yet run |
| **verilog-ethernet / -axis** | ~98 modules | ~0.5–30K (estimated) | Verilog | MIT | cocotb | not yet run; ships Vivado CDC constraint TCLs (a reference answer for C) |
| **IWLS'05 / OpenCores** | 26 | ~0.1–124K (180 nm figures) | Verilog | Mostly permissive; LGPL for ethmac, pci, spi, systemcaes/des | OpenCores `bench/` | not yet run |
| **Small RISC-V cores** (SERV, darkriscv, FemtoRV, Hazard3, Ibex, CV32E40P…) | 9 | 2K–66K gate equivalents (published) | V / SV / VHDL / SpinalHDL | all permissive | yes, mostly needing a RISC-V GCC | not yet run |
| **OpenTitan IPs** | ~40 | 12.5K (ascon) to 117K (masked kmac) on ASAP7 | SV | Apache-2.0 | UVM; some Verilator | not yet run; build unmasked |

**Not usable as RTL sources:**
- VTR, Koios and Kratos: FPGA primitives, unlicensed files.
- CircuitNet: ships no RTL.
- IWLS 2025: truth tables.
- EPFL: flat AIGs, though usable as register-wrapped stress tests.
- ISPD26: ASAP7 only, but its ECO *task format* is worth copying for Family D (§5).
- ICLAD25 ASU: no license.

**Overlap with prior benchmarks.**
- Prior LLM physical-design benchmarks reuse ORFS gcd/aes/ibex/jpeg, PicoRV32, Ibex, ariane, NVDLA and
  OpenCores ethmac/vga_lcd heavily.
- None uses Tiny Tapeout, Open MPW digital macros, secworks, verilog-ethernet or the small RISC-V cores.
- We should keep a few ORFS designs (sky130hd ibex/aes/jpeg, which ORFS-agent has published results for)
  for comparability, and draw the bulk from the unused pools.

## 2. Flow runtime and the wall-clock budget

### 2.1 Measurements

Each design ran the full default flow once, through signoff and all 9 STA corners:
- **arm64:** a 4-CPU cpuset on the Spark's X925 big cores, two runs at a time.
- **amd64:** the Ryzen 5800X box, as two 4-vCPU slots (2 cores × SMT each), comparable to a cloud 4-vCPU VM.
- `_OPENLANE_MAX_CORES=4` in both cases (see 2.4).

<!--LADDER_TABLE-->
| Design | Cells | Die (mm²) | Util | arm64 4C (s) | amd64 4vCPU (s) | Largest share | Default-config status |
|---|---|---|---|---|---|---|---|
| inverter | 13 | 0.003 | 0.02 | 9 | 15 | DRC/LVS 27% | clean |
| hold_violations_2 | 66 | 0.004 | 0.39 | 31 | – | – | flow error (2) |
| hold_violations_1 | 67 | 0.004 | 0.39 | 33 | – | – | flow error (2) |
| barrel_sft | 131 | 0.004 | 0.52 | 12 | 17 | detailed route 54% | clean |
| partial_hierarchy | 167 | 0.004 | 0.78 | 36 | 56 | DRC/LVS 25% | clean |
| fsm | 261 | 0.008 | 0.48 | 37 | 60 | DRC/LVS 25% | clean |
| double_height | 447 | 0.010 | 0.61 | 13 | 20 | detailed route 57% | clean |
| spm | 476 | 0.011 | 0.59 | 44 | 70 | repair (resizer) 23% | dirty: slew |
| MS_CLK_RST | 633 | 0.013 | 0.60 | 40 | 62 | DRC/LVS 28% | dirty: slew,cap |
| s44 | 650 | 0.040 | 0.08 | 45 | 70 | DRC/LVS 43% | clean |
| manual_macro_placement_test | 703 | 0.090 | 0.29 | 47 | – | DRC/LVS 63% | clean |
| gcd | 1346 | 0.078 | 0.08 | 65 | 99 | DRC/LVS 54% | dirty: slew |
| xtea | 1441 | 0.090 | 0.05 | 66 | 100 | DRC/LVS 60% | clean |
| tt_um_urish_simon | 1513 | 0.018 | 0.87 | 177 | 280 | detailed route 83% | dirty: slew |
| usb | 1589 | 0.031 | 0.65 | 66 | – | detailed route 36% | dirty: slew |
| zipdiv | 2053 | 0.039 | 0.52 | 86 | 138 | detailed route 42% | dirty: slew |
| MS_DMAC_AHBL | 2098 | 0.032 | 0.73 | 91 | 150 | detailed route 46% | dirty: slew |
| mem_1r1w | 2894 | 0.051 | 0.74 | 79 | 126 | DRC/LVS 31% | dirty: slew,cap |
| wbqspiflash | 3570 | 0.081 | 0.39 | 160 | – | detailed route 55% | dirty: slew |
| APU | 4868 | 0.092 | 0.49 | 142 | – | detailed route 36% | dirty: slew |
| test_sram_macro | 7454 | 0.938 | 0.44 | 186 | 294 | DRC/LVS 77% | dirty: slew,cap,DRC/LVS |
| MS_SPI_XIP_CACHE | 8798 | 0.137 | 0.74 | 233 | 371 | detailed route 49% | dirty: slew,cap |
| user_proj_timer | 9670 | 0.700 | 0.03 | 326 | 480 | DRC/LVS 86% | dirty: slew |
| orfs_riscv32i_relaxed | 10049 | 0.163 | 0.63 | 1774 | – | repair (resizer) 76% | dirty: setup,slew,cap |
| picorv32a | 14170 | 0.270 | 0.53 | 404 | – | detailed route 40% | dirty: setup,slew,cap |
| orfs_aes_relaxed | 14847 | 0.277 | 0.46 | 692 | – | detailed route 54% | dirty: setup,slew,cap |
| orfs_aes | 15050 | 0.277 | 0.47 | 1328 | – | – | flow error (2) |
| BM64 | 27275 | 1.000 | 0.17 | 1215 | 1951 | DRC/LVS 41% | dirty: setup,slew,cap |
| y_huff | 31946 | 0.490 | 0.46 | 678 | – | DRC/LVS 38% | dirty: setup,slew,cap |
| blabla | 35071 | 1.440 | 0.13 | 1188 | 1745 | DRC/LVS 68% | dirty: slew,cap,antenna |
| salsa20 | 73539 | 1.117 | 0.39 | 1426 | – | DRC/LVS 52% | dirty: setup,slew,cap |
| orfs_riscv32i | – | – | – | 1816 | – | – | killed at 30 min |
| orfs_ibex_relaxed | – | – | – | 1817 | – | – | killed at 30 min |

amd64/arm64 wall-time ratio over 19 designs: median 1.57, range 1.46–1.65
peak step RSS: max 2048 MiB
<!--/LADDER_TABLE-->

TT designs are in §3.4. They ran on Spark little cores (A725) and the amd64 box. The little-core times are
pessimistic for a modern server core.

### 2.2 What drives runtime

| Driver | Evidence | Consequence for tasks |
|---|---|---|
| Cell count | CI designs ≤3K cells: 10–90 s. TT 1×1: 50–210 s. picorv32 (14K): 404 s | Baseline only |
| **Congestion / utilization** | `dzoniss1_game_paddle_and_ball`: 2.5K cells at 83% util, 434 s total, 345 s in detailed routing. `ternara_tau_seed`: 922 cells, 148 s in detailed routing | Family B (fit the tile) is slow by nature. An agent can make its own flows several times slower by pushing density |
| **Die area** | `user_proj_timer`: 9.7K cells on a 0.7 mm² Caravel area, 266 of 326 s in DRC/LVS. BM64 (1 mm²): 472 s of signoff | Keep dies small (TT tiles are ideal). Iterate with `--skip` on KLayout/Magic DRC and run full signoff only at the end, as experts do |
| **Timing pressure** | BM64 (27K cells): post-CTS timing repair took 7 min | Tight-clock tasks cost more per iteration |
| Machine | amd64 4 vCPU (2C/4T) is **1.57×** slower (median over 19 designs, range 1.46–1.65) than a 4-core Spark big-core slot. Spark little cores are slower still | Define budgets on a reference slot and scale them with Harbor's `agent_timeout_multiplier` / `verifier_timeout_multiplier` |

### 2.3 Budget rule (proposal)

Let `T_ref` be the oracle configuration's full-flow wall time on the reference slot (4 vCPU), measured
during calibration.

- **Agent budget** = `clamp(round_up_5min(6 × T_ref + 5 min), 10 min, 60 min)`.
  - Six full iterations plus reading time. Agents that iterate on partial flows (`--to`, `--skip` signoff)
    get more turns.
  - TT 1×1 tasks (`T_ref` ≈ 1–3.5 min on a 4-vCPU x86 slot) land at **10–30 min**.
  - Uncongested 2×2/3×2 tiles and 3–10K-cell CI designs (`T_ref` ≈ 3–9 min) land at **25–60 min**.
  - Anything with `T_ref` above ~9 min would exceed the 60-min cap and is out of scope for v1. That covers
    most designs above ~15K cells, and every design whose oracle needs a congested placement.
- **Verifier timeout** = `3 × T_ref + GL-sim time`.
  - The rubric includes an implicit turnaround requirement: a submitted config whose flow cannot finish
    in 3× the oracle's time scores 0.
  - This stops "max density, max effort" configs that would be impractical in practice.
- **Resource abuse is bounded by the container.** With `cpus=4` and `memory_mb` set, parallel flows
  launched by the agent share the same 4 CPUs, so wall-clock is the only resource to cap.
  - Log the number of full flows, partial flows and CPU-seconds per trial as secondary efficiency
    metrics, not as reward.
  - Do not overcommit hosts: Σ trial `cpus` ≤ physical cores, or contention will make the budget unfair.
- **Memory:** no single step of any run exceeded about 2 GiB RSS, up to 74K cells. Use
  `memory_mb = 8192` per trial: room for the agent's tools plus one flow, with headroom.
- **Infeasible specs are a runtime trap.** At tight clocks the resizer grinds:
  - ORFS riscv32i at 10 ns was still repairing timing when killed at 30 min;
  - aes at 7 ns hit a flow error after 22 min.
  - Agents exploring infeasible configs will burn budget the same way. The task instructions should say so,
    and tell the agent to iterate with `--to`/`--skip` and partial flows.

### 2.4 Must-do in the task image

LibreLane sizes its thread pools from `os.cpu_count()`, which inside a container is the **host** CPU
count. Harbor enforces `cpus` as a CFS quota, not a cpuset. On a 64-core host with `cpus=4`, detailed
routing would start 64 threads and get throttled. Set `ENV _OPENLANE_MAX_CORES=<cpus>`; this covers
TritonRoute, KLayout DRC and LibreLane's own executor.

## 3. Tiny Tapeout in depth

### 3.1 Corpus

| | Count |
|---|---|
| Projects in the TT index (all PDKs) | 5,816 |
| SKY130 | 3,888 (digital: 3,606) |
| With archived hardening metrics (TT06–TTSKY26e, OpenLane 2/LibreLane) | 2,596 |
| … with 9-corner STA | 2,300 |
| Repo still reachable at the taped-out commit | 2,540 / 2,596 |
| Eligible (Verilog/SV, multi-corner metrics, reachable, no macros) | **1,427** |

The other PDKs (GF180 946, IHP 982) are a future cross-PDK source; they are not in scope here.

Each shuttle repo stores, per project, `stats/metrics.csv` (~330 keys), `synthesis-stats.txt`, `info.yaml`,
`commit_id.json` (repo + commit), the GDS, the LEF and the powered netlist. We fetched these with plain HTTP
(`fetch_tt_metrics.py`) and the project's own `src/config.json`, `test/test.py` and LICENSE from its repo at
the submitted commit (`fetch_tt_repos.py`).

### 3.2 Sizes

| Tile | n (all languages) | Logic cells p10 / p50 / p90 / max |
|---|---|---|
| 1×1 (161×112 µm) | 2,087 | 253 / 363 / 1,389 / 4,104 |
| 1×2 | 273 | 1,554 / 2,507 / 3,388 / 6,514 |
| 2×2 | 110 | 2,456 / 4,878 / 6,552 / 8,095 |
| 3×2 | 41 | 5,681 / 7,567 / 9,702 / 11,712 |
| 4×2 | 29 | 8,554 / 10,409 / 13,294 / 15,907 |
| 6×2 | 14 | 12,688 / 15,055 / 17,034 / 19,440 |
| 8×2 | 23 | 13,725 / 18,781 / 21,190 / 24,398 |
| 8×4 | 3 | up to 68K |

Eligible-pool bins: <500 cells 325; 0.5–1K 304; 1–2K 455; 2–5K 213; 5–10K 75; 10–30K 50; >30K 5. Wokwi
projects (799) are tiny gate-level schematics (median 259 cells). We exclude them.

Clock specs are loose: 1,169 of the eligible designs were hardened at the template's 20 ns (50 MHz), and
the median declared `clock_hz` is 10 MHz.

### 3.3 What shipped: signoff status of the 2,300 multi-corner submissions

| Check | Projects failing |
|---|---|
| Setup at some corner | 247 (11%) |
| Hold at some corner | 4 |
| Max slew | 1,009 (44%) |
| Max cap | 232 (10%) |
| Max fanout (TT does not treat this as an error) | 1,037 |
| Antenna | 208 (9%) |
| Route DRC / Magic DRC / LVS | 0 / 1 / 0 |
| **Fully clean** (timing at all corners, slew, cap, antenna, DRC, LVS) | **1,233 (54%)** |

Dirtiness grows with size. In the eligible pool, the shipped-dirty share is 15% below 500 cells, 70% at
0.5–1K, 85% at 1–2K and >90% above 2K. The newest shuttles (TTSKY26a–e) are dirtier than TTSKY25b (33–57% clean versus 78%).
That is probably because the newer flow's checks are stricter, which fits the re-hardening result below.

### 3.4 Re-hardening under our pinned flow

We took a stratified sample of 39 eligible projects: five size bands, 3 clean and 5 dirty per band. They
were rebuilt with TT's own recipe (project `config.json` + tile `DIE_AREA` + TT pin DEF template + `VPWR/VGND`
+ `RT_MAX_LAYER=met4`, as in `tt-support-tools/librelane_utils.py`; `prep_tt_projects.py`). Each ran
through the default flow at 4 CPUs.

<!--TT_REHARDEN-->
- **What completed.** 31 of 39 runs completed. Local runs used Spark little-core slots; the other half ran
  on 4-vCPU amd64 slots.
- **Hit the 30-minute cap (4):** `LAT` (2.4K cells in 1×2), `rebeccargb_vga_pride` (3.3K, 1×2),
  `rejunity_lgn_mnist` (16.6K, 5×4) and `galaguna_NanoSys_fit` (21K, 8×2). They were stuck in detailed
  routing, antenna repair or timing repair.
- **Flow errors (4):** a missing source file, a config path our prep script did not rebase, a ring
  oscillator (combinational loop), and a project using a custom LibreLane flow plugin (`RV32Partitioned`).
- **Agreement:** the clean/dirty verdict matches the shipped metrics on 25 of 31.
  - All 6 disagreements go one way: designs that shipped clean from TTSKY25a/b (OpenLane 2.2 era) come
    out slew-dirty under LibreLane 3.0.17. None goes the other way.
  - TTSKY26 designs reproduce almost exactly: `flex_mac` 187 = 187 slew violations, `fractal_generator`
    −3.34 = −3.34 ns, `gigeresk_mocarabe` 1,333 = 1,333.
- **Runtime:**
  - 1×1 tiles: 50–210 s.
  - 2×2–8×2 tiles: 4–20 min. Detailed routing dominates, because TT tiles are packed to 60–85%
    utilization.

| TT project | Tile | Cells (shipped) | Clock (ns) | Shipped status | Ours (LibreLane 3.0.17) | Wall (s) | Slot | Largest share |
|---|---|---|---|---|---|---|---|---|
| tt_um_not_so_tiny_sparse_acc_ramzxc (ttsky26e) | 4x4 | 106 | 20 | cap 6 | flow error (2) | 1 | arm64_little_4c | – |
| tt_um_mod6_counter (ttsky25a) | 1x1 | 259 | 20 | clean | clean | 50 | arm64_little_4c | cts 21% |
| tt_um_arfanghani_design3_top (ttsky26b) | 1x1 | 303 | 20 | clean | clean | 53 | arm64_little_4c | cts 20% |
| tt_um_sortaALUAriaMitra (ttsky25a) | 1x1 | 398 | 20 | clean | slew 22 | 58 | arm64_little_4c | detailed route 20% |
| tt_um_mikael (ttsky25a) | 1x1 | 409 | 20 | setup -0.76 | setup -0.49 | 62 | arm64_little_4c | detailed route 22% |
| tt_um_llhtimlam_movingscreen (ttsky26b) | 1x1 | 416 | 20 | slew 11 | slew 11 | 62 | arm64_little_4c | detailed route 24% |
| tt_um_arfanghani_design1_top (ttsky26b) | 1x1 | 456 | 20 | slew 18 | slew 49 | 73 | arm64_little_4c | detailed route 36% |
| tt_um_vga_example_directional_toggle (ttsky26a) | 1x1 | 459 | 20 | slew 22 | slew 22 | 64 | arm64_little_4c | detailed route 27% |
| tt_um_axi4lite_top (ttsky25a) | 1x1 | 568 | 20 | clean | slew 41 | 84 | arm64_little_4c | detailed route 44% |
| tt_um_LH_TapeoutMultiplier (ttsky26a) | 1x1 | 595 | 20 | setup -0.22, slew 143 | setup -0.46, slew 132 | 66 | arm64_little_4c | detailed route 25% |
| tt_um_ternara_tau_seed (ttsky26d) | 1x1 | 922 | 40 | slew 203 | slew 203 | 207 | arm64_little_4c | detailed route 77% |
| tt_um_dean_foulds_ai_accelerator (ttsky26b) | 1x1 | 933 | 20 | slew 261 | slew 233 | 87 | arm64_little_4c | detailed route 40% |
| tt_um_vga_clock (ttsky25a) | 1x1 | 1099 | 20 | slew 3 | slew 43 | 99 | arm64_little_4c | detailed route 45% |
| tt_um_tiny_hardware_authentication_engine (ttsky25b) | 1x1 | 1167 | 20 | clean | slew 118 | 134 | arm64_little_4c | detailed route 53% |
| tt_um_flex_mac (ttsky26e) | 1x1 | 1192 | 20 | slew 187 | slew 187 | 103 | arm64_little_4c | detailed route 49% |
| tt_um_ttsky26c_oguz (ttsky26c) | 1x1 | 1490 | 39.7219 | clean | flow error (1) | 1 | arm64_little_4c | – |
| tt_um_LAT (ttsky26b) | 1x2 | 2378 | 20 | slew 2045, cap 50 | killed at 30 min | 2567 | arm64_little_4c | – |
| tt_um_ring_osc3 (ttsky25b) | 1x1 | 2434 | 20 | clean | flow error (2) | 5 | arm64_little_4c | – |
| tt_um_stochastic_integrator_tt9_CL123abc (ttsky25a) | 1x2 | 2467 | 20 | clean | slew 160 | 123 | arm64_little_4c | detailed route 38% |
| tt_um_dzoniss1_game_paddle_and_ball (ttsky26d) | 1x2 | 2560 | 39.7 | slew 440 | slew 440 | 434 | arm64_little_4c | detailed route 84% |
| tt_um_fp8_fpu (ttsky26c) | 1x2 | 2830 | 100 | slew 988, cap 2 | slew 1013, cap 3 | 1020 | arm64_little_4c | detailed route 90% |
| tt_um_rebeccargb_vga_pride (ttsky25a) | 1x2 | 3305 | 20 | setup -4.04, slew 341, cap 6, ant 8 | killed at 30 min | 1803 | arm64_little_4c | – |
| tt_um_nitelich_riscyjr (ttsky25a) | 2x2 | 3725 | 20 | slew 66, ant 2 | setup -1.13, slew 1234, cap 11 | 251 | amd64_4vcpu | detailed route 63% |
| tt_um_polite_mini (ttsky26e) | 2x2 | 3800 | 15.15 | clean | slew 3 | 244 | arm64_little_4c | detailed route 61% |
| tt_um_neuropong (ttsky26c) | 3x2 | 5127 | 20 | slew 1069, cap 4 | slew 1096, cap 5 | 253 | amd64_4vcpu | detailed route 52% |
| tt_um_abhinavputhran_raycast (ttsky26b) | 2x2 | 5595 | 20 | setup -1.58, slew 1106, cap 3 | setup -1.63, slew 1069, cap 3 | 371 | arm64_little_4c | detailed route 47% |
| tt_um_pryzm_cordic (ttsky26e) | 2x2 | 5743 | 50 | clean | clean | 355 | amd64_4vcpu | detailed route 68% |
| tt_um_rishabhrkaushik_fractal_generator_gamepad_SPI (ttsky26e) | 2x2 | 5767 | 20 | setup -3.34, slew 1597, cap 26 | setup -3.34, slew 1597, cap 26 | 772 | arm64_little_4c | detailed route 77% |
| tt_um_leowang_tpu (ttsky26e) | 2x2 | 5995 | 22 | clean | clean | 334 | amd64_4vcpu | detailed route 58% |
| tt_um_delaychain (ttsky25a) | 1x2 | 6514 | 20 | clean | slew 32 | 134 | arm64_little_4c | detailed route 33% |
| tt_um_2048_vga_game (ttsky26c) | 3x2 | 7041 | 20 | setup -4.90, slew 2876, cap 38 | setup -4.48, slew 2785, cap 28 | 911 | amd64_4vcpu | detailed route 71% |
| tt_um_gigeresk_mocarabe (ttsky26d) | 3x2 | 8314 | 20 | slew 1333, cap 10 | slew 1333, cap 10 | 436 | arm64_little_4c | detailed route 59% |
| tt_um_saltworks_ndf_c32 (ttsky26c) | 6x2 | 15483 | 55 | slew 1051, cap 13 | slew 1077, cap 15 | 970 | amd64_4vcpu | detailed route 67% |
| tt_um_rejunity_lgn_mnist (ttsky25a) | 5x4 | 16556 | 100 | slew 2944, cap 626, ant 187 | killed at 30 min | 1805 | arm64_little_4c | – |
| tt_um_fft_adityaamehra (ttsky26a) | 6x2 | 17034 | 100 | clean | clean | 531 | amd64_4vcpu | detailed route 36% |
| tt_um_robot_controller_top_module (ttsky25a) | 8x2 | 18544 | 20 | setup -0.59, slew 810, cap 9, ant 33 | setup -3.55, slew 4793, cap 33 | 1234 | arm64_little_4c | detailed route 61% |
| tt_um_josenbm (ttsky26a) | 8x2 | 18781 | 20 | setup -2.93, slew 4089, cap 23 | setup -3.31, slew 4185, cap 19 | 1059 | amd64_4vcpu | detailed route 58% |
| tt_um_galaguna_NanoSys_fit (ttsky26c) | 8x2 | 21190 | 640 | slew 8434, cap 99 | killed at 30 min | 1806 | arm64_little_4c | – |
| tt_um_rv32_linux_soc (ttsky26d) | 5x4 | 28233 | 50.0 | clean | flow error (1) | 1 | amd64_4vcpu | – |

Clean/dirty verdict agrees with the shipped metrics on 25 of 31 completed runs.
<!--/TT_REHARDEN-->

### 3.5 Can config changes alone fix them? (first oracle-feasibility probe)

Three hand-written recipes were overlaid on each dirty design's own config. The runs used 2 big cores per
flow.

- **Recipe 1** (generic "turn repair up"):
  - slew/cap repair margins 20% → 40%;
  - post-global-route design repair and timing repair on;
  - 10 antenna-repair iterations instead of 3;
  - heuristic diode insertion.
- **Recipe 2:** Recipe 1 + `EXTRA_EXCLUDED_CELLS` = {`buf_1`, `clkdlybuf4s25_1`}.
- **Recipe 3:** Recipe 1 + exclude every 1×-strength buffer (`buf_1`, `clkbuf_1`, `clkdlybuf4s25_1`,
  `clkdlybuf4s50_1`) + `MAX_FANOUT_CONSTRAINT` 10 → 6.
  - Only designs Recipe 1 did not fix were rerun; "–" means not rerun.

| TT design | Cells | Default (ours) | Recipe 1 | Recipe 2 | Recipe 3 |
|---|---|---|---|---|---|
| tt_um_sortaALUAriaMitra | 401 | slew 22 | **clean** | – | – |
| tt_um_mikael | 408 | setup -0.49 | setup -0.20 | setup -0.15 | setup -0.21 |
| tt_um_llhtimlam_movingscreen | 419 | slew 11 | **clean** | – | – |
| tt_um_arfanghani_design1_top | 459 | slew 49 | slew 16 | slew 16 | **clean** |
| tt_um_vga_example_directional_toggle | 467 | slew 22 | slew 22 | slew 22 | – |
| tt_um_axi4lite_top | 615 | slew 41 | slew 45 | slew 34 | **clean** |
| tt_um_LH_TapeoutMultiplier | 594 | setup -0.46, slew 132 | setup -0.05 | setup -0.14 | setup -0.15 |
| tt_um_dean_foulds_ai_accelerator | 948 | slew 233 | slew 149 | slew 151 | slew 60 |
| tt_um_ternara_tau_seed | 922 | slew 203 | slew 49 | slew 115 | slew 36 |
| tt_um_vga_clock | 1174 | slew 43 | slew 22 | slew 22 | **clean** |
| tt_um_flex_mac | 1192 | slew 187 | slew 85 | slew 68 | slew 10 |
| tt_um_tiny_hardware_authentication_engine | 1313 | slew 118 | slew 49 | slew 37 | slew 27 |
| tt_um_stochastic_integrator_tt9_CL123abc | 2603 | slew 160 | slew 52 | slew 86 | slew 10 |

Clean under at least one recipe: 5/13

- The pure-slew designs that are still dirty fell from 118–233 violations to 10–60.
- The two setup cases sit at about −0.15 ns at 50 MHz. They may need an I/O-budget SDC or a different
  synthesis strategy, or they may be RTL-limited.

**What the leftovers need**, from reading the reports:
- `vga_example_directional_toggle`: all 22 slew violations are the CLK pins of **16 unclocked
  registers**.
  - The design clocks some flops from a divided clock that no SDC defines, so CTS never buffers that net.
  - The fix is a `create_generated_clock` in a custom SDC, not a knob. The A×C overlap appears naturally.
- `axi4lite_top`, `flex_mac` and others: the violators are resizer-inserted fanout buffers sized `buf_1` or
  `clkdlybuf4s25_1`, the weakest cells, which miss the 0.75 ns limit at the ss corners.
  - In `axi4lite_top`, Recipe 1's heuristic diodes added load to exactly such a net, and slew violations
    rose from 41 to 45. It is a natural example of fixing one item while breaking another.
  - The resizer's fanout buffering picks minimum-size buffers and never upsizes them for the ss corner.
    With `buf_1` excluded it switches to `clkbuf_1`. That is why Recipe 3 excludes every 1× buffer and
    caps fanout. Finding this takes three report-reading steps; no single knob reveals it.
- The same effect is systemic: under LibreLane 3.0.17 defaults, even LibreLane's own CI designs (spm,
  gcd, zipdiv, MS_DMAC_AHBL…) end with ss-corner max-slew violations (§2.1).

**Implications:**
1. The `MAX_TRANSITION_CONSTRAINT` (0.75 ns), the corner list, the clock and the die are **spec**. They
   belong in the forbidden-key list of the integrity gate.
2. Oracle existence must be shown per task by a search (the "oracle finder", §5.0). It is not guaranteed
   for dirty designs.
3. Tasks whose closure needs diagnosis (unclocked registers, weak drivers, congestion) separate strong
   agents from recipe-followers. Tasks a generic recipe solves should be weighted low or dropped.

**One root cause covers many dirty designs.** Weak resizer-inserted fanout buffers that fail at the
ss corner explain most slew failures. They also likely explain some ss-corner setup failures (§4: ORFS aes at
14 ns). This has two consequences for task design:
1. **Diversity:** a model that learns "exclude 1× buffers" solves a large share of A-natural tasks. Tag
   each task with its root cause (from the oracle diff against the default config), cap the number of tasks
   per cause, and report per-cause scores.
2. **Baseline choice:** we can ship the starting config with this fix already applied, so that tasks test
   the *next* layer of skill (congestion, I/O constraints, derived clocks, hold/setup trade-offs). Or we
   keep a few "slew basics" tasks on purpose. This is a product decision for us, not a technical one.

### 3.6 Clock structure (Family C supply)

A Yosys structural scan (`scan/clock_scan.py`) traced every flop's clock pin to its source on a random 300
eligible projects (291 parsed):

| Clocking | Share of designs with flops (n=272) |
|---|---|
| Single clean primary clock | 84% |
| Flop-divided (ripple) clock | 7% |
| Gated or muxed clock (logic) | 6% |
| >1 primary clock port (e.g. SPI clock on `uio`) | 5% |
| Latches | 1% |
| **Any non-trivial clocking** | **16%** (≈ 230 of the 1,427 eligible) |

19 of 291 were purely combinational. LibreLane's default SDC defines only `clk`:
- **Divided clocks and extra clock ports are untimed by default.** Their flops are reported as unclocked,
  and CTS never builds a tree for them. In our sample that showed up as slew violations on the derived
  clock net.
- **Gated or muxed versions of `clk` are partly covered,** because OpenSTA propagates clocks through
  combinational gating. They still need clock-gating checks and correct uncertainty.

### 3.7 Configs, tests, licenses

- **What users changed:** placement density (329), clock period (280), hold margins (67/45), synthesis
  strategy (49), slew-repair margins (42), custom SDC files (62 in the eligible pool). These are exactly
  the knobs an agent would turn.
- **Tests** (eligible pool): 930 custom (≥2 asserts or >2.5 KB), 272 minimal, 174 untouched template, 51
  none.
  - TT's CI runs the same cocotb test on the post-layout powered netlist (`GATES=yes`), so a "GL test
    passes" rubric item needs no new testbench.
- **Licenses:** 2,514 / 2,540 Apache-2.0 (the template's). 17 missing, 9 other (GPL 3, MIT 3, BSD 1,
  CC 1, CERN-OHL 1). Exclude non-permissive ones.
- **VHDL caveat:** the arm64 LibreLane image cannot load the GHDL Yosys plugin. amd64 can. Only 18 TT
  projects are VHDL; drop them or run them on amd64 workers.

## 4. LibreLane CI, ORFS and external pools

**LibreLane CI designs** (`librelane/ci-designs` clone).
- About 40 configs. 33 complete under the pinned 3.0.17 image.
- The failures:
  - the CI repo tracks a newer LibreLane (new keys, moved IP paths) — 5;
  - one VHDL design (no GHDL plugin on arm64);
  - two deliberately failing hold tests.
- **Default status:** almost every completed design ends with ss-corner max-slew violations, some with
  max-cap. y_huff, BM64 and picorv32 also miss setup (§2.1).
- Six use Caravel-sized dies (user_proj_timer, test_sram_macro, io_placer, caravel_upw, BM64, blabla), where
  DRC/LVS dominates runtime. They are poor tasks as they stand but natural **B-shrink** seeds:
  user_proj_timer has 9.7K cells at 3% utilization of 0.7 mm².
- **Multi-clock content (Family C):**
  - MS_CLK_RST (6 clocks, 6 exceptions);
  - caravel_user_project_example_full (4 clocks, 12 exceptions);
  - tt_um_urish_simon (3 clocks + 1 exception);
  - manual_macro_placement_test and aes_user_project_wrapper (2 each).
- **Licenses:** per file. Check each before redistributing.

**ORFS sky130hd ports** (`orfs_ports/` recipe in `run_ladder` inputs; configs only).
- Synthesis-only cell counts with LibreLane's Yosys: riscv32i 5.4K, aes 8.8K, ibex 12.0K (slang frontend,
  latch lint waived), jpeg 46.5K (multi-driven lint waived).
- ORFS's reference specs are **deliberately infeasible**: its rules files accept −0.5 to −2.3 ns WNS.
  ORFS's SDCs also carry I/O delays and ideal clock latencies that LibreLane's default SDC does not
  reproduce.
- In our runs:
  - aes at 7 ns: flow error after 22 min;
  - riscv32i at 10 ns: still in timing repair when killed at 30 min;
  - aes at 14 ns: completes in 692 s, but with −3.0 ns setup and 6,832 slew violations;
  - aes at 14 ns with Recipe 3 (no 1× buffers, fanout ≤ 6):
    - slew violations 6,832 → 2,243; cap 2 → 0;
    - worst setup −3.0 → −2.07 ns, with setup-violating endpoints 146 → 160;
    - the cell count grows 14.8K → 25.6K.
    - So the weak-buffer cause explains much of the slew and part of the ss-corner setup loss, but not all
      of it. The rest is the real logic depth at 14 ns;
  - riscv32i at 20 ns: still −1.7 ns on paths to the `aluout` port mid-flow.
- **Conclusion:** port ORFS SDCs verbatim and set specs with the oracle finder. Keep 2–3 ORFS designs
  only for comparability with ORFS-agent.

**External pools.** Details, licenses and candidate lists are in [`external_pools.md`](external_pools.md).
Per-slot Open MPW macro sizes are in `data/openmpw_macro_cells.tsv`. The main takeaways:
- **Open MPW** is the largest SKY130-native source after TT (~200 digital slots, median 4.6K cells per
  macro, mostly Apache-2.0), and no physical-design benchmark uses it.
  - Every config is OpenLane 1 and must be ported.
  - About 15% use SRAM macros.
  - Most testbenches need Caravel firmware.
- **secworks, verilog-ethernet and the small RISC-V cores** are clean, permissive, tested Verilog. They
  are the best non-TT sources for A (5–30K cells) and C (verilog-ethernet ships CDC constraints that can
  serve as the reference SDC).
- **IWLS'05/OpenCores:** use the permissive subset. ethmac, pci, spi and systemcaes/des are LGPL.
- **OpenTitan:** usable through sv2v or slang. Build the masked aes/kmac with `SecMasking=0` to stay under
  60K cells.

## 5. Deriving tasks, family by family

### 5.0 The common derivation pipeline

For every candidate design *D* and spec *S*:

1. **Baseline:** run the pinned default flow under *S*. It must fail at least one rubric item; if it
   passes, tighten *S*.
2. **Oracle finder:** an offline search over the allowed input surface (LibreLane keys, SDC, pin config,
   optionally an ECO Tcl hook). Seed it with expert recipes (§3.5), then add random and Bayesian search.
   - Budget: 50–200 flows.
   - A TT 1×1 tile costs 1–3.5 min per flow at 4 CPUs (§3.4), so 100 flows take about 2–6 hours of one
     4-CPU slot. That is about 20–60 designs per day on the Spark (5 slots), and more on many-core CPU
     boxes.
3. **Robustness:** rerun the oracle under 10–20 equivalence-preserving perturbations (signal renames,
   file order). Set thresholds at the worst perturbed value plus a margin.
4. **Difficulty label (free):** the share of random configs in the search that pass.
   - Drop tasks above ~30% (too easy) and tasks the default config passes in 2 or more of 10 reruns.
   - Tag tasks that Recipe 1 or 2 solves as "recipe-solvable".
5. **Harbor CI:** `-a oracle` must score 1.0 on two machine classes (arm64 and amd64). This works because
   metrics are bit-identical across architectures (earlier report).

**Rubric sources** come only from the verifier's own rerun: `metrics.json` (9-corner setup/hold,
slew/cap, antenna, route DRC, Magic/KLayout DRC, LVS, IR drop), OpenSTA with **reference** SDC, odb
queries for geometry, and cocotb GL simulation.

### 5.1 Family A: signoff closure at a fixed spec

- **A-natural.** TT designs that shipped dirty and are still dirty under our flow. Spec = their own clock,
  their tile, all 9 corners, and slew/cap/antenna clean.
  - Supply: ~970 dirty in the eligible pool; 680 of them have custom tests.
  - Expect perhaps 30–60% to survive the oracle filter. Some carry setup violations that need RTL changes
    (out of scope until Family F).
- **A-tightened.** Clean designs with the clock tightened to between the default flow's achieved period
  and the oracle-finder's best.
  - The gap sets the difficulty.
  - The supply is effectively unlimited; diversity comes from the design pool.
- **A-classic.** LibreLane CI, ORFS ports, secworks, Open MPW macros (LZ4 7.5K, CAN 28.7K…), the small
  RISC-V cores. Same recipe, for the 5–30K band.
- **Rubric:** setup/hold WS ≥ 0 at each corner group; slew/cap counts = 0; antenna = 0; DRC/LVS = 0; GL test
  passes (TT); flow finishes within 3× `T_ref`.
- **Example from the data:** `tt_um_2048_vga_game` (3×2, 7K cells) shipped with setup −4.9 ns and 2,876
  slew violations at 50 MHz.

### 5.2 Family B: fit the tile / area

- **B-natural.** Multi-tile TT designs whose cell area fits the next smaller tile.
  - 36 / 53 / 79 at ≤60 / 70 / 80% target utilization (of 436 multi-tile designs).
  - Spec = the smaller tile's DIE_AREA and pin template, the same clock, and full signoff.
  - TT's own precheck adds a ready-made "tapeout-ready" rubric item.
- **B-shrink.** For non-TT designs, the spec is an absolute die area X% below what the default utilization
  produces.
- **Cost caveat:** high utilization makes detailed routing slow (§2.2), so `T_ref` must be measured at the
  oracle's density.

### 5.3 Family C: constraint engineering

- **C-clocks.** About 230 TT designs with divided, gated or second clocks. The agent writes an SDC from a
  one-paragraph clocking spec (`create_generated_clock`, `set_clock_groups -asynchronous` for a `uio` SPI
  clock).
  - **The verifier times the final layout against a hidden reference SDC**, so blanket false paths do not
    help.
  - It also requires 0 unclocked/unconstrained endpoints under the agent's SDC (`check_setup`).
- **C-I/O budget.** Any TT design: the spec gives input-arrival and output-required times relative to the
  TT mux. The agent writes `set_input_delay`/`set_output_delay` and closes I/O paths. This is gradeable the
  same way.
- **C-classic.** verilog-ethernet MAC FIFOs (with their CDC constraints as the reference answer),
  MS_CLK_RST (6 clocks), `caravel_user_project_example_full` (4 clocks, 12 exceptions), async_fifo,
  Hazard3 JTAG.
- **Multicycle paths are deferred:** proving a multicycle exception is functionally safe needs formal
  checks.

### 5.4 Family D: post-route ECO

- **Start state:** the oracle-routed ODB/DEF of any closed A or B task. Hand the agent a spec change:
  - clock −5–10%;
  - a new output load or input transition;
  - added hold uncertainty at ff;
  - a new max-transition limit.
- **Allowed inputs:** an ECO Tcl script run through a sanctioned LibreLane step (`--from` resizer/route
  steps), with a frozen placement for unchanged cells.
- **Rubric:** full signoff, plus a change budget (≤N touched instances, max displacement ≤X µm, from an odb
  diff), plus logical equivalence to the pre-ECO netlist (eqy).
- ISPD26's contest format (frozen DEF, edit whitelist, changelist, equivalence check, displacement budget)
  is the template to copy.
- **Supply:** one per oracle × spec-change type.

### 5.5 Family E: physical specs

- **E-IR is a trade-off, not a repair.** At the default power grid, static IR drop is negligible in every
  run: the worst case is 1.3 mV (usb, spm), 0.07% of 1.8 V, against typical budgets of 2–5%.
  - A meaningful task is the trade-off experts actually make: *thin the power grid (pitch, width, layers)
    to free routing tracks for a congested design* while keeping worst IR drop and power-grid violations
    within budget.
  - The rubric is congestion-limited signoff plus `ir__drop__worst` ≤ X plus power-grid checks.
  - Best on congested 2–10K-cell designs such as the high-utilization TT 1×2/2×2 tiles, where detailed
    routing already dominates runtime.
- **E-pins.** A pin-side/order spec from an "integration" paragraph, for non-TT designs (TT pins are
  fixed). Checked with odb pin coordinates plus signoff.
- **E-layers/keep-outs.**
  - `RT_MAX_LAYER = met3`, which has a real precedent: TT micro tiles route on met3 only.
  - A placement/routing keep-out rectangle (for example a reserved analog area or a logo).
  - Checked by KLayout region queries.

## 6. Exclusions and risks

- **Exclude:**
  - Wokwi (trivial);
  - analog/mixed;
  - designs with SRAM or other macros (64 in TT) until macro handling is designed;
  - VHDL on arm64;
  - non-permissive licenses;
  - repos that are no longer reachable;
  - ring oscillators or combinational loops (`ring_osc3` fails synthesis checks).
- **Flow-version sensitivity:** shipped metrics are not ground truth (§3.4). Every candidate is
  re-baselined under the pinned image.
- **Some dirty designs cannot be fixed without RTL changes** (deep combinational paths). The oracle finder
  filters them, and they are the natural seed for Family F later.
- **Lint quirks:** jpeg needs `RUN_LINTER: false` (multi-driven), ibex needs
  `LINTER_ERROR_ON_LATCH: false`. Fix these per task in the starting config, not in the agent's surface.

## 7. Recommended pilot and next steps

**Pilot (about 24 tasks, mostly TT, 10–30 min budgets):**

| Family | Tasks | Sources |
|---|---|---|
| A | 10 | 6 TT-natural across 0.5–8K cells, 2 TT-tightened, 2 classic (ORFS aes for comparability, secworks sha256) |
| B | 4 | B-natural TT |
| C | 5 | 3 C-clocks from the scan, 1 C-I/O budget, 1 C-classic (verilog-ethernet MAC FIFO) |
| D | 3 | from closed A oracles |
| E | 2 | 1 E-IR (a congested TT tile, e.g. `ternara_tau_seed` or `dzoniss1_game_paddle_and_ball`), 1 E-layers (TT 1×1 under met3) |

**Next steps:**
1. Build the oracle finder: a search harness over the allowed surface, reusing `run_ladder.sh`'s
   slotting.
2. Run it on the 39-design TT sample (already prepared) to measure how many dirty designs are fixable.
3. Write the verifier: integrity gate + rubric extraction + reference-SDC STA + GL cocotb.
4. Package 2–3 pilot tasks in Harbor and run one model end to end.

## Reproducing

| File | What it does |
|---|---|
| `fetch_tt_metrics.py` | Fetch TT shuttle per-project stats, info.yaml and commit_id.json |
| `analyze_tt.py` | Parse them into `data/tt_sky130_projects.csv` (both OpenLane 1 wide-format and OpenLane 2+ formats) |
| `fetch_tt_repos.py`, `analyze_tt_repos.py` | Project config/test/license → `data/tt_sky130_projects_full.csv` |
| `prep_tt_projects.py` | Clone a TT project at its commit and write a LibreLane config reproducing TT's hardening |
| `run_ladder.sh` | Run many flows, N at a time, each pinned to a cpuset with `_OPENLANE_MAX_CORES` matched |
| `collect_runs.py`, `compare_tt.py` | Gather metrics/runtime/peak memory and compare against shipped metrics |
| `ladder_table.py`, `tt_reharden_table.py`, `fill_survey.py` | Regenerate the §2.1 and §3.4 tables and insert them into this file |
| `make_variant.py` | Config overlays for recipe experiments |
| `scan/clock_scan.py`, `scan/scan_one.sh` | Yosys clock-structure scan |
| `data/tt_sky130_projects_full.csv` | Every TT SKY130 project with metrics: size, shipped signoff status, clock, tests, license, config changes |
| `data/ladder_arm64.csv`, `data/ladder_amd64.csv` | Per-design runtime breakdown, peak memory and QoR for the CI/ORFS ladder |
| `data/tt_reharden.csv`, `data/tt_fix_recipes.csv` | TT re-hardening and fix-recipe runs |
| `data/openmpw_macro_cells.tsv` | Open MPW per-slot macro cell counts (from `external_pools.md`) |
| `external_pools.md` | Full survey of non-TT pools, with licenses, candidates and benchmark overlap |

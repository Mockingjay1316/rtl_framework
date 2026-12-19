# External RTL design pools for a SKY130 / LibreLane 3 PD-closure benchmark

Survey date: 2026-12-18. Out of scope (surveyed separately): Tiny Tapeout, LibreLane CI designs, ORFS sky130 designs.

How the numbers were obtained:
- **[read]**: I read the number from a file or page and cite it.
- **[measured]**: I computed it myself, for example from AIG headers, LOC counts, `grep` or `ls`.
- **[est]**: my own estimate. Treat it only as an order of magnitude.

No synthesis was run (no docker, no installs).

Clones are in `/tmp/claude-1000/s/593711279443/scratchpad/ext_pools/{oc,rv,misc,dl,...}`. All are shallow and none of their code was executed.

Toolchain facts checked in the local LibreLane source (`closed_src/librelane`, which is v3.0.19):
- `USE_SLANG` and `SLANG_ARGUMENTS` select the yosys-slang frontend.
- `VHDL_FILES` routes synthesis through `Yosys.VHDLSynthesis`, which uses the ghdl plugin (`librelane/steps/pyosys.py:677`).

yosys-slang states that it can parse BlackParrot, CV32E40P, Ibex, OpenTitan and RSD ([README](https://github.com/povik/yosys-slang)). Its [Feature-Support wiki](https://github.com/povik/yosys-slang/wiki/Feature-Support) marks these as unsupported or partial:
- unions
- array query and manipulation methods
- `const` references
- `iff`
- net aliasing
- `tri0`/`tri1`/`supply` nets

I grepped OpenTitan (the ICLAD copy), Ibex, CV32E40P and PULP common_cells for `union packed` and found none **[measured]**.

---

## 1. Summary table

| Pool | What / URL | # designs | Size range | HDL | License (checked) | TB | SKY130 OL/LL cfg | Multi-clock / CDC | Caveats |
|---|---|---|---|---|---|---|---|---|---|
| **Open MPW (Google-sponsored) Caravel user projects** | Google mirror [foss-eda-tools.googlesource.com/third_party/shuttle](https://foss-eda-tools.googlesource.com/third_party/shuttle/). chipIgnite (paid) has no index | **320** SKY130 slots (mpw-001…008) **[measured]**, ~75–80% digital | OL1 macro reports: median 4.6K, IQR 1.4K–10.9K cells. 232/265 macros in 0.3–60K | mostly Verilog (some Bluespec/SpinalHDL/Chisel output) | precheck required an approved OSS license, not Apache. Root: 299 Apache, 11 MIT, 5 LGPL, 1 GPL-3, 1 BSD, **1 CC-BY-NC-SA**, 2 none. Vendored IP can differ | 166/320 have own DV, mostly Caravel firmware + iverilog. cocotb in 2 | **OpenLane 1 only** (`config.tcl`/`.json`). SDC in 101/320 | all have `wb_clk_i` + `user_clock2` + LA; real CDC is rare (e.g. YiFive SDRAM) | ≥48 use OpenRAM, ≥13 DFFRAM. Multi-macro hierarchies. Link rot (use the mirror). Stale reports |
| **IWLS 2005 (OpenCores subset)** | [iwls.org/iwls2005](https://iwls.org/iwls2005/benchmarks.html); [slides with stats](https://ddd.fit.cvut.cz/www/prj/Benchmarks/IWLS2005.pdf); RTL mirror [github.com/freecores](https://github.com/freecores) | 84 total; 26 OpenCores | OpenCores: 97 – 124,031 cells (180 nm, Cadence RC) **[read]** | Verilog-2001 | No suite license. Per-file headers **[read]**: Usselmann/Herveille "use without restriction, keep notice" (permissive) for ac97, aes_core, des, i2c, mem_ctrl, sasc, simple_spi, ss_pcm, usb_phy, usb1_funct, vga_lcd, wb_conmax, wb_dma. **LGPL** for ethmac, pci, spi, systemcaes, systemcdes. **MIT** for tv80. Faraday/Gaisler/ITC99 parts: unclear or GPL | most have a Wishbone bench (OpenCores `bench/`) | no | ethernet (wb+tx+rx), ac97 (bit_clk+wb), vga_lcd (pixel+wb), pci_bridge32 (pci+wb), mem_ctrl (clk+mc_clk), usb_funct (phy+wb) | RAMs are `generic_*ram` with vendor `ifdef`s (Xilinx/Altera/Artisan/Virage). The generic path infers flops. ORFS already has ethmac and aes, and LibreLane CI has aes_core |
| **OpenTitan IPs** | [lowRISC/opentitan](https://github.com/lowRISC/opentitan) | ~40 comportable IPs | ASAP7/Yosys/sv2v **[read from ICLAD26 reports]**: ascon 12.5k, aes (masked+GCM) 74k, kmac (masked) 117k cells. AES doc: 12–22 kGE unmasked AES-128, ~136 kGE masked **[read]**. uart/i2c/spi_host/hmac **[est]** 3–40k | SystemVerilog | Apache-2.0 **[read]** | DV is UVM/dvsim (heavy). Some IPs have Verilator `pre_dv` TBs | no | aes/kmac: `clk_i`+`clk_edn_i`. otbn: +`clk_otp_i`. usbdev: 48 MHz + `clk_aon_i` **[read hjson]**. spi_device: SCK domain. uart/i2c/spi_host/hmac are single-clock | Needs `prim`/`prim_generic`/`tlul` (+edn, lc_ctrl, keymgr pkgs). sv2v flows exist (`hw/ip/aes/pre_syn/syn_yosys.sh`, ICLAD26 `yosys_syn/`). Security countermeasures (sparse FSMs, `prim_buf`/`prim_flop` keep). Big IPs exceed 60k unless params are reduced (`SecMasking=0`) |
| **Small RISC-V cores** | see §2.4 | 9 | ~2 kGE (SERV) to 66 kGE (Ibex max) | Verilog / SV / VHDL / SpinalHDL-generated | ISC, BSD-3, MIT, Apache-2.0, Solderpad-0.51 (all permissive) **[read]** | yes, but most need a RISC-V GCC to build test programs | SERV only (`serv.core` fusesoc `sky130` target, OpenLANE 1) **[read]** | Hazard3 JTAG DTM (`tck`) + APB async bridge **[read]**. The rest are single-clock | Ibex/CV32E40P use clock-gating cells (`prim_clock_gating`, `cv32e40p_clock_gate`) and optional latch register files. VexRiscv needs sbt to generate Verilog. NEORV32 is VHDL (use GHDL or the `neorv32-verilog` netlist). PicoRV32 and Ibex are already heavily used (ORFS, LibreLane CI, CLOSER-Bench, ORFS-agent) |
| **VTR classic** | [VTR](https://github.com/verilog-to-routing/vtr-verilog-to-routing) `vtr_flow/benchmarks/verilog` | 22 | 182 – 122,695 FPGA primitives | Verilog (some Bluespec-generated) | MIT for tools, circuits "own terms". **16/22 files have no header** | none | no | all 1 clock | RAM/multiplier black boxes. **Avoid**. Exception: the ultraembedded extras (enet_core, mmc_core, uriscv_core) are **Apache-2.0**, and enet_core is 3-clock |
| **Koios 1.0/2.0, Kratos** | [Koios](https://arxiv.org/abs/2106.07087), [Kratos](https://arxiv.org/abs/2407.06033) | 19/40, 888 | 11.5K – 1.09M primitives | Verilog/SV/HLS | mixed (Xilinx HLS headers) / none | no | no | few | BRAM/DSP-centric. **Avoid** |
| **OpenABC-D** | [NYU-MLDA/OpenABC](https://github.com/NYU-MLDA/OpenABC) | 29 | 403 – 245K AIG ANDs (flops cut) | Verilog | repo BSD-3. Files: mixed permissive/LGPL/ISC/Apache, CMU-Spiral custom for dft/idft/fir/iir | **none** | no | ethernet 3, pci/vga/mem_ctrl/ac97 2 (the shipped SDC has only 1 clock) | Effectively IWLS'05 + secworks + ORFS designs. Overlaps ORFS |
| **CircuitNet 1/2** | [circuitnet.github.io](https://circuitnet.github.io) | 6 + 8 | 20K – 1.48M cells (28/14 nm commercial) | — | BSD-3 (data) | n/a | no | n/a | **No RTL shipped.** It is only a pointer to RISCY/zero-riscy/Vortex/NVDLA/OpenC910 upstream |
| **ITC'99** | [UT mirror](https://cerc.utexas.edu/itc99-benchmarks/bench.html) | 22 | ~45 gates – 98K gates | VHDL | **none stated** | no | no | 1 | License unclear |
| **EPFL combinational** | [lsils/benchmarks](https://github.com/lsils/benchmarks) (local) | 20 (+3 MtM) | 174 – 214,335 AIG ANDs **[measured from .aig headers]** | flat gate-level Verilog/VHDL/BLIF/AIG | MIT **[read]** | none (combinational, so equivalence can be checked with ABC `cec`) | no | none (no registers) | Machine-generated, deliberately unoptimised netlists with names like `pi000`/`po000`. No clock, so timing tasks need a register wrapper. Extreme IO counts (mem_ctrl 1204/1231, voter 1001 inputs) |
| **IWLS 2025 contest** | [alanminko/iwls2025-ls-contest](https://github.com/alanminko/iwls2025-ls-contest) (local) | 200 truth tables | 5–16 inputs, ≤77 outputs **[measured]** | `.truth` text only. The Verilog is "postponed", not released **[read]** | MIT | n/a | no | none | **Not usable** for PD. Only tiny combinational functions |
| **ISPD 2026 contest** | [ABKGroup/ISPD26-Contest](https://github.com/ABKGroup/ISPD26-Contest) (local) | 8 public + 4 hidden | 15k – 1.4M instances **[read]** | gate-level `.v`+`.def`+`.sdc` (ORFS aes, jpeg, ariane, bsg_chip) | BSD-3 (scripts). Benchmarks are a separate download | n/a (equivalence check) | **ASAP7 only** | single clock, ideal | Not SKY130 and the designs are ORFS's. **Its problem format is the useful part** for family D (see §2.6) |
| **ICLAD 2025 ASU Spec2Tapeout** | [repo](https://github.com/ICLAD-Hackathon/ASU-Spec2Tapeout-ICLAD25-Hackathon) (local) | 5 visible + hidden | 35 – 11,814 instances (sky130hd ORFS reference) **[read]** | YAML spec. Reference RTL only for p1 | **no LICENSE file** | iverilog TBs for all 5 | **sky130hd ORFS** `config.mk`+SDC (p1) | single clock | Tiny. Reference RTL is missing for p5–p9. Unlicensed, so it cannot be redistributed |
| **ICLAD 2025 NVIDIA (CVDP agentic)** | [repo](https://github.com/ICLAD-Hackathon/NVIDIA-ICLAD25-Hackathon) | 30 tasks | small (≤ few k cells, **[est]**) | SV | Apache-2.0 **[read]** | cocotb harness | no | 1 task: `clock_estimator` | RTL-editing tasks (AES/DES/BST/cache/FSM). Not PD |
| **ICLAD 2025 Qualcomm** | [repo](https://github.com/ICLAD-Hackathon/Qualcomm-LogicSynthesis-ICLAD25-Hackathon) | 15 buggy variants of one design | ORFS aes (Nangate45: 554 DFF + ~1.2k NAND2 …) | Verilog + Nangate45 netlists | **no top-level LICENSE**. The golden AES carries the ASICs.ws BSD notice | iverilog TB per variant | no (Nangate45) | single | A functional-ECO concept (netlist→RTL). Overlaps ORFS aes |
| **ICLAD 2026 NVIDIA** | [repo](https://github.com/ICLAD-Hackathon/ICLAD26-NVIDIA-Problems) (local) | 7 IPs | ASAP7 Yosys cells **[read]**: async_fifo 918, ascon 12.5k, sha512 28.9k, aes 74k, kmac 117k, NVDLA-small 590k | Verilog / SV | no top-level LICENSE. Per IP: async_fifo MIT ([dpretet](https://github.com/dpretet/async_fifo)), sha512 BSD-2 (secworks), OpenTitan Apache-2.0, NVDLA Open NVDLA License **[read]** | yes (iverilog/Verilator per IP) | no (ASAP7) | async_fifo (dual clock), aes/kmac (edn clock) | RTL-PPA optimisation tasks. **Its value is the packaged OpenTitan sv2v filelists and TBs** |
| **ICLAD 2026 ASU** | [repo](https://github.com/ICLAD-Hackathon/ICLAD26-ASU-Problems) (local) | 7 blocks | — | KLayout Python layout scripts | no LICENSE | — | ASAP7 | — | DRC repair of layout scripts. Not reusable |
| **secworks crypto cores** (added) | [github.com/secworks](https://github.com/secworks) (aes, sha256, sha512, chacha, blake2s, …) | ~20 | e.g. sha256 2,345 comb + 2,902 seq "cells" (README ASIC result). aes ~3.1k regs. sha512 28.9k ASAP7 cells (ICLAD26). FPGA 2–5k LUTs **[read]** | Verilog-2001 | BSD-2 **[read]** | yes: self-checking `tb_*.v` per module (iverilog) **[read]** | no | single clock. A 32-bit register API (key/block regs feeding multi-cycle cores) gives **natural multicycle/quasi-static paths** | Clean, Yosys-friendly, small, and **not used by any PD benchmark** I found |
| **alexforencich verilog-ethernet / -axis** (added) | [verilog-ethernet](https://github.com/alexforencich/verilog-ethernet), [verilog-axis](https://github.com/alexforencich/verilog-axis) | 98 RTL modules (ethernet) **[measured]** | 0.5k – ~30k cells **[est]** | Verilog-2001 | MIT **[read]** | cocotb TBs (39 Makefiles in ethernet/tb) **[measured]** | no | **eth_mac_1g_fifo: `logic_clk`, `rx_clk`, `tx_clk`** **[read]**, async FIFOs, PTP CDC | **Ships Vivado CDC constraint TCLs** (`syn/vivado/eth_mac_fifo.tcl`, `ptp_clock_cdc.tcl`, …). These are a ready reference for family-C answers. Repo is deprecated in favour of [fpganinja/taxi](https://github.com/fpganinja/taxi) (re-check its license). IDDR/ODDR have a `TARGET="GENERIC"` path |
| **PULP common_cells / APB peripherals** (added) | [common_cells](https://github.com/pulp-platform/common_cells), [apb_uart](https://github.com/pulp-platform/apb_uart) | dozens | small (0.1–5k cells, **[est]**) | SV | Solderpad-0.51 **[read]** | partial | no | `cdc_fifo_gray`, `cdc_2phase`, `cdc_4phase`, `cdc_reset_ctrlr` **[read]** | Good CDC building blocks. Wrapping them needs a top |
| **MIT-LL CEP** (added) | [mit-ll/CEP](https://github.com/mit-ll/CEP) | ~10 accelerators | small–mid **[est]** | Verilog / Chisel | **mixed** **[read `LICENSE.Components.md`]**: tiny_aes Apache-2.0, des3 ASICs.ws BSD, FIR/IIR (Spiral) BSD, DFT/IDFT **not included**, md5 LGPL-2.1, rsa/sha256 "LGPL-ish" | yes | no | single | Cherry-pick the BSD/Apache cores only |
| **Zero ASIC UMI** (added) | [zeroasiccorp/umi](https://github.com/zeroasiccorp/umi) | ~57 .v | small–mid **[est]** | Verilog | Apache-2.0 **[read]** | Python/switchboard TBs | no | async FIFOs via lambdalib | Depends on `lambdalib` |
| **ZipCPU wb2axip** (added) | [ZipCPU/wb2axip](https://github.com/ZipCPU/wb2axip) | ~60 bus bridges | small–mid **[est]** | Verilog | Apache-2.0 in all 62 RTL headers **[measured]**. Other ZipCPU repos (wbuart32 …) are **GPL-3** **[read]** | formal (SBY) | no | `afifo`, `axidouble` | Avoid the GPL ZipCPU repos |
| **IHP Open DesignLib** (added) | [IHP-GmbH/IHP-Open-DesignLib](https://github.com/IHP-GmbH/IHP-Open-DesignLib) | tapeout submodules 2023–2025 | — | Verilog/analog | Apache-2.0 (index repo) **[read]** | varies | LibreLane-style for **SG13G2**, not SKY130 | varies | Submodules not fetched. Worth a second pass as a non-SKY130 source of LibreLane-ready digital designs |
| **LLM-for-EDA PD benchmarks** | see §2.7 | | | | | | | | |

---

## 2. Details per pool

### 2.1 Open MPW / chipIgnite (Caravel user projects)

This section comes from a delegated sub-survey. Its working files are in `ext_pools/mpw/` (`slots.tsv`, `analysis2.tsv`, `cells.tsv`). I re-checked the slot counts myself.

**Archive status**
- The Efabless platform pages are gone.
- **Google keeps a full mirror of every Open MPW slot** at [foss-eda-tools.googlesource.com/third_party/shuttle/](https://foss-eda-tools.googlesource.com/third_party/shuttle/):
  - `sky130/mpw-001…008`, 40 slots each, **320 slots**. I re-counted these from the gitiles index on 2026-12-18 **[measured]**.
  - `gf180mcu/mpw-000` (40), `mpw-001` (40, mirrors empty), `mpw-18h1` (4).
- Each mirror is a full snapshot: RTL, `openlane/` configs, GDS/LEF, precheck logs, and often committed OL reports.
- 164/320 slots have an `info.yaml` with the original `git_url`. Link rot is real: 2 of 8 spot-checked GitHub URLs now return 404.
- Google's own figures are "8 SKY130 shuttles + GF180 test run, 40 slots each, 360 designs from >600 submissions" ([Google OSS blog, Nov 2023](https://opensource.googleblog.com/2023/11/open-source-pdks-joining-linux-foundation-chips-alliance.html)). No Google-sponsored SKY130 MPW-9 was found.
- Paid chipIgnite projects are **not** indexed anywhere public.
- ChipFoundry ([github.com/chipfoundry](https://github.com/chipfoundry), 134 repos) maintains the `caravel_user_project` template but lists no past projects.
- No ML or benchmark dataset paper harvesting these repos was found. That is unverified absence, not proof.

**Measured on the 320 SKY130 slots** [sub-agent, heuristic classification]:

| property | value |
|---|---|
| Domain | ≈195 clearly digital, 69 analog, 8 mixed, 48 ambiguous (mostly digital under the template name), so **~75–80% digital** |
| Flow configs | OpenLane 1 only: `config.tcl` in 251 repos and `config.json` in 133 (counted over 360 incl. GF180). **No OL2/LibreLane `config.yaml`** |
| Own DV beyond the template | 166/320, mostly Caravel-level C-firmware + iverilog. cocotb in only 2 |
| SDC committed | 101/320 |
| SRAM | ≥48 commit `sky130_sram_*` (OpenRAM). ≥13 commit DFFRAM/DFFRF (lower bounds) |
| Hardened-macro size | 265 macros with OL1 report CSVs: **median 4.6K cells, IQR 1.4K–10.9K. 232/265 are in 0.3K–60K, 9 are >60K**. Median clock period 10 ns (mostly the template default) |
| Hierarchy | 85 slots harden one macro, 28 harden ≥3 |
| Clocking | every design inherits `wb_clk_i` + `user_clock2` + 128 LA pins. Real CDC only where it is used (e.g. YiFive's async SDRAM clock) |

**Licensing**
- The precheck required an *approved* OSS license (Apache/MIT/BSD/GPL/LGPL/CC-BY/CC0/ISC, …) plus SPDX headers. It prohibited NC/ND/AGPL/EUPL ([efabless/mpw_precheck](https://github.com/efabless/mpw_precheck), `checks/license_check`).
- Apache-2.0 was **not** mandatory.
- Root `LICENSE` counts across SKY130 slots:

  | license | slots |
  |---|---:|
  | Apache-2.0 | 299 |
  | MIT | 11 |
  | LGPL-2.1 | 4 |
  | LGPL-3 | 1 |
  | GPL-3 | 1 |
  | BSD-3 | 1 |
  | **CC-BY-NC-SA** | 1 (analog) |
  | none | 2 |

- Vendored IP can differ from the root license. For example, Microwatt's core is CC-BY-4.0 inside an Apache-2.0 wrapper.

**Concrete digital candidates** (cell counts from committed OL1 reports, licenses read by the sub-agent):

| project (mpw/slot) | repo | license | cells | notes |
|---|---|---|---|---|
| YONGA LZ4 decoder (2/010) | [yongatek/caravel_yonga-lz4-decoder](https://github.com/yongatek/caravel_yonga-lz4-decoder) | Apache-2.0 | 7,465 @20 ns | no SRAM |
| Wishbone CAN (2/002) | [zaellis/caravel_user_project](https://github.com/zaellis/caravel_user_project) | Apache-2.0 | 28,710 @10 ns | no SRAM |
| Sudoku accelerator (3/029) | [anall/sudoku-accelerator-caravel](https://github.com/anall/sudoku-accelerator-caravel) | Apache-2.0 | 35,482 @40 ns | no SRAM |
| Crypto accel v2, AES/SHA+VGA (3/005) | [asinghani/crypto-accelerator-chip-v2](https://github.com/asinghani/crypto-accelerator-chip-v2) | Apache-2.0 | 40,173 @38 ns | no SRAM |
| YiFive SCR1 SoC (2/007) | [dineshannayya/yifive_r0](https://github.com/dineshannayya/yifive_r0) | Apache-2.0 | core 26.6K, SDRAM ctl 7.1K, SPI 7.6K, UART/I2C 3.6K | **async SDRAM clock**, 12 macros |
| Riscduino (5/013) | [dineshannayya/riscduino](https://github.com/dineshannayya/riscduino) | Apache-2.0 | blocks 0.9K–47K (qspim 8.1K, pinmux 6.1K) | OpenRAM 2 KB; OL tool hacks |
| qf105 Lanai MCU (5/023) | mirror only | Apache-2.0 | CPU 23.5K, flash ctl 7.9K, fabric 3.3K | Bluespec-generated, OpenRAM |
| Kasirga K0 (4/039) | mirror only (GitHub 404) | Apache-2.0 | 16,887 @50 ns | OpenRAM |
| AXI DMA, SpinalHDL (2/001) | mirror only (GitHub 404) | Apache-2.0 | 30,693 @17 ns | no SRAM |
| Subservient/SERV (2/028) | [klasnordmark/caravel_subservient](https://github.com/klasnordmark/caravel_subservient) | Apache-2.0 | small | external SRAM port |
| Microwatt, SoomRV | [microwatt-mpw5](https://github.com/antonblanchard/microwatt-mpw5), [SoomRV](https://github.com/mathis-s/SoomRV) | CC-BY-4.0 core / MIT | >60K [est] | too big, macros |

**Caveats**
- Every OL1 config needs a port to LibreLane 3.
- Tasks should use a **single hardened macro** (not the `user_project_wrapper`) with Caravel-free tests, which you will mostly have to write.
- Committed reports can be stale.
- Pass/fail of the tapeout precheck was not parsed.

**Upside**
- It is **SKY130-native**, sized right, and **not used by any PD benchmark** surveyed.
- The `user_project_wrapper` (fixed 2.92×3.52 mm area, fixed pin positions, fixed power-ring template) is a ready-made spec for family E pin and power tasks.

### 2.2 IWLS 2005

Source: the IWLS'05 slide deck mirrored at CVUT ([IWLS2005.pdf](https://ddd.fit.cvut.cz/www/prj/Benchmarks/IWLS2005.pdf)), slide 4 "OpenCores Benchmarks". Counts are total cells after a quick Cadence RTL Compiler map to a 180 nm library, which is the mapping the IWLS page itself states ([iwls.org](https://iwls.org/iwls2005/benchmarks.html)). **[read]**

| design | seq | total cells (180 nm) | clocks (top ports, **[measured]** by grep of freecores RTL) | header license **[read]** | overlap with excluded pools |
|---|---:|---:|---|---|---|
| steppermotordrive | 25 | 226 | 1 | – | |
| ss_pcm | 87 | 470 | 1 | Usselmann (permissive) | |
| usb_phy | 98 | 546 | 1 | Usselmann | |
| sasc | 117 | 549 | 1 | Usselmann | |
| simple_spi | 132 | 821 | 1 | Herveille (permissive) | |
| i2c | 128 | 1,142 | 1 (wb) | Herveille | |
| pci_spoci_ctrl | 60 | 1,267 | 1 | LGPL (pci) | |
| des_area | 64 | 3,132 | 1 | Usselmann | |
| spi | 229 | 3,227 | 1 (wb) | LGPL | ORFS has a *different* spi |
| systemcdes | 190 | 3,322 | 1 | LGPL | |
| wb_dma | 563 | 3,389 | 1 | Usselmann | |
| des3_area | 128 | 4,881 | 1 | Usselmann | |
| tv80 | 359 | 7,161 | 1 | MIT | |
| systemcaes | 670 | 7,959 | 1 | LGPL | |
| mem_ctrl | 1,083 | 11,440 | **2** (`clk_i`, `mc_clk_i`) | Usselmann | |
| ac97_ctrl | 2,199 | 11,855 | **2** (`clk_i`, `bit_clk_pad_i`) | Usselmann | |
| usb_funct | 1,746 | 12,808 | **2** (USB2 function core, `phy_clk`+`clk_i` **[est from core docs]**) | Usselmann | LibreLane CI `usb` is a different core |
| pci_bridge32 | 3,359 | 16,816 | **2** (`pci_clk_i`, `wb_clk_i`) | LGPL | |
| aes_core | 530 | 20,795 | 1 | Usselmann | **ORFS aes, LibreLane CI aes_core, ISPD26, Qualcomm ICLAD** |
| wb_conmax | 770 | 29,034 | 1 | Usselmann | |
| ethernet | 10,544 | 46,771 | **3** (`wb_clk_i`, `mtx_clk_pad_i`, `mrx_clk_pad_i`) | LGPL | **ORFS ethmac**, PDAgent-Bench |
| des_perf | 8,808 | 98,341 | 1 | Usselmann | too big |
| vga_lcd | 17,079 | 124,031 | **2** (`wb_clk_i`, `clk_p_i`) | Herveille | too big as-is (line-buffer FIFOs in flops), PDAgent-Bench |

Getting the files:
- The full archive (RTL plus 180 nm netlists in Verilog and OpenAccess) is `IWLS_2005_benchmarks_V_1.0.tgz`, 218 MB, at [Berkeley](https://people.eecs.berkeley.edu/~alanmi/benchmarks/iwls2005/) **[read: HTTP HEAD]**.
- The freecores GitHub mirrors (`freecores/<name>`) hold the original OpenCores trees, including `bench/` testbenches **[measured: shallow clones]**.

Size in SKY130 **[est]**: expect roughly 0.7–1.5× the 180 nm cell counts, since the cell libraries are of similar richness.

RAM-heavy designs (ethernet, vga_lcd, pci) blow up when their RAMs are flop-inferred. You could instead bind them to DFFRAM/OpenRAM, but that changes the RTL, so it is not allowed in our setting.

### 2.3 OpenTitan

- License: Apache-2.0 (`LICENSE` read in the ICLAD26 copy at commit 302816108a).
- Stand-alone synthesis is known to work with Yosys+sv2v:
  - OpenTitan's own `hw/ip/aes/pre_syn/syn_yosys.sh` (lowRISC "lr_synth", Nangate45).
  - ICLAD26 NVIDIA packaged `yosys_syn/` flows for aes, ascon, kmac and prim, with ASAP7 results checked in **[read]**.
- yosys-slang lists OpenTitan as parseable. I did not run it.
- Measured sizes, read from ICLAD26 `syn_results/*_synth_stat.txt` (ASAP7, Yosys, flattened):

  | IP | cells | area (µm²) |
  |---|---:|---:|
  | ascon | 12,488 | 1,772 |
  | aes (`SecMasking=1`, GCM) | 74,034 | 9,918 |
  | kmac (masked) | 116,671 | 14,763 |

- The AES doc states 12–22 kGE for an unmasked AES-128-only core and ~136 kGE for the full masked unit **[read]**.
- For SKY130 the masked aes and kmac are above the 60k-cell target. With `SecMasking=0` and a reduced config they should fall to ~15–30k cells **[est]**. That is a parameter choice the benchmark author freezes, not an agent RTL edit.
- Clocking, read from each IP's `data/<ip>.hjson` `clocking:` list on OpenTitan master, fetched 2026-12-18 **[read]**:

  | IP | clocks |
  |---|---|
  | uart | `clk_i` |
  | i2c | `clk_i` |
  | spi_host | `clk_i` |
  | hmac | `clk_i` |
  | aes | `clk_i` + `clk_edn_i` |
  | kmac | `clk_i` + `clk_edn_i` |
  | usbdev | `clk_i` (48 MHz) + `clk_aon_i` |
  | otbn | `clk_i` + `clk_edn_i` + `clk_otp_i` |
  | spi_device | `clk_i` + `scan_clk_i` |

  - spi_device also clocks logic from the SPI SCK pin internally **[est, from design docs]**.
  - aes and kmac cross the EDN domain through `prim_sync_reqack` **[read in RTL]**.
  - Shadow resets (`rst_shadowed_ni`) give reset-domain variety.
- Caveats:
  - Large dependency fan-out (prim, prim_generic, tlul, plus edn/lc_ctrl/keymgr packages).
  - Register tops are pre-generated (`*_reg_top.sv`).
  - Hardening primitives (`prim_flop`, `prim_buf` with keep) are fine for P&R.
  - The UVM DV environment is not runnable with iverilog. Simple Verilator `pre_dv` TBs exist only for some IPs (aes, ascon, kmac-reduced, prim).
- Overlap: OpenTitan KMAC is a SiliconBench case study, and ICLAD26 uses aes, ascon and kmac.

### 2.4 Small RISC-V cores

Licenses were read from the shallow clones in `ext_pools/rv/`.

| core | URL | license | HDL | published size | SKY130 / TB notes |
|---|---|---|---|---|---|
| SERV | [olofk/serv](https://github.com/olofk/serv) | ISC | Verilog | **2.1 kGE**; 125–239 LUT **[read README]** | fusesoc `sky130` target with OpenLANE 1 (`serv.core`, `.github/workflows/openlane.yml`). `servant` SoC TB (needs firmware hex). RF in RAM, ~1–3k cells with flop RF **[est]** |
| PicoRV32 | [YosysHQ/picorv32](https://github.com/YosysHQ/picorv32) | ISC | Verilog | 750–2,000 LUT (Xilinx 7) **[read]**. 27.6k instances on sky130hd per CLOSER-Bench | `testbench_ez.v` runs without a toolchain. **Overlap**: ORFS, LibreLane CI (`picorv32a`), CLOSER-Bench |
| darkriscv | [darklife/darkriscv](https://github.com/darklife/darkriscv) | BSD-3 | Verilog | 850–1,500 LUT6 **[read]** | `sim/darksimv.v` + prebuilt `src/darksocv.mem` **[read]**. ~4–8k cells **[est]** |
| FemtoRV32 | [BrunoLevy/learn-fpga](https://github.com/BrunoLevy/learn-fpga) `FemtoRV/RTL` | BSD-3 | Verilog | ~0.4–1.5k LUT by variant **[est]** | `femtosoc_bench.v` |
| VexRiscv | [SpinalHDL/VexRiscv](https://github.com/SpinalHDL/VexRiscv) | MIT | SpinalHDL → Verilog | 504–1,418 LUT (Artix-7) across configs **[read]** | **No generated `.v` in the repo** **[measured]**, so it needs a one-time sbt run. Generated Verilog is flat and machine-named |
| Hazard3 | [Wren6991/Hazard3](https://github.com/Wren6991/Hazard3) | Apache-2.0 | Verilog-2005 | not published; ~10–25k cells for RV32IMAC **[est]** | **JTAG DTM (`tck`) + `hazard3_apb_async_bridge` (`clk_src`/`clk_dst`)** **[read]**, a genuine CDC. Sim tests need a RISC-V GCC. Same core as RP2350 |
| NEORV32 | [stnolting/neorv32](https://github.com/stnolting/neorv32) (+ [neorv32-verilog](https://github.com/stnolting/neorv32-verilog)) | BSD-3 | **VHDL** | ~1–3k LUT core-only **[est]** | Use LibreLane `VHDL_FILES` (ghdl plugin) or the GHDL-converted Verilog. IMEM/DMEM are inferred RAM |
| Ibex | [lowRISC/ibex](https://github.com/lowRISC/ibex) | Apache-2.0 | SV | Yosys **16.85 / 26.60 / 32.48 / 66.02 kGE** (micro / small / maxperf / maxperf-pmp-bmfull) **[read README]** | `prim_clock_gating` and latch RF by default in the Yosys flow (switch to the FF RF). **Heavy overlap**: ORFS `ibex_sv`, ORFS-agent, CLOSER-Bench, PostEDA |
| CV32E40P | [openhwgroup/cv32e40p](https://github.com/openhwgroup/cv32e40p) | Solderpad-0.51 | SV | ~40–70 kGE w/o FPU **[est]** | `cv32e40p_clock_gate` must map to `sky130_fd_sc_hd__dlclkp`. Optional latch RF. Verification is in `core-v-verif` (heavy). The FPU vendor tree pulls in an E906 FDSU |
| biriscv (added) | [ultraembedded/biriscv](https://github.com/ultraembedded/biriscv) | Apache-2.0 | Verilog | not published (dual-issue RV32IM) ~20–40k cells **[est]** | Has a TB (`tb/`). TCM/cache variants need RAM. `biriscv_xilinx_2r1w.v` is an optional Xilinx RF |

### 2.5 VTR / Koios / OpenABC-D / CircuitNet

This section comes from a delegated sub-survey. Its clones are in `ext_pools/vtr/repo` and `ext_pools/openabc/repo`. Tags: [M] measured in the clones, [R] read, [E] estimated.

| pool | URL | # | size (unit) | HDL | license | TB | multi-clock | caveats |
|---|---|---|---|---|---|---|---|---|
| **VTR classic** `vtr_flow/benchmarks/verilog` | [VTR](https://github.com/verilog-to-routing/vtr-verilog-to-routing) | 22 [M] | 182 (stereovision3) – 122,695 (mcml) FPGA netlist primitives (golden_results, k6_frac_N10_mem32K_40nm) [M] | Verilog-2001 (mk* are Bluespec-generated, LU* are generated) | VTR `LICENSE.md` says circuits have "own individual terms". **16/22 files have no license header** [M]. or1200 and arm_core are LGPL | none | all 1 clock [M] | `single_port_ram`/`dual_port_ram` black boxes, hard multipliers, stub modules. **Avoid** |
| **VTR extras** (`freecores/`, `ultraembedded/`, …) | same | ~50 [M] | unpublished | Verilog/SV | Mixed. **enet_core, mmc_core, uriscv_core are Apache-2.0** (ultraembedded). ethmac/spi/8051/xtea/usb_uart LGPL. soc_core GPL. fx68k GPL-3 [M] | rare | **enet_core** (clk_i + MII rx/tx clocks, explicit CDC modules). usb_uart_core (ULPI 60 MHz + clk_i). ethmac (3) [M] | enet_core/mmc_core have behavioral 1K×32 RAMs, so reduce `ADDR_W` |
| **MCNC / Titan** | VTR docs | 20 / 23–25 | MCNC 0.7–4.9K, Titan 23K–7.6M primitives [R] | BLIF only | n/a | no | n/a | **Avoid**: no RTL |
| **Koios 1.0 / 2.0** | [arXiv 2106.07087](https://arxiv.org/abs/2106.07087); TCAD'23 | 19 / 40 [R] | 11.5K–1.09M primitives [R]. Even "no hard block" variants have 21–232 BRAMs [M] | Verilog/SV, some HLS | "same as VTR", but several files carry **Xilinx Vivado HLS copyright** [M] | no | tpu_like, conv_layer, eltwise_layer have 2 clocks [M] | **Avoid**: BRAM/DSP-centric |
| **Kratos** | [arXiv 2407.06033](https://arxiv.org/abs/2407.06033) | 888 generated | parametric | SV generator | **no LICENSE** [M] | no | 1 | **Avoid** |
| **OpenABC-D** | [NYU-MLDA/OpenABC](https://github.com/NYU-MLDA/OpenABC) | 29 IPs [M] | AIG ANDs (flops cut) [M]: ss_pcm 403, usb_phy 487, sasc 613, simple_spi 930, i2c 1.2K, spi 4.2K, fir 4.6K, wb_dma 4.6K, des3_area 5.0K, iir 7.0K, tv80 11.3K, ac97_ctrl 11.5K, sha256 15.8K, mem_ctrl 18.1K, dynamic_node 18.1K, pci 19.5K, aes 28.9K, fpu 29.6K, aes_secworks 40.8K, aes_xcrypt 45.8K, wb_conmax 47.8K, tinyRocket 52.3K, ethernet 67.2K, bp_be 82.5K, picosoc 82.9K, vga_lcd 105K, jpeg 115K, idft 242K, dft 245K | Verilog | repo BSD-3. Per-file [M]: OpenCores permissive / LGPL (ethernet, pci, spi) / BSD (secworks, dynamic_node, bp_be) / Apache (aes_xcrypt) / ISC (picosoc) / MIT (tv80) / **CMU Spiral custom (dft, idft, fir, iir), flag** | **none** | ethernet 3, pci 2, vga_lcd 2, mem_ctrl 2, ac97 2 [M]. **Its shipped SDC defines only one clock** [M] | Essentially IWLS'05 plus ORFS plus secworks. Overlaps ORFS (aes, jpeg, dynamic_node, tinyRocket, bp_be, ethmac) |
| **CircuitNet N28 / N14** | [circuitnet.github.io](https://circuitnet.github.io), [arXiv 2208.01040](https://arxiv.org/abs/2208.01040) | 6 / 8 [R] | N28 20.4–61.7K cells (RISCY, RISCY-FPU, zero-riscy variants). N14 36K–1.48M (zero-riscy, RISCY, Vortex, NVDLA, OpenC910) [R] | — | BSD-3 for the dataset | n/a | n/a | **No RTL shipped**, only features and sanitized LEF/DEF on commercial 28/14 nm. The design list just points back to upstream ibex/cv32e40p/Vortex/OpenC910/NVDLA |
| **ITC'99** | [UT mirror](https://cerc.utexas.edu/itc99-benchmarks/bench.html) | 22 | 45 gates up to ~98K gates; EDALearn: b14 19.7K, b17 30.6K, b20/21 38K, b22 57K cells [R] | VHDL | **none stated** | no | 1 [E] | Generic. License unclear |
| **ISCAS'89** | academic mirrors | 31 [E] | up to ~20K gates (s38584) [E] | `.bench` | none | no | 1 | **Avoid**: no RTL |
| EDALearn / ChiPBench / HighTide | [EDALearn](https://github.com/panjingyu/EDALearn), [ChiPBench](https://github.com/ZhaojieTu/ChiPBench), [HighTide](https://github.com/VLSIDA/HighTide) | — | EDALearn 363–998K cells. HighTide 17K–1.5M (small ones: Minimax 17K, LiteEth 17K, SHA3 19K, LiteDRAM 23K, Ternip 46K) [R] | — | EDALearn none detected. ChiPBench BSD-3. HighTide NOASSERTION [M] | — | — | HighTide ships SKY130 configs plus SDC/macros (ORFS-based) |

A sizing rule of thumb from the sub-agent: SKY130 cells ≈ AIG/2–3 + #FF [E].

### 2.6 Local copies: ISPD26 and ICLAD

**ISPD26 contest**
- Repo: [ABKGroup/ISPD26-Contest](https://github.com/ABKGroup/ISPD26-Contest) (BSD-3; benchmarks are a separate download from [vlsicad.ucsd.edu](https://vlsicad.ucsd.edu/ISPD26-Contest/ispd26.html)).
- Task: post-placement buffering and gate sizing on **ASAP7** 7.5T multi-VT.
- Inputs are `contest.v` (a debuffered netlist), `contest.def` (post-detailed-placement, with fixed IOs/macros/PDN/blockages) and `contest.sdc`.
- Outputs are a modified `.v` and `.def` plus a `.changelist`.
- Evaluation pipeline: `checkPlacement` → equivalence check → global route → OpenSTA.
- Score terms: TNS, power, slew/cap/fanout violations, GR overflow, runtime and displacement.
- Benchmarks **[read, contest PDF §4]**:

  | benchmark | instances | TCP (ps) | util | notes |
  |---|---:|---:|---:|---|
  | AES | 15k | 250 | 0.4 | |
  | JPEG | 50k | 350 | 0.7 | |
  | AR37 (ariane) | 100k | 900 | 0.3 | macros |
  | AES_v2 | 15k | 200 | 0.4 | placement blockages |
  | JPEG_v2 | 50k | 450 | 0.65 | placement blockages |
  | AR37_v2 | 100k | 950 | 0.45 | macros, placement blockages |
  | BSG_CHIP | 900k | 1200 | 0.3 | macros |
  | BSG_CHIP_v2 | 1.4M | 1300 | 0.5 | macros, placement blockages |

  There are also 4 hidden cases (ariane_h1/h2, bsg_chip_h1/h2).
- Final results: 13 submissions. The OpenROAD `repair_timing` baseline scored 1107.55 versus 1438.06 for the winner **[read README]**.
- **Not SKY130, and every design comes from ORFS.** Reusable as **a task-format template for family D**: a frozen placed DEF, an allowed-edit whitelist (buffer/inverter insertion plus sizing only), a changelist, an equivalence check, and a displacement penalty. It also shows a calibrated "OpenROAD default" baseline to score against.

**IWLS 2025 LS contest**
- Repo: [alanminko/iwls2025-ls-contest](https://github.com/alanminko/iwls2025-ls-contest) (MIT).
- 200 `.truth` multi-output functions with 5–16 inputs and up to 77 outputs **[measured]**. They are AIG-minimisation targets.
- The Verilog sources were deliberately withheld **[read]**.
- **Not useful.**

**EPFL**
- Repo: [lsils/benchmarks](https://github.com/lsils/benchmarks) (MIT).
- AND-node counts from the `.aig` headers **[measured]**:

  | arithmetic | ANDs | random/control | ANDs |
  |---|---:|---|---:|
  | adder | 1,020 | ctrl | 174 |
  | bar | 3,336 | router | 257 |
  | div | 57,247 | int2float | 260 |
  | hyp | 214,335 | dec | 304 |
  | log2 | 32,060 | cavlc | 693 |
  | max | 2,865 | priority | 978 |
  | multiplier | 27,062 | i2c | 1,342 |
  | sin | 5,416 | arbiter | 11,839 |
  | sqrt | 24,618 | voter | 13,758 |
  | square | 18,484 | mem_ctrl | 46,836 |

- After SKY130 mapping, expect roughly 0.3–0.6× the AND count in cells **[est]**.
- Combinational only; the deep ones are div (867 LUT levels), sqrt and hyp. Useful for **B (area/congestion)** and **E (pin-limited: mem_ctrl 1204 in/1231 out, voter 1001 in)** when wrapped with IO registers.

**ICLAD 2025 / 2026**

| problem set | PDK / format | designs | reusable? |
|---|---|---|---|
| **ASU Spec2Tapeout '25** | **SKY130HD**, ORFS. YAML spec → RTL + SDC + `6_final.odb`, scored by iverilog TB + `report_metrics.tcl` metrics vs. JSON targets | seq_detector (35 inst, 1.1 ns), dot_product (2,782 inst, 4.5 ns), exp_fixed_point (924, 4.5 ns), fp16_multiplier (765, 9 ns), fir_filter (11,814 inst, 8 ns, reference WNS −0.166 ns) **[read]** | **No LICENSE file** and only p1 has reference RTL, so it is not redistributable without permission. Its metric-JSON format is a nice template |
| **NVIDIA '25** | CVDP agentic (30 tasks, Apache-2.0) | RTL edit/debug | no |
| **Qualcomm '25** | Nangate45. Functional-ECO "reverse-engineer buggy RTL from netlist", 15 AES variants | — | Concept only (ORFS aes, Nangate45) |
| **NVIDIA '26** | ASAP7 Yosys RTL-PPA rewriting | async_fifo, sha512, NVDLA, OpenTitan aes/ascon/kmac/prim | **Indirectly.** It provides ready sv2v filelists, TBs and ASAP7 size data for OpenTitan IPs. async_fifo (MIT, dual-clock, 918 cells) and sha512 (BSD-2) are good SKY130 candidates in their own right |
| **ASU '26** | ASAP7 KLayout Python DRC repair, 7 blocks | — | no |
| **NXP '26** | SoC RTL generation (not cloned locally) | — | no |

### 2.7 Designs used by LLM-for-EDA PD benchmarks

This section comes from a delegated web sub-survey. The papers and repos were read by the sub-agent; I did not re-verify every row.

| benchmark | URL | flow / PDK | designs | public? |
|---|---|---|---|---|
| **CLOSER-Bench** (ICT-CAS, Jul 2026) | [arXiv 2607.16632](https://arxiv.org/abs/2607.16632) | ORFS 26Q3, **sky130hd**, Harbor harness | Own "firdma" (FIR + AXI-Lite + DMA + 512-entry SRAM macro, ~23.8k cells). Flow audit on gcd (751 inst), PicoRV32 (27.6k), Chameleon (493k). Pilot: PicoRV32, Vortex, PULP AXI dw-converter, Ibex | no (future) |
| **SiliconBench v1.0** (HKUST, Dec 2026) | [arXiv 2612.20526](https://arxiv.org/abs/2612.20526) | Yosys+Slang/OpenSTA/OpenROAD; Nangate45 + IHP SG13G2 | 30 SV repos (unnamed). Case studies: OpenTitan KMAC, Corundum, BlackParrot, PULP Ara | project page only |
| **Build-A-Chip-Bench** (ChipAgents+NVIDIA, Oct 2026) | [chipagents.ai](https://chipagents.ai/research/build-a-chip-bench) | Yosys+OpenROAD, Nangate45 | Qwen3-0.6B INT4 inference ASIC (25 SRAM macros) | no |
| **ICLAD'25 Spec2Tapeout** | [repo](https://github.com/ICLAD-Hackathon/ASU-Spec2Tapeout-ICLAD25-Hackathon) | ORFS sky130hd | seq_detector, dot_product, exp, fp16 mult, FIR | yes (no license) |
| **PDAgent-Bench** (Jun 2026) | [arXiv 2606.17253](https://arxiv.org/abs/2606.17253), [repo](https://github.com/fenggev56/PDAGENT-BENCH) | Innovus/ICC2 TSMC28. Open subset: OpenROAD Nangate45. 22 SKY130 analog circuits | TinyRISCV, OpenC910, systolic array, AES-256, NVDLA, UART, OpenCores Ethernet MAC, ariane133/81, bp_be/fe, swerv, VeriGPU, vga_lcd | partial |
| **PostEDA-Bench** (UMN, May 2026) | [arXiv 2605.06936](https://arxiv.org/abs/2605.06936) | ORFS **ASAP7** + DC/Innovus | RTLLM v2 / VerilogEval-Human / OpenCores (>300 cells, 301–95k, avg 16.5k). ORFS gcd/aes/ibex/jpeg/riscv | "upon acceptance" |
| **TicTacBench** (NUDT, Sep 2026) | [arXiv 2609.23363](https://arxiv.org/abs/2609.23363) | **LibreLane**, PDK not named | 25 RTLLM 2.0 / RTL-OPT modules + 5 derived. 0.2k–69k cells. **The agent edits RTL** | anon repo |
| **IC-Atlas** (HKU, Nov 2026) | [arXiv 2612.04375](https://arxiv.org/abs/2612.04375) | Yosys+OpenROAD+KLayout, **SKY130**, Harbor | 24 digital + 9 analog (unnamed; JPEG example) | no |
| **ORFS-agent** (UCSD, 2025) | [arXiv 2506.08332](https://arxiv.org/abs/2506.08332), [repo](https://github.com/ABKGroup/ORFS-Agent) | ORFS sky130hd + asap7 | ORFS ibex (20.9k), aes (18.3k), jpeg (65.7k) | yes, BSD-3 |
| **AuDoPEDA** (UCSD, Jan 2026) | [arXiv 2601.06268](https://arxiv.org/abs/2601.06268) | ORFS asap7/sky130hd/nangate45 | ORFS aes/ibex/jpeg; bp_fe, ariane133/136, swerv | docker only |
| **ASIC-Agent-Bench** (AUC, 2025) | [arXiv 2508.15940](https://arxiv.org/abs/2508.15940) | OpenLane 2 + Caravel | 20 tasks (NN accel, RISC-V, AES, matmul, FPU, UART, …) | repo 404 |
| **HighTide** (UCSC, Jun 2026; design suite) | [arXiv 2606.04126](https://arxiv.org/abs/2606.04126), [repo](https://github.com/VLSIDA/HighTide) | bazel-orfs; asap7/nangate45/sky130 | 16 designs, 17k–1.5M cells (Snitch, Gemmini, NVDLA parts, BlackParrot, Nyuzi, Vortex, FlooNoC, LiteX PCIe/DRAM/Eth, SHA3, …) | yes, mixed |

How much each design family is already used:
- **ORFS gcd/aes/ibex/jpeg are by far the most reused.** sky130hd ibex/aes/jpeg is exactly ORFS-agent's setup.
- The next tier is PicoRV32, Ibex, Vortex, BlackParrot, NVDLA, the ORFS ariane/bp/swerv designs, and OpenCores ethmac/vga_lcd.
- **Nothing I found uses** these as PD targets:
  - secworks cores
  - verilog-ethernet
  - IWLS'05 ac97/mem_ctrl/pci/wb_conmax/usb_funct/tv80
  - Hazard3, SERV, darkriscv, FemtoRV
  - OpenTitan uart/i2c/spi_* (only KMAC and AES appear elsewhere)
  - EPFL netlists

---

## 3. Recommendations

### 3.1 Which pools are worth using

| tier | pools | why |
|---|---|---|
| **Primary** | **IWLS'05 / OpenCores mid-size** (via freecores mirrors) | Sized right (0.5–30K cells). Permissive Usselmann/Herveille/MIT headers on most files; LGPL on a few (redistribution is fine if notices and source are kept). Real multi-clock designs, OpenCores `bench/` TBs, unused by PD benchmarks except ethmac, aes and vga_lcd |
| **Primary** | **secworks cores** | BSD-2, Verilog-2001 that Yosys parses natively, a self-checking iverilog TB per core, 3–30K cells, unused by PD benchmarks |
| **Primary** | **verilog-ethernet / verilog-axis** | MIT, cocotb TBs, true 3-clock CDC designs, and **shipped Vivado CDC constraints** to derive family-C ground truth from |
| **Primary** | **small RISC-V cores** (SERV, darkriscv, FemtoRV, Hazard3, VexRiscv-generated, biriscv) | All permissive. Real CPU timing paths |
| **Primary** | **Open MPW slots** (Google mirror) | SKY130-native, ~200 digital designs, mostly Apache-2.0, median 4.6K cells per macro. Not used by any PD benchmark. **Cost**: OL1→LibreLane 3 port, per-macro extraction, mostly no standalone TB, SRAM macros in ~15% of slots. Mine the 0.3–60K no-SRAM single macros from `cells.tsv` |
| **Secondary** | **OpenTitan** | Apache-2.0, but SystemVerilog with a deep dependency fan-out. Use uart, i2c, spi_host, hmac, ascon and an unmasked aes. Validate `USE_SLANG` (or pre-run sv2v once and freeze the Verilog) before committing |
| **Secondary** | ultraembedded enet_core / uriscv_core (Apache-2.0), PULP common_cells CDC (Solderpad), wb2axip (Apache), UMI (Apache), MIT-LL CEP (only its BSD/Apache cores) | Fill specific gaps |
| **Avoid** | VTR classic, Koios, Kratos, MCNC, Titan, ISCAS | Unlicensed or FPGA-primitive-bound, or no RTL |
| **Avoid** | CircuitNet | Ships no RTL; take the upstream cores directly |
| **Avoid** | IWLS 2025 | Truth tables only |
| **Avoid** | ICLAD '25/'26 ASU problems | Unlicensed or ASAP7-only |

### 3.2 Pools mapped to task families

**A: signoff closure at spec clock/die across corners**
- secworks sha256 (~5K), aes, chacha, blake2s, sha512 (~25–30K [est])
- tv80 (MIT, 7K)
- systemcaes (LGPL)
- des3_area
- darkriscv, FemtoRV, Hazard3, VexRiscv
- OpenTitan ascon (12.5K ASAP7 cells), hmac, uart
- uriscv_core

**B: fit a fixed tile/area**
- **wb_conmax**: 29K cells with **2,546 top-level IO bits** **[measured]**, a crossbar that congests.
- EPFL arbiter, voter, multiplier and square, inside a register wrapper.
- sha512.
- Pick dies from the measured baseline at 1.1–1.3× its minimum area.

**C: SDC constraint engineering**
- Multi-clock and CDC designs:
  - **eth_mac_1g_fifo** / rgmii_fifo / udp_complete: `logic_clk`/`rx_clk`/`tx_clk`; reference XDC TCLs ship in `syn/vivado/`.
  - **mem_ctrl** (clk_i + mc_clk_i)
  - **ac97_ctrl** (wb + bit_clk)
  - **pci_bridge32** (wb + pci)
  - usb_funct
  - **Hazard3 + JTAG DTM** (`tck` + APB async bridge)
  - **enet_core**
  - dpretet **async_fifo** (918 ASAP7 cells, MIT) as an easy anchor
  - OpenTitan usbdev (48 MHz + aon) and aes/kmac (edn clock; size-reduce first)
- Multicycle and false-path specs come naturally from:
  - CSR/config registers feeding datapaths: the secworks key/config register API, wb_dma and mem_ctrl CSRs, OpenTitan regfiles.
  - Iterative cores that hold operands for N cycles: secworks round loops, serial dividers.
  - Async-reset synchronisers.
- OpenABC-D's own SDC declares only one clock for its multi-clock designs. That shows clean multi-clock SDC is not available off the shelf, which is the point of the family.

**D: post-route ECO after a spec change**
- Any design with a self-checking TB that also runs at gate level:
  - secworks (`tb_*.v`)
  - OpenCores `bench/`: tv80, i2c, simple_spi, mem_ctrl, wb_dma
  - darkriscv (prebuilt `.mem`)
  - verilog-ethernet (cocotb)
- **Copy the ISPD26 format**:
  - a frozen routed or placed DEF
  - an edit whitelist (buffer/inverter insertion, sizing, VT swap)
  - a `.changelist`
  - an equivalence check
  - a displacement budget
  - a score against an OpenROAD `repair_timing` baseline
- Qualcomm ICLAD'25 shows a functional-ECO variant (bug-fix patch on a netlist) if you want one.

**E: physical specs (IR drop, layer limits, pin placement)**
- Pin-placement or IO-limited designs:
  - wb_conmax (2.5K IOs)
  - EPFL mem_ctrl (2.4K IOs) and voter (1K in)
  - pci_bridge32
- High-toggle datapaths for IR drop: sha512, aes and chacha cores, multipliers.
- Caravel user projects give a natural "match the fixed `user_project_wrapper` pin/power template" spec (see §2.1).
- MPW digital macros (LZ4 decoder 7.5K, CAN 28.7K, Sudoku 35.5K, crypto-accel 40.2K, YiFive blocks) fit A, B and E as SKY130-native, unused designs.

### 3.3 Overlap and contamination

To overlap deliberately for comparability:
- Use sky130hd **ibex/aes/jpeg**. ORFS-agent has published baselines for them.
- PicoRV32 is in ORFS, LibreLane CI and CLOSER-Bench.

To stay clear of overlap:
- Avoid ORFS-derived designs: aes, ethmac, jpeg, ibex, picorv32, gcd, dynamic_node, tinyRocket, bp_*.
- Avoid ISPD26 and ICLAD designs.
- Everything recommended above under A–E, except ethmac and aes_core, appears in **no** LLM-PD benchmark I found. The OpenTitan exceptions are KMAC (SiliconBench case study) and AES/ASCON/KMAC (ICLAD26 RTL-PPA).

Contamination risk:
- **SDC text** is the main risk: ORFS/OpenLane configs for OpenCores designs are widely mirrored.
- Writing new SDC and specs for the multi-clock designs avoids it.

### 3.4 Practical next steps (cheap, before measuring)

1. Run Yosys-only synthesis (no P&R) on about 25 shortlisted tops to get real sky130 cell counts and pick dies. Do this when the CPU is free.
2. For each SV pool (OpenTitan, PULP), decide between `USE_SLANG` and a frozen sv2v output. Freezing removes frontend variance from the benchmark.
3. Record per-file license headers in a manifest. Keep LGPL designs in a separate, clearly marked subset, or drop them if legal prefers permissive-only. That loses ethmac, pci, spi, systemcaes and systemcdes.

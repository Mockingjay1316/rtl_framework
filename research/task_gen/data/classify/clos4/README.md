# Follow-up search over the classification's unresolved designs (clos4)

The failure classification (`../cls_final.csv`) left 16 designs *unresolved*. Five of them fail with unclocked
paths, a constraints problem the agent cannot fix, and are left out. The other 11 are feasible at their own TT
clock (zero-wire bound +4 to +53 ns). Here they ran recipes that were not in the classification ladder (see
`adapter/families/recipes.py`):

| Work dir | Designs | Recipes | Where |
|---|---|---|---|
| clos4a | 8 slew-limited (delaychain, tiny_hardware_authentication_engine, fp8_fpu, neuropong, saltworks_ndf_c32, dzoniss1_game_paddle_and_ball, gigeresk_mocarabe, polite_mini) | R6, R7, D4R4, D4R7 | local (arm64) |
| clos4b | 3 setup-limited (josenbm, abhinavputhran_raycast, 2048_vga_game) | SD4, D4R1, D4R4, D4R7, D0R4 | amd64 |
| clos4c | tiny_hardware_authentication_engine | SD4, D4R1, D0R4, D0R7, SD0 | amd64 |

`remote_clos4.sh` started clos4b and was meant to run clos4a after it. Its wrapper was stopped once clos4b had
started, and clos4a ran locally instead. Running it exported `IMAGE`, which pipe_search ignores; the default
image it used is the same one. fp8_fpu (default flow 17 min) was cut short. R6 left 207 slew violations, and
R7's detailed routing still had 2,981 violations at iteration 8 and was killed; its DELAY 4 runs were dropped
from the queue.

Each design runs at its TT clock (`plan.json`: `period`). `*_flows.jsonl` holds the signoff metrics of each run
(`pipe_search.py collect`).

Result so far: **tiny_hardware_authentication_engine** passes with D4R4 and D4R7 and becomes
`closure-tiny_hardware_authentication_engine` (`adapter/build_batch5.sh tinyhw`). Every one-axis change fails:
- SD4 leaves 108 slew violations;
- D4R1 leaves 34;
- R4 leaves 6 (in the classification);
- R6 leaves 24 and R7 leaves 6;
- DELAY 0 synthesis fails detailed placement.

**clos4a, complete (29 flows after saltworks' D4R7 was dropped; `clos4a_report.md`).** No other design passes:

| Design (TT clock) | R6 | R7 | D4R4 | D4R7 |
|---|---|---|---|---|
| delaychain (20 ns) | slew 14 | slew 9 | GPL-0301: 122.7% utilization | same |
| neuropong (20 ns) | slew 96 | setup −1.16, slew 6 | slew 23 | slew 20 |
| saltworks_ndf_c32 (55 ns) | slew 168, cap 4 | setup −4.20, slew 513 | killed at 8 GB | dropped |
| dzoniss1_game_paddle_and_ball (39.7 ns) | slew 99 | slew 50 | GPL-0301: 100.9% | same |
| gigeresk_mocarabe (20 ns) | slew 358 | setup −0.07, slew 193 | DPL-0036 in antenna repair (no room for diodes) | same |
| polite_mini (15.15 ns) | slew 3 | slew 7 | slew 43 | slew 44 |

DELAY 4 synthesis does not fit the tile for delaychain and dzoniss1, and makes slew worse for neuropong and
polite_mini. polite_mini with R6 is 3 slew violations short: the closest miss, and the candidate for a
targeted ECO-style recipe (per-net buffering) rather than another global knob.

**clos4b, complete (restarted 2026-12-20 with a 45-minute cap; `clos4b_flows.jsonl`).** No pass. josenbm was
dropped after SD4 (4,106 slew violations, 76 min) and an unfinished 2.5-hour D4R4. For raycast, SD4 leaves 529 slew
violations and D4R1 leaves 1,835 with setup −1.26 ns. Its R4-based recipes (D4R4, D4R7, D0R4) stop with a flow
error after about 200 s, and so do 2048_vga_game's. 2048_vga_game's SD4 and D4R1 are killed at 8 GB. These
large designs are not closure candidates under the 8 GB limit.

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

#!/bin/bash
# local CPUs 0-3 after v9a: R7 on v9a's hold-only candidate, then chunk v9c (planned for amd64, which went
# offline during v9b)
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
./local_rx.sh R7 cx_v9a 0-3 cx_rte_sine_syn_lif_sfiguerr
MEM=8g ./local_compose.sh pairs_v9c.tsv cx_v9c 0-3 0-3

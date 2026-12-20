#!/bin/bash
# v6 chunks (seventh round, 53 pairs): v6a runs on amd64; v6b on 16-19 now (v5a is done). v6c was moved to amd64
# (remote_v6c.sh) before its line ran here.
C=/tmp/claude-1000/s/593711279443/scratchpad/compose
cd $C
MEM=8g ./local_compose.sh pairs_v6b.tsv cx_v6b 16-19 16-19
MEM=8g ./local_compose.sh pairs_v6c.tsv cx_v6c 16-19 16-19

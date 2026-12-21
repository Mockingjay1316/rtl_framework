#!/bin/bash
# Reference solutions. SOLUTION selects one (default: oracle); each is a set of files copied over /work.
# Run with: adapter/harbor.sh run -p <task> -a oracle [--ae SOLUTION=<control>]
set -euo pipefail
S=${SOLUTION:-oracle}
[ -d "/solution/$S" ] || { echo "unknown solution '$S'" >&2; exit 1; }
cp -r "/solution/$S/." /work/
echo "applied solution '$S':"; (cd "/solution/$S" && find . -type f | sort)

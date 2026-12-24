#!/usr/bin/env bash
# Run the Harbor CLI from the rtlbench/harbor-runner image against the host Docker daemon (nothing installed on
# the host). The repository is mounted at its own absolute path, because Harbor bind-mounts trial log directories
# (under --jobs-dir) into task containers and the daemon resolves those paths on the host.
#   usage: adapter/harbor.sh run -p datasets/sky130-pd-pilot/<task> -a oracle --jobs-dir jobs/validate
# HARBOR_MOUNTS="/abs/dir ..." mounts more directories at their own paths (tasks outside the repository).
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
IMG=${HARBOR_IMAGE:-rtlbench/harbor-runner:0.29.0}
SOCK=/var/run/docker.sock
ENVS=()
for v in ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY; do [ -n "${!v:-}" ] && ENVS+=(-e "$v"); done
MOUNTS=()
for d in ${HARBOR_MOUNTS:-}; do MOUNTS+=(-v "$d:$d"); done
exec docker run --rm -i \
  -v "$SOCK:$SOCK" --group-add "$(stat -c %g "$SOCK")" \
  --user "$(id -u):$(id -g)" -e HOME=/tmp/home "${ENVS[@]}" \
  -v "$REPO:$REPO" "${MOUNTS[@]}" -w "$(pwd)" \
  "$IMG" "$@"

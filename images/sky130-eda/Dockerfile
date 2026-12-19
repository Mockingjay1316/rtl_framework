# syntax=docker/dockerfile:1
# RTL->GDSII environment for SKY130. Architecture-independent: builds natively on linux/arm64 and linux/amd64
# (both base digests below are multi-arch indexes). The arch-specific /nix/store tool paths of the LibreLane image
# are exposed through stable symlinks /opt/eda/path/NN (directory symlinks, so tools that locate resources
# relative to their own bin/ dir still work) and /opt/eda/python-site.
#   Stage 1: official LibreLane 3.0.17 Nix image (Yosys, OpenROAD, OpenSTA, Magic, Netgen, KLayout,
#            Icarus, Verilator, SymbiYosys/EQY, ciel) + SMT solvers from the same pinned nixpkgs.
#   Stage 2: Ubuntu 24.04 userland (bash, apt, gcc/make, tmux, pip) with the whole /nix closure copied in,
#            a Python venv layered on LibreLane's Python (adds cocotb/pytest), and the pinned SKY130 PDK baked in.
ARG LIBRELANE_IMAGE=ghcr.io/librelane/librelane:3.0.17@sha256:24640bd645ae992fa22d4a3e18fde10d728763c78fb140184f9975aa6c7d3e5e
ARG UBUNTU_IMAGE=ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18

FROM ${LIBRELANE_IMAGE} AS librelane
# SMT solvers for SymbiYosys smtbmc engines, from the nixpkgs revision pinned by LibreLane 3.0.17's
# flake.lock (shares glibc etc. with the image). bitwuzla is NOT added: nixpkgs' 0.8.x CLI is rejected by
# yosys-smtbmc 0.62 ("invalid option '--smt2'").
ARG NIXPKGS=github:nixos/nixpkgs/b3aad468604d3e488d627c0b43984eb60e75e782
RUN nix --extra-experimental-features 'nix-command flakes' profile install \
      --profile /nix/var/nix/profiles/eda-extra \
      ${NIXPKGS}#yices ${NIXPKGS}#z3 ${NIXPKGS}#boolector
# Stable, arch-independent names for the image's /nix/store PATH entries (in PATH order) and its Python env.
RUN mkdir -p /opt/eda/path && i=0 \
 && for d in $(echo "$PATH" | tr ':' ' '); do \
      case "$d" in /nix/store/*) ln -s "$d" "/opt/eda/path/$(printf %02d $i)"; i=$((i+1));; esac; done \
 && [ "$i" -ge 1 ] && [ "$i" -le 16 ] \
 && site=$(echo "$NIX_PYTHONPATH" | tr ':' '\n' | grep '^/nix/store/' | head -n1) && [ -d "$site" ] \
 && ln -s "$site" /opt/eda/python-site && ls -l /opt/eda/path /opt/eda/python-site

FROM ${UBUNTU_IMAGE}
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential make git curl ca-certificates tmux time procps less nano file \
 && rm -rf /var/lib/apt/lists/*

COPY --from=librelane /nix /nix
COPY --from=librelane /opt/eda /opt/eda

# Same tool PATH order as the LibreLane image (via /opt/eda/path/NN; unused slots are harmless), then extras, then Ubuntu.
ENV PATH=/opt/eda/path/00:/opt/eda/path/01:/opt/eda/path/02:/opt/eda/path/03:/opt/eda/path/04:/opt/eda/path/05:/opt/eda/path/06:/opt/eda/path/07:/opt/eda/path/08:/opt/eda/path/09:/opt/eda/path/10:/opt/eda/path/11:/opt/eda/path/12:/opt/eda/path/13:/opt/eda/path/14:/opt/eda/path/15:/nix/var/nix/profiles/eda-extra/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/nix/var/nix/profiles/default/bin \
    NIX_PYTHONPATH=/opt/eda/python-site \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    NIX_SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    LANG=C.UTF-8 LC_ALL=C.UTF-8 TMPDIR=/tmp

# venv on top of LibreLane's Python 3.13 (system site-packages => `import librelane` still works).
# cocotb has no aarch64 wheel on PyPI, so it is compiled from sdist with Ubuntu's gcc.
RUN python3 -m venv --system-site-packages /opt/venv \
 && CC=gcc CXX=g++ /opt/venv/bin/pip install --no-cache-dir "cocotb==2.0.1" "pytest==8.4.2"
ENV PATH=/opt/venv/bin:$PATH

# SKY130 PDK, version pinned by LibreLane 3.0.17 (librelane/pdk_hashes.yaml). ~338 MB download,
# 2.2 GB on disk for sky130A+sky130B; sky130B is dropped by default (-> 1.1 GB). The flow then runs fully offline.
ARG SKY130_REV=8afc8346a57fe1ab7934ba5a6056ea8b43078e71
ARG KEEP_SKY130B=0
ENV PDK_ROOT=/opt/pdks PDK=sky130A STD_CELL_LIBRARY=sky130_fd_sc_hd
RUN ciel enable --pdk-root ${PDK_ROOT} --pdk-family sky130 ${SKY130_REV} \
 && if [ "${KEEP_SKY130B}" != 1 ]; then rm -rf ${PDK_ROOT}/sky130B ${PDK_ROOT}/ciel/sky130/versions/${SKY130_REV}/sky130B; fi \
 && chmod -R a+rX ${PDK_ROOT}

LABEL org.opencontainers.image.title="sky130-librelane" \
      org.opencontainers.image.description="LibreLane 3.0.17 RTL-to-GDS (SKY130A, sky130_fd_sc_hd) + iverilog/verilator/cocotb/sby"
WORKDIR /work
CMD ["/bin/bash"]

# ---- additions for the Harbor tasks (rtlbench) -------------------------------------------------------------
# cocotb 1.9 next to the image's cocotb 2.0: most Tiny Tapeout testbenches are written for cocotb 1.8/1.9
# (LogicArray/int arithmetic and packed indexing changed in 2.0). Tests run with /opt/cocotb19/bin first on PATH.
RUN /opt/venv/bin/python3 -m venv /opt/cocotb19 \
 && /opt/cocotb19/bin/pip install --no-cache-dir "cocotb==1.9.2" "pytest==8.3.4" \
 && /opt/cocotb19/bin/cocotb-config --version
# Two unprivileged users: `agent` runs the agent ([agent] user in task.toml); `flow` is used by the verifier to run
# everything that touches agent-submitted files (flow, simulations), so that code cannot read hidden files or
# write the reward.
RUN useradd -m -u 1001 -s /bin/bash agent && useradd -m -u 1002 -s /bin/bash flow
LABEL org.opencontainers.image.title="rtlbench/sky130-eda" \
      org.opencontainers.image.description="LibreLane 3.0.17 RTL-to-GDS (SKY130A, sky130_fd_sc_hd) + iverilog/verilator/cocotb 2.0 and 1.9/sby; base image of the rtlbench Harbor tasks"

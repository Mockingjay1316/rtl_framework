# syntax=docker/dockerfile:1
# Harbor CLI in a container, so nothing is installed on the host. It drives the host's Docker daemon through the
# mounted socket (see adapter/harbor.sh). Harbor bind-mounts trial log directories into task containers, so the
# repository must be mounted at the same absolute path inside this container as on the host.
#
# Harbor 0.29.0 from PyPI; requirements.txt pins every Python dependency (pip freeze of the first build).
# Docker CLI + compose plugin come from the official docker CLI image.
ARG PYTHON_IMAGE=python:3.12-slim-bookworm
ARG DOCKER_CLI_IMAGE=docker:29-cli

FROM ${DOCKER_CLI_IMAGE} AS dockercli

FROM ${PYTHON_IMAGE}
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git \
 && rm -rf /var/lib/apt/lists/*
COPY --from=dockercli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=dockercli /usr/local/libexec/docker/cli-plugins/ /usr/local/libexec/docker/cli-plugins/
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && harbor --version && docker --version && docker compose version
ENV HOME=/tmp/home
LABEL org.opencontainers.image.title="rtlbench/harbor-runner" \
      org.opencontainers.image.description="Harbor 0.29.0 CLI + docker CLI/compose, for running rtlbench tasks without a host install"
ENTRYPOINT ["harbor"]

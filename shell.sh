#!/usr/bin/env bash
set -euo pipefail

exec podman exec -it \
    --user developer \
    --workdir /workspace \
    "${CONTAINER:-claude-lab}" \
    /bin/bash --rcfile /etc/claude-bashrc -i

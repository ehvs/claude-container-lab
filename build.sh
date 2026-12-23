#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")"

podman build \
    --build-arg DEV_UID="$(id -u)" \
    --build-arg DEV_GID=1000 \
    -t claude-fedora:latest \
    "$@" \
    .

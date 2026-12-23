#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ -s bin/oc ]] || { echo 'Place the Linux oc binary in bin/oc first. See README.md.' >&2; exit 1; }
podman build --build-arg DEV_UID="$(id -u)" -t claude-fedora:latest "$@" .

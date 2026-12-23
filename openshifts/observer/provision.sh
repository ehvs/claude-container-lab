#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

[[ $# -ge 2 && $# -le 3 && $2 == research && -n $1 ]] || {
    echo 'Usage: provision.sh CONTEXT research [--preview|--diff|--apply]' >&2
    exit 2
}

ctx=$1
mode=${3:---preview}

case "$mode" in
    --preview|--diff|--apply) ;;
    *) echo "Invalid mode: $mode" >&2; exit 2 ;;
esac

ocx() { oc --context="$ctx" "$@"; }

ocx get namespace research -o name

shopt -s nullglob
files=()

for f in *.yaml *.yml; do
    case "$f" in
        kustomization.yaml|kustomization.yml) continue ;;
    esac
    [[ ! -L "$f" ]] || { echo "Refusing symlink: $f" >&2; exit 1; }
    [[ -f "$f" ]] && files+=(-f "$f")
done

[[ ${#files[@]} -gt 0 ]] || { echo "No manifests found" >&2; exit 1; }

echo "Context: $ctx | Mode: $mode | Files: $((${#files[@]} / 2))"

if [[ $mode == --diff ]]; then
    ocx diff "${files[@]}"
    exit
fi

ocx apply --dry-run=server "${files[@]}"

if [[ $mode == --apply ]]; then
    read -r -p 'Apply all manifests, including cluster-wide RBAC? Type ALL: ' ok
    [[ $ok == ALL ]] || exit 1
    ocx apply "${files[@]}"
else
    echo "Preview only. Use --apply to persist changes."
fi

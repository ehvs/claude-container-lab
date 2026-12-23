#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

[[ $# -ge 2 && $# -le 3 && -n $1 && -n $2 ]] || {
    echo 'Usage: provision.sh CONTEXT NAMESPACE [--preview|--diff|--apply]' >&2
    exit 2
}

ctx=$1
export OBSERVER_NAMESPACE=$2
mode=${3:---preview}

case "$mode" in
    --preview|--diff|--apply) ;;
    *) echo "Invalid mode: $mode" >&2; exit 2 ;;
esac

ocx() { oc --context="$ctx" "$@"; }

ocx get namespace "$OBSERVER_NAMESPACE" -o name

shopt -s nullglob
files=()

for f in *.yaml *.yml; do
    case "$f" in
        kustomization.yaml|kustomization.yml) continue ;;
    esac
    [[ ! -L "$f" ]] || { echo "Refusing symlink: $f" >&2; exit 1; }
    [[ -f "$f" ]] && files+=("$f")
done

[[ ${#files[@]} -gt 0 ]] || { echo "No manifests found" >&2; exit 1; }

render() {
    for f in "${files[@]}"; do
        printf '%s\n' '---'
        envsubst '${OBSERVER_NAMESPACE}' < "$f"
        printf '\n'
    done
}

echo "Context: $ctx | Namespace: $OBSERVER_NAMESPACE | Files: ${#files[@]}"

if [[ $mode == --diff ]]; then
    render | ocx diff -f -
    exit
fi

render | ocx apply --dry-run=server -f -

if [[ $mode == --apply ]]; then
    read -r -p 'Apply all manifests? Type ALL: ' ok
    [[ $ok == ALL ]] || exit 1
    render | ocx apply -f -
else
    echo "Preview only. Use --apply to persist changes."
fi

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $# -ge 2 && $# -le 3 && $2 == research && -n $1 ]] || { echo 'Usage: provision.sh CONTEXT research [--diff|--apply]' >&2; exit 2; }
ocx(){ oc --context="$ctx" "$@"; }
ctx=$1
mode=${3:---preview}
case $mode in --preview|--diff|--apply) ;; *) exit 2;; esac
ocx get namespace research -o name
echo "Context: $ctx; ALL current and future namespaces"
for obj in clusterrole/claude-observer clusterrolebinding/claude-observer; do
 if [[ -n $(ocx get "$obj" --ignore-not-found -o name) ]]; then echo "Existing $obj: review ownership and all bindings before applying."; fi
done
files=(-f serviceaccount.yaml -f clusterrole.yaml -f clusterrolebinding.yaml -f clusterrole-dump_requests.yaml -f clusterrolebinding-dump_requests.yaml )
if [[ $mode == --diff ]]; then ocx diff "${files[@]}"; exit; fi
ocx apply --dry-run=server "${files[@]}"
if [[ $mode == --apply ]]; then
 read -r -p 'Confirm cluster-wide access by typing ALL: ' ok
 [[ $ok == ALL ]] || exit 1
 ocx apply "${files[@]}"
fi

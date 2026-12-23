#!/usr/bin/env bash
set -euo pipefail
: "${1:?Usage: verify.sh CONTEXT [other-project]}"
ctx=$1
ns=${2:-default}
args=(--context="$ctx" --as=system:serviceaccount:research:claude-observer --as-group=system:authenticated --as-group=system:serviceaccounts --as-group=system:serviceaccounts:research)
failed=0
check(){
 local expected=$1 result rc=0; shift
 result=$(oc "${args[@]}" auth can-i "$@") || rc=$?
 printf '%s: %s (expected %s)\n' "$*" "$result" "$expected"
 if [[ $result != "$expected" || ( $rc != 0 && ! ( $rc == 1 && $result == no ) ) ]]; then failed=1; fi
}
check yes list nodes
check yes list namespaces
check yes list clusteroperators.config.openshift.io
check no get nodes --subresource=proxy
check no patch nodes
for n in research "$ns"; do
 check yes list pods -n "$n"
 check yes get pods --subresource=log -n "$n"
 check yes list events -n "$n"
 for v in get list watch; do check no "$v" secrets -n "$n"; done
 for v in create patch update delete; do check no "$v" pods -n "$n"; done
 for s in exec attach portforward; do for v in get create; do check no "$v" pods --subresource="$s" -n "$n"; done; done
 check no create serviceaccounts --subresource=token -n "$n"
 check no patch pods --subresource=ephemeralcontainers -n "$n"
done
exit "$failed"

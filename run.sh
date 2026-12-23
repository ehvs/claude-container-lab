#!/usr/bin/env bash
set -euo pipefail

IMAGE=claude-fedora:latest
CONTAINER=${CONTAINER:-claude-lab}
VOLUME=claude-home
ROOT=$(cd "$(dirname "$0")" && pwd -P)
WORKSPACE="$ROOT/workspace"

die() { printf '%s\n' "$*" >&2; exit 1; }

case "$#:${1:-}" in
    0:|1:--ocp-bot) ;;
    *) printf 'Usage: %s [--ocp-bot]\n' "$0" >&2; exit 2 ;;
esac

[[ ! -L "$WORKSPACE" ]] || die "Refusing a symlinked workspace."

args=()
kubeconfig=/dev/null
rw=rw
ro=ro
if [[ $(uname -s) == Linux ]]; then
    rw=rw,Z
    ro=ro,Z
fi

if [[ ${WITH_GITHUB:-0} == 1 ]]; then
    args+=(--secret github-token,type=env,target=GH_TOKEN)
fi

if [[ ${1:-} == --ocp-bot ]]; then
    NS=${OCP_BOT_NAMESPACE:-claude-lab}
    SA=ocp-bot
    ctx=$(oc config current-context)
    hostoc() { oc --context="$ctx" "$@"; }

    cluster=$(hostoc config view --minify --flatten --raw -o 'jsonpath={.clusters[0].cluster}' |
        jq -ce 'select(.["insecure-skip-tls-verify"] != true and (.server | startswith("https://"))) |
            {server, "certificate-authority-data", "tls-server-name"} |
            with_entries(select(.value != null))') ||
        die "The current OpenShift context must use HTTPS with TLS verification enabled."
    server=$(jq -r '.server' <<< "$cluster")
    printf 'Cluster: %s (%s)\nServiceAccount: %s/%s\n' "$server" "$ctx" "$NS" "$SA"
    read -r -p 'Continue? [y/N] ' answer
    [[ $answer == y || $answer == Y ]] || exit 1

    ca=''
    if [[ -n ${OCP_BOT_CA_FILE:-} ]]; then
        [[ -s "$OCP_BOT_CA_FILE" ]] || die "CA file missing or empty."
        ca=$(base64 < "$OCP_BOT_CA_FILE" | tr -d '\r\n')
        [[ -n $ca ]] || die "Empty encoded CA."
    fi

    umask 077
    tmp=$(mktemp -d "$HOME/.ocp-bot.XXXXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    hostoc -n "$NS" create token "$SA" --duration="${TOKEN_DURATION:-1h}" > "$tmp/token"
    [[ -s "$tmp/token" ]] || die "No token returned."

    jq -n --argjson cluster "$cluster" --rawfile tok "$tmp/token" --arg ns "$NS" --arg ca "$ca" --arg sa "$SA" '
        {apiVersion:"v1", kind:"Config",
         clusters:[{name:"target",cluster:($cluster + (if $ca != "" then {"certificate-authority-data":$ca} else {} end))}],
         users:[{name:$sa,user:{token:($tok | rtrimstr("\n") | rtrimstr("\r"))}}],
         contexts:[{name:$sa,context:{cluster:"target",user:$sa,namespace:$ns}}],
         "current-context":$sa}' > "$tmp/config"
    rm -f -- "$tmp/token"
    [[ $(oc --kubeconfig="$tmp/config" whoami) == "system:serviceaccount:$NS:$SA" ]] ||
        die "Unexpected ServiceAccount identity."

    args+=(-v "$tmp:/run/openshift:$ro")
    kubeconfig=/run/openshift/config
fi

mkdir -p "$WORKSPACE"

args+=(-e "KUBECONFIG=$kubeconfig")
podman run --rm -it --name "$CONTAINER" --hostname claude-lab \
    --userns="keep-id:uid=$(id -u),gid=1000" --user developer \
    -v "$WORKSPACE:/workspace:$rw" -v "$VOLUME:/home/developer:rw" \
    "${args[@]}" -w /workspace --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit="${LAB_PIDS:-512}" --memory="${LAB_MEMORY:-8g}" --cpus="${LAB_CPUS:-4}" "$IMAGE"

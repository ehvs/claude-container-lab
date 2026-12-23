#!/usr/bin/env bash
set -euo pipefail
IMAGE=claude-fedora:latest
CONTAINER=claude-lab
VOLUME=claude-home
ROOT=$(cd "$(dirname "$0")" && pwd -P)
WORKSPACE="$ROOT/workspace"
args=()
case "$#:${1:-}" in
  0:) args=(-e KUBECONFIG=/dev/null) ;;
  1:--observer)
    NS=research
    SA=claude-observer
    ctx=$(oc config current-context)
    hostoc() { oc --context="$ctx" "$@"; }
    server=$(hostoc whoami --show-server)
    [[ $server == https://* ]] || exit 1
    printf 'Cluster: %s (%s)\nObserver: %s/%s\n' "$server" "$ctx" "$NS" "$SA"
    read -r -p 'Continue? [y/N] ' answer
    [[ $answer == y || $answer == Y ]] || exit 1
    umask 077
    tmp=$(mktemp -d "$HOME/.observer.XXXXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    ca=$(hostoc config view --minify --flatten --raw -o 'jsonpath={.clusters[0].cluster.certificate-authority-data}')
    if [[ -n ${OBSERVER_CA_FILE:-} ]]; then
      ca=$(base64 < "$OBSERVER_CA_FILE" | tr -d '\r\n')
      [[ -n $ca ]] || { echo 'Empty CA file' >&2; exit 1; }
    fi
    insecure=$(hostoc config view --minify -o 'jsonpath={.clusters[0].cluster.insecure-skip-tls-verify}')
    [[ $insecure != true ]] || { echo 'Host context skips TLS verification. Log in again with a trusted CA and TLS verification enabled.' >&2; exit 1; }
    ca_line=''
    if [[ -n $ca ]]; then ca_line="    certificate-authority-data: $ca"; else echo 'Using system CA trust; Fedora must also trust the API certificate.'; fi
    token=$(hostoc -n "$NS" create token "$SA" --duration=1h)
    [[ -n $token ]] || exit 1
    cat > "$tmp/config" <<CONFIG
apiVersion: v1
kind: Config
clusters:
- name: target
  cluster:
    server: "$server"
$ca_line
users:
- name: observer
  user:
    token: "$token"
contexts:
- name: observer
  context:
    cluster: target
    user: observer
    namespace: $NS
current-context: observer
CONFIG
    unset token
    observer() { oc --kubeconfig="$tmp/config" "$@"; }
    [[ $(observer whoami) == "system:serviceaccount:$NS:$SA" ]] || { echo 'Unexpected observer identity' >&2; exit 1; }
    observer auth can-i list pods -n "$NS" --quiet || { echo 'Observer cannot list pods' >&2; exit 1; }
    for check in 'get secrets' 'delete pods' 'create pods --subresource=exec' 'patch deployments.apps'; do
      result=$(observer auth can-i $check -n "$NS") || { [[ $? == 1 && $result == no ]] || exit 1; }
      [[ $result == no ]] || { echo "Unexpected permission: $check" >&2; exit 1; }
    done
    args=(-v "$tmp:/run/openshift:ro" -e KUBECONFIG=/run/openshift/config)
    ;;
  *) echo "Usage: $0 [--observer]" >&2; exit 2 ;;
esac
if [[ ${WITH_GITHUB:-0} == 1 ]]; then args+=(--secret github-token,type=env,target=GH_TOKEN); fi
if [[ $(uname) == Linux ]]; then args+=(--userns=keep-id:uid=$(id -u),gid=1000); fi
mkdir -p "$WORKSPACE"
if ! podman volume exists "$VOLUME"; then
    podman volume create "$VOLUME"
    podman run --rm --user 0 -v "$VOLUME:/home/developer" "$IMAGE" chown -R "$(id -u):1000" /home/developer
fi
podman run --rm -it \
    --name "$CONTAINER" --hostname claude-lab \
    -v "$WORKSPACE:/workspace:rw" \
    -v "$VOLUME:/home/developer:rw" \
    "${args[@]}" \
    -w /workspace --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit=512 --memory=8g --cpus=4 "$IMAGE"


    ca=''
    if [[ -n ${OBSERVER_CA_FILE:-} ]]; then
        [[ -s "$OBSERVER_CA_FILE" ]] || die "CA file missing or empty."
        ca=$(base64 < "$OBSERVER_CA_FILE" | tr -d '\r\n')
        [[ -n $ca ]] || die "Empty encoded CA."
    fi

    hostoc -n "$NS" create token "$SA" --duration="${TOKEN_DURATION:-1h}" > "$tmp/token"
    [[ -s "$tmp/token" ]] || die "No token returned."

    # JSON is a valid kubeconfig format; read the token from a file, not argv.
    jq -n --slurpfile cluster "$tmp/cluster.json" --rawfile tok "$tmp/token" --arg ns "$NS" --arg ca "$ca" '
        {apiVersion:"v1", kind:"Config",
         clusters:[{name:"target",cluster:($cluster[0] + (if $ca != "" then {"certificate-authority-data":$ca} else {} end))}],
         users:[{name:"observer",user:{token:($tok | rtrimstr("\n") | rtrimstr("\r"))}}],
         contexts:[{name:"observer",context:{cluster:"target",user:"observer",namespace:$ns}}],
         "current-context":"observer"}' > "$tmp/config"
    rm -f -- "$tmp/token" "$tmp/cluster.json"
    [[ $(oc --kubeconfig="$tmp/config" whoami) == "system:serviceaccount:$NS:$SA" ]] ||
        die "Unexpected ServiceAccount identity."

    args+=(-v "$tmp:/run/openshift:$ro")
    kubeconfig=/run/openshift/config
fi

[[ ! -L "$WORKSPACE" ]] || die "Refusing a symlinked workspace."
mkdir -p "$WORKSPACE"
if ! podman volume exists "$VOLUME"; then
    podman volume create "$VOLUME" >/dev/null
    podman run --rm ${mapping[@]+"${mapping[@]}"} --user 0 \
        -v "$VOLUME:/home/developer" "$IMAGE" chown -R developer:developer /home/developer
fi

args+=(-e "KUBECONFIG=$kubeconfig")
podman run --rm -it --name "$CONTAINER" --hostname claude-lab \
    ${mapping[@]+"${mapping[@]}"} --user developer \
    -v "$WORKSPACE:/workspace:$rw" -v "$VOLUME:/home/developer:rw" \
    "${args[@]}" -w /workspace --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit="${LAB_PIDS:-512}" --memory="${LAB_MEMORY:-8g}" --cpus="${LAB_CPUS:-4}" "$IMAGE"

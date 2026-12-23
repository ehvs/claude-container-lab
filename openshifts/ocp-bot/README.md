# OpenShift ServiceAccount `ocp-bot`

Run from the repository root with `oc` and `envsubst` installed on the host. Use an account authorized to apply the manifests in an existing OpenShift project. Launching the lab with `--ocp-bot` also requires host `jq` and permission to request a token for the ServiceAccount. The container receives a temporary ServiceAccount kubeconfig.

## Commands

```bash
CTX="$(oc config current-context)"
export OCP_BOT_NAMESPACE=claude-lab

./openshifts/ocp-bot/provision.sh "$CTX" "$OCP_BOT_NAMESPACE"
./openshifts/ocp-bot/provision.sh "$CTX" "$OCP_BOT_NAMESPACE" --diff
./openshifts/ocp-bot/provision.sh "$CTX" "$OCP_BOT_NAMESPACE" --apply

./run.sh --ocp-bot
```

Set `OCP_BOT_NAMESPACE` to the project you provisioned if it differs from `claude-lab`. The launcher uses the current host `oc` context. Set `OCP_BOT_CA_FILE` to a CA certificate file if the container needs a different CA to trust the API server.

## Current grants

| Grant | Resources allowed | Verbs allowed | Scope |
|---|---|---|---|
| ClusterRole — core API (`""`) | `pods`, `services`, `events`, `namespaces`, `nodes`, `persistentvolumes`, `persistentvolumeclaims`, `resourcequotas`, `limitranges`, `replicationcontrollers`, `endpoints` | `get`, `list`, `watch`, `create` | Cluster-scoped resources (`namespaces`, `nodes`, `persistentvolumes`) cluster-wide; namespaced resources across namespaces |
| ClusterRole — core API (`""`) | `pods/log` | `get` | Pod logs across namespaces |
| ClusterRole — `apps` | `deployments`, `replicasets`, `daemonsets`, `statefulsets`, `controllerrevisions` | `get`, `list`, `watch` | Across namespaces |
| ClusterRole — `batch` | `jobs`, `cronjobs` | `get`, `list`, `watch` | Across namespaces |
| ClusterRole — networking and discovery | `networking.k8s.io`: `ingresses`, `ingressclasses`, `networkpolicies`; `discovery.k8s.io`: `endpointslices` | `get`, `list`, `watch` | Across namespaces; `ingressclasses` are cluster-scoped |
| ClusterRole — storage and policy | `storage.k8s.io`: `storageclasses`, `csidrivers`, `csinodes`, `volumeattachments`; `policy`: `poddisruptionbudgets` | `get`, `list`, `watch` | Cluster-scoped storage resources cluster-wide; pod disruption budgets across namespaces |
| ClusterRole — autoscaling and events | `autoscaling`: `horizontalpodautoscalers`; `events.k8s.io`: `events` | `get`, `list`, `watch` | Across namespaces |
| ClusterRole — OpenShift | `project.openshift.io`: `projects`; `apps.openshift.io`: `deploymentconfigs`; `config.openshift.io`: `clusteroperators`, `clusterversions`, `infrastructures`, `networks` | `get`, `list`, `watch` | Cluster-wide |
| ClusterRole — machines and operators | `machine.openshift.io`: `machines`, `machinesets`, `machinehealthchecks`; `machineconfiguration.openshift.io`: `machineconfigpools`; `operators.coreos.com`: `clusterserviceversions`, `subscriptions`, `installplans` | `get`, `list`, `watch` | Cluster-wide |
| ClusterRole — metrics | `metrics.k8s.io`: `pods`, `nodes` | `get`, `list` | Cluster-wide |
| Role — namespaced subset | Core: `pods`, `services`, `resourcequotas`, `events`, `pods/log`; `apps`: `deployments`, `replicasets`, `statefulsets`; `batch`: `jobs`; `metrics.k8s.io`: `pods`; `events.k8s.io`: `events` | Mostly `get`, `list`; `watch` for events; `get` for `pods/log` | `ocp-bot` namespace only; these permissions are already covered by the ClusterRole |

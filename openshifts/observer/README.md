# the Service Account observer

Run from the repository root in an authorized admin shell. Requires a recent oc supporting auth can-i --subresource, impersonation rights and an existing research project. 
The idea is to never mount admin credentials into the container.

## commands
```
CTX="$(oc config current-context)"
export OBSERVER_NAMESPACE=claude-lab

./openshift/observer/provision.sh "$CTX" "$OBSERVER_NAMESPACE"
./openshift/observer/provision.sh "$CTX" "$OBSERVER_NAMESPACE" --diff
./openshift/observer/provision.sh "$CTX" "$OBSERVER_NAMESPACE" --apply

./openshift/observer/verify.sh "$CTX"
./run.sh --observer
```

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
| Role — namespaced subset | Core: `pods`, `services`, `resourcequotas`, `events`, `pods/log`; `apps`: `deployments`, `replicasets`, `statefulsets`; `batch`: `jobs`; `metrics.k8s.io`: `pods`; `events.k8s.io`: `events` | Mostly `get`, `list`; `watch` for events; `get` for `pods/log` | Observer namespace only; these permissions are already covered by the ClusterRole |

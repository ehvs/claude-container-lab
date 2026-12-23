# the user OpenShift observer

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

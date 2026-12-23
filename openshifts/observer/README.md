# the user OpenShift observer

Run from the repository root in an authorized admin shell. Requires a recent oc supporting auth can-i --subresource, impersonation rights and an existing research project. 
The idea is to never mount admin credentials into the container.

## commands
```
CTX="$(oc config current-context)"
./openshift/observer/provision.sh "$CTX" research --diff
./openshift/observer/provision.sh "$CTX" research
./openshift/observer/provision.sh "$CTX" research --apply
./openshift/observer/verify.sh "$CTX" default
```

- `research` is nothing but a dummy namespace

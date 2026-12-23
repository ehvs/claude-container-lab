# Claude Code lab

Run Claude Code in Fedora with Podman. Projects live in `workspace/`; the `claude-home` volume keeps your login and settings between sessions.

## Start locally

Use Bash and rootless Podman on Linux or macOS (start your Podman machine first). Create `bin/` and place a verified **Linux** OpenShift 4.x `oc` executable matching the container architecture in `bin/oc`. On macOS, the native Mac binary is for host use only.

```bash
./build.sh
./run.sh
# Inside Fedora:
claude auth login
claude
```

Rebuild with `./build.sh --no-cache` to refresh Claude Code.

## Git and GitHub (optional)

**On the host**, create a [fine-grained GitHub token](https://github.com/settings/personal-access-tokens/new) with an expiry and Contents: Read-only for selected repositories. Pushing requires Contents: Read and write. Exit Fedora first, then run from the repository root in Bash or zsh. Paste the token only at the hidden prompt.

```bash
bash -c 'read -rsp "GitHub token: " token && echo && test -n "$token" && printf %s "$token" | podman secret create github-token -'
podman secret ls
WITH_GITHUB=1 ./run.sh
```

**Inside Fedora**, replace both placeholders with your name and [GitHub email or private noreply address](https://github.com/settings/emails). Commit identity and HTTPS authentication are separate.

```bash
git config --global user.name "Your Name"
git config --global user.email "your-email@example.com"
git config --global init.defaultBranch main
gh auth status --hostname github.com
gh auth setup-git --hostname github.com
git config --global --get user.email
```

Git settings persist in `claude-home`. Use HTTPS remotes. Each GitHub-enabled session exposes `GH_TOKEN` to all container processes, including Claude. Run `./run.sh` without the flag to omit it, or `WITH_GITHUB=1 ./run.sh --observer` for both integrations.

To rotate, exit containers using the secret, revoke the old token on GitHub, run `podman secret rm github-token` on the host and repeat the creation step. Never commit tokens.

## OpenShift observer (optional)

On the host, use a trusted `oc` login and an existing, trusted `research` project. Review the [policy](openshift/observer/clusterrole.yaml) first: access includes logs and workloads across **all current and future namespaces**. These can contain sensitive data even without Secret access.

```bash
CTX="$(oc config current-context)"
./openshift/observer/provision.sh "$CTX" research          # preview only
./openshift/observer/provision.sh "$CTX" research --apply  # confirm ALL
./openshift/observer/verify.sh "$CTX"
./run.sh --observer
# Inside Fedora:
oc whoami  # system:serviceaccount:research:claude-observer
```

## Go

Fedora installs `golang` (Go and gofmt). `GOPATH` is `/home/developer/go`; `$GOPATH/bin` is on `PATH` so tools installed with `go install` persist in the home volume. Verify inside the container with `go version`, `command -v gofmt` and `go env GOPATH`.

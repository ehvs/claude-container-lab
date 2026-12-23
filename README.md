# Claude Code lab

Run Claude Code in Fedora with Podman. Projects live in `workspace/`; the `claude-home` volume keeps your login and settings between sessions.

![Project overview showing a Linux or macOS host running Claude Code in Fedora 43 on rootless Podman, with workspace and home storage mounts and optional GitHub and OpenShift connections.](docs/project-overview.png)

## Start locally

Use Bash and rootless Podman on Linux or macOS (start your Podman machine first). The image build installs `oc` and `kubectl` for the container architecture.

```bash
./build.sh
./run.sh
# Inside Fedora:
claude auth login
claude
```

Rebuild with `./build.sh --no-cache` to refresh Claude Code.

## Git and GitHub (optional)

**On the host**, create a PAT [fine-grained GitHub token](https://github.com/settings/personal-access-tokens/new) with an expiry and the chosen permissions. Take note of the TOKEN once provided.

```bash
bash -c 'read -rsp "GitHub token: " token && echo && test -n "$token" && printf %s "$token" | podman secret create github-token -'
podman secret ls
WITH_GITHUB=1 ./run.sh
```

**Inside Fedora**, replace both placeholders with name and [GitHub email or private noreply address](https://github.com/settings/emails).
```bash
git config --global user.name "Your Name"
git config --global user.email "your-email@example.com"
```

Git settings persist in `claude-home`. Use HTTPS remotes. Each GitHub-enabled session exposes `GH_TOKEN` to all container processes, including Claude. Omit `WITH_GITHUB=1` to launch without the token. Use `WITH_GITHUB=1 ./run.sh --ocp-bot` for both integrations.

To rotate, exit containers using the secret, revoke the old token on GitHub, run `podman secret rm github-token` on the host and repeat the creation step. Never commit tokens.

## OpenShift ServiceAccount `ocp-bot`

On the host, use a trusted `oc` login and an existing OpenShift project. The ClusterRole grants read access to workloads and pod logs across current and future namespaces. It also grants `create` on selected core resources, including pods, namespaces, and persistent volumes. Pod creation can indirectly expose Secrets, subject to cluster admission policies. [ClusterRole](openshifts/ocp-bot/clusterrole.yaml)

See the [ServiceAccount setup instructions](openshifts/ocp-bot/README.md) to provision and run `ocp-bot`.

## Go

Fedora installs `golang` (Go and gofmt). `GOPATH` is `/home/developer/go`; `$GOPATH/bin` is on `PATH` so tools installed with `go install` persist in the home volume. Verify inside the container with `go version`, `command -v gofmt` and `go env GOPATH`.

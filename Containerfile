# ============================================================
# Stage 1: Install Claude Code
# ============================================================

FROM fedora:43 AS claude-installer

RUN dnf -y install \
        bash \
        curl \
        ca-certificates \
        coreutils \
    && dnf clean all

# Install Claude Code
RUN curl -fsSL https://claude.ai/install.sh \
        -o /tmp/install-claude.sh && \
    bash /tmp/install-claude.sh

# Copy the actual executable, resolving symbolic links
RUN install -D -m 0755 \
        "$(readlink -f /root/.local/bin/claude)" \
        /opt/claude/claude

# ============================================================
# Stage 2: Development environment
# ============================================================

FROM fedora:43

# System dependencies
RUN dnf -y update && \
    dnf -y install \
        bash \
        bash-completion \
        curl \
        git \
        gh \
        jq \
        openssh-clients \
        python3 \
        python3-pip \
        python3-devel \
        golang \
        gcc \
        gcc-c++ \
        make \
        findutils \
        procps-ng \
        which \
        tar \
        gzip \
        ca-certificates \
        shadow-utils \
        vim-enhanced \
        unzip \
        bzip2 \
        xz \
    && dnf clean all

# ============================================================
# Non-root development user
# ============================================================

ARG DEV_UID=501
ARG DEV_GID=1000

RUN groupadd -g ${DEV_GID} developer && \
    useradd -m \
        -u ${DEV_UID} \
        -g developer \
        -s /bin/bash \
        developer

# ============================================================
# Install Claude Code system-wide
# ============================================================

COPY --from=claude-installer \
    /opt/claude/claude \
    /usr/local/bin/claude

RUN chmod 755 /usr/local/bin/claude

# Manage Claude updates through image rebuilds
ENV DISABLE_AUTOUPDATER=1

# Golang environment
ENV GOPATH=/home/developer/go

# System executables and Go tools
ENV PATH="/usr/local/bin:${PATH}:${GOPATH}/bin"

# ============================================================
# Kubernetes and OpenShift clients
# ============================================================

ARG OC_VERSION=stable-4.22

RUN set -eux; \
    case "$(uname -m)" in \
        x86_64)  OC_ARCH="x86_64" ;; \
        aarch64) OC_ARCH="aarch64" ;; \
        *) echo "Unsupported architecture"; exit 1 ;; \
    esac; \
    curl -fsSL \
        "https://mirror.openshift.com/pub/openshift-v4/${OC_ARCH}/clients/ocp/${OC_VERSION}/openshift-client-linux.tar.gz" \
        -o /tmp/openshift-client.tar.gz; \
    tar -xzf /tmp/openshift-client.tar.gz \
        -C /usr/local/bin oc kubectl; \
    chmod 755 /usr/local/bin/oc /usr/local/bin/kubectl; \
    rm -f /tmp/openshift-client.tar.gz; \
    oc version --client; \
    oc version --client | grep -Eq '^Client Version: 4\.'; \
    kubectl version --client

# Bash completions
RUN mkdir -p /etc/bash_completion.d && \
    oc completion bash > /etc/bash_completion.d/oc && \
    kubectl completion bash > /etc/bash_completion.d/kubectl && \
    gh completion -s bash > /etc/bash_completion.d/gh
# ============================================================
# Bash configuration
# ============================================================

COPY config/bashrc /etc/claude-bashrc

RUN chmod 644 /etc/claude-bashrc

# ============================================================
# Runtime environment
# ============================================================

ENV HOME=/home/developer

USER developer

WORKDIR /workspace

# Verify development environment
RUN claude --version && \
    go version && \
    command -v gofmt && \
    git --version && \
    gh --version && \
    oc version --client && \
    kubectl version --client

CMD ["/bin/bash", "--rcfile", "/etc/claude-bashrc", "-i"]

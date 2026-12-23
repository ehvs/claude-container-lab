FROM fedora:44 AS installer
RUN curl -fsSL https://claude.ai/install.sh -o /tmp/install.sh && bash /tmp/install.sh && cp -L /root/.local/bin/claude /opt/claude
FROM fedora:44
ARG DEV_UID
RUN dnf install -y git gh jq golang python3 python3-pip make gcc openssh-clients tar gzip shadow-utils && dnf clean all
COPY --from=installer /opt/claude /usr/local/bin/claude
COPY bin/oc /usr/local/bin/oc
RUN chmod 755 /usr/local/bin/oc /usr/local/bin/claude && ln -s /usr/local/bin/oc /usr/local/bin/kubectl && groupadd -g 1000 developer && useradd -m -u "$DEV_UID" -g developer -s /bin/bash developer
ENV HOME=/home/developer DISABLE_AUTOUPDATER=1
ENV GOPATH=/home/developer/go
ENV PATH="/usr/local/bin:/usr/bin:${PATH}:${GOPATH}/bin"
USER developer
WORKDIR /workspace
RUN go version && command -v gofmt && test "$(go env GOPATH)" = "$GOPATH"
RUN oc version --client && claude --version
CMD ["/bin/bash","-i"]

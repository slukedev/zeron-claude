FROM debian:12-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git bash procps tini openssh-client ripgrep \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash agent
USER agent
WORKDIR /home/agent
ENV PATH=/home/agent/.local/bin:/usr/local/bin:$PATH

RUN curl -fsSL https://claude.ai/install.sh | bash
# Zeron's installer tries to register a background service, which can't work
# in a container, so its exit code is ignored and the binary is checked instead.
RUN (curl -fsSL https://zeron.sh/install.sh | sh || true) \
 && command -v claude && command -v zeron

# Copy binaries out of the home folder so the persistent home volume never hides them.
USER root
RUN for b in claude zeron; do \
      install -m 755 "$(readlink -f "$(su agent -c "PATH=$PATH command -v $b")")" /usr/local/bin/$b; \
    done
USER agent

ENTRYPOINT ["tini", "--"]
CMD ["zeron", "headless"]

FROM debian:12-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git bash procps tini openssh-client ripgrep \
      util-linux xz-utils unzip \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash agent \
 && mkdir -p /opt/tools && chown agent:agent /opt/tools

# Install both tools into /opt/tools, not the home folder, so the persistent
# home volume (logins, sessions) never hides them or freezes their version.
USER agent
ENV USER=agent
RUN HOME=/opt/tools bash -c 'set -euo pipefail; curl -fsSL https://claude.ai/install.sh | bash'
RUN HOME=/opt/tools bash -c 'set -euo pipefail; curl -fsSL https://zeron.sh/install.sh | sh'

USER root
RUN ln -sf "$(readlink -f /opt/tools/.local/bin/claude)" /usr/local/bin/claude \
 && ln -sf /opt/tools/.zeron/app/current/zeron /usr/local/bin/zeron \
 && claude --version \
 && test -x /opt/tools/.zeron/app/current/zeron

USER agent
ENV HOME=/home/agent
WORKDIR /home/agent

ENTRYPOINT ["tini", "--"]
CMD ["zeron", "headless"]

FROM ubuntu:24.04

# The lib* packages are there because Zeron's binary is shared with its desktop
# app and links GUI and audio libraries even when it runs headless.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git bash procps tini openssh-client ripgrep \
      util-linux xz-utils unzip \
      libasound2t64 libfontconfig1 libfreetype6 libzstd1 \
      libxkbcommon0 libxkbcommon-x11-0 libwayland-client0 libwayland-cursor0 \
      libx11-6 libx11-xcb1 libxcb1 libxcursor1 libxi6 libxrandr2 \
      libvulkan1 libgl1 \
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

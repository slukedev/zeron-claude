# syntax=docker/dockerfile:1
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

# Ubuntu's image ships a user with ID 1000; replace it so "agent" is 1000,
# the ID Umbrel normally uses for app data folders.
RUN userdel -r ubuntu 2>/dev/null || true \
 && useradd -m -u 1000 -s /bin/bash agent \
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

# Startup: as root, make sure agent owns its data folder (whoever created the
# volume), then drop to agent for good before anything else runs.
COPY --chmod=755 <<'EOF' /usr/local/bin/start
#!/bin/sh
set -e
if [ "$(id -u)" = "0" ]; then
  mkdir -p /home/agent/projects
  if [ "$(stat -c %u /home/agent)" != "1000" ] || [ -n "$(find /home/agent -xdev ! -user 1000 -print -quit)" ]; then
    chown -R agent:agent /home/agent
  fi
  exec setpriv --reuid=agent --regid=agent --init-groups env HOME=/home/agent USER=agent "$@"
fi
exec "$@"
EOF

ENV HOME=/home/agent
WORKDIR /home/agent

ENTRYPOINT ["tini", "--", "start"]
CMD ["zeron", "headless"]

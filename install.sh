#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v wpctl >/dev/null 2>&1; then
  echo "Warning: wpctl not found. This script targets PipeWire + WirePlumber." >&2
fi

mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
cp "$REPO_DIR/bin/lock-audio-watch.sh" "$HOME/.local/bin/lock-audio-watch.sh"
chmod +x "$HOME/.local/bin/lock-audio-watch.sh"

cp "$REPO_DIR/systemd/lock-audio-watch.service" "$HOME/.config/systemd/user/lock-audio-watch.service"

systemctl --user daemon-reload
systemctl --user enable --now lock-audio-watch.service
systemctl --user status --no-pager lock-audio-watch.service

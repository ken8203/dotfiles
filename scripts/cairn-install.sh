#!/bin/sh
set -e

# Built from a clone, kept up to date, so every machine runs the version its
# coordinator speaks to over `cairn __machine`.
CAIRN_DIR="${CAIRN_DIR:-$HOME/me/cairn}"
BIN="$HOME/.local/bin"

if ! command -v go >/dev/null 2>&1; then
  echo "Skipping cairn: Go is not installed." >&2
  exit 0
fi
if [ -d "$CAIRN_DIR" ]; then
  git -C "$CAIRN_DIR" pull -q --ff-only || echo "cairn: $CAIRN_DIR has local changes; building it as it is." >&2
else
  git clone -q https://github.com/ken8203/cairn.git "$CAIRN_DIR"
fi
make -C "$CAIRN_DIR" install PREFIX="$HOME/.local"

# Installs cairn's Claude Code and Codex plugin; Codex's hooks still need trusting in /hooks.
"$BIN/cairn" setup || echo "cairn setup needs attention; run \`cairn doctor\`." >&2

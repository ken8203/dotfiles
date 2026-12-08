#!/bin/sh
set -e

# Builds the outpost-top dashboard into one native binary in ~/.local/bin.
cd "$(dirname "$0")/../outpost-top"

if ! command -v npm >/dev/null 2>&1; then
  echo "Skipping outpost-top: npm is not installed." >&2
  exit 0
fi
npm ci --silent
npx scriptc build app.ts -o outpost-top
install -m 755 outpost-top "$HOME/.local/bin/outpost-top"

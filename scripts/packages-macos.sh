#!/bin/sh
# Install everything in Brewfile, bootstrapping Homebrew if it isn't there yet.
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if ! command -v brew >/dev/null 2>&1; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

echo "Installing dependencies..."
brew bundle --file="$DOTFILES_DIR/Brewfile"

# No Homebrew formula yet, and brew bundle's npm entry can't run fnm's npm under its sanitized PATH.
if command -v agent-desktop >/dev/null 2>&1; then
  :
elif command -v npm >/dev/null 2>&1; then
  npm install -g agent-desktop
else
  echo "Skipping agent-desktop: npm not found, install a Node version with fnm first" >&2
fi

# Helix Mono has no Homebrew cask.
if ! ls "$HOME/Library/Fonts"/HelixMono-*.ttf >/dev/null 2>&1; then
  echo "Installing Helix Mono..."
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/helix-mono.zip" https://github.com/HelixDB/helix-mono/releases/download/v1.0/HelixMono-1.0.zip
  unzip -q "$tmp/helix-mono.zip" -d "$tmp"
  cp "$tmp"/HelixMono/ttf/*.ttf "$HOME/Library/Fonts/"
  rm -rf "$tmp"
fi

# Rex keeps its terminal font in app defaults rather than init.lua.
defaults write com.superlogical.rex Workspace.terminalFontName -string "Helix Mono"
defaults write com.superlogical.rex Workspace.terminalFallbackFontNames -array "Noto Sans CJK TC"

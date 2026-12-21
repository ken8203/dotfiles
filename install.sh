#!/bin/sh
set -e

# Resolve the directory this script lives in, so it works regardless of where
# the dotfiles repo is checked out.
DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
OS="$(uname -s)"

echo "Installing dotfiles for $OS..."

# GUI packages are macOS-only; Linux is treated as a headless dev box.
PACKAGES="zsh git tmux starship vim bat revdiff agents"

case "$OS" in
  Darwin)
    PACKAGES="$PACKAGES ghostty rex cairn"
    "$DOTFILES_DIR/scripts/packages-macos.sh"
    ;;
  Linux)
    "$DOTFILES_DIR/scripts/packages-linux.sh"
    ;;
  *)
    echo "Unsupported OS: $OS" >&2
    exit 1
    ;;
esac

# Create symlinks
echo "Creating symlinks..."
cd "$DOTFILES_DIR"
# shellcheck disable=SC2086 # $PACKAGES is a deliberate argument list
stow --target="$HOME" $PACKAGES

# Every machine that takes workers runs cairn too.
echo "Installing cairn..."
"$DOTFILES_DIR/scripts/cairn-install.sh"

if [ "$OS" = Darwin ]; then
  echo "Building outpost-top..."
  "$DOTFILES_DIR/scripts/outpost-top-install.sh"
  echo "Scheduling the daily outpost prune..."
  "$DOTFILES_DIR/scripts/outpost-prune-schedule.sh"
fi

# Install git hooks
if command -v prek >/dev/null 2>&1; then
  echo "Installing git hooks..."
  prek install
else
  echo "Skipping git hooks: prek is not installed." >&2
fi

# Install global skills (managed by skills.sh) from the stowed lock file
echo "Installing skills..."
"$DOTFILES_DIR/scripts/skills-restore.sh"

if command -v claude >/dev/null 2>&1; then
  echo "Installing pstack..."
  claude plugin marketplace add cursor/plugins
  claude plugin install pstack@cursor-plugins

  # claude.ai connectors cost tokens on every request and go unused in the CLI.
  # Set in settings.json, not the shell, so workers started outside zsh get it too.
  echo "Turning off claude.ai connectors in Claude Code..."
  settings="$HOME/.claude/settings.json"
  mkdir -p "$HOME/.claude"
  [ -f "$settings" ] || echo '{}' > "$settings"
  jq '.env.ENABLE_CLAUDEAI_MCP_SERVERS = "false"' "$settings" > "$settings.tmp"
  mv "$settings.tmp" "$settings"
else
  echo "Skipping pstack: Claude Code is not installed." >&2
fi

echo "Done! Restart your terminal."

#!/bin/sh
# Installs the launchd agent that runs outpost-prune-daily at 13:00, or on wake
# when the Mac slept through it.
set -e
label=dotfiles.outpost-prune
plist=$HOME/Library/LaunchAgents/$label.plist
script="$(cd "$(dirname "$0")" && pwd)/outpost-prune-daily"
tmp=$(mktemp)
cat >"$tmp" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>$script</string></array>
  <key>StartCalendarInterval</key><dict><key>Hour</key><integer>13</integer><key>Minute</key><integer>0</integer></dict>
  <key>StandardOutPath</key><string>$HOME/Library/Logs/outpost-prune.log</string>
  <key>StandardErrorPath</key><string>$HOME/Library/Logs/outpost-prune.log</string>
</dict>
</plist>
PLIST
if cmp -s "$tmp" "$plist"; then
  rm "$tmp"
else
  mkdir -p "$(dirname "$plist")"
  mv "$tmp" "$plist"
  launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
fi
launchctl print "gui/$(id -u)/$label" >/dev/null 2>&1 || launchctl bootstrap "gui/$(id -u)" "$plist"

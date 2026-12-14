#!/bin/zsh
# Stops and removes the load guard agent. Leaves the state folder and SwiftBar settings alone.

set -euo pipefail
launchctl bootout "gui/$(id -u)/local.load-guard" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/local.load-guard.plist" "$HOME/.local/share/load-guard/PAUSED"
print "load guard removed"

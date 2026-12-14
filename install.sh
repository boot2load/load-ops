#!/bin/zsh
# Installs or updates load-ops on this Mac. Safe to run again.
#   - load guard: launchd agent local.load-guard (starts at login, restarts if it stops)
#   - SwiftBar:   plugin folder set to this repo's swiftbar/ (if SwiftBar is installed)

set -euo pipefail
source "${0:A:h}/lib/common.sh"

uid=$(id -u)
plist=$HOME/Library/LaunchAgents/local.load-guard.plist
mkdir -p "$LOADOPS_STATE" "${plist:h}"
chmod +x "$LOADOPS_DIR"/bin/load-ops "$LOADOPS_DIR"/load-guard/*.sh "$LOADOPS_DIR"/swiftbar/*.sh

rm -f "$plist"   # never write through an old symlink
sed -e "s#__LOADOPS_DIR__#$LOADOPS_DIR#g" -e "s#__STATE_DIR__#$LOADOPS_STATE#g" \
  "$LOADOPS_DIR/launchd/local.load-guard.plist.template" > "$plist"
plutil -lint -s "$plist"
launchctl bootout "gui/$uid/local.load-guard" 2>/dev/null || true
launchctl bootstrap "gui/$uid" "$plist"
sleep 1
print "load guard: $(launchctl print "gui/$uid/local.load-guard" | awk '/^\tstate =/ { print $3; exit }')"

if [[ -d /Applications/SwiftBar.app ]]; then
  defaults write com.ameba.SwiftBar PluginDirectory "$LOADOPS_DIR/swiftbar"
  pkill -x SwiftBar 2>/dev/null || true
  sleep 1
  open -g -a SwiftBar
  print "SwiftBar plugins: $LOADOPS_DIR/swiftbar"
fi

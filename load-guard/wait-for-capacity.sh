#!/bin/zsh
# Waits until the load guard is not paused, then runs the given command.
# Use it in front of heavy jobs (builds, test suites):  wait-for-capacity.sh npm test

source "${0:A:h:h}/lib/common.sh"

# Wait only while a running guard holds the pause, never on a flag left behind.
guard_running() { kill -0 "$(<$LOADOPS_STATE/pid 2>/dev/null || print 0)" 2>/dev/null; }
while [[ -e $LOADOPS_STATE/PAUSED ]] && guard_running; do sleep 15; done
exec "$@"

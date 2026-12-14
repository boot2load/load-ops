#!/bin/zsh
# Waits until the load guard is not paused, then runs the given command.
# Use it in front of heavy jobs (builds, test suites):  wait-for-capacity.sh npm test

source "${0:A:h:h}/lib/common.sh"

while [[ -e $LOADOPS_STATE/PAUSED ]]; do sleep 15; done
exec "$@"

# Shared settings for load-ops scripts. Sourced, not run.

LOADOPS_DIR=${LOADOPS_DIR:-${${(%):-%x}:A:h:h}}
LOADOPS_STATE=${LOADOPS_STATE:-$HOME/.local/share/load-guard}
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

[[ -f $LOADOPS_DIR/config.sh ]] && source "$LOADOPS_DIR/config.sh"

: ${GUARD_PAUSE_AT:=75} ${GUARD_CLEAR_BELOW:=65} ${GUARD_FREEZE_AT:=90} ${GUARD_RESUME_BELOW:=80}
: ${GUARD_FREEZE_PATTERN:=} ${GUARD_PAUSE_DIR:=} ${GUARD_INTERVAL:=8}
: ${RUNNER_SERVICE:=} ${RUNNER_DIR:=$HOME/actions-runner} ${RUNNER_REPO_URL:=}
: ${RUNNER_LOG:=$HOME/Library/Logs/$RUNNER_SERVICE/stdout.log}

# Local time for display, e.g. "Dec 13 4:51 PM".
loadops_time() { date -r "$1" '+%b %-d %-I:%M %p'; }
setopt extendedglob

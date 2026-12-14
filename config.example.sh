# load-ops configuration.
# Copy to config.sh (ignored by git) and adjust. Every setting is optional.

# --- Load guard -------------------------------------------------------------
# Pause cooperating jobs at or above this CPU or RAM percentage (two samples in a row).
GUARD_PAUSE_AT=75
# Clear the pause when both are below this percentage (two samples in a row).
GUARD_CLEAR_BELOW=65
# Freeze matching processes (SIGSTOP) at or above this RAM percentage...
GUARD_FREEZE_AT=90
# ...and resume them (SIGCONT) below this one.
GUARD_RESUME_BELOW=80
# pkill -f pattern for processes that may be frozen. Empty disables freezing.
GUARD_FREEZE_PATTERN=""
# Optional directory of a cooperating rate limiter. While paused, the guard writes
# PAUSE_UNTIL (epoch milliseconds) there. Empty disables it.
GUARD_PAUSE_DIR=""
# Seconds between samples.
GUARD_INTERVAL=8

# --- GitHub Actions runner plugin -------------------------------------------
# launchd label of the self-hosted runner service, as created by ./svc.sh install.
RUNNER_SERVICE="actions.runner.OWNER-REPO.RUNNER_NAME"
# The runner's stdout log.
RUNNER_LOG="$HOME/Library/Logs/$RUNNER_SERVICE/stdout.log"
# The runner's install folder (used by "Start runner").
RUNNER_DIR="$HOME/actions-runner"
# Links shown in the menu.
RUNNER_REPO_URL="https://github.com/OWNER/REPO"

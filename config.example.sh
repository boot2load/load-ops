# load-ops settings for this Mac.
# Lives at ~/.config/load-ops/config.sh. Uncomment a line to change it; the guard rereads this
# file every few seconds. `load-ops set` and the menu bar's Settings write here too.

# --- Load guard -------------------------------------------------------------
# Pause cooperating jobs at or above this CPU or RAM percentage (two samples in a row).
#GUARD_PAUSE_AT=75
# Clear the pause when both are below this percentage (two samples in a row).
#GUARD_CLEAR_BELOW=65
# Freeze matching processes (SIGSTOP) at or above this RAM percentage...
#GUARD_FREEZE_AT=90
# ...and resume them (SIGCONT) below this one.
#GUARD_RESUME_BELOW=80
# Seconds between samples (2-60).
#GUARD_INTERVAL=8
# pkill -f pattern of processes that may be frozen. Empty disables freezing.
#GUARD_FREEZE_PATTERN='node my-batch-job\.mjs'
# Optional directory of a cooperating rate limiter. While paused, the guard writes
# PAUSE_UNTIL (epoch milliseconds) there. Empty disables it.
#GUARD_PAUSE_DIR=''

# --- GitHub Actions runner menu bar plugin ---------------------------------
# Detected automatically from the runner's launchd service; set these only to override.
#RUNNER_SERVICE='actions.runner.OWNER-REPO.RUNNER_NAME'
#RUNNER_REPO_URL='https://github.com/OWNER/REPO'

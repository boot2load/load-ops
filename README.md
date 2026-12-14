# load-ops

A small load guard and menu bar status for a macOS machine that runs builds, tests and CI jobs in the background.

The guard keeps CPU and RAM under a ceiling (75% by default). When the machine gets busier than that, it pauses cooperating jobs instead of letting them push it into swap. Three [SwiftBar](https://github.com/swiftbar/SwiftBar) plugins show what's going on at a glance: the load guard, a self-hosted GitHub Actions runner, and Colima.

## What's inside

| Path | What it does |
|---|---|
| `load-guard/guard.sh` | Samples CPU and RAM every few seconds. At or above the ceiling for two samples it **pauses**: it creates a `PAUSED` flag that cooperating jobs check before starting. At or above 90% RAM it can **freeze** processes that match a pattern (SIGSTOP), and resumes them below 80%. It clears below 65%. |
| `load-guard/wait-for-capacity.sh` | Put it in front of a heavy command to wait for capacity first: `wait-for-capacity.sh npm test`. |
| `launchd/local.load-guard.plist.template` | Runs the guard as a launchd agent: it starts at login and restarts if it stops. `install.sh` fills in the paths. |
| `swiftbar/loadguard.10s.sh` | Menu bar: CPU · RAM, green under the ceiling, amber when paused, red at the freeze level, with recent guard events. |
| `swiftbar/gh-runner.10s.sh` | Menu bar: a self-hosted GitHub Actions runner. 🟢 idle, 🟡 running a job, 🔴 last job failed or was cancelled, ⚪ offline. It reads only the runner's own log; no network calls or tokens. |
| `swiftbar/colima.30s.sh` | Menu bar: Colima status and resources, with start, stop and restart. |
| `lib/common.sh` | Shared settings and helpers. |

The guard can't throttle a job it doesn't control, such as a CI job. Cap those at the source instead, e.g. `VITEST_MAX_WORKERS=5` in the runner's `.env`.

## Requirements

- macOS (uses `memory_pressure`, `top`, `launchctl`)
- [SwiftBar](https://github.com/swiftbar/SwiftBar) for the menu bar plugins: `brew install --cask swiftbar`

## Install

    git clone https://github.com/boot2load/load-ops.git ~/load-ops
    cd ~/load-ops
    cp config.example.sh config.sh    # optional: set limits and your runner's details
    ./install.sh

`install.sh` is safe to run again after any change. `./uninstall.sh` removes the launchd agent.

The agent and SwiftBar run the scripts straight from the clone, so edits take effect on the next refresh. After changing the guard itself, restart it:

    launchctl kickstart -k gui/$(id -u)/local.load-guard

## Configuration

All settings live in `config.sh` (ignored by git); `config.example.sh` documents each one. The main ones:

| Setting | Default | Meaning |
|---|---|---|
| `GUARD_PAUSE_AT` / `GUARD_CLEAR_BELOW` | 75 / 65 | Pause and clear thresholds, % CPU or RAM |
| `GUARD_FREEZE_AT` / `GUARD_RESUME_BELOW` | 90 / 80 | Freeze and resume thresholds, % RAM |
| `GUARD_FREEZE_PATTERN` | empty (off) | `pkill -f` pattern for processes that may be frozen |
| `RUNNER_SERVICE` | — | launchd label of the runner service |
| `RUNNER_REPO_URL` | — | Repository URL for the menu links |

## Using the pause flag in your own jobs

Any script can cooperate by waiting while `~/.local/share/load-guard/PAUSED` exists:

    while [ -e "$HOME/.local/share/load-guard/PAUSED" ]; do sleep 15; done

or by running through `load-guard/wait-for-capacity.sh`.

## Files the guard writes

In `~/.local/share/load-guard/`:

| File | Contents |
|---|---|
| `status` | Latest sample: epoch, CPU, RAM and state |
| `guard.log` | Pauses, freezes and clears, in local time |
| `PAUSED` | Present while paused |

## License

MIT. See [LICENSE](LICENSE).

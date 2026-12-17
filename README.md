# load-ops

A small load guard and menu bar status for a macOS machine that runs builds, tests and CI jobs in the background.

The guard keeps CPU and RAM under a ceiling (75% by default). When the machine gets busier than that, it pauses cooperating jobs instead of letting them push it into swap. Three [SwiftBar](https://github.com/swiftbar/SwiftBar) / [xbar](https://github.com/matryer/xbar) plugins show what's going on at a glance: the load guard with this Mac's specs, a self-hosted GitHub Actions runner, and [Colima](https://github.com/abiosoft/colima).

## What's inside

| Path | What it does |
|---|---|
| `load-guard/guard.sh` | Samples CPU and RAM every few seconds. At or above the limit for two samples it **pauses**: it creates a `PAUSED` flag that cooperating jobs check before starting. At or above 90% RAM it can **freeze** processes that match a pattern (SIGSTOP), and resumes them below 80%. It clears below 65%. It rereads its settings every sample. When it stops or restarts, it resumes anything it froze and removes the pause flag, so nothing is left waiting. |
| `bin/load-ops` | Command line: status, machine specs, and the settings (see below). |
| `load-guard/wait-for-capacity.sh` | Put it in front of a heavy command to wait for capacity first: `wait-for-capacity.sh npm test`. |
| `launchd/local.load-guard.plist.template` | Runs the guard as a launchd agent: it starts at login and restarts if it stops. `install.sh` fills in the paths. |
| `swiftbar/loadguard.10s.sh` | Menu bar: CPU · RAM, green under the limit, amber when paused, red at the freeze level. Shows this Mac's model, chip, cores and RAM, the limits in GB and cores, recent guard events, and a **Settings** menu. |
| `swiftbar/gh-runner.10s.sh` | Menu bar: the self-hosted GitHub Actions runners on this Mac, one dot each, with the time for a running or failed job, e.g. `🔨 🟡12m 🟢 🔴3h`. 🟢 idle, 🟡 running a job, 🔴 last job failed or was cancelled, ⚪ offline. Finds the runners by itself and reads only their logs; no network calls or tokens. |
| `swiftbar/colima.30s.sh` | Menu bar: Colima status and resources, with start, stop and restart. |
| `lib/common.sh` | Shared helpers and the built-in default limits. |

Each plugin is a **single file**. Copied alone into any SwiftBar or xbar plugin folder it still works: the load guard plugin then samples CPU and RAM itself and colours them against its own limits.

The guard can't throttle a job it doesn't control, such as a CI job. Cap those at the source instead, e.g. `VITEST_MAX_WORKERS=5` in the runner's `.env`.

## Requirements

- macOS (uses `memory_pressure`, `top`, `sysctl`, `launchctl`)
- [SwiftBar](https://github.com/swiftbar/SwiftBar) for the menu bar plugins: `brew install --cask swiftbar` (xbar works too)

## Install

With [Homebrew](https://brew.sh):

    brew install boot2load/tap/load-ops
    brew services start load-ops                 # the guard, as a login service
    defaults write com.ameba.SwiftBar PluginDirectory "$(brew --prefix load-ops)/libexec/swiftbar"

Or from a clone:

    git clone https://github.com/boot2load/load-ops.git ~/load-ops
    ~/load-ops/install.sh

With a clone, `install.sh` is safe to run again after any change and `./uninstall.sh` removes the launchd agent. To have the command on your PATH:

    ln -s ~/load-ops/bin/load-ops /usr/local/bin/load-ops

Tab completion for zsh comes with the Homebrew install. From a clone, add this to `~/.zshrc` before `compinit`:

    fpath+=(~/load-ops/completions)

## Changing the limits

Use whichever is handiest. They all end up in `~/.config/load-ops/config.sh`, and the running guard picks up changes within one sample.

| Where | How |
|---|---|
| Menu bar | Load guard menu → **Settings** → *Pause at* / *Freeze at*, *Edit config file…*, *Restore defaults* |
| Command line | `load-ops set pause 70`, `load-ops set freeze 85`, `load-ops unset pause`, `load-ops reset`, `load-ops config` |
| Config file | `load-ops edit` opens it; [config.example.sh](config.example.sh) documents every setting |
| Code | `loadops_defaults` in [lib/common.sh](lib/common.sh) holds the built-in defaults |
| Plugin alone | xbar's plugin settings, or the two defaults at the top of `loadguard.10s.sh` |

The limits are checked before they're saved: each must be 10–99%, the clear level must be below the pause level, and the resume level below the freeze level. Raising a limit past its lower partner moves the partner 10 points below it. If a hand-edited file is invalid, the guard logs why and keeps its last good settings.

| Setting | Default | Meaning |
|---|---|---|
| `GUARD_PAUSE_AT` / `GUARD_CLEAR_BELOW` | 75 / 65 | Pause and clear, % CPU or RAM |
| `GUARD_FREEZE_AT` / `GUARD_RESUME_BELOW` | 90 / 80 | Freeze and resume, % RAM |
| `GUARD_INTERVAL` | 8 | Seconds between samples |
| `GUARD_FREEZE_PATTERN` | empty (off) | `pkill -f` pattern of processes that may be frozen |
| `RUNNER_SERVICE`, `RUNNER_REPO_URL` | detected | Show only these runners (launchd labels, space- or comma-separated); override the repository link |

## Command line

    $ load-ops specs
    MacBook Pro (Mac15,6) · Apple M3 Pro · 12 cores (6 performance, 6 efficiency) · 36 GB RAM · macOS 15.5
    $ load-ops status
    guard: OK · CPU 4% · RAM 13% · sampled 2s ago
    limits: pause 75% · clear 65% · freeze 90% · resume 80%
    $ load-ops set pause 70
    GUARD_PAUSE_AT=70

## Using the pause flag in your own jobs

Any script can cooperate by waiting while `~/.local/share/load-guard/PAUSED` exists:

    while [ -e "$HOME/.local/share/load-guard/PAUSED" ]; do sleep 15; done

or by running through `load-guard/wait-for-capacity.sh`.

## Files the guard writes

In `~/.local/share/load-guard/`:

| File | Contents |
|---|---|
| `status` | Latest sample: time, CPU, RAM, state and the limits in effect |
| `guard.log` | Starts, setting changes, pauses, freezes and clears, in local time |
| `specs` | This Mac's model, chip, cores, RAM and macOS version |
| `PAUSED` | Present while paused |

## License

MIT. See [LICENSE](LICENSE).

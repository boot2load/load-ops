# Shared settings and helpers for load-ops. Sourced, not run.

LOADOPS_DIR=${LOADOPS_DIR:-${${(%):-%x}:A:h:h}}
LOADOPS_STATE=${LOADOPS_STATE:-$HOME/.local/share/load-guard}
LOADOPS_CONFIG=${LOADOPS_CONFIG:-$HOME/.config/load-ops/config.sh}
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
setopt extendedglob

# Settings that can be changed, with their meaning (used by `load-ops config` and `load-ops set`).
typeset -gA LOADOPS_KEYS=(
  GUARD_PAUSE_AT      'pause cooperating jobs at or above this CPU or RAM %'
  GUARD_CLEAR_BELOW   'clear the pause below this CPU and RAM %'
  GUARD_FREEZE_AT     'freeze GUARD_FREEZE_PATTERN processes at or above this RAM %'
  GUARD_RESUME_BELOW  'resume frozen processes below this RAM %'
  GUARD_INTERVAL      'seconds between samples'
  GUARD_FREEZE_PATTERN 'pkill -f pattern of processes that may be frozen (empty: off)'
  GUARD_PAUSE_DIR     'directory of a cooperating rate limiter (empty: off)'
)

# Built-in defaults: the "code" way to change them for every machine.
loadops_defaults() {
  GUARD_PAUSE_AT=75 GUARD_CLEAR_BELOW=65 GUARD_FREEZE_AT=90 GUARD_RESUME_BELOW=80
  GUARD_INTERVAL=8 GUARD_FREEZE_PATTERN='' GUARD_PAUSE_DIR=''
}

# Prints any problems with the current values to stderr; returns 1 if there are any.
loadops_check() {
  local k errs=()
  for k in GUARD_PAUSE_AT GUARD_CLEAR_BELOW GUARD_FREEZE_AT GUARD_RESUME_BELOW; do
    [[ ${(P)k} == <10-99> ]] || errs+=("$k must be a whole number from 10 to 99 (is '${(P)k}')")
  done
  [[ $GUARD_INTERVAL == <2-60> ]] || errs+=("GUARD_INTERVAL must be 2 to 60 seconds (is '$GUARD_INTERVAL')")
  if (( ! $#errs )); then
    (( GUARD_CLEAR_BELOW < GUARD_PAUSE_AT ))  || errs+=("GUARD_CLEAR_BELOW ($GUARD_CLEAR_BELOW) must be below GUARD_PAUSE_AT ($GUARD_PAUSE_AT)")
    (( GUARD_RESUME_BELOW < GUARD_FREEZE_AT )) || errs+=("GUARD_RESUME_BELOW ($GUARD_RESUME_BELOW) must be below GUARD_FREEZE_AT ($GUARD_FREEZE_AT)")
    (( GUARD_PAUSE_AT <= GUARD_FREEZE_AT ))   || errs+=("GUARD_PAUSE_AT ($GUARD_PAUSE_AT) must not be above GUARD_FREEZE_AT ($GUARD_FREEZE_AT)")
  fi
  (( $#errs )) && { print -u2 -l -- $errs; return 1 }
  return 0
}

# Defaults, then the config file. Returns 1 (and prints why) if the result is invalid.
loadops_load_config() {
  loadops_defaults
  if [[ -f $LOADOPS_CONFIG ]]; then
    source "$LOADOPS_CONFIG" || { print -u2 "could not read $LOADOPS_CONFIG"; return 1 }
  fi
  loadops_check
}

# Machine specs, cached in $LOADOPS_STATE/specs (6 lines: id, model, chip, cores, RAM GB, macOS).
loadops_specs() {
  local f=$LOADOPS_STATE/specs id=$(sysctl -n hw.model)
  if [[ ! -s $f || $(head -1 "$f") != $id || $(tail -1 "$f") != "macOS $(sw_vers -productVersion)" ]]; then
    mkdir -p "$LOADOPS_STATE"
    local name=$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Model Name/ { print $2; exit }')
    local n=$(sysctl -n hw.ncpu) p=$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null) e=$(sysctl -n hw.perflevel1.physicalcpu 2>/dev/null)
    local cores="$n cores"; [[ -n $p && -n $e ]] && cores="$n cores ($p performance, $e efficiency)"
    print -l -- "$id" "${name:-$id}" "$(sysctl -n machdep.cpu.brand_string)" "$cores" \
      $(( $(sysctl -n hw.memsize) / 1073741824 )) "macOS $(sw_vers -productVersion)" > "$f"
  fi
  cat "$f"
}

# Local time for display, e.g. "Dec 13 4:51 PM".
loadops_time() { date -r "$1" '+%b %-d %-I:%M %p'; }

# Reports an error on stderr, and also as a notification when LOADOPS_NOTIFY=1 (load-ops --notify, used by the menu bar).
loadops_die() {
  print -u2 -- "load-ops: $*"
  [[ $LOADOPS_NOTIFY == 1 ]] && osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "load-ops"' -e 'end run' "$*" >/dev/null 2>&1
  exit 1
}

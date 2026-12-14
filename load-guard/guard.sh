#!/bin/zsh
# Load guard: keeps a Mac's CPU and RAM under a ceiling by pausing cooperating work.
#
#   >= GUARD_PAUSE_AT % CPU or RAM, 2 samples   PAUSED: creates $LOADOPS_STATE/PAUSED, which
#                                                 cooperating jobs check before starting.
#   >= GUARD_FREEZE_AT % RAM                    also freezes GUARD_FREEZE_PATTERN processes
#                                                 (SIGSTOP), resumed below GUARD_RESUME_BELOW %.
#   <  GUARD_CLEAR_BELOW % both, 2 samples      cleared.
#
# Settings are reread every sample, so changes from the config file, `load-ops set` or the
# menu bar apply within seconds. Writes $LOADOPS_STATE/status every sample; logs events to guard.log.

source "${0:A:h:h}/lib/common.sh"
mkdir -p "$LOADOPS_STATE"

log() { print -r -- "$(date '+%-I:%M:%S %p %Z') $*" >> "$LOADOPS_STATE/guard.log"; }

mem_used() { print $(( 100 - $(memory_pressure | awk '/free percentage/ { gsub("%", "", $5); print $5 }') )); }
cpu_used() { top -l 2 -s 1 -n 0 | awk '/CPU usage/ { v = $7 } END { gsub("%", "", v); printf "%d", 100 - v }'; }

typeset -A good
settings=''
reload() {
  local k err
  if err=$( { loadops_load_config } 2>&1 >/dev/null ) && loadops_load_config 2>/dev/null; then
    for k in ${(k)LOADOPS_KEYS}; do good[$k]=${(P)k}; done
  else
    for k in ${(k)good}; do typeset -g $k=${good[$k]}; done
    (( $#good )) || loadops_defaults
    [[ $err != $last_err ]] && log "settings ignored, keeping previous values: ${err//$'\n'/; }"
  fi
  last_err=$err
  local now="pause ${GUARD_PAUSE_AT}% / clear ${GUARD_CLEAR_BELOW}% / freeze ${GUARD_FREEZE_AT}% / resume ${GUARD_RESUME_BELOW}% / every ${GUARD_INTERVAL}s"
  [[ $now != $settings ]] && log "settings: $now"
  settings=$now
}

hi=0 lo=0 state=OK frozen=0 last_err=''
print $$ > "$LOADOPS_STATE/pid"
specs=("${(@f)$(loadops_specs)}")
log "guard started (pid $$) on $specs[2], $specs[3], $specs[4], $specs[5] GB RAM"

while true; do
  reload
  mem=$(mem_used) cpu=$(cpu_used)
  print "ts=$(date +%s) cpu=$cpu mem=$mem state=$state pause=$GUARD_PAUSE_AT clear=$GUARD_CLEAR_BELOW freeze=$GUARD_FREEZE_AT resume=$GUARD_RESUME_BELOW" \
    > "$LOADOPS_STATE/status.tmp" && mv -f "$LOADOPS_STATE/status.tmp" "$LOADOPS_STATE/status"

  if (( mem >= GUARD_PAUSE_AT || cpu >= GUARD_PAUSE_AT )); then
    (( hi++ )); lo=0
  elif (( mem < GUARD_CLEAR_BELOW && cpu < GUARD_CLEAR_BELOW )); then
    (( lo++ )); hi=0
  else
    hi=0 lo=0
  fi

  if [[ $state == OK ]] && (( hi >= 2 )); then
    state=PAUSED; touch "$LOADOPS_STATE/PAUSED"; log "PAUSED cpu=$cpu% mem=$mem%"
  fi
  if [[ $state == PAUSED && -n $GUARD_PAUSE_DIR && -d $GUARD_PAUSE_DIR ]]; then
    print $(( ($(date +%s) + 30) * 1000 )) > "$GUARD_PAUSE_DIR/PAUSE_UNTIL"
  fi

  if [[ -n $GUARD_FREEZE_PATTERN ]]; then
    if (( frozen == 0 && mem >= GUARD_FREEZE_AT )) && pkill -STOP -f "$GUARD_FREEZE_PATTERN"; then
      frozen=1; log "CRITICAL mem=$mem%: froze '$GUARD_FREEZE_PATTERN'"
    elif (( frozen == 1 && mem < GUARD_RESUME_BELOW )); then
      pkill -CONT -f "$GUARD_FREEZE_PATTERN"; frozen=0; log "resumed mem=$mem%"
    fi
  fi

  if [[ $state == PAUSED ]] && (( lo >= 2 && frozen == 0 )); then
    state=OK; rm -f "$LOADOPS_STATE/PAUSED"; log "cleared cpu=$cpu% mem=$mem%"
  fi

  sleep $GUARD_INTERVAL
done

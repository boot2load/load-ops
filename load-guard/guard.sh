#!/bin/zsh
# Load guard: keeps a Mac's CPU and RAM under a ceiling by pausing cooperating work.
#
#   >= GUARD_PAUSE_AT % CPU or RAM, 2 samples   PAUSED: creates $LOADOPS_STATE/PAUSED, which
#                                                 cooperating jobs check before starting.
#   >= GUARD_FREEZE_AT % RAM                    also freezes GUARD_FREEZE_PATTERN processes
#                                                 (SIGSTOP), resumed below GUARD_RESUME_BELOW %.
#   <  GUARD_CLEAR_BELOW % both, 2 samples      cleared.
#
# Writes $LOADOPS_STATE/status (epoch, cpu, mem, state) every sample, and logs events to guard.log.

source "${0:A:h:h}/lib/common.sh"
mkdir -p "$LOADOPS_STATE"

log() { print -r -- "$(date '+%-I:%M:%S %p %Z') $*" >> "$LOADOPS_STATE/guard.log"; }

mem_used() { print $(( 100 - $(memory_pressure | awk '/free percentage/ { gsub("%", "", $5); print $5 }') )); }
cpu_used() { top -l 2 -s 1 -n 0 | awk '/CPU usage/ { v = $7 } END { gsub("%", "", v); printf "%d", 100 - v }'; }

hi=0 lo=0 state=OK frozen=0
print $$ > "$LOADOPS_STATE/pid"
log "guard started (pid $$)"

while true; do
  mem=$(mem_used) cpu=$(cpu_used)
  print "$(date +%s) cpu=$cpu mem=$mem state=$state" > "$LOADOPS_STATE/status"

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

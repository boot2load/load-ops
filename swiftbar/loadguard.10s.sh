#!/bin/zsh
# <xbar.title>Load guard</xbar.title>
# <xbar.version>v1.0</xbar.version>
# <xbar.author>boot2load</xbar.author>
# <xbar.author.github>boot2load</xbar.author.github>
# <xbar.desc>CPU and RAM from the load guard: green under the ceiling, amber paused, red critical.</xbar.desc>
# <xbar.dependencies>zsh</xbar.dependencies>
# <xbar.abouturl>https://github.com/boot2load/load-ops</xbar.abouturl>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>

source "${0:A:h:h}/lib/common.sh"

GREEN='#30d158' AMBER='#ffd60a' RED='#ff453a' GREY='#8a8a8a'
read -r ts cpu mem state < "$LOADOPS_STATE/status" 2>/dev/null
cpu=${cpu#cpu=} mem=${mem#mem=} state=${state#state=}
pid=$(< "$LOADOPS_STATE/pid" 2>/dev/null)
swap=$(sysctl -n vm.swapusage | awk '{ print $6 }')

if [[ -z $ts ]] || (( $(date +%s) - ts > 60 )) || ! kill -0 "${pid:-0}" 2>/dev/null; then
  print "guard off | sfimage=gauge.with.dots.needle.0percent sfcolor=$GREY color=$GREY"
  print -- "---"
  print "The load guard is not running | color=$GREY"
  print "Start it | bash=/bin/launchctl param1=kickstart param2=gui/$(id -u)/local.load-guard terminal=false refresh=true"
else
  if (( mem >= GUARD_FREEZE_AT )); then
    color=$RED icon=gauge.with.dots.needle.100percent
  elif [[ $state == PAUSED ]] || (( cpu >= GUARD_PAUSE_AT || mem >= GUARD_PAUSE_AT )); then
    color=$AMBER icon=gauge.with.dots.needle.67percent
  else
    color=$GREEN icon=gauge.with.dots.needle.33percent
  fi
  print "${cpu}% · ${mem}% | sfimage=$icon sfcolor=$color"
  print -- "---"
  print "CPU ${cpu}%  ·  RAM ${mem}%  ·  swap $swap | font=Menlo size=12"
  if [[ $state == PAUSED ]]; then
    print "Paused: cooperating jobs wait | color=$AMBER"
  else
    print "OK: under the ${GUARD_PAUSE_AT}% ceiling | color=$GREEN"
  fi
  print "Pause at ${GUARD_PAUSE_AT}% CPU or RAM · freeze at ${GUARD_FREEZE_AT}% RAM | size=11 color=$GREY"
  print -- "---"
  print "Recent events"
  tail -5 "$LOADOPS_STATE/guard.log" 2>/dev/null | while IFS= read -r line; do
    print -- "--$line | font=Menlo size=11"
  done
  print "Open log | bash=/usr/bin/open param1=-a param2=Console param3=$LOADOPS_STATE/guard.log terminal=false"
fi
print -- "---"
print "Refresh | refresh=true"

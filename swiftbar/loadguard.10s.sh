#!/bin/zsh
# <xbar.title>Load guard</xbar.title>
# <xbar.version>v1.1</xbar.version>
# <xbar.author>boot2load</xbar.author>
# <xbar.author.github>boot2load</xbar.author.github>
# <xbar.desc>CPU and RAM in the menu bar, coloured against your limits, with this Mac's specs. Works on its own; with the load-ops guard installed it also shows the guard's state and lets you change its limits from the menu.</xbar.desc>
# <xbar.dependencies>zsh</xbar.dependencies>
# <xbar.abouturl>https://github.com/boot2load/load-ops</xbar.abouturl>
# <xbar.var>number(VAR_PAUSE_AT=75): Amber at or above this CPU or RAM % (when the load-ops guard is not installed).</xbar.var>
# <xbar.var>number(VAR_FREEZE_AT=90): Red at or above this RAM % (when the load-ops guard is not installed).</xbar.var>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
#
# Single file: copy it into any SwiftBar or xbar plugin folder. Without the guard, change the
# limits in xbar's plugin settings, or edit the two defaults below.

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
PAUSE_AT=${VAR_PAUSE_AT:-75}
FREEZE_AT=${VAR_FREEZE_AT:-90}

STATE=$HOME/.local/share/load-guard
CLI=${0:A:h:h}/bin/load-ops           # present when run from a load-ops install
GREEN='#30d158' AMBER='#ffd60a' RED='#ff453a' GREY='#8a8a8a'

# Machine specs, cached (same format as load-ops: id, model, chip, cores, RAM GB, macOS).
specs_file=$STATE/specs
if [[ ! -s $specs_file || $(head -1 "$specs_file") != $(sysctl -n hw.model) || $(tail -1 "$specs_file") != "macOS $(sw_vers -productVersion)" ]]; then
  mkdir -p "$STATE"
  n=$(sysctl -n hw.ncpu) p=$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null) e=$(sysctl -n hw.perflevel1.physicalcpu 2>/dev/null)
  cores="$n cores"; [[ -n $p && -n $e ]] && cores="$n cores ($p performance, $e efficiency)"
  name=$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Model Name/ { print $2; exit }')
  print -l -- "$(sysctl -n hw.model)" "${name:-$(sysctl -n hw.model)}" "$(sysctl -n machdep.cpu.brand_string)" \
    "$cores" $(( $(sysctl -n hw.memsize) / 1073741824 )) "macOS $(sw_vers -productVersion)" > "$specs_file"
fi
specs=("${(@f)$(<$specs_file)}")
ram_gb=$specs[5] ncpu=$(sysctl -n hw.ncpu)

# The guard's latest sample, if it is running; otherwise sample here.
typeset -A g
guard=false
if [[ -r $STATE/status ]] && kill -0 "$(<$STATE/pid 2>/dev/null || print 0)" 2>/dev/null; then
  g=(${(s: :)${$(<$STATE/status)//=/ }})
  (( $(date +%s) - ${g[ts]:-0} < 90 )) && guard=true
fi
if [[ $guard == true ]]; then
  cpu=$g[cpu] mem=$g[mem] state=$g[state] PAUSE_AT=$g[pause] FREEZE_AT=$g[freeze]
else
  mem=$(( 100 - $(memory_pressure | awk '/free percentage/ { gsub("%", "", $5); print $5 }') ))
  cpu=$(top -l 2 -s 1 -n 0 | awk '/CPU usage/ { v = $7 } END { gsub("%", "", v); printf "%d", 100 - v }')
  state=''
  # Guard installed but stopped: show the saved limits, not the defaults.
  cfg=${LOADOPS_CONFIG:-$HOME/.config/load-ops/config.sh}
  if [[ -x $CLI && -f $cfg ]]; then
    read -r PAUSE_AT FREEZE_AT <<< "$( (source "$cfg" >/dev/null 2>&1; print ${GUARD_PAUSE_AT:-$PAUSE_AT} ${GUARD_FREEZE_AT:-$FREEZE_AT}) )"
  fi
fi
swap=$(sysctl -n vm.swapusage | awk '{ print $6 }')

if (( mem >= FREEZE_AT )); then
  color=$RED icon=gauge.with.dots.needle.100percent
elif [[ $state == PAUSED ]] || (( cpu >= PAUSE_AT || mem >= PAUSE_AT )); then
  color=$AMBER icon=gauge.with.dots.needle.67percent
else
  color=$GREEN icon=gauge.with.dots.needle.33percent
fi
gb()    { printf '%.1f' $(( $1 * ram_gb / 100.0 )); }
cores() { printf '%.1f' $(( $1 * ncpu / 100.0 )); }

print "${cpu}% · ${mem}% | sfimage=$icon sfcolor=$color"
print -- "---"
print "CPU ${cpu}%  ·  RAM ${mem}% ($(gb $mem) of $ram_gb GB)  ·  swap $swap | font=Menlo size=12"
case $state in
  PAUSED) print "Guard: paused, cooperating jobs wait | color=$AMBER" ;;
  OK)     print "Guard: OK, under the ${PAUSE_AT}% limit | color=$GREEN" ;;
  *)      [[ -x $CLI ]] && print "Guard: not running | color=$RED" ;;
esac
if [[ -x $CLI && $guard != true ]]; then
  if [[ ${0:A} == */Cellar/* ]]; then   # installed with Homebrew
    print "Start the guard | bash=$(command -v brew) param1=services param2=start param3=load-ops terminal=false refresh=true"
  else
    print "Start the guard | bash=/bin/launchctl param1=kickstart param2=gui/$(id -u)/local.load-guard terminal=false refresh=true"
  fi
fi

print -- "---"
print "This Mac | size=11 color=$GREY"
print "$specs[2] · $specs[3] | size=12"
print "$specs[4] | size=12"
print "$ram_gb GB RAM · $specs[6] | size=12"

print -- "---"
print "Limits | size=11 color=$GREY"
print "Amber at ${PAUSE_AT}%: $(gb $PAUSE_AT) GB RAM or $(cores $PAUSE_AT) of $ncpu cores | size=12"
print "Red at ${FREEZE_AT}% RAM: $(gb $FREEZE_AT) GB | size=12"
if [[ -x $CLI ]]; then
  [[ $guard == true ]] && print "Clear below ${g[clear]}% · resume below ${g[resume]}% | size=12"
  print "Settings"
  print -- "--Pause at (CPU or RAM)"
  for v in 50 60 65 70 75 80 85; do
    print -- "----${v}%  ($(gb $v) GB) | bash=$CLI param1=--notify param2=set param3=pause param4=$v terminal=false refresh=true checked=$([[ $v == $PAUSE_AT ]] && print true || print false)"
  done
  print -- "--Freeze at (RAM)"
  for v in 80 85 90 95; do
    print -- "----${v}%  ($(gb $v) GB) | bash=$CLI param1=--notify param2=set param3=freeze param4=$v terminal=false refresh=true checked=$([[ $v == $FREEZE_AT ]] && print true || print false)"
  done
  print -- "-----"
  print -- "--Edit config file… | bash=$CLI param1=--notify param2=edit terminal=false"
  print -- "--Restore defaults | bash=$CLI param1=--notify param2=reset terminal=false refresh=true"
else
  print "Change in xbar's plugin settings, or edit the defaults at the top of this plugin | size=11 color=$GREY"
fi

if [[ $guard == true ]]; then
  print -- "---"
  print "Recent events"
  tail -5 "$STATE/guard.log" 2>/dev/null | while IFS= read -r line; do
    print -- "--$line | font=Menlo size=11"
  done
  print "Open log | bash=/usr/bin/open param1=-a param2=Console param3=$STATE/guard.log terminal=false"
fi
print -- "---"
print "Refresh | refresh=true"

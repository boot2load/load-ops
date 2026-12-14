#!/bin/zsh
# <xbar.title>GitHub Actions runner</xbar.title>
# <xbar.version>v1.0</xbar.version>
# <xbar.author>boot2load</xbar.author>
# <xbar.author.github>boot2load</xbar.author.github>
# <xbar.desc>Status of a self-hosted GitHub Actions runner, read from its own log (no network calls).</xbar.desc>
# <xbar.dependencies>zsh</xbar.dependencies>
# <xbar.abouturl>https://github.com/boot2load/load-ops</xbar.abouturl>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideLastUpdated>true</swiftbar.hideLastUpdated>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>

source "${0:A:h:h}/lib/common.sh"

GREEN='#30d158' AMBER='#ffd60a' RED='#ff453a' GREY='#8a8a8a'

if [[ -z $RUNNER_SERVICE || $RUNNER_SERVICE == *OWNER-REPO* ]]; then
  print "🔨 | color=$GREY"
  print -- "---"
  print "Set RUNNER_SERVICE in config.sh | color=$GREY"
  exit 0
fi

epoch() { date -j -u -f '%Y-%m-%d %H:%M:%SZ' "$1" +%s 2>/dev/null; }   # runner log stamps are UTC
mins()  { print "$(( $1 / 60 ))m"; }

up=false
launchctl list 2>/dev/null | grep -q "$RUNNER_SERVICE" && pgrep -f Runner.Listener >/dev/null && up=true

start_line=$(grep -E 'Running job: ' "$RUNNER_LOG" 2>/dev/null | tail -1)
end_line=$(grep -E 'completed with result: ' "$RUNNER_LOG" 2>/dev/null | tail -1)
start=$(epoch "${start_line[1,20]}")
end=$(epoch "${end_line[1,20]}")
job=${start_line##*Running job: }
result=${end_line##*completed with result: }
now=$(date +%s)

if [[ $up != true ]]; then
  print "🔨⚪"
  print -- "---"
  print "Runner offline | color=$RED"
  print "Start runner | bash=/bin/zsh param1=-c param2=\"cd $RUNNER_DIR && ./svc.sh start\" terminal=false refresh=true"
elif [[ -n $start ]] && (( start > ${end:-0} )); then
  print "🔨🟡 $(mins $(( now - start )))"
  print -- "---"
  print "Running: $job | color=$AMBER"
  print "Started $(loadops_time $start) · $(mins $(( now - start ))) so far"
elif [[ $result == *(#i)(fail|cancel)* ]]; then
  print "🔨🔴"
  print -- "---"
  print "Last job: $result | color=$RED"
  print -r -- "$job"
  [[ -n $end ]] && print "Finished $(loadops_time $end)"
else
  print "🔨🟢"
  print -- "---"
  print "Idle | color=$GREEN"
  if [[ -n $result ]]; then
    print "Last job: $result"
    print -r -- "$job"
    [[ -n $end && -n $start ]] && print "Finished $(loadops_time $end) · took $(mins $(( end - start )))"
  else
    print "No jobs yet"
  fi
fi

print -- "---"
print "Recent jobs"
grep -E 'completed with result: ' "$RUNNER_LOG" 2>/dev/null | tail -5 | while IFS= read -r line; do
  t=$(epoch "${line[1,20]}") r=${line##*completed with result: } j=${${line#*: Job }%% completed with result:*}
  c=$GREEN; [[ $r == *(#i)(fail|cancel)* ]] && c=$RED
  print -- "--$(loadops_time $t) · $r · $j | color=$c"
done
print "Open runner log | bash=/usr/bin/open param1=-a param2=Console param3=$RUNNER_LOG terminal=false"
if [[ -n $RUNNER_REPO_URL ]]; then
  print "Actions runs | href=$RUNNER_REPO_URL/actions"
  print "Runner settings | href=$RUNNER_REPO_URL/settings/actions/runners"
fi
print "Refresh | refresh=true"

#!/bin/zsh
# Runs lidwatch against fake pmset/sudo/ioreg. Changes no real power settings.
root=${0:A:h:h}
t=$(mktemp -d); export T=$t
trap 'kill $w 2>/dev/null; rm -rf $t' EXIT
cat > $t/pmset <<'X'
#!/bin/sh
case "$*" in
  "-g batt") echo "Now drawing from '$(cat $T/power)'" ;;
  "-g") echo "System-wide power settings:"; echo " SleepDisabled		$(cat $T/disabled)" ;;
  "-a disablesleep "*) [ -n "$AS_ROOT" ] && echo "$3" > $T/disabled ;;
  sleepnow) echo x >> $T/slept ;;
esac
X
cat > $t/sudo <<'X'
#!/bin/sh
[ -e $T/deny ] && exit 1
shift; AS_ROOT=1 "$@"
X
cat > $t/ioreg <<'X'
#!/bin/sh
echo "    \"AppleClamshellState\" = $(cat $T/lid)"
X
chmod +x $t/pmset $t/sudo $t/ioreg
export PMSET=$t/pmset SUDO=$t/sudo IOREG=$t/ioreg LIDWATCH_INTERVAL=0.1 LIDWATCH_STATE_DIR=$t/state
print "Battery Power" > $t/power; print 0 > $t/disabled; print No > $t/lid
bad=0
check() { if [[ $2 == $3 ]]; then print "ok   $1"; else print "FAIL $1 (got '$2', want '$3')"; bad=1; fi }
dis() { cat $t/disabled }
naps() { [[ -e $t/slept ]] && wc -l < $t/slept | tr -d ' ' || print 0 }

$root/bin/lidwatch run & w=$!
sleep 1; check "battery at start keeps normal sleep" $(dis) 0
print "AC Power" > $t/power; sleep 1; check "charger disables lid sleep" $(dis) 1
print garbage > $t/power; sleep 1; check "unreadable power changes nothing" $(dis) 1
print "Battery Power" > $t/power; sleep 1; check "unplug restores lid sleep" $(dis) 0
check "unplug with lid open does not sleep" $(naps) 0
print "AC Power" > $t/power; sleep 1; print Yes > $t/lid
check "lid closed on charger stays awake" $(naps) 0
print "Battery Power" > $t/power; sleep 1; check "unplug with lid closed sleeps once" $(naps) 1
check "second copy refuses to start" "$($root/bin/lidwatch run)" "lidwatch is already running (pid $w)"
touch $t/deny; print "AC Power" > $t/power; sleep 1
check "sudo failure logged once" $(grep -c ERROR $t/state/lidwatch.log) 1
rm $t/deny; sleep 1; check "recovers when sudo works" $(dis) 1
$root/bin/lidwatch stop >/dev/null; sleep 1; check "stop restores lid sleep" $(dis) 0
check "status after stop" "$($root/bin/lidwatch status | head -1)" "watcher:        not running"
exit $bad

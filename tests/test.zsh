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
print '#!/bin/sh\necho "$1" >> $T/sounds' > $t/afplay; chmod +x $t/afplay
export AFPLAY=$t/afplay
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

# Dock mode, starting with no watcher running
trap '$root/bin/lidwatch stop >/dev/null; rm -rf $t' EXIT
print "Battery Power" > $t/power; print No > $t/lid; rm -f $t/slept
LIDWATCH_HOLD_SECONDS=4 $root/bin/lidwatch dock >/dev/null
check "dock disables lid sleep on battery" $(dis) 1
print Yes > $t/lid; sleep 1.5
check "dock starts the watcher" "$($root/bin/lidwatch status | grep -c 'not running')" 0
check "hold survives polling on battery, lid shut" "$(dis) $(naps)" "1 0"
sleep 4; check "expired hold on battery sleeps the Mac" "$(dis) $(naps)" "0 1"
LIDWATCH_HOLD_SECONDS=2 $root/bin/lidwatch dock >/dev/null
print "AC Power" > $t/power; sleep 3.5
check "docked in time: stays awake after hold ends" "$(dis) $(naps)" "1 1"
# Pressing dock again cancels the hold
print "Battery Power" > $t/power; print No > $t/lid; sleep 1; rm -f $t/slept
$root/bin/lidwatch dock >/dev/null; $root/bin/lidwatch dock >/dev/null
check "second press restores lid sleep" $(dis) 0
check "second press plays its own sound" "$(tail -1 $t/sounds)" /System/Library/Sounds/Submarine.aiff
sleep 1; check "cancel sticks after polling" "$(dis) $(naps)" "0 0"
$root/bin/lidwatch dock >/dev/null; check "third press holds again" $(dis) 1
$root/bin/lidwatch dock 10 >/dev/null; check "explicit minutes extends, not cancels" $(dis) 1
print "AC Power" > $t/power; $root/bin/lidwatch dock >/dev/null; sleep 1
check "cancel on charger keeps Mac awake" $(dis) 1
$root/bin/lidwatch stop >/dev/null; sleep 1; touch $t/deny
$root/bin/lidwatch dock 2>/dev/null; check "dock reports failure" $? 1
check "failure sound played" "$(tail -1 $t/sounds)" /System/Library/Sounds/Basso.aiff
$root/bin/lidwatch dock soon 2>/dev/null; check "bad minutes rejected" $? 64
exit $bad

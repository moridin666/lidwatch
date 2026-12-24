#!/bin/zsh
# Stops lidwatch, restores normal lid sleep, and removes what install.sh added.
dest=$HOME/.local/bin/lidwatch
[[ -x $dest ]] && $dest stop
sleep 1
sudo pmset -a disablesleep 0
sudo rm -f /etc/sudoers.d/lidwatch
rm -f $dest
print "Removed. Also delete the Automator app and its Login Items entry."

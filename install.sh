#!/bin/zsh
# Installs lidwatch for the current user. Run as yourself, not with sudo:
# it asks for your password once, to add the sudoers rule.
set -eu
[[ $(uname) == Darwin ]] || { print -u2 "macOS only"; exit 1 }
(( EUID != 0 )) || { print -u2 "Run this as yourself, without sudo."; exit 1 }

here=${0:A:h}
dest=$HOME/.local/bin/lidwatch
rule=/etc/sudoers.d/lidwatch

if [[ -x $dest ]]; then $dest stop; fi
mkdir -p ${dest:h}
install -m 755 $here/bin/lidwatch $dest

# Passwordless sudo for exactly these two commands and nothing else.
tmp=$(mktemp)
trap 'rm -f $tmp' EXIT
print "$USER ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1" > $tmp
/usr/sbin/visudo -cf $tmp >/dev/null
sudo install -o root -g wheel -m 0440 $tmp $rule

print "Installed $dest"
print "Now make the Automator login app; see README.md."

# lidwatch

Keeps a MacBook awake with the lid closed while it is on external power, and
restores normal lid sleep when it is unplugged.

| Power | Command | Closing the lid |
| --- | --- | --- |
| Charger or dock | `pmset -a disablesleep 1` | stays awake |
| Battery | `pmset -a disablesleep 0` | sleeps |

It checks every 5 seconds. If you unplug with the lid already closed, it puts
the Mac to sleep.

## Install (on each Mac)

    ./install.sh

This copies the script to `~/.local/bin/lidwatch` and adds
`/etc/sudoers.d/lidwatch`, which allows only the two commands above without a
password.

## Start at login with Automator

1. Automator > New Document > **Application**.
2. Add **Run Shell Script**, with the shell set to `/bin/zsh`, and paste:

       nohup "$HOME/.local/bin/lidwatch" run >/dev/null 2>&1 &

3. Save it as `lidwatch` in `~/Applications`, then open it once.
4. System Settings > General > Login Items & Extensions > **+** > pick the app.

## Dock with the lid shut

Some docks only take a closed Mac, so the lid is shut before power arrives.
Run this first:

    ~/.local/bin/lidwatch dock

Lid sleep goes off at once and stays off for 5 minutes. Glass sound: go ahead.
Basso sound: it failed, so do not shut the lid yet. Run it again during the
hold to cancel (Submarine sound), which brings lid sleep back on battery. If there is still no power
when the time is up, the Mac sleeps as normal. `lidwatch dock 10` holds for 10
minutes, and never cancels. It also starts the watcher if it is not running.

For a hotkey, bind that command to a Quicksilver trigger.

## Sleep on purpose while plugged in

    ~/.local/bin/lidwatch sleep

Apple menu > Sleep may only turn the screens off while `lidwatch` is keeping
the Mac awake. This command really sleeps it (Purr sound). `lidwatch` goes back
to keeping the Mac awake once you use the keyboard or mouse again.

## Dock charges the Mac but the screens stay black

macOS may be blocking the dock's data connection. It still charges, but
displays and USB devices do nothing, and with the lid shut you never see the
prompt to allow it. Check the accessories option in System Settings > Privacy &
Security:

- **Automatically When Unlocked** is the safer choice. Try it first.
- **Always** also works while the Mac is locked, but lets any device connect.

`lidwatch` cannot fix this; it only controls sleep.

## Check it

    ~/.local/bin/lidwatch status
    ~/.local/bin/lidwatch stop

The log is `~/Library/Logs/lidwatch/lidwatch.log`.

## Good to know

- `disablesleep` turns off all system sleep, not only lid sleep, so the Mac
  will not idle-sleep while it is plugged in.
- `disablesleep` is not in the `pmset` man page, so a macOS update could
  change it. `lidwatch status` shows the live value.
- Any external power counts, including MagSafe.

## Tests

    tests/test.zsh

## Remove

    ./uninstall.sh

## License

MIT. See [LICENSE](LICENSE).

#!/bin/bash
# Runs a script inside a separate, hidden Cinnamon desktop with its own home folder, settings and bus.
# usage: TMP_ROOT=dir desk.sh WxH script [applet entry]    never touches the real desktop
SZ=$1; IN=$(realpath "$2"); AP=${3:-panel1:center:0:arc-deck@ravimahdan:1}; R=$(cd "$(dirname "$0")/.." && pwd); W=${TMP_ROOT:?}/desk-$(basename "$2" .sh); D=${DISP:-:293}; [ ! -e "/tmp/.X${D#:}-lock" ] || { echo "display $D is in use"; exit 1; }
for x in cinnamon Xvfb xdotool gdbus python3; do command -v $x >/dev/null || { echo "missing: $x"; exit 1; }; done
rm -rf "$W"; mkdir -p "$W/shots" "$W/home"; H=$W/home
python3 "$(dirname "$0")/sample.py" "$H" "$W/share" || exit 1      # apps, folders and a face, all made up
cp -r "$R/arc-deck@ravimahdan" "$H/.local/share/cinnamon/applets/"
RT=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/deck-XXXX"); trap 'sleep .5; fusermount3 -uq "$RT/doc" 2>/dev/null; fusermount3 -uq "$RT/gvfs" 2>/dev/null; rm -rf --one-file-system "$RT"' EXIT
# a test can put files in place before the desktop starts: its lines between "# before" and "# start"
HOME=$H W=$W bash -c "$(sed -n '/^# before$/,/^# start$/p' "$IN")"
Xvfb $D -screen 0 ${SZ}x24 +extension GLX +extension RANDR -nolisten tcp >"$W/xvfb.log" 2>&1 & X=$!
sleep 1
env -i PATH=/usr/bin:/bin HOME="$H" USER="$USER" LANG=en_US.UTF-8 DISPLAY=$D XDG_RUNTIME_DIR="$RT" XDG_CURRENT_DESKTOP=X-Cinnamon XDG_SESSION_TYPE=x11 XDG_DATA_DIRS="$W/share" \
  LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 NO_AT_BRIDGE=1 R="$R" W="$W" IN="$IN" AP="$AP" LOOK="$LOOK" timeout ${LIMIT:-100} dbus-run-session -- bash -c '
  g() { gsettings set "$@"; }
  I=org.cinnamon.desktop.interface; g $I gtk-theme Mint-Y-Dark-Aqua; g $I icon-theme Mint-Y-Sand; g $I font-name "Ubuntu 10"; g org.cinnamon.theme name Mint-Y-Dark-Aqua
  g org.cinnamon panels-enabled "[\"1:0:bottom\"]"; g org.cinnamon panels-height "[\"1:40\"]"; g org.cinnamon enabled-applets "[\"$AP\"]"
  g org.cinnamon favorite-apps "[\"firefox.desktop\",\"org.gnome.Calculator.desktop\",\"org.gnome.Calendar.desktop\",\"mintinstall.desktop\",\"cinnamon-settings.desktop\",\"cinnamon-settings-themes.desktop\",\"org.gnome.Rhythmbox3.desktop\"]"
  cinnamon --replace >"$W/cinnamon.log" 2>&1 & C=$!
  js() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
  for i in $(seq 60); do js "Main.layoutManager._startingUp === false" 2>/dev/null | grep -q "true, .true" && break; sleep .3; done; sleep 3
  export A="imports.ui.appletManager.getRunningInstancesForUuid(\"arc-deck@ravimahdan\")[0]"
  shot() { python3 "$R/tests/shot.py" "$W/shots/$1.png"; }
  mem() { sleep 1; awk "/^(Pss_Anon|Private_Dirty):/{printf \"%s%d \", \$1, \$2}" /proc/$C/smaps_rollup; echo "$1"; }
  js "Main.animations_enabled=true; imports.gi.St.Settings && (imports.gi.St.Settings.get().animations_enabled=true)" >/dev/null      # Cinnamon 6.8 turns movement off without a graphics card, as here
  js "imports.gi.GLib.get_real_name=()=>\"Sam Taylor\"; global.pic=\"$HOME/.face\"; typeof $A==\"object\"&&($A.user={get_icon_file:()=>global.pic},$A.loadPhoto(),$A.refresh())" >/dev/null      # not the name of whoever runs this
  [ -n "$LOOK" ] && js "$A.change(\"look\",\"$LOOK\")" >/dev/null
  sleep 1
  . "$IN"
  kill -0 $C 2>/dev/null && echo "desktop still running: yes" || echo "desktop still running: NO"; kill $C; sleep .3' 2>"$W/session.log"
kill $X 2>/dev/null; echo "log: $W/cinnamon.log"

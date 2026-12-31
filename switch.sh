#!/bin/bash
# Puts Arc Deck in the panel in place of the Mint menu, or puts the Mint menu back.
#   ./switch.sh on      ./switch.sh off      ./switch.sh update (loads a changed version, no restart needed)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[[ "${1:-}" == on || "${1:-}" == off || "${1:-}" == update ]] || { sed -n '2,3s/^# *//p' "$0"; exit 2; }
id=arc-deck@ravimahdan; old=arc-deck@local      # version 1.0 was called arc-deck@local
apps="$HOME/.local/share/cinnamon/applets"; conf="$HOME/.config/cinnamon/spices"; dest="$apps/$id"; save="$HOME/.local/share/arc-deck"
copy() { mkdir -p "$dest"; rm -rf "$dest/icons"; cp -rT "$id" "$dest"; }
if [ "$1" != off ] && [ -d "$apps/$old" ]; then      # move version 1.0 over: its settings, its place in the panel, then its files
  copy
  if [ -f "$conf/$old/$old.json" ] && [ ! -e "$conf/$id/$id.json" ]; then mkdir -p "$conf/$id"; cp "$conf/$old/$old.json" "$conf/$id/$id.json"; fi
  python3 - "$old" "$id" <<'P'
import sys
from gi.repository import Gio
old, new = (f':{x}:' for x in sys.argv[1:])
g = Gio.Settings.new('org.cinnamon'); now = list(g.get_strv('enabled-applets'))
if any(old in x for x in now):
    n = g.get_int('next-applet-id'); g.set_int('next-applet-id', n + 1)
    g.set_strv('enabled-applets', [x.rsplit(':', 2)[0] + f'{new}{n}' if old in x else x for x in now]); Gio.Settings.sync()
P
  sleep 1; rm -rf "${apps:?}/$old"
  echo "Moved Arc Deck 1.0 to its new name. Your settings are kept."
  [ "$1" = on ] || exit 0
fi
if [ "$1" = update ]; then
  [ -d "$dest" ] || { echo "Arc Deck is not installed yet. Run ./switch.sh on first."; exit 1; }
  copy
  gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet "$id" APPLET >/dev/null
  echo "Arc Deck is updated."; exit
fi
if [ "$1" = on ]; then
  mkdir -p "$save"; copy
  cp -rn "$conf/menu@cinnamon.org" "$save/" 2>/dev/null || true
fi
python3 - "$1" "$save/mint-menu.txt" "$id" "$old" <<'P'
import sys, os
from gi.repository import Gio
on, save, uuid, old = sys.argv[1] == 'on', *sys.argv[2:]
g = Gio.Settings.new('org.cinnamon'); now = list(g.get_strv('enabled-applets'))
mint = [x for x in now if ':menu@cinnamon.org:' in x]; deck = [x for x in now if f':{uuid}:' in x or f':{old}:' in x]
if on:
    if deck: sys.exit('Arc Deck is already in the panel.')
    if not mint: sys.exit('The Mint menu is not in the panel, so there is no place to take. Add "Arc Deck" from the Applets settings instead.')
    n = g.get_int('next-applet-id'); g.set_int('next-applet-id', n + 1)
    open(save, 'w').write(mint[0])
    new = [x.rsplit(':', 2)[0] + f':{uuid}:{n}' if x == mint[0] else x for x in now]
else:
    if not deck: sys.exit('Arc Deck is not in the panel.')
    was = open(save).read().strip() if os.path.exists(save) else 'x:x:x:menu@cinnamon.org:0'
    new = [x.rsplit(':', 2)[0] + ':' + ':'.join(was.rsplit(':', 2)[1:]) if x == deck[0] else x for x in now]
g.set_strv('enabled-applets', new); Gio.Settings.sync()
print('Arc Deck is on.' if on else 'The Mint menu is back.')
P

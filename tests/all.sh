#!/bin/bash
# Runs every check in hidden desktops, a few at a time, and sums up.   usage: TMP_ROOT=dir tests/all.sh [lanes]   (ONLY="9-search|18-one" runs just those)
# Each desktop needs a few file watchers (fs.inotify.max_user_instances, often 128 for everything you run). If checks with new files or photos fail, use fewer lanes.
# Each line of the list: screen, look (calm, or full for Detailed), test. Exit code 1 if anything failed, broke or reported no checks.
cd "$(dirname "$(readlink -f "$0")")"; : "${TMP_ROOT:?}"; O=$TMP_ROOT/all; rm -rf "$O"; mkdir -p "$O"; N=${1:-5}
B=2560x1440; M=1920x1080
LIST="$M calm 2-use|$M full 2-use|$M calm 6-reach|$M full 6-reach|$M calm 7-size|$M full 7-size|$B calm 8-icons|$B full 8-icons|$B calm 9-search|$B full 9-search|$B calm 12-glow|$B full 12-glow|$M full 13-hover|$B calm 15-calm|$B calm 16-bar|$B calm 17-still|$M full 17-still|$B calm 18-one|$B calm 19-scrolled|$B full 19-scrolled"
for x in 20-odd 21-data 22-power 23-screens 25-list 26-adapt 28-plain 30-rules 31-button 32-clock 33-once 34-folders 35-pinsize 36-own 37-lines 38-drag 39-panel 40-one; do [ -e $x.sh ] && LIST="$LIST|$B calm $x|$M full $x"; done
[ -n "$ONLY" ] && LIST=$(echo "$LIST" | tr "|" "\n" | grep -E "$ONLY" | paste -sd"|")
one() { d=$1; set -- $2; n=$3-$2; cp $3.sh "$O/$n.sh"; LIMIT=170 LOOK=$2 DISP=:$d TMP_ROOT=$O ./desk.sh $1 "$O/$n.sh" >"$O/$n.out" 2>&1; }
export -f one; export O
echo "$LIST" | tr '|' '\n' | xargs -P "$N" -d '\n' --process-slot-var=SLOT -I{} bash -c 'one $((301+SLOT)) "{}"'
bad=0; tp=0; tf=0
for f in "$O"/*.out; do n=$(basename "$f" .out); p=$(grep -c ^pass "$f"); q=$(grep -c ^FAIL "$f"); e=$(grep -cE "JS ERROR|CRITICAL" "$O/desk-$n/cinnamon.log" 2>/dev/null || true); tp=$((tp+p)); tf=$((tf+q)); s=ok
  { [ "$q" -gt 0 ] || [ "$p" = 0 ] || [ "${e:-1}" != 0 ] || ! grep -q "running: yes" "$f"; } && { s=BAD; bad=1; }
  echo "$s  $n: $p passed, $q failed, ${e:-?} errors in the log"; grep ^FAIL "$f" | sed 's/^/      /'; done
echo "total: $tp passed, $tf failed"; exit $bad

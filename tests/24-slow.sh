# How smooth is it on an old computer? The whole desktop gets CORE percent of one core and draws without a graphics card.
# Run it in its own scope, so the limit can be set after the start:  systemd-run --user --scope -q tests/desk.sh 1366x768 tests/24-slow.sh
# MENU=mint in the file name measures the Mint menu instead. Prints milliseconds: middle/worst.
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; q() { js "$1" >/dev/null; }
case "$IN" in *mint*) MINT=1; A='imports.ui.appletManager.getRunningInstancesForUuid("menu@cinnamon.org")[0]'; OPEN="$A.menu.open(true)"; CLOSE="$A.menu.close(true)";; *) MINT=; OPEN="$A.open()"; CLOSE="$A.close()";; esac
CORE=$(echo "$IN" | grep -oE 'core[0-9]+' | tr -dc 0-9); CORE=${CORE:-25}
xdotool mousemove 5 5; [ -n "$MINT" ] || q "$A.live='off';$A.view='window';$A.winW=0;$A.winH=0;$A.refresh()"; sleep 2; q "$OPEN"; sleep 1; q "$CLOSE"; sleep 1
G=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); case "$G" in *.scope) echo "$((CORE*50)) 5000" > "$G/cpu.max" && echo "limited to: $(cat $G/cpu.max)";; *) echo "NOT LIMITED: run it in a scope"; exit;; esac
q "global.now=()=>GLib.get_monotonic_time()/1000;global.F=[];global.stage.connect('after-paint',()=>global.F.push(global.now()));global.go=f=>{global.F=[];const t=global.t=global.now();f();global.js=global.now()-t}"
stat_() { v "(()=>{const f=global.F.map(x=>x-global.t).filter(x=>x<$1),g=f.map((x,i)=>i?x-f[i-1]:0).slice(1).sort((a,b)=>a-b);return 'script '+global.js.toFixed(0)+', first frame '+(f[0]||0).toFixed(0)+', frames '+f.length+', gap '+(g.length?g[g.length>>1].toFixed(0)+'/'+g[g.length-1].toFixed(0):'-')})()"; }
# last = when the finished menu stands there
q "global.O=[]"; for i in 1 2 3 4 5 6 7 8; do q "global.go(()=>{$OPEN})"; sleep 1; q "global.O.push([global.js,...(f=>[f[0],f[f.length-1],f.length])(global.F.map(x=>x-global.t).filter(x=>x<700))])"; q "global.go(()=>{$CLOSE})"; sleep .7; done
echo "open, middle of 8: $(v "['script','first frame','finished','frames'].map((n,i)=>n+' '+global.O.map(o=>o[i]).sort((a,b)=>a-b)[4].toFixed(0)).join(', ')")"
q "$OPEN"; sleep 2
for t in f fi fir; do q "global.go(()=>{$( [ -n "$MINT" ] && echo "$A.searchEntryText.set_text('$t')" || echo "$D.entry.set_text('$t')")})"; sleep 1.2; echo "type $t: $(stat_ 600)"; done
q "global.go(()=>{$( [ -n "$MINT" ] && echo "$A.searchEntryText.set_text('')" || echo "$D.entry.set_text('')")})"; sleep 1.5; echo "clear: $(stat_ 600)"
q "global.go(()=>{})"; for i in $(seq 20); do xdotool mousemove $((560+i*20)) $((330+(i%5)*40)); sleep .03; done; sleep .3; echo "mouse over apps: $(stat_ 900)"
q "global.go(()=>{})"; for i in 1 2 3 4 5 6; do xdotool click 5; sleep .05; done; sleep .5; echo "wheel: $(stat_ 700)"
c0=$(awk '/usage_usec/{print $2}' $G/cpu.stat); sleep 4; c1=$(awk '/usage_usec/{print $2}' $G/cpu.stat); echo "open and idle: $(( (c1-c0)/40000 ))% of a core"
q "$CLOSE"; sleep 1.5; c0=$(awk '/usage_usec/{print $2}' $G/cpu.stat); sleep 4; c1=$(awk '/usage_usec/{print $2}' $G/cpu.stat); echo "closed: $(( (c1-c0)/40000 ))% of a core"
[ -n "$MINT" ] || { q "$A.close();$A.stopPreparing();$D.destroy();$A.deck=null;global.go(()=>{$A.make($A.monitor)})"; sleep 2; echo "building it after login: $(v "global.js.toFixed(0)")"; }
echo max 5000 > "$G/cpu.max"

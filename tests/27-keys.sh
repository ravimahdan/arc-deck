# How long does each letter of a search take on an old computer? Like 24-slow: run it in a scope; "mint" in the file name measures the Mint menu.
# Milliseconds since the letter, middle of 6.
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; q() { js "$1" >/dev/null; }
case "$IN" in *mint*) A='imports.ui.appletManager.getRunningInstancesForUuid("menu@cinnamon.org")[0]'; OPEN="$A.menu.open(true)"; T="$A.searchEntryText";; *) OPEN="$A.open()"; T="$D.entry"; q "$A.live='off';$A.view='window';$A.winW=0;$A.winH=0;$A.shape='$(case "$IN" in *list*) echo list;; *) echo grid;; esac)';$A.refresh()";; esac
xdotool mousemove 5 5; sleep 2; q "$OPEN"; sleep 1.5
G=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); echo "1250 5000" > "$G/cpu.max"
q "global.now=()=>GLib.get_monotonic_time()/1000;global.E=[];for(const n of ['before-update','before-paint','after-paint','after-update'])try{global.stage.connect(n,()=>global.E.push([n,global.now()]))}catch(e){};global.go=f=>{global.E=[];global.t=global.now();f();global.js=global.now()-global.t};global.R={}"
for r in 1 2 3 4 5 6; do for t in f fi fir ""; do q "global.go(()=>$T.set_text('$t'))"; sleep .7
q "(()=>{const g=n=>{const e=global.E.find(x=>x[0]==n&&x[1]>global.t+global.js);return e?e[1]-global.t:0};(global.R['$t']=global.R['$t']||[]).push([global.js,g('before-update'),g('before-paint'),g('after-paint')])})()"; done; done
for t in f fi fir ""; do echo "'$t': $(v "['script','update','paint starts','on screen'].map((n,i)=>n+' '+global.R['$t'].map(o=>o[i]).sort((a,b)=>a-b)[3].toFixed(0)).join(', ')")"; done
echo max 5000 > "$G/cpu.max"

# The highlight follows the mouse at once in every direction, stays centred, and the left pane catches up
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
js "$A.accent='fern';$A.live='glow';$A.spacing='compact';$A.iconStyle='desktop';$A.iconSize='small';$A.winW=1142;$A.winH=1211;$A.refresh()">/dev/null; sleep 2
js "(()=>{const d=()=>$D,now=()=>GLib.get_monotonic_time()/1000;global.H={};$A.open();const L=d().light,P=d().pick;const c=(k,f)=>function(...x){const t=now();f.apply(this,x);(global.H[k]=global.H[k]||[]).push(now()-t);if(k=='pick')global.H.at=now()};d().light=c('light',L);d().pick=c('pick',P);
 global.stage.connect('captured-event',(s,e)=>{if(e.type()==imports.gi.Clutter.EventType.MOTION)global.H.move=now();return false})})()">/dev/null; sleep 1
cat > $W/hop.py <<'P'
import sys,time,ctypes
x=ctypes.CDLL('libX11.so.6'); t=ctypes.CDLL('libXtst.so.6'); x.XOpenDisplay.restype=ctypes.c_void_p; d=ctypes.c_void_p(x.XOpenDisplay(None))
a=[int(v) for v in sys.argv[1:5]]; n=14
for i in range(n+1):
    t.XTestFakeMotionEvent(d,-1,a[0]+(a[2]-a[0])*i//n,a[1]+(a[3]-a[1])*i//n,0); x.XFlush(d); time.sleep(.008)
P
one() { P=$(at "$D.tiles[$1]"); Q=$(at "$D.tiles[$2]"); xdotool mousemove $P; sleep .5; python3 $W/hop.py $P $Q; sleep .04; l=$(v "$D.lit===$D.tiles[$2]._app&&$D.tiles[$2]._state===2&&$D.tiles[$1]._state!==2"); sleep .35; ok "$3: highlight at once" "$l" true; ok "$3: left pane follows" "$(v "$D.sel===$D.tiles[$2]._app")" true; echo "      left pane changed $(v "Math.round(global.H.at-global.H.move)") ms after the mouse stopped"; }
one 10 11 right; one 11 10 left; one 12 9 "left by three"; one 2 11 down; one 11 2 up
ok "only one highlighted" "$(v "$D.tiles.filter(t=>t._state===2).length")" 1
ok "grows from the middle" "$(v "(t=>{const i=t.get_child_at_index(0),p=i.get_transformed_position(),s=i.get_transformed_size(),q=t.get_transformed_position();return i.scale_x>1&&Math.abs(p[0]+s[0]/2-q[0]-t.width/2)<=1})($D.tiles[2])")" true
ok "highlight fits a one-line name" "$(v "(t=>{const i=t.get_child_at_index(0),top=i.y,end=t.height-(t._l.y+t._l.clutter_text.get_preferred_height(t._l.width)[1]);return Math.abs(top-end)<=6})($D.tiles[2])")" true; shot tile; xdotool mousemove $(at "$D.rows[2]"); sleep .06; ok "pinned list: highlight at once" "$(v "$D.lit===$D.rows[2]._app")" true; sleep .4; ok "pinned list: icon centred in its row" "$(v "(r=>Math.abs(r._ic.y*2+r._ic.height-r.height)<=1)($D.rows[2])")" true; shot row
xdotool mousemove $(at "$D.tiles[12]"); sleep .4; xdotool key Right; sleep .2; ok "arrow keys still move it" "$(v "$D.lit===$D.sel&&$D.sel!==$D.tiles[12]._app")" true
xdotool type vlc; sleep .4; ok "typing still picks the best match" "$(v "$D.lit.name+' '+$D.tiles.concat($D.resTiles).filter(t=>t._state===2).length")" "VLC media player 1"
v "['light','pick'].map(k=>{const a=global.H[k].sort((x,y)=>x-y);return k+' '+a[a.length>>1].toFixed(1)+' ms, worst '+a[a.length-1].toFixed(1)}).join('; ')"

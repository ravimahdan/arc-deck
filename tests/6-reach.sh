# Can the options in the left pane be reached with the mouse without the pane changing app on the way?
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
cat > $W/glide.py <<'P'
import sys,time,ctypes,math
x=ctypes.CDLL('libX11.so.6'); t=ctypes.CDLL('libXtst.so.6'); x.XOpenDisplay.restype=ctypes.c_void_p; d=ctypes.c_void_p(x.XOpenDisplay(None))
x0,y0,x1,y1=map(float,sys.argv[1:5]); sec=float(sys.argv[5]); wob=float(sys.argv[6]); n=int(sec*90)
for i in range(n+1):
    k=i/n; k=k*k*(3-2*k); y=y0+(y1-y0)*k+wob*math.sin(k*math.pi)
    t.XTestFakeMotionEvent(d,-1,int(x0+(x1-x0)*k),int(y),0); x.XFlush(d); time.sleep(sec/n)
P
run() { # app, seconds, curve
  js "$A.open()">/dev/null; sleep .7; js "$D.reveal($D.tiles.find(t=>t._app.name=='$1'))">/dev/null; sleep .1; S=$(at "$D.tiles.find(t=>t._app.name=='$1')"); xdotool mousemove $S; sleep .5; a=$(v "$D.sel.name"); K=$(at "$D.acts.get_children().slice(-1)[0]")
  python3 $W/glide.py $S $K $2 $3; sleep .15; b=$(v "$D.sel.name"); btn=$(v "($D._hot||{}).accessible_name"); sleep .5; c=$(v "$D.sel.name")
  [ "$a|$b|$c" = "$1|$1|$1" ] && echo "pass  $1, ${2}s, curve $3: reached '$btn'" || echo "FAIL  $1, ${2}s, curve $3: started $a, arrived $b, later $c"; js "$A.close()">/dev/null; sleep .2; }
[ -n "$FULL" ] && js "$A.view='full'"
for t in .4 1 2; do run "Chromium" $t 0; run "Geany" $t 0; run "LibreOffice Writer" $t 40; run "gitg" $t -60; done; run "Cheese" 1 0; run "Virtual keyboard" 1.2 30
js "$A.open()">/dev/null; sleep .7; P=$(at "$D.tiles.find(t=>t._app.name=='Telegram')"); Q=$(at "$D.tiles.find(t=>t._app.name=='Wireshark')"); xdotool mousemove $P; sleep .5; python3 $W/glide.py $P $Q .25 0; sleep .6; echo "resting on an icon to the left picks it: $(v "$D.sel.name")"
python3 $W/glide.py $Q $P .25 0; sleep .15; echo "moving right follows at once: $(v "$D.sel.name")"
xdotool mousemove $(at "$D.tiles.find(t=>t._app.name=='Chromium')"); sleep .3; xdotool click 3; sleep .4; echo "right-click: $(v "$D.menu.get_children().map(b=>b.accessible_name).filter(Boolean).join(', ')")"; shot menu

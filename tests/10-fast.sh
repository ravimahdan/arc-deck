# Fast presses of the Windows key: is every press noticed, and how long until the menu can be seen?
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }
xdotool mousemove 5 5; gsettings set org.cinnamon.desktop.interface icon-theme Mint-Y-Teal
js "$A.accent='fern';$A.iconStyle='desktop';$A.iconSize='large';$A.spacing='compact';$A.animation='${ANIM:-zoom}';$A.winW=1142;$A.winH=1211;$A.open()">/dev/null; sleep 2; js "$A.close()">/dev/null; sleep .8
js "(()=>{const a=$A,now=()=>GLib.get_monotonic_time()/1000;global.L=[];global.cost={};
 const wrap=(o,n,l)=>{const f=o[n];o[n]=function(...x){const t=now();try{return f.apply(this,x)}finally{(global.cost[l]=global.cost[l]||[]).push(now()-t)}}};
 const o=a.open.bind(a),c=a.close.bind(a);
 a.open=function(){const t=now();o();global.L.push(['open',t,now()-t,0])};a.close=function(){const t=now();c();global.L.push(['close',t,now()-t,0])};
 wrap(a.deck,'search','search');wrap(a.deck,'opened','opened');wrap(a.deck,'closed','closed');wrap(a.deck,'tick','tick');wrap(a.deck,'play','play');wrap(Main,'pushModal','pushModal');wrap(Main,'popModal','popModal');
 global.stage.connect('after-paint',()=>{const l=global.L[global.L.length-1],r=a.deck&&a.deck.root;if(l&&l[0]=='open'&&!l[3]&&a.shade.visible&&r.opacity>=128)l[3]=now()-l[1]});})()">/dev/null
cat > $W/keys.py <<'P'
import sys,time,ctypes
x=ctypes.CDLL('libX11.so.6'); t=ctypes.CDLL('libXtst.so.6'); x.XOpenDisplay.restype=ctypes.c_void_p; d=ctypes.c_void_p(x.XOpenDisplay(None)); k=x.XKeysymToKeycode(d,0xffeb)
gap=float(sys.argv[1]); n=int(sys.argv[2]); hold=min(.04,gap/2); s=[]
for i in range(n):
    s.append(time.monotonic()*1000); t.XTestFakeKeyEvent(d,k,1,0); x.XFlush(d); time.sleep(hold); t.XTestFakeKeyEvent(d,k,0,0); x.XFlush(d); time.sleep(gap-hold)
print(' '.join('%.1f'%q for q in s))
P
for g in 1 .4 .25 .15 .1; do js "global.L=[];global.cost={}">/dev/null; K=$(python3 $W/keys.py $g 12); sleep 1; R=$(v "JSON.stringify({L:global.L,c:global.cost,open:$A.isOpen})" | sed 's/\\\\*"/"/g')
python3 - "$g" "$K" "$R" <<'P'
import sys,json,re
g,K,R=sys.argv[1:]; K=[float(x) for x in K.split()]; R=json.loads(R[R.index('{'):R.rindex('}')+1]); L=R['L']; m=lambda a:'%.0f/%.0f'%(sorted(a)[len(a)//2],max(a)) if a else '-'
lag=[]; 
for l in L:
    b=[k for k in K if k<=l[1]+1]
    if b: lag.append(l[1]-b[-1])
print(f"every {g}s: noticed {len(L)}/12, left {'open' if R['open'] else 'closed'} | ms middle/worst: key to code {m(lag)}, open {m([l[2] for l in L if l[0]=='open'])}, close {m([l[2] for l in L if l[0]=='close'])}, until half visible {m([l[3] for l in L if l[0]=='open' and l[3]])} ({sum(1 for l in L if l[0]=='open' and l[3])} of {sum(1 for l in L if l[0]=='open')} seen)")
if g in('.4','.15'): print('    parts:',', '.join(f"{k} {m(x)}" for k,x in R['c'].items()))
P
[ "$(v $A.isOpen)" = true ] && js "$A.close()">/dev/null; sleep .5; done

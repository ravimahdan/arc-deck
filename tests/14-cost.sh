# What opening costs, part by part, for each live background
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }
xdotool mousemove 1300 700; js "$A.accent='fern';$A.spacing='compact';$A.iconStyle='desktop';$A.iconSize='small';$A.animation='slide';$A.winW=1142;$A.winH=1211;$A.live='off';$A.refresh()">/dev/null; sleep 3
for l in off glow drift orbit; do js "$A.live='$l';$A.refresh()">/dev/null; sleep 3; js "$A.open()">/dev/null; sleep .6; js "$A.close()">/dev/null; sleep .4
js "(()=>{const now=()=>GLib.get_monotonic_time()/1000,C=global.C={},w=(o,n)=>{const f=o[n];o[n]=function(...x){const t=now();try{return f.apply(this,x)}finally{(C[n]=C[n]||[]).push(now()-t)}}};const d=$D;for(const n of ['search','startLive','play','tick','pick','show','opened'])if(d[n])w(d,n);if(!global.W){global.W=1;w(Main,'pushModal');w($A,'open');global.stage.connect('after-paint',()=>{if(global.t&&$A.isOpen){(global.C.firstFrame=global.C.firstFrame||[]).push(now()-global.t);global.t=0}})}else global.C=C;})()">/dev/null
js "global.keep=global.C;1">/dev/null
for i in 1 2 3 4 5 6 7 8; do js "global.t=GLib.get_monotonic_time()/1000;$A.open()">/dev/null; sleep .4; js "$A.close()">/dev/null; sleep .25; done
echo "$l: $(v "Object.keys(global.C).map(k=>{const a=global.C[k].slice().sort((x,y)=>x-y);return k+' '+a[a.length>>1].toFixed(1)}).join(', ')")"; done

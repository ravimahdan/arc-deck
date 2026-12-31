# The Glow background follows the mouse and stops with the menu
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }
js "$A.accent='fern';$A.live='glow';$A.spacing='compact';$A.iconStyle='desktop';$A.iconSize='large';$A.winW=1142;$A.winH=1211;$A.refresh()">/dev/null; sleep 1.5
xdotool mousemove 1300 700; js "$A.open()">/dev/null; sleep 1
near() { v "(()=>{const [x,y]=$D.glowAt(),[mx,my]=global.get_pointer();return Math.abs(x+$D.root.x-mx)<4&&Math.abs(y+$D.root.y-my)<4})()"; }
ok "starts at the mouse" "$(near)" true; shot glow1
xdotool mousemove 1000 400; sleep .1; ok "glides, doesn't jump" "$(near)" false; sleep 1; ok "gets there" "$(near)" true; shot glow2
read x y <<<"$(v "($D.root.x+$D.root.width-6)+' '+($D.root.y+$D.root.height-6)")"; xdotool mousemove $x $y; sleep 1.2; shot corner
js "$A.change('theme','light')">/dev/null; sleep 1; xdotool mousemove 1400 800; sleep 1; shot light
c() { awk '{print $14+$15}' /proc/$C/stat; }; js "$A.change('theme','dark')">/dev/null; sleep 1; a=$(c); sleep 3; b=$(c); echo "processor use, mouse still: $(((b-a)/3))% (this desktop draws without a graphics card)"
js "$A.close()">/dev/null; sleep .6; ok "stops when closed" "$(v "$D.live.visible+' '+Object.keys($D.timers).length")" "false 0"

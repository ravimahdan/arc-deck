# resizing by mouse, scrolling, spacing, animations
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
edge() { v "$D.root.x+$D.root.width-4" | tr -dc '0-9'; }; top() { v "$D.root.y+4" | tr -dc '0-9'; }
xdotool mousemove 5 5; js "$A.open()">/dev/null; sleep 1; echo "automatic: $(v "[$D.W,$D.H]")"; W0=$(v $D.W)
X=$(edge); Y=$(top); M=$((X-400)); xdotool mousemove $M $((Y-1)) ; sleep .2; xdotool mousedown 1 mousemove $M $((Y+100)) mousemove $M $((Y+250)); sleep .3; shot dragging; ok "outline while dragging" "$(v "!!$D.drag")" true; xdotool mouseup 1; sleep 1
ok "top edge makes it lower" "$(v "$D.H<$D.W*.45+400&&$A.winH==$D.H")" true
X=$(edge); xdotool mousemove $X 700; sleep .2; xdotool mousedown 1 mousemove $((X-100)) 700 mousemove $((X-250)) 700 mouseup 1; sleep 1; echo "now $(v "[$D.W,$D.H]")"; ok "side edge makes it narrower" "$(v "$D.W<=$W0-490")" true; ok "still centred" "$(v "Math.abs($D.root.x*2+$D.root.width-1920)<3")" true
ok "apps scroll" "$(v "$D.pages[0]._scroll")" true; shot small
B="$D.pages[0].get_vscroll_bar()"; ok "scrollbar shown" "$(v "$B.visible&&$B.width>3")" true
xdotool mousemove $(at "$D.tiles[30]") click 5 click 5; sleep .5; ok "wheel scrolls" "$(v "$B.get_adjustment().value>20")" true
js "$B.get_adjustment().set_value(0)">/dev/null; read bx by <<<"$(at "$B")"; ty=$(v "Math.round($B.get_transformed_position()[1]+20)" | tr -dc 0-9); xdotool mousemove $bx $ty mousedown 1 mousemove $bx $((ty+60)) mousemove $bx $((ty+120)) mouseup 1; sleep .5; ok "dragging the scrollbar scrolls" "$(v "$B.get_adjustment().value>20")" true
js "$B.get_adjustment().set_value(0)">/dev/null; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do xdotool key Down; done; sleep .4; ok "arrow keys bring apps into view" "$(v "$B.get_adjustment().value>20")" true
js "$A.close()">/dev/null; sleep .5; js "$A.open()">/dev/null; sleep .7; ok "size is remembered" "$(v "$D.W<=$W0-490")" true
js "$A.resize(300,200)">/dev/null; sleep .8; ok "never smaller than usable" "$(v "[$D.W,$D.H]")" "880,560"; shot least
X=$(edge); xdotool mousemove $X 850; sleep .2; xdotool click --repeat 2 --delay 60 1; sleep 1; ok "double-click goes back to automatic" "$(v "[$A.winW,$D.W]")" "0,$W0"
js "$D.openPanel(0)">/dev/null; sleep .4; shot layout; ok "size buttons" "$(v "$D.panel.get_n_children()>10")" true; js "$D.openPanel(1)">/dev/null; sleep .4; shot look; xdotool key Escape
for k in slide zoom fade; do js "$A.close(); $A.animation='$k'">/dev/null; sleep .4; echo "$k: $(v "($A.open(),[$D.root.opacity,Math.round($D.root.translation_y),$D.root.scale_x.toFixed(2)])")"; sleep .5; ok "$k ends in place" "$(v "[$D.root.opacity,$D.root.translation_y,$D.root.scale_x]")" "255,0,1"
 ok "$k: reopened while closing" "$(v "($A.close(),$A.open(),[$A.isOpen,Main.modalCount])")" "true,1"; sleep .5; ok "$k: still open and solid" "$(v "[$A.isOpen,$A.shade.visible,$D.root.opacity]")" "true,true,255"; js "$A.close()">/dev/null; sleep .5; ok "$k: hidden after closing" "$(v "[$A.shade.visible,Main.modalCount]")" "false,0"; done
js "$A.resize(0,0);$A.open()">/dev/null; sleep .8; n=0; for i in 1 2 3 4 5 6 7 8; do js "$A.resize(0,0)">/dev/null; sleep .4; X=$(edge); xdotool mousemove $X 600 mousedown 1 mousemove $((X-90)) 600 mousemove $((X-200)) 600 mouseup 1; sleep .5; [ "$(v "!$D.drag&&$D.W<=$W0-390")" = true ] && n=$((n+1)); done; ok "fast drags" $n 8
w=$(v $D.W); X=$(edge); xdotool mousemove $X 600; sleep .2; xdotool mousedown 1 mousemove $((X-60)) 600; sleep .2; xdotool key Escape; sleep .2; xdotool mouseup 1; sleep .4; ok "drag cancelled with Escape, menu stays" "$(v "[!!$D.drag,$D.W,$A.isOpen]")" "false,$w,true"

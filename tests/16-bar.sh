# Hover animations of the profile and of Apps/System; full screen with the taskbar shown
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
box() { v "[$D.root.x,$D.root.y,$D.root.width,$D.root.height]"; }
MW=$(v global.stage.width); MH=$(v global.stage.height)
xdotool mousemove $((MW/2)) 700; js "$A.accent='fern';$A.live='off';$A.spacing='comfy';$A.iconStyle='desktop';$A.iconSize='small';$A.view='full';$A.refresh()">/dev/null; sleep 2; js "$A.open()">/dev/null; sleep .8
ok "covers everything by default" "$(box)" "0,0,$MW,$MH"; shot hidden
P="$D.photo.get_parent()"; ring="$P.get_children().find(k=>k!==$D.photo&&!(k.text))"
xdotool mousemove $(at $P); sleep .12; shot me-mid; sleep .8; shot me; ok "ring round the photo" "$(v "[$ring.opacity,$D.photo.scale_x.toFixed(2)]")" "255,1.08"
for i in 1 0; do b="$D.tabs[$i]"; xdotool mousemove $(at $b); sleep .5; shot tab$i; ok "tab $i lights up" "$(v "[$b.get_children()[0].opacity,$b._label.scale_x.toFixed(2),$b._label.style.includes($D.c.hi)]")" "255,1.07,true"; done
ok "ring gone after leaving" "$(v "[$ring.opacity,$D.photo.scale_x]")" "0,1"; ok "other tab back to rest" "$(v "[$D.tabs[1].get_children()[0].opacity,$D.tabs[1]._label.style.includes($D.c.mut)]")" "0,true"
xdotool mousemove $(at "$D.tabs[1]") sleep .05 click 1; sleep .4; xdotool mousemove $((MW/2)) $((MH-300)); sleep .4; ok "click still switches" "$(v "[$D.shown,$D.tabs[1]._label.style.includes($D.c.hi),$D.tabs[1].get_children()[0].opacity]")" "1,true,0"
js "$D.openPanel(0)">/dev/null; sleep .3; shot panel; xdotool mousemove $(at "$D.panel.get_children().flatMap(k=>k.get_children()).find(k=>k.accessible_name==='Taskbar: Shown')") sleep .05 click 1; sleep 1
PH=$(v "Main.panelManager.panels.filter(Boolean)[0].height"); ok "taskbar shown" "$(box)" "0,0,$MW,$((MH-PH))"; ok "settings stay open" "$(v "!!$D.panel")" true; js "$D.closePanel()">/dev/null; xdotool mousemove $((MW/2)) 700; sleep .3; shot shown
xdotool mousemove 60 $((MH-10)) sleep .05 click 1; sleep .5; ok "click on the taskbar closes it" "$(v "[$A.isOpen,Main.modalCount]")" "false,0"
xdotool mousemove $(at $A.actor) sleep .05 click 1; sleep .6; ok "menu button opens" "$(v $A.isOpen)" true; xdotool sleep .05 click 1; sleep .5; ok "and closes" "$(v $A.isOpen)" false
gsettings set org.cinnamon panels-height '["1:60"]'; sleep 1; js "$A.open()">/dev/null; sleep .5; ok "follows a thicker taskbar" "$(box)" "0,0,$MW,$((MH-60))"; js "$A.close()">/dev/null; sleep .3
gsettings set org.cinnamon panels-autohide '["1:true"]'; sleep 1; js "$A.open()">/dev/null; sleep .5; ok "a taskbar that hides takes no room" "$(box)" "0,0,$MW,$MH"; js "$A.close()">/dev/null; gsettings set org.cinnamon panels-autohide '["1:false"]'; sleep 1
for p in top left right; do gsettings set org.cinnamon panels-enabled "[\"1:0:$p\"]"; sleep 2.5; js "$A.open()">/dev/null; sleep .6; case $p in top) w="0,60,$MW,$((MH-60))";; left) w="60,0,$((MW-60)),$MH";; right) w="0,0,$((MW-60)),$MH";; esac; ok "taskbar at the $p" "$(box)" "$w"; shot at-$p; js "$A.close()">/dev/null; sleep .3; done
js "$A.view='window';$A.refresh()">/dev/null; sleep 1.5; js "$A.open()">/dev/null; sleep .4; js "$D.openPanel(0)">/dev/null; ok "window view keeps its size buttons" "$(v "$D.panel.get_children().some(k=>k.text==='Window size')")" true

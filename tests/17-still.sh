# Things that change under a mouse that doesn't move: is what lies under it lit?
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
js "global.under=()=>{let d=$D,[x,y]=global.get_pointer(),a=d._under(global.stage.get_actor_at_pos(1,x,y)),n=k=>k?(k.accessible_name||k._name||(k._app&&k._app.name)||'?'):'nothing';return n(a)+' / '+n(d._hot)}">/dev/null
same() { r=$(v "global.under()"); [ "${r% / *}" = "${r#* / }" ] && { [ "${r% / *}" != nothing ] || [ -n "$2" ]; } && echo "pass  $1 ($r)" || echo "FAIL  $1: under mouse / lit = $r"; }
go() { xdotool mousemove $1 $2; sleep .3; }; tap() { xdotool mousemove $1 $2 sleep .06 click 1; sleep ${3:-1.2}; }
btn() { echo "$D.topBox.get_children().find(k=>k._tip&&k!==$D.gear)"; }
MW=$(v global.stage.width); MH=$(v global.stage.height)
xdotool mousemove 5 5; js "$A.live='off';$A.spacing=100;$A.iconSize=34;$A.view='full';$A.refresh()">/dev/null; sleep 2; js "$A.open()">/dev/null; sleep .8
P=$(at "$(btn)"); go $P; same "full-screen button, mouse moved onto it"
js "$A.close()">/dev/null; sleep .5; js "$A.open()">/dev/null; sleep .6; same "opened with the mouse resting on the button"; shot still
tap $P; js "$D.root.x">/dev/null; echo "      after the click: view $(v $A.view)"; P=$(at "$(btn)"); tap $P 1.5; echo "      after the click: view $(v $A.view)"
xdotool mousemove 5 5; sleep .3; go $(at "$(btn)"); js "$A.change('theme','light')">/dev/null; sleep 1; same "redrawn under the mouse"; js "$A.change('theme','dark')">/dev/null; sleep 1
xdotool mousemove 5 5; sleep .2; G=$(at $D.gear); tap $G .4; same "settings opened by its button"; tap $G .4; same "settings closed again"
js "$D.openPanel(0)">/dev/null; sleep .3; t="$D.panel.get_children().flatMap(k=>[k,...k.get_children()]).find(k=>k.accessible_name==='App names: On')"; tap $(at "$t") 1.2; same "option clicked in the settings"; js "$A.change('namesFull',true)">/dev/null; sleep 1; cov=$(at "$D.tiles.find(t=>{const p=t.get_transformed_position(),q=$D.panel.get_transformed_position();return t._page==$D.shown&&p[0]>q[0]+20&&p[1]>q[1]+60&&p[0]+t.width<q[0]+$D.panel.width-20&&p[1]+t.height<q[1]+$D.panel.height-20})"); go $cov; js "$D.closePanel()">/dev/null; sleep .3; same "app that was behind the settings"
go $(at "$D.pages[0]._at.col.get_children()[1].get_children().find(k=>k._app)"); xdotool click 5; sleep .5; same "after the mouse wheel"; xdotool click 5 sleep .1 click 5; sleep .5; same "after more wheel" gap
xdotool click 4 click 4 click 4 click 4; sleep .5; go $(at "$D.tiles[20]"); xdotool key Tab; sleep .4; ok "Tab lights nothing hidden" "$(v "[!!$D._hot,$D.sel===$D.list[0]||!$D.calm]")" "false,true"; xdotool key Tab; sleep .4; go $(($(at "$D.tiles[20]" | cut -d' ' -f1)+2)) $(at "$D.tiles[20]" | cut -d' ' -f2)
xdotool click 3; sleep .4; xdotool key Escape; sleep .4; ok "right-click menu closed with Esc" "$(v "$D.lit===$D.tiles[20]._app")" true
Q=$(at "$D.rows[0]"); go $Q; n=$(v "$D.rows[0]._app.name"); same "pinned row"; shot end; js "$A.close()">/dev/null; sleep .4
# opening and typing must leave Enter alone, whatever app the mouse rests on
xdotool mousemove $(at "$D.tiles[12]"); sleep .4; js "$A.open()">/dev/null; sleep .6; ok "app under a resting mouse doesn't take Enter" "$(v "$D.sel===$D.list[0]")" true; xdotool type libre; sleep .4; ok "nor while typing" "$(v "$D.sel.name")" LibreOffice; xdotool key Escape; sleep .3
xdotool key Right Down Down Down Down Down Down Down; sleep .4; ok "arrow keys keep it while scrolling" "$(v "$D.lit===$D.sel&&!$D._hot")" true
js "$A.close()">/dev/null; sleep .3; js "$A.open()">/dev/null; sleep .4
for t in 0 1; do js "$D.openPanel($t)">/dev/null; sleep .2; if [ $t = 1 ]; then xdotool mousemove $(at "$D.panel.get_children().flatMap(k=>[k,...k.get_children()]).find(k=>k.accessible_name==='Theme: Paper')") ; sleep .3; shot option; fi; ok "everything clickable reacts (settings page $t)" "$(v "(()=>{let bad=[],go=a=>{if(a.mapped&&a._run&&!(a._over||a._enter||a._app))bad.push(a.accessible_name||(a._t&&a._t.text)||a+'');a.get_children().forEach(go)};go($D.root);return bad.join()})()")" ""; done
js "$A.close()">/dev/null; sleep .4; ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

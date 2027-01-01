# The calm look: highlight, keyboard, search, nothing found, sizes and themes
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
lit="$D.tiles.concat($D.resTiles||[]).filter(t=>t._state===2).map(t=>t._app.name).join()"
xdotool mousemove 5 5; js "$A.accent='fern';$A.live='off';$A.spacing='compact';$A.iconStyle='desktop';$A.iconSize='medium';$A.winW=1142;$A.winH=1211;$A.refresh()">/dev/null; sleep 2; xdotool key super; sleep 1; shot open
ok "calm is the default" "$(v "$A.look+' '+$D.calm")" "calm true"; ok "only the pinned list is lit at first" "$(v "$lit+'|'+$D.lit.name")" "|Firefox Web Browser"
xdotool key Right; sleep .3; ok "arrow key shows where it is" "$(v "$lit===$D.sel.name&&$D.sel.name!=='Firefox Web Browser'")" true
xdotool mousemove $(at "$D.tiles[12]"); sleep .15; ok "mouse lights its app at once" "$(v "$lit===$D.tiles[12]._app.name&&$D.sel===$D.tiles[12]._app")" true; shot hover
xdotool mousemove $(at "$D.rows[2]"); sleep .15; ok "pinned list lights too" "$(v "$D.sel===$D.rows[2]._app")" true
xdotool click 3; sleep .3; ok "right-click has the app's options" "$(v "$D.menu.get_n_children()>3")" true; shot menu; xdotool key Escape; sleep .2
xdotool mousemove 5 5; xdotool type libre; sleep .5; ok "search shows only matches" "$(v "$D.tiles.filter(t=>t.mapped).length+' '+($D.resTiles.length==$D.hits.length&&$D.resTiles.every(t=>t.mapped))")" "0 true"; ok "best match lit" "$(v "$lit")" LibreOffice; shot search
xdotool key Right Right; sleep .3; ok "arrow goes through matches" "$(v "$lit===$D.list[2].name")" true
js "$D.launch=a=>{global.ran=a.name}">/dev/null; xdotool mousemove $(at "$D.resTiles[1]") sleep .05 click 1; sleep .3; ok "click starts a match" "$(v "global.ran===$D.resTiles[1]._app.name")" true
js "$D.entry.set_text('')">/dev/null; xdotool type zzqqx; sleep .4; ok "nothing found is said" "$(v "$D.none.get_children()[0].text")" "Nothing found"; shot none
js "$D.entry.set_text('')">/dev/null; xdotool type garden; sleep .4; ok "folder by Enter" "$(v "$D.none.get_children()[0].text")" Garden_plans
xdotool key Escape; sleep .3; ok "all back after clearing" "$(v "$D.pages[0]._at.col.get_children().every(c=>c.visible)&&!$D.none&&!$D.res")" true
xdotool key Tab; sleep .3; shot system; xdotool type e; sleep .4; shot letter; ok "results fit without scrolling" "$(v "$D.res.height<=$D.pages[0].height")" true; xdotool key Escape
echo "slowest keystroke, ms: $(v "(()=>{let m=0;for(const q of ['a','ap','s','so','e','ed','li','x','','a','']){let t=GLib.get_monotonic_time();$D.entry.set_text(q);m=Math.max(m,GLib.get_monotonic_time()-t)}return (m/1000).toFixed(1)})()")"
js "$D.openPanel(1)">/dev/null; sleep .4; shot panel; js "$D.closePanel()">/dev/null
xdotool mousemove 5 5; for t in light paper; do js "$A.change('theme','$t')">/dev/null; sleep 1; shot $t; done
js "$A.theme='dark';$A.live='glow';$A.refresh()">/dev/null; sleep 1; xdotool mousemove 1250 700; sleep 1; shot glow; xdotool mousemove 5 5
js "$A.live='off';$A.winW=0;$A.winH=0;$A.refresh()">/dev/null; sleep 1; shot auto; js "$A.change('view','full')">/dev/null; sleep 1; shot full
js "$A.view='window';$A.textSize=130;$A.spacing='comfy';$A.refresh()">/dev/null; sleep 1; shot big
js "$A.close()">/dev/null; sleep .4; ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

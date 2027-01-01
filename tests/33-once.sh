# In both views the pinned apps stay on the left during a search, and every match is shown once, on the right
. "$R/tests/lib.sh"
xdotool mousemove 5 5; show; pins="$D.rows.filter(r=>r.visible).map(r=>r._app.name).join()"; P=$(v "$pins"); i="$D.list.indexOf($D.sel)"
q "$D.launch=a=>{global.ran=a.name}"
xdotool type libre; sleep .5; shot libre; n=$(v "$D.hits.length"); N=$(v "$D.pages[0]._at.N"); echo "      $n matches, $N in a line"
ok "the pinned apps stay" "$(v "$D.lt.text+'|'+$pins")" "Pinned|$P"; ok "each match once" "$(v "[$D.resTiles.length,new Set($D.resTiles.map(t=>t._app.id)).size].join()")" "$n,$n"
ok "the first one is selected, and nothing on the left" "$(v "[$D.sel===$D.hits[0],$D.resTiles[0]._state,$D.rows.filter(r=>(r.style||'').includes('background')).length]")" "true,2,0"
ok "matching letters in colour" "$(v "$D.resTiles[1]._mk.includes('\">Libre</span>')")" true; ok "numbers on the left only while they open the pins" "$(v "$D.calm||!$D.rows[0]._k.visible")" true; xdotool type o; sleep .3; ok "also after one more letter" "$(v "$D.resTiles[1]._mk.includes('\">LibreO</span>')")" true; xdotool key BackSpace; sleep .3
xdotool key Right; sleep .15; ok "right: the next one" "$(v "$i")" 1; xdotool key Left; sleep .15; ok "left: back" "$(v "$i")" 0
xdotool key Down; sleep .15; ok "down: a line lower" "$(v "$i")" $((N < n ? N : 1)); xdotool key Up; sleep .15; ok "up: back" "$(v "$i")" 0
xdotool key Up; sleep .15; ok "up from the first: the last" "$(v "$i")" $((n-1)); xdotool key Right; sleep .15; ok "right stops there" "$(v "$i")" $((n-1)); xdotool key Down; sleep .15; ok "down from the last: the first" "$(v "$i")" 0
xdotool key Left Left; sleep .15; xdotool type x; sleep .3; ok "left at the first one moves the text cursor" "$(v "$D.query")" libxre
q "$D.entry.set_text('libre')"; sleep .3; xdotool key alt+3; sleep .3; ok "Alt + 3 opens the third result" "$(v "global.ran===$D.hits[2].name")" true
q "$D.entry.set_text('');$D.entry.set_text('libre')"; sleep .3; xdotool key End Return; sleep .3; ok "Enter opens the first" "$(v "global.ran===$D.hits[0].name")" true
xdotool mousemove $(at "$D.rows[2]"); sleep .3; xdotool click 1; sleep .3; ok "a pinned app opens during a search" "$(v "global.ran===$D.rows[2]._app.name")" true
xdotool type ' w'; sleep .4; ok "typing on goes back to the first result" "$(v "$i")" 0; xdotool mousemove 5 5
q "global.ran='';$D.entry.set_text('zzqqx')"; sleep .4; shot none; xdotool key Down Return; sleep .2; ok "nothing found: pins stay, Enter does nothing" "$(v "$pins+'|'+global.ran")" "$P|"
xdotool mousemove $(at "$D.rows[1]"); sleep .3; xdotool key Return; sleep .3; ok "then a pinned app under the mouse opens by Enter or click" "$(v "global.ran==='' ||global.ran===$D.rows[1]._app.name")" true; xdotool mousemove 5 5
xdotool key Escape; sleep .4; ok "cleared: first pin selected" "$(v "[$D.query,$D.sel===$D.rows[0]._app,$D.list.length,$D.calm||$D.rows[0]._k.visible]")" ",true,$(v "$D.rows.filter(r=>r.visible).length"),true"; xdotool key alt+2; sleep .3; ok "Alt + 2 opens the second pin" "$(v "global.ran===$D.rows[1]._app.name")" true
q "$D.entry.set_text('e');$A.change('accent','rose')"; sleep 1.5; ok "a rebuild during a search keeps both" "$(v "[$D.query,$pins==='$P',$D.resTiles[0]._state]")" "e,true,2"; ok "the keys reach only what is shown" "$(v "$D.list.length===$D.resTiles.length")" true; shot many
set_ "$A.namesWindow=false"; q "$D.entry.set_text('libre')"; sleep .2; xdotool key Right; sleep .4; shot icons; ok "without names: the arrows name the app" "$(v "$D.tip.visible+'|'+($D.tip.text===$D.sel.name)")" "true|true"
set_ "$A.namesWindow=true;$A.shape='list'"; q "$D.entry.set_text('libre')"; sleep .4; shot list; ok "as a list too" "$(v "$D.resTiles.length===$D.hits.length&&$D.resTiles[0]._state")" 2
hide; ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

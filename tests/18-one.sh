# The calm look lights one thing at a time
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
js "global.lit=()=>{let d=$D,o=[];for(const t of d.tiles.concat(d.resTiles||[]))if(t.mapped&&t._state)o.push('tile '+t._app.name);for(const r of d.rows)if(r.mapped&&r.style.includes('background'))o.push('row '+r._app.name);if(d._hot&&!d._hot._app)o.push('button '+(d._hot.accessible_name||d._hot._name));return o.join(' + ')}">/dev/null
is() { sleep .35; r=$(v "global.lit()"); [ "$r" = "$2" ] && echo "pass  $1" || echo "FAIL  $1: lit is [$r], want [$2]"; }
to() { xdotool mousemove $(at "$1"); }
full="$D.topBox.get_children().find(k=>k._tip&&k!==$D.gear)"; T20=$(v "$D.tiles[20]._app.name"); T21=$(v "$D.tiles[21]._app.name"); FF="Firefox Web Browser"; ff="$D.tiles.find(t=>t._app.id=='firefox.desktop')"
xdotool mousemove 5 5; js "$A.live='off';$A.spacing='comfy';$A.iconSize='small';$A.view='full';$A.refresh()">/dev/null; sleep 2; js "$A.open()">/dev/null; sleep .6
is "opened" "row $FF"
to "$D.tiles[20]"; is "mouse on an app" "tile $T20"; to "$full"; is "then on a button" "button Back to window"; shot button
to "$D.gear"; is "next button" "button Menu settings"; to "$D.photo.get_parent()"; is "profile" "button Account details"; to "$D.places[0]"; is "folder" "button $(v "$D.places[0].accessible_name")"
to "$D.tiles[21]"; is "back on an app" "tile $T21"; xdotool click 3; sleep .3; to "$D.menu.get_children().filter(k=>k._run)[0]"; sleep .3; r=$(v "global.lit()"); echo "      right-click menu, the app it belongs to stays lit: $r"; xdotool key Escape; is "menu closed by key" "tile $T21"
to "$ff"; is "pinned app on the right" "tile $FF"; to "$D.rows[0]"; is "pinned app on the left" "row $FF"; to "$D.rows[2]"; is "another pinned app" "row $(v "$D.rows[2]._app.name")"
to "$D.tiles[20]"; sleep .3; xdotool key Right; is "arrow key while the mouse rests on an app" "tile $T21"; xdotool mousemove_relative 1 1; is "mouse moves again" "tile $T20"
to "$full"; sleep .3; xdotool key Right; is "arrow key while the mouse rests on a button" "tile $(v "$D.sel.name")"; xdotool mousemove_relative 1 1; is "button again" "button Back to window"
xdotool type libre; is "typing while on a button" "tile LibreOffice + row LibreOffice"; to "$D.resTiles[2]"; is "mouse on a result" "tile $(v "$D.resTiles[2]._app.name")"; to "$D.rows[1]"; is "mouse on a match" "row $(v "$D.rows[1]._app.name")"; xdotool key Down; is "down key" "tile $(v "$D.list[2].name") + row $(v "$D.list[2].name")"
to "$full"; is "button during a search" "button Back to window"; js "$D.launch=a=>{global.ran=a.name}">/dev/null; xdotool key Return; sleep .2; [ "$(v global.ran)" = LibreOffice ] && echo "pass  Enter takes the best match" || echo "FAIL  Enter ran $(v global.ran)"
xdotool key Escape; is "cleared" "row $FF"; to "$D.tabs[1]"; sleep .1; xdotool click 1; is "System clicked" "button System"; xdotool key Tab; is "Tab key" "row $FF"
js "$A.close()">/dev/null; sleep .4; to "$full"; sleep .3; js "$A.open()">/dev/null; is "opened with the mouse on a button" "button Back to window"
js "$A.close()">/dev/null; sleep .4

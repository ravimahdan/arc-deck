# An app dragged from the list onto the pinned ones is pinned where the line stands
. "$R/tests/lib.sh"
xdotool mousemove 5 5; set_ "$A.winW=1142;$A.winH=1211;$A.spacing=0"
js "global.ran=0;global.pins=()=>global.settings.get_strv('favorite-apps').map(x=>x.replace('.desktop','').split('.').pop());global.seen=()=>$D.rows.filter(r=>r.visible).map(r=>r._app.id.replace('.desktop','').split('.').pop());
 global.fresh=()=>{$D.launch=()=>{global.ran++}};global.free=n=>$D.tiles.filter(t=>t._page==$D.shown&&t.mapped&&!imports.ui.appFavorites.getAppFavorites().isFavorite(t._app.id))[n]" >/dev/null
START="['firefox.desktop','org.gnome.Calculator.desktop','org.gnome.Calendar.desktop','mintinstall.desktop','cinnamon-settings.desktop','cinnamon-settings-themes.desktop','org.gnome.Rhythmbox3.desktop']"
reset() { q "global.settings.set_strv('favorite-apps',$1)"; sleep .5; }
row() { v "(r=>{const p=r.get_transformed_position();return Math.round(p[0]+r.width/2)+' '+Math.round(p[1]+r.height*$2)})($D.rows[$1])" | tr -dc '0-9 '; }
lift() { xdotool mousemove $1 $2; sleep .25; xdotool mousedown 1; sleep .1; xdotool mousemove_relative -- -12 6; sleep .1; xdotool mousemove $3 $4; sleep .15; }
drop() { xdotool mouseup 1; sleep .5; }
clean() { ok "$1: nothing left behind" "$(v "[$D.drag===null,$A.shade.get_n_children(),$D.tiles.every(t=>t.opacity==255),global.ran].join()")" "true,$KIDS,true,0"; }
show; q "global.fresh()"; KIDS=$(v "$A.shade.get_n_children()"); HAVE=$(v "$D.rows.length"); echo "      room for $HAVE pinned apps"
# into the middle
N=$(v "global.free(3)._app.id.replace('.desktop','').split('.').pop()"); lift $(at "global.free(3)") $(row 2 .1)
ok "the line stands between the second and third" "$(v "(d=>{const g=d.drag,y=d.rows[2].get_transformed_position()[1];return g.k+','+g.line.visible+','+(Math.abs(g.line.y+g.line.height/2-y)<=2)})($D)")" "2,true,true"
ok "the picture is under the mouse" "$(v "(d=>{const [x,y]=global.get_pointer(),p=d.drag.pic;return Math.abs(p.x+p.width/2-x)<=2&&Math.abs(p.y+p.height/2-y)<=2})($D)")" true; shot middle
drop; ok "pinned third" "$(v "global.pins()[2]")" "$N"; ok "eight pins now" "$(v "global.pins().length")" 8; ok "the list shows the same" "$(v "global.seen().join()==global.pins().slice(0,$HAVE).join()")" true; ok "still open" "$(v "$A.isOpen")" true; clean middle; shot after
# an app that is pinned already moves
lift $(at "$D.tiles.find(t=>t._app.id.startsWith('firefox')&&t._page==$D.shown)") $(row 3 .1); drop; ok "a pinned one moves, no double" "$(v "global.pins().indexOf('firefox')+','+global.pins().length+','+new Set(global.pins()).size")" "2,8,8"
B=$(v "global.pins().join()"); lift $(at "$D.tiles.find(t=>t._app.id.startsWith('firefox')&&t._page==$D.shown)") $(row 2 .9); drop; ok "dropped on its own place: no change" "$(v "global.pins().join()")" "$B"
# called off
lift $(at "global.free(0)") $(row 1 .1); xdotool key Escape; sleep .2; ok "Esc calls it off, the menu stays" "$(v "[$D.drag===null,$A.isOpen].join()")" "true,true"; drop; ok "Esc: pins unchanged" "$(v "global.pins().join()")" "$B"; clean Esc
lift $(at "global.free(0)") $(at "global.free(5)"); ok "no line away from the pins" "$(v "$D.drag.line.visible")" false; shot away; drop; ok "dropped elsewhere: unchanged, still open" "$(v "global.pins().join()+$A.isOpen")" "${B}true"; clean elsewhere
# a click is still a click, also with a small slip
xdotool mousemove $(at "global.free(1)"); sleep .2; xdotool mousedown 1; xdotool mousemove_relative 3 2; sleep .1; xdotool mouseup 1; sleep .3; ok "a click still opens the app" "$(v "global.ran")" 1; q "global.ran=0"; show; q "global.fresh()"
# search results
xdotool mousemove 5 5; xdotool type calc; sleep .5; q "global.hit=$D.resTiles.find(t=>!imports.ui.appFavorites.getAppFavorites().isFavorite(t._app.id))||$D.resTiles[0]"; H=$(v "global.hit._app.id.replace('.desktop','').split('.').pop()")
lift $(at "global.hit") $(row 0 .1); shot search; drop; ok "a search result too, at the top" "$(v "global.pins()[0]")" "$H"; ok "the search stays" "$(v "$D.query")" calc; clean search; xdotool key Escape; sleep .4
# empty and full
reset "[]"; N=$(v "global.free(2)._app.id.replace('.desktop','').split('.').pop()"); lift $(at "global.free(2)") $(row 4 .5); ok "no pins: the line is at the top" "$(v "$D.drag.k")" 0; drop; ok "the first pin" "$(v "global.pins().join()+'|'+global.seen().join()")" "$N|$N"
hide; set_ "$A.winW=880;$A.winH=560;$A.iconSize=60"; q "global.settings.set_strv('favorite-apps',[...new Set($D.apps.map(a=>a.id))].slice(0,10));global.ten=global.pins()"; sleep .5; show; q "global.fresh()"; R9=$(v "$D.rows.length"); ok "more pins than room" "$(v "$D.rows.length<global.ten.length")" true
N=$(v "global.free(0)._app.id.replace('.desktop','').split('.').pop()"); lift $(at "global.free(0)") $(row $((R9-1)) .95); shot tight; drop; ok "a full list shows the new one last" "$(v "global.seen().pop()")" "$N"; ok "nothing lost" "$(v "global.pins().length")" 11
ok "the hidden ones keep their order" "$(v "global.pins().filter(x=>x!='$N').join()==global.ten.join()")" true
# closing in the middle of it, as a list, in full screen
lift $(at "global.free(1)") $(row 0 .1); q "$A.close()"; sleep .4; ok "closing lets go" "$(v "[$D.drag===null,$A.isOpen,Main.modalCount].join()")" "true,false,0"; xdotool mouseup 1; clean closing
set_ "$A.winW=1142;$A.winH=1000;$A.iconSize=34;$A.shape='list'"; reset "$START"; show; q "global.fresh()"; N=$(v "global.free(1)._app.id.replace('.desktop','').split('.').pop()"); lift $(at "global.free(1)") $(row 1 .1); shot list; drop; ok "from a list" "$(v "global.pins()[1]")" "$N"; hide
set_ "$A.view='full';$A.shape='grid'"; reset "$START"; show; q "global.fresh()"; N=$(v "global.free(1)._app.id.replace('.desktop','').split('.').pop()"); lift $(at "global.free(1)") $(row 1 .1); shot full; drop; ok "in full screen" "$(v "global.pins()[1]")" "$N"; clean "full screen"
xdotool mousemove 5 5; hide; ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

# Does the menu notice a slow computer, and recover? Slowness is played by making each result tile take 12 ms.
. "$R/tests/lib.sh"
set_ "$A.look='$(v $A.look)'"; q "$A.watched(9)"; ok "a fast computer keeps the animation" "$(v "[$A.slow,$A.keepsUp(true)]")" "false,true"
q "$A.watched(2);$A.watched(1)"; ok "two bad openings change nothing" "$(v $A.slow)" false; q "$A.watched(2)"; ok "three do" "$(v $A.slow)" true
q "$A.open();global.op=$D.root.opacity+','+$D.root.translation_y"; ok "then the menu is there at once" "$(v global.op)" "255,0"; sleep .3; hide; ok "and closes at once" "$(v "[$A.isOpen,$A.shade.visible,Main.modalCount]")" "false,false,0"
q "for(let i=0;i<11;i++)$A.keepsUp(true)"; ok "later it tries the animation again" "$(v "$A.keepsUp(true)")" true; q "$A.watched(8)"; ok "one good opening brings it back" "$(v "$A.slow")" false
show; q "global.P=Object.getPrototypeOf($D);global.mk=global.P.dress;global.P.dress=function(t,at,a){if(t._app===a)return;const n=GLib.get_monotonic_time();while(GLib.get_monotonic_time()-n<12000);return global.mk.call(this,t,at,a)}"
q "$D.entry.set_text('f');global.n1=$D.resTiles.length;global.r=!!$D.rest"; full=$(v "Math.min($D.hits.length,1e3)"); ok "slow: the best four come first" "$(v "[global.n1<=6,global.r]")" "true,true"; ok "slow: the first one is lit" "$(v "$D.lit===$D.hits[0]")" true
sleep 2.5; ok "slow: the others follow" "$(v "[!!$D.rest,$D.resTiles.length>4,$D.resTiles.every((t,i)=>t._app===$D.hits[i])]")" "false,true,true"
q "$D.entry.set_text('');$D.entry.set_text('f');$D.entry.set_text('fire');global.n2=$D.resTiles.map(t=>t._app.id).join()===$D.hits.slice(0,$D.resTiles.length).map(a=>a.id).join()"; sleep 1; ok "typing on drops the unfinished ones" "$(v "[global.n2,$D.resTiles.every((t,i)=>t._app===$D.hits[i]),!!$D.rest]")" "true,true,false"
q "$D.entry.set_text('');$D.entry.set_text('f')"; xdotool key Down; sleep .1; ok "arrow keys get all results" "$(v "[!!$D.rest,$D.sel===$D.list[1]]")" "false,true"
q "$D.entry.set_text('');$D.entry.set_text('f');$A.close()"; sleep 1.5; show; ok "closed half-way: opens clean" "$(v "[$D.query,$D.res===null,$D.pages[0]._at.col.get_children().every(c=>c.visible||c===$D.pages[0]._at.card)]")" ",true,true"; hide; q "global.P.dress=global.mk"
# On a slow computer a search shows the best matches first; here that is forced, to look at both halves
words() { v "$D.rows.filter(r=>r.visible).map(r=>r._t.clutter_text.text).join()===$D.list.map(a=>a.name).join()"; }
show; q "$A.slow=true;$D.entry.set_text('f');global.a=[$D.todo.length>0,$D.rows.slice(0,4).every((r,i)=>r._app===$D.list[i]),$D.lit===$D.hits[0]].join()"; ok "in steps: the best four names at once" "$(v global.a)" "true,true,true"
sleep .6; [ "$(v $D.calm)" = true ] || ok "in steps: the page has moved down below the results" "$(v "(d=>{const a=d.pages[0]._at,k=a.col.get_children();return k[0]===a.card&&a.card.mapped&&a.card.height==a.card._h&&Math.abs(a.card.get_transformed_position()[1]-d.pages[0].get_transformed_position()[1])<2&&k[1].get_transformed_position()[1]>=a.card.get_transformed_position()[1]+a.card.height})($D)")" true; ok "in steps: then all names" "$(words),$(v "$D.todo.length")" "true,0"
q "$D.entry.set_text('fi')"; xdotool key Down; sleep .15; ok "in steps: an arrow key completes it" "$(v "[$D.todo.length,$D.sel===$D.list[1]]"),$(words)" "0,true,true"
q "$D.entry.set_text('zzqqxx');$D.entry.set_text('');$D.entry.set_text('fire')"; sleep .6; ok "in steps: found again after nothing" "$(v "[$D.none===null||$D.none===undefined,$D.sel===$D.hits[0],$D.asList||!$D.big||!$D.big.get_n_children()||$D._paned===$D.sel]")" "true,true,true"
q "$D.entry.set_text('do')"; sleep .6; ok "in steps: folders sorted out too" "$(v "$D.places.every(b=>b.opacity==($D.placeHits.includes(b)?255:77))&&$D.placeHits.length>0")" true
q "$D.entry.set_text('fire')"; xdotool key Escape; sleep .5; ok "in steps: clearing puts everything back" "$(v "[$D.query==='',$D.tiles.every(t=>t.opacity==255),$D.places.every(b=>b.opacity==255),$D.pages[0].visible,$D.res===null]"),$(words)" "true,true,true,true,true,true"
q "$D.entry.set_text('f')"; xdotool key Return; sleep .5; ok "Enter right after a letter starts the best match" "$(v "$A.isOpen")" false
sleep .5; show; q "$A.slow=false;$D.heavy=false;$D.entry.set_text('f');global.a=$D.todo.length"; ok "a fast computer does it all at once" "$(v global.a),$(words)" "0,true"; hide
ok "few result tiles are kept" "$(v "$D.pages.reduce((n,p)=>n+(p._at.slots||[]).length,0)<=48")" true

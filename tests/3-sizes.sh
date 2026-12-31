xdotool mousemove 5 5
for vw in window full; do for n in true false; do for t in 100 130; do
js "$A.view='$vw';$A.namesWindow=$n;$A.namesFull=$n;$A.textSize=$t;$A.refresh()" >/dev/null; sleep .3; js "$A.open()">/dev/null; sleep 1.2
js "let d=$A.deck,m=d.mon,o=d.root; '$vw names=$n text=$t '+Math.round(d.W)+'x'+Math.round(d.H)+' Z='+d.Z.toFixed(2)+' scroll='+d.pages.map(p=>p._scroll)+' rows='+d.rows.length+' places='+d.places.filter(p=>p.visible).map(p=>p._place.name).length+' inside='+(o.x>=m.x&&o.y>=m.y&&o.x+o.width<=m.x+m.width&&o.y+o.height<=m.y+m.height)+' cut='+d.places.filter(b=>b.get_child_at_index(0).clutter_text.get_layout().is_ellipsized()).length"
[ $n = true ] && shot $vw-$t; js "$A.close()">/dev/null; sleep .2; done; done; done
for l in orbit drift glow; do js "$A.view='window';$A.textSize=100;$A.live='$l';$A.namesWindow=true;$A.refresh()">/dev/null; sleep .3; js "$A.open()">/dev/null; sleep 1.5; shot $l; js "'$l moving parts '+$A.deck.live.get_n_children()"; js "$A.close(); '$l after closing: '+$A.deck.live.visible+' '+Object.keys($A.deck.timers).length"; done

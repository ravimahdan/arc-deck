# The list in columns: icon and name side by side, in as many columns as fit
. "$R/tests/lib.sh"
base=$(v "$D.tiles.length"); show; q "$D.openPanel(0)"; sleep .3; o() { echo "$D.panel.get_children().flatMap(k=>[k,...k.get_children()]).find(k=>k.accessible_name=='$1')"; }
xdotool mousemove $(at "$(o "Show as: Columns")"); sleep .2; xdotool click 1; sleep 1.5; ok "chosen in the menu's own settings" "$(v "[$A.shape,$A.isOpen,$D.asList]")" "columns,true,true"; xdotool mousemove 5 5
ok "App names option goes away" "$(v "!!($(o "App names: On"))")" false; shot panel; xdotool key Escape; sleep .3; shot list
ok "same apps as the grid" "$(v $D.tiles.length)" $base
whole() { v "(d=>d.tiles.filter(t=>t._page==0).every(t=>{const i=t.get_child_at_index(0),l=t._l;return i.x>=0&&i.x+$D.P($D.pages[0]._at.ic)<=l.x&&l.x+l.width<=t.width+1&&Math.abs(l.y+l.height/2-t.height/2)<4&&Math.abs(i.y+$D.P($D.pages[0]._at.ic)/2-t.height/2)<2}))($D)"; }
flat() { v "(d=>{const c=new Map();d.tiles.forEach(t=>{const k=t.get_parent();if(!c.has(k))c.set(k,[]);c.get(k).push(t)});return [...c].every(([k,a])=>a.every((t,i)=>t.x+t.width<=k.width&&t.y+t.height<=k.height&&a.slice(i+1).every(u=>t.x+t.width<=u.x||u.x+u.width<=t.x||t.y+t.height<=u.y||u.y+u.height<=t.y)))})($D)"; }
ok "icon, then name, both centred" "$(whole)" true; ok "rows never overlap or stick out" "$(flat)" true
ok "more than one column" "$(v "$D.pages[0]._at.N>1")" true
xdotool mousemove $(at "$D.tiles[5]"); sleep .3; ok "hover lights that app only" "$(v "[$D.lit===$D.tiles[5]._app,$D.sel===$D.tiles[5]._app]")" "true,true"; shot hover
q "global.ran='';$D.launch=a=>{global.ran=a.id}"; xdotool click 1; sleep .3; ok "a click starts it" "$(v "global.ran===$D.tiles[5]._app.id")" true
q "delete $D.launch"; xdotool mousemove 5 5; hide; show; xdotool key Down; sleep .1; xdotool key Left; sleep .1; a=$(v "$D.sel.id"); xdotool key Right; sleep .1; b=$(v "$D.sel.id"); xdotool key Left; sleep .1; ok "arrow keys: right and back" "$([ "$a" != "$b" ] && v "$D.sel.id==='$a'")" true
for i in $(seq 40); do xdotool key Down; done; sleep .3; ok "arrow down scrolls along" "$(v "(d=>{const t=d.sel.tile,p=t.get_transformed_position()[1],v=d.pages[d.shown],q=v.get_transformed_position()[1];return p>=q-1&&p+t.height<=q+v.height+1})($D)")" true
xdotool type libre; sleep .4; ok "search shows results as a list" "$(v "[$D.resTiles.length>4,$D.resTiles[0].width>$D.resTiles[0].height*3]")" "true,true"; shot search; xdotool key Escape; sleep .3
xdotool key Tab; sleep .3; ok "System page too" "$(v "$D.shown")" 1; shot system; hide
for x in "view='full'" "view='window';$A.textSize=145;$A.winW=880;$A.winH=560" "textSize=85;$A.spacing=0;$A.iconSize=60;$A.winW=1880;$A.winH=1200"; do set_ "$A.$x" 1.5; show; ok "fits with ${x%%;*}" "$(whole),$(flat)" "true,true"; shot "l-$(echo "$x" | cut -c1-8 | tr -dc a-zA-Z)"; hide; done
set_ "$A.shape='grid'"; show; ok "back to the grid" "$(v "[$D.asList,$D.tiles.length]")" "false,$base"; hide
q "$A.settings.setValue('apps-as','columns')"; sleep 1.5; ok "Cinnamon's own settings window works too" "$(v "[$A.shape,$D.asList]")" "columns,true"

# Sliders for icon size, spacing and text size, and the apps from A to Z without categories
. "$R/tests/lib.sh"
xdotool mousemove 5 5; set_ "$A.winW=1142;$A.winH=900;$A.iconSize=46;$A.spacing=50;$A.shape='grid'"
js "global.opt=n=>{let f;const w=a=>{if((a.accessible_name||'').startsWith(n))f=a;a.get_children().forEach(w)};w($D.panel);return f};global.spot=(n,val)=>{const b=global.opt(n),p=b.get_transformed_position();return Math.round(p[0]+b._slide.px(val))+' '+Math.round(p[1]+b.height/2)};
 global.names=()=>$D.tiles.filter(t=>t._page==0).map(t=>t._app.name);global.sorted=l=>l.every((n,i)=>!i||l[i-1].localeCompare(n,undefined,{sensitivity:'base',ignorePunctuation:true})<=0)" >/dev/null
spot() { v "global.spot('$1',$2)" | tr -dc '0-9 '; }
pull() { xdotool mousemove $(spot "$1" $2) sleep .15 mousedown 1 sleep .08 mousemove $(spot "$1" $(( ($2+$3)/2 ))) sleep .08 mousemove $(spot "$1" $3); sleep .15; }
show; xdotool mousemove $(at "$D.gear") sleep .2 click 1; sleep .5; shot panel
# a slider: the menu follows while it moves, the setting is kept when let go
place() { v "(d=>[d.W,d.H,d.panel.x,d.panel.y,d.panel.width,d.panel.height].map(Math.round).join())($D)"; }; B=$(place)
pull "Icon size" 46 64; ok "the value follows the mouse" "$(v "global.opt('Icon size').accessible_name")" "Icon size: 64"; ok "the menu too, nothing is stored yet" "$(v "[$A.iconSize,$D.ic,$D.pin].join()")" "46,64,36"; ok "window and panel stay where they are" "$(place)" "$B"; shot moving
xdotool mouseup 1; sleep 1.3; ok "let go: icons and pinned apps are larger, the panel stays" "$(v "[$A.iconSize,$D.ic,$D.pin,!!$D.panel,$A.isOpen].join()")" "64,64,36,true,true"; shot larger
pull "Icon size" 64 30; xdotool key Escape; sleep .2; ok "Esc puts it back" "$(v "[$A.iconSize,global.opt('Icon size').accessible_name,$D.ic==64,!!$D.panel].join()")" "64,Icon size: 64,true,true"; xdotool mouseup 1; sleep .2
xdotool mousemove $(spot "Icon size" 28) sleep .2 click 1; sleep 1.3; ok "a click on the line goes there" "$(v "$A.iconSize")" 28
xdotool mousemove $(spot "Spacing" 50) sleep .1 mousedown 1 mousemove 5 300 sleep .1 mouseup 1; sleep 1.3; ok "pulled far past the end: stops there" "$(v "[$A.spacing,$A.isOpen].join()")" "0,true"; a=$(v "$D.topH+$D.gap+$D.rowMore")
pull "Spacing" 0 100; xdotool mouseup 1; sleep 1.3; ok "more spacing is more air" "$(v "$D.topH+$D.gap+$D.rowMore>$a&&$A.spacing==100")" true
pull "Text size" 100 120; xdotool mouseup 1; sleep 1.3; ok "text size" "$(v "[$A.textSize,$D.fs].join()")" "120,1.2"
xdotool mousemove $(spot "Spacing" 100) sleep .2 click 5 sleep .15 click 5 sleep .15 click 4; sleep 1; ok "the wheel moves it step by step" "$(v "[$A.spacing,global.opt('Spacing').accessible_name].join()")" "95,Spacing: 95%"; q "$A.change('spacing',100)"; sleep 1
pull "Text size" 120 145; ok "text: the panel doesn't grow under the mouse" "$(v "$D.fs+','+($D.P(1)>0&&Math.abs(global.opt('Text size')._slide.px(145)+global.opt('Text size').get_transformed_position()[0]-global.get_pointer()[0])<4)")" "1.45,true"; xdotool key Escape; xdotool mouseup 1; sleep 1.2; ok "called off: the old size" "$(v "[$A.textSize,$D.fs].join()")" "120,1.2"
xdotool key ctrl+0; sleep 1.2; ok "Ctrl 0 still works" "$(v "$A.textSize")" 100
q "$A.change('iconSize',46)"; sleep 1.2; xdotool mousemove $(spot "Icon size" 46) sleep .1 mousedown 1 sleep .1 mouseup 1; sleep .4; ok "a press without moving changes nothing" "$(v "[$A.iconSize,$D.drag==null].join()")" "46,true"
pull "Spacing" 100 40; q "$A.close()"; sleep 1.8; ok "closing in the middle lets go" "$(v "[$D.drag==null,$A.spacing,Main.modalCount].join()")" "true,100,0"; xdotool mouseup 1
# the same as the three old choices
ok "old and new agree" "$(v "(()=>{const a=$A,r=[];for(const [s,i] of [[0,34],[50,46],[100,60]]){a.spacing=s;a.iconSize=i;a.drop();a.make(a.monitor);r.push([a.deck.topH,a.deck.pad,a.deck.rowMore,a.deck.pin].join('/'))}a.refresh();return r.join()})()")" "$([ "$LOOK" = calm ] && echo 48/22/9/22,52/24/11/26,60/28/15/34 || echo 72/10/2/22,84/12/8/26,100/18/14/34)"; sleep 1.2
# every size fits, in the grid and as a list
fits="(d=>d.tiles.filter(t=>t._page==0).every(t=>{const i=t.get_child_at_index(0),k=t.get_parent();return t.x>=0&&t.x+t.width<=k.width+1&&t.y+t.height<=k.height+1&&i.x>=-1&&i.y>=-1&&(!t._l||(d.asList?i.x+i.width<=t._l.x+1:i.y+i.height<=t._l.y+1))}))($D)"
for z in "28 0" "40 35" "54 70" "72 100"; do set -- $z; for k in grid list; do set_ "$A.iconSize=$1;$A.spacing=$2;$A.shape='$k'" 1; show; ok "icons $1, spacing $2, $k: all in place" "$(v "$fits")" true; hide; done; done
# A to Z
set_ "$A.iconSize=46;$A.spacing=50;$A.shape='grid'"; n=$(v "global.names().length"); S=$(v "$D.tiles.length"); show; q "$D.openPanel()"; sleep .3
xdotool mousemove $(at "global.opt('Order: A to Z')") sleep .2 click 1; sleep 1.3; ok "chosen in the panel" "$(v "[$A.order,!!$D.panel].join()")" "az,true"; ok "the setting for category names goes away" "$(v "!!global.opt('Category names: Above')")" false; shot az-panel; xdotool key Escape; sleep .2; xdotool mousemove 5 5
check() { ok "$1: every app once, in order, no categories" "$(v "[global.names().length,new Set(global.names()).size==global.names().length,global.sorted(global.names()),$D.pages[0]._at.col.get_n_children(),$D.pages[0]._at.col.get_children()[0].get_children().filter(k=>k.text!=null).length].join()")" "$n,true,true,1,0"; ok "$1: in place" "$(v "$fits")" true; }
check grid; shot az-grid; xdotool type cal; sleep .5; ok "a search has its heading, and apps below it" "$(v "(d=>d.res._title.text=='Results'&&d.resTiles.every(t=>t.y>=d.res._title.y+d.res._title.height-4))($D)")" true; shot az-search; xdotool key Escape; sleep .3
xdotool key Tab; sleep .3; ok "System from A to Z too" "$(v "global.sorted($D.tiles.filter(t=>t._page==1).map(t=>t._app.name))&&$D.tiles.length==$S")" true; hide
set_ "$A.shape='list'"; show; check list; shot az-list; xdotool key Down Down Right; sleep .2; ok "arrow keys" "$(v "$D.tiles.indexOf($D.sel.tile)>0")" true; hide
set_ "$A.view='full'"; show; check "full screen, list"; hide; set_ "$A.shape='grid'"; show; check "full screen, grid"; shot az-full; hide
set_ "$A.view='window';$A.winW=0;$A.winH=0"; show; check "automatic window"; hide
q "$A.change('look','$([ "$LOOK" = calm ] && echo full || echo calm)')"; sleep 1.3; ok "the other look keeps its own order" "$(v "$A.order")" groups; q "$A.change('look','$LOOK')"; sleep 1.3; ok "and this one too" "$(v "$A.order")" az
set_ "$A.order='groups'"; show; ok "back to categories" "$(v "$D.pages[0]._at.col.get_n_children()>3&&global.names().length==$n")" true; hide
ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

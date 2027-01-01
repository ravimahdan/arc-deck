# Damaged or extreme settings, no pins, odd photos, a cache that can't be written, changes at bad moments
. "$R/tests/lib.sh"
F="imports.ui.appFavorites.getAppFavorites()"
healthy() { show; ok "$1" "$(v "(d=>[$A.isOpen,d.tiles.length>50,d.root.width>300&&d.root.height>300,d.root.x>=0&&d.root.y>=0&&d.root.x+d.root.width<=global.stage.width&&d.root.y+d.root.height<=global.stage.height])($D)")" "true,true,true,true"; hide; }
S0="$A.look='$(v $A.look)';$A.theme='dark';$A.accent='arc';$A.tint='off';$A.spacing='comfy';$A.iconSize='small';$A.iconStyle='desktop';$A.view='window';$A.winW=1142;$A.winH=900;$A.textSize=100;$A.live='off';$A.corners='round';$A.heads='auto';$A.animation='slide'"
set_ "$A.theme='nope';$A.accent='nope';$A.tint='nope';$A.spacing='nope';$A.iconSize='nope';$A.corners='nope';$A.heads='nope';$A.animation='nope'"; healthy "unknown words in the settings"
set_ "$S0;$A.textSize=null;$A.winW=null;$A.winH=null"; healthy "empty numbers in the settings"; ok "text keeps a readable size" "$(v "$D.fs")" 1
set_ "$S0;$A.textSize='abc';$A.winW='abc';$A.winH=-50"; healthy "words where numbers belong"
set_ "$S0;$A.winW=99999;$A.winH=99999"; healthy "far too large"; set_ "$S0;$A.winW=1;$A.winH=1"; healthy "far too small"
set_ "$S0;$A.textSize=145;$A.winW=880;$A.winH=560"; healthy "largest text in the smallest window"; show; shot largest
ok "largest text: every pinned row is whole" "$(v "$D.rows.filter(r=>r.visible).every(r=>r.y+r.height<=r.get_parent().height+1)")" true
near() { v "(d=>{const x=a=>a.get_transformed_position()[0],h=d.entry.get_hint_actor(),e=x(h)+h.get_preferred_width(-1)[1];return d.entry.width>=d.P(110*d.fs)&&[d.count,d.clock,d.tabs[0]].filter(a=>a&&a.visible).every(a=>x(a)>=Math.max(e,x(d.entry)+d.entry.width)-1)})($D)"; }
ok "largest text: the hint and what is typed touch nothing" "$(near)" true
xdotool type libre; sleep .4; shot largest-search; q "$D.openPanel(0)"; sleep .3; shot largest-panel; ok "settings fit in the window" "$(v "(p=>p.x>=0&&p.x+p.width<=$D.root.width&&p.y+p.height<=$D.root.height)($D.panel)")" true; xdotool key Escape Escape Escape; sleep .4; ok "Esc closes step by step" "$(v "[$A.isOpen,Main.modalCount]")" "false,0"
# no pinned apps
set_ "$S0"; q "global.favs=$F.getFavorites().map(a=>a.get_id());global.favs.forEach(i=>$F.removeFavorite(i))"; sleep 1.5; show; shot nopins
ok "no pins: Enter's app can be seen" "$(v "(d=>!d.sel||d.tiles.some(t=>t._state==2&&t._app===d.sel))($D)")" true; hide
q "[...$D.apps].slice(0,14).forEach(a=>$F.addFavorite(a.id))"; sleep 1.5; show; shot manypins; ok "14 pins: the list stays inside" "$(v "(d=>{const r=d.rows.filter(r=>r.visible).pop();return r.y+r.height<=d.left.height})($D)")" true; hide
q "$F.getFavorites().map(a=>a.get_id()).forEach(i=>$F.removeFavorite(i));global.favs.forEach(i=>$F.addFavorite(i))"; sleep 1
# photo
FACE=$HOME/.face; cp $FACE $W/face.bak 2>/dev/null
python3 -c "
from PIL import Image,ImageDraw
i=Image.new('RGB',(600,200),'red'); ImageDraw.Draw(i).ellipse((200,0,399,199),fill='white'); i.save('$FACE','PNG')"
set_ "$S0"; show; shot wide-photo; X=($(at "$D.photo")); ok "a wide photo keeps its shape" "$(python3 -c "
from PIL import Image
i=Image.open('$W/shots/wide-photo.png').convert('RGB'); w=$(v "$D.photo.width"); print(*[min(i.getpixel((${X[0]}+int(d*w*.36),${X[1]})))>200 for d in (-1,0,1)])")" "True True True"; hide; echo not-an-image > $FACE; set_ "$S0"; healthy "photo file is damaged"; rm $FACE; set_ "$S0"; healthy "no photo"; show; shot no-photo; xdotool mousemove $(at "$D.photo.get_parent()"); sleep .4; hide; xdotool mousemove 5 5; cp $W/face.bak $FACE 2>/dev/null
# matching tiles need a cache
chmod -R u+w $HOME/.cache 2>/dev/null; rm -rf $HOME/.cache/arc-deck; mkdir -p $HOME/.cache; touch $HOME/.cache/arc-deck; set_ "$S0;$A.iconStyle='tiles'"; healthy "tiles without a usable cache folder"; rm -f $HOME/.cache/arc-deck
# bad moments
set_ "$S0"; for i in 1 2 3 4 5 6; do q "$A.open();$A.change('accent',['fern','iris'][$i%2])"; sleep .0$i; q "$A.close()"; done; sleep 1.5; ok "settings changed while opening and closing" "$(v "[$A.isOpen,Main.modalCount]")" "false,0"
show; xdotool type fire; sleep .3; q "$A.groups=null;$A.drop()"; sleep 1; ok "apps change during a search: it stays" "$(v "[$A.isOpen,$D.query,$D.list[0].name]")" "true,fire,Firefox Web Browser"; hide
show; q "$D.openMenu($D.tiles[3]._app,[600,600])"; q "$A.change('theme','light')"; sleep 1; ok "redraw with the right-click menu open" "$(v "[$A.isOpen,!!$D.menu]")" "true,false"; hide
show; gsettings set org.cinnamon.desktop.interface enable-animations false; sleep .3; hide; show; ok "works with animations off" "$(v "[$A.isOpen,$D.root.opacity]")" "true,255"; hide; gsettings set org.cinnamon.desktop.interface enable-animations true
# removing it while open must not leave the keyboard grabbed
show; gsettings set org.cinnamon enabled-applets "[]"; sleep 1.5; ok "removed from the panel while open" "$(v "[Main.modalCount,Main.uiGroup.get_children().filter(c=>c.get_children&&c.get_children().some(k=>k.accessible_name=='Arc Deck menu')).length]")" "0,0"

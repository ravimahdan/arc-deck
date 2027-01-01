# What the review rules of the Cinnamon applets repository ask for
. "$R/tests/lib.sh"
q "global.ran=[];imports.misc.util.spawn=a=>global.ran.push(a)"
FD() { echo "(()=>{let f=null;const w=a=>{if(!f&&a.accessible_name=='$1'&&a._run)f=a;a.get_children().forEach(w)};w($D.root);return f})()"; }
PH="$D.photo instanceof imports.gi.St.DrawingArea"
show; q "$(FD "Account details")._run()"; sleep .4; ok "programs get a list of arguments" "$(v "[global.ran.length,global.ran[0].join('|')]")" "1,cinnamon-settings|user"
show; ok "photo shown" "$(v "$PH")" true; shot photo; hide
q "global.pic='/nowhere/face.png';$A.loadPhoto()"; sleep 2.2; show; ok "a photo that is gone gives the symbol" "$(v "$PH")" false; shot nophoto; hide
q "global.pic='$HOME/.face';$A.loadPhoto()"; sleep .8; show; ok "and comes back" "$(v "$PH")" true; hide
show; xdotool type vlc; sleep .5; ok "count, one" "$(v "$D.count.text")" "1 app"; xdotool key Escape; sleep .2; xdotool type libre; sleep .5; ok "count, several" "$(v "$D.count.text.endsWith(' apps')")" true; xdotool key Escape; sleep .2; xdotool type garden; sleep .5; ok "count with a folder" "$(v "$D.count.text.endsWith(', 1 place')")" true; hide
f=$W/share/applications/vlc.desktop; q "$A.toDesktop('$f')"; sleep .8; ok "add to desktop: same file, can be started" "$(cmp $f $HOME/Desktop/vlc.desktop && stat -c %a $HOME/Desktop/vlc.desktop)" 755
echo mine > $HOME/Desktop/vlc.desktop; q "$A.toDesktop('$f')"; sleep .8; ok "a file already there is kept" "$(cat $HOME/Desktop/vlc.desktop)" mine
ok "nothing written to its own folder" "$(diff -rq "$R/arc-deck@ravimahdan" $HOME/.local/share/cinnamon/applets/arc-deck@ravimahdan)" ""; ok "nor to the cache folder" "$(ls -d $HOME/.cache/arc-deck* 2>/dev/null)" ""
# the Windows key next to Mint's own menu
M="imports.ui.appletManager.getRunningInstancesForUuid('menu@cinnamon.org')[0]"
xdotool key super; sleep .7; ok "alone: the key opens Arc Deck" "$(v "$A.isOpen")" true; xdotool key super; sleep .6
gsettings set org.cinnamon enabled-applets "['panel1:center:0:arc-deck@ravimahdan:1','panel1:left:0:menu@cinnamon.org:5']"; sleep 4
xdotool key super; sleep .8; ok "next to the Mint menu: that one keeps its key" "$(v "[$A.isOpen,$M.menu.isOpen]")" "false,true"; xdotool key super; sleep .6
q "$A.open()"; sleep .5; ok "a click still opens Arc Deck" "$(v "$A.isOpen")" true; hide
gsettings set org.cinnamon enabled-applets "['panel1:center:0:arc-deck@ravimahdan:1']"; sleep 3
xdotool key super; sleep .8; ok "Mint menu removed: the key is Arc Deck's" "$(v "$A.isOpen")" true; xdotool key super; sleep .6
q "global.a=$A"; gsettings set org.cinnamon enabled-applets "[]"; sleep 1.5; ok "removed from the panel: nothing left behind" "$(v "[global.a.gone,global.a.claim,global.a.soon,global.a.redo,global.a.deck,global.a.shade,global.a.photoWatch]")" "true,0,0,0,,,"
# the system can run out of watched files: the menu must load all the same
q "const P=imports.gi.Gio.File.new_for_path('/').constructor.prototype;global.mf=P.monitor_file;P.monitor_file=()=>{throw new Error('no more')}"; gsettings set org.cinnamon enabled-applets "['panel1:center:0:arc-deck@ravimahdan:7']"; sleep 4.5
ok "no file can be watched: still loads, with a photo path or not" "$(v "[!!$A,!!$A.deck,$A.deck&&$A.deck.tiles.length>100]")" "true,true,true"

ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }
mkdir -p $HOME/.local/share/applications; printf '[Desktop Entry]\nType=Application\nName=Zzdeck Probe\nExec=touch %s/launched\nCategories=Utility;\n' $W > $HOME/.local/share/applications/zzprobe.desktop
# the hidden Cinnamon sometimes misses a new file, so write it again until it is noticed
for i in 1 2 3 4 5 6; do sleep 1.5; v "!!imports.gi.Cinnamon.AppSystem.get_default().lookup_app('zzprobe.desktop')" | grep -q true && break; f=$HOME/.local/share/applications/zzprobe.desktop; cp $f $W/p; rm $f; sleep .3; cp $W/p $f; done; sleep 2; xdotool mousemove 5 5
D="$A.deck"
xdotool key super; sleep 1.5; ok "Super opens it" "$(v $A.isOpen)" true
xdotool key super; sleep .6; ok "Super closes it" "$(v $A.isOpen)" false
at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)"; }
B=$(at $A.actor)
xdotool mousemove $B click 1; sleep .8; ok "panel button opens it" "$(v $A.isOpen)" true
xdotool mousemove 5 5 click 1; sleep .5; ok "click outside closes it" "$(v $A.isOpen)" false; ok "nothing keeps the keyboard" "$(v Main.modalCount)" 0
xdotool key super; sleep .8; xdotool type zzdeck; sleep .5; ok "new app found by search" "$(v "$D.list.map(a=>a.name).join()")" "Zzdeck Probe"
xdotool key Return; sleep 1.5; ok "Enter starts it" "$(ls $W | grep -c launched)" 1; ok "and closes the menu" "$(v $A.isOpen)" false; rm -f $W/launched
xdotool key super; sleep .8; ok "search is empty next time" "$(v "$D.query+'|'+$D.list.length")" "|7"
xdotool key Right; sleep .3; ok "arrow key moves" "$(v "$D.sel.name!='Firefox Web Browser'")" true
xdotool key Down Down; sleep .3; ok "down moves a row" "$(v "$D.sel.tile._y>$D.tiles.find(t=>t._app.id=='firefox.desktop')._y")" true
Z="$D.tiles.find(t=>t._app.name=='Zzdeck Probe')"
xdotool mousemove $(at "$Z"); sleep .4; ok "hover shows it on the dial" "$(v "$D.sel.name")" "Zzdeck Probe"
xdotool click 3; sleep .5; ok "right-click menu" "$(v "$D.menu.get_n_children()>3")" true; shot menu
xdotool mousemove $(at "$D.menu.get_child_at_index(0)") click 1; sleep .5; ok "pin" "$(v "$D.list.map(a=>a.name).pop()")" "Zzdeck Probe"; ok "pinned in Cinnamon too" "$(gsettings get org.cinnamon favorite-apps | grep -c zzprobe)" 1
xdotool key alt+8; sleep 1.5; ok "Alt+8 starts the 8th pin" "$(ls $W | grep -c launched)" 1; rm -f $W/launched
xdotool key super; sleep .8; xdotool mousemove $(at "$Z") click 1; sleep 1.5; ok "click starts it" "$(ls $W | grep -c launched)" 1
xdotool key super; sleep .8; xdotool key ctrl+plus; sleep .8; ok "Ctrl + makes text larger" "$(v $A.textSize)" 115; xdotool key ctrl+0; sleep .6; ok "Ctrl 0 resets" "$(v $A.textSize)" 100
xdotool mousemove $(at "$D.gear") sleep .05 click 1; sleep .4; ok "settings open" "$(v "!!$D.panel")" true; shot panel
xdotool mousemove 5 5; for k in $(v "Object.keys({arc:1,ember:1,fern:1,cobalt:1,iris:1,rose:1}).join(' ')"); do js "$A.change('accent','$k')" >/dev/null; sleep .4; done; ok "settings stay open while changing" "$(v "!!$D.panel+$A.accent")" truerose
js "$A.change('accent','arc');$A.change('namesWindow',false)" >/dev/null; sleep .8; xdotool key Escape; sleep .3; shot nonames; ok "names off in window only" "$(v "$A.namesWindow+' '+$A.namesFull")" "false true"
js "$A.change('namesWindow',true);$A.change('corners','square');$A.change('theme','paper')" >/dev/null; sleep .8; xdotool type downl; sleep .4; ok "folders found too" "$(v "$D.placeHits.length")" 1; shot paper
js "global.stage.get_key_focus()===$D.entry.clutter_text" | grep -q true && echo "pass  typing still goes to search"
js "$A.close()" >/dev/null; sleep .3; ok "closed cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"
js "let u=$A; imports.ui.appletManager; global.settings.set_strv('enabled-applets',[])" >/dev/null; sleep 1.5; ok "removing it leaves nothing" "$(v "imports.ui.appletManager.getRunningInstancesForUuid('arc-deck@ravimahdan').length+' '+Main.uiGroup.get_children().filter(c=>c.accessible_name=='Arc Deck menu').length")" "0 0"

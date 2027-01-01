# Calm and Detailed each have their own settings
. "$R/tests/lib.sh"
[ "$LOOK" = calm ] && O=full || O=calm
js "global.all=()=>{const a=$A;return a.own.map(k=>k+'='+a.settings.getValue(k)).join()};global.shared=()=>{const a=$A;return [a.menuIcon,a.menuIconSize,a.menuLabel,a.overlayKey].join()}">/dev/null
to() { q "$A.change('look','$1')"; sleep 1.2; }
ok "every setting under View and Look belongs to a look" "$(v "(()=>{const s=$A.settings.settingsData,o=$A.own,not=['look','icon-size','spacing','looks','overlay-key','menu-icon','menu-icon-size','menu-label'];return Object.keys(s).filter(k=>s[k].type&&s[k].type!='header'&&k!='__md5__'&&!o.includes(k)&&!not.includes(k)).join()})()")" ""
q "$A.menuLabel='Apps'"; sh0=$(v "global.shared()")
to $O; fresh=$(v "global.all()"); to $LOOK
q "const a=$A;a.theme='light';a.accent='rose';a.iconSize=60;a.textSize=115;a.spacing=0;a.winW=1000;a.winH=700;a.shape='list';a.animation='zoom';a.corners='square';a.allFolders=true;a.refresh()"; sleep 1.2; mine=$(v "global.all()")
to $O; ok "the other look isn't changed" "$(v "global.all()")" "$fresh"; ok "and is drawn with its own" "$(v "[$D.calm,$D.pin,$D.asList].join()")" "$([ $O = calm ] && echo true || echo false),$(v "({34:22,60:34})[$A.iconSize]||26"),false"
q "const a=$A;a.theme='paper';a.accent='fern';a.view='full';a.iconSize=34;a.refresh()"; sleep 1.2; his=$(v "global.all()"); ok "these are really different" "$([ "$his" != "$mine" ] && [ "$his" != "$fresh" ] && echo yes)" yes
to $LOOK; ok "back: everything as it was" "$(v "global.all()")" "$mine"; to $O; ok "and there again" "$(v "global.all()")" "$his"; ok "panel button and shortcut are shared" "$(v "global.shared()")" "$sh0"; to $LOOK
# with the mouse, in the menu's own settings
show; q "$D.openPanel(1)"; sleep .4; n=$([ $O = calm ] && echo Calm || echo Detailed)
xdotool mousemove $(at "(()=>{let f;const w=a=>{if((a.accessible_name||'')=='Style: $n')f=a;a.get_children().forEach(w)};w($D.panel);return f})()") sleep .2 click 1; sleep 1.5; shot other
ok "a click on Style changes the look and its settings, the menu stays open" "$(v "[$A.look,$A.isOpen,!!$D.panel,global.all()==='$his'].join()")" "$O,true,true,true"; xdotool mousemove 5 5; hide; to $LOOK
# the way Cinnamon's settings window does it: the file changes
F=$(ls $HOME/.config/cinnamon/spices/arc-deck@ravimahdan/*.json); ed() { python3 - "$F" "$1" <<'P'
import json,sys
f=sys.argv[1]; d=json.load(open(f))
for k,v in json.loads(sys.argv[2]).items(): d[k]['value']=v
json.dump(d,open(f,'w'),indent=4)
P
q "$A.settings.remoteUpdate('look',JSON.stringify('$2'))"; sleep 1.5; }
ed "{\"look\":\"$O\"}" $O; ok "from Cinnamon's settings window too" "$(v "[$A.look,global.all()==='$his'].join()")" "$O,true"
ok "and the file says the same" "$(python3 -c "import json;d=json.load(open('$F'));print(d['theme']['value'],d['looks']['value']['now'],d['looks']['value']['$LOOK']['theme'])")" "paper $O light"
ed "{\"look\":\"$LOOK\"}" $LOOK; ok "and back" "$(v "[$A.look,global.all()==='$mine'].join()")" "$LOOK,true"
# fast, back and forth
for i in 1 2 3 4 5 6 7 8; do q "$A.change('look','$O')"; q "$A.change('look','$LOOK')"; done; sleep 1.5; ok "fast changes mix nothing up" "$(v "global.all()")" "$mine"
# after a new start of the menu
q "imports.ui.extension.reloadExtension('arc-deck@ravimahdan',imports.ui.extension.Type.APPLET)"; sleep 4; ok "kept after a restart" "$(v "global.all()")" "$mine"; to $O; ok "the other one too" "$(v "global.all()")" "$his"; to $LOOK
# coming from a version where both shared one set
q "$A.settings.setValue('looks',{});$A.swapLook()"; ok "after an update nothing changes" "$(v "global.all()")" "$mine"; to $O; ok "and the other look starts with the same" "$(v "global.all()")" "$mine"
q "$A.theme='dark';$A.refresh()"; sleep 1; to $LOOK; ok "from then on they are apart" "$(v "$A.theme")" light
ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

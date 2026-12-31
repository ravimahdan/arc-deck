# Moving from version 1.0, which was called arc-deck@local, keeps the settings and the place in the panel.
# usage: TMP_ROOT=dir desk.sh 1920x1080 tests/29-rename.sh panel1:center:0:arc-deck@local:1
# before
a=$HOME/.local/share/cinnamon/applets; [ ! -d $a/arc-deck@ravimahdan ] || mv $a/arc-deck@ravimahdan $a/arc-deck@local; sed -i s/arc-deck@ravimahdan/arc-deck@local/ $a/arc-deck@local/{applet.js,metadata.json}
# start
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; get() { echo "imports.ui.appletManager.getRunningInstancesForUuid('$1')"; }
C1=$HOME/.config/cinnamon/spices; O=$(get arc-deck@local)[0]; N=$(get arc-deck@ravimahdan)[0]
ok "1.0 is running" "$(v "$(get arc-deck@local).length")" 1
js "$O.change('accent','rose'); $O.change('theme','paper'); $O.change('shape','list')" >/dev/null; sleep 1.5
vals() { python3 -c "import json,sys; print({k:v['value'] for k,v in json.load(open(sys.argv[1])).items() if isinstance(v,dict) and 'value' in v})" "$1"; }
was=$(vals $C1/arc-deck@local/arc-deck@local.json); case $was in *rose*paper*|*paper*rose*) echo "pass  1.0 saved the changed settings";; *) echo "FAIL  1.0 saved the changed settings: $was";; esac
"$R/switch.sh" update; sleep 2.5
ok "old gone, new running" "$(v "$(get arc-deck@local).length+' '+$(get arc-deck@ravimahdan).length")" "0 1"
ok "same place in the panel" "$(gsettings get org.cinnamon enabled-applets | grep -c "'panel1:center:0:arc-deck@ravimahdan:")" 1
ok "every setting kept in the file" "$(vals $C1/arc-deck@ravimahdan/arc-deck@ravimahdan.json)" "$was"
ok "and used by the menu" "$(v "$N.accent+' '+$N.theme")" "rose paper"
ok "old files removed" "$(ls -d $HOME/.local/share/cinnamon/applets/arc-deck@local 2>/dev/null)" ""
xdotool key super; sleep 1.5; ok "Windows key opens it" "$(v $N.isOpen)" true; shot moved; xdotool key super; sleep .5; ok "and closes it" "$(v $N.isOpen)" false
js "$N.change('accent','iris')" >/dev/null; sleep 1.5; "$R/switch.sh" update; sleep 2; ok "a second update keeps newer settings" "$(v $N.accent)" iris

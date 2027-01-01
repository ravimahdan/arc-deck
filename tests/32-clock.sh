# The clock in the Detailed style is Cinnamon's own, and only runs while the menu is open
. "$R/tests/lib.sh"
H="$A._wall&&imports.gi.GObject.signal_handler_is_connected($A._wall,global.beat)"
if [ "$LOOK" = calm ]; then
  show; ok "Calm has no clock and starts none" "$(v "[!!$D.beat,!!$A._wall]")" "false,false"; hide
else
  now() { LC_ALL=C date "+$1" | tr -d ' '; }; I=org.cinnamon.desktop.interface; gsettings set $I clock-show-seconds true
  [ $(now %-S) -gt 45 ] && sleep 16      # not across a minute
  gsettings set $I clock-use-24h false; sleep .3; show; ok "12 hours" "$(v "$D.clock.text")" "$(now %l:%M)"
  q "global.beat=$D.beat;$A.change('accent','rose')"; sleep 1.5; ok "a rebuild leaves one listener" "$(v "[!!$D.beat,$H]")" "true,false"; hide
  gsettings set $I clock-use-24h true; sleep .3; show; ok "24 hours" "$(v "$D.clock.text")" "$(now %H:%M)"
  ok "the right date" "$(v "$D.date.text.match(/[0-9]+/)[0]")" "$(now %-d)"
  q "global.beat=$D.beat"; ok "runs while the menu is open" "$(v "!!$D.beat&&$H")" true
  m=$(now %M); q "$D.clock.text='old';$D.date.text='old'"; sleep 2.5
  [ "$m" = "$(now %M)" ] && ok "silent between minutes, also with seconds in the panel" "$(v "$D.clock.text")" old
  m=$(now %M); q "$D.clock.text='old';$D.date.text='old'"; while [ "$m" = "$(now %M)" ]; do sleep .3; done; sleep .7
  ok "a new minute shows by itself" "$(v "$D.clock.text")" "$(now %H:%M)"; ok "and the date with it" "$(v "$D.date.text!='old'")" true
  shot open; hide; ok "stops when the menu closes" "$(v "[$D.beat,$H]")" "0,false"
  q "imports.ui.extension.reloadExtension('arc-deck@ravimahdan',imports.ui.extension.Type.APPLET)"; sleep 4
  show; ok "works after a reload" "$(v "$D.clock.text")" "$(now %H:%M)"; hide
fi

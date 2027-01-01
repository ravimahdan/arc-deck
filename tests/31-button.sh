# The panel button: its own icon on a new install, and a chosen one stays
. "$R/tests/lib.sh"
I="$A._applet_icon"
ok "a new install shows the Arc Deck icon" "$(v "[$I.icon_name,$I.mapped]")" "arc-deck,true"
ok "Cinnamon finds it in the applet's folder" "$(v "(i=>!!i&&i.get_filename().endsWith('arc-deck@ravimahdan/icons/arc-deck.svg'))(imports.gi.Gtk.IconTheme.get_default().lookup_icon('arc-deck',32,0))")" true
shot dark; gsettings set org.cinnamon.theme name Mint-Y-Aqua; sleep 1.5; shot light; gsettings set org.cinnamon.theme name Mint-Y-Dark-Aqua
q "$A.menuIcon='linuxmint-logo-ring-symbolic';$A.button()"; sleep .6
CF=$HOME/.config/cinnamon/spices/arc-deck@ravimahdan; sed -i 's/"__md5__": "[^"]*"/"__md5__": "older"/' $CF/*.json; q "imports.ui.extension.reloadExtension('arc-deck@ravimahdan',imports.ui.extension.Type.APPLET)"; sleep 4.5
ok "an update keeps the icon someone had" "$(v "[$A.menuIcon,$I.icon_name]")" "linuxmint-logo-ring-symbolic,linuxmint-logo-ring-symbolic"
q "$A.menuIcon='';$A.button()"; sleep .4; ok "none chosen: the Arc Deck icon" "$(v "$I.icon_name")" arc-deck

# Older Cinnamon versions have no xsi symbols: each one needs a stand-in that exists. And nothing personal is needed.
. "$R/tests/lib.sh"
q "global.th=imports.gi.Gtk.IconTheme.get_default();global.names=()=>{const n=[],w=a=>{if(a.icon_name&&a.icon_type==imports.gi.St.IconType.SYMBOLIC)n.push(a.icon_name);a.get_children().forEach(w)};w($D.root);return [...new Set(n)]}"
ok "the symbols of this version are used" "$(v "global.names().some(n=>n.startsWith('xsi-'))")" true
q "global.real=global.th.has_icon;global.th.has_icon=function(n){return !n.startsWith('xsi-')&&global.real.call(this,n)}"; set_ "$A.theme='dark'"; show; q "$D.openMenu($D.tiles[3]._app,[700,500])"; sleep .3
ok "without them no xsi name is left" "$(v "global.names().filter(n=>/^xsi/.test(n)).length+' '+(global.names().length>6)")" "0 true"; ok "and every stand-in exists" "$(v "global.names().filter(n=>!global.real.call(global.th,n+'-symbolic')).join()")" ""; shot old; hide; q "delete global.th.has_icon"
rm -f $HOME/.face $HOME/.config/gtk-3.0/bookmarks; q "imports.ui.appFavorites.getAppFavorites().getFavorites().map(a=>a.get_id()).forEach(i=>imports.ui.appFavorites.getAppFavorites().removeFavorite(i))"; set_ "$A.theme='dark'" 1.6; show; shot new-user; ok "a new user without photo, pins or bookmarks" "$(v "[$A.isOpen,$D.tiles.length>100]")" "true,true"; hide
ok "no word of a personal setup in the applet" "$(grep -rilE "arclight|porthole|/home/" "$R/arc-deck@ravimahdan" --include=*.js --include=*.json --include=*.svg | wc -l)" 0

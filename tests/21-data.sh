# Odd apps and odd searches
# before
AD=$HOME/.local/share/applications; mkdir -p $AD
app() { printf '[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nExec=true\nIcon=%s\nCategories=Utility;\n' "$2" "$3" "$4" > $AD/zz$1.desktop; }
app 1 '<b>Bold</b> & "Quotes" <i>' 'a <u>comment</u> & more' missing-icon-name; app 2 'Trade™ Marker Zed' '' /no/such/file.png; app 3 '日本語 エディタ' '' ''; app 4 'Éditeur Ünïcode' '' gimp; app 5 '🎨 Palette ﬁne' '' gimp
app 6 "$(printf 'Averyveryverylongname%.0s' 1 2 3 4 5 6 7 8 9 10)" '' gimp; app 7 'مرحبا تطبيق' '' gimp; printf 'garbage \x00\xff' > $AD/zz8.desktop; app 9 'Same Name' '' gimp; app 10 'Same Name' '' gimp; sed -i s/Exec=true/Exec=false/ $AD/zz10.desktop; app 11 '$(touch /tmp/arc-deck-injected) `id`' '' gimp
# start
. "$R/tests/lib.sh"
sleep 1; show
ok "all ten odd apps are there" "$(v "$D.apps.filter(a=>/^zz[0-9]+.desktop/.test(a.id)).length")" 10
find_() { q "$D.entry.set_text('')"; q "$D.entry.set_text($1)"; sleep .25; v "$D.sel?$D.sel.id:'none'"; }
# the matching letters of the first result, as it looks when it isn't the chosen one
bold() { v "(d=>{const t=d.resTiles[0],n=t._state;t._state=1;d.letters(t);const m=/<span[^>]*>(.*)<.span>/.exec(t._mk);t._state=n;d.letters(t);return m?m[1]:'-'})($D)"; }
ok "name with markup" "$(find_ "'<b>bold'")" zz1.desktop; ok "its text is shown as written" "$(v "$D.resTiles[0]._l.clutter_text.text.replace('\u200b','').startsWith('<b>Bold</b> &')")" true; shot markup
ok "after a trademark sign" "$(find_ "'marker zed'")" zz2.desktop; ok "the right letters are bold" "$(bold)" "Marker Zed"
ok "Japanese" "$(find_ "'エディタ'")" zz3.desktop; ok "without accents" "$(find_ "'editeur uni'")" zz4.desktop; ok "accents: right letters bold" "$(bold)" "Éditeur Ünï"
ok "after a picture sign" "$(find_ "'palette'")" zz5.desktop; ok "right letters bold there" "$(bold)" Palette; ok "very long name" "$(find_ "'averyvery'")" zz6.desktop; shot long; ok "Arabic" "$(find_ "'مرحبا'")" zz7.desktop
ok "two apps with one name both listed" "$(find_ "'same name'" >/dev/null; v "$D.list.filter(a=>a.name.startsWith('Same Name')).length")" 2; find_ "'\$(touch'" >/dev/null; ok "a name is never run as a command" "$(ls /tmp/arc-deck-injected 2>/dev/null)" ""
for s in "'   '" "'*'" "'[(\\\\\\\\'" "'%s&lt;'" "'\\\\n'"; do find_ "$s" >/dev/null; done; ok "special characters don't break it" "$(v "$A.isOpen")" true
q "global.t0=GLib.get_monotonic_time();$D.entry.set_text('x'.repeat(5000));global.t1=(GLib.get_monotonic_time()-global.t0)/1000"; ms=$(v "Math.round(global.t1)"); echo "      5000 letters pasted: $ms ms"; ok "pasting 5000 letters takes under 300 ms" "$([ $ms -lt 300 ] && echo yes)" yes
q "$D.entry.set_text('')"; sleep .2; ok "back to all apps" "$(v "[$D.pages[0].visible,$D.res===null,$D.pages[0]._at.col.get_children().every(c=>c.visible||c===$D.pages[0]._at.card)]")" true,true,true; sleep .1
# an app whose icon doesn't exist gets the general one, in both icon settings; the real apps keep theirs
icon() { v "(d=>{const i=d.apps.find(a=>a.id=='$1').tile.get_child_at_index(0);return i.icon_name||(i.gicon&&i.gicon.to_string())})($D)"; }
for st in desktop tiles; do set_ "$A.iconStyle='$st'"; for n in 1 2 3; do ok "$st: missing icon $n" "$(icon zz$n.desktop | grep -o application-x-executable)" application-x-executable; done; ok "$st: an existing icon is kept" "$(icon zz4.desktop)" gimp; done; shot icons; hide

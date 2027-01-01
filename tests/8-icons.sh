# Every app on the same tile, whatever icon theme the desktop uses; the look with everyday settings
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
printf '[Desktop Entry]\nType=Application\nName=Aaa New App\nExec=true\nIcon=gimp\nCategories=Office;\n' > "$HOME/.local/share/applications/aaa-new.desktop"
gsettings set org.cinnamon.desktop.interface icon-theme Mint-Y-Teal; sleep 2.5
js "$A.accent='fern';$A.iconSize='small';$A.open()">/dev/null; sleep 1.5; shot everyday
B="t=>{const w=a=>[a].concat(...a.get_children().map(w)); return w(t).some(i=>i.style&&i.style.includes('background-gradient'))}"
echo "apps drawn: $(v "$D.tiles.length")"; ok "all on a tile" "$(v "$D.tiles.filter($B).length==$D.tiles.length")" true
ok "app without its own picture is there, on a tile" "$(v "(t=>!!t&&($B)(t))($D.tiles.find(t=>t._app.name=='Aaa New App'))")" true
js "$A.change('theme','light')">/dev/null; sleep 1; shot light; ok "all on a light tile" "$(v "$D.tiles.filter($B).length==$D.tiles.length")" true; js "$A.change('theme','dark')">/dev/null; sleep .8
F() { echo "(()=>{let f=null;const w=a=>{if(a.accessible_name=='$1')f=a;a.get_children().forEach(w)};w($D.root);return f})()"; }
for n in "Lock Screen" "Log Out" "Shut Down"; do xdotool mousemove $(at "$(F "$n")"); sleep 1; shot "end-${n// /}"; ok "$n: ring shows" "$(v "$(F "$n").get_children().some(a=>a.opacity==255&&a.rotation_angle_z==0)")" true; done
xdotool mousemove 900 500; sleep .8; ok "rings gone afterwards" "$(v "['Lock Screen','Log Out','Shut Down'].every(n=>{let f=null;const w=a=>{if(a.accessible_name==n)f=a;a.get_children().forEach(w)};w($D.root);return f.get_children().some(a=>a.opacity==0)})")" true

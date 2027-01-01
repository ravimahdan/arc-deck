# The folder bar: as many as fit, and the others in the list of its last button
# before
for i in $(seq 1 9); do mkdir -p "$HOME/Extra/Project $i"; echo "file://$HOME/Extra/Project%20$i" >> $HOME/.config/gtk-3.0/bookmarks; done
mkdir -p "$HOME/Extra/A folder with a very long name that goes on and on"; echo "file://$HOME/Extra/A%20folder%20with%20a%20very%20long%20name%20that%20goes%20on%20and%20on" >> $HOME/.config/gtk-3.0/bookmarks
# start
. "$R/tests/lib.sh"
xdotool mousemove 5 5; names="a=>a.map(b=>b._name).join()"; seen="$D.places.filter(b=>b.visible).length"; all=$(v "$D.places.length")
q "global.sum=()=>{const d=$D,m=d.menu?d.menu.get_children().filter(k=>k._run).length:0;return d.places.filter(b=>b.visible).length+'+'+m};global.inside=()=>{const d=$D,r=d.root.get_transformed_position(),ok=b=>{const p=b.get_transformed_position();return p[0]>=r[0]&&p[1]>=r[1]&&p[0]+b.width<=r[0]+d.root.width&&p[1]+b.height<=r[1]+d.root.height};return [...d.places.filter(b=>b.visible),...(d.moreBtn.visible?[d.moreBtn]:[]),...(d.menu?d.menu.get_children():[])].every(ok)}"
q "global.apart=()=>{const d=$D,l=[...d.rows.filter(r=>r.visible),...d.places.filter(b=>b.visible),...(d.moreBtn.visible?[d.moreBtn]:[])].map(b=>{const p=b.get_transformed_position();return [p[0],p[1],p[0]+b.width,p[1]+b.height]});return l.every((a,i)=>l.every((b,j)=>i>=j||a[2]<=b[0]+1||b[2]<=a[0]+1||a[3]<=b[1]+1||b[3]<=a[1]+1))}"
more() { xdotool mousemove $(at "$D.moreBtn") sleep .1 click 1; sleep .4; }
check() { # name: everything is reachable, nothing overlaps or sticks out
  show; a=$(v "$seen"); if [ "$(v "$D.moreBtn.visible")" = true ]; then more; s=$(v "global.sum()"); else s="$a+0"; fi; shot "$1"; echo "      $1: $s of $all"
  ok "$1: every folder can be reached" $(( ${s%+*} + ${s#*+} )) $all; ok "$1: all in its place" "$(v "[global.inside(),global.apart()]")" "true,true"; xdotool key Escape; sleep .2; hide; }
check normal; set_ "$A.winH=560;$A.winW=880"; check smallest; set_ "$A.textSize=145"; check "smallest-large-text"; set_ "$A.textSize=100;$A.winW=0;$A.winH=0"; check auto
set_ "$A.view='full'"; check full-screen; set_ "$A.view='window';$A.winW=1142;$A.winH=1211;$A.spacing='compact'"; check compact; set_ "$A.winH=700;$A.spacing='comfy'"
show; n=$(v "$D.others.length"); ok "More says how many" "$(v "$D.moreBtn._l.text")" "$n more"; more; w=$(v "$D.others[1]._name"); ok "its list opens right above it" "$(v "(d=>{const p=d.menu.get_transformed_position(),b=d.moreBtn.get_transformed_position();return Math.abs(p[1]+d.menu.height-b[1])<12&&Math.abs(p[0]-b[0])<12||p[0]+d.menu.width>d.root.width})($D)")" true; ok "its list names them" "$(v "$D.menu.get_children().filter(k=>k._run)[1].accessible_name")" "$w"
q "$D.others[1]._place.launch=()=>{global.went='$w'}"; xdotool mousemove $(at "$D.menu.get_children().filter(k=>k._run)[1]") sleep .1 click 1; sleep .5; ok "a click there opens the folder and closes the menu" "$(v "[global.went,$A.isOpen]")" "$w,false"
show; more; more; ok "a second click on More closes the list" "$(v "!!$D.menu")" false; xdotool mousemove 5 5
h=$(v "$D.others[$D.others.length-2]._n"); xdotool type --delay 30 "$h"; sleep .5; ok "a hidden folder comes into sight when found" "$(v "[$D.placeHits.length,$D.placeHits[0].visible,$D.placeHits[0]._n==='$h']")" "1,true,true"; shot found
q "global.went='';$D.placeHits[0]._place.launch=()=>{global.went='$h'}"
xdotool key Return; sleep .5; ok "Enter opens it" "$(v "[global.went,$A.isOpen]")" "$h,false"
show; before=$(v "($names)($D.places.filter(b=>b.visible))"); xdotool type libre; sleep .4; ok "other searches leave the order alone" "$(v "($names)($D.places.filter(b=>b.visible))")" "$before"; xdotool key Escape; sleep .2; hide
ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

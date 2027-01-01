# Icon size changes the pinned apps as well as the app list
. "$R/tests/lib.sh"
xdotool mousemove 5 5; set_ "$A.winW=1142;$A.winH=1211;$A.spacing='comfy'"
size() { v "Math.round($D.U($D.rows[0]._ic.get_children()[0].width))+' '+Math.round($D.U($D.rows[0]._ic.width))"; }
tidy() { v "(d=>{const l=d.rows.filter(r=>r.visible),q=d.left.get_transformed_position(),y=b=>b.get_transformed_position()[1],x=b=>b.get_transformed_position()[0];return [l.length==Math.min(d.rows.length,d.list.length),l.every((r,i)=>!i||y(r)>=y(l[i-1])+l[i-1].height-1.5),l.every(r=>y(r)+r.height<=q[1]+d.left.height+1),l.every(r=>x(r._ic)+r._ic.width<x(r._t)&&y(r._ic)>=y(r)-1&&y(r._ic)+r._ic.height<=y(r)+r.height+1),l.every(r=>Math.abs(y(r._ic)+r._ic.height/2-y(r)-r.height/2)<1.5)].join()})($D)"; }
for s in small:22 medium:26 large:34; do n=${s%:*}; w=${s#*:}; set_ "$A.iconSize='$n'"; show; shot $n
  ok "$n: pinned icons" "$(size)" "$w $w"; ok "$n: rows in place, apart, inside, centred" "$(tidy)" "true,true,true,true,true"; ok "$n: all the pins are there" "$(v "$D.rows.filter(r=>r.visible).length")" 7; hide; done
set_ "$A.textSize=145"; show; ok "large with large text: in place" "$(tidy)" "true,true,true,true,true"; shot large-text; hide
set_ "$A.winW=880;$A.winH=560"; show; ok "large in the smallest window: in place" "$(tidy)" "true,true,true,true,true"; echo "      pins shown: $(v "$D.rows.filter(r=>r.visible).length")"; shot smallest; hide
set_ "$A.textSize=100;$A.view='full'"; show; ok "large, full screen: in place" "$(tidy)" "true,true,true,true,true"; xdotool mousemove $(at "$D.rows[1]"); sleep .3; ok "the mouse finds the right one" "$(v "$D.sel===$D.rows[1]._app")" true; xdotool mousemove 5 5; hide
ok "closes cleanly" "$(v "Main.modalCount+' '+Object.keys($D.timers).length")" "0 0"

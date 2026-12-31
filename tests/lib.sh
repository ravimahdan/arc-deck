# Shared by the checks from 20 on. Settings start the same whatever the defaults are.
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; q() { js "$1" >/dev/null; }
at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
set_() { q "$1;$A.refresh()"; sleep ${2:-1.3}; }
show() { q "$A.open()"; sleep .5; }; hide() { q "$A.close()"; sleep .35; }
xdotool mousemove 5 5; set_ "$A.live='off';$A.spacing='comfy';$A.iconSize='small';$A.iconStyle='desktop';$A.view='window';$A.winW=1142;$A.winH=900" 1.5

# Apps scrolled out of sight must not catch the mouse: scan the whole menu at several scroll positions, then click every button
ok() { [ "$2" = "$3" ] && echo "pass  $1" || echo "FAIL  $1: got $2, want $3"; }
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; at() { v "(t=>{let p=t.get_transformed_position(); return Math.round(p[0]+t.width/2)+' '+Math.round(p[1]+t.height/2)})($1)" | tr -dc '0-9 '; }
js "global.scan=()=>{let d=$D,r=d.root,v=d.pages[d.shown],[vx,vy]=v.get_transformed_position(),bad={},n=0;for(let y=r.y+4;y<r.y+r.height-4;y+=9)for(let x=r.x+4;x<r.x+r.width-4;x+=23){let a=d._under(global.stage.get_actor_at_pos(1,x,y));if(a&&a._app&&d.pages.some(p=>p.contains(a))){n++;if(x<vx||y<vy||x>vx+v.width||y>vy+v.height)bad[a._app.name]=1}}return Object.keys(bad).length+' hidden'+(n>50?'':', only '+n+' points on apps')}">/dev/null
bar() { js "$D.pages[0].get_vscroll_bar().get_adjustment().set_value($1)">/dev/null; sleep .3; }
for w in "window 1142 1211" "window 900 600" "full 0 0"; do set -- $w; xdotool mousemove 5 5; js "$A.live='off';$A.spacing='comfy';$A.iconSize='small';$A.iconStyle='desktop';$A.view='$1';$A.bar=true;$A.winW=$2;$A.winH=$3;$A.refresh()">/dev/null; sleep 1.5; js "$A.open()">/dev/null; sleep .5
for y in 0 150 370 9999; do bar $y; ok "$w, scrolled $y" "$(v "global.scan()")" "0 hidden"; done; js "$A.close()">/dev/null; sleep .3; done
js "$A.view='window';$A.winW=1142;$A.winH=1211;$A.refresh()">/dev/null; sleep 1.5
# real clicks with the list at its end; starting an app is only recorded
start() { js "$A.isOpen||$A.open()">/dev/null; sleep .4; js "global.ran='';$D.launch=a=>{global.ran=a.name};$D.a.run=c=>{global.ran='cmd '+c}">/dev/null; xdotool mousemove $(at "$D.tiles[12]"); sleep .1; xdotool click --repeat 25 --delay 12 5; sleep .4; }
press() { xdotool mousemove $(at "$1"); sleep .25; xdotool click 1; sleep .5; }
start; ok "list is at its end" "$(v "(a=>a.value>200&&a.value+a.page_size>=a.upper-2)($D.pages[0].get_vscroll_bar().get_adjustment())")" true
press "$D.tabs[1]"; ok "System" "$(v "[$A.isOpen,$D.shown,global.ran]")" "true,1,"; press "$D.tabs[0]"; ok "Apps" "$(v "[$A.isOpen,$D.shown,global.ran]")" "true,0,"
start; press "$D.gear"; ok "settings" "$(v "[$A.isOpen,!!$D.panel,global.ran]")" "true,true,"; shot gear; press "$D.gear"
start; press "$D.photo.get_parent()"; ok "profile" "$(v "global.ran")" "cmd cinnamon-settings,user"
start; press "$D.entry"; ok "search box" "$(v "[$A.isOpen,global.ran]")" "true,"
start; press "$D.topBox.get_children().find(k=>k._tip&&k!==$D.gear)"; ok "full screen" "$(v "[$A.isOpen,$A.view,global.ran]")" "true,full,"
js "$A.close()">/dev/null; sleep .4; ok "closes cleanly" "$(v "Main.modalCount")" 0

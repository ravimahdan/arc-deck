# Taskbar on each side in window view, double-size displays, and a second screen (simulated by its position)
. "$R/tests/lib.sh"
inside() { v "(d=>{const o=d.root,m=$1;return o.x>=m.x&&o.y>=m.y&&o.x+o.width<=m.x+m.width&&o.y+o.height<=m.y+m.height})($D)"; }
stage="{x:0,y:0,width:global.stage.width,height:global.stage.height}"
for p in top left right bottom; do gsettings set org.cinnamon panels-enabled "[\"1:0:$p\"]"; sleep 2; show; ok "taskbar at the $p: inside the screen" "$(inside "$stage")" true; ok "taskbar at the $p: not covering it" "$(v "(d=>{const o=d.root,p=Main.panelManager.panels.filter(Boolean)[0].actor;return o.x+o.width<=p.x||p.x+p.width<=o.x||o.y+o.height<=p.y||p.y+p.height<=o.y})($D)")" true; shot $p; hide; done
W2=$(v "Math.round(global.stage.width/2)"); H2=$(v "global.stage.height")
q "global.real=Object.getOwnPropertyDescriptor(Object.getPrototypeOf($A),'monitor');Object.defineProperty($A,'monitor',{configurable:true,get:()=>({index:0,x:$W2,y:0,width:global.stage.width-$W2,height:$H2})});$A.drop()"; sleep 1.5
for vw in window full; do set_ "$A.view='$vw';$A.bar=true"; show; ok "second screen, $vw" "$(inside "{x:$W2,y:0,width:global.stage.width-$W2,height:$H2}")" true; xdotool mousemove $(at "$D.tabs[1]"); sleep .2; xdotool click 1; sleep .4; ok "second screen, $vw: buttons hit" "$(v $D.shown)" 1; shot second-$vw; hide; done
q "delete $A.monitor;$A.drop()"; set_ "$A.view='window'"
# A real double-size display can't be had here. This only tells the menu that the scale is 2: it checks places and clicks, not how it looks.
q "Object.defineProperty(global,'ui_scale',{configurable:true,get:()=>2})"; ok "scale 2 is in force" "$(v global.ui_scale)" 2
for vw in window full; do set_ "$A.view='$vw'" 2; show; ok "double size, $vw: inside" "$(inside "$stage")" true; xdotool mousemove $(at "$D.tabs[1]"); sleep .2; xdotool click 1; sleep .4; ok "double size, $vw: buttons hit" "$(v $D.shown)" 1; hide; done; q "delete global.ui_scale"

# How long the first open takes after a start and after an app is installed, and what is kept in memory
D="$A.deck"; v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }
sleep 3; mem "idle after the start"; echo "built ahead: $(v "!!$D")"
js "$A.close();global.F=0;global.t0=0;global.stage.connect('after-paint',()=>{const r=$A.deck&&$A.deck.root;if(global.t0&&!global.F&&$A.isOpen&&r.opacity>=128)global.F=GLib.get_monotonic_time()/1000-global.t0});1">/dev/null
go() { js "global.F=0;1">/dev/null; echo "$1: code $(v "(()=>{global.t0=GLib.get_monotonic_time()/1000;$A.open();return (GLib.get_monotonic_time()/1000-global.t0).toFixed(0)})()") ms, half visible after $(sleep 1; v "global.F.toFixed(0)") ms"; js "$A.close()">/dev/null; sleep .6; }
go "first open"; go "second open"
printf '[Desktop Entry]\nType=Application\nName=New One\nExec=true\nIcon=gimp\nCategories=Office;\n' > "$HOME/.local/share/applications/new-one.desktop"; sleep 6
go "after an app was installed"; echo "new app in it: $(v "$D.apps.some(a=>a.name=='New One')")"; mem "after use"

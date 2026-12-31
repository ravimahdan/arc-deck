js "$A ? 'loaded' : 'missing'"
xdotool mousemove 5 5; js "let t0=Date.now(); $A.open(); Date.now()-t0"; sleep 2; shot window
js "let d=$A.deck; JSON.stringify({W:d.W,H:d.H,Z:d.Z,scroll:d.pages.map(p=>p._scroll),tiles:d.tiles.length,rows:d.rows.length,list:d.list.length,places:d.places.length,open:$A.isOpen,hot:!!d._hot})"
xdotool type cal; sleep .7; shot search
js "$A.change('view','full')"; sleep 1.2; xdotool key Escape; sleep .5; shot full
js "$A.deck.entry.set_text(''); $A.change('theme','light')"; sleep 1.2; js "$A.deck.openPanel()"; sleep .5; shot light
xdotool key Escape Tab; sleep .6; shot system
xdotool key Escape; sleep .5; js "$A.isOpen"

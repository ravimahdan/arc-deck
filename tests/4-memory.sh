gc() { for k in 1 2 3; do js "imports.system.gc();1">/dev/null; sleep .3; done; }; gc; sleep 1; gc; mem idle
case $AP in *arc*) O="$A.open()"; X="$A.close()";; *menu@*) M='imports.ui.appletManager.getRunningInstancesForUuid("menu@cinnamon.org")[0].menu'; O="$M.open(false)"; X="$M.close(false)";; *) return;; esac
for n in 1 15 15; do for i in $(seq $n); do js "$O">/dev/null; sleep .3; xdotool type fi; sleep .2; js "$X">/dev/null; sleep .1; done; gc; mem "+$n uses"; done
[[ $AP == *arc* ]] && { js "$A.change('live','glow');$A.open()">/dev/null; sleep 2; shot glow; }

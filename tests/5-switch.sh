v() { js "String($1)" | sed "s/^(true, '\"\?//;s/\"\?')\$//"; }; n() { v "imports.ui.appletManager.getRunningInstancesForUuid('$1').length"; }
CF=$HOME/.config/cinnamon/spices/menu@cinnamon.org; sleep 1; ls $CF; md5sum $CF/*.json; rm -rf $HOME/.local/share/cinnamon/applets/arc-deck@ravimahdan
gsettings get org.cinnamon enabled-applets; "$R/switch.sh" on; sleep 2.5; gsettings get org.cinnamon enabled-applets; echo "arc $(n arc-deck@ravimahdan) mint $(n menu@cinnamon.org)"
xdotool key super; sleep 1.5; echo "Super opens Arc Deck: $(v $A.isOpen)"; shot on; xdotool key super; sleep .5; "$R/switch.sh" on
"$R/switch.sh" off; sleep 2.5; gsettings get org.cinnamon enabled-applets; echo "arc $(n arc-deck@ravimahdan) mint $(n menu@cinnamon.org)"; md5sum $CF/*.json
xdotool key super; sleep 1; echo "Super opens Mint menu: $(v "imports.ui.appletManager.getRunningInstancesForUuid('menu@cinnamon.org')[0].menu.isOpen")"

#!/bin/sh
# Menu, preview, pins and settings, with a compositor and a tray.
N=25; . "$(dirname "$0")/desktop.sh"
convert -size 1280x800 xc:'#6E8FA8' -fill white -draw 'rectangle 100,100 499,399' -fill black -pointsize 22 -annotate +130+150 'Hello there' "$HOME/wall.png"
xsetroot -solid "#6E8FA8"
picom --backend xrender >/dev/null 2>&1 & sleep 0.5
xterm -geometry 60x18+80+80 -T Behind -bg white -fg black -e sh -c 'echo Hello there; sleep 60' &
stalonetray --geometry 1x1+1240+10 --icon-size 24 --window-type normal >/dev/null 2>&1 & sleep 0.5
"$BIN" 2> "$HOME/log" & APP=$!; sleep 1.2
"$BIN"; window "Bloodshot menu" >/dev/null; xdotool mousemove 60 60; sleep 0.3; snap win-1-menu; xdotool key Escape; check "a key closes the menu" gone "Bloodshot menu"
"$BIN" "grab/area?then=thumbnail"; window "Bloodshot capture" >/dev/null; drag 100 100 500 400
check "the preview appears" window "Bloodshot preview"; sleep 0.3; xdotool mousemove 1100 690; sleep 0.2; snap win-2-preview
"$BIN" "grab/repeat?then=pin"; P=$(window "Bloodshot pin") && ok "a pin appears" || bad "pin"
place "$P"; B=$X; drag $((X+100)) $((Y+100)) $((X+300)) $((Y+150)); sleep 0.3
place "$P"; [ $((X-B)) -gt 150 ] && ok "a pin can be dragged" || bad "pin moved $((X-B))"
B=$WIDTH; click $((X+100)) $((Y+100)) 4; click $((X+100)) $((Y+100)) 4; sleep 0.3
place "$P"; [ "$WIDTH" -gt "$B" ] && ok "the wheel resizes it" || bad "pin size $WIDTH from $B"
snap win-3-pin
click $((X+WIDTH-22)) $((Y+22)); check "the cross closes a pin" gone "Bloodshot pin"
kill -0 $APP || { bad "crashed: $(cat "$HOME/log")"; exit 1; }
"$BIN" settings; check "settings open" window "Bloodshot settings"; sleep 0.4; snap win-4-settings
place "$(window 'Bloodshot settings')"
for p in 176 261 346 436; do click $((X+p)) $((Y+32)); sleep 0.25; snap win-5-page-$p; done
sed -n 1,200p "$HOME/.config/bloodshot/config" 2>/dev/null | head -3
"$BIN" quit
exit $FAILS

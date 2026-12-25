#!/bin/sh
# Annotating, with pictures to look at.
N=24; . "$(dirname "$0")/desktop.sh"
convert -size 1280x800 xc:'#E9EDF1' -fill white -draw 'rectangle 100,100 899,599' -fill '#30343A' -pointsize 22 -annotate +130+150 'Quarterly report: revenue rose to 4,310' -annotate +130+200 'Contact: someone@example.com' -fill '#2F6FED' -draw 'roundrectangle 130,240 290,284 8,8' "$HOME/wall.png"
"$BIN" "$HOME/wall.png" & window Bloodshot >/dev/null; sleep 0.8; snap ed-1-open
W=$(window Bloodshot); place "$W"; echo "editor $X $Y $WIDTH $HEIGHT"
cx=$((X+WIDTH/2)); cy=$((Y+HEIGHT/2))
xdotool key a; drag $((cx+100)) $((cy-40)) $((cx-60)) $((cy-140)); snap ed-2-arrow
xdotool key r; drag $((cx-300)) $((cy-60)) $((cx-140)) $cy
xdotool key t; click $((cx+110)) $((cy-30)); xdotool type 'Look here'; xdotool key Escape
xdotool key n; click $((cx-200)) $((cy+60)); click $((cx-150)) $((cy+60)); click $((cx-100)) $((cy+60))
xdotool key b; drag $((cx-320)) $((cy-150)) $((cx-160)) $((cy-120))
sleep 0.3; snap ed-3-all
xdotool key Escape Escape v; drag $((cx-330)) $((cy-180)) $((cx+260)) $((cy+100)); sleep 0.2; snap ed-4-select
xdotool key Return; sleep 0.3; snap ed-5-crop
xdotool key ctrl+z ctrl+z; sleep 0.3; snap ed-6-undo
click $((X+WIDTH/2+160)) $((Y+HEIGHT-36)); sleep 0.3; click $((X+WIDTH/2+240)) $((Y+HEIGHT-36)); sleep 0.3; click $((X+WIDTH/2-324)) $((Y+HEIGHT-94)); sleep 0.4; snap ed-7-more
xdotool key s; drag $((cx-250)) $((cy-100)) $((cx-20)) $((cy+20)); sleep 0.3; snap ed-8-spot
"$BIN" quit
exit $FAILS

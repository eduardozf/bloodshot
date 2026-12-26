#!/bin/sh
# Annotating, with pictures to look at.
N=24; . "$(dirname "$0")/desktop.sh"
mkdir -p "$HOME/.config/bloodshot"
echo 'close-after-copy = no' > "$HOME/.config/bloodshot/config"
convert -size 1280x800 xc:'#E9EDF1' -fill white -draw 'rectangle 100,100 899,599' -fill '#30343A' -font "$BLOODSHOT_FONT" -pointsize 22 -annotate +130+150 'Quarterly report: revenue rose to 4,310' -annotate +130+200 'Contact: someone@example.com' -fill '#2F6FED' -draw 'roundrectangle 130,240 290,284 8,8' "$HOME/wall.png"
"$BIN" "$HOME/wall.png" & window Bloodshot >/dev/null; sleep 0.8; snap ed-1-open
W=$(window Bloodshot); place "$W"; echo "editor $X $Y $WIDTH $HEIGHT"
cx=$((X+WIDTH/2)); cy=$((Y+HEIGHT/2))

# Start with the original on the system clipboard. While the mask is still
# selected, Ctrl+C must give another program the same picture as Ctrl+Shift+C.
picture() { timeout 1 xclip -selection clipboard -t image/png -o > "$1" 2>/dev/null && [ "$(size_of "$1")" = 1280x800 ]; }
# The key press returns before the program has copied anything. Emptying the
# clipboard first means that what turns up afterwards can only be the new copy.
copy() { printf none | xclip -selection clipboard -i; xdotool key "$1"; wait_for picture "$2"; }
xdotool windowfocus "$W"
for tool in b e; do
  copy ctrl+c "$HOME/original.png" || bad "copying the original"
  xdotool key "$tool"; drag $((cx-380)) $((cy-175)) $((cx-80)) $((cy-130))
  copy ctrl+c "$HOME/copied.png" || bad "copying after $tool"
  copy ctrl+shift+c "$HOME/edited.png" && same_picture "$HOME/copied.png" "$HOME/edited.png" \
    && ! same_picture "$HOME/copied.png" "$HOME/original.png" \
    && ok "Ctrl+C after $tool copies the edited picture" || bad "clipboard after $tool"
  xdotool key ctrl+z
done
xdotool key a; drag $((cx+100)) $((cy-40)) $((cx-60)) $((cy-140)); snap ed-2-arrow
copy ctrl+c "$HOME/arrow.png" && ! same_picture "$HOME/arrow.png" "$HOME/original.png" \
  && ok "Ctrl+C with an arrow selected copies the picture" || bad "Ctrl+C with an arrow selected"
# Nothing should turn up this time, so give a wrong copy the time to.
printf none | xclip -selection clipboard -i; xdotool key ctrl+shift+c; sleep 0.5
[ "$(timeout 1 xclip -selection clipboard -o)" = none ] \
  && ok "copying just the arrow leaves the system clipboard alone" || bad "copying just the arrow"

# Undo takes back one text at a time, which tells how many there are. Typing i does nothing outside a text.
xdotool key t; drag $((cx-300)) $((cy+20)) $((cx-250)) $((cy+60)); xdotool type ii
drag $((cx-100)) $((cy+20)) $((cx-50)) $((cy+60)); xdotool type ii
copy ctrl+c "$HOME/two.png"; xdotool key ctrl+z; copy ctrl+c "$HOME/one.png"
! same_picture "$HOME/two.png" "$HOME/one.png" && ! same_picture "$HOME/one.png" "$HOME/arrow.png" \
  && ok "a drag while typing places the next text" || bad "a second text by dragging"
drag $((cx+100)) $((cy+20)) $((cx+150)) $((cy+60)); xdotool type ii; click $((cx-50)) $((cy+150)); xdotool type ii
copy ctrl+c "$HOME/three.png"; xdotool key ctrl+z; copy ctrl+c "$HOME/four.png"
! same_picture "$HOME/three.png" "$HOME/one.png" && same_picture "$HOME/four.png" "$HOME/one.png" \
  && ok "a click while typing only finishes the text" || bad "clicking away from a text"
xdotool key ctrl+z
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

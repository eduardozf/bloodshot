#!/bin/sh
# Dragging a capture out of the preview, and a picture into the editor.
N=26; . "$(dirname "$0")/desktop.sh"
D="$(dirname "$0")/dnd.py"
"$BIN" & sleep 1
python3 "$D" target > "$HOME/got" & sleep 0.6
"$BIN" "grab/area?then=thumbnail"; window "Bloodshot capture" >/dev/null; drag 100 100 400 300; window "Bloodshot preview" >/dev/null; sleep 0.4
xdotool mousemove 1130 660 mousedown 1; for p in "1100 660" "900 650" "500 640" "200 630" "110 630" "112 632"; do xdotool mousemove $p; sleep 0.1; done; sleep 0.2; xdotool mouseup 1; sleep 0.8
F=$(python3 -c "import sys,urllib.parse;print(urllib.parse.unquote(open('$HOME/got').read().strip())[7:])")
[ "$(size_of "$F")" = 300x200 ] && ok "a program receives the dragged file, $(basename "$F")" || bad "drag out: '$F'"
check "the preview leaves after the drop" gone "Bloodshot preview"
"$BIN" show; W=$(window Bloodshot); sleep 0.4
convert -size 60x40 xc:'#00AA00' "$HOME/a b.png"
[ "$(timeout 10 python3 "$D" source "$HOME/a b.png" "$W")" = accepted ] && ok "the editor accepts a dropped picture" || bad "drop in"
sleep 0.3; xdotool windowfocus "$W" key Escape ctrl+c; sleep 0.5; timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/clip.png"
[ "$(convert "$HOME/clip.png" -format '%[pixel:p{150,100}]' info:)" = "srgb(0,170,0)" ] && ok "and puts it on the capture" || bad "overlay: $(convert "$HOME/clip.png" -format '%[pixel:p{150,100}]' info:)"
"$BIN" quit
exit $FAILS

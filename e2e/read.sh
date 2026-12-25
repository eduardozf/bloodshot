#!/bin/sh
# Text, codes and scrolling.
N=22; . "$(dirname "$0")/desktop.sh"
qrencode -s 6 -o "$HOME/qr.png" 'https://example.com/hello?x=1'
convert -size 1280x800 xc:white -fill black -pointsize 20 -annotate +60+100 'The invoice is due on Friday' "$HOME/qr.png" -geometry +700+80 -composite "$HOME/wall.png"
display -window root "$HOME/wall.png"
words() { timeout 5 xclip -selection clipboard -o 2>/dev/null; }
"$BIN" & sleep 1
"$BIN" ocr; window "Bloodshot capture" >/dev/null; drag 40 70 420 120; sleep 3
[ "$(words)" = "The invoice is due on Friday" ] && ok "text is read" || bad "text: $(words)"
"$BIN" ocr; window "Bloodshot capture" >/dev/null; drag 690 70 990 370; sleep 1.5
[ "$(words)" = "https://example.com/hello?x=1" ] && ok "a QR code is read" || bad "code: $(words)"
xterm -geometry 60x20+60+200 -T Long -sb -sl 500 -e sh -c 'i=1; while [ $i -le 90 ]; do echo "line $i $((i*7919)) $((i*i*31))"; i=$((i+1)); done; sleep 60' & sleep 1
place "$(window Long)"
"$BIN" "grab/scrolling/reverse?then=copy"; window "Bloodshot capture" >/dev/null; drag $((X+20)) $((Y+2)) $((X+WIDTH-4)) $((Y+HEIGHT-4)); sleep 9
timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/long.png" 2>/dev/null; cp "$HOME/long.png" "$OUT/long.png"
H=$(size_of "$HOME/long.png"); [ "${H#*x}" -gt $((HEIGHT*4-40)) ] && ok "scrolling joins the whole buffer, $H from $HEIGHT" || bad "scrolling: $H from $HEIGHT"
"$BIN" quit
exit $FAILS

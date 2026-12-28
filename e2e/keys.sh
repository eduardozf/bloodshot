#!/bin/sh
# Keyboard-driven features, settings and file types.
N=27; . "$(dirname "$0")/desktop.sh"
convert -size 1280x800 xc:white -fill '#123456' -draw 'rectangle 200,200 499,399' -fill black -pointsize 24 -annotate +700+300 'Second line of text' "$HOME/wall.png"
display -window root "$HOME/wall.png"
clip() { timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/clip.png" 2>/dev/null; size_of "$HOME/clip.png"; }
words() { timeout 5 xclip -selection clipboard -o 2>/dev/null; }
has_words() { case "$(words)" in *"$1"*) return 0;; esac; return 1; }
conf() { sed -n "s/^$1 = //p" "$HOME/.config/bloodshot/config"; }
"$BIN" 2> "$HOME/log" & APP=$!; sleep 1
"$BIN" area; window "Bloodshot capture" >/dev/null; sleep 0.2; xdotool mousemove 200 200; sleep 0.1; xdotool keydown z; sleep 0.3; snap key-1-zoom; xdotool keyup z
xdotool mousedown 1 mousemove 495 395; sleep 0.1; for k in Right Right Right Right Right Down Down Down Down Down; do xdotool key $k; done; sleep 0.2; xdotool mouseup 1; W=$(window Bloodshot); sleep 0.4
xdotool key ctrl+c; sleep 0.4; [ "$(clip)" = 300x200 ] && ok "arrow keys place a corner exactly" || bad "nudge: $(clip)"
"$BIN" show; W=$(window Bloodshot); sleep 0.3
place "$W"; xdotool mousemove $((X+WIDTH/2)) $((Y+HEIGHT/2)); sleep 0.1; xdotool key Tab; sleep 0.3; [ "$(words)" = "#123456" ] && ok "Tab copies the colour under the pointer" || bad "colour: $(words)"
"$BIN" "$HOME/wall.png"; sleep 0.8; W=$(window Bloodshot); place "$W"
xdotool key Right; xdotool mousemove $((X+WIDTH/2-170)) $((Y+HEIGHT/2-80)); sleep 0.2; snap key-2-ruler; xdotool click 1 key Escape alt+s; click $((X+WIDTH/2)) $((Y+HEIGHT/2)); xdotool key alt+s; sleep 0.2
xdotool key m; drag $((X+WIDTH/2+60)) $((Y+HEIGHT/2-90)) $((X+WIDTH/2+200)) $((Y+HEIGHT/2-30)); sleep 0.3; snap key-3-loupe
xdotool key Escape Escape v; drag $((X+WIDTH/2+40)) $((Y+HEIGHT/2-110)) $((X+WIDTH/2+290)) $((Y+HEIGHT/2-40)); xdotool key ctrl+o; wait_for has_words "Second line of text" && ok "Ctrl+O reads the selected part" || bad "ocr in editor: $(words)"
xdotool key ctrl+shift+s; D=$(window "Save capture") && ok "Save As opens a dialog" || bad "save as"
sleep 0.8; xdotool key --window "$D" ctrl+a 2>/dev/null; xdotool windowfocus "$D" 2>/dev/null; xdotool key Escape; gone "Save capture"
printf 'not a picture' > "$HOME/broken.png"; "$BIN" "$HOME/broken.png"; sleep 0.5; kill -0 $APP && ok "a broken file is refused calmly" || bad "crashed: $(cat "$HOME/log")"
"$BIN" settings; W=$(window "Bloodshot settings"); place "$W"; click $((X+330)) $((Y+32)); click $((X+540)) $((Y+209)); xdotool key ctrl+alt+w; sleep 0.4
[ "$(conf key-any-window)" = "ctrl+alt+w" ] && ok "a new shortcut is recorded" || bad "recorder: $(conf key-any-window)"
click $((X+252)) $((Y+32)); click $((X+400)) $((Y+142)); xdotool key ctrl+a; xdotool type 'Shot {n}'; sleep 0.4; [ "$(conf file-name)" = 'Shot {n}' ] && ok "typing changes the file name" || bad "typing: $(conf file-name)"; snap key-4-saving
place "$W"; click $((X+510)) $((Y+250)); click $((X+510)) $((Y+250)); click $((X+510)) $((Y+250)); sleep 0.3; [ "$(conf format)" = 3 ] && ok "the file type changes" || bad "format: $(conf format)"
xdotool key Escape Escape; gone "Bloodshot settings"; xdotool key ctrl+alt+w; check "and the new shortcut works" window "Bloodshot capture"; xdotool key Escape; gone "Bloodshot capture"
"$BIN" "grab/fullscreen?then=save"; sleep 1.5; F=$(ls "$HOME/Pictures/Bloodshot/" | head -1); [ "$F" = "Shot 1.webp" ] && [ "$(size_of "$HOME/Pictures/Bloodshot/$F")" = 1280x800 ] && ok "WebP is written, $F" || bad "webp: $F"
"$BIN" quit
exit $FAILS

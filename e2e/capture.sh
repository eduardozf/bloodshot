#!/bin/sh
# Every way of capturing, and what happens to the result.
N=21; . "$(dirname "$0")/desktop.sh"
convert -size 1280x800 xc:'#2B3A4A' -fill '#F7F7F5' -draw 'rectangle 100,100 699,499' "$HOME/wall.png"
display -window root "$HOME/wall.png"
clip() { timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/clip.png" 2>/dev/null; size_of "$HOME/clip.png"; }
"$BIN" & APP=$!; sleep 1
xdotool key ctrl+shift+2; check "area shortcut opens the picker" window "Bloodshot capture"
xdotool key Escape; check "Esc cancels the picker" gone "Bloodshot capture"
xdotool key ctrl+shift+2; window "Bloodshot capture" >/dev/null
drag 100 100 400 300; check "area opens the editor" window Bloodshot
xdotool key ctrl+c; sleep 0.4
[ "$(clip)" = 300x200 ] && ok "copy puts a 300x200 PNG on the clipboard" || bad "copy: $(clip)"
[ "$(convert "$HOME/clip.png" -format '%[pixel:p{5,5}]' info: 2>/dev/null)" = "srgb(247,247,245)" ] && ok "pixels are exact" || bad "pixels: $(convert "$HOME/clip.png" -format '%[pixel:p{5,5}]' info:)"
check "copying closes the editor" gone Bloodshot
"$BIN" show; window Bloodshot >/dev/null; sleep 0.3; xdotool key ctrl+s; sleep 0.5
f=$(ls "$HOME/Pictures/Bloodshot/" 2>/dev/null | head -1); [ "$(size_of "$HOME/Pictures/Bloodshot/$f")" = 300x200 ] && ok "save writes $f" || bad "save: $f"
xdotool key Escape; check "Esc closes the editor" gone Bloodshot
"$BIN" "bloodshot://grab/repeat?then=copy"; sleep 0.8
[ "$(clip)" = 300x200 ] && ok "a link repeats the last area and copies it" || bad "repeat: $(clip)"
check "then=copy opens no editor" gone Bloodshot
cp "$HOME/clip.png" "$HOME/before.png"
gifs() { [ "$(ls "$HOME"/Pictures/Bloodshot/*.gif 2>/dev/null | wc -l)" = "$1" ]; }
"$BIN" gif; sleep 0.5; gifs 0 && ok "two captures that are the same make no GIF" || bad "a GIF of nothing new"
convert "$HOME/wall.png" -fill '#2F6FED' -draw 'rectangle 150,150 249,199' "$HOME/new.png"; display -window root "$HOME/new.png"
"$BIN" "grab/repeat?then=copy"; sleep 0.8; clip >/dev/null; "$BIN" gif; wait_for gifs 1; sleep 0.2
f=$(ls "$HOME"/Pictures/Bloodshot/*.gif 2>/dev/null); convert "$f" "$HOME/turn-%d.png"
[ "$(identify -format '%wx%h %T,' "$f")" = "300x200 100,300x200 100," ] && ok "a before-and-after GIF shows two pictures, a second each" || bad "GIF: $(identify "$f")"
same_picture "$HOME/before.png" "$HOME/turn-0.png" && same_picture "$HOME/clip.png" "$HOME/turn-1.png" && ! same_picture "$HOME/before.png" "$HOME/clip.png" \
  && ok "they are the last two captures, to the pixel" || bad "pictures in the GIF"
"$BIN" show; W=$(window Bloodshot); sleep 0.3; place "$W"; drag $((X+WIDTH/2-60)) $((Y+HEIGHT/2-40)) $((X+WIDTH/2+60)) $((Y+HEIGHT/2+40))
"$BIN" gif; wait_for gifs 2; sleep 0.2
gifs 2 && cmp -s "$f" "$(ls -t "$HOME"/Pictures/Bloodshot/*.gif | head -1)" && ok "part of the picture being selected makes no difference" || bad "a GIF with a selection"
xdotool key ctrl+c; sleep 0.4; [ "$(clip)" = 120x80 ] && ok "though that part was still selected" || bad "selection: $(clip)"
display -window root "$HOME/wall.png"
"$BIN" "grab/fullscreen?then=copy"; sleep 0.8; [ "$(clip)" = 1280x800 ] && ok "fullscreen" || bad "fullscreen: $(clip)"
"$BIN" gif; sleep 0.5; gifs 2 && ok "captures of different sizes make no GIF" || bad "a GIF of two sizes"
xterm -geometry 60x12+720+120 -T Target & T=$!; sleep 0.8; xdotool windowactivate --sync "$(window Target)"
"$BIN" "grab/window?then=copy"; sleep 0.8; W=$(clip)
place "$(window Target)"
[ "${W%x*}" -ge "$WIDTH" ] && [ "${W#*x}" -gt "$HEIGHT" ] && [ "${W%x*}" -lt $((WIDTH+20)) ] && ok "active window with its frame, $W" || bad "window: $W vs ${WIDTH}x$HEIGHT"
"$BIN" "grab/any-window?then=copy"; window "Bloodshot capture" >/dev/null; click 800 200; sleep 0.6; [ "$(clip)" = "$W" ] && ok "picking a window matches it" || bad "any window: $(clip) vs $W"
kill $T
"$BIN" "grab/delayed=1?then=copy"; sleep 2; [ "$(clip)" = 1280x800 ] && ok "delayed" || bad "delayed: $(clip)"
[ "$(convert "$HOME/clip.png" -format '%[pixel:p{640,724}]' info:)" = "srgb(43,58,74)" ] && ok "the countdown isn't in the picture" || bad "countdown visible"
"$BIN" grab/area; window "Bloodshot capture" >/dev/null; drag 100 100 300 200; window Bloodshot >/dev/null
"$BIN" append; window "Bloodshot capture" >/dev/null; drag 100 300 300 350; window Bloodshot >/dev/null; sleep 0.3; xdotool key Escape Escape; sleep .2
"$BIN" show; window Bloodshot >/dev/null; sleep 0.3; xdotool key ctrl+c; sleep 0.4; A=$(clip); [ "${A#*x}" -ge 150 ] && ok "append makes one taller picture, $A" || bad "append: $A"
"$BIN" previous; sleep 0.5; xdotool key ctrl+c; sleep 0.4; [ "$(clip)" = 1280x800 ] && ok "previous capture" || bad "previous: $(clip)"
"$BIN" nonsense 2>/dev/null; [ $? = 2 ] && ok "an unknown command is refused" || bad "unknown command"
R=$(XDG_CURRENT_DESKTOP="GNOME:private-name" "$BIN" --diagnose); case "$R" in *"$HOME"* | *private-name*) bad "the report says too much: $R" ;; "bloodshot "*"screens       1280x800 at 0,0"*"running       yes"*) ok "--diagnose describes the computer, and not who uses it" ;; *) bad "report: $R" ;; esac
[ "$(stat -c %a "$HOME/.config/bloodshot/config")" = 600 ] && ok "settings are private" || bad "settings mode"
"$BIN" quit; sleep 0.5; kill -0 $APP 2>/dev/null && bad "quit" || ok "quit"
exit $FAILS

#!/bin/sh
# OCR and Save As must use the picture the editor showed at the time of the request.
set -e
if [ "${1:-}" != --xvfb ]; then exec xvfb-run -a -s '-screen 0 1280x800x24' sh "$0" --xvfb; fi
N=${DISPLAY#:}; . "$(dirname "$0")/desktop.sh"

wait_for() {
  for _ in $(seq 1 60); do
    if "$@"; then return 0; fi
    sleep 0.1
  done
  return 1
}
words() { text=$(timeout 1 xclip -selection clipboard -o 2>/dev/null) && [ -n "$text" ]; }
picture() { timeout 1 xclip -selection clipboard -t image/png -o > "$1" 2>/dev/null; }

mkdir -p "$HOME/.config/bloodshot"
echo 'close-after-copy = no' > "$HOME/.config/bloodshot/config"
convert -size 800x400 xc:white -font "$BLOODSHOT_FONT" -pointsize 32 \
  -annotate +80+180 'Public report' -annotate +440+180 'Private details' "$HOME/a.png"
convert -size 320x200 xc:orange "$HOME/b.png"

# Keep the file chooser open until the test confirms that B is on screen.
cat > "$HOME/zenity" <<'SH'
#!/bin/sh
touch "$HOME/choosing"
for i in $(seq 1 150); do
  if [ -f "$HOME/confirm" ]; then echo "$HOME/export.png"; exit 0; fi
  sleep 0.1
done
exit 1
SH
chmod +x "$HOME/zenity"
PATH="$HOME:$PATH" "$BIN" "$HOME/a.png" & app=$!
trap 'kill "$app" 2>/dev/null || true; rm -rf "$HOME"' EXIT
W=$(window Bloodshot) || { bad "opening A"; exit 1; }
xdotool windowfocus "$W" key ctrl+o
wait_for words && echo "$text" | grep -q 'Private details' && ok "OCR sees the text before crop" || bad "OCR before crop: $text"

place "$W"
cx=$((X+WIDTH/2)); cy=$((Y+HEIGHT/2))
drag $((cx-360)) $((cy-130)) $((cx-20)) $((cy+70))
xdotool key Return ctrl+c
wait_for picture "$HOME/crop.png" && [ "$(size_of "$HOME/crop.png")" = 340x200 ] || { bad "copying the crop"; exit 1; }
xdotool key ctrl+o
wait_for words && [ "$text" = 'Public report' ] && ok "OCR reads only the cropped picture" || bad "OCR after crop: $text"

xdotool key ctrl+shift+s
wait_for test -e "$HOME/choosing" || { bad "Save As didn't start"; exit 1; }
"$BIN" "$HOME/b.png"
showing_b() {
  xdotool search --onlyvisible --name '^Bloodshot$' windowfocus key ctrl+c 2>/dev/null &&
    picture "$HOME/current.png" && [ "$(size_of "$HOME/current.png")" = 320x200 ]
}
wait_for showing_b || { bad "opening B"; exit 1; }
touch "$HOME/confirm"
wait_for test -s "$HOME/export.png" && compare "$HOME/crop.png" "$HOME/export.png" null: \
  && ok "Save As kept the cropped picture from A" || bad "Save As exported $(size_of "$HOME/export.png") instead of A"
exit "$FAILS"

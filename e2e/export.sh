#!/bin/sh
# OCR and Save As must use the picture the editor showed at the time of the request.
set -e
# Without -noreset the X server starts over whenever its last client leaves, and turns away
# a program that's just coming in.
if [ "${1:-}" != --xvfb ]; then exec xvfb-run -a -s '-screen 0 1280x800x24 -noreset' sh "$0" --xvfb; fi
N=${DISPLAY#:}; . "$(dirname "$0")/desktop.sh"

words() { text=$(timeout 1 xclip -selection clipboard -o 2>/dev/null) && [ -n "$text" ]; }
picture() { timeout 1 xclip -selection clipboard -t image/png -o > "$1" 2>/dev/null; }

mkdir -p "$HOME/.config/bloodshot"
echo 'close-after-copy = no' > "$HOME/.config/bloodshot/config"
convert -size 800x400 xc:white -font "$BLOODSHOT_FONT" -pointsize 32 \
  -annotate +80+180 'Public report' -annotate +440+180 'Private details' "$HOME/a.png"
convert -size 320x200 xc:orange "$HOME/b.png"

# Hold the chooser and the overwrite question open independently.
cat > "$HOME/zenity" <<'SH'
#!/bin/sh
if [ "$1" = --question ]; then
  answer=$(cat "$HOME/answer")
  printf '%s\n' "$@" > "$HOME/question"
  [ "$answer" = replace ] || exit 1
  for i in $(seq 1 150); do
    if [ -f "$HOME/replace" ]; then exit 0; fi
    sleep 0.1
  done
  exit 1
fi
touch "$HOME/choosing"
for i in $(seq 1 150); do
  if [ -s "$HOME/confirm" ]; then cat "$HOME/confirm"; exit 0; fi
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
showing() {
  xdotool search --onlyvisible --name '^Bloodshot$' windowfocus key ctrl+c 2>/dev/null &&
    picture "$HOME/current.png" && [ "$(size_of "$HOME/current.png")" = "$1" ]
}
wait_for showing 320x200 || { bad "opening B"; exit 1; }
echo "$HOME/export.png" > "$HOME/confirm"
wait_for test -s "$HOME/export.png" && same_picture "$HOME/crop.png" "$HOME/export.png" \
  && ok "Save As kept the cropped picture from A" || bad "Save As exported $(size_of "$HOME/export.png") instead of A"

# The space belongs to the name, even when Save As adds the .png suffix.
printf '%s\n' "$HOME/export " > "$HOME/confirm"
xdotool key ctrl+shift+s
wait_for same_picture "$HOME/b.png" "$HOME/export .png" && same_picture "$HOME/crop.png" "$HOME/export.png" \
  && ok "Save As keeps the trailing space and leaves the other file alone" || bad "Save As lost a space in the chosen name"

# Entering a name without an extension must not silently replace its .png.
ask_again() {
  rm -f "$HOME/question"
  echo "$2" > "$HOME/answer"
  echo "$HOME/$1" > "$HOME/confirm"
  xdotool key ctrl+shift+s
  wait_for test -s "$HOME/question" && grep -qF "$HOME/export.png" "$HOME/question" \
    || { bad "no confirmation for the final path after choosing $1"; exit 1; }
}
ask_again export cancel
same_picture "$HOME/crop.png" "$HOME/export.png" && ok "the original survives a cancelled replacement" || bad "cancel overwrote the file"

# The explicit name also needs confirmation. The picture must still be B
# even if the editor moves on again before the answer.
ask_again export.png replace
"$BIN" "$HOME/a.png"
wait_for showing 800x400 || { bad "reopening A"; exit 1; }
same_picture "$HOME/crop.png" "$HOME/export.png" || bad "file changed before confirmation"
touch "$HOME/replace"
wait_for same_picture "$HOME/b.png" "$HOME/export.png" \
  && ok "confirming replaces the file with B" || bad "confirmed replacement"
exit "$FAILS"

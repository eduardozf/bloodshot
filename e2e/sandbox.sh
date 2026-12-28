#!/bin/sh
# What the Flatpak does differently, as far as that shows without a sandbox: FLATPAK_ID makes
# Bloodshot act as if it were in one. e2e/flatpak.sh tries the real thing.
N=36; . "$(dirname "$0")/desktop.sh"
mkdir -p "$HOME/.config/bloodshot" "$HOME/flat" "$HOME/bin" "$HOME/installed"
echo "folder = $HOME/installed" > "$HOME/.config/bloodshot/config"
convert -size 480x300 xc:orange "$HOME/a.png"; convert -size 20x20 xc:navy "$HOME/navy.png"
# Answers with whatever is in this file, as the dialog would have.
printf '#!/bin/sh\ntouch "$HOME/asked"; cat "$HOME/answer"\n' > "$HOME/bin/zenity"; chmod +x "$HOME/bin/zenity"
printf '#!/bin/sh\nFLATPAK_ID=io.github.eduardozf.bloodshot XDG_CONFIG_HOME=$HOME/flat PATH="$HOME/bin:$PATH" exec "%s" "$@"\n' "$BIN" > "$HOME/bin/flatpak"; chmod +x "$HOME/bin/flatpak"
FLAT=$HOME/bin/flatpak
running() { kill -0 "$1" 2>/dev/null; }

"$FLAT" "$HOME/a.png" & APP=$!; window Bloodshot >/dev/null || bad "opening a picture"; sleep 0.5
# Names a file in the dialog, and gives it time to be written.
save_as() { rm -f "$HOME/asked"; printf '%s\n' "$1" > "$HOME/answer"; xdotool search --onlyvisible --name '^Bloodshot$' windowfocus key ctrl+shift+s; wait_for test -e "$HOME/asked" || bad "Save As didn't ask"; sleep 0.7; }
cp "$HOME/navy.png" "$HOME/there.png"
save_as "$HOME/there.png "; cmp -s "$HOME/navy.png" "$HOME/there.png" && ok "a space at the end of a name doesn't lead to another file" || bad "a file nobody chose was replaced, and is $(size_of "$HOME/there.png")"
save_as "$HOME/there.tiff"; [ ! -e "$HOME/there.tiff" ] && [ ! -e "$HOME/there.png " ] && ok "a kind of file it doesn't know isn't written" || bad "wrote a file it can't write"
save_as "$HOME/ in front.png"; [ "$(size_of "$HOME/ in front.png")" = 480x300 ] && ok "one in front stays" || bad "a space in front of a name was lost"
save_as "$HOME/there.png"; [ "$(size_of "$HOME/there.png")" = 480x300 ] && ok "the file that was chosen is written" || bad "the chosen file is $(size_of "$HOME/there.png")"
timeout 5 "$FLAT" quit; sleep 1; running $APP && bad "it didn't quit" || ok "it quits"

# Next to a copy that was installed, with settings of its own.
"$BIN" & HERE=$!; sleep 1
"$FLAT" "$HOME/a.png" & APP=$!; sleep 1.5
running $APP && ok "an installed copy doesn't take its commands" || bad "the installed copy took its command"
timeout 5 "$FLAT" 'grab/fullscreen?then=save'; sleep 1.5
[ -z "$(ls "$HOME/installed")" ] && ok "nor its captures" || bad "the installed copy saved $(ls "$HOME/installed")"
timeout 5 "$FLAT" quit; sleep 1
running $APP && bad "it doesn't quit next to an installed copy" || ok "it quits by itself"
running $HERE && ok "and leaves the installed copy running" || bad "the installed copy quit, too"
timeout 5 "$BIN" 'grab/fullscreen?then=save'; sleep 1; [ -n "$(ls "$HOME/installed")" ] && ok "which still takes its own" || bad "the installed copy saved nothing"
timeout 5 "$BIN" quit; sleep 1; running $HERE && bad "the installed copy didn't quit" || ok "and quits when it's told to"
exit $FAILS

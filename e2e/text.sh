#!/bin/sh
# Typing: accents, the cursor and selections, and the font and size of texts. What was typed is
# read back through the clipboard.
N=34; . "$(dirname "$0")/desktop.sh"
setxkbmap us -variant intl
mkdir -p "$HOME/.config/bloodshot" "$HOME/.local/share/fonts"; cp "$BLOODSHOT_FONT" "$HOME/.local/share/fonts/"
echo 'close-after-copy = no' > "$HOME/.config/bloodshot/config"
convert -size 800x500 xc:'#E9EDF1' "$HOME/wall.png"
conf() { sed -n "s/^$1 = //p" "$HOME/.config/bloodshot/config"; }
is_conf() { [ "$(conf "$1")" = "$2" ]; }
holds() { [ "$(timeout 2 xclip -selection clipboard -o 2>/dev/null)" = "$1" ]; }
# Everything typed so far must be $1.
typed() { printf none | xclip -selection clipboard -i; xdotool key ctrl+a ctrl+c; if wait_for holds "$1"; then ok "$2"; else bad "$2: $(timeout 2 xclip -selection clipboard -o)"; fi; }
picture() { timeout 2 xclip -selection clipboard -t image/png -o > "$1" 2>/dev/null && [ -n "$(size_of "$1")" ]; }
# Ctrl+Shift+C with nothing picked copies the picture, however a text is selected.
copy() { printf none | xclip -selection clipboard -i; xdotool key ctrl+shift+c; wait_for picture "$1"; }
start() { "$BIN" "$HOME/wall.png" & APP=$!; window Bloodshot >/dev/null; sleep 0.8; W=$(window Bloodshot); place "$W"; xdotool windowfocus "$W"; cx=$((X+WIDTH/2)); cy=$((Y+HEIGHT/2)); }
# As on a desktop whose input method isn't running.
export XMODIFIERS=@im=nobody
start

# Accents.
xdotool key t; click $((cx-200)) $((cy-100))
xdotool key dead_acute e space dead_tilde a dead_acute o space dead_circumflex e dead_diaeresis u dead_grave a dead_acute space
typed "é ãó êüà'" "accents go to their letters"

# The cursor.
xdotool type 'one two three'; xdotool key ctrl+Left ctrl+Left; xdotool type 'x '; xdotool key Home; xdotool type 'a'; xdotool key End BackSpace
typed 'aone x two thre' "arrows, words, Home and End"
xdotool type 'one'; xdotool key Left Left Delete Return Up End; xdotool type '1'; xdotool key Down Home shift+Right; xdotool type 'E'
typed "$(printf 'o1\nE')" "lines, Delete and typing over a selection"
xdotool type 'keep this'; xdotool key ctrl+shift+Left ctrl+x; wait_for holds this && ok "Ctrl+X takes what's selected" || bad "cutting"
xdotool key Home ctrl+v; sleep 0.3; typed 'thiskeep ' "and Ctrl+V puts it at the cursor"

# With the pointer. The text begins right and below of where it was clicked.
xdotool type 'mmmmmmmm nnnnnnnn'; sleep 0.2; snap text-1
click $((cx-140)) $((cy-55)); xdotool click --repeat 2 --delay 60 1; sleep 0.2; snap text-2; xdotool key ctrl+c
wait_for holds mmmmmmmm && ok "a double click selects a word" || bad "double click: $(xclip -selection clipboard -o)"
drag $((cx-140)) $((cy-55)) $((cx+300)) $((cy-55)); snap text-3; xdotool key BackSpace; sleep 0.1; xdotool key ctrl+a ctrl+c; sleep 0.4
got=$(xclip -selection clipboard -o); case $got in m|mm|mmm|mmmm|mmmmm|mmmmmm) ok "dragging selects";; *) bad "dragging: $got";; esac

# The font and its size. Their controls lie in the strip over the tools, and the lists open upwards.
strip=$((Y+HEIGHT-95)); last=$((strip-41))
xdotool key ctrl+a; xdotool type Font; copy "$HOME/plain.png"
click $((cx+42)) $strip; sleep 0.2; snap text-4-sizes; click $((cx+42)) $last
wait_for is_conf last-text-size 60 && ok "a size from the list is remembered" || bad "size: $(conf last-text-size)"
click $((cx-42)) $strip; sleep 0.4; snap text-5-fonts; click $((cx-42)) $last; sleep 0.4
FONT=$(conf last-text-font); [ -n "$FONT" ] && [ "$FONT" != Default ] && ok "and so is a font, $FONT" || bad "font: $FONT"
xdotool type s; snap text-6-chosen; copy "$HOME/chosen.png"; ! same_picture "$HOME/plain.png" "$HOME/chosen.png" && ok "the text changes, and typing goes on" || bad "the text looks the same"
# The same place again, since a text lies further from where it points the larger it is.
xdotool key Escape Delete; click $((cx-200)) $((cy-100)); xdotool type Fonts; copy "$HOME/chosen.png"
fresh() { "$BIN" quit; gone Bloodshot; start; xdotool key t; click $((cx-200)) $((cy-100)); xdotool type "$1"; copy "$2"; }
fresh Fonts "$HOME/again.png"; same_picture "$HOME/chosen.png" "$HOME/again.png" && ok "the next start begins with both" || bad "font or size forgotten"

# What the settings ask for comes first.
"$BIN" settings; S=$(window "Bloodshot settings"); place "$S"; sleep 0.3; click $((X+471)) $((Y+32)); sleep 0.2; snap text-7-settings
click $((X+530)) $((Y+98)); sleep 0.4; snap text-8-settings; click $((X+400)) $((Y+163)); wait_for is_conf text-font Default && ok "a font for every capture" || bad "settings font: $(conf text-font)"
click $((X+530)) $((Y+142)); sleep 0.3; click $((X+400)) $((Y+319)); wait_for is_conf text-size 20 && ok "and a size" || bad "settings size: $(conf text-size)"
xdotool windowfocus "$S" key Escape; gone "Bloodshot settings"
fresh Font "$HOME/fixed.png"; ! same_picture "$HOME/fixed.png" "$HOME/again.png" || bad "the settings changed nothing"
place "$W"; xdotool key 9; click $((cx+42)) $((Y+HEIGHT-95)); sleep 0.2; click $((cx+42)) $((Y+HEIGHT-136)); sleep 0.4
[ "$(conf text-size)" = 20 ] && [ "$(conf last-text-size)" != 60 ] && fresh Font "$HOME/fixed-2.png" && same_picture "$HOME/fixed.png" "$HOME/fixed-2.png" && ok "a choice in the editor doesn't change them" || bad "settings: $(conf text-size), $(conf last-text-size)"
kill -0 $APP 2>/dev/null && ok "it's still running" || bad "crashed"
"$BIN" quit
exit $FAILS

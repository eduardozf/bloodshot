#!/bin/sh
# Typing: accents, the cursor and selections, and the font and size of texts. What was typed is
# read back through the clipboard.
N=34; . "$(dirname "$0")/desktop.sh"
setxkbmap us -variant intl
mkdir -p "$HOME/.config/bloodshot"
echo 'close-after-copy = no' > "$HOME/.config/bloodshot/config"
convert -size 800x500 xc:'#E9EDF1' "$HOME/wall.png"
# Two fonts to choose, unlike the one texts start in, whatever else is installed. The first has CFF outlines.
OTHER=$(fc-list ':family=DejaVu Sans:style=Book' file | sed -n '1s/: *$//p'); mkdir "$HOME/fonts"; cp "$OTHER" "$HOME/fonts/" || bad "DejaVu Sans is missing"
CFF=$(cd "$(dirname "$0")" && pwd)/fonts/name-keyed.otf; cp "$CFF" "$HOME/fonts/" || bad "the CFF font is missing"
# Only its CFF table, which fc-list offers as a font called BloodshotCheck. It can't be read, so it mustn't be in the list.
python3 -c 'import struct, sys
d = open(sys.argv[1], "rb").read()
for i in range(struct.unpack(">H", d[4:6])[0]):
    tag, _, at, size = struct.unpack(">4sIII", d[12 + i * 16:28 + i * 16])
    if tag == b"CFF ": open(sys.argv[2], "wb").write(d[at:at + size])' "$CFF" "$HOME/fonts/bare.cff"
echo "<fontconfig><dir>$HOME/fonts</dir><cachedir>$HOME/font-cache</cachedir></fontconfig>" > "$HOME/fonts.conf"; export FONTCONFIG_FILE="$HOME/fonts.conf"
conf() { sed -n "s/^$1 = //p" "$HOME/.config/bloodshot/config"; }
is_conf() { [ "$(conf "$1")" = "$2" ]; }
holds() { [ "$(timeout 2 xclip -selection clipboard -o 2>/dev/null)" = "$1" ]; }
# Everything typed so far must be $1.
typed() { printf none | xclip -selection clipboard -i; xdotool key ctrl+a ctrl+c; if wait_for holds "$1"; then ok "$2"; else bad "$2: $(timeout 2 xclip -selection clipboard -o)"; fi; }
picture() { timeout 2 xclip -selection clipboard -t image/png -o > "$1" 2>/dev/null && [ -n "$(size_of "$1")" ]; }
# Ctrl+Shift+C with nothing picked copies the picture, however a text is selected. With something picked, it takes Ctrl+C.
copy() { printf none | xclip -selection clipboard -i; xdotool key ${2:-ctrl+shift+c}; wait_for picture "$1" || bad "no picture was copied to $1"; }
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

# What must leave the text alone.
xdotool key ctrl+a; xdotool type 'alpha beta'; xdotool key ctrl+shift+Left
xclip -selection clipboard -t image/png -i "$HOME/wall.png"; xdotool key ctrl+v; sleep 0.4
typed 'alpha beta' "pasting a picture leaves the selected text"
xdotool key ctrl+a; xdotool type 'mmmmmmmm nnnnnnnn'; sleep 0.5
xdotool mousemove $((cx-140)) $((cy-55)) click 1 mousemove $((cx+60)) $((cy-55)) click 1; xdotool type x; sleep 0.2
xdotool key ctrl+a ctrl+c; sleep 0.4; got=$(xclip -selection clipboard -o); [ ${#got} = 18 ] && ok "two clicks apart are no double click" || bad "clicks apart: $got"
xdotool key ctrl+a; xdotool type 'alpha beta'; copy "$HOME/one.png"; xdotool key ctrl+shift+Left ctrl+d; sleep 0.2
xdotool key ctrl+x Delete Escape; copy "$HOME/two.png"; same_picture "$HOME/one.png" "$HOME/two.png" && ok "after a duplicate, Ctrl+X leaves the first text" || bad "duplicating while typing"

# The settings, while a text is still being typed.
click $((cx-140)) $((cy-55)); xdotool click --repeat 2 --delay 60 1; sleep 0.2
"$BIN" settings; S=$(window "Bloodshot settings"); place "$S"; sleep 0.3; click $((X+252)) $((Y+32)); click $((X+400)) $((Y+142))
xdotool key ctrl+a dead_acute e; wait_for is_conf file-name é && ok "accents in the settings while a text is typed" || bad "settings accent: $(conf file-name)"
xdotool key Escape Escape; gone "Bloodshot settings"; place "$W"; xdotool windowfocus "$W"; sleep 0.2
xdotool key ctrl+a dead_tilde o; typed õ "and in that text again"

# Merging ends the typing, so a picture can be pasted after it.
xdotool key ctrl+shift+r; sleep 0.3; copy "$HOME/merged.png"; convert -size 80x80 xc:red "$HOME/red.png"
xclip -selection clipboard -t image/png -i "$HOME/red.png"; xdotool key ctrl+v; sleep 0.4; xdotool key Escape; copy "$HOME/pasted.png"
! same_picture "$HOME/merged.png" "$HOME/pasted.png" && ok "a picture can be pasted after merging" || bad "pasting after merging"

# A picture dropped while typing is what the next keys are for.
xdotool key t; click $((cx-200)) $((cy+100)); xdotool type 'gamma delta'; xdotool key ctrl+shift+Left; copy "$HOME/typed.png"
convert -size 60x40 xc:'#00AA00' "$HOME/drop.png"; [ "$(timeout 10 python3 "$(dirname "$0")/dnd.py" source "$HOME/drop.png" "$W")" = accepted ] || bad "drop while typing"
sleep 0.3; xdotool windowfocus "$W"; copy "$HOME/dropped.png" ctrl+c; xdotool key Delete; copy "$HOME/left.png"
! same_picture "$HOME/typed.png" "$HOME/dropped.png" && same_picture "$HOME/typed.png" "$HOME/left.png" && ok "Delete after a drop takes the picture, not the text" || bad "dropping while typing"

# The font and its size. Their controls lie in the strip over the tools, and the lists open upwards.
# Every picture has the same text at the same place, so only its font and size can make it differ.
fresh() { "$BIN" quit; gone Bloodshot; start; xdotool key t; click $((cx-200)) $((cy-100)); xdotool type Font; copy "$1"; }
again() { xdotool key Escape Delete; click $((cx-200)) $((cy-100)); xdotool type Font; copy "$1"; }
differ() { ! same_picture "$1" "$2"; }
fresh "$HOME/plain.png"; strip=$((Y+HEIGHT-95)); last=$((strip-41))
click $((cx+42)) $strip; sleep 0.2; snap text-4-sizes; click $((cx+42)) $last
wait_for is_conf last-text-size 60 && ok "a size from the list is remembered" || bad "size: $(conf last-text-size)"
again "$HOME/large.png"; differ "$HOME/plain.png" "$HOME/large.png" && ok "and the next text has it" || bad "size not used"
click $((cx-42)) $strip; sleep 0.4; snap text-5-fonts; click $((cx-42)) $last; sleep 0.4
FONT=$(conf last-text-font); [ "$FONT" = "DejaVu Sans" ] && ok "a font is remembered, $FONT" || bad "font: $FONT"
again "$HOME/chosen.png"; snap text-6-chosen; differ "$HOME/large.png" "$HOME/chosen.png" && ok "and the next text has it" || bad "font not used"
fresh "$HOME/again.png"; same_picture "$HOME/chosen.png" "$HOME/again.png" && ok "the next start begins with both" || bad "font or size forgotten"

# What the settings ask for comes first.
"$BIN" settings; S=$(window "Bloodshot settings"); place "$S"; sleep 0.3; click $((X+471)) $((Y+32)); sleep 0.2; snap text-7-settings
click $((X+530)) $((Y+98)); sleep 0.4; snap text-8-settings; click $((X+400)) $((Y+163)); wait_for is_conf text-font Default && ok "a font for every capture" || bad "settings font: $(conf text-font)"
xdotool windowfocus "$S" key Escape; gone "Bloodshot settings"
fresh "$HOME/font.png"; same_picture "$HOME/font.png" "$HOME/large.png" && ok "only the font is another" || bad "the font from the settings isn't used"
"$BIN" settings; S=$(window "Bloodshot settings"); place "$S"; sleep 0.3; click $((X+471)) $((Y+32)); sleep 0.2
click $((X+530)) $((Y+142)); sleep 0.3; click $((X+400)) $((Y+319)); wait_for is_conf text-size 20 && ok "and a size" || bad "settings size: $(conf text-size)"
xdotool windowfocus "$S" key Escape; gone "Bloodshot settings"
fresh "$HOME/fixed.png"; differ "$HOME/fixed.png" "$HOME/large.png" && differ "$HOME/fixed.png" "$HOME/plain.png" && ok "the size, too" || bad "the size from the settings isn't used"
xdotool key Escape 9; wait_for is_conf last-text-size 46 && fresh "$HOME/fixed-2.png" && same_picture "$HOME/fixed.png" "$HOME/fixed-2.png" && ok "a choice in the editor doesn't change them" || bad "settings: $(conf text-size), $(conf last-text-size)"

# A font with CFF outlines, from the list and as the one texts start in. Both must draw the same.
click $((cx-42)) $strip; sleep 0.4; snap text-9-cff; click $((cx-42)) $((last-28)); wait_for is_conf last-text-font "Bloodshot Check" && ok "a font with CFF outlines is in the list" || bad "CFF font: $(conf last-text-font)"
# Only the inside of the label is read, as black on white: tesseract doesn't find it in the whole picture.
again "$HOME/cff.png"; got=$(convert "$HOME/cff.png" -crop 46x26+224+187 +repage -colorspace Gray -negate -resize 400% png:- | tesseract - - --psm 7 2>/dev/null | tr -d '[:space:]')
[ "$got" = Font ] && differ "$HOME/cff.png" "$HOME/fixed.png" && ok "and its letters can be read" || bad "CFF letters: $got"
INTER=$BLOODSHOT_FONT; export BLOODSHOT_FONT="$CFF"; fresh "$HOME/own.png"; snap text-10-cff; export BLOODSHOT_FONT="$INTER"
same_picture "$HOME/cff.png" "$HOME/own.png" && ok "BLOODSHOT_FONT takes it, too" || bad "BLOODSHOT_FONT with CFF outlines"
kill -0 $APP 2>/dev/null && ok "it's still running" || bad "crashed"
"$BIN" quit
exit $FAILS

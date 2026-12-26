#!/bin/sh
# Random clicks, drags and keys in every window. Passes when the program is still there after.
# SEED picks the sequence; ROUNDS how long it is.
N=${N:-28}; . "$(dirname "$0")/desktop.sh"
convert -size 900x600 plasma:fractal "$HOME/a.png"; display -window root "$HOME/a.png"
mkdir -p "$HOME/.config/bloodshot"; echo "close-after-copy = no" > "$HOME/.config/bloodshot/config"  # keep the editor in play
"$BIN" "$HOME/a.png" 2> "$HOME/log" & APP=$!; window Bloodshot >/dev/null; sleep 0.5
python3 - ${SEED:-$N} ${ROUNDS:-900} > "$HOME/moves" <<'P'
import random, sys
random.seed(int(sys.argv[1])); r = random
keys = list('atrpbnhoesmvclzqw1234567890') + ['bracketleft','bracketright','braceleft','braceright','Left','Right','Up','Down','shift+Left','shift+Down','ctrl+Right','ctrl+Up','Escape','Return','ctrl+Return','Delete','Tab','shift+Tab','space',
 'ctrl+z','ctrl+z','ctrl+y','ctrl+shift+z','ctrl+c','ctrl+shift+c','ctrl+v','ctrl+d','ctrl+r','ctrl+shift+r','ctrl+0','ctrl+1','ctrl+2','ctrl+equal','ctrl+minus','alt+s','alt+d']
x = y = 400
for i in range(int(sys.argv[2])):
    k = r.random(); x, y = r.randrange(150, 1130), r.randrange(80, 740)
    if k < .4: print(f"mousemove {x} {y} mousedown 1 mousemove {r.randrange(0,1280)} {r.randrange(0,800)} mousemove {r.randrange(150,1130)} {r.randrange(80,740)} mouseup 1")
    elif k < .55: print(f"mousemove {x} {y} click 1")
    elif k < .62: print(f"mousemove {x} {y} click {r.choice([2,3,4,4,5,5,6,7])}")
    elif k < .66: print(f"keydown ctrl mousemove {x} {y} click {r.choice([1,4,4,5])} keyup ctrl")
    elif k < .7: print("type " + r.choice(['Hello', 'x', '42', 'zoom']))
    else: print("key " + r.choice(keys))
P
( for t in 1 2 3 4; do sleep 5; snap fuzz-$N-$t; done ) &
i=0; while read -r line; do xdotool $line 2>/dev/null; i=$((i+1))
  [ $((i%15)) = 0 ] && "$BIN" show
  if [ $((i%60)) = 0 ]; then
    kill -0 $APP 2>/dev/null || break
    case $((i/60%8)) in 0) "$BIN" show;; 1) "$BIN" "grab/repeat?then=pin,edit";; 2) "$BIN" settings;; 3) "$BIN" area;; 4) "$BIN" "grab/fullscreen?then=thumbnail";; 5) "$BIN" append;; 6) "$BIN";; 7) "$BIN" previous;; esac; sleep 0.15
  fi
done < "$HOME/moves"
sleep 0.3; kill -0 $APP 2>/dev/null && ok "still running after $i random actions" || bad "stopped after about $i actions: $(tail -5 "$HOME/log")"
timeout 5 "$BIN" quit; sleep 1.5; kill -0 $APP 2>/dev/null && bad "doesn't answer any more" || ok "and it still answers"
exit $FAILS

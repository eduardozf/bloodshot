#!/usr/bin/env python3
"""Draws the picture in the main README: bench/chart.py bench/results/DATE.json > assets/readme/benchmark.svg"""
import json, sys
from html import escape

t = json.load(open(sys.argv[1]))["tools"]
SHOWN = [("Bloodshot", "Bloodshot"), ("GNOME built-in", "GNOME"), ("Flameshot", "Flameshot"), ("ksnip", "ksnip"), ("gnome-screenshot", "gnome-screenshot")]
PANELS = [("Open the area picker", "from command to usable picker", "picker_ms"), ("Save an area", "from letting go to file on disk", "area_ms"), ("Save the whole screen", "from command to file on disk", "save_ms")]
WHY = {("ksnip", "area_ms"): "refused by GNOME", ("ksnip", "save_ms"): "refused by GNOME", ("gnome-screenshot", "picker_ms"): "shows no picker"}
CARD, LINE, TEXT, SOFT, BAR, OURS = "#17090d", "#3a1a22", "#f7eef0", "#b99ea5", "#75606a", "#e52b3f"
W, LEFT, ROW, TOP = 900, 28, 27, 82
COL = (W - LEFT * 2 - 32 * 2) / 3
H = TOP + ROW * 2 * len(SHOWN) + 2
def text(x, y, s, size, fill, weight=400, anchor="start"): return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{fill}" font-weight="{weight}" text-anchor="{anchor}">{escape(s)}</text>'
out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" font-family="Inter, -apple-system, \'Segoe UI\', Ubuntu, \'Noto Sans\', Helvetica, Arial, sans-serif" role="img">',
       "<title>" + escape("; ".join(f"{p}: " + ", ".join(f"{n} {round(t[k][m])} ms" for k, n in SHOWN if t[k].get(m)) for p, _, m in PANELS)) + "</title>",
       f'<rect x=".5" y=".5" width="{W - 1}" height="{H - 1}" rx="16" fill="{CARD}" stroke="{LINE}"/>']
for i, (name, note, m) in enumerate(PANELS):
    x = LEFT + i * (COL + 32)
    out += [text(x, 38, name, 18, TEXT, 700), text(x, 58, note, 13.5, SOFT)]
    most = max(v[m] for v in t.values() if v.get(m))
    for j, (k, label) in enumerate(SHOWN):
        y = TOP + j * ROW * 2 - 2; v = t[k].get(m); mine = k == "Bloodshot"
        out.append(text(x, y + 12, label, 14, TEXT if mine else SOFT, 700 if mine else 400))
        if not v: out.append(text(x + COL, y + 12, WHY.get((k, m), "no result"), 13.5, SOFT, 400, "end")); continue
        w = max(v / most * COL, 3); r = min(4, w / 2)
        out.append(text(x + COL, y + 12, f"{round(v)} ms", 14, TEXT, 700 if mine else 400, "end"))
        out.append(f'<path d="M{x:.1f} {y + 20}h{w - r:.1f}a{r:.1f} {r:.1f} 0 0 1 {r:.1f} {r:.1f}v{12 - r * 2:.1f}a{r:.1f} {r:.1f} 0 0 1 -{r:.1f} {r:.1f}h-{w - r:.1f}z" fill="{OURS if mine else BAR}"/>')
print("\n".join(out + ["</svg>"]))

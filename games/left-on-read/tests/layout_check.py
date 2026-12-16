"""Check GUI dumps for text that overlaps other text, spills out of its card, or runs off the screen.
Usage: python3 tests/layout_check.py <game_dir> dump1.json [dump2.json ...]
Only the topmost layer is checked (everything after the last full-screen box), so a popup isn't
compared with the page dimmed behind it."""
import json, sys, os
from PIL import Image, ImageDraw, ImageFont

gdir = sys.argv[1]
W, H = 720, 1280
FONTS = {"title": ("space_grotesk_bold.ttf", 46), "head": ("space_grotesk_bold.ttf", 30), "body": ("inter.ttf", 26),
         "bold": ("inter_semibold.ttf", 26), "small": ("inter.ttf", 22), "tiny": ("inter_medium.ttf", 19), "num": ("space_grotesk_bold.ttf", 24)}
fc = {}
def font(name, scale):
    f, size = FONTS.get(name, FONTS["body"])
    key = (f, round(size * scale))
    if key not in fc:
        fc[key] = ImageFont.truetype(os.path.join(gdir, "assets/fonts", f), max(6, key[1]))
    return fc[key], size * scale
d = ImageDraw.Draw(Image.new("RGB", (4, 4)))

def inter(a, b):
    return max(0, min(a[2], b[2]) - max(a[0], b[0])) * max(0, min(a[3], b[3]) - max(a[1], b[1]))

total = 0
for path in sys.argv[2:]:
    nodes = json.load(open(path))
    start = 0
    for i, n in enumerate(nodes):
        if n["k"] == "box" and n["w"] >= 700 and n["h"] >= 1200 and n["c"][3] >= 0.5:
            start = i + 1
    texts, cards = [], []
    for n in nodes[start:]:
        if n["c"][3] <= 0.05:
            continue
        clip = n.get("clip")
        if n["k"] == "box":
            if n.get("sl") and n["w"] >= 120 and n["h"] >= 40 and n["c"][3] >= 0.3:
                x0, y0 = n["x"] - n["w"] / 2, H - (n["y"] + n["h"] / 2)
                r = [x0, y0, x0 + n["w"], y0 + n["h"]]
                if clip:
                    cx0, cy0, cx1, cy1 = clip[0], H - clip[3], clip[2], H - clip[1]
                    r = [max(r[0], cx0), max(r[1], cy0), min(r[2], cx1), min(r[3], cy1)]
                    if r[2] - r[0] < 20 or r[3] - r[1] < 20:
                        continue
                    # a card cut off by the scroll edge: only its visible part counts, and text past the cut is clipped too
                cards.append(tuple(r) + (bool(clip),))
            continue
        if not n["t"].strip():
            continue
        f, size = font(n["f"], n["s"])
        lines = n["t"].split("\n")
        tw = max(d.textlength(l, font=f) for l in lines)
        th = size * 1.22 * (len(lines) - 1) + size * 1.0
        x, y = n["x"], H - n["y"]
        if n["p"] in ("n", "center"): x -= tw / 2
        elif n["p"] == "ne": x -= tw
        r = [x, y + size * 0.12, x + tw, y + th]
        if clip:
            cx0, cy0, cx1, cy1 = clip[0], H - clip[3], clip[2], H - clip[1]
            if r[3] <= cy0 + 2 or r[1] >= cy1 - 2:
                continue
            r = [max(r[0], cx0), max(r[1], cy0), min(r[2], cx1), min(r[3], cy1)]
        texts.append((r, n["t"].replace("\n", " ")[:50], bool(clip)))
    issues = []
    for i in range(len(texts)):
        a, at, _ = texts[i]
        if a[2] > W + 2:
            issues.append("off screen: '%s'" % at)
        for j in range(i + 1, len(texts)):
            b, bt, _ = texts[j]
            if inter(a, b) > 30 and not (abs(a[0] - b[0]) < 1 and abs(a[1] - b[1]) < 1 and at == bt):
                issues.append("text overlap: '%s' / '%s'" % (at, bt))
        # starts inside a card, so it must end inside it
        for c in cards:
            if c[0] - 1 <= a[0] <= c[2] and c[1] - 1 <= a[1] <= c[3]:
                inner = [cc for cc in cards if cc[0] >= c[0] - 1 and cc[1] >= c[1] - 1 and cc[2] <= c[2] + 1 and cc[3] <= c[3] + 1 and cc[0] - 1 <= a[0] <= cc[2] and cc[1] - 1 <= a[1] <= cc[3]]
                if not texts[i][2] and c[4]:
                    break      # unclipped header text over a scrolled card: different layers
                tight = min(inner, key=lambda q: (q[2] - q[0]) * (q[3] - q[1])) if inner else c
                if a[3] > tight[3] + 3 or a[2] > tight[2] + 3:
                    issues.append("spills out of its box: '%s'" % at)
                break
    if issues:
        total += len(issues)
        print("==", os.path.basename(path))
        for s in sorted(set(issues)):
            print("  ", s)
print("layout: %d issues in %d screens" % (total, len(sys.argv) - 2))

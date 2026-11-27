# Composite preview using the SAME formula the game uses (see face_data.lua generation in stage4)
import numpy as np, json, sys
from PIL import Image
F = "/home/claude/mobile-games/games/crown-hearth/assets/face/"
D = "/home/claude/art/face/"
skull = json.load(open(D + "skull.json")); hair = json.load(open(D + "hair.json"))
tune = json.load(open(D + "tune.json"))
heads = sys.argv[1].split(",") if len(sys.argv) > 1 else list(skull)
def place(h, s):
    k = skull[h]; st = hair[str(s)]; t = tune.get(str(s), {})
    scale = k["w"] * t.get("k", 1.0) / st["opening"]
    hw, hh = st["w"] * scale, st["h"] * scale
    line_y = k["top"] + (k["brow"] - k["top"]) * t.get("f", 0.35)
    y = line_y - st["hairline"] * scale
    x = k["cx"] - st["cx"] * scale + t.get("dx", 0) * k["w"]
    return x, y, hw, hh
BEHIND = {3, 4, 6, 7, 8}
def layer(base, path):
    base.alpha_composite(Image.open(F + path).convert("RGBA"))
def compose(h, s, tint=(0.35, 0.22, 0.12)):
    base = Image.open(F + h + ".jpg").convert("RGBA")
    if s:
        x, y, w, hgt = place(h, s)
        hi = Image.open(F + f"hair_{s}.png").convert("RGBA").resize((max(1, int(w)), max(1, int(hgt))), Image.LANCZOS)
        a = np.asarray(hi).astype(float) / 255
        a[..., :3] = a[..., :3] * np.array(tint) / 0.72
        paste_neg(base, a, x, y)
        if s in BEHIND: layer(base, h + "_face.png")
    return base.convert("RGB")
def paste_neg(base, a, x, y):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    ox, oy = int(round(x)), int(round(y))
    cx0, cy0 = max(0, -ox), max(0, -oy)
    im = im.crop((cx0, cy0, im.size[0], im.size[1]))
    base.alpha_composite(im, (max(0, ox), max(0, oy)))
styles = [int(v) for v in sys.argv[2].split(",")] if len(sys.argv) > 2 else list(range(1, 10))
S = 150
W = Image.new("RGB", (S * len(styles), S * len(heads)))
for r, h in enumerate(heads):
    for c, s in enumerate(styles):
        W.paste(compose(h, s).resize((S, S)), (c * S, r * S))
W.save("/tmp/hairprev.jpg", quality=85)

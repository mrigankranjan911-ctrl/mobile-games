"""Composite creator-v2 layers the same way the game does, for checking."""
import os, sys, re
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
D = os.path.join(ROOT, "assets", "face2")
import json
R = json.load(open(os.path.join(ROOT, "tools", "face2_rects.json")))


def layer(base, name, rect, tint):
    if rect is None:
        return base
    im = np.array(Image.open(os.path.join(D, name + ".png")).convert("RGBA")).astype(np.float32) / 255
    x, y, w, h = rect
    rgb = im[..., :3] * np.array(tint, np.float32)
    a = im[..., 3:4]
    region = base[y:y + h, x:x + w]
    base[y:y + h, x:x + w] = region * (1 - a) + rgb * a
    return base


def compose(sex, style, skin=None, hair=(1, 1, 1), ear=None):
    base = np.array(Image.open(os.path.join(D, "%s_%d.jpg" % (sex, style))).convert("RGB")).astype(np.float32) / 255
    st = R[sex]["styles"][str(style)]
    if skin:
        base = layer(base, "%s_%d_skin" % (sex, style), st["skin"], skin)
    if style > 0:
        base = layer(base, "%s_%d_hair" % (sex, style), st["hair"], hair)
    if ear:
        e = R[sex]["ears"][ear]
        base = layer(base, "%s_ear_%s" % (sex, ear), e["orig"], (1, 1, 1))
        if skin:
            base = layer(base, "%s_ear_%s_skin" % (sex, ear), e["skin"], skin)
    return Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    out = sys.argv[1]
    combos = eval(sys.argv[2])
    sz = 224
    cols = 4
    rows = (len(combos) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * sz, rows * sz))
    for i, c in enumerate(combos):
        sheet.paste(compose(*c).resize((sz, sz), Image.LANCZOS), ((i % cols) * sz, (i // cols) * sz))
    sheet.save(out)

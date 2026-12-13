"""Left on Read app icon (ours, CC0): a chat bubble with a heart and two read ticks on a pink-violet gradient.
Usage: python3 tools/make_icon.py   (writes res/android/icon_*.png and the adaptive icon layers)"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
S = 1024


def gradient(size):
    im = Image.new("RGB", (size, size))
    px = im.load()
    c0, c1 = (255, 64, 129), (128, 60, 240)
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size - 2)
            px[x, y] = tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3))
    return im


def bubble(size, scale):
    """white bubble with a pink heart and two ticks, centred, `scale` = fraction of the canvas it spans"""
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    w = size * scale
    x0, y0 = (size - w) / 2, (size - w * 0.82) / 2 - size * 0.02
    x1, y1 = x0 + w, y0 + w * 0.68
    d.rounded_rectangle([x0, y0, x1, y1], radius=w * 0.2, fill=(255, 255, 255, 255))
    d.polygon([(x0 + w * 0.18, y1 - 2), (x0 + w * 0.42, y1 - 2), (x0 + w * 0.12, y1 + w * 0.2)], fill=(255, 255, 255, 255))
    # heart
    cx, cy, r = x0 + w * 0.4, y0 + w * 0.3, w * 0.11
    pink = (240, 60, 130, 255)
    d.ellipse([cx - r * 2, cy - r, cx, cy + r], fill=pink)
    d.ellipse([cx, cy - r, cx + r * 2, cy + r], fill=pink)
    d.polygon([(cx - r * 1.9, cy + r * 0.35), (cx + r * 1.9, cy + r * 0.35), (cx, cy + r * 2.3)], fill=pink)
    # two read ticks
    blue = (90, 140, 255, 255)
    lw = int(w * 0.045)
    for k in (0, 1):
        ox = x0 + w * 0.6 + k * w * 0.1
        oy = y0 + w * 0.46
        d.line([(ox, oy), (ox + w * 0.05, oy + w * 0.05), (ox + w * 0.15, oy - w * 0.07)], fill=blue, width=lw, joint="curve")
    return im


g = gradient(S)
full = g.convert("RGBA")
full.alpha_composite(bubble(S, 0.66))
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 0.22, fill=255)
legacy = Image.new("RGBA", (S, S), (0, 0, 0, 0))
legacy.paste(full, (0, 0), mask)
os.makedirs(os.path.join(ROOT, "res/android"), exist_ok=True)
for n in (36, 48, 72, 96, 144, 192):
    legacy.resize((n, n), Image.LANCZOS).save(os.path.join(ROOT, "res/android/icon_%dx%d.png" % (n, n)))
fg = bubble(S, 0.44)
for dens, n in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
    d = os.path.join(ROOT, "bundle/android/res/mipmap-" + dens)
    os.makedirs(d, exist_ok=True)
    g.resize((n, n), Image.LANCZOS).save(os.path.join(d, "ic_launcher_bg.png"))
    fg.resize((n, n), Image.LANCZOS).save(os.path.join(d, "ic_launcher_fg.png"))
legacy.resize((256, 256), Image.LANCZOS).save("/tmp/lor_icon.png")
print("ok")

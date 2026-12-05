"""Generates the stadium textures for Advantage (all our own, made in code).
Run: python3 tools/make_textures.py   (writes assets/tex/*.png)"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "tex")
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
rnd = random.Random(5)


def font(size):
    try:
        return ImageFont.truetype(BOLD, size)
    except OSError:
        return ImageFont.load_default()


def noise_tile(w, h, base, amp, blur=1.0, seed=1):
    r = random.Random(seed)
    im = Image.new("RGB", (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            d = r.uniform(-amp, amp)
            px[x, y] = tuple(max(0, min(255, int(c + d))) for c in base)
    return im.filter(ImageFilter.GaussianBlur(blur))


def crowd():
    """Rows of spectators: seat backs, shirts, heads, the odd hat and flag."""
    w, h = 1024, 256
    im = Image.new("RGB", (w, h), (34, 38, 46))
    d = ImageDraw.Draw(im)
    shirts = [(225, 225, 228), (40, 70, 140), (190, 45, 45), (240, 200, 60), (35, 35, 40), (60, 130, 80),
              (240, 140, 50), (120, 80, 160), (100, 170, 220), (230, 120, 150), (150, 150, 155)]
    skins = [(240, 205, 175), (220, 175, 140), (190, 140, 105), (150, 100, 70), (105, 70, 50)]
    hairs = [(30, 25, 20), (70, 45, 25), (150, 110, 60), (200, 170, 110), (120, 120, 120)]
    rows = 4
    rh = h // rows
    for row in range(rows):
        y0 = row * rh
        d.rectangle([0, y0 + rh - 14, w, y0 + rh], fill=(28, 70, 55))          # seat row
        x = rnd.randint(-6, 4)
        while x < w:
            if rnd.random() < 0.06:                                            # empty seat
                x += 20
                continue
            sw = rnd.randint(16, 22)
            shirt = rnd.choice(shirts)
            skin = rnd.choice(skins)
            top = y0 + rnd.randint(10, 16)
            d.rounded_rectangle([x, top + 18, x + sw, y0 + rh - 6], radius=6, fill=shirt)
            hx = x + sw // 2
            d.ellipse([hx - 7, top + 2, hx + 7, top + 19], fill=skin)
            if rnd.random() < 0.8:
                d.chord([hx - 8, top, hx + 8, top + 14], 180, 360, fill=rnd.choice(hairs))
            if rnd.random() < 0.12:                                            # cap / sun hat
                d.ellipse([hx - 10, top - 1, hx + 10, top + 8], fill=rnd.choice(shirts))
            if rnd.random() < 0.04:                                            # raised arm
                d.line([x + sw, top + 22, x + sw + 6, top - 4], fill=skin, width=5)
            x += sw + rnd.randint(0, 3)
    return im.filter(ImageFilter.GaussianBlur(0.6))


SPONSORS = [
    ("ACEMAX", (255, 255, 255), (20, 60, 140)),
    ("VOLLEY COLA", (255, 255, 255), (200, 30, 40)),
    ("BASELINE BANK", (20, 40, 70), (240, 240, 240)),
    ("DEUCE  WATCHES", (230, 200, 120), (25, 25, 30)),
    ("TOPSPIN AIR", (255, 255, 255), (0, 120, 150)),
    ("NETSTAR", (20, 20, 20), (250, 200, 40)),
    ("LOVE-ALL INSURANCE", (255, 255, 255), (40, 110, 60)),
    ("SMASH ENERGY", (255, 240, 0), (20, 20, 25)),
]


def ads():
    w, h = 2048, 128
    im = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(im)
    seg = w // len(SPONSORS)
    for i, (name, fg, bg) in enumerate(SPONSORS):
        x0 = i * seg
        d.rectangle([x0, 0, x0 + seg, h], fill=bg)
        size = 64
        f = font(size)
        while d.textlength(name, font=f) > seg * 0.86 and size > 12:
            size -= 2
            f = font(size)
        tw = d.textlength(name, font=f)
        d.text((x0 + (seg - tw) / 2, (h - size) / 2 - size * 0.12), name, font=f, fill=fg)
    return im


def court(kind):
    if kind == "hard":
        im = noise_tile(256, 256, (40, 80, 140), 10, 0.8, 2)
    elif kind == "hard_out":
        im = noise_tile(256, 256, (40, 95, 70), 10, 0.8, 3)
    elif kind == "clay":
        im = noise_tile(256, 256, (190, 95, 55), 22, 1.2, 4)
        d = ImageDraw.Draw(im)
        r = random.Random(9)
        for _ in range(220):                      # sliding marks and grit
            x, y = r.randint(0, 255), r.randint(0, 255)
            d.line([x, y, x + r.randint(-14, 14), y + r.randint(-3, 3)], fill=(205, 112, 70), width=1)
        im = im.filter(ImageFilter.GaussianBlur(0.6))
    else:  # grass, with mowing stripes along the court
        im = noise_tile(256, 256, (75, 135, 55), 14, 0.7, 5)
        px = im.load()
        for y in range(256):
            light = (y // 64) % 2 == 0
            for x in range(256):
                c = px[x, y]
                k = 1.1 if light else 0.92
                px[x, y] = (min(255, int(c[0] * k)), min(255, int(c[1] * k)), min(255, int(c[2] * k)))
    return im


def net():
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(0, 64, 8):
        d.line([i, 0, i, 63], fill=(20, 20, 20, 230), width=1)
        d.line([0, i, 63, i], fill=(20, 20, 20, 230), width=1)
    return im


def fabric():
    """Tileable pique knit: rows of small rounded cells, plus a height-derived normal map."""
    n = 64
    h = np.zeros((n, n))
    for y in range(n):
        for x in range(n):
            cx = (x % 8) - 3.5 + (2 if (y // 8) % 2 else 0)
            cy = (y % 8) - 3.5
            cx = (cx + 4) % 8 - 4
            h[y, x] = max(0.0, 1.0 - (cx * cx * 0.09 + cy * cy * 0.06))
    r = random.Random(3)
    h += np.array([[r.uniform(-0.05, 0.05) for _ in range(n)] for _ in range(n)])
    col = Image.fromarray((np.clip(0.55 + h * 0.4, 0, 1) * 255).astype(np.uint8)).convert("RGB")
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 1.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 1.5
    nz = np.ones_like(h)
    l = np.sqrt(gx * gx + gy * gy + nz * nz)
    nm = np.stack([(-gx / l) * 0.5 + 0.5, (gy / l) * 0.5 + 0.5, (nz / l) * 0.5 + 0.5], 2)
    return col, Image.fromarray((nm * 255).astype(np.uint8))


def strings():
    """Racket strings: a grid of mains and crosses with transparent gaps."""
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(0, 128, 8):
        d.line([i, 0, i, 127], fill=(236, 236, 228, 255), width=2)
        d.line([0, i, 127, i], fill=(236, 236, 228, 255), width=2)
    return im


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    crowd().save(os.path.join(OUT, "crowd.png"))
    ads().save(os.path.join(OUT, "ads.png"))
    for k in ["hard", "hard_out", "clay", "grass"]:
        court(k).save(os.path.join(OUT, k + ".png"))
    net().save(os.path.join(OUT, "net.png"))
    fc, fn = fabric()
    fc.save(os.path.join(OUT, "fabric.png"))
    fn.save(os.path.join(OUT, "fabric_n.png"))
    strings().save(os.path.join(OUT, "strings.png"))
    print("textures written to", os.path.abspath(OUT))

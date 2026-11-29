"""Art pack v7: the ten troubles (captives and scenes), the repainted Highcrown, and two icon sheets.

Usage: python3 tools/act4_art.py <pack dir with A/ and B/> <game root>
"""
import sys, os, glob
import numpy as np
from PIL import Image, ImageFilter

PACK, ROOT = sys.argv[1], sys.argv[2]
BG = os.path.join(ROOT, "assets/bg")
SCN = os.path.join(ROOT, "assets/scenes")
PT = os.path.join(ROOT, "assets/portraits")
UI = os.path.join(ROOT, "assets/ui")


def pk(code):
    hits = glob.glob(os.path.join(PACK, "*", code + "_*.png"))
    assert hits, code
    return Image.open(hits[0])


def tall(im):
    im = im.convert("RGB")
    w, h = im.size
    cw = int(round(h * 9 / 16))
    if cw <= w:
        x = (w - cw) // 2
        im = im.crop((x, 0, x + cw, h))
    else:
        ch = int(round(w * 16 / 9))
        y = (h - ch) // 2
        im = im.crop((0, y, w, y + ch))
    return im.resize((720, 1280), Image.LANCZOS)


def compose(im, oy=150):
    im = im.convert("RGB")
    s = 720 / im.size[0]
    fill = im.resize((720, 1280), Image.LANCZOS).filter(ImageFilter.GaussianBlur(18))
    fill = Image.blend(fill, Image.new("RGB", fill.size, (20, 16, 12)), 0.45)
    fill.paste(im.resize((720, int(im.size[1] * s)), Image.LANCZOS), (0, oy))
    return fill


def split_grid(im, nx, ny=None, inset=8):
    ny = ny or nx
    g = np.asarray(im.convert("L")).astype(float)
    H, W = g.shape

    def find(profile, guess, span=40):
        lo, hi = int(guess - span), int(guess + span)
        return lo + int(np.argmin(profile[lo:hi]))
    xs = [0] + [find(g.mean(axis=0), W * k / nx) for k in range(1, nx)] + [W]
    ys = [0] + [find(g.mean(axis=1), H * k / ny) for k in range(1, ny)] + [H]
    return [im.crop((xs[c] + inset, ys[r] + inset, xs[c + 1] - inset, ys[r + 1] - inset)) for r in range(ny) for c in range(nx)]


def square(cell, size):
    s = min(cell.size)
    cx, cy = cell.size[0] // 2, cell.size[1] // 2
    return cell.crop((cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)).resize((size, size), Image.LANCZOS)


def key_icon(cell, size):
    cell = square(cell, 220).convert("RGB")
    a = np.asarray(cell).astype(float)
    border = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    bgc = np.median(border, axis=0)
    d = np.sqrt(((a - bgc) ** 2).sum(axis=2))
    alpha = np.clip((d - 16) / 26, 0, 1)
    am = Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.MedianFilter(3))
    rgba = cell.copy()
    rgba.putalpha(am)
    bb = am.point(lambda v: 255 if v > 40 else 0).getbbox()
    if bb:
        x0, y0, x1, y1 = bb
        side = max(x1 - x0, y1 - y0) + 12
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        rgba = rgba.crop((cx - side // 2, cy - side // 2, cx - side // 2 + side, cy - side // 2 + side))
    return rgba.resize((size, size), Image.LANCZOS)


def save_png(im, path):
    im.quantize(colors=200, method=Image.FASTOCTREE, dither=Image.FLOYDSTEINBERG).save(path, optimize=True)


# portraits p118..p137: for each trouble, the woman then the man
k = 118
for code in ("A1", "A2", "A3", "A4", "A5"):
    for cell in split_grid(pk(code).convert("RGB"), 2):
        square(cell, 256).save(os.path.join(PT, f"p{k}.jpg"), quality=86)
        k += 1
print("portraits p118..p%d" % (k - 1))

SCENES = {"A6": "coven", "A7": "pirates", "A8": "bandits", "A9": "usurper", "A10": "invaders", "A11": "vampires",
          "A12": "orcs", "A13": "cult", "A14": "raiders", "A15": "wolves"}
for code, nm in SCENES.items():
    pk(code).convert("RGB").resize((720, 480), Image.LANCZOS).save(os.path.join(SCN, f"tr_{nm}.jpg"), quality=82)
print("trouble scenes")

compose(pk("B1")).save(os.path.join(BG, "capital_1.jpg"), quality=84)
PLACES = {"B2": "market", "B3": "inn", "B4": "cathedral", "B5": "harbour", "B6": "townhouse", "B7": "tiltyard",
          "B8": "gardens", "B9": "arena", "B10": "baths", "B11": "theatre"}
for code, nm in PLACES.items():
    tall(pk(code)).save(os.path.join(BG, f"loc_hc_{nm}.jpg"), quality=80)
print("Highcrown")

NP = ["road", "resthouse", "watchtower", "bridge", "lighthouse", "granary", "canal", "post", "mint", "hospital",
      "university", "aqueduct", "barracks", "walls", "crane", "laurel"]
for cell, nm in zip(split_grid(pk("B12").convert("RGB"), 4), NP):
    save_png(key_icon(cell, 96), os.path.join(UI, f"np_{nm}.png"))
TI = ["witch", "pirate", "bandit", "usurper", "longship", "bat", "orc", "cult", "raider", "wolf", "burning", "prisoner",
      "rider", "shield", "whiteflag", "rose"]
for cell, nm in zip(split_grid(pk("B13").convert("RGB"), 4), TI):
    save_png(key_icon(cell, 96), os.path.join(UI, f"ti_{nm}.png"))
print("icons")

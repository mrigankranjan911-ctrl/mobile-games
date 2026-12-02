#!/usr/bin/env python3
"""Art pack v11 (Greater Highcrown): cut the 42 buildings off the green sheets and write the two maps.
  python3 tools/v11_art.py <unzipped pack dir> [--preview out.png]
Writes assets/hcb/<id>.png (palette PNG, alpha kept) and assets/bg/hc_stone.jpg / hc_marble.jpg.
Each sheet is a 2x3 grid; every green-keyed blob is given to the cell its centre falls in."""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage
import imagequant

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "hcb")
MAX_W = 380          # texture width cap (the biggest sites are ~340 map units wide)

SHEETS = [
    ("03_Sheet_1_Palaces", ["palace_1", "palace_2", "palace_3", "golden_palace", "queens", "scaffold_big"]),
    ("04_Sheet_2_Cathedrals_and_Markets", ["cathedral_1", "cathedral_2", "cathedral_3", "market_1", "market_2", "market_3"]),
    ("05_Sheet_3_Caravanserai_and_Inns", ["caravans_1", "caravans_2", "caravans_3", "inn_1", "inn_2", "inn_3"]),
    ("06_Sheet_4_Guildhalls_and_Gardens", ["guild_1", "guild_2", "guild_3", "gardens_1", "gardens_2", "gardens_3"]),
    ("07_Sheet_5_Civic_Buildings", ["mint", "university", "hospitals", "fountains", "embassies", "theatre"]),
    ("08_Sheet_6_Baths_Arch_and_Arena", ["baths", "arch", "arena_1", "colosseum", "colosseum_flooded", "scaffold_small"]),
    ("09_Sheet_7_Temple_and_Neighbourhoods", ["temple", "quarter_1", "quarter_2", "quarter_3", "quarter_4", "quarter_5"]),
]

def key(img):
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    gs = g - np.maximum(r, b)
    alpha = np.clip(1.0 - (gs - 90) / 80.0, 0, 1)
    solid = ndimage.binary_fill_holes(ndimage.binary_closing(gs < 130, iterations=2)) & ~ndimage.binary_dilation(gs > 175, iterations=1)
    core = ndimage.binary_erosion(solid, iterations=2)
    alpha = np.where(core, 1.0, np.where(solid, np.maximum(alpha, 0.6), alpha))
    edge = ~core
    g2 = np.where(edge, np.minimum(g, np.maximum(r, b) * 1.02 + 2), np.minimum(g, np.maximum(r, b) + 60))
    return np.dstack([r, g2, b, alpha * 255]).clip(0, 255).astype(np.uint8)

def cut_sheet(path, names):
    arr = key(Image.open(path))
    H, W = arr.shape[:2]
    al = arr[..., 3] > 40
    lab, n = ndimage.label(ndimage.binary_closing(al, iterations=2))
    cells = {}
    for i, sl in enumerate(ndimage.find_objects(lab)):
        if sl is None:
            continue
        m = lab[sl] == i + 1
        area = int(m.sum())
        if area < 150:
            continue
        cy, cx = ndimage.center_of_mass(lab == i + 1)
        col, row = min(2, int(cx / (W / 3))), min(1, int(cy / (H / 2)))
        cells.setdefault(row * 3 + col, []).append(i + 1)
    out = {}
    for ci, name in enumerate(names):
        ids = cells.get(ci, [])
        mask = np.isin(lab, ids)
        ys, xs = np.nonzero(mask)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        crop = arr[y0:y1, x0:x1].copy()
        keep = ndimage.binary_dilation(mask[y0:y1, x0:x1], iterations=3)
        crop[..., 3] = np.where(keep, crop[..., 3], 0)
        out[name] = Image.fromarray(crop, "RGBA")
    return out

def site_w(name):
    import re
    src = open(os.path.join(ROOT, "game", "hcsites.lua")).read()
    sites = {k: float(w) for k, w in re.findall(r'(\w+)\s*=\s*\{\s*x\s*=\s*[\d.]+,\s*y\s*=\s*[\d.]+,\s*w\s*=\s*([\d.]+)', src)}
    alias = {"golden_palace": "palace", "colosseum": "arena", "colosseum_flooded": "arena", "scaffold_big": "palace", "scaffold_small": "inn"}
    base = alias.get(name) or (name if name in sites else name.rsplit("_", 1)[0])
    return sites.get(base, 240)

def save_sprite(im, name):
    # about 1.5 texture pixels per map unit at the site's drawn width (a phone shows ~1.5 px per unit)
    tw = min(MAX_W, int(site_w(name) * 1.5))
    if im.width > tw:
        im = im.resize((tw, round(im.height * tw / im.width)), Image.LANCZOS)
    q = imagequant.quantize_pil_image(im, dithering_level=0.8, max_colors=256, min_quality=0, max_quality=95)
    q.save(os.path.join(OUT, name + ".png"), optimize=True)
    return im

def main(src, preview=None):
    os.makedirs(OUT, exist_ok=True)
    sprites = {}
    for fn, names in SHEETS:
        for name, im in cut_sheet(os.path.join(src, fn + ".png"), names).items():
            sprites[name] = save_sprite(im, name)
            print(name, im.size)
    for fn, out in (("01_Map_Stone_City", "hc_stone"), ("02_Map_Marble_City", "hc_marble")):
        extend_sky(Image.open(os.path.join(src, fn + ".png")).convert("RGB")).save(os.path.join(ROOT, "assets", "bg", out + ".jpg"), quality=84, optimize=True, progressive=False)
    if preview:
        make_preview(sprites, preview)

SKY = 57   # source pixels of sky added above the painting (80 map units), so the temple's roof fits

def extend_sky(im):
    """more sky above the map: each column's top colour, fading up into a soft blue-white, with a blend seam"""
    from PIL import ImageFilter
    w, h = im.size
    a = np.asarray(im).astype(np.float32)
    top = a[:6].mean(axis=0)                     # (w, 3) the sky colour along the top edge
    top = ndimage.uniform_filter1d(top, 61, axis=0)
    hi = np.array([176, 205, 232], np.float32)   # paler sky higher up
    ext = np.zeros((SKY, w, 3), np.float32)
    for y in range(SKY):
        f = (SKY - y) / SKY                       # 1 at the very top
        ext[y] = top * (1 - f * 0.55) + hi * (f * 0.55)
    out = np.vstack([ext, a])
    # blend the seam over 12 rows
    for k in range(12):
        f = k / 12
        out[SKY + k] = out[SKY + k] * f + out[SKY - 1] * (1 - f)
    img = Image.fromarray(out.clip(0, 255).astype(np.uint8))
    # soften the added band a little so it reads as haze
    band = img.crop((0, 0, w, SKY + 8)).filter(ImageFilter.GaussianBlur(3))
    img.paste(band, (0, 0))
    return img

def make_preview(sprites, out, level=3):
    """every site at its top stage on the marble map, to check placement (reads game/hcsites.lua)"""
    import re
    src = open(os.path.join(ROOT, "game", "hcsites.lua")).read()
    base = Image.open(os.path.join(ROOT, "assets", "bg", "hc_marble.jpg")).convert("RGBA").resize((1440, 2240), Image.LANCZOS)
    rows = re.findall(r'(\w+)\s*=\s*\{\s*x\s*=\s*([\d.]+),\s*y\s*=\s*([\d.]+),\s*w\s*=\s*([\d.]+)', src)
    pick = {"palace": "golden_palace", "cathedral": "cathedral_3", "market": "market_3", "caravans": "caravans_3", "inn": "inn_3",
            "guild": "guild_3", "gardens": "gardens_3", "arena": "colosseum"}
    for sid, x, y, w in sorted(rows, key=lambda r: float(r[2])):
        name = pick.get(sid, sid)
        if name not in sprites:
            continue
        im = sprites[name]
        w = float(w); s = w / im.width
        im2 = im.resize((int(w), int(im.height * s)), Image.LANCZOS)
        base.alpha_composite(im2, (int(float(x) - w / 2), int(float(y) + 80 - im2.height)))
    base.convert("RGB").save(out, quality=85)

if __name__ == "__main__":
    pv = sys.argv[sys.argv.index("--preview") + 1] if "--preview" in sys.argv else None
    main(sys.argv[1], pv)

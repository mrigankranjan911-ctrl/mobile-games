"""Act 2 art pipeline (art pack v4): Eastmarch map + stage patches, location
backgrounds, scene backgrounds, event and story scenes, portraits p78-p89,
child portraits, tactic cards and council icons.

Usage: python3 tools/act2_art.py <src dir> <game root>
<src dir> holds E1.png E2.png E3.png, G.png J.png K.png, battlefield.png
raider_camp.png aelthir_court.png throne_room.png, cards.png,
icons_buildings.png icons_economy.png, and the folders locations/ events/
story/ children/ as unzipped from the art pack.
"""
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SRC, ROOT = sys.argv[1], sys.argv[2]
BG = os.path.join(ROOT, "assets/bg")
SCN = os.path.join(ROOT, "assets/scenes")
PT = os.path.join(ROOT, "assets/portraits")
UI = os.path.join(ROOT, "assets/ui")
for d in (BG, SCN, PT, UI):
    os.makedirs(d, exist_ok=True)


def src(*p):
    return os.path.join(SRC, *p)


def tall(im):
    """2:3 portrait painting -> 720x1280 (9:16), cropping the sides, never stretching."""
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


# ---------------------------------------------------------------- the map
S = 720 / 1024          # map scale on screen
OY = 150                # map top on the 720x1280 screen (the HUD covers 0..170)
E = [Image.open(src(f"E{i}.png")).convert("RGB") for i in (1, 2, 3)]


def compose(im):
    """1024x1536 map -> 720x1280 screen: crisp map at y=OY, blurred fill above and below."""
    fill = im.resize((720, 1280), Image.LANCZOS).filter(ImageFilter.GaussianBlur(18))
    fill = Image.blend(fill, Image.new("RGB", fill.size, (20, 16, 12)), 0.45)
    fill.paste(im.resize((720, int(1536 * S)), Image.LANCZOS), (0, OY))
    return fill


compose(E[0]).save(os.path.join(BG, "east_1.jpg"), quality=86)

# site masks, painted on the 1024x1536 map (disjoint; the road is drawn first)
W, H = 1024, 1536
OUTER = [(30, 440), (90, 405), (300, 392), (500, 388), (720, 392), (940, 412), (998, 458), (998, 640), (962, 690),
         (640, 695), (600, 742), (410, 742), (372, 695), (118, 650), (36, 565)]
INNER = [(118, 470), (300, 452), (450, 458), (600, 458), (880, 466), (928, 500), (928, 590), (882, 615), (600, 622),
         (420, 622), (140, 602), (104, 540)]
ROAD = [(500, 300), (510, 420), (510, 740), (495, 800), (490, 900), (490, 1000), (500, 1100), (510, 1200), (510, 1300),
        (500, 1420), (500, 1536)]


def poly_mask(pts):
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return np.asarray(m) > 0


def rect_mask(x0, y0, x1, y1):
    m = np.zeros((H, W), bool)
    m[y0:y1, x0:x1] = True
    return m


def road_strip():
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).line(ROAD, fill=255, width=104, joint="curve")
    return np.asarray(m) > 0


town_outer = poly_mask(OUTER)
hub = poly_mask(INNER)
walls = town_outer & ~hub
road = road_strip() & ~town_outer
bridge = rect_mask(290, 90, 775, 245) | rect_mask(290, 245, 492, 312)
inn = rect_mask(528, 250, 915, 418) & ~bridge & ~town_outer
keep = poly_mask([(138, 688), (320, 676), (458, 712), (458, 866), (330, 890), (146, 868)])
granary = rect_mask(546, 728, 995, 924)
barracks = rect_mask(546, 934, 995, 1138)
temple = rect_mask(56, 936, 350, 1166)
farms = (rect_mask(0, 1138, 452, 1478) | rect_mask(562, 1142, 1024, 1424))
SITES = {"roads": road, "bridge": bridge, "inn": inn, "walls": walls, "hub": hub, "keep": keep,
         "granary": granary, "barracks": barracks, "temple": temple, "farms": farms}
for k in SITES:
    if k != "roads":
        SITES[k] = SITES[k] & ~road

patches = {}
for sid, m in SITES.items():
    ys, xs = np.nonzero(m)
    pad = 10
    x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
    x1, y1 = min(W, xs.max() + pad + 1), min(H, ys.max() + pad + 1)
    a = Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(5))
    a = a.crop((x0, y0, x1, y1))
    sw, sh = max(1, round((x1 - x0) * S)), max(1, round((y1 - y0) * S))
    for stage in (2, 3):
        rgb = E[stage - 1].crop((x0, y0, x1, y1))
        rgba = rgb.copy()
        rgba.putalpha(a)
        rgba.resize((sw, sh), Image.LANCZOS).save(os.path.join(BG, f"es_{sid}_{stage}.png"), optimize=True)
    patches[sid] = [round(x0 * S), round(OY + y0 * S), sw, sh]

# where things are on screen (map coords -> screen)
def P(x, y):
    return [round(x * S), round(OY + y * S)]


# river and stream points for glints (bluish, bright pixels)
a = np.asarray(E[0]).astype(int)
pts = []
rng = np.random.default_rng(7)
for (x0, y0, x1, y1) in [(0, 120, 1024, 250), (860, 760, 1000, 1000)]:
    for _ in range(4000):
        x, y = int(rng.integers(x0, x1)), int(rng.integers(y0, y1))
        r, g, b = a[y, x]
        if b > r + 12 and (r + g + b) > 230 and len(pts) < 160:
            pts.append(P(x, y))
with open(os.path.join(SRC, "east_layout.json"), "w") as f:
    json.dump({"patches": patches, "river": pts}, f)
print("map: patches", len(patches), "river pts", len(pts))

# ---------------------------------------------------------------- backgrounds
for site in ("keep", "hub", "inn", "barracks", "temple", "bridge"):
    for st in ("ruin", "done"):
        tall(Image.open(src("locations", f"{site}_{st}.png"))).save(os.path.join(BG, f"loc_{site}_{st}.jpg"), quality=84)
for n in ("battlefield", "raider_camp", "aelthir_court", "throne_room"):
    tall(Image.open(src(f"{n}.png"))).save(os.path.join(BG, f"{n}.jpg"), quality=84)
print("backgrounds done")

# ---------------------------------------------------------------- scenes (landscape 3:2 -> 720x480)
for folder in ("events", "story"):
    for fn in sorted(os.listdir(src(folder))):
        if fn.endswith(".png"):
            im = Image.open(src(folder, fn)).convert("RGB").resize((720, 480), Image.LANCZOS)
            im.save(os.path.join(SCN, fn[:-4] + ".jpg"), quality=84)
print("scenes done")


# ---------------------------------------------------------------- grids
def split_grid(im, n):
    g = np.asarray(im.convert("L")).astype(float)
    Hh, Ww = g.shape

    def find(profile, guess, span=40):
        lo, hi = int(guess - span), int(guess + span)
        return lo + int(np.argmin(profile[lo:hi]))
    xs = [0] + [find(g.mean(axis=0), Ww * k / n) for k in range(1, n)] + [Ww]
    ys = [0] + [find(g.mean(axis=1), Hh * k / n) for k in range(1, n)] + [Hh]
    out = []
    for r in range(n):
        for c in range(n):
            out.append(im.crop((xs[c] + 8, ys[r] + 8, xs[c + 1] - 8, ys[r + 1] - 8)))
    return out


def square(cell, size):
    s = min(cell.size)
    cx, cy = cell.size[0] // 2, cell.size[1] // 2
    return cell.crop((cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)).resize((size, size), Image.LANCZOS)


k = 78
for sheet in ("G", "J", "K"):
    for cell in split_grid(Image.open(src(f"{sheet}.png")).convert("RGB"), 2):
        square(cell, 256).save(os.path.join(PT, f"p{k}.jpg"), quality=86)
        k += 1
for fn in sorted(os.listdir(src("children"))):
    if fn.endswith(".png"):
        square(Image.open(src("children", fn)).convert("RGB"), 256).save(os.path.join(PT, fn[:-4] + ".jpg"), quality=86)
for i, cell in enumerate(split_grid(Image.open(src("cards.png")).convert("RGB"), 2)):
    w, h = cell.size
    bh = int(w * 150 / 316)              # the card's art window is 316x150
    y0 = (h - bh) // 2
    cell.crop((0, y0, w, y0 + bh)).resize((474, 225), Image.LANCZOS).save(os.path.join(SCN, f"card_{i + 1}.jpg"), quality=86)
print("portraits p78..p%d, children, cards" % (k - 1))


# icons: key out the flat dark-brown backdrop
def key_icon(cell, size):
    cell = square(cell, 200).convert("RGB")
    a = np.asarray(cell).astype(float)
    border = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    bgc = np.median(border, axis=0)
    d = np.sqrt(((a - bgc) ** 2).sum(axis=2))
    alpha = np.clip((d - 14) / 26, 0, 1)
    am = Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.MedianFilter(3))
    rgba = cell.copy()
    rgba.putalpha(am)
    return rgba.resize((size, size), Image.LANCZOS)


ECON = ["grain", "crowns", "peasant", "scales", "caravan", "morale", "safety", "royal", "decree", "ledger", "lender",
        "lantern", "spring", "summer", "autumn", "winter"]
BLD = ["farms", "granary", "roads", "bridge", "hub", "inn", "walls", "barracks", "temple", "keep", "levy", "archer",
       "men", "knight", "raiders", "aelthir"]
for sheet, names in (("icons_economy.png", ECON), ("icons_buildings.png", BLD)):
    for cell, nm in zip(split_grid(Image.open(src(sheet)).convert("RGB"), 4), names):
        key_icon(cell, 112).save(os.path.join(UI, f"ic_{nm}.png"), optimize=True)
print("icons done")

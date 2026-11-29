"""Act 3 art pipeline (art pack v6 + the Highcrown and item sheets made with Scenario).

Usage: python3 tools/act3_art.py <pack dir> <scenario dir> <game root>
<pack dir> holds A/ B/ C/ as unzipped from the owner's three zips (A01..A25, B01..B28, C1..C6).
<scenario dir> holds hc/ (map, market, inn, cathedral, harbour, townhouse, tiltyard) and
items/ (weapons, jewels, wear, mats, boats).
Sizes are budgeted: big paintings are 720x1280 JPEG q80, scenes 720x480 q82,
icons are keyed and palette-quantised PNGs.
"""
import sys, os, glob
import numpy as np
from PIL import Image, ImageFilter

PACK, SCEN, ROOT = sys.argv[1], sys.argv[2], sys.argv[3]
BG = os.path.join(ROOT, "assets/bg")
SCN = os.path.join(ROOT, "assets/scenes")
PT = os.path.join(ROOT, "assets/portraits")
UI = os.path.join(ROOT, "assets/ui")


def pk(code):
    hits = glob.glob(os.path.join(PACK, "*", code + "*.png"))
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
    """1024x1536 painted map -> 720x1280 screen: the map at y=oy, a blurred fill around it."""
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


def quant(rgba):
    """Palette PNG with alpha: a third of the size of RGBA at this scale."""
    return rgba.quantize(colors=200, method=Image.FASTOCTREE, dither=Image.FLOYDSTEINBERG)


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
    quant(im).save(path, optimize=True)


# ------------------------------------------------------------------ portraits p90..p117
k = 90
for code in ("A01", "A02", "A03", "A04", "A05", "A06", "A07"):
    for cell in split_grid(pk(code).convert("RGB"), 2):
        square(cell, 256).save(os.path.join(PT, f"p{k}.jpg"), quality=86)
        k += 1
print("portraits p90..p%d" % (k - 1))

# ------------------------------------------------------------------ realm map, duchy and foreign capitals
compose(pk("B01")).save(os.path.join(BG, "realm.jpg"), quality=84)
CITIES = {"B02": "greenvale", "B03": "stonewatch", "B04": "goldhaven", "B05": "silverwood", "B06": "greymere",
          "B07": "southreach", "B08": "varrow", "B09": "amber", "B10": "saltcoast"}
for code, nm in CITIES.items():
    tall(pk(code)).save(os.path.join(BG, f"city_{nm}.jpg"), quality=80)
tall(pk("B27")).save(os.path.join(BG, "battle_heart.jpg"), quality=80)
tall(pk("B28")).save(os.path.join(BG, "siege_lines.jpg"), quality=80)
SCENES = {"B11": "charter", "B12": "council", "B13": "poison", "B14": "hunt", "B15": "regency", "B16": "chancellor",
          "B17": "arrest", "B18": "muster", "B19": "march", "B20": "siege", "B21": "storm", "B22": "triumph",
          "B23": "abdication", "B24": "exile", "B25": "treaty", "B26": "betrothal"}
for code, nm in SCENES.items():
    pk(code).convert("RGB").resize((720, 480), Image.LANCZOS).save(os.path.join(SCN, f"ev3_{nm}.jpg"), quality=82)
print("places and scenes")

# ------------------------------------------------------------------ armies (transparent sheets, 4x2)
def main_body(cell, thresh=24):
    """Keep the big connected shapes in a cell (drops slivers of the neighbouring figure)."""
    import cv2
    a = np.asarray(cell.getchannel("A"))
    m = (a > thresh).astype(np.uint8)
    m = cv2.dilate(m, np.ones((5, 5), np.uint8))
    n, labl, stats, _ = cv2.connectedComponentsWithStats(m)
    if n <= 2:
        return cell
    areas = stats[1:, cv2.CC_STAT_AREA]
    big = areas.max()
    keep = np.zeros_like(a)
    for i, ar in enumerate(areas, 1):
        if ar >= big * 0.12:
            keep[labl == i] = 1
    na = (a * keep).astype("uint8")
    out = cell.copy()
    out.putalpha(Image.fromarray(na))
    return out


def figures(im, nx=4, ny=2, height=112):
    im = im.convert("RGBA")
    W, H = im.size
    a = np.asarray(im)[..., 3]
    col = a.max(axis=0) > 20
    row = a.max(axis=1) > 20
    out = []
    for r in range(ny):
        for c in range(nx):
            cell = im.crop((W * c // nx, H * r // ny, W * (c + 1) // nx, H * (r + 1) // ny))
            cell = main_body(cell)
            bb = cell.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
            cell = cell.crop(bb)
            s = height / cell.size[1]
            out.append(cell.resize((max(1, int(cell.size[0] * s)), height), Image.LANCZOS))
    return out


for code, side in (("C1", "you"), ("C2", "red"), ("C3", "roy")):
    for i, fig in enumerate(figures(pk(code)), 1):
        save_png(fig, os.path.join(UI, f"army_{side}_{i}.png"))
for i, cell in enumerate(split_grid(pk("C4").convert("RGB"), 2), 1):
    w, h = cell.size
    bh = int(w * 150 / 316)
    y0 = (h - bh) // 2
    cell.crop((0, y0, w, y0 + bh)).resize((474, 225), Image.LANCZOS).save(os.path.join(SCN, f"siege_{i}.jpg"), quality=84)
BANNERS = ["crown", "eastmarch", "greenvale", "stonewatch", "goldhaven", "silverwood", "greymere", "southreach",
           "varrow", "amber", "saltcoast", "aelthir", "seal", "seal_broken", "chain", "crown_jewel"]
for cell, nm in zip(split_grid(pk("C5").convert("RGB"), 4), BANNERS):
    save_png(key_icon(cell, 96), os.path.join(UI, f"hb_{nm}.png"))
REALM = ["ally", "crownside", "neutral", "spy", "poison", "dagger", "horn", "letter", "rings", "rose", "graincart",
         "siegetower", "banner", "fort", "chest", "warship"]
for cell, nm in zip(split_grid(pk("C6").convert("RGB"), 4), REALM):
    save_png(key_icon(cell, 96), os.path.join(UI, f"ic3_{nm}.png"))
print("armies, siege cards, banners, realm icons")

# ------------------------------------------------------------------ Highcrown
hc = os.path.join(SCEN, "hc")
compose(Image.open(os.path.join(hc, "map.jpg"))).save(os.path.join(BG, "capital_1.jpg"), quality=84)
for nm in ("market", "inn", "cathedral", "harbour", "townhouse", "tiltyard"):
    tall(Image.open(os.path.join(hc, nm + ".jpg"))).save(os.path.join(BG, f"loc_hc_{nm}.jpg"), quality=80)
print("Highcrown")

# ------------------------------------------------------------------ items and materials (4x4 sheets)
it = os.path.join(SCEN, "items")
SHEETS = {
    "weapons": ["longsword", "sabre", "rapier", "greatsword", "battleaxe", "mace", "flail", "spear", "halberd",
                "longbow", "crossbow", "knives", "glaive", "royal_sword", "rune_hammer", "sceptre"],
    "jewels": ["ring_gold", "ring_sapphire", "ring_ruby", "ring_signet", "ring_serpent", "ring_moon", "am_sun",
               "am_locket", "am_talisman", "am_amethyst", "am_jade", "am_pearls", "brooch_ruby", "torc", "am_crystal",
               "medal_stag"],
    "wear": ["hat_feather", "helm_great", "helm_winged", "crown_royal", "cowl", "wizard_hat", "diadem", "noble_cap",
             "plate", "brigandine", "doublet_royal", "mantle", "scale", "rogue_coat", "silk_robe", "elf_armour"],
    "mats": ["gem_ruby", "gem_sapphire", "gem_emerald", "gem_diamond", "gem_amethyst", "gem_pearl", "gem_onyx",
             "gem_amber", "mat_gold", "mat_silver", "mat_star", "mat_mithril", "mat_velvet", "mat_goldcloth",
             "mat_ermine", "mat_ivory"],
}
for sheet, names in SHEETS.items():
    cells = split_grid(Image.open(os.path.join(it, sheet + ".jpg")).convert("RGB"), 4, inset=4)
    for cell, nm in zip(cells, names):
        save_png(key_icon(cell, 112), os.path.join(UI, f"it_{nm}.png"))
print("item icons")

# boats: a 4x2 sheet on magenta
b = np.asarray(Image.open(os.path.join(it, "boats.jpg")).convert("RGB")).astype(float)
bgc = np.median(np.concatenate([b[:8].reshape(-1, 3), b[-8:].reshape(-1, 3)]), axis=0)
d = np.sqrt(((b - bgc) ** 2).sum(axis=2))
mag = (b[..., 0] > b[..., 1] + 60) & (b[..., 2] > b[..., 1] + 30)     # any remaining pink fringe
alpha = np.clip((d - 40) / 40, 0, 1) * (~mag)
rgb = b.copy()
# pull pink spill off the edges
spill = np.clip((rgb[..., 0] + rgb[..., 2]) / 2 - rgb[..., 1] - 40, 0, 255)
rgb[..., 0] -= spill * 0.5
rgb[..., 2] -= spill * 0.6
img = Image.fromarray(np.clip(rgb, 0, 255).astype("uint8"))
img.putalpha(Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.MedianFilter(3)))
BOATS = ["rowboat", "fishing", "barge", "cog", "galleon", "warship", "swan", "longship"]
for i, nm in enumerate(BOATS):
    r, c = divmod(i, 4)
    W, H = img.size
    cell = img.crop((W * c // 4, H * r // 2, W * (c + 1) // 4, H * (r + 1) // 2))
    cell = main_body(cell, 60)
    bb = cell.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox()
    cell = cell.crop(bb)
    target = 150 if nm in ("galleon", "warship") else 110 if nm in ("cog", "longship", "swan", "barge") else 80
    s = target / cell.size[0]
    save_png(cell.resize((target, max(1, int(cell.size[1] * s))), Image.LANCZOS), os.path.join(UI, f"fx_boat_{nm}.png"))
print("boats")

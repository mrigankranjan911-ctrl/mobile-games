import numpy as np, json, random, sys
from PIL import Image
F = "/home/claude/mobile-games/games/crown-hearth/assets/face/"
D = "/home/claude/art/face/"
skull = json.load(open(D + "skull.json")); hair = json.load(open(D + "hair.json")); tune = json.load(open(D + "tune.json")); PAL = json.load(open(D + "pal.json"))
NORM = {"hair": 0.72, "eyes": 0.45, "lips": 0.75, "shirt": 0.75, "skin": 0.85, "brow": 0.75}
def ld(p): return np.asarray(Image.open(F + p).convert("RGBA")).astype(float) / 255
def over(dst, src, x=0, y=0):
    h, w = src.shape[:2]
    x0, y0 = max(0, x), max(0, y); x1, y1 = min(384, x + w), min(384, y + h)
    if x1 <= x0 or y1 <= y0: return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    a = s[..., 3:4]
    dst[y0:y1, x0:x1, :3] = dst[y0:y1, x0:x1, :3] * (1 - a) + s[..., :3] * a
def tl(layer, col, kind):
    if col is None: return None
    t = np.array([min(1, v / NORM[kind]) for v in col])
    out = layer.copy(); out[..., :3] = out[..., :3] * t; return out
def render(head, race, style, hc, sk, ey, lp, sh, brow=None):
    img = np.dstack([np.asarray(Image.open(F + head + ".jpg").convert("RGB")) / 255, np.ones((384, 384))])
    def lay(name, col, kind):
        l = tl(ld(head + "_" + name + ".png"), col, kind)
        if l is not None: over(img, l)
    lay("shirt", sh, "shirt"); lay("skin", sk, "skin")
    behind = style in (3, 4, 6, 7)
    feats = lambda: (lay("brow", brow or hc, "brow"), lay("lip", lp, "lips"), lay("iris", ey, "eyes"))
    if not behind: feats()
    if style and style != 9:
        lay("cap", hc, "hair")
    if style:
        k = skull[head]; st = hair[str(style)]; t = tune.get(str(style), {})
        sc = k["w"] * t.get("k", 1.0) / st["opening"]
        w, h = int(st["w"] * sc), int(st["h"] * sc)
        ly = k["top"] + (k["brow"] - k["top"]) * t.get("f", 0.35)
        y = int(ly - st["hairline"] * sc); x = int(k["cx"] - st["cx"] * sc + t.get("dx", 0) * k["w"])
        hi = np.asarray(Image.open(F + f"hair_{style}.png").convert("RGBA").resize((w, h), Image.LANCZOS)) / 255
        over(img, tl(hi, hc, "hair"), x, y)
    if behind:
        over(img, ld(head + "_face.png")); lay("skinface", sk, "skin"); feats()
    return Image.fromarray((np.clip(img[..., :3], 0, 1) * 255).astype(np.uint8))
random.seed(int(sys.argv[1]) if len(sys.argv) > 1 else 3)
if len(sys.argv) > 3:
    # fixed grid: given heads x all styles, golden hair
    heads_ = sys.argv[3].split(","); styles_ = [1, 2, 3, 4, 5, 6, 7, 9]; S = 170
    W = Image.new("RGB", (S * len(styles_), S * len(heads_)))
    for r, h in enumerate(heads_):
        for c_, st in enumerate(styles_):
            W.paste(render(h, h.split("_")[0], st, PAL["hair"][int(sys.argv[4]) if len(sys.argv) > 4 else 5][1], None, None, None, None).crop((32, 4, 352, 324)).resize((S, S), Image.LANCZOS), (c_ * S, r * S))
    W.save(sys.argv[2], quality=88); sys.exit()
heads = list(skull)
S = 192; W = Image.new("RGB", (6 * S, 3 * S))
for i in range(18):
    head = heads[i % 12]; race = head.split("_")[0]
    style = random.choice([0, 1, 2, 3, 4, 5, 6, 7, 9])
    hc = random.choice(PAL["hair"])[1]; sk = random.choice(PAL["skin"][race])[1]
    ey = random.choice(PAL["eyes"])[1]; lp = random.choice(PAL["lips"])[1]; sh = random.choice(PAL["shirt"])[1]
    W.paste(render(head, race, style, hc, sk, ey, lp, None).crop((32, 4, 352, 324)).resize((S, S), Image.LANCZOS), ((i % 6) * S, (i // 6) * S))
W.save(sys.argv[2] if len(sys.argv) > 2 else "/tmp/combos.jpg", quality=88)

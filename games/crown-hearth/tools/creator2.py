"""Build the v2 character-creator layers from the ChatGPT edits (art pack v1, batch A).

Inputs (all 1024x1024, painted onto the same bald head, eyes at the same spot):
  REF_head_{m,f}.png        bald head (from the original 384 base)
  h{m,f}_1..8.png           the same head with 8 hairstyles in neutral grey
  e{m,f}_{elf,fae,orc,half} the bald head with race ears
Outputs (assets/face2/, OUT x OUT canvas = the visible crop):
  {s}_{n}.jpg          full painting for style n (0 = bald)
  {s}_{n}_skin.png     skin, normalised near-white, tinted in game by the skin tone
  {s}_{n}_hair.png     hair, normalised near-white, tinted in game by the hair colour
  {s}_ear_{r}.png      the race ears (original colours) + {s}_ear_{r}_skin.png for tinting
and game/face2_data.lua with each layer's rectangle.
"""
import json, os, sys
import numpy as np
import cv2
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/art/inbox2"
REFS = sys.argv[2] if len(sys.argv) > 2 else "/tmp/pack/refs"
ROOT = os.path.join(os.path.dirname(__file__), "..")
OUTDIR = os.path.join(ROOT, "assets", "face2")
os.makedirs(OUTDIR, exist_ok=True)
CROP = (85, 11, 939, 865)   # visible window in the 1024 canvas
OUT = 448
SKIN_NORM, HAIR_NORM = 0.85, 0.78
LM = json.load(open(os.path.join(SRC, "landmarks.json")))


def find(name):
    for root, _, files in os.walk(SRC):
        if name in files:
            return os.path.join(root, name)
    raise FileNotFoundError(name)


def load(path):
    return np.array(Image.open(path).convert("RGB")).astype(np.float32) / 255.0


def lm_for(path):
    for k, v in LM.items():
        if k.endswith(os.path.basename(path)):
            return np.array(v)
    return None


def hsv(img):
    return cv2.cvtColor((img * 255).astype(np.uint8), cv2.COLOR_RGB2HSV).astype(np.float32) / np.array([180, 255, 255])


def face_zone(lm):
    """Face oval below the brows: hair never lives here."""
    c = lm[27:31].mean(0)
    pts = [c + (lm[i] - c) * 0.86 for i in range(17)]
    brow = [c + (lm[i] - [0, 4] - c) * 0.95 for i in range(26, 16, -1)]
    poly = np.array(pts + brow, np.int32)
    m = np.zeros((1024, 1024), np.uint8)
    cv2.fillPoly(m, [poly], 255)
    return m > 0


def clean(mask, close=7, open_=3, min_area=1500):
    m = mask.astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((open_, open_), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] >= min_area:
            keep[lab == i] = 255
    return keep


def feather(m, r=3):
    return cv2.GaussianBlur(m.astype(np.float32) / 255.0, (0, 0), r)


def head_mask(img):
    """Everything that is not the brown painted backdrop."""
    h = hsv(img)
    bg = (h[..., 2] < 0.30) & (h[..., 1] > 0.45)
    m = clean(~bg, close=9, open_=5, min_area=20000)
    # fill holes
    ff = m.copy()
    cv2.floodFill(ff, None, (0, 0), 255)
    return m | cv2.bitwise_not(ff)


def hair_mask(img, ref, lm):
    a = cv2.GaussianBlur(img, (0, 0), 2.5)
    b = cv2.GaussianBlur(ref, (0, 0), 2.5)
    diff = np.abs(a - b).sum(-1)
    head = head_mask(img) > 0
    fz = face_zone(lm)
    rough = clean(head & ~fz & (diff > 0.12), close=9, open_=3, min_area=2500)
    sure = cv2.erode(clean(head & ~fz & (diff > 0.25), close=5, open_=3, min_area=1500), np.ones((5, 5), np.uint8))
    gc = np.full((1024, 1024), cv2.GC_BGD, np.uint8)
    gc[cv2.dilate(rough, np.ones((21, 21), np.uint8)) > 0] = cv2.GC_PR_BGD
    gc[rough > 0] = cv2.GC_PR_FGD
    gc[sure > 0] = cv2.GC_FGD
    gc[fz] = cv2.GC_BGD
    gc[head & (diff < 0.04)] = cv2.GC_BGD
    gc[~head] = np.where(gc[~head] == cv2.GC_FGD, cv2.GC_FGD, cv2.GC_BGD)
    bgd, fgd = np.zeros((1, 65), np.float64), np.zeros((1, 65), np.float64)
    m = rough
    try:
        cv2.grabCut((img * 255).astype(np.uint8)[..., ::-1].copy(), gc, None, bgd, fgd, 4, cv2.GC_INIT_WITH_MASK)
        m2 = np.where((gc == cv2.GC_FGD) | (gc == cv2.GC_PR_FGD), 255, 0).astype(np.uint8)
        m = clean(m2 > 0, close=7, open_=3, min_area=2500)
    except cv2.error:
        pass
    m = cv2.dilate(m, np.ones((3, 3), np.uint8))
    m[fz] = 0
    return m


def skin_mask(img, hair, lm):
    h = hsv(img)
    hue = h[..., 0]
    skin = ((hue < 0.10) | (hue > 0.93)) & (h[..., 1] > 0.14) & (h[..., 2] > 0.28)
    hm = head_mask(img)
    yy, xx = np.mgrid[0:1024, 0:1024]
    chin = lm[8][1]
    neck_l, neck_r = lm[4][0] + 10, lm[12][0] - 10
    zone = (yy < chin + 40) | ((xx > neck_l) & (xx < neck_r) & (yy < chin + 150))
    # the shirt: unchanged-from-reference beige below the jaw line
    m = skin & (hm > 0) & zone & (hair == 0)
    m = clean(m, close=15, open_=3, min_area=4000)
    return cv2.bitwise_and(m, cv2.bitwise_not(hair))


def crop_out(arr):
    x0, y0, x1, y1 = CROP
    return arr[y0:y1, x0:x1]


def to_out(arr, mode="RGB"):
    im = Image.fromarray(arr, mode)
    return im.resize((OUT, OUT), Image.LANCZOS)


def save_layer(name, rgb, alpha):
    """Save a tinted layer cropped to its bounding box; return its rect in OUT space."""
    rgba = np.dstack([np.clip(rgb * 255, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    im = to_out(crop_out(rgba), "RGBA")
    a = np.array(im)[..., 3]
    ys, xs = np.where(a > 6)
    if len(xs) == 0:
        return None
    x0, x1, y0, y1 = max(0, xs.min() - 2), min(OUT, xs.max() + 3), max(0, ys.min() - 2), min(OUT, ys.max() + 3)
    im.crop((x0, y0, x1, y1)).save(os.path.join(OUTDIR, name + ".png"), optimize=True)
    return [int(x0), int(y0), int(x1 - x0), int(y1 - y0)]


def skin_tex(img, mask, ref_mean):
    t = img / ref_mean * SKIN_NORM
    return np.clip(t, 0, 1), feather(mask, 1.5)


def hair_tex(img, mask):
    lum = img @ np.array([0.3, 0.59, 0.11], np.float32)
    sel = lum[mask > 0]
    p95 = np.percentile(sel, 95) if len(sel) else 1
    g = np.clip(lum / p95, 0, 1) * 1.0
    # keep a touch of the painted shading but make it neutral
    t = np.dstack([g, g, g])
    return t, feather(mask, 1.2)


data = {}
for s in "mf":
    ref = load(os.path.join(REFS, "REF_head_%s.png" % s))
    ref_lm = lm_for("REF_head_%s.png" % s)
    hm0 = np.zeros((1024, 1024), np.uint8)
    sk0 = skin_mask(ref, hm0, ref_lm)
    ref_mean = ref[sk0 > 0].mean(0)
    styles = {}
    for n in range(0, 9):
        if n == 0:
            img, lm, hair = ref, ref_lm, hm0
        else:
            p = find("h%s_%d.png" % (s, n))
            img, lm = load(p), lm_for(p)
            hair = hair_mask(img, ref, lm)
        sk = skin_mask(img, hair, lm)
        to_out(crop_out((img * 255).astype(np.uint8))).save(os.path.join(OUTDIR, "%s_%d.jpg" % (s, n)), quality=88)
        t, a = skin_tex(img, sk, ref_mean)
        rec = {"skin": save_layer("%s_%d_skin" % (s, n), t, a)}
        if n > 0:
            t, a = hair_tex(img, hair)
            rec["hair"] = save_layer("%s_%d_hair" % (s, n), t, a)
        styles[n] = rec
        print(s, n, rec)
    ears = {}
    for r in ("elf", "fae", "orc", "half"):
        p = find("e%s_%s.png" % (s, r))
        img = load(p)
        lm = lm_for(p)
        a_ = cv2.GaussianBlur(img, (0, 0), 2)
        b_ = cv2.GaussianBlur(ref, (0, 0), 2)
        diff = np.abs(a_ - b_).sum(-1)
        yy, xx = np.mgrid[0:1024, 0:1024]
        lateral = ((xx < lm[1][0] + 18) | (xx > lm[15][0] - 18)) & (yy > lm[19][1] - 160) & (yy < lm[3][1] + 40)
        hmk = head_mask(img) > 0
        m = (diff > 0.10) & lateral & hmk
        m = clean(m, close=9, open_=3, min_area=600)
        # include the whole ear: grow into skin-coloured lateral pixels
        h = hsv(img)
        skinlike = (h[..., 1] > 0.22) & (h[..., 2] > 0.30) & lateral & hmk
        grown = cv2.dilate(m, np.ones((15, 15), np.uint8)) & (skinlike.astype(np.uint8) * 255)
        m = clean((m > 0) | (grown > 0), close=7, open_=3, min_area=600)
        alpha = feather(m, 1.5)
        rec = {"orig": save_layer("%s_ear_%s" % (s, r), img, alpha)}
        t, _ = skin_tex(img, m, ref_mean)
        rec["skin"] = save_layer("%s_ear_%s_skin" % (s, r), t, alpha)
        ears[r] = rec
        print(s, r, rec)
    data[s] = {"styles": styles, "ears": ears}

json.dump(data, open(os.path.join(OUTDIR, "..", "..", "tools", "face2_rects.json"), "w"), indent=1)


def lua_rect(r):
    return "nil" if r is None else "{ %d, %d, %d, %d }" % tuple(r)


L = ["-- Generated by tools/creator2.py: rectangles (x, y, w, h) of each layer on the %d canvas." % OUT,
     "local M = { SIZE = %d }" % OUT, "M.LAYERS = {"]
for s in "mf":
    L.append("\t%s = {" % s)
    L.append("\t\tstyles = {")
    for n in range(0, 9):
        r = data[s]["styles"][n]
        L.append("\t\t\t[%d] = { skin = %s, hair = %s }," % (n, lua_rect(r["skin"]), lua_rect(r.get("hair"))))
    L.append("\t\t},")
    L.append("\t\tears = {")
    for r, v in data[s]["ears"].items():
        L.append("\t\t\t%s = { orig = %s, skin = %s }," % (r, lua_rect(v["orig"]), lua_rect(v["skin"])))
    L.append("\t\t},")
    L.append("\t},")
L.append("}")
L.append("return M")
open(os.path.join(ROOT, "game", "face2_rects.lua"), "w").write("\n".join(L) + "\n")
print("done")

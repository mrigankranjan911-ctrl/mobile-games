"""Creator beards and outfits (art pack v6, A08-A25) from ChatGPT edits of the bald heads.

Each edit is aligned to its reference head by face landmarks (as in tools/accessories.py).
- Beards (male only) are painted in light grey: the layer keeps the changed pixels on the lower
  face, desaturated, so the game can tint them to the hair colour like the hair layers.
- Outfits replace the clothes: below the shoulders everything of the figure is kept; between the
  chin and the shoulders only what changed (collars, hoods), so the neck keeps the player's skin.
Output: assets/face2/{m,f}_beard_<n>.png, {m,f}_outfit_<n>.png and game/face_wear.lua rectangles.

Usage: python3 tools/beards_outfits.py <edits dir> <refs dir>
"""
import os, sys
import numpy as np
import cv2
import dlib
from PIL import Image

SRC, REFS = sys.argv[1], sys.argv[2]
ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT_DIR = os.path.join(ROOT, "assets", "face2")
CROP = (85, 11, 939, 865)
OUT = 448
DET = dlib.get_frontal_face_detector()
PRED = dlib.shape_predictor("/home/claude/tools/face/shape_predictor_68_face_landmarks.dat")
KEY = list(range(0, 17)) + list(range(17, 27)) + list(range(27, 36)) + list(range(36, 48))


def load(p):
    im = Image.open(p).convert("RGB")
    if im.size != (1024, 1024):
        im = im.resize((1024, 1024), Image.LANCZOS)
    return np.array(im)


def landmarks(img):
    g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    faces = DET(g, 1)
    assert faces, "no face found"
    f = max(faces, key=lambda r: r.width() * r.height())
    s = PRED(g, f)
    return np.array([[s.part(i).x, s.part(i).y] for i in range(68)], np.float32)


def align(img, lm_ref):
    lm = landmarks(img)
    M, _ = cv2.estimateAffinePartial2D(lm[KEY], lm_ref[KEY], method=cv2.LMEDS)
    return cv2.warpAffine(img, M, (1024, 1024), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def lab(img):
    return cv2.cvtColor(img, cv2.COLOR_RGB2LAB).astype(np.float32)


def figure_mask(img):
    a = img.astype(np.float32)
    bgc = np.median(np.concatenate([a[:40].reshape(-1, 3), a[:, :40].reshape(-1, 3), a[:, -40:].reshape(-1, 3)]), axis=0)
    d = np.linalg.norm(a - bgc, axis=2)
    m = (d > 34).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    n, labl, stats, _ = cv2.connectedComponentsWithStats(m)
    if n > 1:
        big = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
        m = (labl == big).astype(np.uint8) * 255
    return m > 0


def diff_mask(ref, warped, thresh):
    d = np.linalg.norm(lab(warped) - lab(ref), axis=2)
    d = cv2.GaussianBlur(d, (0, 0), 1.5)
    return d > thresh


def clean(m, close=7, open_=3, min_area=200):
    m = m.astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((close, close), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((open_, open_), np.uint8))
    n, labl, stats, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] >= min_area:
            keep[labl == i] = 255
    return keep


def chroma(img):
    l = cv2.cvtColor(img, cv2.COLOR_RGB2LAB).astype(np.float32)
    return np.sqrt((l[..., 1] - 128) ** 2 + (l[..., 2] - 128) ** 2)


def beard_layer(ref, warped, lm):
    """The beards were painted light grey on warm skin: keep what lost its colour."""
    face_w = lm[16][0] - lm[0][0]
    zone = np.zeros(ref.shape[:2], np.uint8)
    cx = int((lm[2][0] + lm[14][0]) / 2)
    top = int(lm[33][1] - face_w * 0.06)
    cv2.ellipse(zone, (cx, top), (int(face_w * 0.56), int(face_w * 1.1)), 0, 0, 180, 255, -1)
    cw, cr = chroma(warped), chroma(ref)
    lw = lab(warped)[..., 0]
    loss = cr - cw
    a = np.clip((loss - 3) / 6, 0, 1) * np.clip((18 - cw) / 5, 0, 1) * (lw > 70)
    a[zone == 0] = 0
    a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.1)
    m = clean(a > 0.35, 5, 3, 120)
    a = a * (cv2.dilate(m, np.ones((7, 7), np.uint8)) > 0)
    g = cv2.cvtColor(warped, cv2.COLOR_RGB2GRAY).astype(np.float32)
    sel = a > 0.5
    hi = np.percentile(g[sel], 96) if sel.any() else 255
    g = np.clip(g / max(hi, 1) * 255, 0, 255).astype(np.uint8)
    return np.dstack([g, g, g, (np.clip(a, 0, 1) * 255).astype(np.uint8)])


def stubble_layer(ref, lm):
    """The stubble edit is too faint to lift out, so it is drawn: fine dots over the jaw, lip and chin."""
    face_w = lm[16][0] - lm[0][0]
    zone = np.zeros(ref.shape[:2], np.uint8)
    pts = [lm[i] for i in range(3, 14)] + [lm[54] + [0, -18], lm[33] + [0, 6], lm[48] + [0, -18]]
    cv2.fillPoly(zone, [np.array(pts, np.int32)], 255)
    cv2.fillPoly(zone, [lm[48:60].astype(np.int32)], 0)
    zone = cv2.GaussianBlur(zone.astype(np.float32) / 255, (0, 0), 9)
    rng = np.random.default_rng(7)
    n = rng.random(ref.shape[:2]).astype(np.float32)
    dots = np.clip((n - 0.55) / 0.45, 0, 1)
    dots = cv2.GaussianBlur(dots, (0, 0), 0.9)
    a = np.clip(dots * 1.6, 0, 1) * zone * 0.75
    g = np.full(ref.shape[:2], 235, np.uint8)
    return np.dstack([g, g, g, (a * 255).astype(np.uint8)])


def outfit_layer(ref, warped, lm):
    face_w = lm[16][0] - lm[0][0]
    chin = lm[8][1]
    shoulder = chin + face_w * 0.42
    H, W = ref.shape[:2]
    yy = np.arange(H)[:, None].repeat(W, 1)
    fig = figure_mask(warped)
    changed = diff_mask(ref, warped, 12)
    m = fig & ((yy > shoulder) | ((yy > chin - face_w * 0.05) & changed))
    keep = clean(m, 9, 3, 400)
    keep = cv2.erode(keep, np.ones((3, 3), np.uint8))
    a = cv2.GaussianBlur(keep.astype(np.float32) / 255, (0, 0), 1.3)
    return np.dstack([warped, (a * 255).astype(np.uint8)])


def to_canvas(rgba):
    x0, y0, x1, y1 = CROP
    im = Image.fromarray(rgba[y0:y1, x0:x1]).resize((OUT, OUT), Image.LANCZOS)
    a = np.array(im)
    ys, xs = np.nonzero(a[..., 3] > 6)
    bx0, by0 = max(0, xs.min() - 2), max(0, ys.min() - 2)
    bx1, by1 = min(OUT, xs.max() + 3), min(OUT, ys.max() + 3)
    return im.crop((bx0, by0, bx1, by1)), [int(bx0), int(by0), int(bx1 - bx0), int(by1 - by0)]


BEARDS = [("A08", "Stubble"), ("A09", "Short beard"), ("A10", "Long beard"), ("A11", "Goatee"), ("A12", "Moustache"), ("A13", "Braided beard")]
OUT_M = [("A14", "Peasant linen"), ("A15", "Leather armour"), ("A16", "Chain mail"), ("A17", "Velvet doublet"), ("A18", "Ranger's cloak"), ("A19", "Mage's robe")]
OUT_F = [("A20", "Peasant linen"), ("A21", "Leather armour"), ("A22", "Chain mail"), ("A23", "Velvet gown"), ("A24", "Ranger's cloak"), ("A25", "Mage's robe")]


def find(code):
    for fn in os.listdir(SRC):
        if fn.startswith(code):
            return os.path.join(SRC, fn)
    raise SystemExit("missing " + code)


refs = {s: load(os.path.join(REFS, f"REF_head_{s}.png")) for s in "mf"}
lms = {s: landmarks(refs[s]) for s in "mf"}
rects = {"m": {"beard": {}, "outfit": {}}, "f": {"beard": {}, "outfit": {}}}
for i, (code, _) in enumerate(BEARDS, 1):
    if i == 1:
        layer = stubble_layer(refs["m"], lms["m"])
    else:
        layer = beard_layer(refs["m"], align(load(find(code)), lms["m"]), lms["m"])
    im, r = to_canvas(layer)
    im.save(os.path.join(OUT_DIR, f"m_beard_{i}.png"), optimize=True)
    rects["m"]["beard"][i] = r
    print("beard", i, r)
L = ["-- Generated by tools/beards_outfits.py: creator beards (tinted to the hair colour) and outfits.",
     "-- Rectangles (x, y, w, h) on the 448 canvas.",
     "local M = {}",
     "M.BEARDS = { " + ", ".join('"%s"' % n for _, n in BEARDS) + " }",
     "M.RECT = {"]
for sex in "mf":
    if sex == "f":
        continue
    L.append("\t%s = {" % sex)
    for kind in ("beard",):
        L.append("\t\t%s = { %s }," % (kind, ", ".join("{ %d, %d, %d, %d }" % tuple(r) for _, r in sorted(rects[sex][kind].items()))))
    L.append("\t},")
L.append("}")
L.append("return M")
open(os.path.join(ROOT, "game", "face_wear.lua"), "w").write("\n".join(L) + "\n")

"""Creator accessories (art pack v4, Priority 4) from ChatGPT edits of the bald heads.

The edits come back reframed (1254 square, head lower), so each one is aligned to the
reference head by its face landmarks, then the accessory is the difference.
Opaque things (earrings, circlet, eyepatch) keep their painted colours; skin marks
(scar, freckles) become a multiply layer so they darken any skin tone.
Female edits are carried onto the male head by a landmark transform when no male
edit exists. Output: assets/face2/{m,f}_acc_<id>.png + game/face_acc.lua rectangles.

Usage: python3 tools/accessories.py <edits dir> <refs dir>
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


def load(p):
    return np.array(Image.open(p).convert("RGB"))


def landmarks(img):
    g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY)
    faces = DET(g, 1)
    assert faces, "no face found"
    f = max(faces, key=lambda r: r.width() * r.height())
    s = PRED(g, f)
    return np.array([[s.part(i).x, s.part(i).y] for i in range(68)], np.float32)


# eyes, brows, nose and jaw: stable under every accessory
KEY = list(range(0, 17)) + list(range(17, 27)) + list(range(27, 36)) + list(range(36, 48))


def align(img, lm_img, lm_ref, size=1024):
    M, _ = cv2.estimateAffinePartial2D(lm_img[KEY], lm_ref[KEY], method=cv2.LMEDS)
    return cv2.warpAffine(img, M, (size, size), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE), M


def region(lm, kind, shape):
    """Where each accessory may live, from the reference head's landmarks."""
    H, W = shape[:2]
    m = np.zeros((H, W), np.uint8)
    brow_y = lm[17:27, 1].min()
    jaw_l, jaw_r = lm[0], lm[16]
    face_w = jaw_r[0] - jaw_l[0]
    if kind == "circlet":
        cv2.rectangle(m, (int(jaw_l[0] - face_w * 0.25), int(brow_y - face_w * 0.95)), (int(jaw_r[0] + face_w * 0.25), int(brow_y - face_w * 0.05)), 255, -1)
    elif kind == "earrings":
        for p in (lm[2], lm[14]):
            side = -1 if p[0] < lm[30][0] else 1
            cx = int(p[0] + side * face_w * 0.10)
            cv2.rectangle(m, (cx - int(face_w * 0.14), int(p[1] - face_w * 0.05)), (cx + int(face_w * 0.14), int(p[1] + face_w * 0.32)), 255, -1)
    elif kind == "eyepatch":
        cv2.rectangle(m, (int(jaw_l[0] - face_w * 0.3), int(brow_y - face_w * 0.75)), (int(jaw_r[0] + face_w * 0.3), int(lm[29][1] + face_w * 0.05)), 255, -1)
    elif kind == "scar":
        for eye, brow in ((range(36, 42), range(17, 22)), (range(42, 48), range(22, 27))):
            pts = np.concatenate([lm[list(eye)], lm[list(brow)]])
            x0, y0 = pts.min(0); x1, y1 = pts.max(0)
            cv2.rectangle(m, (int(x0 - 25), int(y0 - 45)), (int(x1 + 25), int(y1 + 35)), 255, -1)
    elif kind == "freckles":
        pts = lm[[1, 2, 3, 31, 33, 35, 13, 14, 15, 28, 29]]
        hull = cv2.convexHull(pts.astype(np.int32))
        cv2.fillConvexPoly(m, hull, 255)
        m = cv2.erode(m, np.ones((9, 9), np.uint8))
    return m > 0


def lab(img):
    return cv2.cvtColor(img, cv2.COLOR_RGB2LAB).astype(np.float32)


def opaque_layer(ref, warped, zone, thresh, min_area):
    d = np.linalg.norm(lab(warped) - lab(ref), axis=2)
    d = cv2.GaussianBlur(d, (0, 0), 1.5)
    m = ((d > thresh) & zone).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, labl, stats, _ = cv2.connectedComponentsWithStats(m)
    keep = np.zeros_like(m)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] >= min_area:
            keep[labl == i] = 255
    keep = cv2.dilate(keep, np.ones((5, 5), np.uint8))
    a = cv2.GaussianBlur(keep.astype(np.float32) / 255, (0, 0), 1.6)
    return np.dstack([warped, (a * 255).astype(np.uint8)])


def mult_layer(ref, warped, zone, strength=1.0):
    """warped / ref luminance where darker: a multiply layer (white = untouched)."""
    r = cv2.GaussianBlur(ref.astype(np.float32), (0, 0), 1.0)
    w = cv2.GaussianBlur(warped.astype(np.float32), (0, 0), 1.0)
    # remove broad lighting differences between the two paintings
    lr = cv2.GaussianBlur(r, (0, 0), 18)
    lw = cv2.GaussianBlur(w, (0, 0), 18)
    ratio = (w / np.maximum(lw, 1)) / np.maximum(r / np.maximum(lr, 1), 1e-3)
    ratio = np.clip(ratio, 0.35, 1.0)
    lum = ratio.mean(axis=2, keepdims=True)
    tint = np.clip(ratio / np.maximum(lum, 1e-3), 0.8, 1.2)
    dark = 1 - (1 - lum) * strength
    dark[~zone] = 1.0
    dark = cv2.GaussianBlur(dark, (0, 0), 0.8)[..., None] if dark.ndim == 3 else cv2.GaussianBlur(dark, (0, 0), 0.8)[..., None]
    # ignore faint noise
    dark = np.where(dark > 0.93, 1.0, dark)
    rgb = np.clip(dark * tint, 0, 1)
    rgb = np.where(dark >= 1.0, 1.0, rgb)
    return np.dstack([(rgb * 255).astype(np.uint8), np.full(dark.shape[:2], 255, np.uint8)])


def freckle_layer(ref, warped, zone):
    """Freckles are small dark dots: keep dots the edit has and the reference lacks."""
    def hp(img):
        l = cv2.cvtColor(img, cv2.COLOR_RGB2LAB)[..., 0].astype(np.float32)
        return l - cv2.GaussianBlur(l, (0, 0), 4)
    d = hp(warped) - np.minimum(hp(ref), 0)
    dots = np.clip(-(d + 4) / 14, 0, 1)
    dots[~zone] = 0
    dots = cv2.GaussianBlur(dots, (0, 0), 0.7)
    dark = 1 - dots * 0.45
    tint = np.array([1.0, 0.93, 0.88])
    rgb = 1 - (1 - dark[..., None]) * (2 - tint)
    rgb = np.where(dark[..., None] > 0.985, 1.0, np.clip(rgb, 0, 1))
    return np.dstack([(rgb * 255).astype(np.uint8), np.full(dark.shape, 255, np.uint8)])


def scar_layer(lm):
    """No edit painted a usable scar, so it is drawn here: a pale-red line through the left brow and the cheek below."""
    canvas = np.ones((1024, 1024), np.float32)
    def stroke(a, b, w):
        m = np.zeros((1024, 1024), np.uint8)
        steps = 24
        for i in range(steps + 1):
            t = i / steps
            p = a + (b - a) * t
            r = max(1, int(w * (1 - abs(t - 0.5) * 1.2)))
            cv2.circle(m, (int(p[0]), int(p[1])), r, 255, -1)
        return cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.6)
    top = lm[19] + np.array([6, -40])
    above_eye = lm[37] + np.array([-4, -14])
    below_eye = lm[41] + np.array([-8, 16])
    cheek = lm[41] + np.array([-20, 58])
    s1, s2 = stroke(top, above_eye, 3.5), stroke(below_eye, cheek, 3)
    a = np.clip(s1 + s2, 0, 1)
    canvas = 1 - a * 0.42
    col = np.dstack([1 - a * 0.22, 1 - a * 0.38, 1 - a * 0.36])
    rgb = np.where(a[..., None] > 0.01, col, 1.0)
    return np.dstack([(np.clip(rgb, 0, 1) * 255).astype(np.uint8), np.full(a.shape, 255, np.uint8)])


def head_alpha(ref):
    """The head and shoulders, not the brown backdrop."""
    a = ref.astype(np.float32)
    bgc = np.median(np.concatenate([a[:40].reshape(-1, 3), a[:, :40].reshape(-1, 3), a[:, -40:].reshape(-1, 3)]), axis=0)
    d = np.linalg.norm(a - bgc, axis=2)
    m = (d > 38).astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    m = cv2.erode(m, np.ones((5, 5), np.uint8))
    return cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.5)


def to_canvas(rgba, white_bg=False):
    """1024 space -> OUT canvas crop, trimmed to its content. Returns (img, rect)."""
    x0, y0, x1, y1 = CROP
    im = Image.fromarray(rgba[y0:y1, x0:x1]).resize((OUT, OUT), Image.LANCZOS)
    a = np.array(im)
    if white_bg:
        live = a[..., :3].min(axis=2) < 250
    else:
        live = a[..., 3] > 6
    ys, xs = np.nonzero(live)
    if len(xs) == 0:
        return None, None
    bx0, by0 = max(0, xs.min() - 3), max(0, ys.min() - 3)
    bx1, by1 = min(OUT, xs.max() + 4), min(OUT, ys.max() + 4)
    return im.crop((bx0, by0, bx1, by1)), [int(bx0), int(by0), int(bx1 - bx0), int(by1 - by0)]


EDITS = {
    ("f", "earrings"): "Bald heroine with golden earrings.png",
    ("f", "circlet"): "Bald heroine with a silver circlet.png",
    ("f", "scar"): "Bald heroine with a subtle brow scar.png",      # unused: the edits show no scar
    ("f", "eyepatch"): "Bald woman with a black eyepatch.png",
    ("f", "freckles"): "Bald Woman with Subtle Freckles.png",
    ("m", "scar"): "Bald Portrait with a Brow Scar.png",
}
MULT = {"scar", "freckles"}
PARAMS = {"earrings": (22, 60), "circlet": (20, 300), "eyepatch": (24, 800)}

refs = {s: load(os.path.join(REFS, f"REF_head_{s}.png")) for s in "mf"}
ref_lm = {s: landmarks(refs[s]) for s in "mf"}
layers = {}   # (sex, id) -> rgba in that sex's 1024 space
for (sex, aid), fn in EDITS.items():
    img = load(os.path.join(SRC, fn))
    warped, _ = align(img, landmarks(img), ref_lm[sex])
    zone = region(ref_lm[sex], aid, warped.shape)
    if aid == "scar":
        continue
    if aid == "freckles":
        layers[(sex, aid)] = freckle_layer(refs[sex], warped, zone)
    else:
        th, area = PARAMS[aid]
        layers[(sex, aid)] = opaque_layer(refs[sex], warped, zone, th, area)

for sex in "mf":
    layers[(sex, "scar")] = scar_layer(ref_lm[sex])

# carry the female accessories onto the male head
F2M, _ = cv2.estimateAffinePartial2D(ref_lm["f"][KEY], ref_lm["m"][KEY], method=cv2.LMEDS)
for aid in ("earrings", "circlet", "eyepatch", "freckles"):
    if ("m", aid) in layers:
        continue
    src = layers[("f", aid)]
    border = (255, 255, 255, 255) if aid in MULT else (0, 0, 0, 0)
    moved = cv2.warpAffine(src, F2M, (1024, 1024), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=border)
    if aid not in MULT:
        # the male skull is a different shape: nothing may float off the head
        ha = head_alpha(refs["m"])
        moved[..., 3] = (moved[..., 3].astype(np.float32) * ha).astype(np.uint8)
    layers[("m", aid)] = moved

rects = {"m": {}, "f": {}}
for (sex, aid), rgba in sorted(layers.items()):
    im, rect = to_canvas(rgba, white_bg=aid in MULT)
    if im is None:
        print("empty layer", sex, aid)
        continue
    im.save(os.path.join(OUT_DIR, f"{sex}_acc_{aid}.png"), optimize=True)
    rects[sex][aid] = rect
    print(sex, aid, rect)

L = ["-- Generated by tools/accessories.py: creator accessories, rectangles (x, y, w, h) on the 448 canvas.",
     "-- mult = a multiply layer (skin marks that darken any skin tone).",
     "local M = {}",
     'M.LIST = { { id = "earrings", name = "Earrings" }, { id = "circlet", name = "Circlet" }, { id = "eyepatch", name = "Eyepatch" }, { id = "scar", name = "Brow scar", mult = true }, { id = "freckles", name = "Freckles", mult = true } }',
     "M.RECT = {"]
for sex in "mf":
    L.append("\t%s = {" % sex)
    for aid, r in sorted(rects[sex].items()):
        L.append("\t\t%s = { %d, %d, %d, %d }," % (aid, *r))
    L.append("\t},")
L.append("}")
L.append("return M")
open(os.path.join(ROOT, "game", "face_acc.lua"), "w").write("\n".join(L) + "\n")

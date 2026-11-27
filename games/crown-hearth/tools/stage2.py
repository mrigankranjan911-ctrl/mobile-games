# Stage 2: build recolourable layers (luminance + alpha) for skin, brows, lips, irises, tunic.
import numpy as np, json
from PIL import Image, ImageDraw, ImageFilter
D = "/home/claude/art/face/"
OUT = "/home/claude/mobile-games/games/crown-hearth/assets/face/"
import os; os.makedirs(OUT, exist_ok=True)
N = 384
meta = json.load(open(D + "meta.json"))
def poly_mask(points, blur=0, dilate=0):
    m = Image.new("L", (N * 4, N * 4), 0)
    ImageDraw.Draw(m).polygon([(x * 4, y * 4) for x, y in points], fill=255)
    m = m.resize((N, N), Image.LANCZOS)
    if dilate: m = m.filter(ImageFilter.MaxFilter(dilate * 2 + 1))
    if blur: m = m.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(m) / 255.0
def lum(a): return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11
def save_rgb_layer(name, rgb, alpha, norm=0.85):
    w = alpha > 0.3
    mean = rgb[w].mean(0) if w.any() else np.array([0.5, 0.5, 0.5])
    lumw = (mean * np.array([0.3, 0.59, 0.11])).sum()
    # keep each channel's variation, but normalise overall brightness and remove the base hue
    Ln = np.clip(rgb / np.maximum(mean, 1e-3) * norm, 0, 1)
    rgba = np.dstack([Ln, np.clip(alpha, 0, 1)])
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(OUT + name + ".png", optimize=True)

def save_layer(name, L, alpha, norm=0.75):
    w = alpha > 0.05
    mean = L[w].mean() if w.any() else 0.5
    Ln = np.clip(L / max(mean, 1e-3) * norm, 0, 1)
    rgba = np.dstack([Ln, Ln, Ln, np.clip(alpha, 0, 1)])
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(OUT + name + ".png", optimize=True)
info = {}
for name, m in meta.items():
    img = np.asarray(Image.open(D + name + "_base.png").convert("RGB")).astype(float) / 255
    P = np.array(m["pts"])
    Y, X = np.mgrid[0:N, 0:N]
    L = lum(img)
    # --- head segmentation with GrabCut seeded from landmarks
    import cv2
    from scipy import ndimage
    img8 = (img * 255).astype(np.uint8)
    gc = np.full((N, N), cv2.GC_PR_BGD, np.uint8)
    gc[:6, :] = gc[-6:, :] = gc[:, :6] = gc[:, -6:] = cv2.GC_BGD
    hull = cv2.convexHull(P[np.r_[0:17, 17:27]].astype(np.int32))
    cx_, cy_ = P[27]
    fw = P[16][0] - P[0][0]
    # probable head: ellipse over the skull
    cv2.ellipse(gc, (int(cx_), int(cy_ - fw * 0.1)), (int(fw * 0.62), int(fw * 0.85)), 0, 0, 360, cv2.GC_PR_FGD, -1)
    cv2.fillConvexPoly(gc, hull, cv2.GC_FGD)
    # forehead strip is definitely head
    cv2.rectangle(gc, (int(cx_ - fw * 0.25), int(cy_ - fw * 0.55)), (int(cx_ + fw * 0.25), int(cy_)), cv2.GC_FGD, -1)
    bgm, fgm = np.zeros((1, 65), np.float64), np.zeros((1, 65), np.float64)
    cv2.grabCut(img8, gc, None, bgm, fgm, 6, cv2.GC_INIT_WITH_MASK)
    head = (gc == cv2.GC_FGD) | (gc == cv2.GC_PR_FGD)
    chin_y = P[8][1]
    neck_limit = chin_y + (chin_y - P[27][1]) * 0.55
    # tunic colour: exclude it from skin
    sy = min(N - 6, int(neck_limit + 40))
    tun = img[sy - 4:sy + 4, N // 2 - 50:N // 2 + 50].reshape(-1, 3).mean(0)
    cheek = np.vstack([img[int(y) - 3:int(y) + 3, int(x) - 3:int(x) + 3].reshape(-1, 3) for x, y in [P[2] * 0.7 + P[30] * 0.3, P[14] * 0.7 + P[30] * 0.3, P[29]]])
    sk = cheek.mean(0)
    def cdist(c):
        ch = img / (img.sum(-1, keepdims=True) + 1e-4); cc = c / c.sum()
        return np.linalg.norm(ch - cc, axis=-1) + 0.35 * np.abs(L - lum(c[None, None, :])[0, 0])
    is_tunic = (cdist(tun) < cdist(sk)) & (Y > chin_y)
    keep = head & ~is_tunic & (Y < neck_limit + 120)
    lab, _ = ndimage.label(keep)
    keep = lab == lab[int(P[30][1]), int(P[30][0])]
    keep = ndimage.binary_closing(keep, iterations=2)
    keep = ndimage.binary_fill_holes(keep)
    skin = np.asarray(Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))) / 255.0
    # carve out features (they get their own layers / keep original)
    eyes = np.maximum(poly_mask(P[36:42], 1, 3), poly_mask(P[42:48], 1, 3))
    lips = poly_mask(P[48:60], 1.2, 1)
    def brow_poly(seg):
        up = seg + np.array([0, -7]); dn = seg + np.array([0, 5])
        return np.vstack([up, dn[::-1]])
    brows_zone = np.maximum(poly_mask(brow_poly(P[17:22]), 2), poly_mask(brow_poly(P[22:27]), 2))
    skin_L = L
    darkness = np.clip((np.median(L[keep]) - L) / 0.18, 0, 1)
    brows = brows_zone * (0.35 + 0.65 * darkness)
    skin_layer = skin * (1 - eyes) * (1 - lips) * (1 - brows_zone * 0.7)
    save_rgb_layer(name + "_skin", img, skin_layer)
    save_layer(name + "_brow", L, brows)
    save_layer(name + "_lip", L, lips)
    # --- iris: darkest region inside each eye, as a soft disc
    iris = np.zeros((N, N))
    for seg in (P[36:42], P[42:48]):
        em = poly_mask(seg, 0, 0)
        cx, cy = seg[:, 0].mean(), seg[:, 1].mean()
        w = seg[:, 0].max() - seg[:, 0].min()
        r = w * 0.2
        disc = np.clip(1 - (np.sqrt((X - cx) ** 2 + (Y - cy) ** 2) - r) / 1.5, 0, 1)
        iris = np.maximum(iris, disc * np.clip(em * 1.6, 0, 1))
    save_layer(name + "_iris", L, iris * 0.9, 0.45)
    # --- tunic: light linen below the chin, connected to the bottom edge, not skin
    bgL = np.median(L[:40, :40])
    tL = lum(tun[None, None, :])[0, 0]
    thr = bgL + (tL - bgL) * 0.22
    sm = np.zeros((N, N), bool)
    y_start = int(chin_y - 10)
    for x in range(N):
        col_skin = keep[:, x]; colL = L[:, x]
        y = y_start
        while y < N and (col_skin[y] or colL[y] < thr): y += 1
        if y < N - 2: sm[y:, x] = True
    sm &= ~keep
    sm = ndimage.binary_opening(sm, iterations=2)
    shirt = np.asarray(Image.fromarray((sm * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0))) / 255.0 * (1 - skin)
    save_layer(name + "_shirt", L, shirt)
    # --- scalp cap: hair-coloured layer under every hairstyle so partings never show bare skin
    top_y = int(np.argmax(keep[:, int(P[27][0]) - 3:int(P[27][0]) + 4].any(1)))
    brow_y = min(P[19][1], P[24][1])
    sw_rows = np.where(keep.any(1))[0]
    hl_c = top_y + (brow_y - top_y) * 0.40          # hairline at the centre of the forehead
    hl_s = brow_y - (brow_y - top_y) * 0.05          # lower at the temples
    skull_cols = np.where(keep[int(top_y + (brow_y - top_y) * 0.5)])[0]
    hw = max(10, (skull_cols.max() - skull_cols.min()) / 2) if len(skull_cols) else 60
    cxs = P[27][0]
    t = np.clip(np.abs(X - cxs) / hw, 0, 1)
    line = hl_c + (hl_s - hl_c) * t ** 2
    cap = (Y < line) & keep
    cap = np.asarray(Image.fromarray((cap * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))) / 255.0 * keep
    # hair-like streaks: noise stretched along the direction of combing (down and outwards)
    rng = np.random.default_rng(abs(hash(name)) % 2**32)
    nz = rng.random((N // 8, N * 2))
    streak = np.asarray(Image.fromarray((nz * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)).astype(float) / 255
    shade = 0.75 + 0.25 * (1 - np.clip((Y - top_y) / max(1, line.mean() - top_y), 0, 1))
    Lcap = np.clip((0.55 + 0.45 * streak) * shade, 0, 1)
    save_layer(name + "_cap", Lcap, cap, 0.72)
    # --- face region: drawn back over long hair so it falls behind the face
    top_y = int(np.argmax(keep[:, int(P[27][0]) - 3:int(P[27][0]) + 4].any(1)))
    brow_y = min(P[19][1], P[24][1])
    fy = top_y + (brow_y - top_y) * 0.2
    face_poly = list(map(tuple, P[0:17])) + [(P[16][0] + 2, P[16][1] - 4), (P[26][0] + 4, fy + 10), (P[24][0], fy), (P[19][0], fy), (P[17][0] - 4, fy + 10), (P[0][0] - 2, P[0][1] - 4)]
    order = list(map(tuple, P[0:17]))
    top_arc = [(P[16][0], P[16][1] - (P[16][1] - fy) * 0.5), (P[26][0] + 2, fy + 8), (P[24][0], fy), (P[19][0], fy), (P[17][0] - 2, fy + 8), (P[0][0], P[0][1] - (P[0][1] - fy) * 0.5)]
    face = poly_mask(order + top_arc, 4, 0) * keep
    face = face * np.clip((Y - (line - 2)) / 5, 0, 1)   # stop at the hairline, where the scalp layer takes over
    rgba = np.dstack([img, face])
    Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT + name + "_face.png", optimize=True)
    save_rgb_layer(name + "_skinface", img, skin_layer * face)
    Image.fromarray((img * 255).astype(np.uint8)).save(OUT + name + ".jpg", quality=90)
    # skull metrics for hair fitting
    cols = keep[:, int(P[27][0]) - 3:int(P[27][0]) + 4].any(1)
    top = int(np.argmax(cols))
    ref_y = int(top + (P[19][1] - top) * 0.35)
    row = np.where(keep[ref_y])[0]
    info[name] = {"top": top, "w": int(row.max() - row.min()), "cx": float((row.max() + row.min()) / 2),
                  "brow": float(min(P[19][1], P[24][1])), "jaw_w": float(P[16][0] - P[0][0])}
    print(name, info[name])
json.dump(info, open(D + "skull.json", "w"))

"""Bring Nyx's images for The Gentleman into the game (art pack v1, chats 1 and 2).
Usage: python3 tools/import_nyx.py <zip or folder> [...]   (from the game folder)
  gent_<id>_sheet      4 x 2 photos: 1-3 public (not used yet), 4-8 private -> <id>_u1 .. u5
  gent_<id>_portraits  left = mid-career -> <id>_m, right = at the top -> <id>_t   (chat 2 names them gent_<id>)
  gent_start_<n>       two women at their starting ages -> <id>_p
Also writes game/pic_index.lua, so the game knows who has which portraits and photos."""
import io, os, re, sys, zipfile
import numpy as np, cv2
O, T = "assets/women/", "assets/women_t/"
STARTS = {1: ("adaeze", "zanele"), 2: ("yulan", "seoyeon"), 3: ("nell", "astrid"), 4: ("luana", "marisol"), 5: ("paloma", "colette")}
# house rule: sheer lace is fine; no nudity and nothing explicit showing through. A number keeps that fraction of the photo's
# height; 0 leaves the photo out until it's redone.
CROP = {"seoyeon_u2": 0.74, "yulan_u5": 0.80}

def trim(t):
    g = cv2.cvtColor(t, cv2.COLOR_BGR2GRAY).astype(np.float32); h, w = g.shape; m = 14
    dc, dr = g.mean(0) < 14, g.mean(1) < 14; l = r = u = b = 0
    while l < m and dc[l]: l += 1
    while r < m and dc[w - 1 - r]: r += 1
    while u < m and dr[u]: u += 1
    while b < m and dr[h - 1 - b]: b += 1
    return t[u + 2:h - b - 2, l + 2:w - r - 2]
def cells(im, cols, rows):
    H, W = im.shape[:2]; g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32)
    def cut(p, c, s): lo = c - s; return lo + int(np.argmin(p[lo:c + s]))
    xs = [0] + [cut(g.mean(0), round(W * i / cols), 14) for i in range(1, cols)] + [W]
    ys = [0] + [cut(g.mean(1), round(H * i / rows), 14) for i in range(1, rows)] + [H]
    return [trim(im[ys[r]:ys[r + 1], xs[c]:xs[c + 1]]) for r in range(rows) for c in range(cols)]
def save(im, name):
    k = CROP.get(name, 1)
    if k == 0:
        for d in (O, T):
            if os.path.exists(d + name + ".jpg"): os.remove(d + name + ".jpg")
        return print("left out:", name)
    im = im[:int(im.shape[0] * k)]
    s = 768 / im.shape[1]
    if s > 1.05:      # a small tile: enlarge, sharpen a touch, fine grain
        im = cv2.resize(im, None, fx=s, fy=s, interpolation=cv2.INTER_LANCZOS4)
        im = cv2.addWeighted(im, 1.3, cv2.GaussianBlur(im, (0, 0), 1.3), -0.3, 0)
        g = np.random.default_rng(5).normal(0, 2.6, im.shape[:2])[..., None]; im = np.clip(im + g, 0, 255).astype(np.uint8)
    cv2.imwrite(O + name + ".jpg", im, [cv2.IMWRITE_JPEG_QUALITY, 85])
    cv2.imwrite(T + name + ".jpg", cv2.resize(im, (400, round(im.shape[0] * 400 / im.shape[1])), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_JPEG_QUALITY, 82])
def handle(name, data):
    b = os.path.basename(name).lower(); m = re.match(r"gent_(.+)\.(png|jpe?g|webp)$", b)
    if not m or "__macosx" in name.lower(): return
    k = m.group(1); im = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
    if k.startswith("start_"):
        for w, t in zip(STARTS[int(k[6:])], cells(im, 2, 1)): save(t, w + "_p")
    elif k.endswith("_sheet"):
        for i, t in enumerate(cells(im, 4, 2)[3:]): save(t, k[:-6] + "_u%d" % (i + 1))
    else:
        for s, t in zip("mt", cells(im, 2, 1)): save(t, k.replace("_portraits", "") + "_" + s)
    print("in:", b)
for p in sys.argv[1:]:
    if zipfile.is_zipfile(p):
        with zipfile.ZipFile(p) as z: [handle(n, z.read(n)) for n in z.namelist()]
    elif os.path.isdir(p): [handle(f, open(os.path.join(p, f), "rb").read()) for f in sorted(os.listdir(p))]
have = {f[:-4] for f in os.listdir(O)}
ids = re.findall(r'\{ id = "(\w+)", art', open("game/women.lua").read())
row = lambda i: "\t%s = { %s }," % (i, ", ".join("%s = true" % s for s in ("m", "t", "u1", "u2", "u3", "u4", "u5") if i + "_" + s in have))
open("game/pic_index.lua", "w").write("-- written by tools/import_nyx.py: which portraits (m mid-career, t at the top) and private photos each woman has\nreturn {\n" + "\n".join(map(row, ids)) + "\n}\n")

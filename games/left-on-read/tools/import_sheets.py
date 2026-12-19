"""Bring Nyx's photo sheets into the game.
Usage: python3 -I tools/import_sheets.py <zip, folder or image files> [...]

A sheet is one image of one woman: 8 vertical photos in 4 columns x 2 rows, read left to right, top row first.
Photos 1-3 are her profile (p1-p3); 4-8 are the private ones she sends you (u1-u5).
The file name must contain her number, like lor_w07.png or w07 sheet.png.

For each sheet: finds the gutters between photos (falls back to an even split), trims the borders,
enlarges each photo to about 1024 px tall with a gentle sharpen, and writes assets/women/wNN_p1.jpg ... wNN_u5.jpg,
replacing whatever that woman had before. Single photos named like w07_u3.png are imported as they are.
Also writes a contact sheet of everything imported to /tmp/lor_import_check.jpg, to look over."""
import io, os, re, sys, zipfile
import numpy as np
import cv2

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "women")
SLOTS = ["p1", "p2", "p3", "u1", "u2", "u3", "u4", "u5"]
SINGLE = re.compile(r"(w\d{2,3})[_-]?(p[1-3]|u[1-5])\.(png|jpe?g|webp)$", re.I)
SHEET = re.compile(r"w(\d{2,3})(?!\d)", re.I)
EXT = re.compile(r"\.(png|jpe?g|webp)$", re.I)
LONG = 1024
WOMEN = 129


def decode(data):
    im = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
    if im is None:
        raise ValueError("not an image")
    return im


def finish(tile):
    """Enlarge to about LONG px on the long edge, sharpen gently, save-ready."""
    h, w = tile.shape[:2]
    k = LONG / max(h, w)
    if k > 1.02:
        tile = cv2.resize(tile, (round(w * k), round(h * k)), interpolation=cv2.INTER_LANCZOS4)
        blur = cv2.GaussianBlur(tile, (0, 0), 1.2)
        tile = cv2.addWeighted(tile, 1.45, blur, -0.45, 0)       # unsharp mask
    elif k < 1:
        tile = cv2.resize(tile, (round(w * k), round(h * k)), interpolation=cv2.INTER_AREA)
    return tile


NATURAL = False      # --natural: for photos that have been through an AI edit already


def finish_natural(tile):
    """(1.10.2) For sheets that have already been through an AI edit: enlarge without sharpening, calm the fake
    micro-texture, take the edge off the warm cast, and add fine grain so it reads as a phone photo."""
    h, w = tile.shape[:2]
    k = LONG / max(h, w)
    if abs(k - 1) > 0.02:
        tile = cv2.resize(tile, (round(w * k), round(h * k)), interpolation=cv2.INTER_LANCZOS4 if k > 1 else cv2.INTER_AREA)
    tile = cv2.bilateralFilter(tile, 7, 22, 5)
    hsv = cv2.cvtColor(tile, cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[:, :, 1] *= 0.93
    tile = cv2.cvtColor(np.clip(hsv, 0, 255).astype(np.uint8), cv2.COLOR_HSV2BGR)
    rng = np.random.default_rng(len(tile.tobytes()) % 99991)
    g = rng.normal(0, 4.0, tile.shape[:2]).astype(np.float32)
    g = cv2.GaussianBlur(g, (0, 0), 0.7)
    tile = np.clip(tile.astype(np.float32) + g[:, :, None], 0, 255).astype(np.uint8)
    return tile


def save(name, im):
    cv2.imwrite(os.path.join(OUT, name + ".jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 82])


def best_cut(profile, centre, span):
    """The gutter near `centre`: the line whose pixels vary least (a plain border), within +-span."""
    lo, hi = max(1, centre - span), min(len(profile) - 2, centre + span)
    seg = profile[lo:hi]
    return lo + int(np.argmin(seg))


def split(im, cols=4, rows=2):
    g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype(np.float32)
    H, W = g.shape
    colv = g.std(axis=0)            # a gutter column is one flat colour top to bottom
    rowv = g.std(axis=1)
    xs = [0] + [best_cut(colv, round(W * i / cols), round(W * 0.06)) for i in range(1, cols)] + [W]
    ys = [0] + [best_cut(rowv, round(H * i / rows), round(H * 0.08)) for i in range(1, rows)] + [H]
    tiles = []
    for r in range(rows):
        for c in range(cols):
            t = im[ys[r]:ys[r + 1], xs[c]:xs[c + 1]]
            tiles.append(trim(t))
    return tiles


def trim(t):
    """Cut off flat border bands (gutters, frame) round a tile."""
    g = cv2.cvtColor(t, cv2.COLOR_BGR2GRAY).astype(np.float32)
    h, w = g.shape
    flat_c = g.std(axis=0) < 6
    flat_r = g.std(axis=1) < 6
    l, r, tp, b = 0, w, 0, h
    mw, mh = max(3, w // 30), max(3, h // 30)     # a gutter is thin; a plain backdrop in the photo is not
    while l < mw and flat_c[l]: l += 1
    while r > w - mw and flat_c[r - 1]: r -= 1
    while tp < mh and flat_r[tp]: tp += 1
    while b > h - mh and flat_r[b - 1]: b -= 1
    m = 2      # a hair more, for soft edges
    return t[min(tp + m, h - 1):max(b - m, 1), min(l + m, w - 1):max(r - m, 1)]


def import_sheet(num, data, done):
    im = decode(data)
    tiles = split(im)
    wid = f"w{num:02d}"
    for f in os.listdir(OUT):
        if f.startswith(wid + "_") and f.endswith(".jpg"):
            os.remove(os.path.join(OUT, f))
    for slot, t in zip(SLOTS, tiles):
        save(f"{wid}_{slot}", (finish_natural if NATURAL else finish)(t))
    th, tw = tiles[0].shape[:2]
    print(f"{wid}: sheet {im.shape[1]}x{im.shape[0]} -> 8 photos (~{tw}x{th} each before enlarging)")
    done.append(wid)


def handle(name, data, done):
    base = os.path.basename(name)
    if not EXT.search(base):
        return
    m = SINGLE.search(base)
    if m:
        save(m.group(1).lower() + "_" + m.group(2).lower(), (finish_natural if NATURAL else finish)(decode(data)))
        done.append(m.group(1).lower())
        return
    m = SHEET.search(base)
    if m and 1 <= int(m.group(1)) <= WOMEN:
        import_sheet(int(m.group(1)), data, done)


def contact(wids):
    if not wids:
        return
    rows = []
    for wid in sorted(set(wids)):
        cells = []
        for s in SLOTS:
            p = os.path.join(OUT, f"{wid}_{s}.jpg")
            t = cv2.imread(p) if os.path.exists(p) else np.zeros((10, 10, 3), np.uint8)
            cells.append(cv2.resize(t, (150, 200), interpolation=cv2.INTER_AREA))
        row = np.hstack(cells)
        cv2.putText(row, wid, (6, 22), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
        rows.append(row)
    cv2.imwrite("/tmp/lor_import_check.jpg", np.vstack(rows), [cv2.IMWRITE_JPEG_QUALITY, 82])


def main(paths):
    global NATURAL
    if "--natural" in paths:
        NATURAL = True
        paths = [x for x in paths if x != "--natural"]
    os.makedirs(OUT, exist_ok=True)
    done = []
    for p in paths:
        if zipfile.is_zipfile(p):
            with zipfile.ZipFile(p) as z:
                for n in z.namelist():
                    handle(n, z.read(n), done)
        elif os.path.isdir(p):
            for dp, _, fs in os.walk(p):
                for f in sorted(fs):
                    handle(f, open(os.path.join(dp, f), "rb").read(), done)
        else:
            handle(p, open(p, "rb").read(), done)
    contact(done)
    have = {f[:-4] for f in os.listdir(OUT) if f.endswith(".jpg")}
    full = [i for i in range(1, WOMEN + 1) if all(f"w{i:02d}_{s}" in have for s in SLOTS)]
    size = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".jpg"))
    print(f"imported for {len(set(done))} women; {len(full)} of {WOMEN} complete; {len(have)} photos ({size / 1e6:.1f} MB)")
    open(os.path.join(ROOT, "game", "photo_index.lua"), "w").write(
        "-- written by tools/import_sheets.py: women whose 8 photos are in the game\nreturn { "
        + ", ".join(f"w{i:02d} = true" for i in full) + " }\n")
    missing = [f"w{i:02d}" for i in range(1, WOMEN + 1) if i not in full]
    if missing:
        print("not complete yet:", " ".join(missing))
    print("check the cuts: /tmp/lor_import_check.jpg")
    # (1.5) refresh the small copies used by lists and tiles
    import subprocess
    subprocess.run([sys.executable, "-I", os.path.join(os.path.dirname(os.path.abspath(__file__)), "make_thumbs.py"), os.path.dirname(os.path.dirname(os.path.abspath(__file__)))])


if __name__ == "__main__":
    main(sys.argv[1:])

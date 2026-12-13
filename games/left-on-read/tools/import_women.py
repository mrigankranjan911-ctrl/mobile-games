"""Bring ChatGPT's photos into the game.
Usage: python3 tools/import_women.py <zip or folder> [...]
Finds files named like w07_b3.png (any case, png/jpg/webp, anywhere inside), and writes
assets/women/w07_b3.jpg with the long edge at most 1152 px (enough for 2x zoom on a phone, small enough
to keep 500 photos near 50 MB). Prints what's still missing."""
import io, os, re, sys, zipfile
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "women")
SLOTS = ["n1", "n2", "n3", "b1", "b2", "b3", "l1", "l2", "l3", "l4"]
PAT = re.compile(r"(w\d{2})[_-]?(n[1-3]|b[1-3]|l[1-4])\.(png|jpe?g|webp)$", re.I)
LONG = 1152


def save(name, data):
    im = Image.open(io.BytesIO(data)).convert("RGB")
    w, h = im.size
    k = min(1.0, LONG / max(w, h))
    if k < 1:
        im = im.resize((round(w * k), round(h * k)), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".jpg"), quality=80, optimize=False, progressive=False)


def main(paths):
    os.makedirs(OUT, exist_ok=True)
    done = 0
    for p in paths:
        if zipfile.is_zipfile(p):
            with zipfile.ZipFile(p) as z:
                for n in z.namelist():
                    m = PAT.search(os.path.basename(n))
                    if m:
                        save(m.group(1).lower() + "_" + m.group(2).lower(), z.read(n)); done += 1
        else:
            for dp, _, fs in os.walk(p):
                for f in fs:
                    m = PAT.search(f)
                    if m:
                        save(m.group(1).lower() + "_" + m.group(2).lower(), open(os.path.join(dp, f), "rb").read()); done += 1
    have = {f[:-4] for f in os.listdir(OUT) if f.endswith(".jpg")}
    missing = [f"w{i:02d}_{s}" for i in range(1, 51) for s in SLOTS if f"w{i:02d}_{s}" not in have]
    size = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".jpg"))
    print(f"imported {done}; {len(have)} of 500 in the game ({size / 1e6:.1f} MB); missing {len(missing)}")
    if missing:
        print("missing:", " ".join(missing[:60]) + (" ..." if len(missing) > 60 else ""))


if __name__ == "__main__":
    main(sys.argv[1:])

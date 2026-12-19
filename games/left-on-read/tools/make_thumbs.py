"""Small copies of every woman's photo (1.5): lists, grids and tiles load these instead of the full photo,
about a tenth of the graphics memory each. Usage: python3 tools/make_thumbs.py [game dir]"""
import glob, os, sys
from PIL import Image
g = sys.argv[1] if len(sys.argv) > 1 else "."
src, dst = os.path.join(g, "assets/women"), os.path.join(g, "assets/women_t")
os.makedirs(dst, exist_ok=True)
n = 0
for f in sorted(glob.glob(os.path.join(src, "*.jpg"))):
    out = os.path.join(dst, os.path.basename(f))
    if os.path.exists(out) and os.path.getmtime(out) >= os.path.getmtime(f):
        continue
    im = Image.open(f).convert("RGB")
    im.thumbnail((420, 420), Image.LANCZOS)
    im.save(out, "JPEG", quality=76)
    n += 1
print(n, "thumbnails written to", dst)

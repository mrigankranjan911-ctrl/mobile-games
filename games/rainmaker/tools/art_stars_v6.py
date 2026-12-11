"""Art pack v6 (owner, 11 Dec 2026): 32 young actresses, 19-24 by their faces. Cuts the four 4x2
sheets newcomers_01..04.png into star_f_49..80.jpg, in sheet order (Hindi film, South and other
Indian, American and British, the rest of the world). Who each is lives in game/stars_data.lua.
Run once: python3 tools/art_stars_v6.py <dir with the sheets>"""
import os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
src = sys.argv[1]
out = os.path.join(ROOT, "assets/portraits")
n = 48
for k in range(1, 5):
    im = Image.open(os.path.join(src, "newcomers_%02d.png" % k)).convert("RGB")
    cw, ch = im.width / 4, im.height / 2
    for i in range(8):
        c, r = i % 4, i // 4
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        s = min(cell.size)
        y0 = min(8, cell.height - s)
        face = cell.crop(((cell.width - s) // 2, y0, (cell.width - s) // 2 + s, y0 + s)).resize((320, 320), Image.LANCZOS)
        n += 1
        face.save(os.path.join(out, "star_f_%02d.jpg" % n), quality=84, optimize=True)
print(n - 48, "actresses")

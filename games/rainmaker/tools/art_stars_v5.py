"""Art pack v5 film superstars: cut the nine 4x2 sheets stars_01..09.png into portraits
star_f_01..48.jpg (actresses) and star_m_01..22.jpg (actors). Who each face is (stage name,
background, apparent age read face by face, top row = established) lives in game/stars_data.lua.
The sheets came back with Europe as sheet 3 and America as sheet 4; two near-duplicate actors
are dropped (sheet 7 cell 8, sheet 9 cell 7). Run once: python3 tools/art_stars_v5.py <dir>"""
import os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
ORDER_F = ["stars_01", "stars_02", "stars_04", "stars_03", "stars_05", "stars_06"]  # India x2, America, Europe, East Asia, rest
ORDER_M = ["stars_07", "stars_08", "stars_09"]
DROP = {("stars_07", 7), ("stars_09", 6)}
src = sys.argv[1]
out = os.path.join(ROOT, "assets/portraits")

def cut(sheet):
    im = Image.open(os.path.join(src, sheet + ".png")).convert("RGB")
    cw, ch = im.width / 4, im.height / 2
    for i in range(8):
        if (sheet, i) in DROP:
            continue
        c, r = i % 4, i // 4
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        s = min(cell.size)
        y0 = min(8, cell.height - s)
        yield cell.crop(((cell.width - s) // 2, y0, (cell.width - s) // 2 + s, y0 + s)).resize((320, 320), Image.LANCZOS)

n = 0
for sh in ORDER_F:
    for face in cut(sh):
        n += 1
        face.save(os.path.join(out, "star_f_%02d.jpg" % n), quality=84, optimize=True)
m = 0
for sh in ORDER_M:
    for face in cut(sh):
        m += 1
        face.save(os.path.join(out, "star_m_%02d.jpg" % m), quality=84, optimize=True)
print(n, "actresses,", m, "actors")

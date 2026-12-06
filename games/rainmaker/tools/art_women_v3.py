"""Art pack v3: cut the 4x2 sheets <city>_<1..5>.png into portraits w_<city>_55..94.jpg and
append each face's ethnicity, age and tier (tools/women_v3_annotations.py, read face by face)
to game/women_data.lua. Run once: python3 tools/art_women_v3.py <dir with the 40 sheets>"""
import os, sys, re
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from women_v3_annotations import A, FILES

ROOT = os.path.join(os.path.dirname(__file__), "..")
BASE = 54
src = sys.argv[1]
data_path = os.path.join(ROOT, "game/women_data.lua")
data = open(data_path).read()
for city, fname in FILES.items():
    rows = [r.split("|") for r in A[city].strip().split("\n")]
    add = []
    for k in range(5):
        im = Image.open(os.path.join(src, "%s_%d.png" % (fname, k + 1))).convert("RGB")
        cw, ch = im.width / 4, im.height / 2
        for i in range(8):
            c, r = i % 4, i // 4
            cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
            s = min(cell.size)
            y0 = min(8, cell.height - s)
            cell = cell.crop(((cell.width - s) // 2, y0, (cell.width - s) // 2 + s, y0 + s)).resize((320, 320), Image.LANCZOS)
            n = BASE + k * 8 + i + 1
            cell.save(os.path.join(ROOT, "assets/portraits", "w_%s_%02d.jpg" % (city, n)), quality=84, optimize=True)
            eth, age, tier = rows[k][i].split()
            add.append('{ "%s", %s, %s }' % (eth, age, tier))
    # append to the city's list (once)
    m = re.search(r"(\t%s = \{\n\t\t)(.*?)(\n\t\})" % city, data, re.S)
    assert m, city
    body = m.group(2)
    if body.count("{") > BASE:
        print(city, "already has the v3 women"); continue
    data = data[:m.start(2)] + body + ",\n\t\t-- art pack v3 (4x2 sheets): eth, age, tier\n\t\t" + ", ".join(add) + data[m.end(2):]
open(data_path, "w").write(data)
print("done")

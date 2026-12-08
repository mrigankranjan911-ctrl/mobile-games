"""Art pack v4 celebrities: cut the 4x2 sheets celeb_<city>.png into portraits w_<city>_95..102.jpg
and append each face's ethnicity, apparent age (read face by face) and tier 4 (celebrity) to
game/women_data.lua. Run once: python3 tools/art_celebs_v4.py <dir with the 8 sheets>"""
import os, sys, re
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
BASE = 94
FILES = { "delhi": "delhi", "mumbai": "mumbai", "bengaluru": "bengaluru", "sanfrancisco": "san_francisco",
          "losangeles": "los_angeles", "newyork": "new_york", "london": "london", "melbourne": "melbourne" }
A = {
    "delhi": "punjabi 28|delhi 27|kashmiri 26|himachali 37|northeast 30|bengali 31|punjabi 32|kashmiri 38",
    "mumbai": "marathi 32|gujarati 27|parsi 34|sindhi 31|goan 36|tamil 31|expat 37|sindhi 38",
    "bengaluru": "kannada 25|kodava 28|tamil 24|telugu 30|malayali 29|konkani 33|kannada 38|telugu 39",
    "sanfrancisco": "white 30|chinese 26|korean 24|indian_am 32|latina 31|mixed 30|japanese 38|white 38",
    "losangeles": "latina 32|white 28|black 25|korean 33|filipina 30|armenian 32|mixed 38|latina 39",
    "newyork": "italian 27|black 25|puertorican 28|jewish 34|slavic 30|chinese 29|mixed 36|italian 38",
    "london": "english 27|irish 29|british_indian 27|black_uk 33|french 32|italian 35|mixed 38|english 39",
    "melbourne": "anglo 29|greek 32|italian 26|chinese 30|lebanese 36|mixed 34|anglo 38|mixed 39",
}
src = sys.argv[1]
data_path = os.path.join(ROOT, "game/women_data.lua")
data = open(data_path).read()
for city, fname in FILES.items():
    faces = A[city].split("|")
    im = Image.open(os.path.join(src, "celeb_%s.png" % fname)).convert("RGB")
    cw, ch = im.width / 4, im.height / 2
    add = []
    for i in range(8):
        c, r = i % 4, i // 4
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        s = min(cell.size)
        y0 = min(8, cell.height - s)
        cell = cell.crop(((cell.width - s) // 2, y0, (cell.width - s) // 2 + s, y0 + s)).resize((320, 320), Image.LANCZOS)
        cell.save(os.path.join(ROOT, "assets/portraits", "w_%s_%02d.jpg" % (city, BASE + i + 1)), quality=84, optimize=True)
        eth, age = faces[i].split()
        add.append('{ "%s", %s, 4 }' % (eth, age))
    m = re.search(r"(\t%s = \{\n\t\t)(.*?)(\n\t\})" % city, data, re.S)
    assert m, city
    body = m.group(2)
    if body.count("{") > BASE:
        print(city, "already has the celebrities"); continue
    data = data[:m.start(2)] + body + ",\n\t\t-- art pack v4 celebrities (4x2 sheet): eth, age, tier 4\n\t\t" + ", ".join(add) + data[m.end(2):]
open(data_path, "w").write(data)
print("done")

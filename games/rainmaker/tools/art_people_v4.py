"""Art pack v4 people: cut sheet_01..20 (4x2 grids) into portraits p4_<sheet>_<n>.jpg and append each
face's category, sex, ethnicity and apparent age (read face by face) to game/portraits.lua.
Run once: python3 tools/art_people_v4.py <dir with the 20 sheets>"""
import os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
# sheet: (category for the whole sheet, or per cell), then 8 faces "sex eth age"
S = {
 1: ("v4_eng_young", "m marathi 27|m tamil 28|m marathi 26|m delhi 27|m kashmiri 30|f bengali 27|f marathi 26|f marathi 27"),
 2: ("v4_eng_senior", "m malayali 45|m bengali 38|m bihari 48|m gujarati 40|m kannada 44|f marathi 38|f gujarati 38|f delhi 44"),
 3: ("v4_eng_senior", "m marathi 40|m tamil 37|m tamil 50|m bengali 40|m delhi 38|f marathi 39|f tamil 40|f delhi 38"),
 4: ("v4_pm", "m gujarati 32|m marathi 33|m malayali 30|m kannada 45|f marathi 30|f malayali 29|f kannada 30|f bengali 36"),
 5: ("v4_sales", "m marathi 32|m bengali 38|m marathi 34|m telugu 45|m gujarati 30|f malayali 34|f marathi 33|f marathi 38"),
 6: ("v4_csm", "m marathi 31|m tamil 35|m punjabi 40|m gujarati 30|f marathi 32|f bengali 36|f kannada 34|f gujarati 33"),
 7: ("v4_ops", "m marathi 34|m tamil 36|m telugu 29|m malayali 40|f punjabi 36|f marathi 34|f gujarati 37|f tamil 33"),
 8: ("v4_us", "m white 45|m black 42|m latina 42|m chinese 40|m indian_am 40|f white 36|f black 46|f latina 38"),
 9: ("v4_uk", "m english 40|m scottish 36|m french 48|m italian 50|m anglo 36|f greek 38|f british_indian 42|f english 44"),
 10: ("v4_exec_in", "m punjabi 52|m bengali 55|m marwari 55|m delhi 58|m malayali 52|f tamil 50|f marathi 54|f delhi 50"),
 11: (["v4_exec_gl"] * 4 + ["v4_cos"] * 4, "m white 55|f white 50|m english 56|f british_indian 48|m gujarati 28|f marathi 28|m delhi 35|f punjabi 34"),
 12: ("v4_client_delhi", "m sikh 55|m delhi 58|m marwari 50|m delhi 62|m punjabi 48|f punjabi 45|f bengali 48|f kashmiri 50"),
 13: ("v4_client_mumbai", "m gujarati 58|m marathi 46|m parsi 62|m goan 47|m sindhi 56|f marathi 46|f parsi 44|f tamil 50"),
 14: ("v4_client_bengaluru", "m kannada 56|m tamil 48|m kodava 55|m telugu 52|m malayali 52|f kannada 44|f malayali 48|f delhi 45"),
 15: ("v4_client_sanfrancisco", "m white 58|m chinese 48|m indian_am 50|m korean 55|m latina 52|f black 50|f chinese 42|f indian_am 48"),
 16: ("v4_client_losangeles", "m armenian 60|m latina 48|m black 56|m korean 58|m persian 55|f persian 44|f filipina 46|f armenian 45"),
 17: ("v4_client_newyork", "m italian 58|m irish 62|m jewish 50|m black 56|m chinese 48|f italian 50|f chinese 42|f black 55"),
 18: ("v4_client_london", "m english 52|m scottish 50|m british_pakistani 50|m french 58|m black_uk 56|f british_indian 44|f german 48|f french 50"),
 19: ("v4_client_melbourne", "m anglo 58|m greek 52|m chinese 52|m italian 50|m indian 52|f anglo 50|f chinese 45|f greek 50"),
 20: ("v4_si", "m indian 52|m white 56|m german 48|m english 54|m japanese 56|f indian 48|f white 48|f anglo 46"),
}
src = sys.argv[1]
rows = []
for n, (cat, faces) in sorted(S.items()):
    im = Image.open(os.path.join(src, "sheet_%02d.png" % n)).convert("RGB")
    cw, ch = im.width / 4, im.height / 2
    for i, f in enumerate(faces.split("|")):
        c, r = i % 4, i // 4
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        s = min(cell.size)
        y0 = min(6, cell.height - s)
        cell = cell.crop(((cell.width - s) // 2, y0, (cell.width - s) // 2 + s, y0 + s)).resize((256, 256), Image.LANCZOS)
        pid = "p4_%02d_%d" % (n, i + 1)
        cell.save(os.path.join(ROOT, "assets/portraits", pid + ".jpg"), quality=84, optimize=True)
        sex, eth, age = f.split()
        k = cat[i] if isinstance(cat, list) else cat
        rows.append('\t{ id = "%s", cat = "%s", sex = "%s", eth = "%s", age = %s },' % (pid, k, sex, eth, age))
p = os.path.join(ROOT, "game/portraits.lua")
data = open(p).read()
if "p4_01_1" in data:
    print("already added"); sys.exit(0)
i = data.rstrip().rindex("}")
data = data[:i] + "\t-- art pack v4 people (4x2 sheets): office staff, leaders, chiefs of staff, client executives, SI heads\n" + "\n".join(rows) + "\n" + data[i:]
open(p, "w").write(data)
print("added", len(rows))

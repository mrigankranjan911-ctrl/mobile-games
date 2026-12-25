"""Brings Nyx's pictures in. Usage: python3 tools/import_nyx.py <folder of pictures> [more folders]   (needs Pillow, and opencv-python-headless below version 5)
takht_<id>: landscape, left half = court, right half = private -> assets/women/<id>_c.jpg, <id>_p.jpg, and <id>_t.jpg, a small one round her face
takht_privates_NN: new private pictures of two women, in the order of tools/privates.txt
takht_men_NN: two people, left and right, in the order of tools/men.txt -> assets/men/<id>.jpg
takht_place_<name>: portrait -> assets/scenes/<name>.jpg. Then it writes game/pic_index.lua and drops the miniatures that have been replaced."""
import sys, os, re, glob, numpy as np, cv2
from PIL import Image
ids = [l.split("|")[0] for l in open("tools/women.txt") if l[0] != "#"]; men = [l.split("|")[0] for l in open("tools/men.txt") if l.strip()]; places = [l.split("|")[0] for l in open("tools/places.txt") if l.strip()]
D = cv2.CascadeClassifier(cv2.data.haarcascades + "haarcascade_frontalface_default.xml") if hasattr(cv2, "CascadeClassifier") else None
# where the face is, as centre x, centre y, height (fractions of the court half), when the detector can't find it
FACE = {}
if os.path.exists("tools/faces.txt"):
    for l in open("tools/faces.txt"): k, *v = l.split(); FACE[k] = tuple(map(float, v))
def halves(im):
    """the black gutter needn't be in the middle: find the dark upright stripe"""
    a = np.asarray(im.convert("L")).astype(int); w, h = im.size; hi = np.percentile(a, 97, axis=0); lo = int(w * .3); mid = lo + int(np.argmin(hi[lo:int(w * .7)])); l = r = mid
    while l > 1 and hi[l - 1] < 26: l -= 1
    while r < w - 2 and hi[r + 1] < 26: r += 1
    assert hi[mid] < 40, "no gutter"
    return im.crop((6, 6, l - 2, h - 6)), im.crop((r + 3, 6, w - 6, h - 6))
def fit(im, w, h, q, path, top=.2):
    s = max(w / im.width, h / im.height); im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS); x = (im.width - w) // 2; y = int((im.height - h) * top); im.crop((x, y, x + w, y + h)).save(path, quality=q)
def keep(im, path):    # the whole half, uncropped
    h = 720; im.resize((round(im.width * h / im.height), h), Image.LANCZOS).save(path, quality=72, progressive=True)
missed = []
def thumb(im, n):
    f = FACE.get(n)
    if not f and D is not None:
        g = np.asarray(im.convert("L")); r = [b for b in D.detectMultiScale(g, 1.05, 6, minSize=(70, 70)) if b[1] + b[3] / 2 < im.height * .5]
        if r: x, y, w, h = max(r, key=lambda b: b[2]); f = ((x + w / 2) / im.width, (y + h / 2) / im.height, h / im.height)
    if not f: missed.append(n); f = (.5, .18, .16)
    W = min(im.width, f[2] * im.height * 2.5); H = W * 7 / 6; x = min(max(0, f[0] * im.width - W / 2), im.width - W); y = min(max(0, f[1] * im.height - H * .42), im.height - H); im.crop((int(x), int(y), int(x + W), int(y + H))).resize((360, 420), Image.LANCZOS).save("assets/women/%s_t.jpg" % n, quality=68, progressive=True)
bad = []
for d in sys.argv[1:]:
    for f in sorted(glob.glob(os.path.join(d, "**", "*"), recursive=True)):
        n = re.sub(r"[ ()]+\d*$", "", os.path.splitext(os.path.basename(f))[0].lower())
        if not f.lower().endswith((".png", ".jpg", ".jpeg", ".webp")) or not n.startswith("takht_"): continue
        n = n[6:]; im = Image.open(f).convert("RGB")
        if n in ids: a, b = halves(im); keep(a, "assets/women/%s_c.jpg" % n); keep(b, "assets/women/%s_p.jpg" % n); thumb(a, n)
        elif n.startswith("privates_"): i = int(n[9:]) - 1; q = open("tools/privates.txt").read().split(); a, b = halves(im); keep(a, "assets/women/%s_p.jpg" % q[i * 2]); keep(b, "assets/women/%s_p.jpg" % q[i * 2 + 1])
        elif n.startswith("men_"): i = int(n[4:]) - 1; a, b = halves(im); fit(a, 480, 560, 85, "assets/men/%s.jpg" % men[i * 2], 0); fit(b, 480, 560, 85, "assets/men/%s.jpg" % men[i * 2 + 1], 0)
        elif n.startswith("court_"): i = int(n[6:]) - 1; q = open("tools/court.txt").read().split("\n")[1].split(); a, b = halves(im); fit(a, 480, 560, 74, "assets/men/%s.jpg" % q[i * 2], 0); fit(b, 480, 560, 74, "assets/men/%s.jpg" % q[i * 2 + 1], 0)
        elif n.startswith("scenes_"): i = int(n[7:]) - 1; q = open("tools/scenes2.txt").read().split("\n")[1].split(); a, b = halves(im); fit(a, 720, 1080, 76, "assets/scenes/%s.jpg" % q[i * 2]); fit(b, 720, 1080, 76, "assets/scenes/%s.jpg" % q[i * 2 + 1])
        elif n.startswith("items_"):    # a 4 x 3 grid of pieces of the wardrobe, left to right, top to bottom
            i = int(n[6:]) - 1; q = open("tools/items.txt").read().split("\n")[1].split(); cw, ch = im.width / 4, im.height / 3
            for k in range(12):
                j = i * 12 + k
                if j >= len(q): break
                cx, cy = (k % 4 + .5) * cw, (k // 4 + .5) * ch; s = min(cw, ch) * .9
                im.crop((int(cx - s / 2), int(cy - s / 2), int(cx + s / 2), int(cy + s / 2))).resize((200, 200), Image.LANCZOS).save("assets/items/%s.jpg" % q[j], quality=74, progressive=True)
        elif n.startswith("place_") and n[6:] in places: fit(im, 720, 1080, 76, "assets/scenes/%s.jpg" % n[6:])
        else: bad.append(f)
sc = open("tools/scenes2.txt").read().split("\n")[1].split(); old = "village rajmahal agra throne jharokha zenana battle crowning monument bazaar river prison".split()
inst = dict(l.split("=") for l in "act_debate=mushaira act_groom=morning act_gossip=zenana act_read=schoolroom c_march=road c_return=agra c_submit=darbar c_winter=khyber c_mines=siege kashmir=river pirpanjal=battle shalimar=river qamargha=hunt tiger=hunt hawking=river chowk=bazaar horsefair=bazaar darbar=throne accounts=throne holi=zenana diwali=agra eid=bazaar nauroz=throne minabazaar=zenana weighing=throne dussehra=agra basant=bazaar teej=zenana kumbh=village rathyatra=bazaar durgapuja=village chhath=village jubilee=throne wedding=bazaar drums=jharokha fireworks=agra elephantfight=agra hunt=village polo=village kites=village mushaira=zenana mehfil=zenana sonepur=village flood=river akhara=village dacoits=village patna=river muslin=bazaar pirates=river sundarbans=river boatrace=river hooghly=rajmahal comet=jharokha famine=village embassy=throne surat=river caravanserai=bazaar siege=battle monsoon=zenana bolan=village ravines=dacoits bateshwar=river bhangarh=siege kitchen=zenana mint=accounts road=caravanserai khyber=battle morning=jharokha hakim=zenana schoolroom=zenana hillfort=siege b_deccan=hillfort b_ahom=river b_arakan=river b_maratha=hillfort b_persia=battle b_firangi=battle".split())
have = old + [n for n in sc if os.path.exists("assets/scenes/%s.jpg" % n)]
open("game/scene_index.lua", "w").write("-- Generated by tools/import_nyx.py: the painted scenes, and what stands in for one that isn't painted yet\nreturn { have = { " + ", ".join("%s = true" % n for n in have) + " },\n\tinstead = { " + ", ".join('%s = "%s"' % kv for kv in inst.items()) + " } }\n")
o = ["-- Generated by tools/import_nyx.py: which painted portraits exist (c = court, p = private).", "return {"]
for i in ids:
    c, p = (os.path.exists("assets/women/%s_%s.jpg" % (i, k)) for k in "cp")
    if c or p: o.append("\t%s = { %s }," % (i, ", ".join(k + " = true" for k, v in (("c", c), ("p", p)) if v)))
    if c and os.path.exists("assets/women/%s_m.jpg" % i): os.remove("assets/women/%s_m.jpg" % i)
open("game/pic_index.lua", "w").write("\n".join(o + ["}"]) + "\n"); print("women painted:", len(o) - 2, "of", len(ids)); print("no face found (add to tools/faces.txt):", missed); print("not recognised:", bad) if bad else None
cq = open("tools/court.txt").read().split("\n")[1].split(); open("game/court_pics.lua", "w").write("-- Generated by tools/import_nyx.py: courtiers whose portraits are painted\nreturn { " + ", ".join("%s = true" % c for c in cq if os.path.exists("assets/men/%s.jpg" % c)) + " }\n")
it = open("tools/items.txt").read().split("\n")[1].split(); open("game/item_pics.lua", "w").write("-- Generated by tools/import_nyx.py: pieces of the wardrobe that are painted\nreturn { " + ", ".join("%s = true" % c for c in it if os.path.exists("assets/items/%s.jpg" % c)) + " }\n")

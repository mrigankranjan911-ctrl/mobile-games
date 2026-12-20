"""Bring in the cast from the earlier games (our own generated photos) and make small copies.
Usage: python3 tools/import_art.py   (run from the game folder; reads ../left-on-read and ../rainmaker)"""
import re, os, sys
from PIL import Image, ImageFilter
import numpy as np
L, R = "../left-on-read/assets/women/", "../rainmaker/assets/portraits/"
O, T = "assets/women/", "assets/women_t/"
src = open("game/women.lua").read()
def save(im, name):
    im = im.convert("RGB"); im.save(O + name + ".jpg", quality=84)
    w = 400; im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(T + name + ".jpg", quality=82)
def natural(im):
    """a small source enlarged: soft, with fine grain rather than fake detail"""
    a = np.asarray(im).astype(np.float32); rng = np.random.default_rng(4)
    g = rng.normal(0, 3.2, a.shape[:2])[..., None]
    return Image.fromarray(np.clip(a + g, 0, 255).astype(np.uint8))
n = 0
for wid, art, solo, p in re.findall(r'id = "(\w+)", art = "(\w+)",( solo = true,)?(?: p = "(p\d)",)?', src):
    if art == "nyx": continue      # these come from tools/import_nyx.py
    if solo:
        im = Image.open(R + art + ".jpg").convert("RGB"); s = im.width
        im = im.crop((int(s * .125), 0, int(s * .875), s)).resize((768, 1024), Image.BICUBIC).filter(ImageFilter.UnsharpMask(3, 60, 2))
        save(natural(im), wid + "_p"); n += 1
    else:
        save(Image.open(L + art + "_" + p + ".jpg"), wid + "_p"); n += 1
        for k in range(1, 6): save(Image.open(L + art + "_u%d.jpg" % k), wid + "_u%d" % k); n += 1
for pid, art, kind in re.findall(r'id = "(\w+)", art = "(\w+)", k = "(\w+)"', open("game/people.lua").read()):
    if kind == "man":
        im = Image.open(R + art + ".jpg").convert("RGB"); im.resize((320, 320), Image.LANCZOS).save("assets/men/" + pid + ".jpg", quality=88)
    else:
        save(Image.open(L + art + "_p1.jpg"), pid + "_p"); save(Image.open(L + art + "_u2.jpg"), pid + "_u1"); n += 2
for pid, art in re.findall(r'id = "(\w+)", art = "(w\d+)"', open("game/data.lua").read()):
    save(Image.open(L + art + "_p1.jpg"), pid + "_p"); n += 1
    save(Image.open(L + art + "_u2.jpg"), pid + "_u1"); n += 1
save(Image.open(L + "w127_p1.jpg"), "vane_p"); n += 1
print(n, "photos")

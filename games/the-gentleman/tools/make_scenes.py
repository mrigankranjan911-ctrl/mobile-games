"""The Gentleman's own art, drawn in code (ours, CC0): six homes, the title, and the Devil himself in layers.
Usage: python3 tools/make_scenes.py   (from the game folder)"""
import cairocffi as cairo, math, random, numpy as np, os
from PIL import Image, ImageFilter
OUT = "assets/scenes/"; W, H = 720, 620
def surf(w=W, h=H):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)
def img(s):
    a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(s.get_height(), s.get_stride() // 4, 4)[..., [2, 1, 0, 3]].copy().astype(np.float32)
    al = a[..., 3:4] / 255; a[..., :3] = np.where(al > 0, a[..., :3] / np.maximum(al, 1e-4), 0)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
def hexc(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def sky(c, a, b, m=None, w=W, h=H):
    g = cairo.LinearGradient(0, 0, 0, h); g.add_color_stop_rgb(0, *hexc(a))
    if m: g.add_color_stop_rgb(.55, *hexc(m))
    g.add_color_stop_rgb(1, *hexc(b)); c.set_source(g); c.paint()
def glow(c, x, y, r, col, a=.6):
    g = cairo.RadialGradient(x, y, 0, x, y, r); g.add_color_stop_rgba(0, *hexc(col), a); g.add_color_stop_rgba(.4, *hexc(col), a * .35); g.add_color_stop_rgba(1, *hexc(col), 0)
    c.set_source(g); c.arc(x, y, r, 0, 7); c.fill()
def poly(c, pts, col, a=1):
    c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]; c.close_path(); c.set_source_rgba(*hexc(col), a); c.fill()
def rect(c, x, y, w, h, col, a=1): c.rectangle(x, y, w, h); c.set_source_rgba(*hexc(col), a); c.fill()
def stars(c, n, hmax, seed=1, w=W):
    r = random.Random(seed)
    for _ in range(n): c.arc(r.uniform(0, w), r.uniform(0, hmax), r.uniform(.5, 1.5), 0, 7); c.set_source_rgba(1, .95, .85, r.uniform(.2, .8)); c.fill()
def moon(c, x, y, r): glow(c, x, y, r * 5, "ffd9a8", .35); c.arc(x, y, r, 0, 7); c.set_source_rgb(*hexc("ffe9c9")); c.fill()
def towers(c, y, col, seed, lo, hi, win=None, p=.25, w=W):
    r = random.Random(seed); x = -10
    while x < w:
        bw = r.randint(34, 78); bh = r.randint(lo, hi); rect(c, x, y - bh, bw, bh + 400, col)
        if win:
            for yy in range(int(y - bh + 10), int(y), 15):
                for xx in range(int(x + 7), int(x + bw - 8), 12):
                    if r.random() < p: rect(c, xx, yy, 5, 7, win, r.uniform(.35, .95))
        x += bw + r.randint(0, 5)
def man(c, x, y, h, col="060408"):
    """a distant gentleman with a hat, standing at (x, y = feet)"""
    c.save(); c.translate(x, y); s = h / 100; c.scale(s, s); c.set_source_rgb(*hexc(col))
    c.arc(0, -88, 7, 0, 7); c.fill(); c.rectangle(-13, -94, 26, 2.6); c.fill(); c.move_to(-8, -94); c.line_to(-7, -104); c.curve_to(-3, -107, 3, -107, 7, -104); c.line_to(8, -94); c.fill()
    c.move_to(-5, -82); c.curve_to(-17, -78, -16, -60, -15, -30); c.line_to(-11, -8); c.line_to(11, -8); c.line_to(15, -30); c.curve_to(16, -60, 17, -78, 5, -82); c.fill()
    c.rectangle(-7, -10, 5, 10); c.rectangle(2, -10, 5, 10); c.fill(); c.restore()
def finish(s, name, vign=.55, w=W, h=H):
    im = img(s).convert("RGB"); bl = im.filter(ImageFilter.GaussianBlur(14)); a = np.asarray(im).astype(np.float32); b = np.asarray(bl).astype(np.float32)
    a = 255 - (255 - a) * (255 - np.clip(b - 60, 0, 255) * .55) / 255
    yy, xx = np.mgrid[0:h, 0:w]; v = 1 - vign * np.clip(((xx / w - .5) ** 2 * 1.5 + (yy / h - .45) ** 2 * 1.3), 0, .8); a *= v[..., None]
    a += np.random.default_rng(2).normal(0, 3.5, (h, w))[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + name + ".jpg", quality=90)

# nightclub: an alley, a red door, a blue sign
s, c = surf(); sky(c, "0a0610", "1a0a18"); towers(c, 260, "0d0814", 3, 60, 240, "ff9a4a", .06)
poly(c, [(0, 0), (190, 120), (190, 520), (0, 620)], "150b17"); poly(c, [(720, 0), (530, 120), (530, 520), (720, 620)], "120916")
for i in range(9):
    for k in range(7): rect(c, 8 + k * 26 + (i % 2) * 12, 150 + i * 42, 22, 1.5, "2a1828", .7)
rect(c, 190, 110, 340, 420, "1b0e1c"); poly(c, [(0, 620), (190, 520), (530, 520), (720, 620)], "0e0712")
glow(c, 360, 420, 300, "ff2d3d", .6); rect(c, 300, 290, 120, 232, "3a0710"); rect(c, 308, 298, 104, 224, "b3172a"); rect(c, 352, 298, 14, 224, "ffb070", .9)
glow(c, 360, 205, 220, "ff3a56", .55); c.set_line_width(7); c.set_source_rgb(*hexc("ffd0d8"))
c.arc(360, 205, 46, .35, 2.8); c.stroke(); c.move_to(316, 190); c.curve_to(300, 165, 306, 145, 322, 136); c.stroke(); c.move_to(404, 190); c.curve_to(420, 165, 414, 145, 398, 136); c.stroke()
poly(c, [(300, 522), (420, 522), (520, 620), (200, 620)], "ff3345", .28); poly(c, [(352, 522), (366, 522), (392, 620), (330, 620)], "ffb070", .5)
man(c, 470, 566, 190); finish(s, "club")
# house by the sea
s, c = surf(); sky(c, "0a1020", "2a3048", "18203a"); stars(c, 140, 330, 5); moon(c, 170, 140, 30)
rect(c, 0, 390, 720, 240, "101a2c")
r = random.Random(4)
for i in range(120):
    y = 394 + (i / 120) ** 1.5 * 220; ww = r.uniform(10, 60) * (1 + (y - 390) / 120); x = 170 + r.gauss(0, 26 + (y - 390) * .35); rect(c, x - ww / 2, y, ww, 2, "ffe2b8", r.uniform(.1, .55))
poly(c, [(330, 430), (430, 372), (560, 350), (720, 338), (720, 620), (560, 620), (470, 540), (400, 500)], "0b0c16")
glow(c, 575, 290, 190, "ff9b4a", .5); rect(c, 480, 262, 200, 92, "0d0d18"); poly(c, [(466, 264), (530, 206), (640, 206), (694, 264)], "08080f"); rect(c, 640, 180, 18, 40, "08080f")
for x in (500, 552, 620): rect(c, x, 284, 32, 40, "ffb765"); rect(c, x + 15, 284, 2, 40, "0d0d18"); rect(c, x, 303, 32, 2, "0d0d18")
man(c, 410, 432, 92); finish(s, "sea")
# penthouse
s, c = surf(); sky(c, "0b0a18", "4a1f2c", "1f1428"); stars(c, 60, 160, 8); towers(c, 430, "1b1325", 11, 90, 250, "ffb35c", .22); towers(c, 520, "110c19", 12, 120, 300, "ffce8a", .33)
for x in (0, 236, 478, 714): rect(c, x, 0, 8, 520, "07050b")
rect(c, 0, 0, 720, 14, "07050b"); rect(c, 0, 506, 720, 114, "0a0710"); rect(c, 0, 500, 720, 7, "140d1a")
poly(c, [(40, 620), (60, 520), (290, 520), (310, 620)], "160c16"); rect(c, 60, 470, 230, 60, "1d0f1b"); glow(c, 610, 470, 150, "ffa75a", .55); rect(c, 606, 420, 8, 100, "05040a"); poly(c, [(580, 424), (640, 424), (628, 386), (592, 386)], "ffc27a")
man(c, 400, 512, 250); finish(s, "hotel")
# old chapel
s, c = surf(); sky(c, "0c0a12", "140c14"); poly(c, [(60, 620), (60, 250), (360, 10), (660, 250), (660, 620)], "17101a")
glow(c, 360, 250, 330, "ff5a3a", .5); cols = ["d63a2a", "ffb03a", "7a2fd0", "2a7ad6", "ff6a3a", "c02050"]
cx, cy = 360, 215
for ring, (r0, r1, n) in enumerate(((14, 46, 8), (52, 92, 14), (98, 128, 22))):
    for k in range(n):
        a0, a1 = k / n * 6.283 + .04, (k + 1) / n * 6.283 - .04
        c.arc(cx, cy, r1, a0, a1); c.arc_negative(cx, cy, r0, a1, a0); c.close_path(); c.set_source_rgba(*hexc(cols[(k * 2 + ring) % 6]), .95); c.fill()
for sx in (-1, 1):
    for k in range(3):
        x = 360 + sx * (170 + k * 58); hh = 190 - k * 34; c.move_to(x - 15, 520); c.line_to(x - 15, 520 - hh); c.arc(x, 520 - hh, 15, math.pi, 0); c.line_to(x + 15, 520); c.close_path(); c.set_source_rgba(*hexc("b8402f"), .55 - k * .13); c.fill()
for k in range(5):
    y = 470 + k * 34; w = 150 + k * 44; rect(c, 330 - w, y, w - 20, 16, "0a0710"); rect(c, 410, y, w - 20, 16, "0a0710")
poly(c, [(336, 460), (404, 460), (470, 620), (250, 620)], "5a1420", .75); rect(c, 300, 420, 120, 44, "0a0710")
for x in (312, 336, 384, 408): rect(c, x, 400, 5, 22, "e8dcc8"); glow(c, x + 2, 396, 26, "ffc060", .9)
man(c, 360, 540, 150); finish(s, "chapel")
# members' club
s, c = surf(); sky(c, "160c0c", "0d0708"); rect(c, 0, 0, 720, 470, "2a1512")
for x in range(0, 720, 120): rect(c, x + 8, 20, 104, 250, "341a15"); rect(c, x + 16, 28, 88, 234, "281310")
r = random.Random(9)
for sh in range(3):
    x = 12
    while x < 190: w = r.randint(8, 17); hh = r.randint(52, 72); rect(c, x, 110 + sh * 88 - hh + 72, w - 2, hh, r.choice(["6a2a1c", "3c4a34", "7a5a2a", "43303e", "8a3a2a", "2c3a4c"])); x += w
    rect(c, 8, 182 + sh * 88, 190, 7, "160a08")
glow(c, 590, 380, 280, "ff7a2a", .75); rect(c, 500, 300, 190, 180, "120807"); rect(c, 486, 284, 218, 20, "3d2018"); rect(c, 520, 324, 150, 156, "060303")
for k in range(16):
    x = 534 + k * 8; hh = 40 + 48 * abs(math.sin(k * 1.7)); c.move_to(x - 9, 476); c.curve_to(x - 11, 460, x + 2, 456, x, 476 - hh); c.curve_to(x + 8, 458, x + 13, 462, x + 10, 476); c.set_source_rgba(*hexc(["ff8a2a", "ffc04a", "ff4a1a"][k % 3]), .75); c.fill()
rect(c, 262, 60, 170, 210, "b88a3a"); rect(c, 272, 70, 150, 190, "140a0c"); man(c, 347, 262, 170, "3a1c18"); rect(c, 0, 470, 720, 150, "1a0c0b"); poly(c, [(120, 620), (200, 500), (620, 500), (720, 620)], "4a1418")
c.move_to(280, 600); c.line_to(280, 400); c.curve_to(280, 360, 330, 350, 380, 350); c.curve_to(440, 350, 470, 365, 470, 400); c.line_to(470, 600); c.close_path(); c.set_source_rgb(*hexc("3a0f12")); c.fill()
c.move_to(262, 610); c.line_to(262, 478); c.curve_to(262, 455, 306, 455, 306, 478); c.line_to(306, 520); c.line_to(446, 520); c.line_to(446, 478); c.curve_to(446, 455, 490, 455, 490, 478); c.line_to(490, 610); c.close_path(); c.set_source_rgb(*hexc("571a1c")); c.fill()
finish(s, "members", .5)
# above the bakery
s, c = surf(); sky(c, "1a1830", "7a3a34", "3a2440"); stars(c, 40, 140, 3); towers(c, 250, "20182e", 21, 20, 110)
rect(c, 110, 120, 500, 420, "2a1b26"); poly(c, [(90, 124), (170, 50), (550, 50), (630, 124)], "160e1a"); rect(c, 0, 540, 720, 80, "130c15")
for x in (160, 300, 440): rect(c, x, 160, 84, 118, "130b14")
glow(c, 342, 220, 130, "ffb050", .6); rect(c, 306, 166, 72, 106, "ffbf6a"); rect(c, 340, 166, 4, 106, "2a1b26"); man(c, 342, 276, 92)
glow(c, 360, 430, 330, "ff9a3a", .55); rect(c, 140, 344, 440, 190, "1a0f16"); rect(c, 156, 372, 270, 130, "ffc46a"); rect(c, 452, 372, 106, 162, "8a3a24"); rect(c, 464, 384, 82, 80, "ffcf80")
for k in range(7): poly(c, [(140 + k * 63, 330), (203 + k * 63, 330), (203 + k * 63, 366), (140 + k * 63, 366)], "b8402f" if k % 2 == 0 else "eadfc8")
for k in range(9): c.save(); c.translate(182 + (k % 5) * 52 + (k > 4) * 24, 430 + (k > 4) * 46); c.scale(1.6, .9); c.arc(0, 0, 13, 0, 7); c.restore(); c.set_source_rgb(*hexc(["a85a24", "c8782e", "8a4418"][k % 3])); c.fill()
poly(c, [(156, 540), (560, 540), (640, 620), (80, 620)], "ffa44a", .2); finish(s, "bakery")
# title: a long coat on a wet street, and a shadow that's wrong
TW, TH = 800, 1500
s, c = surf(TW, TH); sky(c, "08060c", "1c0a10", "2c0f16", TW, TH); stars(c, 120, 400, 6, TW); moon(c, 590, 250, 54)
towers(c, 800, "160a12", 31, 160, 420, "ff8a4a", .06, TW); towers(c, 900, "0e070c", 32, 120, 360, "ffa65a", .09, TW); rect(c, 0, 880, TW, 700, "0c060a")
glow(c, 400, 930, 520, "ff3a2a", .5)
r = random.Random(6)
for i in range(150):
    y = 900 + (i / 150) ** 1.4 * 560; ww = r.uniform(10, 90); rect(c, 400 + r.gauss(0, 120 + (y - 900) * .3) - ww / 2, y, ww, 2.5, r.choice(["ff5a3a", "ffb070", "ff3a4a"]), r.uniform(.05, .35))
# the shadow, stretched towards you, with horns
c.save(); c.translate(400, 960); c.set_source_rgba(.02, .005, .01, .93)
c.move_to(-34, 0); c.curve_to(-70, 130, -84, 250, -56, 330); c.curve_to(-74, 360, -66, 392, -44, 408); c.curve_to(-84, 440, -92, 486, -70, 532); c.curve_to(-52, 486, -32, 452, -8, 436); c.line_to(8, 436); c.curve_to(32, 452, 52, 486, 70, 532); c.curve_to(92, 486, 84, 440, 44, 408); c.curve_to(66, 392, 74, 360, 60, 330); c.curve_to(84, 250, 70, 130, 34, 0); c.close_path(); c.fill(); c.restore()
man(c, 400, 968, 330, "050306"); finish(s, "title", .7, TW, TH)

# ---------------------------------------------------------------- the Devil: clothes, hats, eyes (layers, 480 x 520)
DW, DH = 480, 520; D = "assets/scenes/"
def fig(): return surf(DW, DH)
def rim(im, col, dx=-5, dy=-3, a=.95):
    al = np.asarray(im)[..., 3].astype(np.float32) / 255; sh = np.roll(np.roll(al, dx * -1, 1), dy * -1, 0); edge = np.clip(al - sh, 0, 1)
    edge = np.asarray(Image.fromarray((edge * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32) / 255
    o = np.asarray(im).astype(np.float32); o[..., :3] = o[..., :3] * (1 - edge[..., None] * a) + np.array(hexc(col)) * 255 * edge[..., None] * a
    return Image.fromarray(o.astype(np.uint8), "RGBA")
def head(c):
    c.move_to(204, 268); c.line_to(204, 320); c.line_to(276, 320); c.line_to(276, 268); c.set_source_rgb(*hexc("120a0d")); c.fill()
    c.move_to(240, 92); c.curve_to(296, 92, 310, 140, 306, 190); c.curve_to(303, 240, 276, 284, 240, 286); c.curve_to(204, 284, 177, 240, 174, 190); c.curve_to(170, 140, 184, 92, 240, 92); c.close_path()
    g = cairo.LinearGradient(174, 0, 306, 0); g.add_color_stop_rgb(0, *hexc("3a2224")); g.add_color_stop_rgb(.35, *hexc("170d10")); g.add_color_stop_rgb(1, *hexc("080507")); c.set_source(g); c.fill()
    c.move_to(172, 182); c.curve_to(160, 110, 196, 72, 244, 72); c.curve_to(300, 72, 322, 116, 308, 182); c.curve_to(304, 140, 280, 124, 236, 128); c.curve_to(196, 130, 180, 146, 172, 182); c.set_source_rgb(*hexc("0a0608")); c.fill()
def body(c, col, hi):
    c.move_to(36, 520); c.curve_to(40, 400, 80, 350, 168, 326); c.curve_to(200, 316, 204, 300, 206, 296); c.line_to(274, 296); c.curve_to(276, 300, 280, 316, 312, 326); c.curve_to(400, 350, 440, 400, 444, 520); c.close_path()
    g = cairo.LinearGradient(36, 0, 444, 0); g.add_color_stop_rgb(0, *hexc(hi)); g.add_color_stop_rgb(.4, *hexc(col)); g.add_color_stop_rgb(1, *hexc("060407")); c.set_source(g); c.fill()
def vee(c, col, w=44, b=470): poly(c, [(240 - w, 306), (240 + w, 306), (240, b)], col)
def lapel(c, col, w=46, b=476):
    poly(c, [(240 - w, 304), (240 - w - 34, 340), (240 - w - 12, 372), (240 - w - 24, 388), (236, b + 20), (240, b)], col); poly(c, [(240 + w, 304), (240 + w + 34, 340), (240 + w + 12, 372), (240 + w + 24, 388), (244, b + 20), (240, b)], "0c080c")
def clothes(name, fn, rimc="ff6a3a"):
    s, c = fig(); fn(c); s2, c2 = fig(); head(c2); im = img(s); im.alpha_composite(img(s2)) if name != "cassock" else None
    if name == "cassock": h = img(s2); h.alpha_composite(im); im = h
    rim(im, rimc).save(D + "d_" + name + ".png")
def tie(c):
    body(c, "0f0b12", "2a2028"); vee(c, "e9dfd2"); [(c.arc(240, y, 4, 0, 7), c.set_source_rgb(*hexc("120a0d")), c.fill()) for y in (372, 404, 436)]
    lapel(c, "1e161e"); poly(c, [(240, 318), (204, 300), (204, 340)], "0a0608"); poly(c, [(240, 318), (276, 300), (276, 340)], "0a0608"); rect(c, 232, 310, 16, 18, "1a1016")
def suit(c):
    body(c, "20222c", "3c3f50"); vee(c, "d8d2cc"); poly(c, [(240 - 30, 350), (240 + 30, 350), (262, 520), (218, 520)], "2a2c38"); poly(c, [(228, 308), (252, 308), (256, 420), (240, 452), (224, 420)], "8a1c26"); lapel(c, "30323f")
    for x in range(60, 430, 16): c.move_to(x, 520); c.line_to(x + (240 - x) * .22, 350); c.set_source_rgba(1, 1, 1, .05); c.set_line_width(1); c.stroke()
def tweed(c):
    body(c, "3a3022", "5c4c34"); r = random.Random(1)
    for _ in range(2600): x, y = r.uniform(50, 430), r.uniform(340, 520); rect(c, x, y, 3, 1.4, r.choice(["6a5638", "2a2216", "7a6a4a", "4a3018"]), .55) if abs(x - 240) < 205 - (520 - y) * .55 else None
    vee(c, "cfc2a4"); poly(c, [(240 - 34, 346), (240 + 34, 346), (260, 520), (220, 520)], "4a5238"); poly(c, [(229, 308), (251, 308), (254, 400), (240, 420), (226, 400)], "5a2a1c"); lapel(c, "4c3f2a")
def cassock(c):
    body(c, "0d0a0f", "241a24"); rect(c, 200, 290, 80, 34, "0d0a0f"); rect(c, 226, 294, 28, 26, "f2ebe0")
    for k in range(9): c.arc(240, 342 + k * 21, 4.5, 0, 7); c.set_source_rgb(*hexc("5a1820")); c.fill()
def linen(c): body(c, "a89c86", "e0d6c2"); vee(c, "5a7480", 48, 440); poly(c, [(240 - 26, 306), (240 + 26, 306), (240, 372)], "120a0d"); lapel(c, "cfc4ae", 50, 450)
def leather(c):
    body(c, "120d10", "3a2a2c"); vee(c, "1c1c22", 40, 520); poly(c, [(200, 306), (150, 330), (176, 400), (226, 470)], "261a1c"); poly(c, [(280, 306), (330, 330), (304, 400), (254, 470)], "0e090b")
    for k in range(22): rect(c, 222 + k * .4, 400 + k * 5.4, 5, 2, "b8a890", .7)
for n, f in (("tie", tie), ("suit", suit), ("tweed", tweed), ("cassock", cassock), ("linen", linen), ("leather", leather)): clothes(n, f)
def hat(name, fn): s, c = fig(); fn(c); rim(img(s), "ff6a3a").save(D + "h_" + name + ".png")
def fedora(c):
    c.move_to(184, 112); c.curve_to(176, 50, 200, 22, 222, 26); c.curve_to(238, 36, 246, 36, 262, 26); c.curve_to(288, 22, 306, 56, 298, 112); c.close_path(); c.set_source_rgb(*hexc("1a1216")); c.fill()
    rect(c, 182, 92, 117, 20, "4a1018"); c.move_to(118, 126); c.curve_to(170, 96, 310, 96, 364, 122); c.curve_to(330, 146, 160, 150, 118, 126); c.set_source_rgb(*hexc("140d11")); c.fill()
def top(c):
    c.move_to(184, 114); c.line_to(176, 6); c.curve_to(210, -2, 270, -2, 306, 6); c.line_to(298, 114); c.close_path(); c.set_source_rgb(*hexc("120c12")); c.fill(); rect(c, 183, 88, 116, 22, "3a0c14")
    c.move_to(136, 120); c.curve_to(190, 102, 290, 102, 346, 118); c.curve_to(300, 138, 180, 140, 136, 120); c.set_source_rgb(*hexc("0e080d")); c.fill()
def horns(c):
    for k in (-1, 1):
        c.move_to(240 + k * 34, 96); c.curve_to(240 + k * 76, 78, 240 + k * 104, 40, 240 + k * 82, 2); c.curve_to(240 + k * 82, 36, 240 + k * 52, 58, 240 + k * 12, 80); c.close_path(); c.set_source_rgb(*hexc("2a1216")); c.fill()
hat("fedora", fedora); hat("top", top); hat("horns", horns)
s, c = fig()
for x in (212, 268): glow(c, x, 186, 30, "ffffff", .55); c.save(); c.translate(x, 186); c.scale(1.9, 1); c.arc(0, 0, 4.2, 0, 7); c.restore(); c.set_source_rgb(1, 1, 1); c.fill()
img(s).save(D + "eyes.png")
print("ok")

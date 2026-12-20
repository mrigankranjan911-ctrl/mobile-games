"""Takht's places, map, portrait leaves and the player's miniature, drawn in code (ours, CC0). Nyx's paintings replace the places by name.
Usage: python3 tools/make_scenes.py   (from the game folder)"""
import cairocffi as cairo, math, random, numpy as np
from PIL import Image, ImageFilter
OUT = "assets/scenes/"; W, H = 720, 1080
hx = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def surf(w=W, h=H): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)
def img(s):
    a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(s.get_height(), s.get_stride() // 4, 4)[..., [2, 1, 0, 3]].copy().astype(np.float32)
    al = a[..., 3:4] / 255; a[..., :3] = np.where(al > 0, a[..., :3] / np.maximum(al, 1e-4), 0)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
def sky(c, *cols, w=W, h=H):
    g = cairo.LinearGradient(0, 0, 0, h)
    for i, k in enumerate(cols): g.add_color_stop_rgb(i / (len(cols) - 1), *hx(k))
    c.set_source(g); c.paint()
def glow(c, x, y, r, col, a=.6):
    g = cairo.RadialGradient(x, y, 0, x, y, r); g.add_color_stop_rgba(0, *hx(col), a); g.add_color_stop_rgba(.4, *hx(col), a * .35); g.add_color_stop_rgba(1, *hx(col), 0); c.set_source(g); c.arc(x, y, r, 0, 7); c.fill()
def vgrad(c, y0, y1, a, b): g = cairo.LinearGradient(0, y0, 0, y1); g.add_color_stop_rgb(0, *hx(a)); g.add_color_stop_rgb(1, *hx(b)); c.set_source(g)
def rect(c, x, y, w, h, col, a=1): c.rectangle(x, y, w, h); c.set_source_rgba(*hx(col), a); c.fill()
def poly(c, pts, col, a=1): c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]; c.close_path(); c.set_source_rgba(*hx(col), a); c.fill()
def dome(c, x, y, r, fat=1.0):
    """onion dome path sitting on y, centred on x"""
    c.move_to(x - r * .86, y); c.curve_to(x - r * 1.22 * fat, y - r * .55, x - r * .95, y - r * 1.25, x, y - r * 1.75); c.curve_to(x + r * .95, y - r * 1.25, x + r * 1.22 * fat, y - r * .55, x + r * .86, y); c.close_path(); c.fill()
    c.rectangle(x - r * .025, y - r * 2.3, r * .05, r * .6); c.fill(); c.arc(x, y - r * 1.95, r * .07, 0, 7); c.fill(); c.arc(x, y - r * 2.12, r * .045, 0, 7); c.fill()
def arch(c, x, y, w, h):
    """pointed cusped arch path, feet on y"""
    c.move_to(x - w / 2, y); c.line_to(x - w / 2, y - h * .55); c.curve_to(x - w / 2, y - h * .82, x - w * .2, y - h * .9, x, y - h); c.curve_to(x + w * .2, y - h * .9, x + w / 2, y - h * .82, x + w / 2, y - h * .55); c.line_to(x + w / 2, y); c.close_path()
def chhatri(c, x, y, s):
    for k in (-.7, -.25, .25, .7): c.rectangle(x + k * s - s * .05, y - s * .9, s * .1, s * .9); c.fill()
    c.rectangle(x - s * .95, y - s * 1.0, s * 1.9, s * .13); c.fill(); dome(c, x, y - s * 1.0, s * .62)
def minaret(c, x, y, h, w):
    c.move_to(x - w / 2, y); c.line_to(x - w * .36, y - h); c.line_to(x + w * .36, y - h); c.line_to(x + w / 2, y); c.close_path(); c.fill()
    for k in (.34, .67, 1): c.rectangle(x - w * .62, y - h * k, w * 1.24, w * .18); c.fill()
    chhatri(c, x, y - h, w * .62)
def shikhara(c, x, y, w, h):
    c.move_to(x - w / 2, y); c.curve_to(x - w * .48, y - h * .5, x - w * .24, y - h * .86, x - w * .09, y - h); c.line_to(x + w * .09, y - h); c.curve_to(x + w * .24, y - h * .86, x + w * .48, y - h * .5, x + w / 2, y); c.close_path(); c.fill()
    c.save(); c.translate(x, y - h); c.scale(1, .45); c.arc(0, 0, w * .16, 0, 7); c.fill(); c.restore(); c.rectangle(x - w * .012, y - h * 1.16, w * .024, h * .16); c.fill(); c.move_to(x, y - h * 1.16); c.line_to(x + w * .26, y - h * 1.12); c.line_to(x, y - h * 1.07); c.fill()
def taj(c, x, y, s):
    c.rectangle(x - s * 1.5, y - s * .16, s * 3, s * .2); c.fill(); c.rectangle(x - s * .72, y - s * 1.0, s * 1.44, s * .95); c.fill(); c.rectangle(x - s * .27, y - s * 1.14, s * .54, s); c.fill()
    c.rectangle(x - s * .38, y - s * 1.22, s * .76, s * .3); c.fill(); dome(c, x, y - s * 1.2, s * .42)
    for k in (-.56, .56): chhatri(c, x + k * s, y - s * 1.0, s * .15)
    for k in (-1.36, 1.36): minaret(c, x + k * s, y - s * .1, s * 1.5, s * .13)
def fort(c, x0, x1, y, h, step=34):
    c.rectangle(x0, y - h, x1 - x0, h + 600); c.fill(); x = x0
    while x < x1: c.move_to(x, y - h); c.line_to(x, y - h - 14); c.curve_to(x + 2, y - h - 22, x + step * .3, y - h - 26, x + step * .35, y - h - 28); c.curve_to(x + step * .4, y - h - 26, x + step * .68, y - h - 22, x + step * .7, y - h - 14); c.line_to(x + step * .7, y - h); c.fill(); x += step
def tree(c, x, y, s, seed=1):
    r = random.Random(seed); c.rectangle(x - s * .05, y - s * .7, s * .1, s * .7); c.fill()
    for _ in range(16): c.arc(x + r.uniform(-.45, .45) * s, y - s * r.uniform(.55, 1.15), s * r.uniform(.14, .26), 0, 7); c.fill()
def palm(c, x, y, s, lean=.1):
    c.set_line_width(s * .035); c.move_to(x, y); c.curve_to(x, y - s * .4, x + lean * s * .5, y - s * .7, x + lean * s, y - s); c.stroke()
    for a in range(0, 360, 36):
        t = math.radians(a); ex, ey = x + lean * s + math.cos(t) * s * .34, y - s + math.sin(t) * s * .2 + s * .06
        c.set_line_width(s * .03); c.move_to(x + lean * s, y - s); c.curve_to(x + lean * s + math.cos(t) * s * .16, y - s - s * .14, ex, ey - s * .08, ex, ey); c.stroke()
def boat(c, x, y, s, sail=True):
    c.move_to(x - s, y - s * .24); c.curve_to(x - s * .5, y + s * .16, x + s * .5, y + s * .16, x + s * 1.1, y - s * .34); c.curve_to(x + s * .5, y, x - s * .5, y, x - s, y - s * .24); c.fill()
    if sail: c.move_to(x - s * .05, y - s * .05); c.line_to(x - s * .05, y - s * 1.3); c.curve_to(x + s * .7, y - s * 1.0, x + s * .6, y - s * .4, x + s * .5, y - s * .2); c.close_path(); c.fill()
def person(c, x, y, h):
    s = h / 10; c.arc(x, y - h * .9, s * .8, 0, 7); c.fill(); c.move_to(x - s, y - h * .8); c.curve_to(x - s * 2, y - h * .5, x - s * 2.2, y - h * .2, x - s * 2.1, y); c.line_to(x + s * 2.1, y); c.curve_to(x + s * 2.2, y - h * .2, x + s * 2, y - h * .5, x + s, y - h * .8); c.fill()
def elephant(c, x, y, s, how=True):
    c.save(); c.translate(x, y); c.scale(s, s)
    c.move_to(-60, 0); c.line_to(-62, -50); c.curve_to(-66, -96, -20, -104, 16, -98); c.curve_to(40, -104, 66, -92, 68, -64); c.curve_to(72, -30, 78, -10, 70, 0); c.curve_to(66, 6, 60, 2, 62, -4); c.curve_to(64, -24, 56, -40, 48, -46); c.line_to(40, -44); c.line_to(38, 0); c.line_to(18, 0); c.line_to(16, -36); c.line_to(-22, -36); c.line_to(-26, 0); c.close_path(); c.fill()
    if how: c.rectangle(-30, -122, 44, 24); c.fill(); c.rectangle(-34, -150, 3, 40); c.rectangle(15, -150, 3, 40); c.fill(); c.move_to(-44, -148); c.curve_to(-24, -172, 8, -172, 28, -148); c.close_path(); c.fill()
    c.restore()
def water(c, y, a, b, seed=3, light=None):
    vgrad(c, y, H, a, b); c.rectangle(0, y, W, H - y); c.fill(); r = random.Random(seed)
    for _ in range(170): yy = y + (r.random() ** 1.5) * (H - y); ww = 10 + (yy - y) * .25; c.rectangle(r.uniform(-20, W), yy, ww * r.uniform(.4, 1.4), 1 + (yy - y) / 300); c.set_source_rgba(*hx(light or "ffe2b0"), r.uniform(.04, .22)); c.fill()
def finish(s, name, vign=.5, w=W, h=H, q=88):
    import os
    if name not in ("map", "bg") and os.path.exists(OUT + name + ".jpg"): return    # painted by Nyx now: delete the file to draw it again
    im = img(s).convert("RGB"); b = np.asarray(im.resize((w // 4, h // 4)).filter(ImageFilter.GaussianBlur(4)).resize((w, h), Image.BICUBIC)).astype(np.float32); a = np.asarray(im).astype(np.float32)
    a = 255 - (255 - a) * (255 - np.clip(b - 70, 0, 255) * .5) / 255; yy, xx = np.mgrid[0:h, 0:w]; a *= (1 - vign * np.clip((xx / w - .5) ** 2 * 1.4 + (yy / h - .42) ** 2 * 1.2, 0, .8))[..., None]
    a += np.random.default_rng(2).normal(0, 4, (h, w))[..., None]; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + name + ".jpg", quality=q)
def col(c, k, a=1): c.set_source_rgba(*hx(k), a)

def jali_frame(c, colr, edge):
    """we look out through a marble arch"""
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.rectangle(0, 0, W, H); arch(c, W / 2, H + 40, 560, 1010); col(c, colr); c.fill(); c.set_fill_rule(cairo.FILL_RULE_WINDING)
    arch(c, W / 2, H + 40, 560, 1010); c.set_line_width(9); col(c, edge, .9); c.stroke(); arch(c, W / 2, H + 40, 600, 1046); c.set_line_width(2); col(c, edge, .5); c.stroke()
    for sx in (-1, 1):
        for i in range(9):
            x, y = W / 2 + sx * 330, 130 + i * 112; col(c, edge, .55); c.arc(x, y, 5, 0, 7); c.fill()
            for k in range(6): t = k * math.pi / 3; c.save(); c.translate(x, y); c.rotate(t); c.scale(1, .42); c.arc(16, 0, 9, 0, 7); c.restore(); c.fill()

# village at dawn
s, c = surf(); sky(c, "2a2440", "8a5a6a", "e8a070", "f6d29a", "caa070"); glow(c, 480, 470, 420, "ffd98a", .8); col(c, "fff2cc"); c.arc(480, 470, 42, 0, 7); c.fill()
rect(c, 0, 560, W, 60, "c9946a", .6); water(c, 575, "d8a878", "8a5a4a"); col(c, "4a3038"); c.move_to(0, 700); c.curve_to(200, 660, 420, 720, 720, 680); c.line_to(W, H); c.line_to(0, H); c.fill()
for x, y, r_ in ((90, 730, 1), (230, 712, 2), (610, 720, 3)): tree(c, x, y, 190, r_)
for x, y, w in ((330, 760, 120), (470, 775, 150)): rect(c, x, y - 70, w, 90, "5e3c36"); poly(c, [(x - 16, y - 66), (x + w / 2, y - 128), (x + w + 16, y - 66)], "3a2528"); rect(c, x + w * .4, y - 38, 26, 58, "ffb860", .8)
col(c, "2c1c24"); c.move_to(0, 830); c.curve_to(260, 780, 500, 850, 720, 800); c.line_to(W, H); c.line_to(0, H); c.fill(); col(c, "1a1018"); palm(c, 660, 860, 300, -.12); person(c, 300, 850, 96); finish(s, "village")
# Rajmahal
s, c = surf(); sky(c, "1c2a38", "3e5660", "8a8a78", "d8b88a"); r = random.Random(4)
for _ in range(26): glow(c, r.uniform(0, W), r.uniform(0, 330), r.uniform(90, 220), "182430", .4)
glow(c, 200, 560, 360, "ffdca0", .5); col(c, "5a6a66"); c.move_to(0, 600); c.curve_to(160, 560, 300, 590, 420, 600); c.line_to(0, 620); c.fill(); col(c, "1e2428"); c.move_to(300, 690); c.curve_to(380, 560, 520, 520, 720, 510); c.line_to(W, 720); c.line_to(300, 720); c.fill()
col(c, "e6dcc4"); fort(c, 430, 740, 560, 60, 26); col(c, "f2ead6"); c.rectangle(500, 420, 190, 90); c.fill(); dome(c, 595, 420, 46)
for x in (505, 685): chhatri(c, x, 420, 24)
for x in (530, 565, 600, 635, 665): arch(c, x, 506, 22, 54); col(c, "c98a4a"); c.fill()
col(c, "1e2428"); c.rectangle(430, 560, 300, 60); c.fill(); water(c, 620, "8c8a78", "1c2830", 5); col(c, "14181c")
for x, y, k in ((120, 700, 34), (260, 660, 22), (60, 800, 56), (420, 780, 46), (600, 880, 70), (220, 920, 80), (350, 670, 18), (520, 690, 24)): boat(c, x, y, k)
finish(s, "rajmahal")
# Agra
s, c = surf(); sky(c, "2c1838", "8a3448", "e87848", "ffc878"); glow(c, 250, 560, 460, "ffb050", .8); col(c, "ffe6b0"); c.arc(250, 560, 52, 0, 7); c.fill(); col(c, "c8707a", .75); taj(c, 180, 640, 62); col(c, "8a2e2c"); fort(c, 360, 760, 640, 190, 34)
for x in (380, 520, 660): col(c, "7a2626"); c.rectangle(x - 36, 420, 72, 240); c.fill(); chhatri(c, x, 424, 40)
col(c, "3a1420"); c.rectangle(0, 640, W, 40); c.fill()
for x in range(400, 720, 40): arch(c, x, 600, 16, 46); col(c, "ffc060", .55); c.fill()
water(c, 660, "c86a4c", "2a1424", 7); col(c, "1c0c18"); boat(c, 180, 800, 60); boat(c, 480, 900, 90); tree(c, 40, 1060, 260, 6); finish(s, "agra")
# the empty throne
s, c = surf(); sky(c, "140e18", "2a1c24", "3c2822", "1c1214"); glow(c, 360, 560, 500, "e8a850", .5)
for i in range(5):
    k = 1 - i * .16
    for sx in (-1, 1): x = W / 2 + sx * (70 + 330 * k); w_ = 46 * k; y = 620 + 400 * k; vgrad(c, 100, y, "8a6a4a", "3a2420"); c.rectangle(x - w_ / 2, y - 900 * k, w_, 900 * k); c.fill(); col(c, "c89a5a", .6); c.rectangle(x - w_ * .8, y - 30 * k, w_ * 1.6, 30 * k); c.fill()
    arch(c, W / 2, 620 + 400 * k, 2 * (70 + 330 * k) - 46 * k, 880 * k); c.set_line_width(5 * k); col(c, "d8a860", .45); c.stroke()
poly(c, [(300, 0), (420, 0), (560, 860), (160, 860)], "ffe0a0", .13); poly(c, [(340, 0), (390, 0), (460, 860), (250, 860)], "ffe8c0", .12); poly(c, [(0, H), (W, H), (470, 700), (250, 700)], "4a1a20"); poly(c, [(210, H), (510, H), (410, 700), (310, 700)], "8a2430")
for i, (w_, h_) in enumerate(((240, 34), (200, 34), (164, 30))): rect(c, 360 - w_ / 2, 760 - i * 32, w_, h_, ("8a6230", "a87a3a", "c89448")[i])
col(c, "e2b050"); c.rectangle(290, 600, 140, 100); c.fill(); arch(c, 360, 620, 130, 150); c.fill()
for x in (286, 434): rect(c, x - 5, 470, 10, 230, "f0c868")
c.move_to(262, 474); c.curve_to(290, 420, 430, 420, 458, 474); c.close_path(); col(c, "f4d080"); c.fill(); dome(c, 360, 436, 34); rect(c, 306, 634, 108, 34, "8a1a30"); r = random.Random(1)
for _ in range(46): x, y = r.uniform(270, 450), r.uniform(440, 720); glow(c, x, y, 8, ("ff5060", "60d0ff", "80ffb0", "fff0c0")[_ % 4], .8)
finish(s, "throne", .6)
# the window at dawn
s, c = surf(); sky(c, "3a4668", "c07a78", "ffc080", "ffe0a8"); glow(c, 360, 430, 430, "fff0b0", .9); col(c, "fff8dc"); c.arc(360, 430, 46, 0, 7); c.fill(); col(c, "9a6a70"); taj(c, 520, 560, 34); rect(c, 0, 552, W, 30, "b88068"); r = random.Random(9)
vgrad(c, 570, H, "a87060", "3a2030"); c.rectangle(0, 570, W, H); c.fill()
for i in range(1500): t = (i / 1500) ** 1.7; y = 580 + t * 520; k = 5 + t * 34; x = r.uniform(-10, W + 10); rr = k * .32; col(c, ("5a3038", "7a4038", "3e2430", "8a5040")[i % 4]); c.arc(x, y + rr * 2.2, rr * 1.5, 0, 7); c.fill(); col(c, ("f0e0c0", "e8a040", "c03838", "f4f0e0", "3a6a6a", "d8c090")[r.randrange(6)]); c.arc(x, y, rr, 0, 7); c.fill()
jali_frame(c, "241824", "d8a860"); finish(s, "jharokha", .45)
# the zenana at night
s, c = surf(); sky(c, "080c1e", "141c3a", "2a2a4a", "1a1428"); r = random.Random(2)
for _ in range(150): col(c, "fff0d0", r.uniform(.2, .9)); c.arc(r.uniform(0, W), r.uniform(0, 420), r.uniform(.6, 1.8), 0, 7); c.fill()
glow(c, 540, 170, 200, "ffe8c0", .4); col(c, "fff2d8"); c.arc(540, 170, 34, 0, 7); c.fill(); col(c, "1c2040"); dome(c, 200, 420, 100); dome(c, 520, 440, 80); c.rectangle(0, 420, W, 240); c.fill()
for x in range(40, 760, 92): arch(c, x, 660, 66, 170); col(c, "ffb050", .85 if x % 3 else .5); c.fill(); glow(c, x, 600, 80, "ffa040", .35); arch(c, x, 660, 66, 170); c.set_line_width(3); col(c, "6a5a70"); c.stroke()
col(c, "140e20")
for x, y in ((225, 662), (250, 664), (500, 662), (592, 664)): person(c, x, y, 84)
poly(c, [(0, 660), (W, 660), (W, H), (0, H)], "1e1a30"); poly(c, [(300, 660), (420, 660), (520, H), (200, H)], "2a3a5a"); 
for i in range(26): y = 670 + i * 16; rect(c, 300 - i * 3.6, y, 120 + i * 7.6, 2, "ffc070", r.uniform(.05, .5))
for k in (700, 790, 910): glow(c, 360, k, 46, "bcd8ff", .5); col(c, "dceaff", .7); c.arc(360, k, 4, 0, 7); c.fill()
for x, y, k in ((120, 760, 1), (600, 760, 1), (80, 930, 1.6), (640, 930, 1.6)): glow(c, x, y, 90 * k, "ff9a3a", .6); col(c, "ffe0a0"); c.arc(x, y, 6 * k, 0, 7); c.fill(); rect(c, x - 3 * k, y + 5 * k, 6 * k, 40 * k, "0c0816")
finish(s, "zenana")
# battle
s, c = surf(); sky(c, "4a3a44", "a06a54", "e8a868", "f0c890"); glow(c, 360, 440, 420, "ffe0a0", .7); r = random.Random(8)
for lay, (y, k, colr, n) in enumerate(((560, .34, "a87258", 15), (640, .6, "754a44", 9), (760, 1.0, "40262c", 6))):
    col(c, colr); c.rectangle(0, y - 4, W, H); c.fill()
    for i in range(n): x = (i + .5) * W / n + r.uniform(-14, 14); elephant(c, x, y + 4, k * .62) if i % 3 == 0 else person(c, x, y + 2, 74 * k)
    for i in range(n * 5): x = r.uniform(0, W); c.set_line_width(2.2 * k + .6); c.move_to(x, y); c.line_to(x + r.uniform(-9, 9) * k, y - r.uniform(90, 150) * k); c.stroke()
    for i in range(max(2, n // 3)): x = r.uniform(60, W - 60); c.rectangle(x, y - 210 * k, 3 * k, 210 * k); c.fill(); col(c, ("c83a30", "e8a030", "2e7a6a")[(i + lay) % 3], .9); c.move_to(x, y - 210 * k); c.line_to(x + 60 * k, y - 190 * k); c.line_to(x, y - 165 * k); c.fill(); col(c, colr)
    for _ in range(16): glow(c, r.uniform(0, W), y - r.uniform(0, 50), r.uniform(60, 150), "f0c898", .2)
col(c, "1c1018"); c.rectangle(0, 860, W, H); c.fill(); elephant(c, 360, 900, 1.5); finish(s, "battle")
# crowning
s, c = surf(); sky(c, "1a1020", "3a1c28", "5a2c24", "2a1418"); glow(c, 360, 560, 520, "ff9a40", .7)
for x in (60, 200, 520, 660): vgrad(c, 0, 800, "7a4a30", "2c1618"); c.rectangle(x - 24, 0, 48, 820); c.fill()
for x, w_ in ((130, 92), (360, 272), (590, 92)): arch(c, x, 820, w_, 760); c.set_line_width(5); col(c, "e0a850", .6); c.stroke()
col(c, "d8a040"); c.move_to(230, 330); c.curve_to(270, 220, 450, 220, 490, 330); c.close_path(); c.fill(); dome(c, 360, 252, 30); rect(c, 236, 328, 248, 12, "8a1a2c")
for x in (244, 476): rect(c, x - 4, 336, 8, 400, "e8b858")
for i in range(22): col(c, "ffe8b0"); c.arc(242 + i * 11.2, 350 + 5 * math.sin(i), 3, 0, 7); c.fill()
poly(c, [(0, H), (W, H), (520, 760), (200, 760)], "4a1820"); glow(c, 360, 640, 190, "ffd060", .9); rect(c, 310, 690, 100, 40, "6a3020"); col(c, "ff7a20"); c.move_to(322, 692); c.curve_to(300, 630, 350, 620, 356, 560); c.curve_to(376, 610, 420, 630, 398, 692); c.fill(); col(c, "ffe080"); c.move_to(340, 692); c.curve_to(330, 660, 356, 650, 360, 614); c.curve_to(372, 650, 392, 660, 380, 692); c.fill()
col(c, "140a10"); [person(c, x, 800, 150) for x in (60, 130, 590, 660)]; person(c, 360, 960, 330); col(c, "e8b040"); c.move_to(322, 672); c.line_to(318, 634); c.line_to(340, 654); c.line_to(360, 616); c.line_to(380, 654); c.line_to(402, 634); c.line_to(398, 672); c.fill(); finish(s, "crowning", .6)
# a great work rising
s, c = surf(); sky(c, "5a7a98", "a8b8b0", "f0d8a8", "e0b080"); glow(c, 560, 360, 360, "fff0c8", .7); col(c, "f4ead8"); c.rectangle(130, 420, 460, 300); c.fill(); c.rectangle(290, 360, 140, 100); c.fill(); dome(c, 360, 360, 96)
for x in (170, 235, 300, 360, 420, 485, 550): arch(c, x, 716, 46, 150); col(c, "a8927c"); c.fill()
col(c, "f4ead8"); minaret(c, 100, 720, 300, 30); rect(c, 560, 420, 60, 120, "e0c8a0", 0); col(c, "6a4a38"); c.set_line_width(2.2); r = random.Random(3)
for i in range(13): x = 330 + i * 24; c.move_to(x, 730); c.line_to(x + r.uniform(-4, 4), 190 + abs(i - 3) * 24); c.stroke()
for i in range(16): y = 230 + i * 32; c.move_to(322 + max(0, 6 - i) * 8, y); c.line_to(630, y + r.uniform(-4, 4)); c.stroke()
vgrad(c, 720, H, "c09870", "4a342c"); c.rectangle(0, 720, W, H); c.fill()
for i in range(420): t = r.random() ** 1.3; y = 730 + t * 330; col(c, ("3a2830", "f0e0c8", "a84838", "d89040", "4a5a5a")[i % 5]); person(c, r.uniform(0, W), y, 12 + t * 40)
col(c, "2a1c20"); elephant(c, 150, 960, .9, False); rect(c, 230, 930, 120, 36, "f4ead8"); finish(s, "monument", .4)
# bazaar
s, c = surf(); sky(c, "141428", "3a2848", "8a4848", "c87848"); col(c, "2a1c34"); dome(c, 360, 420, 90); minaret(c, 250, 440, 250, 26); minaret(c, 470, 440, 250, 26); c.rectangle(220, 410, 280, 120); c.fill()
for i in range(7):
    k = 1 - i * .135; y0, y1 = 520 - 400 * k, 560 + 420 * k
    for sx in (-1, 1):
        xa, xb = W / 2 + sx * (60 + 330 * k), W / 2 + sx * (60 + 330 * (k - .135)); kk = k - .135; poly(c, [(xa, y0), (xb, 520 - 400 * kk), (xb, 560 + 420 * kk), (xa, y1)], ("2c1820", "38202a")[i % 2]); my = 560 + 170 * k; poly(c, [(xa, my), (xb, 560 + 170 * kk), (xb - sx * 40 * k, 560 + 200 * kk), (xa - sx * 56 * k, my + 40 * k)], ("a83030", "d8902c", "2c7a78", "8a3a6a")[(i + (sx > 0)) % 4]); glow(c, (xa + xb) / 2, 560 + 250 * k, 120 * k, "ffa840", .7)
poly(c, [(W / 2 - 60, 560), (W / 2 + 60, 560), (W + 80, H), (-80, H)], "4a2c28"); poly(c, [(352, 560), (368, 560), (470, H), (250, H)], "3a6a8a"); r = random.Random(6)
for i in range(130): t = r.random() ** 1.4; y = 575 + t * 470; x = W / 2 + r.choice((-1, 1)) * r.uniform(.14, .95) * (60 + 330 * (t + .1)); col(c, ("1a1018", "2c1a20", "e8d8b8", "a83a30", "d89838")[i % 5]); person(c, x, y, 16 + t * 110)
for i in range(18): x = r.uniform(30, 690); y = 300 + abs(x - 360) * -.5 + r.uniform(0, 60); glow(c, x, y, 34, "ffb850", .9); col(c, "fff0b8"); c.arc(x, y, 5, 0, 7); c.fill()
finish(s, "bazaar")
# the flooded river
s, c = surf(); sky(c, "26303e", "5a7078", "c8a888", "f0c898"); glow(c, 170, 520, 380, "ffe0b0", .7); col(c, "5a6a60"); c.rectangle(0, 540, W, 30); c.fill(); r = random.Random(12); col(c, "46564e")
for i in range(26): palm(c, r.uniform(0, W), 560, r.uniform(50, 110), r.uniform(-.2, .2))
water(c, 566, "c0a890", "1a2630", 12); 
for x, y, k in ((120, 640, 1), (330, 620, .8), (560, 650, 1.1), (200, 740, 1.8), (520, 780, 2.1), (330, 930, 3.2)):
    col(c, "14181c"); boat(c, x, y, 44 * k, False); [person(c, x + j * 13 * k, y - 4 * k, 26 * k) for j in range(-2, 3)]; c.set_line_width(1.6 * k); [(c.move_to(x + j * 13 * k, y - 8 * k), c.line_to(x + j * 13 * k - 16 * k, y + 14 * k), c.stroke()) for j in range(-2, 3)]; col(c, "b83a30"); c.rectangle(x + 40 * k, y - 50 * k, 1.6 * k, 40 * k); c.fill(); poly(c, [(x + 41 * k, y - 50 * k), (x + 62 * k, y - 43 * k), (x + 41 * k, y - 36 * k)], "c83a30")
finish(s, "river")
# the window, at the other end of a life
s, c = surf(); sky(c, "24304a", "6a6a88", "c89a98", "f0c8a8"); glow(c, 360, 470, 330, "fff0d8", .7); col(c, "f8eee4", .95); taj(c, 360, 610, 96); water(c, 640, "b09aa0", "4a4a64", 15); jali_frame(c, "16121c", "8a7a6a"); col(c, "0c0810"); person(c, 300, 1070, 420); rect(c, 0, 1020, W, 60, "0c0810"); finish(s, "prison", .55)
# title: the throne city, very large sky
s, c = surf(720, 1400); sky(c, "0c1026", "2a2048", "8a3a50", "e88848", "ffce80", w=720, h=1400); r = random.Random(21)
for _ in range(120): col(c, "fff0d8", r.uniform(.15, .8)); c.arc(r.uniform(0, W), r.uniform(0, 520), r.uniform(.6, 1.7), 0, 7); c.fill()
glow(c, 360, 900, 520, "ffc060", .9); col(c, "ffe8b0"); c.arc(360, 850, 120, 0, 7); c.fill(); col(c, "8a3440", .8); taj(c, 360, 960, 150); col(c, "4a1c30"); fort(c, -20, 740, 1010, 46, 38); [chhatri(c, x, 966, 30) for x in (40, 150, 570, 680)]
col(c, "22101e"); c.rectangle(0, 1050, W, 400); c.fill(); elephant(c, 360, 1062, .9); [person(c, x, 1060, 56) for x in (200, 236, 268, 470, 506, 548)]
for x in (160, 590): c.rectangle(x, 900, 4, 160); c.fill(); poly(c, [(x + 4, 900), (x + 74, 922), (x + 4, 946)], "c83a30"); col(c, "22101e")
finish(s, "title", .35, 720, 1400)
# the map: the empire on a lapis ground. lon 60-98, lat 6-38
def P(lon, lat): return (lon - 60) / 38 * 720, (38 - lat) / 32 * 760
coast = [(61.5, 25.2), (64, 25.3), (66.6, 25), (67.5, 23.8), (68.8, 22.4), (70.2, 20.9), (72.2, 21.2), (72.8, 19), (73.4, 16.5), (74.6, 13.5), (75.8, 11), (76.8, 8.7), (77.6, 8.1), (78.6, 9.1), (79.8, 10.4), (80.2, 13.2), (80.4, 15.8), (82.3, 16.7), (84.8, 19.2), (86.9, 20.7), (87.2, 21.6), (88.4, 21.7), (90.4, 22), (91.8, 22.4), (92.4, 20.6), (94.2, 18), (94.4, 15.9), (96.6, 16.6), (97.6, 15), (98.5, 13.5)]
s, c = surf(720, 760); sky(c, "10244a", "0c1a38", w=720, h=760); c.move_to(*P(60, 25.2)); [c.line_to(*P(*p)) for p in coast]; c.line_to(740, 600); c.line_to(740, -20); c.line_to(-20, -20); c.line_to(-20, P(60, 25.2)[1]); c.close_path(); path = c.copy_path()
for w_, a in ((26, .10), (16, .14), (7, .3)): c.set_line_width(w_); col(c, "8ab0d8", a); c.stroke_preserve()
vgrad(c, 0, 760, "d8bc8a", "c89c66"); c.fill(); c.arc(*P(80.8, 7.4), 22, 0, 7); c.fill(); c.append_path(path); c.clip(); r = random.Random(5)
for _ in range(90): glow(c, r.uniform(0, 720), r.uniform(0, 760), r.uniform(30, 100), ("a8784a", "e8d4a0", "8a8a58")[_ % 3], .16)
def mount(lon, lat, k): x, y = P(lon, lat); poly(c, [(x - 11 * k, y + 8 * k), (x, y - 11 * k), (x + 11 * k, y + 8 * k)], "8a6a50"); poly(c, [(x, y - 11 * k), (x + 11 * k, y + 8 * k), (x + 2 * k, y + 8 * k)], "5a4238"); poly(c, [(x - 3.6 * k, y - 4.6 * k), (x, y - 11 * k), (x + 3.6 * k, y - 4.6 * k)], "f4ecdc")
for i in range(26): t = i / 25; mount(72 + 24 * t, 36.2 - 9.4 * math.sin(min(1, t * 1.25) * 1.45) + (t > .8) * 1.0, r.uniform(.9, 1.4))
for i in range(9): mount(68 + i * .35, 35 - i * .9, 1)
for i in range(11): mount(73.7 + i * .33, 20 - i * 1.0, .6)
def river(pts, w=3): c.move_to(*P(*pts[0])); [c.line_to(*P(*p)) for p in pts[1:]]; c.set_line_width(w); c.set_line_join(cairo.LINE_JOIN_ROUND); col(c, "2e5a8a", .85); c.stroke()
river([(78.2, 30), (78.4, 27.8), (80.3, 26.4), (82, 25.4), (83, 25.3), (85.2, 25.6), (87.5, 25.2), (88.6, 23.8), (90.5, 22.3)], 4); river([(77.3, 30), (77.3, 28.6), (78, 27.2), (80, 25.9), (81.9, 25.4)]); river([(96, 28), (93, 26.8), (90, 26), (89.7, 24), (90.5, 22.3)], 4); river([(76, 33), (73, 33), (71.3, 30), (70, 28), (68.3, 26), (67.6, 24)], 4); river([(81.6, 22.7), (78, 22.6), (75, 22), (72.8, 21.6)]); river([(74, 19.9), (77, 18.9), (80, 18.6), (81.8, 16.7)]); river([(74.5, 17.4), (77.3, 16.3), (80.8, 15.8)])
c.reset_clip(); finish(s, "map", .25, 720, 760)
# app background: lapis night with a faint jali
s, c = surf(720, 1280); sky(c, "0c1226", "120f22", "1c1018", w=720, h=1280); glow(c, 360, 1280, 620, "7a2a1c", .35); glow(c, 360, 0, 560, "1e3a6a", .4); c.set_line_width(1.1); col(c, "e0b868", .05)
for y in range(-40, 1330, 60):
    for x in range(-40, 780, 60):
        ox = 30 if (y // 60) % 2 else 0
        for k in range(8): t = k * math.pi / 4; c.move_to(x + ox + math.cos(t) * 8, y + math.sin(t) * 8); c.line_to(x + ox + math.cos(t + .39) * 24, y + math.sin(t + .39) * 24); c.line_to(x + ox + math.cos(t + .785) * 8, y + math.sin(t + .785) * 8)
        c.stroke()
finish(s, "bg", .2, 720, 1280, 90)

# album leaves: what stands in for a portrait until it's painted. One per homeland; the flower's tinted in her colour by the game
def flower(c, kind, x, y, s, petal, leaf):
    c.set_line_width(s * .035); col(c, leaf); c.move_to(x, y); c.curve_to(x - s * .1, y - s * .5, x + s * .08, y - s * .9, x, y - s * 1.35); c.stroke()
    for k, (dy, d) in enumerate(((.25, 1), (.45, -1), (.7, 1), (.9, -1))): c.move_to(x, y - s * dy); c.curve_to(x + d * s * .3, y - s * (dy + .05), x + d * s * .42, y - s * (dy + .28), x + d * s * .4, y - s * (dy + .36)); c.curve_to(x + d * s * .2, y - s * (dy + .26), x + d * s * .06, y - s * (dy + .2), x, y - s * dy); c.fill()
    heads = {"H": [(0, 1.5, .34, 9)], "P": [(0, 1.5, .28, 6), (-.42, 1.0, .18, 6), (.4, .85, .18, 6)], "S": [(0, 1.45, .24, 5), (.34, 1.15, .2, 5), (-.36, .95, .2, 5), (.1, .8, .16, 5)], "K": [(0, 1.5, .3, 12)]}[kind]
    for hx_, hy, hs, n in heads:
        cx, cy = x + hx_ * s, y - hy * s; col(c, leaf); c.set_line_width(s * .025); c.move_to(x, y - s * max(.2, hy - .5)); c.line_to(cx, cy); c.stroke()
        for ring, sc, sh in ((0, 1, 1), (1, .68, .8)):
            for i in range(n): t = i * 2 * math.pi / n + ring * math.pi / n; c.save(); c.translate(cx, cy); c.rotate(t); c.scale(hs * s * sc, hs * s * sc * .42); c.arc(.62, 0, .5, 0, 7); c.restore(); k = [v * sh for v in petal]; c.set_source_rgb(*k); c.fill_preserve(); c.set_line_width(1.2); c.set_source_rgba(.2, .1, .08, .5); c.stroke()
        col(c, "e8b84a"); c.arc(cx, cy, hs * s * .22, 0, 7); c.fill()
for kind in "HPSK":
    for part in ("leaf", "bloom"):
        s, c = surf(480, 640)
        if part == "leaf":
            sky(c, "efe2c4", "e4d0a4", w=480, h=640); c.set_line_width(26); col(c, {"H": "a83a28", "P": "1f4e79", "S": "2f6a58", "K": "5a3a6a"}[kind]); c.rectangle(13, 13, 454, 614); c.stroke(); c.set_line_width(3); col(c, "d8a840"); c.rectangle(28, 28, 424, 584); c.stroke(); c.rectangle(3, 3, 474, 634); c.stroke(); r = random.Random(1)
            for i in range(17): col(c, "e8c060"); c.arc(26 + i * 26.7, 13, 4, 0, 7); c.fill(); c.arc(26 + i * 26.7, 627, 4, 0, 7); c.fill()
            for i in range(23): c.arc(13, 26 + i * 26.7, 4, 0, 7); c.fill(); c.arc(467, 26 + i * 26.7, 4, 0, 7); c.fill()
            flower(c, kind, 110, 590, 100, (.75, .6, .5), "9a9a70"); flower(c, kind, 372, 590, 100, (.75, .6, .5), "9a9a70")
            im = img(s).convert("RGB"); a = np.asarray(im).astype(np.float32) + np.random.default_rng(3).normal(0, 4, (640, 480))[..., None]; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT + "leaf_" + kind + ".jpg", quality=86)
        else: flower(c, kind, 240, 560, 230, (1, 1, 1), "5a7a52"); img(s).save(OUT + "bloom_" + kind + ".png")

# the player: a Mughal miniature in profile, in tinted layers (480 x 560)
def layer(name, fn): s, c = surf(480, 560); c.set_source_rgb(1, 1, 1); fn(c); img(s).save(OUT + "me_" + name + ".png")
NOSE = {"straight": (318, 250, 300, 268), "hawk": (330, 236, 302, 266), "short": (308, 252, 296, 264)}
for n, (nx, ny, bx, by) in NOSE.items():
    def face(c, nx=nx, ny=ny, bx=bx, by=by):
        c.move_to(190, 420); c.curve_to(196, 372, 176, 330, 176, 270); c.curve_to(170, 190, 200, 150, 246, 148); c.curve_to(276, 150, 290, 172, 290, 200); c.curve_to(290, 216, nx - 12, ny - 26, nx, ny); c.curve_to(nx - 4, ny + 14, bx, by, 298, by + 6)
        c.curve_to(306, 284, 308, 288, 298, 292); c.curve_to(306, 298, 304, 306, 296, 308); c.curve_to(300, 324, 292, 340, 272, 342); c.curve_to(262, 344, 254, 350, 254, 366); c.line_to(258, 420); c.close_path(); c.fill()
        c.set_source_rgb(.8, .8, .8); c.arc(204, 264, 17, 0, 7); c.fill(); c.set_source_rgb(.62, .62, .62); c.arc(205, 265, 9, 0, 7); c.fill(); c.set_source_rgb(.7, .45, .42); c.move_to(298, 292); c.line_to(276, 294); c.line_to(296, 300); c.fill()
    layer("face_" + n, face)
def eye(kind):
    def f(c):
        c.set_source_rgb(1, 1, .96); c.move_to(252, 228); c.curve_to(262, 214, 278, 214, 286, 226); c.curve_to(276, 236, 262, 236, 252, 228); c.fill(); c.set_source_rgb(.1, .06, .05); c.arc(273, 225, 6.5, 0, 7); c.fill(); c.set_line_width(3.4 if kind == "kohl" else 2.2); c.move_to(242 if kind == "kohl" else 250, 230 if kind == "kohl" else 228); c.curve_to(262, 211, 278, 211, 288, 225); c.stroke(); c.set_line_width(5 if kind == "kohl" else 3.6); c.move_to(246, 206); c.curve_to(262, 194 if kind != "stern" else 204, 278, 194 if kind != "stern" else 206, 292, 204 if kind != "stern" else 214); c.stroke()
    return f
for k in ("calm", "kohl", "stern"): layer("eye_" + k, eye(k))
def beard(kind):
    def f(c):
        if kind in ("tash", "tashtip", "full", "trim"): c.move_to(262, 282); c.curve_to(276, 272, 296, 272, 304, 280); c.curve_to(292, 288, 276, 288, 262, 284); c.fill()
        if kind == "tashtip": c.set_line_width(6); c.move_to(268, 282); c.curve_to(250, 290, 236, 280, 238, 264); c.stroke()
        if kind == "trim": c.move_to(214, 276); c.curve_to(224, 314, 252, 330, 266, 312); c.curve_to(280, 308, 290, 312, 298, 310); c.curve_to(302, 330, 290, 346, 270, 348); c.curve_to(236, 346, 216, 320, 206, 280); c.close_path(); c.fill()
        if kind == "full": c.move_to(210, 272); c.curve_to(222, 308, 250, 322, 264, 306); c.curve_to(280, 304, 290, 310, 298, 308); c.curve_to(310, 350, 296, 396, 268, 410); c.curve_to(232, 396, 206, 340, 200, 280); c.close_path(); c.fill()
        if kind in ("trim", "full"): c.set_source_rgb(.6, .6, .6); c.set_line_width(1.4); [(c.move_to(216 + i * 9, 298 + i * 2), c.curve_to(224 + i * 9, 316, 232 + i * 9, 326, 238 + i * 8, 340), c.stroke()) for i in range(7)]
        c.set_source_rgb(1, 1, 1); c.move_to(188, 232); c.curve_to(196, 246, 200, 262, 196, 286); c.curve_to(184, 280, 176, 260, 178, 232); c.fill()
    return f
for k in ("none", "tash", "tashtip", "trim", "full"): layer("beard_" + k, beard(k))
def turban(kind):
    def f(c):
        if kind == "atpati": c.move_to(168, 214); c.curve_to(150, 130, 214, 96, 262, 112); c.curve_to(306, 124, 312, 172, 296, 196); c.curve_to(250, 176, 210, 190, 168, 214); c.fill(); bands = [(172, 196, 300, 168), (176, 170, 296, 146), (194, 142, 280, 124)]
        elif kind == "rajput": c.move_to(160, 222); c.curve_to(128, 120, 210, 70, 276, 98); c.curve_to(330, 122, 322, 180, 298, 200); c.curve_to(250, 176, 204, 192, 160, 222); c.fill(); c.move_to(166, 200); c.curve_to(120, 230, 120, 300, 136, 360); c.line_to(160, 350); c.curve_to(150, 300, 156, 250, 180, 222); c.fill(); bands = [(162, 200, 306, 176), (158, 170, 312, 146), (172, 136, 300, 118), (200, 106, 276, 98)]
        elif kind == "tall": c.move_to(170, 212); c.curve_to(160, 130, 190, 60, 232, 52); c.curve_to(276, 60, 304, 130, 296, 196); c.curve_to(250, 178, 210, 190, 170, 212); c.fill(); bands = [(172, 198, 298, 176), (170, 166, 298, 144), (180, 130, 290, 112), (200, 92, 270, 80)]
        else: c.move_to(172, 206); c.curve_to(170, 160, 200, 130, 246, 130); c.curve_to(282, 132, 298, 160, 294, 192); c.curve_to(250, 180, 210, 186, 172, 206); c.fill(); bands = [(176, 192, 294, 176)]
        c.set_source_rgb(.72, .72, .72); c.set_line_width(3); [(c.move_to(a, b), c.curve_to(a + 40, b - 26, d - 40, e - 14, d, e), c.stroke()) for a, b, d, e in bands]
    return f
for k in ("atpati", "rajput", "tall", "cap"): layer("turban_" + k, turban(k))
def robe(c):
    c.move_to(60, 560); c.curve_to(70, 450, 130, 410, 192, 396); c.curve_to(212, 420, 240, 424, 258, 396); c.curve_to(330, 410, 380, 460, 396, 560); c.close_path(); c.fill(); c.set_source_rgb(.74, .74, .74); c.set_line_width(5); c.move_to(196, 396); c.curve_to(220, 450, 270, 500, 330, 560); c.stroke(); c.move_to(258, 396); c.curve_to(262, 430, 250, 460, 236, 470); c.stroke()
    for i in range(7):
        for j in range(4): x, y = 110 + i * 42 + (j % 2) * 20, 452 + j * 30; c.arc(x, y, 3.4, 0, 7); c.fill()
layer("robe", robe)
def jewel(kind):
    def f(c):
        c.set_source_rgb(*hx("e8b84a"))
        if kind in ("sarpech", "king"): c.move_to(284, 168); c.curve_to(272, 130, 286, 96, 320, 78); c.curve_to(330, 100, 318, 140, 300, 170); c.fill(); c.set_source_rgb(*hx("c8203a")); c.arc(298, 146, 9, 0, 7); c.fill(); c.set_source_rgb(1, .98, .92); c.arc(324, 80, 6, 0, 7); c.fill()
        if kind in ("pearls", "king"):
            for r_, n in ((62, 13), (84, 17)):
                for i in range(n): t = .12 + i * (math.pi * .84) / (n - 1); c.set_source_rgb(1, .97, .9); c.arc(226 + math.cos(t) * r_, 392 + math.sin(t) * r_ * .9, 5.4, 0, 7); c.fill()
            c.set_source_rgb(*hx("2a8a5a")); c.arc(226, 474, 11, 0, 7); c.fill()
        if kind in ("ring", "king"): c.set_source_rgb(*hx("e8b84a")); c.arc(202, 290, 7, 0, 7); c.fill(); c.set_source_rgb(1, .97, .9); c.arc(202, 303, 6, 0, 7); c.fill()
    return f
for k in ("none", "ring", "pearls", "sarpech", "king"): layer("jewel_" + k, jewel(k))
print("ok")

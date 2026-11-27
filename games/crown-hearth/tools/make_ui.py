import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
out = "/home/claude/mobile-games/games/crown-hearth/assets/ui/"
rng = np.random.default_rng(3)
def fbm(h, w, octaves=5, base=8):
    acc = np.zeros((h, w)); amp = 1; tot = 0
    for o in range(octaves):
        s = base * 2 ** o
        n = rng.random((s + 1, s + 1))
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        acc += np.asarray(im) / 255 * amp; tot += amp; amp *= 0.5
    return acc / tot
def rounded_mask(w, h, r, ss=4):
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], r * ss, fill=255)
    return np.asarray(m.resize((w, h), Image.LANCZOS)) / 255
def edge_dist(w, h):
    y, x = np.mgrid[0:h, 0:w]
    return np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)).astype(float)
def save(name, rgb, alpha):
    a = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])
    Image.fromarray((a * 255).astype(np.uint8), "RGBA").save(out + name)

S = 192
# parchment
n = fbm(S, S); d = edge_dist(S, S)
burn = np.clip(1 - d / 26, 0, 1) ** 1.6
base = np.array([0.93, 0.86, 0.70])
rgb = base[None, None, :] * (0.88 + 0.16 * n[..., None])
rgb = rgb * (1 - 0.55 * burn[..., None]) + np.array([0.35, 0.2, 0.08]) * 0.0
outline = (d < 2.2).astype(float)
rgb = rgb * (1 - outline[..., None] * 0.7)
save("parchment.png", rgb, rounded_mask(S, S, 18))
# dark panel (for text over paintings)
rgb = np.array([0.12, 0.09, 0.07])[None, None, :] * (0.85 + 0.3 * n[..., None])
gold = np.array([0.85, 0.66, 0.3])
ring = ((d > 3) & (d < 6)).astype(float)
rgb = rgb * (1 - ring[..., None]) + gold * ring[..., None]
alpha = rounded_mask(S, S, 16) * np.where(ring > 0, 1, 0.9)
save("dark.png", rgb, alpha)
# wood button
W, H = 192, 96
n2 = fbm(H, W, 4, 4)
y, x = np.mgrid[0:H, 0:W]
grain = 0.5 + 0.5 * np.sin(x / 6.0 + n2 * 9 + np.sin(y / 11.0) * 1.5)
wood = np.array([0.42, 0.26, 0.14])[None, None, :] * (0.75 + 0.35 * grain[..., None]) * (0.85 + 0.2 * n2[..., None])
shade = (1 - (y / H)) * 0.18
wood = wood + shade[..., None] * 0.6
d2 = edge_dist(W, H)
rim = (d2 < 5).astype(float); inner = ((d2 >= 5) & (d2 < 7)).astype(float)
rgb = wood * (1 - rim[..., None]) + gold * rim[..., None] * (0.8 + 0.3 * (1 - y / H))[..., None]
rgb = rgb * (1 - inner[..., None] * 0.5)
save("wood.png", rgb, rounded_mask(W, H, 16))
# gold portrait frame (square ring, transparent centre)
F = 256; d3 = edge_dist(F, F)
fr = (d3 < 14).astype(float)
bevel = np.clip(1 - np.abs(d3 - 7) / 7, 0, 1)
rgb = gold[None, None, :] * (0.65 + 0.5 * bevel[..., None]) * (0.9 + 0.15 * fbm(F, F, 3, 6)[..., None])
dark_line = ((d3 >= 12) & (d3 < 14)).astype(float)
rgb = rgb * (1 - dark_line[..., None] * 0.6)
save("frame.png", rgb, fr)
# vignette
V = 256; y, x = np.mgrid[0:V, 0:V]
r = np.sqrt(((x - V / 2) / (V / 2)) ** 2 + ((y - V / 2) / (V / 2)) ** 2)
save("vignette.png", np.zeros((V, V, 3)), np.clip((r - 0.45) / 0.75, 0, 1) ** 1.4 * 0.85)
# white round (for bars, pips, dots)
save("round.png", np.ones((64, 64, 3)), rounded_mask(64, 64, 14))
c = Image.new("L", (256, 256), 0); ImageDraw.Draw(c).ellipse([4, 4, 251, 251], fill=255)
save("circle.png", np.ones((64, 64, 3)), np.asarray(c.resize((64, 64), Image.LANCZOS)) / 255)
# icons (white, tinted in engine), drawn at 4x then downsampled
def icon(name, draw_fn, size=96):
    im = Image.new("L", (size * 4, size * 4), 0); dr = ImageDraw.Draw(im); draw_fn(dr, size * 4)
    a = np.asarray(im.resize((size, size), Image.LANCZOS)) / 255
    save(name, np.ones((size, size, 3)), a)
def heart(d, s):
    d.ellipse([s*.08, s*.12, s*.52, s*.56], fill=255); d.ellipse([s*.48, s*.12, s*.92, s*.56], fill=255)
    d.polygon([(s*.1, s*.42), (s*.9, s*.42), (s*.5, s*.9)], fill=255)
def coin(d, s):
    d.ellipse([s*.08, s*.08, s*.92, s*.92], fill=255); d.ellipse([s*.2, s*.2, s*.8, s*.8], fill=110)
    d.rectangle([s*.44, s*.3, s*.56, s*.7], fill=255)
def star(d, s):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5; r = s * (.45 if i % 2 == 0 else .19)
        pts.append((s / 2 + r * math.cos(a), s / 2 + r * math.sin(a)))
    d.polygon(pts, fill=255)
def sword(d, s):
    d.polygon([(s*.5, s*.04), (s*.58, s*.16), (s*.58, s*.66), (s*.42, s*.66), (s*.42, s*.16)], fill=255)
    d.rectangle([s*.24, s*.66, s*.76, s*.74], fill=255); d.rectangle([s*.45, s*.74, s*.55, s*.92], fill=255)
    d.ellipse([s*.42, s*.88, s*.58, s*.98], fill=255)
def sun(d, s):
    d.ellipse([s*.3, s*.3, s*.7, s*.7], fill=255)
    for i in range(8):
        a = i * math.pi / 4
        d.line([(s/2 + s*.3*math.cos(a), s/2 + s*.3*math.sin(a)), (s/2 + s*.46*math.cos(a), s/2 + s*.46*math.sin(a))], fill=255, width=int(s*.07))
def moon(d, s):
    d.ellipse([s*.12, s*.12, s*.88, s*.88], fill=255); d.ellipse([s*.32, s*.04, s*.98, s*.7], fill=0)
def help_(d, s):
    d.ellipse([s*.04, s*.04, s*.96, s*.96], fill=255)
    d.arc([s*.3, s*.2, s*.7, s*.55], 180, 30, fill=0, width=int(s*.1))
    d.line([(s*.62, s*.46), (s*.5, s*.6)], fill=0, width=int(s*.1)); d.ellipse([s*.44, s*.7, s*.56, s*.82], fill=0)
def gear(d, s):
    for i in range(8):
        a = i * math.pi / 4
        cx, cy = s/2 + s*.36*math.cos(a), s/2 + s*.36*math.sin(a)
        d.ellipse([cx - s*.1, cy - s*.1, cx + s*.1, cy + s*.1], fill=255)
    d.ellipse([s*.18, s*.18, s*.82, s*.82], fill=255); d.ellipse([s*.36, s*.36, s*.64, s*.64], fill=0)
def bag(d, s):
    d.ellipse([s*.14, s*.32, s*.86, s*.95], fill=255); d.polygon([(s*.32, s*.36), (s*.68, s*.36), (s*.6, s*.12), (s*.4, s*.12)], fill=255)
    d.rectangle([s*.34, s*.28, s*.66, s*.34], fill=0)
def book(d, s):
    d.polygon([(s*.08, s*.2), (s*.48, s*.28), (s*.48, s*.9), (s*.08, s*.82)], fill=255)
    d.polygon([(s*.52, s*.28), (s*.92, s*.2), (s*.92, s*.82), (s*.52, s*.9)], fill=255)
def person(d, s):
    d.ellipse([s*.32, s*.08, s*.68, s*.44], fill=255); d.ellipse([s*.14, s*.5, s*.86, s*1.2], fill=255)
for nm, fn in [("i_heart", heart), ("i_coin", coin), ("i_star", star), ("i_sword", sword), ("i_sun", sun), ("i_moon", moon),
               ("i_help", help_), ("i_gear", gear), ("i_bag", bag), ("i_book", book), ("i_person", person)]:
    icon(nm + ".png", fn)
print("ui ok")

"""Left on Read UI chrome (from Rainmaker) and icons, drawn in code (CC0, ours).
Usage: python3 tools/make_ui.py   (writes assets/ui/*.png)
Everything is white/grey so the engine can tint it."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
os.makedirs(OUT, exist_ok=True)
SS = 4  # supersample


def save(img, name):
    img.save(os.path.join(OUT, name + ".png"))


def rrect(w, h, r, fill=255, grad=None, border=None, bw=0):
    W, H, R = w * SS, h * SS, r * SS
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, W - 1, H - 1], R, fill=255)
    mask = im
    col = Image.new("L", (W, H), fill)
    if grad:
        top, bot = grad
        cd = ImageDraw.Draw(col)
        for y in range(H):
            t = y / (H - 1)
            cd.line([(0, y), (W, y)], fill=int(top + (bot - top) * t))
    if border is not None:
        inner = Image.new("L", (W, H), 0)
        ImageDraw.Draw(inner).rounded_rectangle([bw * SS, bw * SS, W - 1 - bw * SS, H - 1 - bw * SS], max(1, R - bw * SS), fill=255)
        b = Image.new("L", (W, H), border)
        col = Image.composite(col, b, inner)
    rgba = Image.merge("RGBA", (col, col, col, mask))
    return rgba.resize((w, h), Image.LANCZOS)


# ---------------------------------------------------------------- "Rainmaker Dark" chrome (0.3.0)
def ring_rect(w, h, r, bw):
    W, H, R = w * SS, h * SS, r * SS
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, W - 1, H - 1], R, fill=255)
    d.rounded_rectangle([int(bw * SS), int(bw * SS), W - 1 - int(bw * SS), H - 1 - int(bw * SS)], int(R - bw * SS), fill=0)
    white = Image.new("L", (W, H), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((w, h), Image.LANCZOS)

# panels: white, tinted in engine
save(rrect(96, 96, 22, 255, grad=(255, 246)), "card")
save(rrect(96, 96, 22, 255, border=200, bw=2, grad=(255, 240)), "card_edge")
save(rrect(96, 96, 24, 255), "btn")
save(rrect(64, 64, 31, 255), "pill")
save(rrect(32, 32, 7, 255), "bar")
save(ring_rect(96, 96, 22, 3), "outline")
save(ring_rect(96, 96, 22, 1.5), "hair")          # the faint light edge on dark cards

# the primary button: violet into electric blue, with a soft top sheen (drawn in colour, tint white)
def grad_btn(w, h, r, c0, c1):
    W, H, R = w * SS, h * SS, r * SS
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, W - 1, H - 1], R, fill=255)
    col = Image.new("RGB", (W, H))
    px = col.load()
    for x in range(W):
        t = x / (W - 1)
        c = [int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3)]
        for y in range(H):
            k = 1.0 + 0.10 * max(0, 1 - y / (H * 0.5))   # sheen in the top half
            px[x, y] = tuple(min(255, int(v * k)) for v in c)
    rgba = col.convert("RGBA"); rgba.putalpha(m)
    return rgba.resize((w, h), Image.LANCZOS)
save(grad_btn(96, 96, 24, (255, 64, 129), (176, 72, 255)), "btn_grad")

# bottom sheet: big round top corners, square bottom (it runs off the screen)
def sheet(sz, r):
    W, R = sz * SS, r * SS
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, W - 1, W + R * 2], R, fill=255)
    white = Image.new("L", (W, W), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((sz, sz), Image.LANCZOS)
save(sheet(128, 40), "sheet")
def sheet_hair(sz, r, bw):
    W, R = sz * SS, r * SS
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, W - 1, W + R * 2], R, fill=255)
    d.rounded_rectangle([int(bw * SS), int(bw * SS), W - 1 - int(bw * SS), W + R * 2], int(R - bw * SS), fill=0)
    white = Image.new("L", (W, W), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((sz, sz), Image.LANCZOS)
save(sheet_hair(128, 40, 1.5), "sheet_hair")

# portrait masks: opaque outside a rounded square / a circle, clear inside (tinted to what's behind)
def inv_rrect(sz, r):
    W, R = sz * SS, r * SS
    m = Image.new("L", (W, W), 255)
    ImageDraw.Draw(m).rounded_rectangle([SS, SS, W - 1 - SS, W - 1 - SS], R, fill=0)
    white = Image.new("L", (W, W), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((sz, sz), Image.LANCZOS)
save(inv_rrect(96, 20), "pmask")
def inv_circle(sz):
    W = sz * SS
    m = Image.new("L", (W, W), 255)
    ImageDraw.Draw(m).ellipse([SS, SS, W - 1 - SS, W - 1 - SS], fill=0)
    white = Image.new("L", (W, W), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((sz, sz), Image.LANCZOS)
save(inv_circle(256), "pmask_circle")

# initials tiles: a diagonal light-to-dark wash (tinted)
tg = Image.new("L", (128, 128))
tgp = tg.load()
for y in range(128):
    for x in range(128):
        tgp[x, y] = int(255 - 95 * ((x + y) / 254))
save(Image.merge("RGBA", (tg, tg, tg, Image.new("L", (128, 128), 255))), "tile_grad")

# circles
def circle(sz, ring=0):
    W = sz * SS
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([0, 0, W - 1, W - 1], fill=255)
    if ring:
        d.ellipse([ring * SS, ring * SS, W - 1 - ring * SS, W - 1 - ring * SS], fill=0)
    white = Image.new("L", (W, W), 255)
    return Image.merge("RGBA", (white, white, white, m)).resize((sz, sz), Image.LANCZOS)
save(circle(64), "circle")
save(circle(64), "round")
save(circle(128, 8), "ring")

# soft glow
g = Image.new("L", (128, 128), 0)
ImageDraw.Draw(g).ellipse([24, 24, 104, 104], fill=255)
g = g.filter(ImageFilter.GaussianBlur(18))
save(Image.merge("RGBA", (Image.new("L", g.size, 255),) * 3 + (g,)), "glow")

# vignette
v = Image.new("L", (180, 320), 0)
vd = ImageDraw.Draw(v)
for y in range(320):
    for x in range(180):
        dx, dy = (x - 90) / 90, (y - 160) / 160
        vd.point((x, y), int(max(0, min(1, (dx * dx + dy * dy) ** 1.2 - 0.25)) * 170))
save(Image.merge("RGBA", (Image.new("L", v.size, 0),) * 3 + (v,)), "vignette")

# the app background: near-black with slow aurora glows (violet top-left, cyan right, magenta low)
bw_, bh_ = 360, 640
bg = Image.new("RGB", (bw_, bh_))
px = bg.load()
glows = [((0.05, 0.06), 290, (140, 30, 90)), ((1.0, 0.36), 250, (70, 30, 150)), ((0.3, 1.0), 300, (150, 50, 40))]
for y in range(bh_):
    for x in range(bw_):
        r, gg, b = 14.0, 8.0, 14.0
        for (cx, cy), rad, (gr, ggr, gb) in glows:
            k = max(0.0, 1 - math.hypot(x - bw_ * cx, y - bh_ * cy) / rad) ** 2
            r += gr * k * 0.55; gg += ggr * k * 0.55; b += gb * k * 0.55
        px[x, y] = (int(min(255, r)), int(min(255, gg)), int(min(255, b)))
bg = bg.filter(ImageFilter.GaussianBlur(6)).resize((720, 1280), Image.BICUBIC)
# a whisper of grain so the gradient doesn't band on cheap screens
import random
random.seed(7)
gp = bg.load()
for _ in range(60000):
    x, y = random.randrange(720), random.randrange(1280)
    c = gp[x, y]; d = random.choice((-3, 3))
    gp[x, y] = (max(0, c[0] + d), max(0, c[1] + d), max(0, c[2] + d))
bg.save(os.path.join(OUT, "bg_app.jpg"), quality=90)

# ---------------------------------------------------------------- icons (white, 96px)
def icon(name, fn, size=96):
    S = size * SS
    m = Image.new("L", (S, S), 0)
    fn(ImageDraw.Draw(m), S)
    white = Image.new("L", (S, S), 255)
    save(Image.merge("RGBA", (white, white, white, m)).resize((size, size), Image.LANCZOS), "ic_" + name)

def P(s, *pts):  # points in 0..1 units
    return [(x * s, y * s) for x, y in pts]

def office(d, s):
    d.rectangle(P(s, (0.28, 0.12), (0.72, 0.9)), fill=255)
    for r in range(5):
        for c in range(2):
            x, y = 0.36 + c * 0.17, 0.2 + r * 0.13
            d.rectangle(P(s, (x, y), (x + 0.1, y + 0.07)), fill=0)
    d.rectangle(P(s, (0.45, 0.78), (0.55, 0.9)), fill=0)
def district(d, s):
    d.rectangle(P(s, (0.1, 0.4), (0.32, 0.9)), fill=255)
    d.rectangle(P(s, (0.38, 0.1), (0.62, 0.9)), fill=255)
    d.rectangle(P(s, (0.68, 0.28), (0.9, 0.9)), fill=255)
    for y in (0.2, 0.32, 0.44, 0.56, 0.68):
        d.rectangle(P(s, (0.43, y), (0.57, y + 0.05)), fill=0)
def conference(d, s):
    d.polygon(P(s, (0.3, 0.55), (0.7, 0.55), (0.64, 0.9), (0.36, 0.9)), fill=255)
    d.rectangle(P(s, (0.25, 0.48), (0.75, 0.56)), fill=255)
    d.line(P(s, (0.5, 0.48), (0.5, 0.25)), fill=255, width=int(s * 0.04))
    d.ellipse(P(s, (0.42, 0.1), (0.58, 0.3)), fill=255)
def campus(d, s):
    d.polygon(P(s, (0.5, 0.18), (0.94, 0.38), (0.5, 0.58), (0.06, 0.38)), fill=255)
    d.polygon(P(s, (0.25, 0.48), (0.75, 0.48), (0.75, 0.72), (0.5, 0.82), (0.25, 0.72)), fill=255)
    d.line(P(s, (0.86, 0.4), (0.86, 0.72)), fill=255, width=int(s * 0.04))
def golf(d, s):
    d.line(P(s, (0.4, 0.12), (0.4, 0.85)), fill=255, width=int(s * 0.05))
    d.polygon(P(s, (0.42, 0.12), (0.82, 0.25), (0.42, 0.38)), fill=255)
    d.ellipse(P(s, (0.18, 0.8), (0.82, 0.94)), fill=255)
def bar(d, s):
    d.polygon(P(s, (0.18, 0.15), (0.82, 0.15), (0.5, 0.52)), fill=255)
    d.line(P(s, (0.5, 0.5), (0.5, 0.82)), fill=255, width=int(s * 0.06))
    d.rectangle(P(s, (0.3, 0.8), (0.7, 0.88)), fill=255)
    d.ellipse(P(s, (0.62, 0.06), (0.8, 0.24)), fill=0)
def restaurant(d, s):
    w = int(s * 0.06)
    d.line(P(s, (0.3, 0.12), (0.3, 0.9)), fill=255, width=w)
    for x in (0.22, 0.3, 0.38):
        d.line(P(s, (x, 0.12), (x, 0.36)), fill=255, width=int(s * 0.035))
    d.rectangle(P(s, (0.22, 0.34), (0.38, 0.42)), fill=255)
    d.ellipse(P(s, (0.58, 0.1), (0.78, 0.5)), fill=255)
    d.line(P(s, (0.68, 0.4), (0.68, 0.9)), fill=255, width=w)
def gym(d, s):
    d.rectangle(P(s, (0.2, 0.46), (0.8, 0.54)), fill=255)
    for x0 in (0.1, 0.72):
        d.rectangle(P(s, (x0, 0.28), (x0 + 0.08, 0.72)), fill=255)
    for x0 in (0.18, 0.8):
        d.rectangle(P(s, (x0 - 0.02, 0.34), (x0 + 0.04, 0.66)), fill=255)
def home(d, s):
    d.polygon(P(s, (0.5, 0.1), (0.92, 0.48), (0.08, 0.48)), fill=255)
    d.rectangle(P(s, (0.2, 0.46), (0.8, 0.9)), fill=255)
    d.rectangle(P(s, (0.43, 0.62), (0.57, 0.9)), fill=0)
def luxury(d, s):
    d.polygon(P(s, (0.22, 0.2), (0.78, 0.2), (0.94, 0.4), (0.5, 0.9), (0.06, 0.4)), fill=255)
    d.line(P(s, (0.06, 0.4), (0.94, 0.4)), fill=0, width=int(s * 0.03))
    d.line(P(s, (0.36, 0.2), (0.3, 0.4)), fill=0, width=int(s * 0.03))
    d.line(P(s, (0.64, 0.2), (0.7, 0.4)), fill=0, width=int(s * 0.03))
    d.line(P(s, (0.3, 0.4), (0.5, 0.9)), fill=0, width=int(s * 0.03))
    d.line(P(s, (0.7, 0.4), (0.5, 0.9)), fill=0, width=int(s * 0.03))
def airport(d, s):
    d.polygon(P(s, (0.46, 0.06), (0.54, 0.06), (0.56, 0.4), (0.92, 0.6), (0.92, 0.68), (0.56, 0.56),
                (0.55, 0.8), (0.66, 0.88), (0.66, 0.94), (0.5, 0.9), (0.34, 0.94), (0.34, 0.88),
                (0.45, 0.8), (0.44, 0.56), (0.08, 0.68), (0.08, 0.6), (0.44, 0.4)), fill=255)
def landmark(d, s):
    d.rectangle(P(s, (0.14, 0.28), (0.86, 0.9)), fill=255)
    d.rectangle(P(s, (0.1, 0.18), (0.9, 0.3)), fill=255)
    d.pieslice(P(s, (0.32, 0.42), (0.68, 0.78)), 180, 360, fill=0)
    d.rectangle(P(s, (0.32, 0.6), (0.68, 0.9)), fill=0)
def cash(d, s):
    d.ellipse(P(s, (0.08, 0.08), (0.92, 0.92)), fill=255)
    w = int(s * 0.06)
    d.line(P(s, (0.32, 0.3), (0.68, 0.3)), fill=0, width=w)
    d.line(P(s, (0.32, 0.43), (0.68, 0.43)), fill=0, width=w)
    d.arc(P(s, (0.2, 0.18), (0.6, 0.56)), 270, 90, fill=0, width=w)
    d.line(P(s, (0.4, 0.56), (0.64, 0.78)), fill=0, width=w)
def people(d, s):
    d.ellipse(P(s, (0.16, 0.18), (0.42, 0.44)), fill=255)
    d.pieslice(P(s, (0.04, 0.48), (0.54, 1.0)), 180, 360, fill=255)
    d.ellipse(P(s, (0.56, 0.12), (0.84, 0.4)), fill=255)
    d.pieslice(P(s, (0.44, 0.44), (0.96, 0.98)), 180, 360, fill=255)
def chart(d, s):
    for i, h in enumerate((0.35, 0.55, 0.45, 0.75)):
        x = 0.12 + i * 0.2
        d.rectangle(P(s, (x, 0.9 - h), (x + 0.14, 0.9)), fill=255)
    d.line(P(s, (0.06, 0.92), (0.94, 0.92)), fill=255, width=int(s * 0.03))
def briefcase(d, s):
    d.rounded_rectangle(P(s, (0.08, 0.3), (0.92, 0.86)), int(s * 0.08), fill=255)
    d.rounded_rectangle(P(s, (0.34, 0.14), (0.66, 0.34)), int(s * 0.05), outline=255, width=int(s * 0.06))
    d.rectangle(P(s, (0.08, 0.5), (0.92, 0.54)), fill=0)
def contacts(d, s):
    d.rounded_rectangle(P(s, (0.16, 0.08), (0.86, 0.92)), int(s * 0.06), fill=255)
    d.ellipse(P(s, (0.38, 0.22), (0.64, 0.48)), fill=0)
    d.pieslice(P(s, (0.28, 0.52), (0.74, 0.96)), 180, 360, fill=0)
    for y in (0.22, 0.42, 0.62):
        d.rectangle(P(s, (0.08, y), (0.2, y + 0.07)), fill=255)
def news(d, s):
    d.rounded_rectangle(P(s, (0.1, 0.14), (0.9, 0.86)), int(s * 0.05), fill=255)
    d.rectangle(P(s, (0.18, 0.24), (0.48, 0.48)), fill=0)
    for y in (0.26, 0.36, 0.46, 0.58, 0.68):
        x0 = 0.54 if y < 0.5 else 0.18
        d.rectangle(P(s, (x0, y), (0.82, y + 0.04)), fill=0)
def user(d, s):
    d.ellipse(P(s, (0.3, 0.08), (0.7, 0.48)), fill=255)
    d.pieslice(P(s, (0.12, 0.52), (0.88, 1.2)), 180, 360, fill=255)
def gear(d, s):
    c = s / 2
    for i in range(8):
        a = i * math.pi / 4
        d.line([(c, c), (c + math.cos(a) * s * 0.44, c + math.sin(a) * s * 0.44)], fill=255, width=int(s * 0.16))
    d.ellipse(P(s, (0.18, 0.18), (0.82, 0.82)), fill=255)
    d.ellipse(P(s, (0.37, 0.37), (0.63, 0.63)), fill=0)
def help_(d, s):
    d.ellipse(P(s, (0.06, 0.06), (0.94, 0.94)), fill=255)
    d.arc(P(s, (0.32, 0.2), (0.68, 0.54)), 180, 90, fill=0, width=int(s * 0.09))
    d.line(P(s, (0.5, 0.52), (0.5, 0.64)), fill=0, width=int(s * 0.09))
    d.ellipse(P(s, (0.44, 0.7), (0.56, 0.82)), fill=0)
def star(d, s):
    c = s / 2
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = s * (0.46 if i % 2 == 0 else 0.2)
        pts.append((c + math.cos(a) * r, c + math.sin(a) * r))
    d.polygon(pts, fill=255)
def clock(d, s):
    d.ellipse(P(s, (0.06, 0.06), (0.94, 0.94)), fill=255)
    w = int(s * 0.07)
    d.line(P(s, (0.5, 0.5), (0.5, 0.2)), fill=0, width=w)
    d.line(P(s, (0.5, 0.5), (0.72, 0.62)), fill=0, width=w)
def handshake(d, s):
    d.polygon(P(s, (0.04, 0.4), (0.3, 0.28), (0.56, 0.44), (0.4, 0.74), (0.04, 0.62)), fill=255)
    d.polygon(P(s, (0.96, 0.4), (0.7, 0.28), (0.44, 0.44), (0.6, 0.74), (0.96, 0.62)), fill=255)
    d.line(P(s, (0.4, 0.52), (0.6, 0.66)), fill=0, width=int(s * 0.03))
def rocket(d, s):
    d.polygon(P(s, (0.5, 0.04), (0.66, 0.3), (0.66, 0.7), (0.34, 0.7), (0.34, 0.3)), fill=255)
    d.polygon(P(s, (0.34, 0.5), (0.16, 0.76), (0.34, 0.7)), fill=255)
    d.polygon(P(s, (0.66, 0.5), (0.84, 0.76), (0.66, 0.7)), fill=255)
    d.polygon(P(s, (0.4, 0.74), (0.6, 0.74), (0.5, 0.96)), fill=255)
    d.ellipse(P(s, (0.43, 0.3), (0.57, 0.44)), fill=0)
def warning(d, s):
    d.polygon(P(s, (0.5, 0.06), (0.96, 0.9), (0.04, 0.9)), fill=255)
    d.line(P(s, (0.5, 0.36), (0.5, 0.62)), fill=0, width=int(s * 0.09))
    d.ellipse(P(s, (0.45, 0.7), (0.55, 0.8)), fill=0)
def lock(d, s):
    d.rounded_rectangle(P(s, (0.16, 0.44), (0.84, 0.92)), int(s * 0.06), fill=255)
    d.arc(P(s, (0.28, 0.1), (0.72, 0.6)), 180, 360, fill=255, width=int(s * 0.09))
    d.line(P(s, (0.28, 0.34), (0.28, 0.46)), fill=255, width=int(s * 0.09))
    d.line(P(s, (0.72, 0.34), (0.72, 0.46)), fill=255, width=int(s * 0.09))
def check(d, s):
    d.line(P(s, (0.14, 0.52), (0.4, 0.78), (0.88, 0.24)), fill=255, width=int(s * 0.13), joint="curve")
def up(d, s):
    d.polygon(P(s, (0.5, 0.1), (0.88, 0.52), (0.62, 0.52), (0.62, 0.9), (0.38, 0.9), (0.38, 0.52), (0.12, 0.52)), fill=255)
def down(d, s):
    d.polygon(P(s, (0.5, 0.9), (0.88, 0.48), (0.62, 0.48), (0.62, 0.1), (0.38, 0.1), (0.38, 0.48), (0.12, 0.48)), fill=255)
def mail(d, s):
    d.rounded_rectangle(P(s, (0.06, 0.2), (0.94, 0.8)), int(s * 0.05), fill=255)
    d.line(P(s, (0.08, 0.24), (0.5, 0.54), (0.92, 0.24)), fill=0, width=int(s * 0.06))
def product(d, s):
    d.polygon(P(s, (0.5, 0.06), (0.92, 0.28), (0.5, 0.5), (0.08, 0.28)), fill=255)
    d.polygon(P(s, (0.08, 0.34), (0.47, 0.56), (0.47, 0.96), (0.08, 0.74)), fill=255)
    d.polygon(P(s, (0.92, 0.34), (0.53, 0.56), (0.53, 0.96), (0.92, 0.74)), fill=255)
def bank(d, s):
    d.polygon(P(s, (0.5, 0.06), (0.94, 0.3), (0.06, 0.3)), fill=255)
    for x in (0.14, 0.34, 0.54, 0.74):
        d.rectangle(P(s, (x, 0.36), (x + 0.12, 0.78)), fill=255)
    d.rectangle(P(s, (0.06, 0.82), (0.94, 0.92)), fill=255)
def heart(d, s):
    d.ellipse(P(s, (0.06, 0.14), (0.52, 0.6)), fill=255)
    d.ellipse(P(s, (0.48, 0.14), (0.94, 0.6)), fill=255)
    d.polygon(P(s, (0.1, 0.46), (0.9, 0.46), (0.5, 0.92)), fill=255)
def bolt(d, s):
    d.polygon(P(s, (0.58, 0.04), (0.2, 0.56), (0.46, 0.56), (0.38, 0.96), (0.8, 0.4), (0.52, 0.4)), fill=255)
def calendar(d, s):
    d.rounded_rectangle(P(s, (0.08, 0.16), (0.92, 0.9)), int(s * 0.06), fill=255)
    d.rectangle(P(s, (0.08, 0.32), (0.92, 0.36)), fill=0)
    for x in (0.28, 0.72):
        d.rectangle(P(s, (x - 0.04, 0.06), (x + 0.04, 0.24)), fill=255)
    for r in range(3):
        for c in range(4):
            x, y = 0.18 + c * 0.18, 0.44 + r * 0.14
            d.rectangle(P(s, (x, y), (x + 0.1, y + 0.08)), fill=0)

for n, f in [("office", office), ("district", district), ("conference", conference), ("campus", campus),
             ("golf", golf), ("bar", bar), ("restaurant", restaurant), ("gym", gym), ("home", home),
             ("luxury", luxury), ("airport", airport), ("landmark", landmark), ("cash", cash),
             ("people", people), ("chart", chart), ("briefcase", briefcase), ("contacts", contacts),
             ("news", news), ("user", user), ("gear", gear), ("help", help_), ("star", star),
             ("clock", clock), ("handshake", handshake), ("rocket", rocket), ("warning", warning),
             ("lock", lock), ("check", check), ("up", up), ("down", down), ("mail", mail),
             ("product", product), ("bank", bank), ("heart", heart), ("bolt", bolt), ("calendar", calendar)]:
    icon(n, f)

def xmark(d, s):
    k = 0.07
    d.polygon(P(s, (0.2 - k, 0.2 + k), (0.2 + k, 0.2 - k), (0.8 + k, 0.8 - k), (0.8 - k, 0.8 + k)), fill=255)
    d.polygon(P(s, (0.8 - k, 0.2 - k), (0.8 + k, 0.2 + k), (0.2 + k, 0.8 + k), (0.2 - k, 0.8 - k)), fill=255)
def chat(d, s):
    d.rounded_rectangle(P(s, (0.06, 0.12), (0.94, 0.7)), int(s * 0.16), fill=255)
    d.polygon(P(s, (0.22, 0.62), (0.44, 0.66), (0.18, 0.9)), fill=255)
    for x in (0.3, 0.5, 0.7):
        d.ellipse(P(s, (x - 0.05, 0.36), (x + 0.05, 0.46)), fill=0)
def book(d, s):
    d.polygon(P(s, (0.06, 0.2), (0.48, 0.28), (0.48, 0.88), (0.06, 0.8)), fill=255)
    d.polygon(P(s, (0.94, 0.2), (0.52, 0.28), (0.52, 0.88), (0.94, 0.8)), fill=255)
def film(d, s):
    d.rounded_rectangle(P(s, (0.08, 0.2), (0.92, 0.8)), int(s * 0.06), fill=255)
    for x in (0.14, 0.3, 0.46, 0.62, 0.78):
        d.rectangle(P(s, (x, 0.25), (x + 0.08, 0.33)), fill=0)
        d.rectangle(P(s, (x, 0.67), (x + 0.08, 0.75)), fill=0)
    d.polygon(P(s, (0.42, 0.4), (0.62, 0.5), (0.42, 0.6)), fill=0)
def car(d, s):
    d.polygon(P(s, (0.22, 0.32), (0.78, 0.32), (0.9, 0.52), (0.1, 0.52)), fill=255)
    d.rounded_rectangle(P(s, (0.04, 0.48), (0.96, 0.74)), int(s * 0.06), fill=255)
    d.polygon(P(s, (0.28, 0.37), (0.48, 0.37), (0.48, 0.5), (0.2, 0.5)), fill=0)
    d.polygon(P(s, (0.52, 0.37), (0.72, 0.37), (0.8, 0.5), (0.52, 0.5)), fill=0)
    for x in (0.26, 0.74):
        d.ellipse(P(s, (x - 0.11, 0.62), (x + 0.11, 0.84)), fill=255)
        d.ellipse(P(s, (x - 0.05, 0.68), (x + 0.05, 0.78)), fill=0)
def tree(d, s):
    d.ellipse(P(s, (0.16, 0.06), (0.84, 0.66)), fill=255)
    d.rectangle(P(s, (0.44, 0.5), (0.56, 0.92)), fill=255)
    d.rectangle(P(s, (0.1, 0.88), (0.9, 0.94)), fill=255)
def flame(d, s):
    d.polygon(P(s, (0.5, 0.04), (0.78, 0.4), (0.84, 0.66), (0.5, 0.96), (0.16, 0.66), (0.26, 0.42), (0.38, 0.52)), fill=255)
    d.ellipse(P(s, (0.16, 0.42), (0.84, 0.96)), fill=255)
    d.ellipse(P(s, (0.36, 0.62), (0.64, 0.9)), fill=0)
def eye(d, s):
    d.ellipse(P(s, (0.04, 0.26), (0.96, 0.74)), fill=255)
    d.ellipse(P(s, (0.3, 0.3), (0.7, 0.7)), fill=0)
    d.ellipse(P(s, (0.4, 0.4), (0.6, 0.6)), fill=255)
def phone(d, s):
    d.rounded_rectangle(P(s, (0.26, 0.04), (0.74, 0.96)), int(s * 0.1), fill=255)
    d.rectangle(P(s, (0.32, 0.14), (0.68, 0.8)), fill=0)
    d.ellipse(P(s, (0.46, 0.84), (0.54, 0.92)), fill=0)
def couch(d, s):
    d.rounded_rectangle(P(s, (0.16, 0.28), (0.84, 0.6)), int(s * 0.08), fill=255)
    d.rounded_rectangle(P(s, (0.04, 0.46), (0.96, 0.76)), int(s * 0.08), fill=255)
    d.rectangle(P(s, (0.1, 0.76), (0.16, 0.88)), fill=255)
    d.rectangle(P(s, (0.84, 0.76), (0.9, 0.88)), fill=255)
def ring_(d, s):
    d.ellipse(P(s, (0.16, 0.3), (0.84, 0.96)), fill=255)
    d.ellipse(P(s, (0.26, 0.4), (0.74, 0.86)), fill=0)
    d.polygon(P(s, (0.36, 0.06), (0.64, 0.06), (0.74, 0.18), (0.5, 0.34), (0.26, 0.18)), fill=255)
# a vertical fade: clear at the top, solid at the bottom (for text over photos)
fd = Image.new("L", (16, 256))
for y in range(256):
    for x in range(16):
        fd.putpixel((x, y), int(255 * min(1, max(0, (y / 255) ** 1.6))))
save(Image.merge("RGBA", (Image.new("L", (16, 256), 0),) * 3 + (fd,)), "fade")
for n, f in [("x", xmark), ("chat", chat), ("book", book), ("film", film), ("car", car), ("tree", tree),
             ("flame", flame), ("eye", eye), ("phone", phone), ("couch", couch), ("ringgem", ring_)]:
    icon(n, f)
print("ok")

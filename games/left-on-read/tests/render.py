"""Draw a GUI dump (from tests/gui_stub.lua) to a PNG, approximating Defold's GUI.
Usage: python3 tests/render.py dump.json out.png [game_dir]"""
import json, sys, os
from PIL import Image, ImageDraw, ImageFont

dump, out = sys.argv[1], sys.argv[2]
gdir = sys.argv[3] if len(sys.argv) > 3 else "."
W, H = 720, 1280
FONTS = {"title": ("space_grotesk_bold.ttf", 46), "head": ("space_grotesk_bold.ttf", 30), "body": ("inter.ttf", 26),
         "bold": ("inter_semibold.ttf", 26), "small": ("inter.ttf", 22), "tiny": ("inter_medium.ttf", 19), "num": ("space_grotesk_bold.ttf", 24)}
fcache, tcache = {}, {}

def font(name, scale=1.0):
    f, size = FONTS.get(name, FONTS["body"])
    key = (f, round(size * scale))
    if key not in fcache:
        fcache[key] = ImageFont.truetype(os.path.join(gdir, "assets/fonts", f), max(6, key[1]))
    return fcache[key]

def tex(path):
    if path not in tcache:
        tcache[path] = Image.open(os.path.join(gdir, path.lstrip("/"))).convert("RGBA")
    return tcache[path]

def tint(im, c):
    r, g, b, a = im.split()
    r = r.point(lambda v: min(255, int(v * c[0])))
    g = g.point(lambda v: min(255, int(v * c[1])))
    b = b.point(lambda v: min(255, int(v * c[2])))
    a = a.point(lambda v: int(v * c[3]))
    return Image.merge("RGBA", (r, g, b, a))

def slice9(im, w, h, s):
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    l, t, r, b = [int(v) for v in s]
    iw, ih = im.size
    l, r = min(l, w // 2, iw // 2), min(r, w // 2, iw // 2)
    t, b = min(t, h // 2, ih // 2), min(b, h // 2, ih // 2)
    outi = Image.new("RGBA", (w, h))
    xs = [(0, l, 0, l), (l, iw - r, l, w - r), (iw - r, iw, w - r, w)]
    ys = [(0, t, 0, t), (t, ih - b, t, h - b), (ih - b, ih, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if sx1 <= sx0 or sy1 <= sy0 or dx1 <= dx0 or dy1 <= dy0:
                continue
            outi.paste(im.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0)), (dx0, dy0))
    return outi

canvas = Image.new("RGBA", (W, H), (13, 20, 36, 255))
for n in json.load(open(dump)):
    c = n["c"]
    if c[3] <= 0.003:
        continue
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if n["k"] == "box":
        w, h = n["w"], n["h"]
        x0, y0 = n["x"] - w / 2, H - (n["y"] + h / 2)
        if w < 0.5 or h < 0.5:
            continue
        if n["tex"]:
            im = tex(n["tex"])
            im = slice9(im, w, h, n["sl"]) if n["sl"] else im.resize((max(1, int(round(w))), max(1, int(round(h)))))
            im = tint(im, c)
            layer.paste(im, (int(round(x0)), int(round(y0))), im)
        else:
            ImageDraw.Draw(layer).rectangle([x0, y0, x0 + w, y0 + h], fill=tuple(int(min(1, v) * 255) for v in c))
    else:
        f = font(n["f"], n["s"])
        txt = n["t"]
        d = ImageDraw.Draw(layer)
        lines = txt.split("\n")
        size = FONTS.get(n["f"], FONTS["body"])[1] * n["s"]
        lh = size * 1.22
        x, y = n["x"], H - n["y"]
        for i, line in enumerate(lines):
            tw = d.textlength(line, font=f)
            if n["p"] in ("n", "center"):
                lx = x - tw / 2
            elif n["p"] == "ne":
                lx = x - tw
            else:
                lx = x
            d.text((lx, y + i * lh), line, font=f, fill=tuple(int(min(1, v) * 255) for v in c))
    if n["clip"]:
        cx0, cy0, cx1, cy1 = n["clip"]
        if cx1 <= cx0 or cy1 <= cy0:
            continue
        mask = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mask).rectangle([cx0, H - cy1, cx1, H - cy0], fill=255)
        empty = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer = Image.composite(layer, empty, mask)
    canvas = Image.alpha_composite(canvas, layer)
canvas.convert("RGB").save(out)
print("wrote", out)

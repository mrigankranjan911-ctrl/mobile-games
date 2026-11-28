"""Procedural sprites for the living map (all generated here, so no licence issues).
Writes small PNGs into assets/ui/ with the fx_ prefix."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui")
S = 4  # supersample


def save(img, name, size):
    img = img.resize(size, Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))


def radial(name, px, color, falloff=2.0):
    img = Image.new("RGBA", (px, px))
    c = px / 2
    for y in range(px):
        for x in range(px):
            d = math.hypot(x - c + 0.5, y - c + 0.5) / c
            a = max(0.0, 1 - d) ** falloff
            img.putpixel((x, y), color + (int(255 * a),))
    img.save(os.path.join(OUT, name + ".png"))


def puff():
    random.seed(3)
    img = Image.new("RGBA", (64 * S, 64 * S))
    d = ImageDraw.Draw(img)
    for _ in range(9):
        r = random.randint(10, 18) * S
        x = random.randint(22, 42) * S
        y = random.randint(22, 42) * S
        d.ellipse((x - r, y - r, x + r, y + r), fill=(235, 232, 225, 70))
    img = img.filter(ImageFilter.GaussianBlur(6 * S))
    save(img, "fx_puff", (64, 64))


def bird():
    img = Image.new("RGBA", (32 * S, 16 * S))
    d = ImageDraw.Draw(img)
    col = (40, 32, 28, 255)
    d.line([(2 * S, 4 * S), (9 * S, 8 * S), (16 * S, 11 * S)], fill=col, width=3 * S, joint="curve")
    d.line([(30 * S, 4 * S), (23 * S, 8 * S), (16 * S, 11 * S)], fill=col, width=3 * S, joint="curve")
    save(img, "fx_bird", (32, 16))


def leaf(name, col):
    img = Image.new("RGBA", (16 * S, 16 * S))
    d = ImageDraw.Draw(img)
    d.ellipse((3 * S, 5 * S, 13 * S, 11 * S), fill=col + (255,))
    d.line([(3 * S, 8 * S), (13 * S, 8 * S)], fill=(60, 45, 25, 255), width=S)
    save(img.rotate(35, resample=Image.BICUBIC), name, (16, 16))


def eye():
    img = Image.new("RGBA", (32 * S, 16 * S))
    d = ImageDraw.Draw(img)
    glow = Image.new("RGBA", img.size)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((2 * S, 2 * S, 30 * S, 14 * S), fill=(200, 255, 120, 140))
    glow = glow.filter(ImageFilter.GaussianBlur(3 * S))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.ellipse((9 * S, 5 * S, 23 * S, 11 * S), fill=(235, 255, 150, 255))
    d.ellipse((14 * S, 5 * S, 18 * S, 11 * S), fill=(30, 40, 10, 255))
    save(img, "fx_eye", (32, 16))


def walker(name, tunic, hood=None, dress=False):
    w, h = 12, 22
    img = Image.new("RGBA", (w * S, h * S))
    d = ImageDraw.Draw(img)
    outline = (35, 25, 20, 255)
    # legs
    if not dress:
        d.rectangle((4 * S, 15 * S, 5.5 * S, 21 * S), fill=(60, 45, 35, 255))
        d.rectangle((6.5 * S, 15 * S, 8 * S, 21 * S), fill=(60, 45, 35, 255))
        d.rounded_rectangle((2.5 * S, 7 * S, 9.5 * S, 16 * S), radius=2 * S, fill=tunic + (255,), outline=outline, width=S // 2)
    else:
        d.polygon([(4 * S, 7 * S), (8 * S, 7 * S), (10.5 * S, 21 * S), (1.5 * S, 21 * S)], fill=tunic + (255,), outline=outline)
    # head
    skin = (225, 185, 150, 255)
    d.ellipse((3.5 * S, 1 * S, 8.5 * S, 6.5 * S), fill=hood + (255,) if hood else skin, outline=outline, width=S // 2)
    if hood:
        d.ellipse((4.8 * S, 2.6 * S, 7.6 * S, 6 * S), fill=skin)
    save(img, name, (w * 2, h * 2))


def carriage():
    w, h = 64, 30
    img = Image.new("RGBA", (w * S, h * S))
    d = ImageDraw.Draw(img)
    ol = (30, 20, 15, 255)
    # horse
    d.rounded_rectangle((2 * S, 9 * S, 18 * S, 17 * S), radius=3 * S, fill=(230, 225, 215, 255), outline=ol, width=S)
    d.polygon([(2 * S, 11 * S), (0, 4 * S), (5 * S, 3 * S), (6 * S, 10 * S)], fill=(230, 225, 215, 255), outline=ol)
    for lx in (4, 8, 13, 16):
        d.line([(lx * S, 16 * S), (lx * S, 24 * S)], fill=ol, width=S + 2)
    # shafts
    d.line([(16 * S, 14 * S), (26 * S, 16 * S)], fill=ol, width=S)
    # coach body
    d.rounded_rectangle((24 * S, 3 * S, 58 * S, 21 * S), radius=4 * S, fill=(105, 30, 35, 255), outline=ol, width=S)
    d.rectangle((24 * S, 1 * S, 58 * S, 4 * S), fill=(200, 160, 60, 255), outline=ol)
    d.rectangle((30 * S, 7 * S, 38 * S, 13 * S), fill=(240, 210, 130, 255), outline=ol)
    d.rectangle((44 * S, 7 * S, 52 * S, 13 * S), fill=(240, 210, 130, 255), outline=ol)
    # wheels
    for cx in (30, 52):
        d.ellipse(((cx - 5) * S, 19 * S, (cx + 5) * S, 29 * S), fill=(70, 50, 35, 255), outline=ol, width=S)
        d.ellipse(((cx - 1.5) * S, 22.5 * S, (cx + 1.5) * S, 25.5 * S), fill=(200, 160, 60, 255))
    save(img, "fx_cart", (w, h))


def streak():
    img = Image.new("RGBA", (64 * S, 12 * S))
    d = ImageDraw.Draw(img)
    d.ellipse((4 * S, 4 * S, 60 * S, 8 * S), fill=(235, 250, 255, 200))
    img = img.filter(ImageFilter.GaussianBlur(1.5 * S))
    save(img, "fx_streak", (64, 12))


if __name__ == "__main__":
    radial("fx_glow", 64, (255, 255, 255), 1.6)
    radial("fx_spark", 24, (255, 255, 255), 3.0)
    puff(); bird(); eye(); carriage(); streak()
    leaf("fx_leaf1", (120, 150, 50)); leaf("fx_leaf2", (200, 120, 40))
    walker("fx_walk1", (150, 40, 40)); walker("fx_walk2", (50, 80, 140))
    walker("fx_walk3", (200, 170, 90), dress=True); walker("fx_walk4", (70, 110, 60), hood=(70, 110, 60))
    walker("fx_walk5", (120, 60, 130), dress=True); walker("fx_walk6", (110, 85, 60), hood=(90, 70, 50))
    print("ok")

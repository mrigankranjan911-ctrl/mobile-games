"""The Gentleman's icon (ours, CC0): a hat, two embers and a horned shadow. Usage: python3 tools/make_icon.py (from the game folder)"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, os
S = 1024
yy, xx = np.mgrid[0:S, 0:S]; r = np.hypot(xx / S - .5, yy / S - .58)
bg = np.clip(np.array([190, 18, 40]) * (1 - np.clip(r * 1.5, 0, 1))[..., None] + np.array([22, 6, 12]), 0, 255).astype(np.uint8); bg = Image.fromarray(bg)
def fig(scale):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im); k = scale; c = S / 2
    P = lambda x, y: (c + x * k, c + y * k); ink = (10, 4, 7, 255)
    d.ellipse([*P(-150, -120), *P(150, 250)], fill=ink); d.polygon([P(-330, 400), P(-250, 250), P(-90, 200), P(90, 200), P(250, 250), P(330, 400)], fill=ink)
    d.polygon([P(-150, -110), P(-168, -330), P(-60, -372), P(0, -346), P(60, -372), P(168, -330), P(150, -110)], fill=ink); d.ellipse([*P(-330, -150), *P(330, -62)], fill=ink)
    d.polygon([P(-152, -168), P(152, -168), P(150, -118), P(-150, -118)], fill=(200, 24, 46, 255))
    gl = Image.new("RGBA", (S, S), (255, 110, 40, 0)); g = ImageDraw.Draw(gl)
    for s in (-1, 1): g.ellipse([*P(s * 64 - 46, 10), *P(s * 64 + 46, 70)], fill=(255, 110, 40, 230))
    im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(26 * k))); d = ImageDraw.Draw(im)
    for s in (-1, 1): d.ellipse([*P(s * 64 - 32, 26), *P(s * 64 + 32, 54)], fill=(255, 226, 170, 255))
    return im
full = bg.convert("RGBA"); full.alpha_composite(fig(1.05)); m = Image.new("L", (S, S), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, S - 1, S - 1], S * .22, fill=255)
leg = Image.new("RGBA", (S, S), (0, 0, 0, 0)); leg.paste(full, (0, 0), m)
for n in (36, 48, 72, 96, 144, 192): leg.resize((n, n), Image.LANCZOS).save("res/android/icon_%dx%d.png" % (n, n))
fg = fig(.72)
for dens, n in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
    p = "bundle/android/res/mipmap-" + dens; os.makedirs(p, exist_ok=True); bg.resize((n, n), Image.LANCZOS).save(p + "/ic_launcher_bg.png"); fg.resize((n, n), Image.LANCZOS).save(p + "/ic_launcher_fg.png")
leg.resize((256, 256), Image.LANCZOS).save("/tmp/icon.png")

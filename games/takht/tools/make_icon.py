"""Takht's icon (ours, CC0): an empty throne against the sun. Usage: python3 tools/make_icon.py (from the game folder)"""
import cairocffi as cairo, math, numpy as np, os
from PIL import Image, ImageDraw
S = 1024; hx = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def toimg(s): a = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(S, S, 4)[..., [2, 1, 0, 3]].astype(np.float32).copy(); al = a[..., 3:4] / 255; a[..., :3] = np.where(al > 0, a[..., :3] / np.maximum(al, 1e-4), 0); return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
def bg():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(s); g = cairo.LinearGradient(0, 0, 0, S)
    for p, k in ((0, "1c1440"), (.45, "8a2c48"), (.8, "ec8a3c"), (1, "f8c060")): g.add_color_stop_rgb(p, *hx(k))
    c.set_source(g); c.paint(); return toimg(s)
def fig(k):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S); c = cairo.Context(s); c.translate(S / 2, S / 2); c.scale(k, k); c.translate(-512, -512)
    g = cairo.RadialGradient(512, 520, 60, 512, 520, 400); g.add_color_stop_rgba(0, 1, .93, .7, .95); g.add_color_stop_rgba(.62, 1, .84, .5, .9); g.add_color_stop_rgba(.64, 1, .8, .45, .35); g.add_color_stop_rgba(1, 1, .7, .3, 0); c.set_source(g); c.arc(512, 520, 400, 0, 7); c.fill()
    ink = hx("2a0e24"); c.set_source_rgb(*ink); c.move_to(262, 400); c.curve_to(330, 250, 694, 250, 762, 400); c.close_path(); c.fill(); c.move_to(470, 282); c.curve_to(440, 220, 480, 190, 512, 146); c.curve_to(544, 190, 584, 220, 554, 282); c.fill(); c.rectangle(508, 92, 8, 60); c.fill(); c.arc(512, 108, 12, 0, 7); c.fill()
    for x in (292, 700): c.rectangle(x, 390, 32, 390); c.fill()
    for i in range(9): c.arc(290 + i * 55.5, 412, 17, 0, 7); c.fill()
    c.move_to(380, 780); c.line_to(380, 560); c.curve_to(380, 480, 450, 470, 512, 430); c.curve_to(574, 470, 644, 480, 644, 560); c.line_to(644, 780); c.close_path(); c.fill(); c.rectangle(240, 720, 544, 70); c.fill(); c.rectangle(200, 790, 624, 60); c.fill()
    c.set_source_rgb(*hx("c8203a")); c.rectangle(420, 660, 184, 60); c.fill(); c.set_source_rgb(*hx("f0b848")); c.arc(512, 550, 34, 0, 7); c.fill(); c.set_source_rgb(*hx("c8203a")); c.arc(512, 550, 18, 0, 7); c.fill(); c.set_source_rgb(*hx("f0b848")); c.rectangle(240, 716, 544, 10); c.fill(); c.rectangle(262, 392, 500, 10); c.fill()
    return toimg(s)
B = bg(); full = B.copy(); full.alpha_composite(fig(1.0)); m = Image.new("L", (S, S), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, S - 1, S - 1], S * .22, fill=255); leg = Image.new("RGBA", (S, S), (0, 0, 0, 0)); leg.paste(full, (0, 0), m)
for n in (36, 48, 72, 96, 144, 192): leg.resize((n, n), Image.LANCZOS).save("res/android/icon_%dx%d.png" % (n, n))
F = fig(.66)
for dens, n in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
    p = "bundle/android/res/mipmap-" + dens; os.makedirs(p, exist_ok=True); B.resize((n, n), Image.LANCZOS).save(p + "/ic_launcher_bg.png"); F.resize((n, n), Image.LANCZOS).save(p + "/ic_launcher_fg.png")
leg.resize((256, 256), Image.LANCZOS).save("/tmp/icon.png")

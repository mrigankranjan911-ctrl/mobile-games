"""The Gentleman's button, picture fade and app background, drawn in code (ours, CC0). The rest of assets/ui comes from make_ui.py.
Usage: python3 tools/make_chrome.py   (from the game folder)"""
from PIL import Image, ImageDraw
import numpy as np
W = H = 96; S = 4
m = Image.new("L", (W * S, H * S), 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, W * S - 1, H * S - 1], 24 * S, fill=255); m = m.resize((W, H), Image.LANCZOS)
y = np.linspace(0, 1, H)[:, None, None]; c = np.repeat(np.array([206, 24, 48]) * (1 - y) + np.array([138, 8, 28]) * y, W, 1); c[1:3] = c[1:3] * .8 + 50
im = Image.fromarray(c.clip(0, 255).astype(np.uint8)).convert("RGBA"); im.putalpha(m); im.save("assets/ui/btn_grad.png")
t = np.clip(np.linspace(0, 1.06, 128), 0, 1); a = t * t * (3 - 2 * t)          # reaches solid just before the bottom edge
f = np.zeros((128, 8, 4), np.uint8); f[..., :3] = (14, 9, 11); f[..., 3] = (a * 255)[:, None]; Image.fromarray(f, "RGBA").save("assets/ui/fade.png")
h, w = 800, 450; yy, xx = np.mgrid[0:h, 0:w]; t = (yy / h)[..., None]
g = np.exp(-(((xx / w - .5) * 1.6) ** 2 + ((yy / h - 1.05) * 1.8) ** 2) * 2.2)[..., None] * np.array([46, 10, 12])
o = np.array([12, 8, 10]) * (1 - t) + np.array([26, 12, 14]) * t + g + np.random.default_rng(1).normal(0, 1.6, (h, w))[..., None]
Image.fromarray(o.clip(0, 255).astype(np.uint8)).save("assets/scenes/bg.jpg", quality=92)

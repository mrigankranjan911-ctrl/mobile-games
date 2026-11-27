# Stage 3: cut hairstyles, measure their face opening, and fit them to each head.
import numpy as np, json, sys
from PIL import Image
from scipy import ndimage
OUT = "/home/claude/mobile-games/games/crown-hearth/assets/face/"
D = "/home/claude/art/face/"
sheet = Image.open("/home/claude/art/zip/Generated Image-9.png").convert("RGBA")
A = np.asarray(sheet).astype(float) / 255
H, W = A.shape[:2]
NAMES = ["Cropped", "Tousled", "Long and straight", "Long waves", "Topknot", "Twin braids", "Bob", "Ponytail", "Mohawk"]
styles = {}
for r in range(3):
    for c in range(3):
        cell = A[r * H // 3 + 8:(r + 1) * H // 3 - 8, c * W // 3 + 8:(c + 1) * W // 3 - 8].copy()
        rgb, al = cell[..., :3], cell[..., 3]
        # remove coloured artefacts and specks: hair is near-grey
        sat = rgb.max(-1) - rgb.min(-1)
        al = al * np.clip(1 - (sat - 0.12) / 0.1, 0, 1)
        lab, n = ndimage.label(al > 0.3)
        if n:
            sizes = ndimage.sum(np.ones_like(al), lab, range(1, n + 1))
            keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 0.05 * sizes.max()])
            al = al * ndimage.binary_dilation(keep, iterations=2)
        ys, xs = np.where(al > 0.1)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        rgb, al = rgb[y0:y1, x0:x1], al[y0:y1, x0:x1]
        L = rgb[..., 0] * 0.3 + rgb[..., 1] * 0.59 + rgb[..., 2] * 0.11
        mean = L[al > 0.3].mean()
        Ln = np.clip(L / mean * 0.72, 0, 1)
        h, w = al.shape
        # face opening: in the middle column, first transparent run under the hair crown
        mid = al[:, w // 2 - 3:w // 2 + 4].mean(1)
        top = int(np.argmax(mid > 0.5))
        below = np.where(mid[top:] < 0.2)[0]
        hairline = top + (below[0] if len(below) else int(h * 0.3))
        rows = al[min(h - 1, hairline + 6)]
        cx = w // 2
        l = cx; rr = cx
        while l > 0 and rows[l] < 0.3: l -= 1
        while rr < w - 1 and rows[rr] < 0.3: rr += 1
        opening = rr - l if (rr - l) > w * 0.2 and len(below) else w * 0.62
        i = r * 3 + c + 1
        img = np.dstack([Ln, Ln, Ln, al])
        Image.fromarray((img * 255).astype(np.uint8), "RGBA").save(OUT + f"hair_{i}.png", optimize=True)
        styles[i] = {"name": NAMES[i - 1], "w": int(w), "h": int(h), "hairline": int(hairline), "opening": float(opening), "cx": float((l + rr) / 2 if len(below) else w / 2)}
        print(i, NAMES[i - 1], styles[i])
json.dump(styles, open(D + "hair.json", "w"))

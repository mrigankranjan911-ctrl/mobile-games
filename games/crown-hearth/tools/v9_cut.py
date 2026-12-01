#!/usr/bin/env python3
"""Art pack v9, step 1: key out the #00FF00 and find every separate part on the B sheets.
Writes /tmp/p9/parts/<sheet>_<row>_<col>.png (cropped RGBA) and prints their boxes.
Usage: python3 tools/v9_cut.py /tmp/p9/B /tmp/p9/parts"""
import sys, os, json
import numpy as np
from PIL import Image
from scipy import ndimage

def key(img):
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # how green-screen a pixel is: green well above both other channels
    gs = g - np.maximum(r, b)
    # soft edge: opaque below 90 of excess green, gone by 170 (the screen itself is ~250)
    alpha = np.clip(1.0 - (gs - 90) / 80.0, 0, 1)
    # inside a part nothing is see-through, even greenish-grey cloth: fill the holes of the solid mask
    solid = ndimage.binary_fill_holes(ndimage.binary_closing(gs < 130, iterations=2)) & ~ndimage.binary_dilation(gs > 175, iterations=1)
    core = ndimage.binary_erosion(solid, iterations=2)
    alpha = np.where(core, 1.0, np.where(solid, np.maximum(alpha, 0.6), alpha))
    # despill: green never rises above red/blue at the edges
    edge = ~core
    g2 = np.where(edge, np.minimum(g, np.maximum(r, b) * 1.02 + 2), np.minimum(g, np.maximum(r, b) + 60))
    out = np.dstack([r, g2, b, alpha * 255]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

def parts(rgba, min_area=600):
    al = np.asarray(rgba)[..., 3] > 40
    al = ndimage.binary_closing(al, iterations=3)
    lab, n = ndimage.label(al)
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        if sl is None:
            continue
        area = int((lab[sl] == i + 1).sum())
        if area < min_area:
            continue
        y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
        out.append((x0, y0, x1, y1, area, i + 1))
    return out, lab

def main(src, dst):
    os.makedirs(dst, exist_ok=True)
    meta = {}
    for fn in sorted(os.listdir(src)):
        if not fn.endswith(".png"):
            continue
        sheet = fn.split("_")[0]
        rgba = key(Image.open(os.path.join(src, fn)))
        boxes, lab = parts(rgba)
        # rows by vertical centre, then left to right
        boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
        rows = []
        for b in boxes:
            cy = (b[1] + b[3]) / 2
            if rows and abs(cy - rows[-1][0]) < 110:
                rows[-1][1].append(b)
            else:
                rows.append([cy, [b]])
        arr = np.asarray(rgba).copy()
        for ri, (_, bs) in enumerate(rows):
            bs.sort(key=lambda b: b[0])
            for ci, (x0, y0, x1, y1, area, li) in enumerate(bs):
                pad = 4
                X0, Y0, X1, Y1 = max(0, x0 - pad), max(0, y0 - pad), min(arr.shape[1], x1 + pad), min(arr.shape[0], y1 + pad)
                crop = arr[Y0:Y1, X0:X1].copy()
                # keep only this part (neighbours that poke into the box are cut away)
                mask = ndimage.binary_dilation(lab[Y0:Y1, X0:X1] == li, iterations=3)
                crop[..., 3] = np.where(mask, crop[..., 3], 0)
                name = f"{sheet}_{ri}_{ci}"
                Image.fromarray(crop, "RGBA").save(os.path.join(dst, name + ".png"))
                meta[name] = [X0, Y0, X1, Y1]
                print(name, X0, Y0, X1 - X0, Y1 - Y0)
    json.dump(meta, open(os.path.join(dst, "boxes.json"), "w"), indent=1)

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

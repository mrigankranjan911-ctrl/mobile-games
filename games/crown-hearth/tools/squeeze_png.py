#!/usr/bin/env python3
"""Recompress PNGs to 256-colour palettes (alpha kept) when that saves at least 25% and keeps quality >= 85.
python3 -I tools/squeeze_png.py <file.png> ...   (in place; prints what it saved)"""
import sys, os, io
from PIL import Image
import imagequant
total0 = total1 = 0
for f in sys.argv[1:]:
    b0 = os.path.getsize(f)
    im = Image.open(f).convert("RGBA")
    try:
        q = imagequant.quantize_pil_image(im, dithering_level=0.9, max_colors=256, min_quality=85, max_quality=100)
    except Exception:
        continue                      # can't reach the quality floor: leave it
    buf = io.BytesIO(); q.save(buf, "PNG", optimize=True)
    total0 += b0
    if buf.tell() < b0 * 0.75:
        open(f, "wb").write(buf.getvalue()); total1 += buf.tell()
    else:
        total1 += b0
print("before %.2f MB, after %.2f MB" % (total0 / 1e6, total1 / 1e6))

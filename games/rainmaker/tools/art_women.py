"""Cut the dating-pool sheets (art pack v1, thread 3) into portraits w_<city>_<NN>.jpg.
Each city has 9 sheets of 6 (sheets 1-3 girl next door, 4-6 stylish, 7-8 glamorous, 9 celebrity),
so NN runs 01..54 and the game reads the tier from it.
Usage: python3 tools/art_women.py <dir>
Files are matched by a city name and a sheet number in their path, e.g. "Delhi/03.png" or "mumbai_7.png"."""
import sys, os, re, glob
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
CITIES = {"delhi": "delhi", "gurgaon": "delhi", "mumbai": "mumbai", "bengaluru": "bengaluru", "bangalore": "bengaluru",
          "san francisco": "sanfrancisco", "sanfrancisco": "sanfrancisco", "san_francisco": "sanfrancisco", "los angeles": "losangeles",
          "losangeles": "losangeles", "los_angeles": "losangeles", "new york": "newyork", "newyork": "newyork", "new_york": "newyork",
          "london": "london", "melbourne": "melbourne"}
done = 0
for f in sorted(glob.glob(os.path.join(sys.argv[1], "**", "*.*"), recursive=True)):
    low = f.lower().replace("-", " ")
    city = next((v for k, v in CITIES.items() if k in low), None)
    nums = re.findall(r"(\d+)", os.path.relpath(f, sys.argv[1]))
    if not city or not nums:
        print("skip", f); continue
    sheet = int(nums[-1])
    if not 1 <= sheet <= 9:
        print("skip (sheet number)", f); continue
    im = Image.open(f).convert("RGB")
    cw, ch = im.width / 3, im.height / 2
    for i in range(6):
        c, r = i % 3, i // 3
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        s = min(cell.size)
        cell = cell.crop(((cell.width - s) // 2, 0, (cell.width - s) // 2 + s, s)).resize((320, 320), Image.LANCZOS)
        cell.save(os.path.join(ROOT, "assets/portraits", "w_%s_%02d.jpg" % (city, (sheet - 1) * 6 + i + 1)), quality=84, optimize=True)
    done += 1
print(done, "sheets cut")

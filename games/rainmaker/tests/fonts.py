"""Every font must carry the full printable ASCII set plus our extra symbols (a Defold font's
`characters` field REPLACES the default set; 0.2.0 shipped with no letters because of it)."""
import glob, re, sys, os
d = sys.argv[1] if len(sys.argv) > 1 else "."
need = set(chr(c) for c in range(32, 127)) | set("₹·—–")
bad = 0
for f in glob.glob(os.path.join(d, "main/fonts/*.font")):
    m = re.search(r'^characters: "(.*)"$', open(f, encoding="utf-8").read(), re.M)
    have = set(m.group(1).encode().decode("unicode_escape").encode("latin-1").decode("utf-8")) if m else None
    if have is not None and not need <= have:
        print("MISSING in", f, "".join(sorted(need - have))); bad += 1
# every character the game's text uses (inside string literals) must be in every font (0.5.3)
used = set()
for f in glob.glob(os.path.join(d, "game/*.lua")):
    for line in open(f, encoding="utf-8"):
        code = line.split("--", 1)[0] if not line.strip().startswith("--") else ""
        for lit in re.findall(r'"((?:[^"\\]|\\.)*)"', code):
            used |= set(lit)
for f in glob.glob(os.path.join(d, "main/fonts/*.font")):
    m = re.search(r'^characters: "(.*)"$', open(f, encoding="utf-8").read(), re.M)
    if not m: continue
    have = set(m.group(1).encode().decode("unicode_escape").encode("latin-1").decode("utf-8"))
    miss = sorted(c for c in used if ord(c) > 126 and c not in have)
    if miss:
        print("TEXT uses glyphs missing in", os.path.basename(f), " ".join(miss)); bad += 1
print("fonts ok" if not bad else "fonts BROKEN"); sys.exit(bad)

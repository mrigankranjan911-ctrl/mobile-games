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
print("fonts ok" if not bad else "fonts BROKEN"); sys.exit(bad)

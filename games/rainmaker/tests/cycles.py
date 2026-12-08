"""Defold's builder refuses require() cycles it can see in the source (literal module names).
Lazy requires through a variable (local MOD = "game.x"; require(MOD)) are invisible to it.
Usage: python3 tests/cycles.py <game dir>"""
import re, os, sys
d = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "game")
g = {}
for f in os.listdir(d):
    if f.endswith(".lua"):
        src = open(os.path.join(d, f)).read()
        g["game." + f[:-4]] = set(re.findall(r'require\(\s*"(game\.[a-z_0-9]+)"\s*\)', src))
bad = []
def walk(n, path):
    for m in sorted(g.get(n, ())):
        if m in path:
            bad.append(" -> ".join(path[path.index(m):] + [m])); continue
        walk(m, path + [m])
for n in sorted(g): walk(n, [n])
if bad:
    print("require cycles:"); [print(" ", b) for b in sorted(set(bad))[:20]]; sys.exit(1)
print("no require cycles")

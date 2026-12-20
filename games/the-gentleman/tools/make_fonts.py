"""Subset the OFL fonts. Usage: python3 tools/make_fonts.py <folder with gloock.ttf and inter.ttf (variable)>"""
import sys, subprocess, os
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
d = sys.argv[1]; out = "assets/fonts/"
U = "U+20-7E,U+B7,U+D7,U+A3,U+E0-FC,U+C0-DC,U+2013,U+2014,U+2018,U+2019,U+201C,U+201D,U+2022,U+2026,U+2190-2193"
def sub(a, b): subprocess.check_call(["pyftsubset", a, "--unicodes=" + U, "--output-file=" + b, "--layout-features=kern", "--no-hinting"])
sub(d + "/gloock.ttf", out + "gloock.ttf")
for n, w in (("inter", 400), ("inter_medium", 500), ("inter_semibold", 600)):
    f = instantiateVariableFont(TTFont(d + "/inter.ttf"), {"wght": w, "opsz": 18}); f.save("/tmp/i.ttf"); sub("/tmp/i.ttf", out + n + ".ttf")

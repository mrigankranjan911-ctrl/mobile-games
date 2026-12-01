#!/usr/bin/env python3
"""Art pack v9, step 2: puppet rigs for the living map.
Reads the parts cut by tools/v9_cut.py, writes
  assets/pp/<name>.png + assets/pp/pp.atlas   (one atlas, so a whole street draws in a batch or two)
  game/pp_rigs.lua                             (part sizes, pivots, anchors, animation channels)
and a preview sheet that animates the rigs with the same maths as game/livemap.lua.
Usage: python3 tools/v9_rig.py /tmp/p9/parts <out_preview.png>

Conventions: anchors are where a child's pivot sits on its parent, as fractions of the parent's
cut-out (0,0 = top left); pivots are fractions of the child's own cut-out. Rig units are map
pixels at depth 1, y up, the origin on the ground under the figure."""
import sys, os, math, json
from PIL import Image, ImageDraw, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = 4.0          # texture pixels per map pixel
S_PEOPLE = 30 / 338.0
S_BEAST = 0.068
S_BOAT = 0.078
DARK = 0.68

# anim: ("swing", amp_deg, phase, base_deg) on the gait phase
#       ("bob", amp_px, phase, pitch_deg)    translation |sin| plus a little pitch
#       ("wheel",)                           rolls with distance
#       ("row", amp_deg, phase, base_deg)    on time
#       ("sail", amp_deg)                    billows on time
#       ("jolt", amp_px)                     carts over ruts (distance)
#       None                                 rigid
def P(id, img, parent, anchor, pivot, anim=None, tint=1.0, k=1.0, flip=False):
    return dict(id=id, img=img, parent=parent, anchor=anchor, pivot=pivot, anim=anim, tint=tint, k=k, flip=flip)

def walker(name, body, arm, leg, sh, hip, arm_front=True, leg_piv=(0.42, 0.05), arm_piv=(0.48, 0.07), arm_amp=24, leg_amp=26,
           far=0.06, k=1.0, stride=13):
    parts = []
    if arm:
        parts.append(P("farm", arm, "body", (sh[0] - far * 0.5, sh[1]), arm_piv, ("swing", arm_amp, 0, 0), DARK))
    if leg:
        parts.append(P("fleg", leg, "body", (hip[0] - far, hip[1]), leg_piv, ("swing", leg_amp, math.pi, 0), DARK))
        parts.append(P("nleg", leg, "body", hip, leg_piv, ("swing", leg_amp, 0, 0)))
    if leg:
        # legs swing about the hip; the body dips as they spread so the planted foot stays on the ground
        parts.append(P("body", body, None, None, (0.5, 0.5), ("plant", leg_amp, 0, 0)))
    else:
        # long skirts and robes: a sway from the hem and a soft step
        parts.append(P("body", body, None, None, (0.5, 0.98), ("sway", 3.2, 0, 0.8)))
    if arm and arm_front:
        parts.append(P("narm", arm, "body", sh, arm_piv, ("swing", arm_amp * 0.8, math.pi, 0)))
    return dict(name=name, scale=S_PEOPLE * k, stride=stride, parts=parts, kind="walker")

def beast_legs(prefix, body, front, hind, fa, ha, fpiv, hpiv, amp=24, far=0.04):
    # a trot: near-front with far-hind, far-front with near-hind
    return [
        P(prefix + "ffl", front, body, (fa[0] - far, fa[1]), fpiv, ("swing", amp, math.pi, 0), DARK),
        P(prefix + "fhl", hind, body, (ha[0] - far, ha[1]), hpiv, ("swing", amp, 0, 0), DARK),
    ], [
        P(prefix + "nfl", front, body, fa, fpiv, ("swing", amp, 0, 0)),
        P(prefix + "nhl", hind, body, ha, hpiv, ("swing", amp, math.pi, 0)),
    ]

HORSE = dict(body="B3_0_0", front="B3_0_1", hind="B3_0_2", fa=(0.74, 0.70), ha=(0.30, 0.66), fpiv=(0.5, 0.16), hpiv=(0.52, 0.2))
OX = dict(body="B3_1_0", front="B3_1_1", hind="B3_1_1", fa=(0.70, 0.74), ha=(0.30, 0.74), fpiv=(0.5, 0.15), hpiv=(0.5, 0.15))
CAMEL = dict(body="B3_2_0", front="B3_2_1", hind="B3_2_1", fa=(0.62, 0.74), ha=(0.26, 0.72), fpiv=(0.5, 0.1), hpiv=(0.5, 0.1))

def beast(name, B, stride=26, amp=22, extra_front=(), extra_back=()):
    back, front = beast_legs("", "body", B["front"], B["hind"], B["fa"], B["ha"], B["fpiv"], B["hpiv"], amp)
    parts = list(extra_back) + back + [P("body", B["body"], None, None, (0.5, 0.5), ("plant", amp, 0, 0))] + front + list(extra_front)
    return dict(name=name, scale=S_BEAST, stride=stride, parts=parts, kind="beast")

def hitched(name, B, cart, wheels, hitch, pull, driver=None, stride=26):
    """a beast pulling a cart: hitch = the shaft end on the cart, pull = where it meets the beast"""
    back, front = beast_legs("h", "beast", B["front"], B["hind"], B["fa"], B["ha"], B["fpiv"], B["hpiv"], 22)
    parts = [P("cart", cart, None, None, (0.5, 0.5), ("jolt", 1.2))]
    for i, (img, at) in enumerate(wheels):
        parts.append(P("w%d" % i, img, "cart", at, (0.5, 0.5), ("wheel",)))
    if driver:
        parts.append(P("drv", driver[0], "cart", driver[1], (0.5, 0.95), ("bob", 0.6, 0.7, 0), k=S_PEOPLE / S_BEAST * driver[2]))
    # the beast rides on the cart's frame: its harness point sits on the shaft end
    parts += back + [P("beast", B["body"], "cart", hitch, pull, ("bob", 1.0, 0, 1.2))] + front
    return dict(name=name, scale=S_BEAST, stride=stride, parts=parts, kind="cart")

RIGS = [
    walker("farmer", "B1_0_0", "B1_0_1", "B1_0_2", sh=(0.47, 0.42), hip=(0.50, 0.80)),
    walker("goodwife", "B1_1_0", "B1_1_1", None, sh=(0.50, 0.38), hip=None, arm_amp=8, arm_front=False),
    walker("monk", "B1_2_0", "B1_2_1", None, sh=(0.50, 0.33), hip=None, arm_amp=16),
    walker("guard", "B1_3_0", "B1_3_1", "B1_3_2", sh=(0.27, 0.46), hip=(0.50, 0.86), arm_amp=12),
    walker("lady", "B2_0_0", "B2_0_1", None, sh=(0.55, 0.33), hip=None, arm_amp=12),
    walker("woodsman", "B2_1_0", "B2_1_1", "B2_1_2", sh=(0.46, 0.42), hip=(0.56, 0.86), arm_front=False),
    walker("halfling", "B2_2_0", "B2_2_1", "B2_2_2", sh=(0.62, 0.45), hip=(0.66, 0.88), arm_front=False, k=0.78, stride=10),
    walker("pilgrim", "B2_3_0", "B2_3_1", "B2_3_2", sh=(0.55, 0.40), hip=(0.58, 0.58), arm_front=False, leg_amp=18, stride=11),
    beast("camel", CAMEL, stride=30, amp=20),
    # a mounted guard: the guard's body in the saddle, one leg down the horse's flank
    beast("rider", HORSE, stride=30, amp=24, extra_front=[
        P("rbody", "B1_3_0", "body", (0.50, 0.30), (0.5, 0.86), ("bob", 0.8, 0.5, 0), k=S_PEOPLE / S_BEAST * 0.95),
        P("rleg", "B1_3_2", "rbody", (0.5, 0.84), (0.42, 0.05), ("swing", 5, 0, 8), k=S_PEOPLE / S_BEAST * 0.8),
    ]),
    hitched("coach", HORSE, "B4_0_0", [("B4_3_0", (0.24, 0.86)), ("B4_3_1", (0.68, 0.92))], hitch=(0.97, 0.80), pull=(0.14, 0.62),
            driver=("B1_0_0", (0.80, 0.56), 0.8)),
    hitched("wagon", HORSE, "B4_1_0", [("B4_3_0", (0.20, 0.84)), ("B4_3_1", (0.70, 0.90))], hitch=(0.97, 0.86), pull=(0.14, 0.62),
            driver=("B1_0_0", (0.80, 0.62), 0.8)),
    hitched("haycart", OX, "B4_2_0", [("B4_3_0", (0.36, 0.84))], hitch=(0.98, 0.70), pull=(0.24, 0.62)),
    dict(name="rowboat", scale=S_BOAT, kind="boat", stride=0, parts=[
        P("foar", "B5_0_1", "hull", (0.60, 0.40), (0.3, 0.5), ("row", 26, 0.25, -88), DARK, k=0.6),
        P("hull", "B5_0_0", None, None, (0.5, 0.5), None),
        P("noar", "B5_0_1", "hull", (0.58, 0.46), (0.3, 0.5), ("row", 26, 0, -92), k=0.6),
    ]),
    dict(name="sailboat", scale=S_BOAT, kind="boat", stride=0, parts=[
        P("sail", "B5_1_1", "hull", (0.49, 0.10), (0.5, 0.04), ("sail", 3), k=0.62),
        P("hull", "B5_1_0", None, None, (0.5, 0.5), None),
    ]),
    dict(name="barge", scale=S_BOAT, kind="boat", stride=0, parts=[
        P("pfl", "B1_0_2", "poler", (0.44, 0.80), (0.42, 0.05), ("swing", 4, 3.14, -6), DARK, k=S_PEOPLE / S_BOAT * 0.9),
        P("pnl", "B1_0_2", "poler", (0.50, 0.80), (0.42, 0.05), ("swing", 4, 0, 8), k=S_PEOPLE / S_BOAT * 0.9),
        P("poler", "B1_0_0", "hull", (0.13, -0.8), (0.5, 0.5), ("sway", 2, 0, 0.4), k=S_PEOPLE / S_BOAT * 0.9),
        P("pole", "B5_0_1", "poler", (0.62, 0.62), (0.08, 0.5), ("row", 9, 0, -66), k=1.0),
        P("hull", "B5_2_0", None, None, (0.5, 0.5), None),
    ]),
]

def load_parts(src):
    out = {}
    for fn in os.listdir(src):
        if fn.endswith(".png"):
            out[fn[:-4]] = Image.open(os.path.join(src, fn)).convert("RGBA")
    return out

def build(src):
    imgs = load_parts(src)
    rigs, used = [], {}
    for R in RIGS:
        s = R["scale"]
        by = {}
        parts = []
        for p in R["parts"]:
            im = imgs[p["img"]]
            k = p["k"]
            w, h = im.width * s * k, im.height * s * k
            q = dict(p)
            q["w"], q["h"] = w, h
            q["ox"], q["oy"] = (p["pivot"][0] - 0.5) * w, (0.5 - p["pivot"][1]) * h
            by[p["id"]] = q
            parts.append(q)
            # one texture per source image and size class
            key = "pp_%s" % p["img"].lower()
            used[key] = max(used.get(key, 0), max(w, h) * TEX / max(im.width, im.height))
            q["tex"] = key
        for q in parts:
            if q["anim"] and q["anim"][0] == "plant":
                leg = by.get("nleg") or by.get("nfl")
                q["anim"] = ("plant", q["anim"][1], 0, leg["h"] * (1 - leg["pivot"][1]) * 0.92)
            if q["parent"]:
                par = by[q["parent"]]
                q["ax"] = (q["anchor"][0] - 0.5) * par["w"]
                q["ay"] = (0.5 - q["anchor"][1]) * par["h"]
            else:
                q["ax"], q["ay"] = 0.0, 0.0
        # put the figure's feet (or keel, or wheels) on y = 0 and centre it
        pose = evaluate(parts, 0.0, 0.0, 0.0, rest=True)
        xs, ys = [], []
        for q, (x, y, a) in zip(parts, pose):
            for cx, cy in corners(q, x, y, a):
                xs.append(cx); ys.append(cy)
        floor = min(ys)
        if R["kind"] == "boat":
            floor = min(ys) + (max(ys) - min(ys)) * 0.18   # the waterline, a little up the hull
            hull = next(q for q in parts if q["id"] == "hull")
            hx = [c[0] for c in corners(hull, *pose[parts.index(hull)])]
            cxm = (min(hx) + max(hx)) / 2
        else:
            cxm = (min(xs) + max(xs)) / 2
        for q in parts:
            if not q["parent"]:
                q["ax"] -= cxm; q["ay"] -= floor
        R2 = dict(R)
        R2["parts"] = parts
        R2["W"] = max(xs) - min(xs)
        R2["H"] = max(ys) - floor
        rigs.append(R2)
    return imgs, rigs, used

def corners(q, x, y, a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    out = []
    for dx, dy in ((-q["w"] / 2, -q["h"] / 2), (q["w"] / 2, -q["h"] / 2), (q["w"] / 2, q["h"] / 2), (-q["w"] / 2, q["h"] / 2)):
        out.append((x + dx * c - dy * s, y + dx * s + dy * c))
    return out

def channel(q, ph, t, dist, rest=False):
    """(angle deg, dx, dy, sx) for one part; mirrored in game/livemap.lua"""
    A = q["anim"]
    if not A or rest:
        if A and A[0] in ("swing", "row"):
            return A[3], 0, 0, 1
        return 0, 0, 0, 1
    k = A[0]
    if k == "swing":
        return A[3] + A[1] * math.sin(ph + A[2]), 0, 0, 1
    if k == "plant":
        return 0, 0, A[3] * (math.cos(math.radians(A[1] * math.sin(ph))) - 1) + 0.4 * (1 - abs(math.sin(ph))), 1
    if k == "sway":
        return A[1] * math.sin(ph), 0, A[3] * abs(math.cos(ph)), 1
    if k == "bob":
        return A[3] * math.sin(ph + A[2]), 0, A[1] * abs(math.sin(ph + A[2])), 1
    if k == "wheel":
        return -math.degrees(dist / (q["h"] / 2)), 0, 0, 1
    if k == "row":
        return A[3] + A[1] * math.sin(t * 2.6 + A[2]), 0, 0, 1
    if k == "sail":
        return A[1] * math.sin(t * 1.3), 0, 0, 1 + 0.05 * math.sin(t * 1.3 + 0.6)
    if k == "jolt":
        b = math.sin(dist * 0.9) * 0.7 + math.sin(dist * 2.3) * 0.4
        return b * 0.9, 0, -abs(b) * A[1] * 0.6, 1
    return 0, 0, 0, 1

def evaluate(parts, ph, t, dist, rest=False):
    """world (rig) centre and angle of each part, parents first"""
    by = {q["id"]: i for i, q in enumerate(parts)}
    out = [None] * len(parts)
    def go(i):
        if out[i]:
            return out[i]
        q = parts[i]
        a, dx, dy, sx = channel(q, ph, t, dist, rest)
        if q["parent"]:
            PX, PY, PA = go(by[q["parent"]])
        else:
            PX, PY, PA = 0.0, 0.0, 0.0
        c, s = math.cos(math.radians(PA)), math.sin(math.radians(PA))
        ax, ay = q["ax"] + dx, q["ay"] + dy
        px, py = PX + ax * c - ay * s, PY + ax * s + ay * c
        A = PA + a
        c2, s2 = math.cos(math.radians(A)), math.sin(math.radians(A))
        ox, oy = q["ox"] * sx, q["oy"]
        out[i] = (px - (ox * c2 - oy * s2), py - (ox * s2 + oy * c2), A)
        return out[i]
    for i in range(len(parts)):
        go(i)
    return out

def write_assets(imgs, rigs, used):
    d = os.path.join(ROOT, "assets", "pp")
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        os.remove(os.path.join(d, f))
    lines = []
    for key, f in sorted(used.items()):
        src = imgs[key[3:].upper().replace("B", "B", 1)] if key[3:].upper() in imgs else None
        name = key[3:]
        src = imgs[[n for n in imgs if n.lower() == name][0]]
        w, h = max(4, round(src.width * f)), max(4, round(src.height * f))
        im = src.resize((w, h), Image.LANCZOS)
        im.save(os.path.join(d, key + ".png"), optimize=True)
        lines.append('images {\n  image: "/assets/pp/%s.png"\n  sprite_trim_mode: SPRITE_TRIM_MODE_OFF\n}\n' % key)
    lines.append("margin: 2\nextrude_borders: 2\ninner_padding: 0\n")
    open(os.path.join(d, "pp.atlas"), "w").write("".join(lines))
    # the shadow: a soft ellipse in the same atlas
    sh = Image.new("RGBA", (64, 24), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((2, 2, 61, 21), fill=(0, 0, 0, 255))
    from PIL import ImageFilter
    sh = sh.filter(ImageFilter.GaussianBlur(2.5))
    sh.save(os.path.join(d, "pp_shadow.png"))
    with open(os.path.join(d, "pp.atlas"), "a") as fh:
        fh.write('images {\n  image: "/assets/pp/pp_shadow.png"\n  sprite_trim_mode: SPRITE_TRIM_MODE_OFF\n}\n')

def fmt(v):
    return ("%.2f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)

def write_lua(rigs):
    L = ["-- generated by tools/v9_rig.py from art pack v9 (puppet parts): do not edit by hand",
         "-- each part: texture, size, parent, anchor on the parent (from its centre), pivot offset (from its own centre),",
         "-- animation channel and tint; rig units are map pixels at depth 1, y up, feet / wheels / waterline at y = 0",
         "return {"]
    for R in rigs:
        idx = {q["id"]: i + 1 for i, q in enumerate(R["parts"])}
        L.append('\t%s = { kind = "%s", w = %s, h = %s, stride = %s, parts = {' % (R["name"], R["kind"], fmt(R["W"]), fmt(R["H"]), fmt(float(R["stride"]))))
        for q in R["parts"]:
            A = q["anim"]
            an = "nil"
            if A:
                an = "{ " + ", ".join(['"%s"' % A[0]] + [fmt(float(v)) for v in A[1:]]) + " }"
            L.append('\t\t{ id = "%s", tex = "%s", w = %s, h = %s, parent = %d, ax = %s, ay = %s, ox = %s, oy = %s, anim = %s, tint = %s },' % (
                q["id"], q["tex"], fmt(q["w"]), fmt(q["h"]), idx.get(q["parent"], 0), fmt(q["ax"]), fmt(q["ay"]), fmt(q["ox"]), fmt(q["oy"]), an, fmt(float(q["tint"]))))
        # evaluation order: every parent before its children
        order, done = [], set()
        def visit(q):
            if q["id"] in done:
                return
            if q["parent"]:
                visit(next(r for r in R["parts"] if r["id"] == q["parent"]))
            done.add(q["id"]); order.append(idx[q["id"]])
        for q in R["parts"]:
            visit(q)
        L.append("\t}, order = { %s } }," % ", ".join(str(i) for i in order))
    L.append("}")
    open(os.path.join(ROOT, "game", "pp_rigs.lua"), "w").write("\n".join(L) + "\n")

def preview(imgs, rigs, out, frames=5, Z=4.0):
    rows = []
    for R in rigs:
        tiles = []
        for f in range(frames):
            ph = f / frames * 2 * math.pi
            t = f * 0.45
            dist = f * 6.0
            W, H = int(R["W"] * Z + 40), int(R["H"] * Z + 50)
            tile = Image.new("RGBA", (W, H), (214, 196, 160, 255))
            dr = ImageDraw.Draw(tile)
            gy = H - 20
            dr.line([(0, gy), (W, gy)], fill=(120, 100, 70, 255))
            pose = evaluate(R["parts"], ph, t, dist)
            for q, (x, y, a) in zip(R["parts"], pose):
                src = imgs[q["img"]]
                im = src.resize((max(1, int(q["w"] * Z)), max(1, int(q["h"] * Z))), Image.LANCZOS)
                if q["tint"] < 1:
                    im = ImageEnhance.Brightness(im).enhance(q["tint"])
                im = im.rotate(a, expand=True, resample=Image.BICUBIC)
                cx, cy = W / 2 + x * Z, gy - y * Z
                tile.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))
            tiles.append(tile)
        row = Image.new("RGBA", (sum(t.width for t in tiles) + 8 * frames, max(t.height for t in tiles) + 16), (40, 40, 40, 255))
        x = 0
        for t in tiles:
            row.alpha_composite(t, (x, 16)); x += t.width + 8
        ImageDraw.Draw(row).text((4, 2), R["name"], fill=(255, 255, 0, 255))
        rows.append(row)
    W = max(r.width for r in rows)
    sheet = Image.new("RGBA", (W, sum(r.height for r in rows)), (40, 40, 40, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y)); y += r.height
    sheet.save(out)

if __name__ == "__main__":
    imgs, rigs, used = build(sys.argv[1])
    if len(sys.argv) > 2:
        names = sys.argv[3].split(",") if len(sys.argv) > 3 else None
        preview(imgs, [r for r in rigs if not names or r["name"] in names], sys.argv[2])
    if "--write" in sys.argv:
        write_assets(imgs, rigs, used)
        write_lua(rigs)
        print("wrote", len(used), "textures,", len(rigs), "rigs")

# Stage 1: split base-head sheets, detect landmarks, normalise every head to the same eye positions.
import numpy as np, dlib, json
from PIL import Image
SRC = "/home/claude/art/zip/"
OUT = "/home/claude/art/face/"
N = 384                      # canvas size
EYE_L, EYE_R, EYE_Y = 160, 224, 205   # normalised eye centres (interocular 64px)
det = dlib.get_frontal_face_detector()
pred = dlib.shape_predictor("/home/claude/tools/face/shape_predictor_68_face_landmarks.dat")
order = [("Generated Image-6.png", ["human_m", "human_f", "elf_m", "elf_f"]),
         ("Generated Image-7.png", ["dwarf_m", "dwarf_f", "orc_m", "orc_f"]),
         ("Generated Image-8.png", ["halfling_m", "halfling_f", "fae_m", "fae_f"])]
def split(path):
    im = Image.open(SRC + path).convert("RGB"); a = np.asarray(im.convert("L")).astype(float)
    H, W = a.shape
    def find(p, g, span=40):
        lo = int(g - span); return lo + int(np.argmin(p[lo:int(g + span)]))
    xs = [0, find(a.mean(0), W / 2), W]; ys = [0, find(a.mean(1), H / 2), H]
    return [im.crop((xs[c] + 8, ys[r] + 8, xs[c + 1] - 8, ys[r + 1] - 8)) for r in range(2) for c in range(2)]
meta = {}
for sheet, names in order:
    for name, cell in zip(names, split(sheet)):
        big = cell.resize((cell.size[0] * 2, cell.size[1] * 2), Image.LANCZOS)
        arr = np.asarray(big)
        faces = det(arr, 1)
        if not faces:
            print("NO FACE", name); continue
        f = max(faces, key=lambda r: r.width() * r.height())
        sh = pred(arr, f)
        pts = np.array([[p.x, p.y] for p in sh.parts()], float) / 2.0
        le, re = pts[36:42].mean(0), pts[42:48].mean(0)
        # similarity transform: source eyes -> target eyes
        d_src = re - le; d_dst = np.array([EYE_R - EYE_L, 0.0])
        s = np.linalg.norm(d_dst) / np.linalg.norm(d_src)
        ang = np.arctan2(d_src[1], d_src[0])
        ca, sa = np.cos(-ang) * s, np.sin(-ang) * s
        M = np.array([[ca, -sa], [sa, ca]])
        t = np.array([EYE_L, EYE_Y]) - M @ le
        # PIL affine wants the inverse mapping (output -> input)
        Mi = np.linalg.inv(M); ti = -Mi @ t
        bgc = tuple(int(v) for v in np.asarray(cell)[5:25, 5:25].reshape(-1, 3).mean(0))
        norm = cell.transform((N, N), Image.AFFINE, (Mi[0, 0], Mi[0, 1], ti[0], Mi[1, 0], Mi[1, 1], ti[1]), Image.BICUBIC, fillcolor=bgc)
        npts = (M @ pts.T).T + t
        norm.save(OUT + name + "_base.png")
        meta[name] = {"pts": npts.round(2).tolist(), "bg": bgc}
        print(name, "scale %.2f rot %.1f" % (s, np.degrees(ang)))
json.dump(meta, open(OUT + "meta.json", "w"))

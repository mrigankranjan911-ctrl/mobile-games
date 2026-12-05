"""Prepares the Quaternius "Universal Base Characters" (CC0) for Advantage.

Run: python3 tools/prep_characters.py "<unzipped pack folder>"

- copies the male/female bodies and the hairstyles (glTF) into assets/chars/
- downsizes the textures (2048 -> 1024 body, 512 hair)
- paints a kit mask in UV space from the bind-pose geometry:
  R = shirt (short sleeves), G = shorts, B = shoes, A = socks
  The game's body shader colours those regions, so every kit colour is free.
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import garments  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "chars")
CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path):
    g = json.load(open(path))
    data = open(os.path.join(os.path.dirname(path), g["buffers"][0]["uri"]), "rb").read()
    return g, data


def acc(g, data, i):
    a = g["accessors"][i]
    bv = g["bufferViews"][a["bufferView"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    dt = CT[a["componentType"]]
    n = NC[a["type"]]
    stride = bv.get("byteStride", 0)
    item = np.dtype(dt).itemsize * n
    if stride and stride != item:
        return np.array([np.frombuffer(data, dt, n, off + k * stride) for k in range(a["count"])])
    return np.frombuffer(data, dt, a["count"] * n, off).reshape(a["count"], n)


def quat_mat(q):
    x, y, z, w = q
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def node_globals(g):
    mats = {}
    parent = {}
    for i, n in enumerate(g["nodes"]):
        for c in n.get("children", []):
            parent[c] = i

    def local(i):
        n = g["nodes"][i]
        m = np.eye(4)
        r = quat_mat(n.get("rotation", [0, 0, 0, 1]))
        s = np.array(n.get("scale", [1, 1, 1]))
        m[:3, :3] = r * s
        m[:3, 3] = n.get("translation", [0, 0, 0])
        return m

    def glob(i):
        if i in mats:
            return mats[i]
        m = local(i)
        if i in parent:
            m = glob(parent[i]) @ m
        mats[i] = m
        return m

    return {g["nodes"][i]["name"]: glob(i)[:3, 3] for i in range(len(g["nodes"]))}


def kit_mask(g, data, body_mesh, size=1024):
    J = node_globals(g)
    pelvis_y = J["pelvis"][1]
    neck_y = J["neck_01"][1]
    knee_y = J["calf_r"][1]
    ankle_y = J["foot_r"][1]
    sh_x = abs(J["upperarm_r"][0])
    up_len = abs(J["lowerarm_r"][0]) - sh_x
    hip_top = pelvis_y + 0.10
    shorts_bottom = knee_y + 0.13
    prim = g["meshes"][body_mesh]["primitives"][0]
    pos = acc(g, data, prim["attributes"]["POSITION"])
    uv = acc(g, data, prim["attributes"]["TEXCOORD_0"])
    idx = acc(g, data, prim["indices"]).reshape(-1, 3)
    layers = [Image.new("L", (size, size), 0) for _ in range(4)]
    draws = [ImageDraw.Draw(l) for l in layers]
    for tri in idx:
        c = pos[tri].mean(0)
        x, y = abs(c[0]), c[1]
        region = -1
        if hip_top <= y <= neck_y - 0.035 and (x <= sh_x or x <= sh_x + 0.42 * up_len):
            region = 0
        elif shorts_bottom <= y < hip_top and x < sh_x:
            region = 1
        elif y < ankle_y + 0.035:
            region = 2
        elif y < ankle_y + 0.15:
            region = 3
        if region < 0:
            continue
        pts = [(float(uv[k][0]) * size, float(uv[k][1]) * size) for k in tri]
        draws[region].polygon(pts, fill=255)
    out = []
    for l in layers:
        l = l.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))   # close seams
        out.append(l)
    return Image.merge("RGBA", out)


def prune_images(g, keep_names, rename):
    """Keep only some images in a glTF; drop texture refs to the rest."""
    old_images = g.get("images", [])
    keep = [i for i, im in enumerate(old_images) if any(k in im.get("name", "") + im.get("uri", "") for k in keep_names)]
    remap_img = {o: n for n, o in enumerate(keep)}
    g["images"] = [dict(old_images[o], uri=rename.get(old_images[o]["uri"], old_images[o]["uri"])) for o in keep]
    old_tex = g.get("textures", [])
    tex_keep = [i for i, t in enumerate(old_tex) if t.get("source") in remap_img]
    remap_tex = {o: n for n, o in enumerate(tex_keep)}
    g["textures"] = [dict(old_tex[o], source=remap_img[old_tex[o]["source"]]) for o in tex_keep]

    def fix(obj):
        if isinstance(obj, dict):
            for k in list(obj.keys()):
                v = obj[k]
                if isinstance(v, dict) and "index" in v and k.lower().endswith("texture"):
                    if v["index"] in remap_tex:
                        v["index"] = remap_tex[v["index"]]
                    else:
                        del obj[k]
                        continue
                fix(v)
        elif isinstance(obj, list):
            for v in obj:
                fix(v)

    fix(g.get("materials", []))
    if not g["images"]:
        g.pop("images")
        g.pop("textures", None)
        g.pop("samplers", None)


def save_tex(src, dst, size):
    Image.open(src).convert("RGB").resize((size, size), Image.LANCZOS).save(os.path.join(OUT, dst), optimize=True)


def main(pack):
    os.makedirs(OUT, exist_ok=True)
    body = os.path.join(pack, "Base Characters", "Godot - UE")
    tex = os.path.join(pack, "Base Characters", "Textures")
    hair_dir = os.path.join(pack, "Hairstyles", "Origin at 0", "glTF (Godot)")
    hair_tex = os.path.join(pack, "Hairstyles", "Textures")
    # textures
    save_tex(os.path.join(tex, "T_Superhero_Male_Ligh.png"), "male_light.png", 1024)
    save_tex(os.path.join(tex, "T_Superhero_Male_Dark.png"), "male_dark.png", 1024)
    save_tex(os.path.join(tex, "T_Superhero_Female_Light_BaseColor.png"), "female_light.png", 1024)
    save_tex(os.path.join(tex, "T_Superhero_Female_Dark_BaseColor.png"), "female_dark.png", 1024)
    save_tex(os.path.join(tex, "Normals Unity - Godot", "T_Superhero_Male_Normal.png"), "male_normal.png", 1024)
    save_tex(os.path.join(tex, "Normals Unity - Godot", "T_Superhero_Female_Normal.png"), "female_normal.png", 1024)
    for n in (1, 2):
        save_tex(os.path.join(hair_tex, "T_Hair_%d_BaseColor.png" % n), "hair_%d_color.png" % n, 512)
        save_tex(os.path.join(hair_tex, "Normals Unity - Godot", "T_Hair_%d_Normal.png" % n), "hair_%d_normal.png" % n, 512)
    shutil.copy(os.path.join(tex, "T_Eye_Brown.png"), os.path.join(OUT, "eye_color.png"))
    rename = {"T_Eye_Brown.png": "eye_color.png", "T_Hair_1_BaseColor.png": "hair_1_color.png",
              "T_Hair_2_BaseColor.png": "hair_2_color.png", "T_Hair_2_BaseColor_png.png": "hair_2_color.png",
              "T_Hair_1_BaseColor_png.png": "hair_1_color.png"}
    # bodies
    for src, dst in (("Superhero_Male_FullBody", "male"), ("Superhero_Female_FullBody", "female")):
        g, data = load(os.path.join(body, src + ".gltf"))
        body_mesh = 2
        kit_mask(g, data, body_mesh).save(os.path.join(OUT, dst + "_kit.png"))
        prune_images(g, ["Eye_Brown", "Hair_1_BaseColor", "Hair_2_BaseColor"], rename)
        # real garments: shirt, shorts and shoes as skinned shells; skin underneath removed
        J = node_globals(g)
        prim = g["meshes"][body_mesh]["primitives"][0]
        at = prim["attributes"]
        tris = acc(g, data, prim["indices"]).reshape(-1, 3).astype(np.int64)
        gar, keep = garments.build(acc(g, data, at["POSITION"]), acc(g, data, at["NORMAL"]), acc(g, data, at["TEXCOORD_0"]),
                                   acc(g, data, at["JOINTS_0"]), acc(g, data, at["WEIGHTS_0"]), tris, J)
        body_node = [i for i, n in enumerate(g["nodes"]) if n.get("mesh") == body_mesh][0]
        parent = [i for i, n in enumerate(g["nodes"]) if body_node in n.get("children", [])][0]
        data = garments.append_to_gltf(g, data, gar, tris[keep], body_mesh, g["nodes"][body_node]["skin"], parent)
        open(os.path.join(OUT, dst + ".bin"), "wb").write(data)
        g["buffers"][0]["uri"] = dst + ".bin"
        print(dst, {k: len(v["idx"]) for k, v in gar.items()}, "body tris kept", int(keep.sum()), "/", len(keep))
        json.dump(g, open(os.path.join(OUT, dst + ".gltf"), "w"))
    # hairstyles
    for h in ("Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Buns", "Hair_BuzzedFemale", "Hair_Beard"):
        g, data = load(os.path.join(hair_dir, h + ".gltf"))
        prune_images(g, ["BaseColor"], rename)
        name = h.lower()
        shutil.copy(os.path.join(hair_dir, g["buffers"][0]["uri"]), os.path.join(OUT, name + ".bin"))
        g["buffers"][0]["uri"] = name + ".bin"
        json.dump(g, open(os.path.join(OUT, name + ".gltf"), "w"))
    shutil.copy(os.path.join(pack, "License_Standard.txt"), os.path.join(OUT, "LICENSE_Quaternius_CC0.txt"))
    print("characters written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main(sys.argv[1])

"""Builds real garment meshes (shirt, shorts, shoes) from the Quaternius body.

Each garment is a shell lifted off the skin: the body triangles of that region are
welded, smoothed (so muscles don't show through), pushed out (looser toward the hems,
flared sleeves and shorts), given a turned-in hem lip, and skinned with the body's own
bone weights so it moves with the athlete. The skin underneath is removed so nothing
pokes through. Vertex colour R marks trim bands (collar, sleeve and shorts hems)."""
import struct

import numpy as np


def _weld(pos, eps=2e-4):
    keys = np.round(pos / eps).astype(np.int64)
    _, first, inv = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    return first, inv.reshape(-1)


def _vertex_normals(P, F):
    n = np.zeros_like(P)
    fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    for k in range(3):
        np.add.at(n, F[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def _neighbours(nv, F):
    nb = [set() for _ in range(nv)]
    for a, b, c in F:
        nb[a].update((b, c))
        nb[b].update((a, c))
        nb[c].update((a, b))
    return [np.array(sorted(s)) for s in nb]


def _boundary_edges(F):
    cnt = {}
    for a, b, c in F:
        for e in ((a, b), (b, c), (c, a)):
            k = (min(e), max(e))
            cnt[k] = cnt.get(k, 0) + 1
    # keep original orientation for boundary edges
    out = []
    for a, b, c in F:
        for e in ((a, b), (b, c), (c, a)):
            if cnt[(min(e), max(e))] == 1:
                out.append(e)
    return out


def _taubin(P, nb, fixed, iters=8, lam=0.5, mu=-0.53):
    P = P.copy()
    for it in range(iters):
        for f in (lam, mu):
            avg = np.array([P[n].mean(0) if len(n) else P[i] for i, n in enumerate(nb)])
            d = (avg - P) * f
            d[fixed] = 0.0
            P = P + d
    return P


def build(pos, nrm, uv, joints, weights, tris, J):
    """J: dict of joint rest positions (pelvis, neck_01, calf_r, foot_r, upperarm_r, lowerarm_r, thigh_r, thigh_l).
    Returns (garments, keep_mask) where garments = {name: dict of arrays} and keep_mask marks body
    triangles to keep."""
    pelvis_y = J["pelvis"][1]
    neck_y = J["neck_01"][1]
    knee_y = J["calf_r"][1]
    ankle_y = J["foot_r"][1]
    sh_x = abs(J["upperarm_r"][0])
    up_len = abs(J["lowerarm_r"][0]) - sh_x
    sh_y = J["upperarm_r"][1]
    sh_z = J["upperarm_r"][2]
    hip_top = pelvis_y + 0.10
    shorts_bottom = knee_y + 0.11
    sleeve_end = sh_x + 0.45 * up_len
    x = np.abs(pos[:, 0])
    y = pos[:, 1]

    # shirt: torso and shoulders up to a round collar, short sleeves
    nz = J["neck_01"][2]
    collar_r = np.sqrt(pos[:, 0] ** 2 + ((pos[:, 2] - nz) * 1.25) ** 2)
    in_collar = (y > neck_y - 0.075) & (collar_r < 0.088)
    v_shirt = (y >= hip_top - 0.005) & (y <= neck_y + 0.04) & (x <= sleeve_end) & ~in_collar
    v_shorts = (y >= shorts_bottom) & (y <= hip_top + 0.025) & (x < 0.45)
    v_shoes = y < ankle_y + 0.045
    regions = {"shirt": v_shirt, "shorts": v_shorts, "shoes": v_shoes}

    first, inv = _weld(pos)
    keep = np.ones(len(tris), bool)
    out = {}
    for name, vmask in regions.items():
        tmask = vmask[tris].all(1)
        T = tris[tmask]
        # weld this garment's vertices by position
        wid = inv[T]                                   # welded ids per corner
        uniq, local = np.unique(wid, return_inverse=True)
        F = local.reshape(-1, 3)
        rep = first[uniq]                              # representative original vertex per welded vertex
        P = pos[rep].astype(np.float64)
        nb = _neighbours(len(P), F)
        bedges = _boundary_edges(F)
        bverts = np.unique(np.array(bedges).reshape(-1)) if bedges else np.array([], int)
        # remove the skin under the garment, but keep a ring under the hem
        bglob = uniq[bverts] if len(bverts) else np.array([], int)
        keep &= ~(tmask & ~np.isin(inv[tris], bglob).any(1))
        fixed = np.zeros(len(P), bool)
        fixed[bverts] = True
        Ps = _taubin(P, nb, fixed, iters=10 if name == "shirt" else 6)
        # straighten the hem: smooth boundary vertices along their boundary loop
        bnb = {}
        for a, b in bedges:
            bnb.setdefault(a, set()).add(b)
            bnb.setdefault(b, set()).add(a)
        for it in range(10):
            upd = {}
            for v, ns in bnb.items():
                if len(ns) == 2:
                    m = np.mean([Ps[k] for k in ns], 0)
                    upd[v] = Ps[v] + (m - Ps[v]) * 0.6
            for v, q in upd.items():
                Ps[v] = q
        N = _vertex_normals(Ps, F)
        # displacement
        px, py, pz = Ps[:, 0], Ps[:, 1], Ps[:, 2]
        disp = np.zeros_like(Ps)
        if name == "shirt":
            t_low = np.clip((sh_y - 0.15 - py) / 0.35, 0, 1)            # looser toward the hem
            d = 0.009 + 0.014 * t_low
            disp = N * d[:, None]
            arm = np.abs(px) > sh_x - 0.03
            ax = np.abs(px[arm])
            t = np.clip((ax - (sh_x - 0.03)) / (sleeve_end - sh_x + 0.03), 0, 1)
            rad = np.stack([np.zeros(arm.sum()), py[arm] - sh_y, pz[arm] - sh_z], 1)
            rn = rad / np.maximum(np.linalg.norm(rad, axis=1, keepdims=True), 1e-6)
            blend = np.clip((ax - (sh_x - 0.03)) / 0.08, 0, 1)[:, None]
            disp[arm] = disp[arm] * (1 - blend) + rn * (0.009 + 0.014 * t)[:, None] * blend
        elif name == "shorts":
            crotch = pelvis_y - 0.06
            leg = py < crotch
            d = np.full(len(Ps), 0.013)
            disp = N * d[:, None]
            for side in (1, -1):
                hx = J["thigh_r"][0] if side == 1 else J["thigh_l"][0]
                hz = J["thigh_r"][2]
                m = leg & (np.sign(px) == side)
                t = np.clip((crotch - py[m]) / (crotch - shorts_bottom), 0, 1)
                rad = np.stack([px[m] - hx, np.zeros(m.sum()), pz[m] - hz], 1)
                rn = rad / np.maximum(np.linalg.norm(rad, axis=1, keepdims=True), 1e-6)
                blend = np.clip((crotch - py[m]) / 0.06, 0, 1)[:, None]
                disp[m] = disp[m] * (1 - blend) + rn * (0.016 + 0.034 * t)[:, None] * blend
        else:  # shoes: a little bulk, more at the sole
            d = 0.007 + 0.01 * np.clip((0.04 - py) / 0.04, 0, 1)
            disp = N * d[:, None]
        Pd = Ps + disp
        # trim factor: graph distance to the boundary (collar, sleeve and shorts hems)
        dist = np.full(len(P), 9.0)
        dist[bverts] = 0.0
        frontier = list(bverts)
        while frontier:
            nxt = []
            for i in frontier:
                for j in nb[i]:
                    nd = dist[i] + np.linalg.norm(P[i] - P[j])
                    if nd < dist[j] and nd < 0.05:
                        dist[j] = nd
                        nxt.append(j)
            frontier = nxt
        trim = np.clip(1.0 - dist / 0.016, 0.0, 1.0)
        if name == "shoes":
            trim = np.clip((0.022 - P[:, 1]) / 0.012, 0, 1)            # sole band
        # hem lip: turn the edge in toward the skin
        lip_out, lip_in = [], []
        Pl = []
        extra = {}
        for a, b in bedges:
            for v in (a, b):
                if v not in extra:
                    extra[v] = len(Pd) + len(Pl)
                    Pl.append(P[v] + N[v] * 0.002)
        Fl = []
        for a, b in bedges:
            # outer edge a->b, inner copies; winding so the lip faces outward-ish (double sided anyway)
            Fl.append([a, extra[b], b])
            Fl.append([a, extra[a], extra[b]])
        allP = np.vstack([Pd, np.array(Pl)]) if Pl else Pd
        allF = np.vstack([F, np.array(Fl)]) if Fl else F
        src = np.concatenate([rep, rep[np.array(list(extra.keys()), int)]]) if Pl else rep
        allN = _vertex_normals(allP, allF)
        col = np.zeros((len(allP), 4), np.float32)
        col[:len(P), 0] = trim
        col[len(P):, 0] = 1.0 if name != "shoes" else 0.0
        col[:, 3] = 1.0
        out[name] = {
            "pos": allP.astype(np.float32), "nrm": allN.astype(np.float32),
            "uv": uv[src].astype(np.float32), "joints": joints[src], "weights": weights[src].astype(np.float32),
            "col": col, "idx": allF.astype(np.uint32),
        }
    return out, keep


def append_to_gltf(g, binary, garments, keep_tris, body_mesh, skin, parent_node):
    """Adds garment meshes (skinned with the body's skin) and trims the body's index buffer."""
    blob = bytearray(binary)

    def add(arr, ctype, atype, target=None, minmax=False):
        nonlocal blob
        while len(blob) % 4:
            blob.append(0)
        off = len(blob)
        raw = np.ascontiguousarray(arr).tobytes()
        blob.extend(raw)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        if target:
            bv["target"] = target
        g["bufferViews"].append(bv)
        acc = {"bufferView": len(g["bufferViews"]) - 1, "componentType": ctype, "count": int(arr.shape[0]), "type": atype}
        if minmax:
            acc["min"] = arr.min(0).tolist()
            acc["max"] = arr.max(0).tolist()
        g["accessors"].append(acc)
        return len(g["accessors"]) - 1

    prim = g["meshes"][body_mesh]["primitives"][0]
    jt = g["accessors"][prim["attributes"]["JOINTS_0"]]["componentType"]
    jdtype = {5121: np.uint8, 5123: np.uint16}[jt]
    prim["indices"] = add(keep_tris.reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)
    for name, m in garments.items():
        mat = {"name": "MI_" + name.capitalize(), "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.85},
               "doubleSided": True}
        g["materials"].append(mat)
        attrs = {
            "POSITION": add(m["pos"], 5126, "VEC3", 34962, True),
            "NORMAL": add(m["nrm"], 5126, "VEC3", 34962),
            "TEXCOORD_0": add(m["uv"], 5126, "VEC2", 34962),
            "COLOR_0": add(m["col"], 5126, "VEC4", 34962),
            "JOINTS_0": add(m["joints"].astype(jdtype), jt, "VEC4", 34962),
            "WEIGHTS_0": add(m["weights"], 5126, "VEC4", 34962),
        }
        g["meshes"].append({"name": name.capitalize(), "primitives": [
            {"attributes": attrs, "indices": add(m["idx"].reshape(-1), 5125, "SCALAR", 34963), "material": len(g["materials"]) - 1}]})
        g["nodes"].append({"name": name.capitalize(), "mesh": len(g["meshes"]) - 1, "skin": skin})
        g["nodes"][parent_node].setdefault("children", []).append(len(g["nodes"]) - 1)
    g["buffers"][0]["byteLength"] = len(blob)
    return bytes(blob)

#!/usr/bin/env python3
"""Software preview renderer for GLB characters (no Godot or Blender needed).

Poses a skinned mesh at a given animation time (linear sampling), then draws a
textured, lit, z-buffered image from the front and the side.

    python3 tools/render_glb.py model.glb out.png [--clip N] [--times 0,0.5] [--size 512]

Only for checking rigs and clips by eye; Godot remains the real test.
"""
import argparse
import json
import struct
import sys
from io import BytesIO

import numpy as np
from PIL import Image

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def load(path):
    data = open(path, "rb").read()
    jl = struct.unpack("<I", data[12:16])[0]
    j = json.loads(data[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack("<I", data[off:off + 4])[0]
    return j, data[off + 8:off + 8 + bl]


def acc(j, b, i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    n = NC[a["type"]]
    dt = np.dtype(CT[a["componentType"]])
    start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0)
    if stride and stride != dt.itemsize * n:
        raw = np.frombuffer(b, np.uint8, count=stride * a["count"], offset=start).reshape(a["count"], stride)
        arr = raw[:, :dt.itemsize * n].copy().view(dt).reshape(a["count"], n)
    else:
        arr = np.frombuffer(b, dt, count=a["count"] * n, offset=start).reshape(a["count"], n)
    if a.get("normalized"):
        arr = arr.astype(np.float32) / np.iinfo(dt).max
    return arr.reshape(a["count"], 4, 4).transpose(0, 2, 1) if a["type"] == "MAT4" else arr


def qmat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def trs(t, r, s):
    m = np.eye(4)
    m[:3, :3] = qmat(r) * np.array(s)
    m[:3, 3] = t
    return m


def sample(j, b, anim, t):
    out = {}
    for ch in anim["channels"]:
        s = anim["samplers"][ch["sampler"]]
        ts = acc(j, b, s["input"])[:, 0]
        vs = acc(j, b, s["output"]).astype(float)
        if s.get("interpolation") == "CUBICSPLINE":
            vs = vs[1::3]
        tt = min(max(t, ts[0]), ts[-1])
        k = int(np.searchsorted(ts, tt, side="right") - 1)
        k = min(max(k, 0), len(ts) - 1)
        if k + 1 < len(ts) and ts[k + 1] > ts[k]:
            f = (tt - ts[k]) / (ts[k + 1] - ts[k])
            v = vs[k] * (1 - f) + vs[k + 1] * f
            if ch["target"]["path"] == "rotation":
                if np.dot(vs[k], vs[k + 1]) < 0:
                    v = vs[k] * (1 - f) - vs[k + 1] * f
                v /= np.linalg.norm(v)
        else:
            v = vs[k]
        out.setdefault(ch["target"]["node"], {})[ch["target"]["path"]] = v
    return out


def world_mats(j, pose):
    nodes = j["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    cache = {}

    def local(i):
        n = nodes[i]
        if "matrix" in n and i not in pose:
            return np.array(n["matrix"]).reshape(4, 4).T
        p = pose.get(i, {})
        return trs(p.get("translation", n.get("translation", [0, 0, 0])),
                   p.get("rotation", n.get("rotation", [0, 0, 0, 1])),
                   p.get("scale", n.get("scale", [1, 1, 1])))

    def world(i):
        if i not in cache:
            cache[i] = (world(parent[i]) if i in parent else np.eye(4)) @ local(i)
        return cache[i]

    return [world(i) for i in range(len(nodes))]


def texture(j, b, mat):
    pbr = mat.get("pbrMetallicRoughness", {}) if mat else {}
    if "baseColorTexture" not in pbr:
        c = pbr.get("baseColorFactor", [0.7, 0.7, 0.7, 1])
        return None, np.array(c[:3])
    img = j["images"][j["textures"][pbr["baseColorTexture"]["index"]]["source"]]
    bv = j["bufferViews"][img["bufferView"]]
    raw = b[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
    return np.asarray(Image.open(BytesIO(raw)).convert("RGB")).astype(np.float32) / 255, None


def posed_triangles(j, b, clip, t, morphs=None):
    pose = sample(j, b, j["animations"][clip], t) if clip is not None and j.get("animations") else {}
    W = world_mats(j, pose)
    tris = []
    for ni, n in enumerate(j["nodes"]):
        if "mesh" not in n:
            continue
        for prim in j["meshes"][n["mesh"]]["primitives"]:
            at = prim["attributes"]
            p = acc(j, b, at["POSITION"]).astype(float)
            names = j["meshes"][n["mesh"]].get("extras", {}).get("targetNames", [])
            for k, tgt in enumerate(prim.get("targets", [])):
                w = (morphs or {}).get(names[k] if k < len(names) else str(k), 0.0)
                if w:
                    p = p + w * acc(j, b, tgt["POSITION"]).astype(float)
            ph = np.c_[p, np.ones(len(p))]
            if "skin" in n and "JOINTS_0" in at:
                sk = j["skins"][n["skin"]]
                ibm = acc(j, b, sk["inverseBindMatrices"])
                J = np.array([W[jn] @ ibm[k] for k, jn in enumerate(sk["joints"])])
                ji = acc(j, b, at["JOINTS_0"]).astype(int)
                jw = acc(j, b, at["WEIGHTS_0"]).astype(float)
                M = np.einsum("vk,vkab->vab", jw, J[ji])
                wp = np.einsum("vab,vb->va", M, ph)[:, :3]
            else:
                wp = (W[ni] @ ph.T).T[:, :3]
            idx = acc(j, b, prim["indices"]).reshape(-1, 3) if "indices" in prim else np.arange(len(p)).reshape(-1, 3)
            uv = acc(j, b, at["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in at else np.zeros((len(p), 2))
            tex, col = texture(j, b, j["materials"][prim["material"]] if "material" in prim else None)
            tris.append((wp, idx, uv, tex, col))
    return tris


def draw(tris, yaw, size, bounds, focus=None):
    c, s = np.cos(yaw), np.sin(yaw)
    R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    lo, hi = bounds
    scale = size * 0.92 / max(hi[1] - lo[1], 1e-6)
    cx = (lo + hi) / 2
    if focus is not None:  # (x, y, z, height of the view in metres)
        cx = np.array(focus[:3])
        scale = size / focus[3]
    img = np.full((size, size, 3), 0.12, np.float32)
    zb = np.full((size, size), -np.inf)
    light = np.array([0.4, 0.6, 0.7]); light /= np.linalg.norm(light)
    for wp, idx, uv, tex, col in tris:
        v = (wp - cx) @ R.T
        sx = v[:, 0] * scale + size / 2
        sy = size / 2 - v[:, 1] * scale
        for f in idx:
            a, bb, cc = f
            x0, x1, x2 = sx[a], sx[bb], sx[cc]
            y0, y1, y2 = sy[a], sy[bb], sy[cc]
            den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(den) < 1e-9:
                continue
            n = np.cross(v[bb] - v[a], v[cc] - v[a])
            nl = np.linalg.norm(n)
            if nl == 0:
                continue
            n /= nl
            shade = 0.35 + 0.65 * abs(np.dot(n, light))
            xmin, xmax = int(max(min(x0, x1, x2), 0)), int(min(max(x0, x1, x2) + 1, size))
            ymin, ymax = int(max(min(y0, y1, y2), 0)), int(min(max(y0, y1, y2) + 1, size))
            if xmin >= xmax or ymin >= ymax:
                continue
            X, Y = np.meshgrid(np.arange(xmin, xmax) + 0.5, np.arange(ymin, ymax) + 0.5)
            l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den
            l1 = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den
            l2 = 1 - l0 - l1
            m = (l0 >= 0) & (l1 >= 0) & (l2 >= 0)
            if not m.any():
                continue
            z = l0 * v[a, 2] + l1 * v[bb, 2] + l2 * v[cc, 2]
            ys, xs = np.nonzero(m)
            ys2, xs2 = ys + ymin, xs + xmin
            zz = z[m]
            closer = zz > zb[ys2, xs2]
            if not closer.any():
                continue
            ys2, xs2, zz = ys2[closer], xs2[closer], zz[closer]
            L0, L1, L2 = l0[m][closer], l1[m][closer], l2[m][closer]
            if tex is not None:
                u = L0 * uv[a, 0] + L1 * uv[bb, 0] + L2 * uv[cc, 0]
                w = L0 * uv[a, 1] + L1 * uv[bb, 1] + L2 * uv[cc, 1]
                th, tw = tex.shape[:2]
                rgb = tex[(np.mod(w, 1) * (th - 1)).astype(int), (np.mod(u, 1) * (tw - 1)).astype(int)]
            else:
                rgb = np.tile(col, (len(zz), 1))
            zb[ys2, xs2] = zz
            img[ys2, xs2] = rgb * shade
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("glb")
    ap.add_argument("out")
    ap.add_argument("--clip", type=int, default=None)
    ap.add_argument("--times", default="0")
    ap.add_argument("--size", type=int, default=420)
    ap.add_argument("--views", default="0,90")
    ap.add_argument("--morph", default="", help="name=weight,... blend shapes to apply")
    ap.add_argument("--focus", default=None, help="x,y,z,h: centre and height of a close-up")
    a = ap.parse_args()
    j, b = load(a.glb)
    times = [float(x) for x in a.times.split(",")]
    yaws = [np.radians(float(x)) for x in a.views.split(",")]
    morphs = {kv.split("=")[0]: float(kv.split("=")[1]) for kv in a.morph.split(",") if "=" in kv}
    frames = [posed_triangles(j, b, a.clip, t, morphs) for t in times]
    allp = np.vstack([wp for fr in frames for wp, *_ in fr])
    bounds = (allp.min(0), allp.max(0))
    rows = []
    for fr in frames:
        rows.append(np.hstack([draw(fr, y, a.size, bounds, [float(v) for v in a.focus.split(",")] if a.focus else None) for y in yaws]))
    out = np.vstack(rows)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(a.out)
    h = bounds[1][1] - bounds[0][1]
    print(f"{a.out}: {len(times)} frame(s), posed height {h:.3f} m")


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Report what a .glb holds before it goes into the game.

Use it on every model that arrives from Meshy (or anywhere else) before it
replaces a working asset:

    python3 tools/inspect_glb.py path/to/model.glb [--json]

It lists meshes (vertex and triangle counts, morph targets / blend shapes),
skins and their joints (the skeleton), animations (name, length, which
channels they drive), materials and textures (with pixel sizes), and the
model's bounding box and height in metres. Then it checks the things the
game needs from a character (a humanoid skeleton, a sensible height, face
blend shapes or a jaw bone for talking, eyelids for blinking) and prints
warnings. Standard library only, so it runs anywhere.
"""
import json
import struct
import sys

HUMANOID_HINTS = {
    "hips": ["hips", "pelvis"],
    "spine": ["spine"],
    "neck": ["neck"],
    "head": ["head"],
    "left_arm": ["leftarm", "l_upperarm", "upperarm_l", "leftupperarm"],
    "right_arm": ["rightarm", "r_upperarm", "upperarm_r", "rightupperarm"],
    "left_leg": ["leftupleg", "l_thigh", "thigh_l", "leftupperleg"],
    "right_leg": ["rightupleg", "r_thigh", "thigh_r", "rightupperleg"],
}
TALK_SHAPES = ["jawopen", "mouthopen", "viseme_aa", "mouthwide", "aa", "jaw"]
BLINK_SHAPES = ["eyeblink", "blink", "eyesclosed"]


def read_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, version, length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        raise SystemExit(f"{path}: not a binary glTF (.glb)")
    off = 12
    doc, binc = None, b""
    while off < length:
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            doc = json.loads(chunk.decode("utf-8"))
        elif ctype == 0x004E4942:
            binc = chunk
        off += 8 + clen
    return doc, binc


def image_size(doc, binc, img):
    if "bufferView" not in img:
        return None
    bv = doc["bufferViews"][img["bufferView"]]
    raw = binc[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
    if raw[:8] == b"\x89PNG\r\n\x1a\n":
        w, h = struct.unpack(">II", raw[16:24])
        return w, h
    if raw[:2] == b"\xff\xd8":
        i = 2
        while i < len(raw):
            if raw[i] != 0xFF:
                break
            marker = raw[i + 1]
            seg = struct.unpack(">H", raw[i + 2:i + 4])[0]
            if marker in (0xC0, 0xC1, 0xC2):
                h, w = struct.unpack(">HH", raw[i + 5:i + 9])
                return w, h
            i += 2 + seg
    return None


def mat_mul(a, b):
    return [sum(a[r + 4 * k] * b[k + 4 * c] for k in range(4)) for c in range(4) for r in range(4)]


def node_matrix(n):
    if "matrix" in n:
        return n["matrix"]
    t = n.get("translation", [0, 0, 0])
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    s = n.get("scale", [1, 1, 1])
    r = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0,
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0,
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0,
         0, 0, 0, 1]
    for c in range(3):
        for rr in range(3):
            r[rr + 4 * c] *= s[c]
    r[12], r[13], r[14] = t
    return r


def inspect(path):
    doc, binc = read_glb(path)
    nodes = doc.get("nodes", [])
    acc = doc.get("accessors", [])
    out = {"file": path, "meshes": [], "skins": [], "animations": [], "materials": [], "images": []}

    # World bounding box from POSITION min/max of every mesh node.
    world = [None] * len(nodes)
    def walk(i, parent):
        m = mat_mul(parent, node_matrix(nodes[i]))
        world[i] = m
        for c in nodes[i].get("children", []):
            walk(c, m)
    ident = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]
    scene = doc.get("scenes", [{}])[doc.get("scene", 0)] if doc.get("scenes") else {"nodes": list(range(len(nodes)))}
    for r in scene.get("nodes", []):
        walk(r, ident)
    lo, hi = [1e9] * 3, [-1e9] * 3
    for i, n in enumerate(nodes):
        if "mesh" not in n or world[i] is None:
            continue
        m = world[i]
        for p in doc["meshes"][n["mesh"]]["primitives"]:
            a = acc[p["attributes"]["POSITION"]]
            if "min" not in a:
                continue
            for cx in (a["min"][0], a["max"][0]):
                for cy in (a["min"][1], a["max"][1]):
                    for cz in (a["min"][2], a["max"][2]):
                        v = [m[0] * cx + m[4] * cy + m[8] * cz + m[12],
                             m[1] * cx + m[5] * cy + m[9] * cz + m[13],
                             m[2] * cx + m[6] * cy + m[10] * cz + m[14]]
                        lo = [min(lo[k], v[k]) for k in range(3)]
                        hi = [max(hi[k], v[k]) for k in range(3)]
    out["bounds_min"], out["bounds_max"] = lo, hi
    out["height_m"] = round(hi[1] - lo[1], 3) if hi[1] > lo[1] else None

    for mi, mesh in enumerate(doc.get("meshes", [])):
        verts = tris = 0
        targets = 0
        for p in mesh["primitives"]:
            verts += acc[p["attributes"]["POSITION"]]["count"]
            tris += (acc[p["indices"]]["count"] if "indices" in p else acc[p["attributes"]["POSITION"]]["count"]) // 3
            targets = max(targets, len(p.get("targets", [])))
        names = mesh.get("extras", {}).get("targetNames", [])
        out["meshes"].append({"name": mesh.get("name", f"mesh{mi}"), "vertices": verts, "triangles": tris,
                              "morph_targets": names or targets})
    for si, skin in enumerate(doc.get("skins", [])):
        out["skins"].append({"name": skin.get("name", f"skin{si}"),
                             "joints": [nodes[j].get("name", f"node{j}") for j in skin["joints"]]})
    for ai, an in enumerate(doc.get("animations", [])):
        length = 0.0
        paths = set()
        for ch in an["channels"]:
            s = an["samplers"][ch["sampler"]]
            a = acc[s["input"]]
            if "max" in a:
                length = max(length, a["max"][0])
            paths.add(ch["target"]["path"])
        out["animations"].append({"name": an.get("name", f"anim{ai}"), "seconds": round(length, 2),
                                  "channels": len(an["channels"]), "drives": sorted(paths)})
    for mat in doc.get("materials", []):
        pbr = mat.get("pbrMetallicRoughness", {})
        maps = [k for k in ("baseColorTexture", "metallicRoughnessTexture") if k in pbr]
        maps += [k for k in ("normalTexture", "occlusionTexture", "emissiveTexture") if k in mat]
        out["materials"].append({"name": mat.get("name", ""), "maps": maps})
    for ii, img in enumerate(doc.get("images", [])):
        out["images"].append({"name": img.get("name", f"image{ii}"), "mime": img.get("mimeType", ""),
                              "size": image_size(doc, binc, img)})
    out["warnings"] = checks(out)
    return out


def checks(r):
    w = []
    h = r.get("height_m")
    if h is None:
        w.append("no mesh bounds found")
    elif not (1.4 <= h <= 2.3):
        w.append(f"height {h} m is outside 1.4-2.3 m: scale it in Meshy export or in the game's look")
    if not r["skins"]:
        w.append("no skin/skeleton: the model is static and needs rigging (Meshy Rigging) before it can animate")
    else:
        joints = " ".join(j.lower().replace("_", "").replace(".", "") for j in r["skins"][0]["joints"])
        missing = [k for k, hints in HUMANOID_HINTS.items() if not any(x.replace("_", "") in joints for x in hints)]
        if missing:
            w.append("skeleton is missing humanoid bones: " + ", ".join(missing))
        if "jaw" not in joints:
            w.append("no jaw bone in the skeleton")
    shapes = " ".join(str(n).lower() for m in r["meshes"] if isinstance(m["morph_targets"], list) for n in m["morph_targets"])
    if not any(s in shapes for s in TALK_SHAPES):
        w.append("no mouth blend shapes (jawOpen / visemes): lip movement needs a face rig added (see NEXT_TASKS.md)")
    if not any(s in shapes for s in BLINK_SHAPES):
        w.append("no blink blend shape: blinking needs eyelid shapes added")
    if not r["animations"]:
        w.append("no animations: add idle/walk/talk/sit clips (Meshy Animation) or rely on procedural motion")
    tris = sum(m["triangles"] for m in r["meshes"])
    if tris > 80000:
        w.append(f"{tris} triangles: consider Meshy Remesh to 20k-50k for an NPC")
    for img in r["images"]:
        if img["size"] and max(img["size"]) > 4096:
            w.append(f"texture {img['name']} is {img['size']}: 2048 is plenty for an NPC")
    return w


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        raise SystemExit(__doc__)
    for path in args:
        r = inspect(path)
        if "--json" in sys.argv:
            print(json.dumps(r, indent=2))
            continue
        print(f"== {path}")
        print(f"height: {r['height_m']} m   bounds: {[round(v, 2) for v in r['bounds_min']]} .. {[round(v, 2) for v in r['bounds_max']]}")
        for m in r["meshes"]:
            mt = m["morph_targets"]
            print(f"mesh {m['name']}: {m['vertices']} verts, {m['triangles']} tris, morph targets: {mt if mt else 'none'}")
        for s in r["skins"]:
            print(f"skin {s['name']}: {len(s['joints'])} joints: {', '.join(s['joints'])}")
        for a in r["animations"]:
            print(f"animation {a['name']}: {a['seconds']} s, {a['channels']} channels ({', '.join(a['drives'])})")
        for m in r["materials"]:
            print(f"material {m['name']}: {', '.join(m['maps']) or 'no maps'}")
        for i in r["images"]:
            print(f"image {i['name']}: {i['mime']} {i['size']}")
        for x in r["warnings"]:
            print("WARNING:", x)


if __name__ == "__main__":
    main()

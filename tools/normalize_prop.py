#!/usr/bin/env python3
"""Puts a Meshy prop into the game's frame: feet on y=0, centred on x/z,
scaled per axis, under one root node. Geometry and textures are untouched;
only a parent transform is added, so the file can be re-made from the
Meshy download at any time.

    python3 tools/normalize_prop.py in.glb out.glb --scale 1.15,1,0.72 [--name Throne]

Prints the resulting bounds. Standard library + numpy (via render_glb).
"""
import argparse
import json
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import render_glb as R  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--scale", default="1,1,1")
    ap.add_argument("--name", default="Prop")
    a = ap.parse_args()
    s = np.array([float(v) for v in a.scale.split(",")])
    raw = open(a.src, "rb").read()
    j, b = R.load(a.src)
    P = np.vstack([w for w, *_ in R.posed_triangles(j, b, None, 0)])
    lo, hi = P.min(0), P.max(0)
    centre = np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    t = -centre * s
    scene = j["scenes"][j.get("scene", 0)]
    j["nodes"].append({"name": a.name, "children": list(scene["nodes"]),
                       "translation": [float(v) for v in t], "scale": [float(v) for v in s]})
    scene["nodes"] = [len(j["nodes"]) - 1]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    jl = struct.unpack("<I", raw[12:16])[0]
    rest = raw[20 + jl:]
    with open(a.out, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + len(rest)))
        fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        fh.write(rest)
    print("bounds after: %s .. %s" % (np.round((lo - centre) * s, 3), np.round((hi - centre) * s, 3)))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Turns a Meshy rig plus its animation downloads into one game-ready GLB.

    python3 tools/build_skinned_character.py tools/characters/king_regent.json

The config (JSON) names the rigged GLB, the clip GLBs (each becomes an
animation with the game's clip name), the face landmarks and the output path.
Steps:
  1. Cloth repair: Meshy's auto-rig skins capes and robe panels that hang
     near the arms to the arm bones, so they fly out like wings when the
     character gestures. Any vertex further from the arm than a sleeve's
     radius hands its arm weight to the nearest spine/hip bone.
  2. Face: adds the blend shapes the game's face player uses (jawOpen,
     mouthWide, eyeBlink), built from landmarks on the head.
  3. Clips: copies each clip's animation (same skeleton, matched by bone
     name) into the rig file under its game name.
The source files are never changed.
"""
import json
import struct
import sys

import numpy as np

sys.path.insert(0, __file__.rsplit("/", 1)[0])
import render_glb as R  # noqa: E402


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def seg_dist(p, a, b):
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(p - (a + t[:, None] * ab), axis=1)


def mat_to_quat(m):
    t = np.trace(m)
    if t > 0:
        r = np.sqrt(1 + t) * 2
        q = [(m[2, 1] - m[1, 2]) / r, (m[0, 2] - m[2, 0]) / r, (m[1, 0] - m[0, 1]) / r, 0.25 * r]
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        r = np.sqrt(1 + m[0, 0] - m[1, 1] - m[2, 2]) * 2
        q = [0.25 * r, (m[0, 1] + m[1, 0]) / r, (m[0, 2] + m[2, 0]) / r, (m[2, 1] - m[1, 2]) / r]
    elif m[1, 1] > m[2, 2]:
        r = np.sqrt(1 + m[1, 1] - m[0, 0] - m[2, 2]) * 2
        q = [(m[0, 1] + m[1, 0]) / r, 0.25 * r, (m[1, 2] + m[2, 1]) / r, (m[0, 2] - m[2, 0]) / r]
    else:
        r = np.sqrt(1 + m[2, 2] - m[0, 0] - m[1, 1]) * 2
        q = [(m[0, 2] + m[2, 0]) / r, (m[1, 2] + m[2, 1]) / r, 0.25 * r, (m[1, 0] - m[0, 1]) / r]
    q = np.array(q)
    return q / np.linalg.norm(q)


class Builder:
    def __init__(self, path):
        self.j, bin_ = R.load(path)
        self.bin = bytearray(bin_)
        j = self.j
        self.names = [n.get("name", "") for n in j["nodes"]]
        self.mesh_node = next(i for i, n in enumerate(j["nodes"]) if "mesh" in n and "skin" in n)
        self.prim = j["meshes"][j["nodes"][self.mesh_node]["mesh"]]["primitives"][0]
        sk = j["skins"][j["nodes"][self.mesh_node]["skin"]]
        self.joints = sk["joints"]
        self.ibm = R.acc(j, bytes(self.bin), sk["inverseBindMatrices"])
        W = R.world_mats(j, {})
        self.joint_pos = {self.names[jn]: np.linalg.inv(self.ibm[k])[:3, 3] for k, jn in enumerate(self.joints)}
        self.slot = {self.names[jn]: k for k, jn in enumerate(self.joints)}
        at = self.prim["attributes"]
        b = bytes(self.bin)
        self.pos = R.acc(j, b, at["POSITION"]).astype(np.float64)
        self.ji = R.acc(j, b, at["JOINTS_0"]).astype(np.int64)
        self.jw = R.acc(j, b, at["WEIGHTS_0"]).astype(np.float64)
        J = np.array([W[jn] @ self.ibm[k] for k, jn in enumerate(self.joints)])
        self.skin_m = np.einsum("vk,vkab->vab", self.jw, J[self.ji])
        ph = np.c_[self.pos, np.ones(len(self.pos))]
        self.world = np.einsum("vab,vb->va", self.skin_m, ph)[:, :3]

    # --- buffer helpers ---------------------------------------------------------
    def _add(self, arr, ctype, typ, target=None, minmax=False):
        while len(self.bin) % 4:
            self.bin.append(0)
        raw = np.ascontiguousarray(arr).tobytes()
        bv = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(raw)}
        if target:
            bv["target"] = target
        self.bin += raw
        self.j["bufferViews"].append(bv)
        a = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": ctype,
             "count": int(arr.shape[0]), "type": typ}
        if minmax:
            a["min"] = arr.min(0).tolist() if arr.ndim > 1 else [float(arr.min())]
            a["max"] = arr.max(0).tolist() if arr.ndim > 1 else [float(arr.max())]
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    # --- 1. cloth repair ----------------------------------------------------------
    def fix_cloth(self, cfg):
        jp = self.joint_pos
        torso = [b for b in cfg["torso_bones"] if b in self.slot]
        moved = 0
        for side in ("Left", "Right"):
            arm, fore, hand = jp[side + "Arm"], jp[side + "ForeArm"], jp[side + "Hand"]
            tip = hand + (hand - fore) / np.linalg.norm(hand - fore) * cfg["hand_length"]
            segs = [(arm, fore, cfg["upper_arm_radius"]), (fore, hand, cfg["forearm_radius"]), (hand, tip, cfg["hand_radius"])]
            # keep = 1 inside the sleeve, fading to 0 a few centimetres outside it.
            keep = np.zeros(len(self.world))
            for a, b, rad in segs:
                d = seg_dist(self.world, a, b)
                keep = np.maximum(keep, 1 - smooth(rad, rad + cfg["fade"], d))
            arm_slots = [self.slot[side + n] for n in ("Arm", "ForeArm", "Hand")]
            is_arm = np.isin(self.ji, arm_slots)
            lost = (self.jw * is_arm).sum(1) * (1 - keep)
            idx = np.nonzero(lost > 1e-4)[0]
            moved += len(idx)
            ty = np.array([jp[t][1] for t in torso])
            for v in idx:
                frac = 1 - keep[v]
                w = self.jw[v].copy()
                w[is_arm[v]] *= keep[v]
                target = self.slot[torso[int(np.argmin(np.abs(ty - self.world[v, 1])))]]
                ji = self.ji[v]
                if target in ji:
                    w[list(ji).index(target)] += lost[v]
                else:
                    k = int(np.argmin(w))
                    if w[k] > 1e-6 and frac < 0.999:
                        w[k] = 0.0  # drop the smallest influence to make room
                    ji[k] = target
                    w[k] += lost[v]
                self.jw[v] = w / w.sum()
        self.prim["attributes"]["JOINTS_0"] = self._add(self.ji.astype(np.uint8), 5121, "VEC4", 34962)
        self.prim["attributes"]["WEIGHTS_0"] = self._add(self.jw.astype(np.float32), 5126, "VEC4", 34962)
        return moved

    # --- 2. face shapes ------------------------------------------------------------
    def _to_mesh_space(self, delta_world):
        inv = np.linalg.inv(self.skin_m[:, :3, :3])
        return np.einsum("vab,vb->va", inv, delta_world)

    def face(self, f):
        p = self.world
        head_w = np.zeros(len(p))
        for b in ("Head", "neck"):
            if b in self.slot:
                head_w += (self.jw * (self.ji == self.slot[b])).sum(1)
        on_head = head_w > 0.5
        cx = f["mouth"][0]
        shapes = {}

        # jawOpen: chin, lower lip and beard swing down about the jaw hinge.
        hy, hz = f["jaw_hinge"]
        my = f["mouth"][1]
        lat = 1 - smooth(f["jaw_half_width"] * 0.7, f["jaw_half_width"], np.abs(p[:, 0] - cx))
        below_mouth = smooth(my + 0.004, my - 0.008, p[:, 1])
        above_neck = smooth(f["chin_y"] - 0.035, f["chin_y"] - 0.005, p[:, 1])
        forward = smooth(hz + 0.01, hz + 0.06, p[:, 2])
        wgt = lat * below_mouth * above_neck * forward * on_head
        ang = np.radians(f["jaw_degrees"])
        y, z = p[:, 1] - hy, p[:, 2] - hz
        ny = y * np.cos(ang) + z * np.sin(ang)
        nz = -y * np.sin(ang) + z * np.cos(ang)
        d = np.zeros_like(p)
        d[:, 1] = (ny - y) * wgt
        d[:, 2] = (nz - z) * wgt
        shapes["jawOpen"] = d

        # mouthWide: the lip corners pull outward and slightly back.
        d = np.zeros_like(p)
        for sx in (-1, 1):
            c = np.array([cx + sx * f["mouth_half_width"], my, f["mouth"][2]])
            g = np.exp(-np.sum((p - c) ** 2, 1) / (2 * 0.012 ** 2)) * on_head * (p[:, 2] > c[2] - 0.03)
            d[:, 0] += sx * 0.007 * g
            d[:, 1] += 0.0015 * g
            d[:, 2] -= 0.002 * g
        shapes["mouthWide"] = d

        # eyeBlink: the skin between brow and lower lid slides down over the
        # eye, so the lid's skin texture covers the painted eye.
        d = np.zeros_like(p)
        for e in f["eyes"]:
            ex, ey, ez = e
            low = ey - f["eye_half_height"]
            top = ey + f["eye_half_height"] * 2.2
            lateral = np.exp(-((p[:, 0] - ex) ** 2) / (2 * f["eye_half_width"] ** 2))
            # "eye_depth" stops at the face, so a helmet brim in front of
            # the eyes stays put.
            front = (p[:, 2] > ez - 0.025) & (p[:, 2] < ez + f.get("eye_depth", 1.0))
            band = (p[:, 1] > low) & (p[:, 1] < top + 0.012)
            squash = low + (p[:, 1] - low) * 0.1  # everything above the lower lid collapses onto it
            fade = 1 - smooth(top, top + 0.012, p[:, 1])
            m = lateral * front * band * fade * on_head
            d[:, 1] += (squash - p[:, 1]) * m
            d[:, 2] += 0.002 * m
        shapes["eyeBlink"] = d

        names = list(f["shapes"])
        for name, delta in getattr(self, "extra_shapes", {}).items():
            shapes[name] = delta
            names.append(name)
        targets = []
        for name in names:
            dm = self._to_mesh_space(shapes[name]).astype(np.float32)
            targets.append({"POSITION": self._add(dm, 5126, "VEC3", 34962, minmax=True)})
        self.prim["targets"] = targets
        mesh = self.j["meshes"][self.j["nodes"][self.mesh_node]["mesh"]]
        mesh["weights"] = [0.0] * len(targets)
        mesh.setdefault("extras", {})["targetNames"] = names
        out = {}
        for k, v in shapes.items():
            moved = np.linalg.norm(v, axis=1) > 1e-4
            box = (np.round(p[moved].min(0), 3).tolist(), np.round(p[moved].max(0), 3).tolist()) if moved.any() else None
            out[k] = (int(moved.sum()), box)
        return out

    # --- 2b. closed hands -------------------------------------------------------------
    def hand_shapes(self, cfg):
        """Adds handClose_L / handClose_R: the fingers curl into a fist.

        Meshy's rig has no finger bones, so the fist is a blend shape. The
        hand's long axis runs from the wrist to the fingertips; its palm faces
        the body in the A-pose. Each finger vertex past a knuckle line turns
        toward the palm about three hinges (knuckle, middle, tip joints),
        applied tip first so the joints fold in a chain."""
        out = {}
        p = self.world
        for side, name in (("Left", "handClose_L"), ("Right", "handClose_R")):
            wrist = self.joint_pos[side + "Hand"]
            w = (self.jw * (self.ji == self.slot[side + "Hand"])).sum(1)
            on = w > 0.05
            fore = wrist - self.joint_pos[side + "ForeArm"]
            s0 = (p[on] - wrist) @ (fore / np.linalg.norm(fore))
            tips = p[on][s0 > np.percentile(s0, 90)].mean(0)
            axis = (tips - wrist) / np.linalg.norm(tips - wrist)
            length = float(np.percentile((p[on] - wrist) @ axis, 99))
            c = p[on & (w > 0.5)] - p[on & (w > 0.5)].mean(0)
            normal = np.linalg.svd(c, full_matrices=False)[2][2]
            normal -= axis * (normal @ axis)
            normal /= np.linalg.norm(normal)
            # The palm faces the body's middle and down in the A-pose.
            if normal @ np.array([-np.sign(wrist[0]), -1.0, 0.0]) < 0:
                normal = -normal
            k = np.cross(axis, normal)
            k /= np.linalg.norm(k)
            s = (p - wrist) @ axis
            d = p.copy()
            for frac, deg in reversed(list(zip(cfg.get("hinges", [0.5, 0.68, 0.84]), cfg.get("degrees", [70, 80, 45])))):
                h = frac * length
                ang = np.radians(deg) * smooth(h - 0.006, h + 0.006, s) * np.clip(w, 0, 1) * on
                o = wrist + axis * h
                v = d - o
                cos, sin = np.cos(ang)[:, None], np.sin(ang)[:, None]
                d = o + v * cos + np.cross(k, v) * sin + k * (v @ k)[:, None] * (1 - cos)
            out[name] = d - p
        self.extra_shapes = out
        return {n: int((np.linalg.norm(v, axis=1) > 1e-4).sum()) for n, v in out.items()}

    # --- 3. clips --------------------------------------------------------------------
    def add_clip(self, path, name):
        cj, cb = R.load(path)
        cn = [n.get("name", "") for n in cj["nodes"]]
        anim = cj["animations"][0]
        out = {"name": name, "channels": [], "samplers": []}
        for ch in anim["channels"]:
            target = cn[ch["target"]["node"]]
            if target not in self.names:
                continue
            s = anim["samplers"][ch["sampler"]]
            ins = R.acc(cj, cb, s["input"]).astype(np.float32)
            outs = R.acc(cj, cb, s["output"]).astype(np.float32)
            out["samplers"].append({
                "input": self._add(ins, 5126, "SCALAR", minmax=True),
                "output": self._add(outs, 5126, "VEC4" if outs.shape[1] == 4 else "VEC3"),
                "interpolation": s.get("interpolation", "LINEAR")})
            out["channels"].append({"sampler": len(out["samplers"]) - 1,
                                    "target": {"node": self.names.index(target), "path": ch["target"]["path"]}})
        self.j.setdefault("animations", []).append(out)
        return float(ins.max())

    def hold_clip(self, name, cfg):
        """Turns a clip into one held pose with slow breathing.

        Meshy's library idle looks round over the shoulder; a guard should
        stand still. The pose is the clip's frame where the head faces most
        nearly straight ahead (or cfg["time"]); `breathe` maps bone names to
        degrees of a slow pitch about the bone's own X axis."""
        anim = next(a for a in self.j["animations"] if a["name"] == name)
        b = bytes(self.bin)
        ts = R.acc(self.j, b, anim["samplers"][0]["input"])[:, 0]
        head = self.names.index("Head")
        if "time" in cfg:
            t = float(cfg["time"])
        else:
            best = None
            for tt in np.linspace(ts[0], ts[-1], 60):
                W = R.world_mats(self.j, R.sample(self.j, b, anim, tt))
                fwd = W[head][:3, :3] @ np.array([0.0, 0.0, 1.0])
                hips = W[self.names.index("Hips")][:3, :3] @ np.array([0.0, 0.0, 1.0])
                yaw = abs(np.arctan2(fwd[0], fwd[2]) - np.arctan2(hips[0], hips[2]))
                if best is None or yaw < best[0]:
                    best = (yaw, tt)
            t = best[1]
        pose = R.sample(self.j, b, anim, t)
        length = float(cfg.get("length", 4.0))
        breathe = cfg.get("breathe", {})
        keys = np.array([0.0, length * 0.5, length], np.float32)
        out = {"name": name, "channels": [], "samplers": []}
        for node, paths in pose.items():
            for path, v in paths.items():
                vals = np.array([v, v, v], np.float32)
                bone = self.names[node]
                if path == "rotation" and bone in breathe:
                    a = np.radians(float(breathe[bone])) * 0.5
                    dq = np.array([np.sin(a * 0.5), 0.0, 0.0, np.cos(a * 0.5)])
                    x1, y1, z1, w1 = v
                    x2, y2, z2, w2 = dq
                    mid = np.array([w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
                                    w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2])
                    vals[1] = mid / np.linalg.norm(mid)
                out["samplers"].append({"input": self._add(keys, 5126, "SCALAR", minmax=True),
                                        "output": self._add(vals, 5126, "VEC4" if path == "rotation" else "VEC3"),
                                        "interpolation": "LINEAR"})
                out["channels"].append({"sampler": len(out["samplers"]) - 1, "target": {"node": node, "path": path}})
        self.j["animations"][self.j["animations"].index(anim)] = out
        return t

    # --- 4. tears ----------------------------------------------------------------------
    def remove_torn(self, max_stretch, frames):
        """Drops triangles that stretch far beyond their rest size in any clip.

        Where a hand rests against the robe, the remesh welded them together;
        when the hand moves, the welding triangles become long skin-coloured
        sheets. Removing them separates hand and robe (the gap is where they
        touched, so it stays hidden)."""
        b = bytes(self.bin)
        idx = R.acc(self.j, b, self.prim["indices"]).reshape(-1, 3).astype(np.int64)
        ph = np.c_[self.pos, np.ones(len(self.pos))]

        def edges(p):
            return np.stack([np.linalg.norm(p[idx[:, k]] - p[idx[:, (k + 1) % 3]], axis=1) for k in range(3)], 1)

        rest = np.maximum(edges(self.world), 1e-4)
        worst = np.ones(len(idx))
        for anim in self.j.get("animations", []):
            tmax = max(float(R.acc(self.j, b, s["input"]).max()) for s in anim["samplers"])
            for t in np.linspace(0, tmax, frames):
                W = R.world_mats(self.j, R.sample(self.j, b, anim, t))
                J = np.array([W[jn] @ self.ibm[k] for k, jn in enumerate(self.joints)])
                M = np.einsum("vk,vkab->vab", self.jw, J[self.ji])
                p = np.einsum("vab,vb->va", M, ph)[:, :3]
                worst = np.maximum(worst, (edges(p) / rest).max(1))
        # Only tear where an arm meets something that isn't the arm (the
        # hand-robe welds); stretched cloth elsewhere stays closed.
        arm = np.array([self.names[jn].replace("Left", "").replace("Right", "") in ("Arm", "ForeArm", "Hand")
                        for jn in self.joints])
        dom_arm = arm[self.ji[np.arange(len(self.ji)), self.jw.argmax(1)]][idx]
        mixed = dom_arm.any(1) & ~dom_arm.all(1)
        near_hand = np.zeros(len(idx), bool)
        for side in ("Left", "Right"):
            h, f = self.joint_pos[side + "Hand"], self.joint_pos[side + "ForeArm"]
            d = seg_dist(self.world, f + (h - f) * 0.5, h + (h - f) / np.linalg.norm(h - f) * 0.2)
            near_hand |= (d[idx] < 0.12).any(1)
        keep = (worst <= max_stretch) | ~(mixed | near_hand)
        self.prim["indices"] = self._add(idx[keep].reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)
        return int((~keep).sum())

    # --- 5. seated clips -----------------------------------------------------------
    def anchor_hips(self, clip, hips_y, mode):
        """Moves a clip's root so the hips sit over the origin at `hips_y`.

        Meshy's seated clips each put the hips somewhere different (a chair
        behind, to one side, higher or lower). The game seats the character
        by placing the origin on the throne, so every seated clip must share
        one hip position. mode "mean" uses the clip's average hip position,
        "end" its last frame (a stand-to-sit transition ends seated)."""
        b = bytes(self.bin)
        anim = next(a for a in self.j["animations"] if a["name"] == clip)
        hips = self.names.index("Hips")
        parent = next(i for i, n in enumerate(self.j["nodes"]) if hips in n.get("children", []))
        to_local = np.linalg.inv(R.world_mats(self.j, {})[parent][:3, :3])
        ch = next(c for c in anim["channels"] if c["target"]["node"] == hips and c["target"]["path"] == "translation")
        s = anim["samplers"][ch["sampler"]]
        tmax = float(R.acc(self.j, b, s["input"]).max())
        pts = [R.world_mats(self.j, R.sample(self.j, b, anim, t))[hips][:3, 3] for t in np.linspace(0, tmax, 24)]
        ref = np.mean(pts, 0) if mode == "mean" else pts[-1]
        shift = to_local @ (np.array([0.0, hips_y, 0.0]) - ref)
        a = self.j["accessors"][s["output"]]
        bv = self.j["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        vals = np.frombuffer(bytes(self.bin[off:off + a["count"] * 12]), np.float32).reshape(-1, 3) + shift
        self.bin[off:off + a["count"] * 12] = vals.astype(np.float32).tobytes()
        return ref

    # --- 6. hand reach -----------------------------------------------------------
    def reach(self, cfg):
        """Bends one arm of one clip so the hand arrives where it should.

        Library clips are made for an average body; on this character Meshy's
        "Stand and Drink" lifts the cup to his forehead. While the hand is
        above `from_y`..`to_y` (blended in), the upper arm is turned so the
        hand goes to a point fixed to the head (`target`, metres in the head's
        rest frame relative to the Head bone), e.g. just in front of the lips."""
        b = bytes(self.bin)
        anim = next(a for a in self.j["animations"] if a["name"] == cfg["clip"])
        arm, hand, headb = (self.names.index(cfg[k]) for k in ("arm", "hand", "head"))
        parent = next(i for i, n in enumerate(self.j["nodes"]) if arm in n.get("children", []))
        ch = next(c for c in anim["channels"] if c["target"]["node"] == arm and c["target"]["path"] == "rotation")
        s = anim["samplers"][ch["sampler"]]
        times = R.acc(self.j, b, s["input"])[:, 0]
        a = self.j["accessors"][s["output"]]
        bv = self.j["bufferViews"][a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        quats = np.frombuffer(bytes(self.bin[off:off + a["count"] * 16]), np.float32).reshape(-1, 4).astype(np.float64)
        rest = R.world_mats(self.j, {})
        rest_head_rot = rest[headb][:3, :3] / np.linalg.norm(rest[headb][:3, 0])
        offset = rest_head_rot.T @ np.array(cfg["target"])  # target in the head's own frame
        moved = 0
        for k, t in enumerate(times):
            W = R.world_mats(self.j, R.sample(self.j, b, anim, float(t)))
            S, Hh = W[arm][:3, 3], W[hand][:3, 3]
            w = float(smooth(cfg["from_y"], cfg["to_y"], Hh[1]))
            if w <= 0:
                continue
            hr = W[headb][:3, :3] / np.linalg.norm(W[headb][:3, 0])
            D = Hh + w * (W[headb][:3, 3] + hr @ offset - Hh)
            u, v = (Hh - S) / np.linalg.norm(Hh - S), (D - S) / np.linalg.norm(D - S)
            axis = np.cross(u, v)
            sn, cs = np.linalg.norm(axis), float(np.dot(u, v))
            if sn < 1e-6:
                continue
            axis /= sn
            ang = np.arctan2(sn, cs)
            K = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
            Rw = np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K
            P = W[parent][:3, :3] / np.linalg.norm(W[parent][:3, 0])
            L = R.qmat(quats[k])
            newL = P.T @ Rw @ P @ L
            quats[k] = mat_to_quat(newL)
            moved += 1
        self.bin[off:off + a["count"] * 16] = quats.astype(np.float32).tobytes()
        return moved

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * ((4 - len(js) % 4) % 4)
        total = 12 + 8 + len(js) + 8 + len(self.bin)
        with open(path, "wb") as fh:
            fh.write(struct.pack("<III", 0x46546C67, 2, total))
            fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            fh.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))


def main():
    cfg = json.load(open(sys.argv[1]))
    base = cfg.get("source_dir", "")
    b = Builder(base + cfg["rig"])
    if cfg.get("drop_rig_animations", True):
        b.j["animations"] = []
    if "cloth" in cfg:
        print("cloth repair: %d vertices handed from the arms to the torso" % b.fix_cloth(cfg["cloth"]))
    if "hands" in cfg:
        print("hand shapes (vertices moved):", b.hand_shapes(cfg["hands"]))
    print("face shapes (vertices moved):", b.face(cfg["face"]))
    for name, f in cfg["clips"].items():
        print("clip %-9s %5.2f s  <- %s" % (name, b.add_clip(base + f, name), f))
    for name, hold in cfg.get("hold", {}).items():
        print("held %-9s at %.2f s of the original clip, with breathing" % (name, b.hold_clip(name, hold)))
    meta = {"clips": list(cfg["clips"]), "face_shapes": cfg["face"]["shapes"]}
    seat = cfg.get("seated")
    if seat:
        for clip, mode in seat["clips"].items():
            ref = b.anchor_hips(clip, seat["hips_y"], mode)
            print("seated %-9s hips were at %s, now over the origin at %.2f m" % (clip, np.round(ref, 2), seat["hips_y"]))
        meta["sit_hips_y"] = seat["hips_y"]
    for r in cfg.get("reach", []):
        print("reach %s: %s bent on %d keys" % (r["clip"], r["arm"], b.reach(r)))
    if "max_stretch" in cfg:
        print("tears: %d stretched triangles removed" % b.remove_torn(cfg["max_stretch"], cfg.get("stretch_frames", 10)))
    b.save(cfg["output"])
    meta["height"] = round(float(b.world[:, 1].max() - b.world[:, 1].min()), 3)
    meta["facing"] = "+Z"
    with open(cfg["output"].rsplit(".", 1)[0] + ".skin.json", "w") as fh:
        json.dump(meta, fh, indent=1)
    print("wrote", cfg["output"], "and its .skin.json")


if __name__ == "__main__":
    main()

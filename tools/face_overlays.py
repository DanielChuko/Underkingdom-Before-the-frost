"""Eyelids and a mouth opening for Meshy heads (used by build_skinned_character.py).

Meshy heads are one textured surface with the eyes and lips painted on, and
only about ten vertices round each eye. Bending that surface to blink drags
whole triangles of the face texture about, so patches of skin open and shut.
Instead this adds a second, small primitive to the character mesh:

* Eyelids: for each eye a fine curved patch (24 x 12 vertices) that follows
  the face just in front of it. Open, it is folded flat along the upper lash
  line, so it has no area and cannot be seen. The "eyeBlink" blend shape
  unfolds it downward over the painted eye like a real upper lid: skin coloured
  from the face's own texture round that eye, a soft crease, darker toward the
  lid's edge, and a lash line along the edge. Its top and sides fade out so it
  blends into the face.
* Mouth: a dark mouth opening (shadowed inside, a hint of upper teeth and
  tongue) lying on the lip line. Closed, it is a flat line; "jawOpen" opens
  it as far as the jaw shape drops the lower lip, so talking shows a real
  opening instead of stretched lip skin.

Both are skinned to the Head bone and live in the same mesh as the body, so
the game's existing face player drives them through the same blend shape
names. The face config tunes them (all optional):

    "lids": true                       turn on eyelids (and stop bending the skin)
    "lid_cover": [1.35, 2.2]           lid width x eye_half_width, crease height x eye_half_height
    "mouth_overlay": true              turn on the mouth opening
    "mouth_band": [0.003, -0.006]      rest heights (from mouth y) of the band the jaw stretches
"""
import io

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

NU, NV = 24, 12  # lid grid: columns across the eye, rows crease -> lash edge
MU, MV = 20, 8   # mouth grid


class Surface:
    """Front-facing ray hits on the head (rays travel along -Z)."""

    def __init__(self, world, uv, tris, centre, radius):
        c = world[tris].mean(1)
        keep = np.linalg.norm(c - centre, axis=1) < radius
        self.t = tris[keep]
        self.p = world
        self.uv = uv

    def hit(self, x, y, zmax):
        """Returns (z, uv) of the front-most surface at (x, y) below zmax."""
        a, b, c = (self.p[self.t[:, k]] for k in range(3))
        v0, v1 = b[:, :2] - a[:, :2], c[:, :2] - a[:, :2]
        v2 = np.array([x, y]) - a[:, :2]
        den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]
        ok = np.abs(den) > 1e-12
        den = np.where(ok, den, 1.0)
        s = (v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / den
        t = (v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / den
        inside = ok & (s >= -1e-6) & (t >= -1e-6) & (s + t <= 1 + 1e-6)
        z = a[:, 2] + s * (b[:, 2] - a[:, 2]) + t * (c[:, 2] - a[:, 2])
        inside &= z < zmax
        if not inside.any():
            return None, None
        i = np.argmax(np.where(inside, z, -1e9))
        tri = self.t[i]
        bary = np.array([1 - s[i] - t[i], s[i], t[i]])
        self.last = (tri, bary)
        return float(z[i]), bary @ self.uv[tri]

    def sample(self, values):
        """`values` (per vertex) interpolated at the last hit."""
        tri, bary = self.last
        return bary @ values[tri]


def _grid_tris(nu, nv, base):
    out = []
    for v in range(nv - 1):
        for u in range(nu - 1):
            i = base + v * nu + u
            # Counter-clockwise seen from the front (+Z): u runs to +X, v runs down.
            out += [i, i + nu, i + 1, i + 1, i + nu, i + nu + 1]
    return out


def _normals(grid):
    """Per-vertex normals of a (nv, nu, 3) grid, pointing toward +Z."""
    du = np.gradient(grid, axis=1)
    dv = np.gradient(grid, axis=0)
    n = np.cross(du, -dv)
    n[n[..., 2] < 0] *= -1
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)


def _skin_colour(surf, tex, eye, f, zmax):
    """Median face colour round one eye: brow skin above and cheek below."""
    ex, ey, _ = eye
    hw, hh = f["eye_half_width"], f["eye_half_height"]
    cols = []
    for dx in np.linspace(-hw, hw, 7):
        for dy in (hh * 2.6, hh * 3.2, -hh * 2.4, -hh * 3.0):
            _, uv = surf.hit(ex + dx, ey + dy, zmax)
            if uv is None:
                continue
            w, h = tex.size
            px = tex.getpixel((int(np.clip(uv[0] * w, 0, w - 1)), int(np.clip(uv[1] * h, 0, h - 1))))
            cols.append(px[:3])
    if not cols:
        return np.array([170, 130, 110], float)
    # The brighter half: brow hairs and creases are left out.
    cols = np.array(cols, float)
    lum = cols @ [0.3, 0.59, 0.11]
    return np.median(cols[lum >= np.median(lum)], 0)


def _lid_texture(skin, seed):
    """64 x 128 lid: u across (left->right), v from crease (top) to lash edge (bottom)."""
    W, H = 128, 64
    rng = np.random.default_rng(seed)
    v = np.linspace(0, 1, H)[:, None]
    u = np.linspace(-1, 1, W)[None, :]
    # Lids are a touch darker and pinker than the brow skin, darker toward the
    # lash line, with a soft crease shadow near the top.
    tone = 1.0 - 0.08 * v ** 1.5 - 0.07 * np.exp(-((v - 0.2) / 0.07) ** 2)
    tint = np.array([1.0, 0.97, 0.97])
    rgb = skin[None, None, :] * tint * np.broadcast_to(tone, (H, W))[..., None]
    rgb *= 1 + 0.03 * rng.standard_normal((H, W, 1))
    # Lash line: the lid's edge, dark brown.
    lash = np.clip((v - 0.86) / 0.06, 0, 1)
    rgb = rgb * (1 - lash[..., None] * 0.85) + np.array([28, 20, 16]) * lash[..., None] * 0.85
    alpha = np.clip(v / 0.3, 0, 1) ** 1.2 * np.clip((1 - np.abs(u)) / 0.18, 0, 1)
    alpha = np.broadcast_to(alpha, (H, W))
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8), "RGBA")
    # A few lashes reaching past the edge.
    d = ImageDraw.Draw(img)
    for k in range(34):
        x = int(W * (0.12 + 0.76 * k / 33) + rng.integers(-1, 2))
        d.line([(x, H - 7), (x + int(rng.integers(-2, 3)), H - 1)], fill=(24, 18, 14, 235), width=1)
    return img


def _mouth_texture():
    """64 x 256 mouth opening: v from upper lip (top) to lower lip (bottom)."""
    W, H = 256, 64
    v = np.linspace(0, 1, H)[:, None]
    u = np.linspace(-1, 1, W)[None, :]
    inside = np.array([40, 17, 16], float)
    rgb = np.broadcast_to(inside, (H, W, 3)).copy()
    # Upper teeth: a band under the upper lip, fading toward the corners.
    teeth = np.clip(1 - np.abs(v - 0.2) / 0.13, 0, 1) * np.clip(1 - np.abs(u) / 0.7, 0, 1)
    rgb += (np.array([168, 156, 136]) - inside) * (teeth ** 0.7)[..., None] * 0.8
    # Tongue: a dull red mound low in the mouth.
    tongue = np.clip(1 - ((u / 0.55) ** 2 + ((v - 0.95) / 0.4) ** 2), 0, 1)
    rgb += (np.array([110, 44, 40]) - inside) * tongue[..., None] * 0.7
    # Shadowed toward the corners and just under the upper lip.
    shade = (1 - 0.45 * np.abs(u) ** 2) * (0.8 + 0.2 * np.clip(v / 0.12, 0, 1))
    rgb *= np.broadcast_to(shade, (H, W))[..., None]
    alpha = np.clip((1 - np.abs(u)) / 0.3, 0, 1) * np.clip(v / 0.2, 0, 1) * np.clip((1 - v) / 0.3, 0, 1)
    alpha = np.broadcast_to(alpha ** 0.8, (H, W))
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8), "RGBA")
    return img.filter(ImageFilter.GaussianBlur(0.8))


def _png(img):
    bio = io.BytesIO()
    img.save(bio, "PNG")
    return bio.getvalue()


def add(b, f, shapes_by_name, tex):
    """Adds the overlay primitive to Builder `b`. `shapes_by_name` = the order
    of the mesh's blend shapes; `tex` = the face's base colour image (PIL)."""
    import render_glb as R  # same folder as this file

    j = b.j
    head_slot = b.slot["Head"]
    W = R.world_mats(j, {})
    Jh = W[b.joints[head_slot]] @ b.ibm[head_slot]  # mesh -> world (rest) for head-skinned vertices
    inv = np.linalg.inv(Jh)

    tris = R.acc(j, bytes(b.bin), b.prim["indices"]).reshape(-1, 3).astype(np.int64)
    uv = R.acc(j, bytes(b.bin), b.prim["attributes"]["TEXCOORD_0"])
    eyes = [np.array(e, float) for e in f["eyes"]]
    centre = np.mean(eyes, 0)
    surf = Surface(b.world, uv, tris, centre, 0.16)
    zmax_eye = centre[2] + f.get("eye_depth", 0.03)

    pos_open, pos_closed, uvs, norms, idx = [], [], [], [], []
    report = {}

    def place(grid_xy, zmax, lift):
        """Surface z under each (x, y), plus `lift` (metres, toward the viewer)."""
        out = np.zeros(grid_xy.shape[:-1] + (3,))
        last = None
        for iv in range(grid_xy.shape[0]):
            for iu in range(grid_xy.shape[1]):
                x, y = grid_xy[iv, iu]
                z, _ = surf.hit(x, y, zmax)
                if z is None:
                    z = last if last is not None else zmax - 0.02
                last = z
                out[iv, iu] = (x, y, z + (lift[iv, iu] if np.ndim(lift) else lift))
        return out

    if f.get("lids"):
        cw, ch = f.get("lid_cover", [1.35, 2.2])
        for k, e in enumerate(eyes):
            ex, ey, _ = e
            hw, hh = f["eye_half_width"] * cw, f["eye_half_height"]
            u = np.linspace(-1, 1, NU)
            v = np.linspace(0, 1, NV)
            ux = ex + u * hw
            # Upper lash line (open edge), lower lash line (closed edge), crease.
            y_up = ey + hh * (1 - 0.85 * u ** 2)
            y_low = ey - hh * 0.9 * (1 - 0.8 * u ** 2)
            y_crease = ey + hh * ch * (1 - 0.45 * u ** 2)
            # Closed: rows run from the crease down to the lower lash line.
            cy = y_crease[None, :] + (y_low - y_crease)[None, :] * v[:, None]
            closed_xy = np.dstack([np.broadcast_to(ux, cy.shape), cy])
            # A real lid bulges over the eyeball.
            bulge = 0.0012 + 0.0022 * (1 - u[None, :] ** 2) * np.sin(np.pi * np.clip((v[:, None] - 0.25) / 0.75, 0, 1))
            closed = place(closed_xy, zmax_eye, bulge)
            # Open: every row folded onto the upper lash line.
            open_xy = np.dstack([ux[None, :].repeat(NV, 0), np.broadcast_to(y_up, (NV, NU))])
            opened = place(open_xy, zmax_eye, 0.0012)
            base = sum(len(p) for p in pos_open)
            pos_open.append(opened.reshape(-1, 3))
            pos_closed.append(closed.reshape(-1, 3))
            norms.append(_normals(closed).reshape(-1, 3))
            tu = np.linspace(0.005, 0.245, NU) + 0.25 * k
            tv = np.linspace(0.01, 0.99, NV)
            uvs.append(np.dstack(np.meshgrid(tu, tv)).reshape(-1, 2))
            idx += _grid_tris(NU, NV, base)
            report["lid_%d" % k] = [round(float(np.ptp(closed[:, :, 1])), 4), round(float(closed[..., 2].mean()), 4)]

    jaw_drop = None
    if f.get("mouth_overlay"):
        # The jaw shape bends the lips apart without any gap, stretching the
        # lip skin between the still upper lip (above mouth_y + 4 mm) and the
        # chin. The opening lies on that stretched band: from just under the
        # upper lip to where the lower lip's edge is carried by the jaw.
        cx, my, mz = f["mouth"]
        jaw = b.face_world["jawOpen"]
        hw = f["mouth_half_width"] * 1.1
        top_dy, bot_dy = f.get("mouth_band", [0.003, -0.006])
        u = np.linspace(-1, 1, MU)
        v = np.linspace(0, 1, MV)
        ux = cx + u * hw
        zmax_m = mz + 0.04
        shut = np.zeros((MV, MU, 3))
        opened_m = np.zeros((MV, MU, 3))
        drops = []
        for iu, x in enumerate(ux):
            curve = 1 - u[iu] ** 2
            # Rest points down the band; their jaw-moved places are the opening.
            ys = my + top_dy * (0.4 + 0.6 * curve) + (bot_dy - top_dy) * curve * v
            for iv, y in enumerate(ys):
                z, _ = surf.hit(x, y, zmax_m)
                if z is None:
                    z, d = shut[iv - 1, iu, 2] if iv else mz, np.zeros(3)
                else:
                    d = surf.sample(jaw)
                opened_m[iv, iu] = (x, y + d[1], z + d[2] + 0.0012)
            z, _ = surf.hit(x, my + top_dy * 0.5 * (0.4 + 0.6 * curve), zmax_m)
            mid = np.array([x, my + top_dy * 0.5 * (0.4 + 0.6 * curve), (z if z is not None else mz) + 0.0008])
            shut[:, iu] = mid
            drops.append(opened_m[0, iu, 1] - opened_m[-1, iu, 1])
        base = sum(len(p) for p in pos_open)
        pos_open.append(shut.reshape(-1, 3))           # weight 0: a line, mouth shut
        pos_closed.append(opened_m.reshape(-1, 3))     # weight 1: the open mouth
        norms.append(_normals(opened_m).reshape(-1, 3))
        tu = np.linspace(0.505, 0.995, MU)
        tv = np.linspace(0.01, 0.99, MV)
        uvs.append(np.dstack(np.meshgrid(tu, tv)).reshape(-1, 2))
        idx += _grid_tris(MU, MV, base)
        jaw_drop = (base, MU * MV)
        report["mouth_open_mm"] = round(float(max(drops)) * 1000, 1)

    if not pos_open:
        return {}
    P0 = np.concatenate(pos_open)
    P1 = np.concatenate(pos_closed)
    N = np.concatenate(norms)
    UV = np.concatenate(uvs).astype(np.float32)
    n_lid = sum(len(p) for p in pos_open[: len(eyes) if f.get("lids") else 0])

    def to_mesh(p):
        return (np.c_[p, np.ones(len(p))] @ inv.T)[:, :3]

    M0 = to_mesh(P0).astype(np.float32)
    D = ((P1 - P0) @ inv[:3, :3].T).astype(np.float32)
    Nm = N @ inv[:3, :3].T
    Nm = (Nm / np.linalg.norm(Nm, axis=1, keepdims=True)).astype(np.float32)

    blink = np.zeros_like(D)
    blink[:n_lid] = D[:n_lid]
    jaw = np.zeros_like(D)
    jaw[n_lid:] = D[n_lid:]

    # Atlas texture: lids (left half: left eye, right eye), mouth (right half).
    atlas = Image.new("RGBA", (512, 64), (0, 0, 0, 0))
    if f.get("lids"):
        for k, e in enumerate(eyes):
            skin = _skin_colour(surf, tex, e, f, zmax_eye)
            atlas.paste(_lid_texture(skin, k), (128 * k, 0))
            report["lid_%d" % k].append([int(c) for c in skin])
    if f.get("mouth_overlay"):
        atlas.paste(_mouth_texture(), (256, 0))
    atlas = atlas.resize((1024, 128), Image.LANCZOS)

    n = len(M0)
    attrs = {
        "POSITION": b._add(M0, 5126, "VEC3", 34962, minmax=True),
        "NORMAL": b._add(Nm, 5126, "VEC3", 34962),
        "TEXCOORD_0": b._add(UV, 5126, "VEC2", 34962),
        "JOINTS_0": b._add(np.tile(np.array([head_slot, 0, 0, 0], np.uint16), (n, 1)), 5123, "VEC4", 34962),
        "WEIGHTS_0": b._add(np.tile(np.array([1, 0, 0, 0], np.float32), (n, 1)), 5126, "VEC4", 34962),
    }
    indices = b._add(np.array(idx, np.uint32), 5125, "SCALAR", 34963)
    zero = None
    targets = []
    for name in shapes_by_name:
        if name == "eyeBlink" and f.get("lids"):
            targets.append({"POSITION": b._add(blink, 5126, "VEC3", 34962, minmax=True)})
        elif name == "jawOpen" and f.get("mouth_overlay"):
            targets.append({"POSITION": b._add(jaw, 5126, "VEC3", 34962, minmax=True)})
        else:
            if zero is None:
                zero = b._add(np.zeros((n, 3), np.float32), 5126, "VEC3", 34962, minmax=True)
            targets.append({"POSITION": zero})

    # Image, texture and a blended, unlit-free material.
    data = _png(atlas)
    while len(b.bin) % 4:
        b.bin.append(0)
    b.j["bufferViews"].append({"buffer": 0, "byteOffset": len(b.bin), "byteLength": len(data)})
    b.bin += data
    j.setdefault("images", []).append({"name": "face_overlays", "mimeType": "image/png", "bufferView": len(j["bufferViews"]) - 1})
    sampler = j.setdefault("samplers", [])
    sampler.append({"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071})
    j.setdefault("textures", []).append({"source": len(j["images"]) - 1, "sampler": len(sampler) - 1})
    j.setdefault("materials", []).append({
        "name": "face_overlays",
        "pbrMetallicRoughness": {"baseColorTexture": {"index": len(j["textures"]) - 1},
                                 "metallicFactor": 0.0, "roughnessFactor": 0.75},
        "alphaMode": "BLEND",
    })
    mesh = j["meshes"][j["nodes"][b.mesh_node]["mesh"]]
    mesh["primitives"].append({"attributes": attrs, "indices": indices, "material": len(j["materials"]) - 1,
                               "targets": targets, "mode": 4})
    if jaw_drop:
        report["mouth_verts"] = jaw_drop[1]
    return report

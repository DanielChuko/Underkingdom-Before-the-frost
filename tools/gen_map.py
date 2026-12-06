#!/usr/bin/env python3
"""Draws Casimir's travel map for the opening cutscene.

Writes two textures to assets/textures/cutscene/:
  map_albedo.png  the parchment map: hills, mountains, forests, a river with
                  a bridge, the road from Hollowmere to the walled town with
                  the kingdom's shield, a compass rose, folds and stains.
  map_route.png   the route Casimir took, as dashes whose grey value is how
                  far along the route they are (0 = no route, 1..255 = start
                  to end). The map shader inks the dashes in as the cutscene
                  plays, so the route draws itself up to the gate.
Also prints the destination's UV for the shader's marker.

  python3 tools/gen_map.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures", "cutscene")
SHIELD = os.path.join(ROOT, "assets", "textures", "heraldry", "shield_sun_bend_albedo.png")
W, H = 2048, 1448
INK = (62, 42, 26)
rng = random.Random(11)


def noise(w, h, scale, octaves=5, seed=0):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(scale * 2 ** o))
        g = r.random((s * h // w + 2, s + 2)).astype(np.float32)
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += np.asarray(img, np.float32) / 255.0 * amp
        total += amp
        amp *= 0.5
    return out / total


def parchment():
    n = noise(W, H, 4, 6, 1)
    fine = noise(W, H, 60, 2, 2)
    base = np.array([222, 199, 152], np.float32)
    dark = np.array([170, 135, 88], np.float32)
    t = np.clip((n - 0.35) * 1.6, 0, 1)[..., None] * 0.55 + fine[..., None] * 0.12
    img = base * (1 - t) + dark * t
    # Darkened, worn edges.
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ex = np.minimum(xx, W - 1 - xx) / W
    ey = np.minimum(yy, H - 1 - yy) / H
    e = np.minimum(ex * 1.4, ey * 1.4 * W / H)
    edge = np.clip(1.0 - e * 9.0, 0, 1) ** 2 * (0.6 + 0.4 * noise(W, H, 12, 3, 3))
    img = img * (1 - edge[..., None] * 0.55)
    # A few stains.
    for i in range(5):
        cx, cy, r = rng.uniform(0.1, 0.9) * W, rng.uniform(0.1, 0.9) * H, rng.uniform(60, 180)
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
        ring = np.exp(-((d - 1.0) ** 2) * 60) * 0.06 + np.clip(1 - d, 0, 1) * 0.04
        img = img * (1 - ring[..., None])
    # Fold creases: one down the middle, one across.
    for axis, pos in (("x", W * 0.5), ("y", H * 0.5)):
        d = (xx - pos) if axis == "x" else (yy - pos)
        crease = np.exp(-(d / 5.0) ** 2) * 0.18 - np.exp(-((d - 9) / 10.0) ** 2) * 0.06
        img = img * (1 - crease[..., None])
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


def smooth_path(pts, steps=24):
    out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(i + 2, len(pts) - 1)]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(2)))
    out.append(pts[-1])
    return out


def wobble(d, pts, width, fill=INK):
    d.line(pts, fill=fill, width=width, joint="curve")


def mountain(d, x, y, s):
    peak = (x + rng.uniform(-0.1, 0.1) * s, y - s)
    left, right = (x - s * 0.75, y), (x + s * 0.7, y)
    d.line([left, peak, right], fill=INK, width=3, joint="curve")
    # Hatching on the shaded (right) side.
    for i in range(1, 6):
        t = i / 6
        a = (peak[0] + (right[0] - peak[0]) * t, peak[1] + (right[1] - peak[1]) * t)
        d.line([a, (a[0] - s * 0.12, a[1] + s * 0.18)], fill=INK, width=2)
    # Snow line.
    d.line([(peak[0] - s * 0.2, peak[1] + s * 0.28), (peak[0], peak[1] + s * 0.18), (peak[0] + s * 0.2, peak[1] + s * 0.3)], fill=INK, width=2)


def tree(d, x, y, s):
    d.ellipse([x - s * 0.5, y - s * 1.1, x + s * 0.5, y - s * 0.2], outline=INK, width=2)
    d.line([(x, y - s * 0.2), (x, y + s * 0.2)], fill=INK, width=2)


def hill(d, x, y, s):
    d.arc([x - s, y - s * 0.6, x + s, y + s * 0.6], 200, 340, fill=INK, width=2)


def town(d, x, y, s, walled):
    if walled:
        d.rectangle([x - s, y - s * 0.55, x + s, y + s * 0.45], outline=INK, width=4)
        for cx in (x - s, x + s):
            d.rectangle([cx - s * 0.18, y - s * 0.85, cx + s * 0.18, y + s * 0.45], outline=INK, width=3)
            d.polygon([(cx - s * 0.22, y - s * 0.85), (cx, y - s * 1.2), (cx + s * 0.22, y - s * 0.85)], outline=INK, width=3)
        d.rectangle([x - s * 0.28, y - s * 1.05, x + s * 0.28, y - s * 0.55], outline=INK, width=3)
        d.polygon([(x - s * 0.34, y - s * 1.05), (x, y - s * 1.45), (x + s * 0.34, y - s * 1.05)], outline=INK, width=3)
        d.arc([x - s * 0.18, y + s * 0.1, x + s * 0.18, y + s * 0.6], 180, 360, fill=INK, width=3)
    else:
        for i, (dx, dy) in enumerate([(-0.5, 0.1), (0.1, -0.15), (0.55, 0.15), (-0.05, 0.35)]):
            hx, hy, hs = x + dx * s, y + dy * s, s * 0.32
            d.rectangle([hx - hs, hy - hs * 0.6, hx + hs, hy + hs * 0.6], outline=INK, width=3)
            d.polygon([(hx - hs * 1.15, hy - hs * 0.6), (hx, hy - hs * 1.5), (hx + hs * 1.15, hy - hs * 0.6)], outline=INK, width=3)


def compass(d, x, y, s, font):
    d.ellipse([x - s, y - s, x + s, y + s], outline=INK, width=3)
    d.ellipse([x - s * 0.82, y - s * 0.82, x + s * 0.82, y + s * 0.82], outline=INK, width=1)
    for a in range(0, 360, 45):
        r = s * (1.25 if a % 90 == 0 else 0.8)
        ang = math.radians(a - 90)
        tip = (x + math.cos(ang) * r, y + math.sin(ang) * r)
        side1 = (x + math.cos(ang + 1.3) * s * 0.16, y + math.sin(ang + 1.3) * s * 0.16)
        side2 = (x + math.cos(ang - 1.3) * s * 0.16, y + math.sin(ang - 1.3) * s * 0.16)
        d.polygon([tip, side1, (x, y)], fill=INK)
        d.polygon([tip, side2, (x, y)], outline=INK, width=2)
    d.text((x, y - s * 1.55), "N", fill=INK, font=font, anchor="mm")


def main():
    os.makedirs(OUT, exist_ok=True)
    img = parchment()
    d = ImageDraw.Draw(img)
    serif = "/usr/share/fonts/truetype/liberation/LiberationSerif-Italic.ttf"
    font = ImageFont.truetype(serif, 64)
    small = ImageFont.truetype(serif, 44)

    # Double border.
    m = 70
    d.rectangle([m, m, W - m, H - m], outline=INK, width=5)
    d.rectangle([m + 16, m + 16, W - m - 16, H - m - 16], outline=INK, width=2)

    start = (360, 1130)
    goal = (1610, 400)

    # The river from the north-west to the south-east, crossed by the road.
    river = smooth_path([(160, 230), (420, 330), (640, 300), (860, 520), (1010, 640), (1180, 820), (1500, 930), (1950, 990)])
    d.line(river, fill=(70, 72, 78), width=9, joint="curve")
    d.line([(x + 3, y + 6) for x, y in river], fill=INK, width=2, joint="curve")
    # A lake.
    d.ellipse([1300, 1080, 1560, 1220], outline=INK, width=3)
    for i in range(5):
        y = 1110 + i * 22
        d.line([(1340 + i * 6, y), (1420 + i * 6, y)], fill=INK, width=1)

    # Mountains along the middle and north, hills and forests.
    for x, y, s in [(560, 620, 120), (690, 560, 150), (820, 620, 110), (480, 520, 90), (930, 380, 100), (1060, 330, 130), (1200, 300, 95), (300, 470, 80)]:
        mountain(d, x, y, s)
    for i in range(40):
        x, y = rng.uniform(1050, 1450), rng.uniform(520, 760)
        tree(d, x, y, rng.uniform(26, 36))
    for i in range(28):
        x, y = rng.uniform(560, 900), rng.uniform(1000, 1250)
        tree(d, x, y, rng.uniform(24, 34))
    for i in range(16):
        x, y = rng.uniform(1700, 1900), rng.uniform(560, 900)
        tree(d, x, y, rng.uniform(24, 32))
    for x, y in [(1500, 900), (1580, 960), (1000, 1080), (1150, 1000), (260, 900), (1760, 1100), (1350, 450)]:
        hill(d, x, y, rng.uniform(50, 80))

    # The road, faint, and the towns at either end.
    road = smooth_path([start, (520, 1070), (700, 940), (900, 880), (1020, 770), (1180, 640), (1300, 560), (1450, 470), goal])
    for i in range(0, len(road) - 1, 2):
        d.line([road[i], road[i + 1]], fill=(110, 84, 56), width=4)
    town(d, start[0], start[1] + 40, 70, False)
    d.text((start[0], start[1] + 150), "Hollowmere", fill=INK, font=font, anchor="mm")
    town(d, goal[0], goal[1], 95, True)
    # The kingdom's shield beside the walled town.
    if os.path.exists(SHIELD):
        sh = Image.open(SHIELD).convert("RGBA")
        sh.thumbnail((130, 160))
        # Age it into the parchment.
        alpha = sh.getchannel("A")
        sh = Image.blend(sh, Image.new("RGBA", sh.size, (200, 170, 120, 255)), 0.25)
        sh.putalpha(alpha)
        img.paste(sh, (int(goal[0] + 150), int(goal[1] - 150)), sh)
    compass(d, 1800, 1220, 70, small)

    # The route: dashes along the road, each with its distance along it.
    lengths = [0.0]
    for a, b in zip(road, road[1:]):
        lengths.append(lengths[-1] + math.dist(a, b))
    total = lengths[-1]
    route = Image.new("L", (W, H), 0)
    rd = ImageDraw.Draw(route)
    dash, gap = 26.0, 16.0
    s = 0.0
    # Walk the polyline in small steps, stamping dots inside dashes.
    step = 3.0
    seg = 0
    while s < total - 1:
        while seg < len(road) - 2 and lengths[seg + 1] < s:
            seg += 1
        a, b = road[seg], road[seg + 1]
        l = max(lengths[seg + 1] - lengths[seg], 1e-6)
        t = (s - lengths[seg]) / l
        p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        if (s % (dash + gap)) < dash:
            v = 1 + int(round(s / total * 254))
            r = 7
            rd.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=v)
        s += step
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    img.save(os.path.join(OUT, "map_albedo.png"))
    route.save(os.path.join(OUT, "map_route.png"))
    print("start uv", start[0] / W, start[1] / H)
    print("goal uv", goal[0] / W, goal[1] / H)


if __name__ == "__main__":
    main()

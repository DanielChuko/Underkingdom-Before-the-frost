#!/usr/bin/env python3
"""Paints the framed picture in Casimir's room: the kingdom's sigil as a
landscape, the sun rising over the snowy peak, in an old oil-on-canvas look.

    python3 tools/gen_painting.py [--seed 7] [--out assets/textures/painting_sun_peak]

Writes <out>_albedo.png (1024x768) and <out>_normal.png (canvas weave and
brush ridges). Everything is generated here: no source images.
"""
import argparse
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1024, 768


def smooth_noise(rng, w, h, cell, octaves=4):
    """Value noise in [0, 1], summed over octaves."""
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        c = max(2, int(cell / (2 ** o)))
        gw, gh = w // c + 2, h // c + 2
        g = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8))
        g = np.asarray(g.resize((gw * c, gh * c), Image.BICUBIC), np.float32)[:h, :w] / 255.0
        out += g * amp
        total += amp
        amp *= 0.5
    return out / total


def ridge(rng, x0, x1, y0, y1, rough, n=10):
    """Midpoint-displacement profile from (x0, y0) to (x1, y1): returns y for every x."""
    pts = [(x0, y0), (x1, y1)]
    disp = rough
    for _ in range(n):
        new = [pts[0]]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            mx = (ax + bx) / 2
            my = (ay + by) / 2 + rng.normal() * disp
            new += [(mx, my), (bx, by)]
        pts = new
        disp *= 0.55
    xs = np.array([p[0] for p in pts])
    ys = np.array([p[1] for p in pts])
    return xs, ys


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None] if np.ndim(t) else np.clip(t, 0, 1)
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


def paint(seed):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    peak = (W * 0.52, H * 0.30)
    sun = (peak[0], peak[1] - 120.0)
    sun_r = 54.0

    # Sky: deep evening blue at the top to warm amber at the horizon, with a
    # golden glow round the sun.
    t = yy / (H * 0.72)
    sky = mix((52, 74, 118), (150, 146, 160), np.clip(t * 1.3, 0, 1))
    sky = mix(sky, (238, 172, 96), np.clip((t - 0.5) * 2.0, 0, 1))
    d = np.hypot(xx - sun[0], (yy - sun[1]) * 1.15)
    glow = np.exp(-d / 230.0)
    sky = mix(sky, (250, 196, 110), glow * 0.85)
    sky = mix(sky, (255, 236, 180), np.exp(-d / 85.0) * 0.8)

    # Streaky clouds lit from below.
    cl = smooth_noise(rng, W, H, 140)
    streak = np.asarray(Image.fromarray((cl * 255).astype(np.uint8)).resize((W // 6, H)).resize((W, H), Image.BICUBIC), np.float32) / 255
    band = np.exp(-((yy - H * 0.18) / 60) ** 2) + 0.7 * np.exp(-((yy - H * 0.34) / 35) ** 2)
    cloud = np.clip((streak - 0.5) * 3.0, 0, 1) * band
    cloud_col = mix((96, 84, 104), (240, 170, 110), glow * 1.6 + (yy / H) * 0.6)
    img = mix(sky, cloud_col, cloud * 0.75)

    # The sun: a gold disc with wavy flame rays, as on the kingdom's arms,
    # softened so it reads as light rather than a badge.
    ang = np.arctan2(yy - sun[1], xx - sun[0])
    dist = np.hypot(xx - sun[0], yy - sun[1])
    rays = 12
    # Wavy flame rays, alternately long and short, curling a little as they go.
    curl = ang + 0.10 * np.sin(dist / 11.0)
    ray_shape = np.clip(np.cos(curl * rays) * 2.2 - 1.1, 0, 1)
    long_ray = 0.5 + 0.5 * np.cos(curl * rays / 2) ** 2
    ray_len = sun_r * (1.45 + 0.6 * long_ray)
    ray_mask = ray_shape * np.clip((ray_len - dist) / 18, 0, 1) * np.clip((dist - sun_r + 4) / 6, 0, 1)
    img = mix(img, (248, 196, 92), ray_mask * 0.85)
    disc = np.clip((sun_r - dist) / 3.0, 0, 1)
    sun_col = mix((255, 226, 140), (236, 150, 52), np.clip(dist / sun_r, 0, 1) ** 2)
    img = mix(img, sun_col, disc)

    # Far range: hazy blue-violet ridges either side of the peak.
    for k, (base, col, rough) in enumerate([(H * 0.50, (122, 112, 136), 40), (H * 0.56, (96, 92, 118), 30)]):
        xs, ys = ridge(rng, -20, W + 20, base + rng.normal() * 10, base + rng.normal() * 10, rough)
        prof = np.interp(np.arange(W), xs, ys)
        m = (yy >= prof[None, :]).astype(np.float32)
        haze = np.clip((yy - prof[None, :]) / 220, 0, 1)
        img = mix(img, mix(col, (200, 150, 120), 0.25 - haze * 0.2), m)

    # The great peak: steep near the summit, easing into long shoulders, with
    # a lesser summit on the right.
    xs_ = np.arange(W, dtype=np.float32)
    dx = np.abs(xs_ - peak[0]) / (W * 0.5)
    base_prof = peak[1] + (H * 0.40) * dx ** 0.72
    shoulder = 38 * np.exp(-((xs_ - (peak[0] + W * 0.24)) / 60) ** 2)
    xs_n, ys_n = ridge(rng, 0, W, 0, 0, 60, 10)
    jag = np.interp(xs_, xs_n, ys_n) * np.clip(dx * 3, 0.15, 1)
    prof = base_prof - shoulder + jag
    mtn = (yy >= prof[None, :]).astype(np.float32)
    mtn = np.asarray(Image.fromarray((mtn * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255

    # Rock relief: ridged noise stretched down the slopes, shaded as if lit
    # from the sun above and to the left, so gullies and arêtes show.
    def stretched(cell_x, rows, angle):
        # Noise drawn long and thin, then turned to run down the slope.
        big = int(max(W, H) * 1.5)
        n = smooth_noise(rng, big, max(4, rows), cell_x, 4)
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((big, big), Image.BICUBIC).rotate(angle, Image.BICUBIC)
        o = (big - W) // 2, (big - H) // 2
        return np.asarray(im.crop((o[0], o[1], o[0] + W, o[1] + H)), np.float32) / 255
    left_side = (xx < peak[0]).astype(np.float32)
    def slope_noise(cell_x, rows):
        a = stretched(cell_x, rows, -22)
        b = stretched(cell_x, rows, 22)
        return a * left_side + b * (1 - left_side)
    relief = 1 - np.abs(slope_noise(22, 40) - 0.5) * 2
    relief = relief * 0.7 + slope_noise(8, 90) * 0.3
    gx_r = np.gradient(np.asarray(Image.fromarray((relief * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), np.float32), axis=1) / 255
    n1 = smooth_noise(rng, W, H, 60)
    split = peak[0] + (yy - peak[1]) * 0.12 + (n1 - 0.5) * 60 * np.clip((yy - peak[1]) / 200, 0, 1)
    side = np.clip((split - xx) / 10 + 0.5, 0, 1)
    shade = np.clip(side * 0.65 + 0.2 - gx_r * 9.0 + (relief - 0.5) * 0.35, 0, 1)
    rock_lit, rock_dark = (138, 112, 100), (46, 46, 62)
    snow_lit, snow_dark = (252, 242, 226), (128, 140, 180)
    depth = (yy - prof[None, :]) / (H * 0.40)
    # Snow lies thick on the upper slopes and in the gullies, thins to streaks
    # and lets the rock ribs show through lower down.
    snow = np.clip((0.62 - depth * 1.7 + (relief - 0.45) * 0.9 + (n1 - 0.5) * 0.3) * 5, 0, 1)
    rock = mix(rock_dark, rock_lit, shade)
    snow_c = mix(snow_dark, snow_lit, shade ** 0.8)
    snow_c = mix(snow_c, (255, 212, 160), shade * glow * 1.1)
    face = mix(rock, snow_c, snow)
    face = mix(face, (160, 126, 124), np.clip(depth - 0.45, 0, 1) * 0.9)
    img = mix(img, face, mtn)

    # Valley mist.
    mist_y = H * 0.70
    mist = np.exp(-((yy - mist_y) / 26) ** 2) * (0.6 + 0.4 * smooth_noise(rng, W, H, 90))
    img = mix(img, (214, 170, 140), mist * 0.75)

    # Foreground: dark foothills and pines in shadow.
    xs, ys = ridge(rng, -20, W + 20, H * 0.78, H * 0.74, 30, 8)
    hill = np.interp(np.arange(W), xs, ys)
    fg = (yy >= hill[None, :]).astype(np.float32)
    fg_col = mix((86, 82, 52), (34, 36, 30), np.clip((yy - H * 0.76) / (H * 0.22), 0, 1))
    fg_col = mix(fg_col, (150, 110, 60), np.exp(-((yy - hill[None, :]) / 14) ** 2) * 0.5)
    img = mix(img, fg_col, fg)
    pil = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(pil)
    trees = []
    for _ in range(60):
        x = rng.uniform(-10, W + 10)
        # Two groves at the sides; the middle stays open toward the peak.
        if abs(x - W / 2) < W * 0.2 and rng.random() < 0.8:
            continue
        base = np.interp(x, np.arange(W), hill) + rng.uniform(4, 60)
        trees.append((base, x))
    for base, x in sorted(trees):
        hgt = rng.uniform(40, 110) * (0.5 + 0.8 * (base - H * 0.7) / (H * 0.3))
        wid = hgt * 0.28
        col = tuple(int(c) for c in (rng.uniform(22, 36), rng.uniform(30, 42), rng.uniform(26, 34)))
        tiers = 4
        for i in range(tiers):
            ty = base - hgt * i / tiers
            tw = wid * (1 - i / tiers * 0.75)
            dr.polygon([(x - tw, ty), (x + tw, ty), (x, ty - hgt / tiers * 1.7)], fill=col)
        dr.line([(x, base), (x, base + 6)], fill=(30, 24, 20), width=2)
    img = np.asarray(pil, np.float32)
    return img, rng


def brushwork(img, rng, strokes=60000):
    """Re-paints the picture in short strokes that follow the forms, so it reads
    as oil on canvas instead of smooth gradients."""
    src = img
    lum = src.mean(axis=2)
    gy, gx = np.gradient(np.asarray(Image.fromarray(lum.astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), np.float32))
    canvas = Image.fromarray(src.astype(np.uint8))
    height = Image.new("L", (W, H), 0)
    dc = ImageDraw.Draw(canvas)
    dh = ImageDraw.Draw(height)
    for _ in range(strokes):
        x = rng.uniform(0, W)
        y = rng.uniform(0, H)
        xi, yi = min(W - 1, int(x)), min(H - 1, int(y))
        g = math.hypot(gx[yi, xi], gy[yi, xi])
        # Strokes run along edges (perpendicular to the gradient); in flat
        # areas (sky) they lie mostly horizontal.
        if g > 2.0:
            a = math.atan2(gy[yi, xi], gx[yi, xi]) + math.pi / 2
        else:
            a = rng.normal(0, 0.25)
        length = rng.uniform(5, 14) if g > 2.0 else rng.uniform(10, 22)
        width = max(1, int(rng.uniform(2, 4)))
        dx, dy = math.cos(a) * length / 2, math.sin(a) * length / 2
        c = src[yi, xi] + rng.normal(0, 4, 3)
        col = tuple(int(v) for v in np.clip(c, 0, 255))
        dc.line([(x - dx, y - dy), (x + dx, y + dy)], fill=col, width=width)
        dh.line([(x - dx, y - dy), (x + dx, y + dy)], fill=int(rng.uniform(90, 255)), width=width)
    out = np.asarray(canvas, np.float32)
    # Keep the sun's edge and the summit crisp: blend back a little of the source.
    out = out * 0.8 + src * 0.2
    return out, np.asarray(height.filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255


def finish(img, stroke_h, rng):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # Canvas weave.
    weave = (np.sin(xx * 1.9) * np.sin(yy * 1.9) * 0.5 + 0.5)
    img = img * (0.94 + 0.06 * weave[..., None])
    # Old varnish: warm and slightly darker at the edges.
    img = img * np.array([1.0, 0.95, 0.84], np.float32)
    v = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2))
    img = img * (1 - np.clip(v - 0.6, 0, 1)[..., None] * 0.45)
    albedo = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))

    hgt = stroke_h * 0.7 + weave * 0.3
    gy, gx = np.gradient(hgt)
    s = 3.0
    n = np.dstack([-gx * s, -gy * s, np.ones_like(hgt)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    normal = Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8))
    return albedo, normal


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--out", default="assets/textures/painting_sun_peak")
    a = ap.parse_args()
    img, rng = paint(a.seed)
    img, h = brushwork(img, rng)
    albedo, normal = finish(img, h, rng)
    albedo.save(a.out + "_albedo.png", optimize=True)
    normal.save(a.out + "_normal.png", optimize=True)
    print("wrote", a.out + "_albedo.png", a.out + "_normal.png")


if __name__ == "__main__":
    main()

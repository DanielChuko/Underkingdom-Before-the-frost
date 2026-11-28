#!/usr/bin/env python3
"""Turn a flat texture photo/render (e.g. a Meshy text-to-image result) into a
seamless PBR set for surfaces.gd: <name>_albedo.png, <name>_normal.png,
<name>_rough.png in assets/textures/.

    python3 tools/make_tileable.py SOURCE.png NAME [--size 1024] [--normal 6.0]
        [--rough-base 0.85] [--rough-range 0.25] [--seam 0.18]

Steps:
1. Even out the lighting: divide by a heavily blurred copy so no tile is
   brighter on one side (that shows as a checkerboard when repeated).
2. Make it wrap: blend the image with a copy shifted by half its size. The
   shifted copy is used near the edges (where it wraps seamlessly) and the
   original in the middle; the blend mask is broken up with noise so the seam
   zone doesn't read as a straight cross.
3. Height = blurred luminance (dark mortar joints are low), normal map from
   its slope (OpenGL / Godot convention, same as gen_textures.py), roughness
   higher in the joints and lower on worn faces.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "textures"


def wrap_blur_f(a, radius):
    """Gaussian blur with wrap-around edges (done in the frequency domain)."""
    h, w = a.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    kernel = np.exp(-2.0 * (np.pi * radius) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * kernel))


blur_f = wrap_blur_f


def seam_mask(size, seam, rng):
    # 1 in the middle, 0 at the edges; ramps of width `seam` (fraction).
    t = np.linspace(0.0, 1.0, size, endpoint=False) + 0.5 / size
    d = np.minimum(t, 1.0 - t)  # distance to nearest edge, 0..0.5
    noise = wrap_blur_f(rng.standard_normal((size, size)), size * 0.02)
    noise /= np.abs(noise).max() + 1e-6
    dx = d[None, :] + noise * seam * 0.35
    dy = d[:, None] + np.roll(noise, size // 3, axis=0) * seam * 0.35
    edge = np.minimum(dx, dy)
    m = np.clip((edge - seam * 0.15) / seam, 0.0, 1.0)
    return m * m * (3.0 - 2.0 * m)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("source")
    ap.add_argument("name")
    ap.add_argument("--size", type=int, default=1024)
    ap.add_argument("--normal", type=float, default=6.0)
    ap.add_argument("--rough-base", type=float, default=0.86)
    ap.add_argument("--rough-range", type=float, default=0.22)
    ap.add_argument("--seam", type=float, default=0.18)
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()

    n = args.size
    src = Image.open(args.source).convert("RGB")
    s = min(src.size)
    src = src.crop(((src.width - s) // 2, (src.height - s) // 2, (src.width + s) // 2, (src.height + s) // 2))
    rgb = np.asarray(src.resize((n, n), Image.LANCZOS), dtype=float) / 255.0

    # 1. even lighting
    lum = rgb.mean(axis=2)
    low = blur_f(lum, n * 0.12)
    rgb = rgb * (lum.mean() / np.maximum(low, 1e-3))[..., None]

    # 2. wrap
    rng = np.random.default_rng(args.seed)
    shifted = np.roll(np.roll(rgb, n // 2, axis=0), n // 2, axis=1)
    m = seam_mask(n, args.seam, rng)[..., None]
    rgb = np.clip(rgb * m + shifted * (1.0 - m), 0.0, 1.0)

    # 3. height, normal, roughness
    lum = rgb.mean(axis=2)
    height = wrap_blur_f(lum, 1.2)
    height = (height - height.min()) / (np.ptp(height) + 1e-6)
    k = args.normal
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * k
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * k
    nrm = np.stack([-dx, dy, np.ones_like(height)], axis=-1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    nrm = nrm * 0.5 + 0.5
    rough = args.rough_base + args.rough_range * (0.5 - height)

    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((rgb * 255).astype(np.uint8), "RGB").save(OUT / f"{args.name}_albedo.png", optimize=True)
    Image.fromarray((nrm * 255).astype(np.uint8), "RGB").save(OUT / f"{args.name}_normal.png", optimize=True)
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8), "L").save(OUT / f"{args.name}_rough.png", optimize=True)
    print("wrote", args.name)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Seamless oak grain for joinery (desk, chair, bookcase, frames): long grain
along the texture's U axis with no plank joints, so a board reads as one piece
of timber. Writes assets/textures/oak_{albedo,normal,rough}.png (512x512).

    python3 tools/gen_oak.py [--seed 3]

Tileable because every noise term is a sum of waves with whole-number
frequencies over the tile.
"""
import argparse

import numpy as np
from PIL import Image

N = 512


def periodic_noise(rng, fx_max, fy_max, terms=60):
    u, v = np.meshgrid(np.arange(N) / N, np.arange(N) / N)
    out = np.zeros((N, N), np.float32)
    for _ in range(terms):
        fx = rng.integers(0, fx_max + 1)
        fy = rng.integers(1 if fx == 0 else 0, fy_max + 1)
        amp = 1.0 / (1 + np.hypot(fx, fy))
        out += amp * np.sin(2 * np.pi * (fx * u + fy * v) + rng.uniform(0, 2 * np.pi))
    out -= out.min()
    return out / out.max()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=3)
    ap.add_argument("--out", default="assets/textures/oak")
    a = ap.parse_args()
    rng = np.random.default_rng(a.seed)
    u, v = np.meshgrid(np.arange(N) / N, np.arange(N) / N)
    # Growth rings seen edge-on: lines along U, wandering with a slow warp.
    warp = periodic_noise(rng, 2, 3) * 0.9 + periodic_noise(rng, 6, 4) * 0.15
    rings = np.sin(2 * np.pi * (v * 34 + warp * 1.2 + periodic_noise(rng, 12, 2, 40) * 0.25))
    late = np.clip(rings * 2.0 - 1.0, 0, 1) ** 1.5  # dark latewood bands
    # Fine pores and streaks along the grain.
    streak = periodic_noise(rng, 1, 64, 120)
    pores = (rng.random((N, N)) < 0.04).astype(np.float32)
    pores = np.minimum(1, pores + np.roll(pores, 1, 1) + np.roll(pores, 2, 1))
    # Medullary flecks: short pale rays across the grain, typical of oak.
    fleck = periodic_noise(rng, 40, 8, 80)
    fleck = np.clip((fleck - 0.8) * 4, 0, 1) * 0.6

    light = np.array([132, 92, 58], np.float32)
    dark = np.array([62, 40, 24], np.float32)
    t = 0.4 + late * 0.28 + (streak - 0.5) * 0.55
    col = light * (1 - t[..., None]) + dark * t[..., None]
    col = col * (1 - pores[..., None] * 0.25) + fleck[..., None] * np.array([28, 22, 14])
    col *= (0.92 + 0.16 * periodic_noise(rng, 3, 3))[..., None]
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(a.out + "_albedo.png", optimize=True)

    h = late * 0.6 + streak * 0.3 - pores * 0.5
    gy, gx = np.gradient(h)
    nrm = np.dstack([-gx * 4, -gy * 4, np.ones_like(h)])
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype(np.uint8)).save(a.out + "_normal.png", optimize=True)
    rough = 0.62 + late * 0.12 + pores * 0.2 - fleck * 0.15
    Image.fromarray(np.clip(rough * 255, 0, 255).astype(np.uint8)).save(a.out + "_rough.png", optimize=True)
    # The same wood turned a quarter, for posts and legs (grain running up).
    for kind in ("albedo", "rough"):
        Image.open(a.out + "_" + kind + ".png").transpose(Image.TRANSPOSE).save(a.out + "_v_" + kind + ".png", optimize=True)
    nv = np.asarray(Image.open(a.out + "_normal.png")).transpose(1, 0, 2)[..., [1, 0, 2]]
    Image.fromarray(np.ascontiguousarray(nv)).save(a.out + "_v_normal.png", optimize=True)
    print("wrote", a.out + "_{albedo,normal,rough}.png and", a.out + "_v_*.png")


if __name__ == "__main__":
    main()

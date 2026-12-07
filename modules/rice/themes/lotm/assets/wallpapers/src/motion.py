#!/usr/bin/env python3
"""Motion maps for the live-wallpaper plates (#100 P1).

One RGB PNG per plate at 640x400, in plate space (16:10, the same
framing as ../<name>.jpg). The runtime's plate shader reads:

  R  fog      where fog banks may roll, and how dense
  G  light    what breathes and flickers (the plate brightens there)
  B  swirl    how strongly the plate turns around the plate's centre

No alpha channel: Qt premultiplies alpha on load, which would corrupt
the other channels.

Usage: nix shell --impure --expr \
  'with import <nixpkgs> {}; python3.withPackages (p: [ p.numpy p.pillow ])' \
  -c python3 motion.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 640, 400
HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "motion"


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def grid():
    # uv with the origin bottom-left, as in the shader.
    x = (np.arange(W) + 0.5) / W
    y = 1.0 - (np.arange(H) + 0.5) / H
    return np.meshgrid(x, y)


def plate(name):
    im = Image.open(HERE.parent / f"{name}.jpg").convert("RGB").resize((W, H), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255.0


def lum(c):
    return c[..., 0] * 0.2126 + c[..., 1] * 0.7152 + c[..., 2] * 0.0722


def dist(u, v, cx, cy, aspect=1.6):
    return np.hypot((u - cx) * aspect, v - cy)


def hall():
    u, v = grid()
    c = plate("hall")
    # Fog: the painted cloud banks at both sides and the floor, plus a
    # thin haze at the pillar feet.
    sides = np.maximum(smoothstep(0.40, 0.02, u) * smoothstep(0.80, 0.15, v),
                       smoothstep(0.60, 0.98, u) * smoothstep(0.85, 0.15, v))
    fog = np.maximum(np.maximum(sides, smoothstep(0.32, 0.0, v)),
                     0.35 * np.exp(-((v - 0.50) / 0.07) ** 2))
    # Light: the ember-lit pillar edges (warm highlights) and the doorway.
    warm = smoothstep(0.05, 0.22, c[..., 0] - c[..., 2]) * smoothstep(0.15, 0.6, lum(c))
    door = np.exp(-dist(u, v, 0.5146, 0.876) * 18.0)
    light = np.maximum(warm * 0.8, door)
    return fog, light, np.zeros_like(u)


def vortex():
    u, v = grid()
    c = plate("vortex")
    fog = 0.7 * smoothstep(0.45, 0.0, v)
    gate = np.exp(-dist(u, v, 0.578, 0.565) * 22.0) * 0.8
    sparks = smoothstep(0.12, 0.30, c[..., 0] - np.maximum(c[..., 1], c[..., 2]))
    light = np.maximum(gate, sparks)
    r = dist(u, v, 0.582, 0.59)
    swirl = smoothstep(0.07, 0.17, r) * (1.0 - smoothstep(0.55, 1.05, r))
    return fog, light, swirl


def save(name, channels):
    rgb = np.stack([np.clip(ch, 0.0, 1.0) for ch in channels], axis=-1)
    OUT.mkdir(exist_ok=True)
    Image.fromarray((rgb * 255.0 + 0.5).astype(np.uint8), "RGB").save(OUT / f"{name}.png", optimize=True)
    print(f"wrote {OUT / name}.png")


if __name__ == "__main__":
    save("hall", hall())
    save("vortex", vortex())

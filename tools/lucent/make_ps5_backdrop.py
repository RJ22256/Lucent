#!/usr/bin/env python3
"""Lucent's PS5-style backdrop: qml/Veyra/ps5-backdrop.png (deep blue with two soft lights, dithered once so it never
bands) and the three light ribbons LucentWaves.qml moves over it (ps5-wave-1..3.png: transparent, and periodic across
their width, so a ribbon slid sideways by any amount meets itself). Usage: make_ps5_backdrop.py <repo root>"""
import sys, numpy as np
from PIL import Image
root = sys.argv[1]
rng = np.random.default_rng(22256)

# The base: the gradient and the lights.
W, H = 1280, 720
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
u, v = x / W, y / H
top = np.array([10, 32, 80], np.float32); bottom = np.array([3, 8, 20], np.float32)
t = np.clip(v * 0.85 + u * 0.25, 0, 1)[..., None]
img = top * (1 - t) + bottom * t
def glow(cx, cy, rx, ry, colour, strength):
    d = ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2
    return np.exp(-d)[..., None] * np.array(colour, np.float32) * strength
img += glow(0.18, 0.12, 0.45, 0.35, [40, 110, 230], 0.36)
img += glow(0.92, 0.55, 0.35, 0.45, [70, 60, 200], 0.30)
img += rng.uniform(-1.2, 1.2, img.shape).astype(np.float32)
Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), 'RGB').save(f"{root}/qml/Veyra/ps5-backdrop.png", optimize=True)

# The ribbons: (cycles across the width, second wave's cycles, amplitude, core width, brightness), as fractions of
# the ribbon image's height.
RW, RH = 1280, 240
ry, rx = np.mgrid[0:RH, 0:RW].astype(np.float32)
ru, rv = rx / RW, ry / RH
for n, (k1, k2, amp, width, bright, phase) in enumerate([(1, 3, 0.20, 0.035, 1.0, 0.3), (2, 1, 0.16, 0.055, 0.7, 1.9),
                                                          (1, 4, 0.12, 0.028, 0.85, 4.0)], start=1):
    centre = 0.5 + amp * np.sin(2 * np.pi * k1 * ru + phase) + amp * 0.35 * np.sin(2 * np.pi * k2 * ru + phase * 1.7)
    d = np.abs(rv - centre)
    core = np.exp(-(d / width) ** 2)
    halo = np.exp(-(d / (width * 4.5)) ** 2) * 0.35
    along = 0.45 + 0.55 * np.sin(np.pi * ru * 2 + phase) ** 2          # brighter and dimmer stretches, periodic too
    edge = np.clip(np.minimum(rv, 1 - rv) / 0.18, 0, 1)
    edge = edge * edge * (3 - 2 * edge)                                  # no visible edge where the image ends
    a = np.clip((core + halo) * along * bright * 0.8 * edge, 0, 1)
    rgba = np.zeros((RH, RW, 4), np.float32)
    rgba[..., 0], rgba[..., 1], rgba[..., 2] = 110 + 60 * core, 165 + 60 * core, 255
    rgba[..., 3] = a * 255
    Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), 'RGBA').save(f"{root}/qml/Veyra/ps5-wave-{n}.png", optimize=True)
print("ok")

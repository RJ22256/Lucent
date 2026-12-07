# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
#
# Draws the made-up games' icons the screenshots use for the game tiles (screenshots.yml, L6 and L7): original
# pictures, no real game's art. Each is what LucentBridge::importGameIcon makes of a picture: 512 x 512 with
# rounded corners (64 px).
#   python3 -B tools/lucent/make_demo_icons.py      -> tools/lucent/demo-icons/*.png
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

S = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "demo-icons")


def vgrad(top, bottom, size=(S, S)):
    w, h = size
    im = Image.new("RGB", size)
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return im


def rounded(im):
    big = Image.new("L", (S * 4, S * 4), 0)
    ImageDraw.Draw(big).rounded_rectangle([0, 0, S * 4 - 1, S * 4 - 1], radius=64 * 4, fill=255)
    mask = big.resize((S, S), Image.LANCZOS)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(im.convert("RGB"), (0, 0), mask)
    return out


def neon_drift():
    # A synthwave road: a striped sun over a glowing grid.
    base = Image.new("RGB", (S, S), (14, 4, 36))
    base.paste(vgrad((24, 6, 58), (236, 72, 153), (S, 300)), (0, 0))
    sun = Image.new("L", (S, S), 0)
    sd = ImageDraw.Draw(sun)
    sd.ellipse([136, 70, 376, 310], fill=255)
    for i, y in enumerate(range(200, 300, 18)):
        sd.rectangle([0, y, S, y + 4 + i * 2], fill=0)
    base.paste(vgrad((255, 214, 102), (255, 84, 112)), (0, 0), sun)
    horizon = 300
    grid = Image.new("RGB", (S, S), (0, 0, 0))
    g = ImageDraw.Draw(grid)
    for x in range(-12, 13):
        g.line([(S / 2 + x * 20, horizon), (S / 2 + x * 140, S)], fill=(0, 229, 255), width=3)
    y, step = float(horizon), 6.0
    while y < S:
        g.line([(0, y), (S, y)], fill=(0, 229, 255), width=2)
        step *= 1.32
        y += step
    # The grid and a soft glow of it, added to the picture.
    base = ImageChops.add(base, grid)
    base = ImageChops.add(base, grid.filter(ImageFilter.GaussianBlur(6)))
    ImageDraw.Draw(base).rectangle([0, horizon - 2, S, horizon + 1], fill=(255, 120, 200))
    return base


def skyline_rally():
    # Dawn over layered mountains with a road winding up through them.
    im = vgrad((255, 179, 102), (255, 236, 179))
    d = ImageDraw.Draw(im)
    d.ellipse([300, 90, 400, 190], fill=(255, 250, 230))
    rnd = random.Random(7)
    layers = [((122, 84, 140), 220, 60), ((86, 62, 120), 270, 70), ((52, 42, 92), 330, 80), ((28, 26, 60), 400, 60)]
    for colour, base_y, amp in layers:
        pts = [(0, S)]
        x = 0
        while x <= S:
            pts.append((x, base_y - amp * abs(math.sin(x / 90.0 + rnd.random())) - rnd.random() * 20))
            x += 32
        pts.append((S, S))
        d.polygon(pts, fill=colour)
    road = [(180, S), (330, S)]
    centre = []
    for i in range(0, 61):
        t = i / 60
        y = S - t * 190
        cx = 256 + math.sin(t * 7.5) * 80 * (1 - t)
        w = 75 * (1 - t) + 4
        centre.append((cx, y, w))
    left = [(c - w, y) for c, y, w in centre]
    right = [(c + w, y) for c, y, w in reversed(centre)]
    d.polygon(left + right, fill=(46, 46, 58))
    for i in range(0, 60, 6):
        c0, y0, w0 = centre[i]
        c1, y1, w1 = centre[i + 3]
        d.line([(c0, y0), (c1, y1)], fill=(255, 230, 140), width=max(1, int(w0 / 14)))
    return im


def moonlit_isles():
    # A large moon over a calm night sea, islands and its reflection.
    im = vgrad((8, 20, 56), (28, 66, 120))
    d = ImageDraw.Draw(im)
    rnd = random.Random(3)
    for _ in range(90):
        x, y = rnd.randrange(S), rnd.randrange(300)
        r = rnd.choice([1, 1, 1, 2])
        d.ellipse([x - r, y - r, x + r, y + r], fill=(220, 230, 255))
    halo = Image.new("L", (S, S), 0)
    ImageDraw.Draw(halo).ellipse([150, 60, 362, 272], fill=150)
    halo = halo.filter(ImageFilter.GaussianBlur(28))
    im.paste((160, 190, 255), (0, 0), halo)
    d = ImageDraw.Draw(im)
    d.ellipse([176, 86, 336, 246], fill=(246, 244, 226))
    d.ellipse([214, 120, 244, 150], fill=(226, 224, 206))
    d.ellipse([270, 170, 300, 196], fill=(230, 228, 210))
    sea_top = 330
    d.rectangle([0, sea_top, S, S], fill=(10, 30, 70))
    for i in range(14):
        y = sea_top + 8 + i * 13
        half = 60 - i * 3 + rnd.randrange(10)
        d.line([(256 - half, y), (256 + half, y)], fill=(236, 236, 214), width=3)
    d.polygon([(0, sea_top), (40, 300), (90, 282), (140, 306), (170, sea_top)], fill=(6, 14, 34))
    d.polygon([(330, sea_top), (380, 296), (420, 270), (470, 290), (S, 300), (S, sea_top)], fill=(6, 14, 34))
    d.polygon([(410, 272), (418, 236), (424, 272)], fill=(6, 14, 34))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in (("neon-drift", neon_drift), ("skyline-rally", skyline_rally), ("moonlit-isles", moonlit_isles)):
        path = os.path.join(OUT, name + ".png")
        rounded(fn()).save(path, optimize=True)
        print(path)


if __name__ == "__main__":
    main()

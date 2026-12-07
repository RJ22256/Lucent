# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
#
# The banner at the top of README.md: Lucent's PS5 backdrop and ribbons (make_ps5_backdrop.py), its icon, the name
# in Noto Sans and a row of tiles as on the home page (the made-up games' icons from make_demo_icons.py).
#   python3 -B tools/lucent/make_readme_banner.py     -> assets/readme/lucent-banner.png
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QML = os.path.join(ROOT, "qml", "Veyra")
FONTS = os.path.join(QML, "fonts")
OUT = os.path.join(ROOT, "assets", "readme", "lucent-banner.png")
W, H = 1600, 560
SCALE = 2  # drawn at twice the size, then reduced: smooth edges


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size * SCALE)


def gradient_tile(size, top, bottom, radius):
    tile = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(tile)
    for y in range(size):
        t = y / (size - 1)
        d.line([(0, y), (size, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(tile, (0, 0), mask)
    return out


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def glyph(draw, kind, cx, cy, s, width):
    # Simple line drawings like the interface's icons (VIcon): a camera, a gamepad, a picture.
    w = "#FFFFFF"
    if kind == "video":
        draw.rounded_rectangle([cx - s, cy - s * 0.62, cx + s * 0.45, cy + s * 0.62], radius=s * 0.18, outline=w, width=width)
        draw.polygon([(cx + s * 0.55, cy - s * 0.05), (cx + s, cy - s * 0.4), (cx + s, cy + s * 0.4), (cx + s * 0.55, cy + s * 0.05)],
                     outline=w, width=width)
    elif kind == "image":
        draw.rounded_rectangle([cx - s, cy - s * 0.8, cx + s, cy + s * 0.8], radius=s * 0.2, outline=w, width=width)
        draw.ellipse([cx - s * 0.55, cy - s * 0.5, cx - s * 0.15, cy - s * 0.1], outline=w, width=width)
        draw.line([(cx - s, cy + s * 0.55), (cx - s * 0.2, cy - s * 0.05), (cx + s * 0.3, cy + s * 0.4), (cx + s * 0.55, cy + s * 0.15),
                   (cx + s, cy + s * 0.5)], fill=w, width=width, joint="curve")
    elif kind == "plus":
        draw.line([(cx - s * 0.6, cy), (cx + s * 0.6, cy)], fill=w, width=width)
        draw.line([(cx, cy - s * 0.6), (cx, cy + s * 0.6)], fill=w, width=width)


def main():
    w, h = W * SCALE, H * SCALE
    back = Image.open(os.path.join(QML, "ps5-backdrop.png")).convert("RGB")
    # Cover the banner with the backdrop (cropped from its middle).
    k = max(w / back.width, h / back.height)
    back = back.resize((int(back.width * k + 1), int(back.height * k + 1)), Image.LANCZOS)
    left, top = (back.width - w) // 2, int((back.height - h) * 0.35)
    canvas = back.crop((left, top, left + w, top + h)).convert("RGBA")
    for i, (y, alpha) in enumerate(((0.38, 0.9), (0.52, 0.7), (0.62, 0.55))):
        wave = Image.open(os.path.join(QML, "ps5-wave-%d.png" % (i + 1))).convert("RGBA")
        wave = wave.resize((w, int(wave.height * w / wave.width)), Image.LANCZOS)
        if alpha < 1:
            wave.putalpha(wave.getchannel("A").point(lambda v, a=alpha: int(v * a)))
        canvas.alpha_composite(wave, (0, int(h * y - wave.height / 2)))
    # A soft dark wash at the left, where the words stand.
    wash = Image.new("L", (w, h), 0)
    ImageDraw.Draw(wash).ellipse([-w * 0.25, -h * 0.4, w * 0.62, h * 1.3], fill=150)
    wash = wash.filter(ImageFilter.GaussianBlur(120 * SCALE // 2))
    canvas.paste((4, 10, 34), (0, 0), wash)

    d = ImageDraw.Draw(canvas)
    icon = Image.open(os.path.join(ROOT, "assets", "lucent-icon.png")).convert("RGBA")
    icon = icon.resize((112 * SCALE, 112 * SCALE), Image.LANCZOS)
    x0, y0 = 96 * SCALE, 150 * SCALE
    canvas.alpha_composite(icon, (x0, y0))
    d.text((x0 + 136 * SCALE, y0 - 14 * SCALE), "Lucent", font=font("NotoSans-SemiBold.ttf", 108), fill="#FFFFFF")
    d.text((x0 + 2 * SCALE, y0 + 150 * SCALE), "The capture card viewer that plays like a console.",
           font=font("NotoSans-Regular.ttf", 32), fill="#E6ECFF")
    d.text((x0 + 2 * SCALE, y0 + 200 * SCALE), "NVIDIA frame generation  ·  NVIDIA NR  ·  ReShade  ·  game tiles",
           font=font("NotoSans-Medium.ttf", 24), fill="#9FB4FF")

    # The row of tiles, as on the home page: the selected one larger with its white ring.
    icons = os.path.join(ROOT, "tools", "lucent", "demo-icons")
    tiles = [("video", ("#3A6BFF", "#7B4DFF")), ("neon-drift", None), ("skyline-rally", None), ("moonlit-isles", None),
             ("plus", ("#2B3A67", "#3E4F86")), ("image", ("#E64980", "#9C36B5"))]
    small, big, gap = 112 * SCALE, 140 * SCALE, 16 * SCALE
    tx = 952 * SCALE
    ty = 196 * SCALE
    order = [1, 2, 3, 4, 0, 5]  # as on the home page: the games first (one selected), the add tile, then the capture card
    for n, idx in enumerate(order):
        name, colours = tiles[idx]
        size = big if n == 0 else small
        y = ty + (big - size) // 2
        if n == 0:
            ring = Image.new("RGBA", (size + 20 * SCALE, size + 20 * SCALE), (0, 0, 0, 0))
            ImageDraw.Draw(ring).rounded_rectangle([0, 0, ring.width - 1, ring.height - 1], radius=26 * SCALE,
                                                   outline="#FFFFFF", width=4 * SCALE)
            canvas.alpha_composite(ring, (tx - 10 * SCALE, y - 10 * SCALE))
        if colours is None:
            pic = Image.open(os.path.join(icons, name + ".png")).convert("RGBA").resize((size, size), Image.LANCZOS)
            mask = Image.new("L", (size, size), 0)
            ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=18 * SCALE, fill=255)
            pic.putalpha(Image.composite(pic.getchannel("A"), mask, mask))
            tile = pic
        else:
            tile = gradient_tile(size, hexrgb(colours[0]), hexrgb(colours[1]), 18 * SCALE)
            glyph(ImageDraw.Draw(tile), name, size / 2, size / 2, size * 0.24, max(2, int(3.2 * SCALE)))
        if n > 0:
            tile.putalpha(tile.getchannel("A").point(lambda v: int(v * 0.86)))
        canvas.alpha_composite(tile, (tx, y))
        tx += size + gap
        if tx > w - 40 * SCALE:
            break
    # The selected tile's name under the row, as on the home page.
    d.text((952 * SCALE, ty + big + 26 * SCALE), "Neon Drift", font=font("NotoSans-SemiBold.ttf", 30), fill="#FFFFFF")
    d.text((952 * SCALE, ty + big + 70 * SCALE), "In use · 60 FPS game · Frame generation to 120 FPS",
           font=font("NotoSans-Regular.ttf", 18), fill="#C9D4F5")

    out = canvas.resize((W, H), Image.LANCZOS).convert("RGB")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT, optimize=True)
    print(OUT, out.size, os.path.getsize(OUT))


if __name__ == "__main__":
    main()

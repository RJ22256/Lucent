"""Lucent's icon (assets/veyra.ico, every Windows size) and comparison-badge wordmark (qml/Veyra/pushfps-badge-logo.png)."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = sys.argv[1]
S = 1024
CYAN, VIOLET, AMBER = (64, 220, 255), (150, 110, 255), (255, 196, 92)

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def gradient(size, c0, c1, angle_deg=35):
    w, h = size
    g = Image.new("RGB", size)
    px = g.load()
    ang = math.radians(angle_deg); dx, dy = math.cos(ang), math.sin(ang)
    span = abs(w * dx) + abs(h * dy)
    for y in range(h):
        for x in range(w):
            t = max(0.0, min(1.0, (x * dx + y * dy) / span))
            px[x, y] = lerp(c0, c1, t)
    return g

def mark(size):
    """The mark: a bright 'L' of light on a dark rounded tile, with a soft glow and a spark."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((24, 24, S - 24, S - 24), radius=220, fill=(13, 14, 20, 255))
    # inner hairline
    d.rounded_rectangle((40, 40, S - 40, S - 40), radius=204, outline=(40, 44, 60, 255), width=6)
    # the L as a mask
    m = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(m)
    md.rounded_rectangle((300, 210, 430, 760), radius=60, fill=255)      # stem
    md.rounded_rectangle((300, 640, 740, 770), radius=60, fill=255)      # foot
    grad = gradient((S, S), CYAN, VIOLET, 60).convert("RGBA")
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow.paste(grad, (0, 0), m.filter(ImageFilter.GaussianBlur(10)))
    glow = glow.filter(ImageFilter.GaussianBlur(38))
    im.alpha_composite(glow)
    im.paste(grad, (0, 0), m)
    # spark: a four-point star top right, warm
    cx, cy, r = 700, 330, 120
    star = Image.new("L", (S, S), 0)
    sd = ImageDraw.Draw(star)
    pts = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.22
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    sd.polygon(pts, fill=255)
    warm = Image.new("RGBA", (S, S), AMBER + (255,))
    sglow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sglow.paste(warm, (0, 0), star.filter(ImageFilter.GaussianBlur(26)))
    im.alpha_composite(sglow)
    im.paste(warm, (0, 0), star)
    return im.resize((size, size), Image.LANCZOS)

big = mark(1024)
sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
big.save(f"{ROOT}/assets/veyra.ico", sizes=[(s, s) for s in sizes])
big.resize((512, 512), Image.LANCZOS).save(f"{ROOT}/assets/lucent-icon.png")

# Badge wordmark, the size the comparison badge expects (640 x 216, transparent).
W, H = 640, 216
badge = Image.new("RGBA", (W * 2, H * 2), (0, 0, 0, 0))
icon = mark(H * 2 - 24)
badge.alpha_composite(icon, (0, 12))
font = ImageFont.truetype("/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", 236)
text = "Lucent"
tm = Image.new("L", badge.size, 0)
td = ImageDraw.Draw(tm)
bbox = td.textbbox((0, 0), text, font=font)
tx, ty = H * 2 + 14, (H * 2 - (bbox[3] - bbox[1])) // 2 - bbox[1]
td.text((tx, ty), text, font=font, fill=255)
fill = gradient(badge.size, (245, 247, 255), CYAN, 10).convert("RGBA")
shadow = Image.new("RGBA", badge.size, (0, 0, 0, 0))
shadow.paste(Image.new("RGBA", badge.size, (0, 0, 0, 200)), (0, 0), tm.filter(ImageFilter.GaussianBlur(6)))
badge.alpha_composite(shadow, (0, 4))
badge.paste(fill, (0, 0), tm)
right = max(x for x in range(badge.width) if any(badge.getpixel((x, y))[3] for y in range(0, badge.height, 4)))
badge = badge.crop((0, 0, min(badge.width, right + 8), badge.height))
canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
scaled = badge.resize((int(badge.width * H / badge.height), H), Image.LANCZOS)
if scaled.width > W:
    scaled = scaled.resize((W, int(H * W / scaled.width)), Image.LANCZOS)
canvas.alpha_composite(scaled, (0, (H - scaled.height) // 2))
canvas.save(f"{ROOT}/qml/Veyra/pushfps-badge-logo.png")
print("ok", canvas.size)

# The mark on its own (qml/Veyra/logo.png, 360 x 240, transparent): the title bar, the intro and the home page
# draw it beside the wordmark. The L in Lucent's blue gradient with its warm spark, no tile.
LW, LH = 720, 480
logo = Image.new("RGBA", (LW, LH), (0, 0, 0, 0))
lm = Image.new("L", (LW, LH), 0)
ld = ImageDraw.Draw(lm)
ld.rounded_rectangle((250, 40, 345, 440), radius=46, fill=255)       # stem
ld.rounded_rectangle((250, 345, 560, 440), radius=46, fill=255)      # foot
lgrad = gradient((LW, LH), CYAN, VIOLET, 60).convert("RGBA")
lglow = Image.new("RGBA", (LW, LH), (0, 0, 0, 0))
lglow.paste(lgrad, (0, 0), lm.filter(ImageFilter.GaussianBlur(8)))
lglow = lglow.filter(ImageFilter.GaussianBlur(22))
logo.alpha_composite(lglow)
logo.paste(lgrad, (0, 0), lm)
cx, cy, r = 505, 135, 90
ls = Image.new("L", (LW, LH), 0)
lsd = ImageDraw.Draw(ls)
pts = []
for i in range(8):
    a = math.pi / 4 * i - math.pi / 2
    rr = r if i % 2 == 0 else r * 0.22
    pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
lsd.polygon(pts, fill=255)
warm = Image.new("RGBA", (LW, LH), AMBER + (255,))
lsg = Image.new("RGBA", (LW, LH), (0, 0, 0, 0))
lsg.paste(warm, (0, 0), ls.filter(ImageFilter.GaussianBlur(18)))
logo.alpha_composite(lsg)
logo.paste(warm, (0, 0), ls)
logo.resize((360, 240), Image.LANCZOS).save(f"{ROOT}/qml/Veyra/logo.png")
print("ok logo")

# Setup wizard images (packaging/setup, Inno Setup 6.7, PNG, drawn at twice the 100 % size): a navy panel with
# the mark, the name and a soft blue light (wizard-large.png, 328 x 628), and the icon (wizard-small.png, 110 x 110).
NAVY_TOP, NAVY_BOTTOM = (16, 34, 66), (8, 16, 31)
PW, PH = 328, 628
panel = gradient((PW, PH), NAVY_TOP, NAVY_BOTTOM, 90).convert("RGBA")
haze = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
hd = ImageDraw.Draw(haze)
hd.ellipse((-120, 120, PW + 120, 520), fill=(64, 140, 255, 70))
haze = haze.filter(ImageFilter.GaussianBlur(70))
panel.alpha_composite(haze)
lines = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
ld2 = ImageDraw.Draw(lines)
for i in range(7):
    y = 470 + i * 22
    ld2.line((0, y, PW, y - 60), fill=(110, 168, 255, 26 - i * 3), width=2)
panel.alpha_composite(lines)
markimg = Image.open(f"{ROOT}/qml/Veyra/logo.png").convert("RGBA")
mw = 250
markimg = markimg.resize((mw, int(markimg.height * mw / markimg.width)), Image.LANCZOS)
panel.alpha_composite(markimg, ((PW - mw) // 2 + 6, 150))
wf = ImageFont.truetype("/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", 62)
wd = ImageDraw.Draw(panel)
tb = wd.textbbox((0, 0), "Lucent", font=wf)
wd.text(((PW - (tb[2] - tb[0])) // 2 - tb[0], 340), "Lucent", font=wf, fill=(240, 245, 255, 255))
sf = ImageFont.truetype("/usr/share/fonts/truetype/google-fonts/Poppins-Regular.ttf", 19)
for j, line in enumerate(["Capture card viewer", "NVIDIA frame generation", "NVIDIA NR"]):
    sb = wd.textbbox((0, 0), line, font=sf)
    wd.text(((PW - (sb[2] - sb[0])) // 2 - sb[0], 424 + j * 30), line, font=sf, fill=(170, 196, 235, 255))
panel.convert("RGB").save(f"{ROOT}/packaging/setup/wizard-large.png", optimize=True)
mark(110).save(f"{ROOT}/packaging/setup/wizard-small.png", optimize=True)
print("ok setup images")

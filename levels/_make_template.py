"""Generate the level-map template + legend sheet for UFO vs UFO.

One-shot tool. Outputs into <repo>/levels/.
  _template_640.png  the canvas you draw on (guides in GUIDE pink, parser ignores them)
  _legend.png        reference sheet: swatch, hex, meaning, height

Scale contract: 640x640 px, 1 px = 1 world unit, centre pixel = world origin.
  world_x = px - 320      world_z = py - 320
Image up = world north = -Z.  Play circle = radius 220 px.
"""
import os
from PIL import Image, ImageDraw, ImageFont

REPO = r"C:\Users\avoca\ufo-vs-ufo-4"
OUT = os.path.join(REPO, "levels")
os.makedirs(OUT, exist_ok=True)

SIZE = 640
HALF = SIZE // 2
PLAY_R = 220
CORE_R = 110
GRID = 40

GUIDE = (255, 176, 208)          # ignored by the parser
GUIDE_SOFT = (255, 214, 230)     # faint grid

GROUND = [
    ("#FFFFFF", "WHITE",  "open ground / plaza / pavement", "the default \u2014 start with this"),
    ("#808080", "GREY",   "road / street",                  "vehicles drive in along these"),
    ("#2E8B2E", "GREEN",  "park / grass",                   "soft ground, no collision"),
    ("#8A5A2B", "TAN",    "dirt / bare lot",                "soft ground, no collision"),
    ("#3060C0", "BLUE",   "water",                          "decor, you fly over it"),
]
BUILDINGS = [
    ("#FFE000", "YELLOW", "low-rise",    "16 u tall"),
    ("#FF8000", "ORANGE", "mid-rise",    "26 u tall"),
    ("#E00000", "RED",    "tower",       "40 u tall"),
    ("#7B2FBE", "PURPLE", "skyscraper",  "60 u tall"),
]


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def font(sz, bold=False):
    for name in (("arialbd.ttf", "arial.ttf") if bold else ("arial.ttf",)):
        p = os.path.join(r"C:\Windows\Fonts", name)
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


# ------------------------------------------------------------------ template
img = Image.new("RGB", (SIZE, SIZE), (255, 255, 255))
d = ImageDraw.Draw(img)

for i in range(0, SIZE + 1, GRID):          # 40 u grid
    d.line([(i, 0), (i, SIZE)], fill=GUIDE_SOFT)
    d.line([(0, i), (SIZE, i)], fill=GUIDE_SOFT)

d.ellipse([HALF - CORE_R, HALF - CORE_R, HALF + CORE_R, HALF + CORE_R], outline=GUIDE)
for w in range(2):                           # play edge, 2 px so it reads
    r = PLAY_R - w
    d.ellipse([HALF - r, HALF - r, HALF + r, HALF + r], outline=GUIDE)

d.line([(HALF, HALF - 14), (HALF, HALF + 14)], fill=GUIDE)
d.line([(HALF - 14, HALF), (HALF + 14, HALF)], fill=GUIDE)

f = font(13, True)
d.text((HALF + 5, 6), "N", font=f, fill=GUIDE)
d.line([(HALF, 20), (HALF, 34)], fill=GUIDE)
d.line([(HALF - 4, 24), (HALF, 20), (HALF + 4, 24)], fill=GUIDE)
d.text((HALF + 6, HALF - PLAY_R + 4), "PLAY EDGE  r=220", font=font(12), fill=GUIDE)
d.text((HALF + 6, HALF - CORE_R + 4), "core  r=110", font=font(12), fill=GUIDE)
d.text((8, SIZE - 20), "640 x 640   1 px = 1 unit   pink = guides, ignored",
       font=font(12), fill=GUIDE)

img.save(os.path.join(OUT, "_template_640.png"))

# -------------------------------------------------------------------- legend
ROW, PAD, SW = 34, 24, 74
rows = 2 + len(GROUND) + 2 + len(BUILDINGS) + 2
LW, LH = 760, PAD * 2 + 46 + rows * ROW
leg = Image.new("RGB", (LW, LH), (250, 250, 252))
d = ImageDraw.Draw(leg)
f_title, f_head, f_name, f_body = font(20, True), font(13, True), font(14, True), font(13)

y = PAD
d.text((PAD, y), "UFO vs UFO \u2014 level map legend", font=f_title, fill=(20, 20, 30))
y += 28
d.text((PAD, y), "640 x 640 PNG   \u00b7   1 px = 1 world unit   \u00b7   centre = origin   \u00b7   up = north",
       font=f_body, fill=(110, 110, 125))
y += 30


def section(title, note):
    global y
    y += 8
    d.text((PAD, y), title, font=f_head, fill=(20, 20, 30))
    d.text((PAD + 210, y), note, font=f_body, fill=(120, 120, 135))
    y += ROW - 8


def row(hexv, name, meaning, extra):
    global y
    c = rgb(hexv)
    d.rectangle([PAD, y, PAD + SW, y + ROW - 9], fill=c, outline=(190, 190, 200))
    d.text((PAD + SW + 14, y + 2), hexv, font=f_name, fill=(20, 20, 30))
    d.text((PAD + SW + 94, y + 2), name, font=f_body, fill=(90, 90, 105))
    d.text((PAD + SW + 178, y + 2), meaning, font=f_name, fill=(20, 20, 30))
    d.text((PAD + SW + 400, y + 2), extra, font=f_body, fill=(120, 120, 135))
    y += ROW


section("GROUND", "flat fill \u2014 paint big areas, no collision")
for r_ in GROUND:
    row(*r_)
section("BUILDINGS", "solid cover \u2014 every one of these blocks line of sight")
for r_ in BUILDINGS:
    row(*r_)
section("GUIDES", "")
row("#FFB0D0", "PINK", "template guides", "ignored \u2014 draw over freely")

leg.save(os.path.join(OUT, "_legend.png"))
print("wrote", OUT)

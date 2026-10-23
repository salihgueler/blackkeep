"""BRIEF: Original Verdant Legend production pixel art for Blackkeep.
Bright classic top-down action-adventure readability, mossy medieval masonry,
teal/gold heroes, expressive motley Jester, strong silhouettes, directional light,
hand-placed texture and combat animation. No third-party or copied assets.
"""
from __future__ import annotations

from pathlib import Path
import math
import random
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "images" / "verdant"
OUT.mkdir(parents=True, exist_ok=True)

INK = "#17201d"
SHADOW = "#111814"
BONE = "#f0dfb4"
BRASS = "#d6aa55"
BRASS_HI = "#f4d77a"
TEAL = "#247b78"
TEAL_HI = "#55b9a4"
TEAL_DARK = "#174d50"
LEATHER = "#72482f"
LEATHER_HI = "#a86c3f"
STEEL = "#84949b"
STEEL_HI = "#d6e1dc"
PURPLE = "#6c3a88"
PURPLE_HI = "#a45da7"
SKIN = "#d69d70"
SKIN_HI = "#edbd89"
FIRE = "#f0603f"
CANDLE = "#ffd368"
WARD = "#60d5bd"
GOBLIN = "#7e9945"
GOBLIN_HI = "#a9be5d"
OXBLOOD = "#792d35"


def outlined_polygon(d: ImageDraw.ImageDraw, points, fill, outline=INK, width=2):
    d.polygon(points, fill=outline)
    if width:
        cx = sum(x for x, _ in points) / len(points)
        cy = sum(y for _, y in points) / len(points)
        inner = []
        for x, y in points:
            vx, vy = x - cx, y - cy
            mag = max(1, math.hypot(vx, vy))
            inner.append((x - vx / mag * width, y - vy / mag * width))
        d.polygon(inner, fill=fill)


def rect(d, box, fill, outline=INK, width=2):
    d.rectangle(box, fill=fill, outline=outline, width=width)


def draw_face(d, x, y, jester=False):
    rect(d, (x, y, x + 23, y + 21), SKIN, width=2)
    d.rectangle((x + 3, y + 2, x + 20, y + 5), fill=SKIN_HI)
    eye = "#192724"
    d.rectangle((x + 5, y + 9, x + 8, y + 11), fill=eye)
    d.rectangle((x + 15, y + 9, x + 18, y + 11), fill=eye)
    if jester:
        d.rectangle((x + 8, y + 16, x + 16, y + 17), fill="#8e3e4b")
    else:
        d.rectangle((x + 9, y + 16, x + 15, y + 17), fill="#8e5138")


def draw_hero_frame(hero_class: str, jester: bool, phase: int, attacking: bool) -> Image.Image:
    im = Image.new("RGBA", (64, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bob = (0, 1, 0, -1)[phase % 4]
    stride = (-2, 0, 2, 0)[phase % 4]
    # Cape behind body
    cape = PURPLE if jester else (TEAL_DARK if hero_class == "warden" else "#413052")
    outlined_polygon(d, [(20, 37+bob), (44, 37+bob), (49, 68), (15, 68)], cape)
    # Legs and boots
    leg_a = PURPLE if jester else "#35444a"
    leg_b = TEAL_DARK if jester else "#35444a"
    rect(d, (21+stride, 58, 30+stride, 72), leg_a)
    rect(d, (35-stride, 58, 44-stride, 72), leg_b)
    rect(d, (18+stride, 68, 31+stride, 75), LEATHER)
    rect(d, (34-stride, 68, 47-stride, 75), LEATHER)
    # Torso with dimensional highlight
    if jester:
        outlined_polygon(d, [(16, 32+bob), (32, 28+bob), (48, 32+bob), (45, 61), (19, 61)], PURPLE)
        d.polygon([(32, 29+bob), (48, 32+bob), (45, 61), (32, 61)], fill=TEAL)
        d.rectangle((20, 36+bob, 29, 39+bob), fill=PURPLE_HI)
        d.rectangle((35, 36+bob, 44, 39+bob), fill=TEAL_HI)
    else:
        body = TEAL if hero_class == "warden" else "#4e4779"
        hi = TEAL_HI if hero_class == "warden" else "#7d71a8"
        outlined_polygon(d, [(16, 32+bob), (32, 27+bob), (48, 32+bob), (45, 61), (19, 61)], body)
        d.polygon([(21, 34+bob), (31, 31+bob), (31, 56), (22, 57)], fill=hi)
    # Belt and clasp
    d.rectangle((18, 48+bob, 46, 53+bob), fill=INK)
    d.rectangle((28, 48+bob, 36, 55+bob), fill=BRASS)
    d.rectangle((30, 50+bob, 34, 53+bob), fill=BRASS_HI)
    # Head
    draw_face(d, 21, 13+bob, jester=jester)
    if jester:
        # three-tail motley hood
        d.polygon([(18, 16+bob), (8, 2+bob), (27, 9+bob), (32, 0+bob), (36, 10+bob), (56, 3+bob), (45, 20+bob)], fill=INK)
        d.polygon([(20, 14+bob), (11, 5+bob), (28, 11+bob), (32, 3+bob), (36, 12+bob), (52, 6+bob), (43, 18+bob)], fill=PURPLE)
        d.polygon([(33, 4+bob), (36, 12+bob), (52, 6+bob), (43, 18+bob)], fill=TEAL)
        for cx, cy in [(10, 4+bob), (32, 2+bob), (53, 5+bob)]:
            d.ellipse((cx-3, cy-3, cx+3, cy+3), fill=BRASS_HI, outline=INK)
    elif hero_class == "warden":
        d.polygon([(18, 16+bob), (23, 7+bob), (42, 7+bob), (47, 16+bob)], fill=INK)
        d.polygon([(21, 15+bob), (25, 9+bob), (40, 9+bob), (44, 15+bob)], fill="#7b5738")
        d.rectangle((24, 7+bob, 41, 10+bob), fill=BRASS)
    else:
        d.polygon([(17, 17+bob), (24, 3+bob), (41, 3+bob), (48, 17+bob), (43, 22+bob), (21, 22+bob)], fill=INK)
        d.polygon([(20, 16+bob), (26, 6+bob), (39, 6+bob), (45, 16+bob), (41, 19+bob), (23, 19+bob)], fill="#57466f")
        d.rectangle((28, 5+bob, 36, 8+bob), fill=BRASS_HI)
    # Arms and equipment
    arm_y = 35 + bob
    if hero_class == "warden":
        # shield arm
        outlined_polygon(d, [(7, 34+bob), (18, 29+bob), (23, 39+bob), (19, 58), (7, 63), (2, 49)], "#356b80")
        d.polygon([(8, 37+bob), (16, 34+bob), (19, 40+bob), (16, 54), (8, 57), (5, 48)], fill="#5ca6a3")
        d.polygon([(12, 39+bob), (17, 45+bob), (12, 52+bob), (7, 45+bob)], fill=BRASS_HI)
        # sword, extended on attack
        if attacking:
            reach = (10, 18, 24, 18)[phase % 4]
            d.rectangle((45, arm_y, 52+reach, arm_y+4), fill=STEEL_HI, outline=INK)
            d.polygon([(52+reach, arm_y-3), (60+reach, arm_y+2), (52+reach, arm_y+7)], fill=STEEL_HI, outline=INK)
        else:
            d.rectangle((49, 22+bob, 54, 62), fill=STEEL_HI, outline=INK)
            d.polygon([(46, 24+bob), (57, 24+bob), (52, 14+bob)], fill=STEEL_HI, outline=INK)
    else:
        # staff and casting orb
        staff_x = 52 + (6 if attacking else 0)
        d.rectangle((staff_x, 20+bob, staff_x+4, 66), fill=LEATHER_HI, outline=INK)
        orb_r = 8 if attacking else 6
        d.ellipse((staff_x-2-orb_r, 19+bob-orb_r, staff_x-2+orb_r, 19+bob+orb_r), fill=WARD, outline=INK, width=2)
        d.ellipse((staff_x-1-orb_r//2, 18+bob-orb_r//2, staff_x-1+orb_r//2, 18+bob+orb_r//2), fill="#c9fff3")
        d.rectangle((10, 35+bob, 20, 43+bob), fill="#4e4779", outline=INK)
    # subtle rim light
    d.line([(18, 34+bob), (22, 30+bob), (30, 28+bob)], fill="#b6ead2", width=2)
    return im


def sheet(frames, name):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        out.alpha_composite(frame, (i*w, 0))
    out.save(OUT / name, optimize=True)


def draw_goblin_frame(phase: int, attacking: bool) -> Image.Image:
    im = Image.new("RGBA", (48, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bob = (0, 1, 0, -1)[phase % 4]
    stride = (-2, 0, 2, 0)[phase % 4]
    d.ellipse((6, 47, 42, 55), fill=(10, 20, 13, 120))
    rect(d, (13+stride, 36, 22+stride, 50), "#3c342e")
    rect(d, (27-stride, 36, 36-stride, 50), "#3c342e")
    outlined_polygon(d, [(9, 25+bob), (24, 20+bob), (39, 25+bob), (36, 43), (12, 43)], OXBLOOD)
    draw_face(d, 13, 8+bob)
    # green overlay and ears
    d.rectangle((15, 10+bob, 34, 27+bob), fill=GOBLIN)
    d.polygon([(14, 14+bob), (2, 8+bob), (12, 23+bob)], fill=GOBLIN, outline=INK)
    d.polygon([(34, 14+bob), (46, 8+bob), (36, 23+bob)], fill=GOBLIN, outline=INK)
    d.rectangle((18, 16+bob, 22, 19+bob), fill=CANDLE)
    d.rectangle((28, 16+bob, 32, 19+bob), fill=CANDLE)
    d.rectangle((22, 25+bob, 30, 27+bob), fill="#4b2625")
    # club swing
    if attacking:
        angles = [(31, 4, 42, 37), (36, 8, 46, 39), (35, 25, 45, 48), (30, 12, 44, 42)]
        x1, y1, x2, y2 = angles[phase % 4]
        d.line((x1, y1, x2, y2), fill=INK, width=7)
        d.line((x1, y1, x2, y2), fill=LEATHER_HI, width=4)
        d.ellipse((x1-4, y1-4, x1+5, y1+5), fill="#5a4635", outline=INK)
    else:
        d.line((38, 12, 43, 46), fill=INK, width=7)
        d.line((38, 12, 43, 46), fill=LEATHER_HI, width=4)
    d.line((13, 27+bob, 17, 23+bob), fill=GOBLIN_HI, width=2)
    return im


def draw_boss_frame(phase: int) -> Image.Image:
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pulse = (0, 3, 6, 3)[phase % 4]
    d.ellipse((12, 108, 116, 125), fill=(5, 9, 8, 150))
    outlined_polygon(d, [(28, 34), (64, 17), (100, 34), (108, 100), (20, 100)], "#34373d")
    # bell armor shoulders
    outlined_polygon(d, [(16, 43), (35, 34), (42, 94), (12, 101)], "#8f713e")
    outlined_polygon(d, [(93, 34), (112, 43), (116, 101), (86, 94)], "#8f713e")
    d.polygon([(21, 46), (33, 40), (36, 87), (18, 94)], fill=BRASS)
    d.polygon([(95, 40), (107, 46), (110, 94), (92, 87)], fill=BRASS)
    # central bell face
    d.ellipse((37, 30, 91, 86), fill=INK)
    d.ellipse((41, 34, 87, 82), fill=BRASS)
    d.arc((45, 38, 83, 78), 190, 350, fill=BRASS_HI, width=4)
    d.ellipse((51-pulse//2, 45-pulse//2, 77+pulse//2, 71+pulse//2), fill="#7b242f", outline=INK, width=3)
    d.ellipse((57-pulse//3, 51-pulse//3, 71+pulse//3, 65+pulse//3), fill=FIRE)
    d.rectangle((57, 77, 71, 104), fill="#514535", outline=INK)
    d.ellipse((55, 96, 73, 112), fill="#1e2025", outline=INK, width=3)
    # horns and chains
    outlined_polygon(d, [(33, 34), (19, 5), (43, 28)], STEEL)
    outlined_polygon(d, [(95, 34), (109, 5), (85, 28)], STEEL)
    for start, end in [((16, 18), (43, 47)), ((112, 18), (85, 47))]:
        d.line((*start, *end), fill=INK, width=8)
        d.line((*start, *end), fill=STEEL, width=4)
    d.rectangle((26, 99, 48, 114), fill="#292b31", outline=INK, width=3)
    d.rectangle((80, 99, 102, 114), fill="#292b31", outline=INK, width=3)
    return im


def draw_courtyard():
    rng = random.Random(44017)
    im = Image.new("RGB", (640, 360), "#536a52")
    d = ImageDraw.Draw(im)
    tile_w, tile_h = 40, 28
    for row, y in enumerate(range(0, 360, tile_h)):
        offset = -20 if row % 2 else 0
        for x in range(offset, 640, tile_w):
            shade = rng.choice(["#596f56", "#62795d", "#4d624d", "#687f62"])
            d.rectangle((x + 1, y + 1, x + tile_w - 2, y + tile_h - 2), fill=shade)
            d.line((x + 4, y + 4, x + tile_w - 6, y + 4), fill="#849b75", width=2)
            if rng.random() < .20:
                cx, cy = x + rng.randint(8, 32), y + rng.randint(9, 22)
                d.line((cx - 7, cy, cx, cy - 4, cx + 5, cy + 2), fill="#354b3c", width=2)
            if rng.random() < .15:
                d.rectangle((x + 5, y + tile_h - 5, x + rng.randint(18, 35), y + tile_h - 2), fill="#47723e")

    # One clean masonry perimeter instead of repeated decorative frame lines.
    d.rectangle((0, 0, 639, 359), outline="#182a23", width=8)
    d.rectangle((8, 8, 631, 351), outline="#83936b", width=3)
    d.rectangle((12, 12, 627, 347), outline="#31473a", width=3)

    # Upper keep wall with three spawn gates aligned to the three enemy lanes.
    d.rectangle((13, 13, 626, 82), fill="#304238")
    for x in range(15, 625, 52):
        d.rectangle((x + 2, 17, x + 49, 78), fill="#405546", outline="#23332b", width=3)
        d.line((x + 8, 23, x + 43, 23), fill="#637863", width=2)
    for gate_center in (115, 320, 525):
        left, right = gate_center - 42, gate_center + 42
        d.rectangle((left, 27, right, 84), fill="#101b18")
        d.pieslice((left, 3, right, 65), 180, 360, fill="#101b18")
        d.arc((left - 5, 0, right + 5, 73), 180, 360, fill="#a98a4a", width=7)
        d.line((left - 5, 36, left - 5, 83), fill="#a98a4a", width=7)
        d.line((right + 5, 36, right + 5, 83), fill="#a98a4a", width=7)
        for bar_x in range(left + 10, right, 14):
            d.rectangle((bar_x, 26, bar_x + 4, 78), fill="#b78a45")
            d.polygon([(bar_x, 78), (bar_x + 4, 78), (bar_x + 2, 86)], fill="#d9b45d")
        d.rectangle((left - 7, 78, right + 7, 85), fill="#1b2b24", outline="#8f7441", width=2)

    # Aligned stone corner buttresses.
    for left in (13, 587):
        d.rectangle((left, 84, left + 40, 346), fill="#3a5041", outline="#20342a", width=4)
        for y in range(94, 340, 44):
            d.rectangle((left + 5, y, left + 35, y + 34), fill="#465d4b")
            d.line((left + 9, y + 5, left + 31, y + 5), fill="#71836a", width=2)

    center = (320, 225)
    for radius, color, width in [(82, "#265d55", 7), (72, "#55bda5", 3), (39, "#4ba997", 3)]:
        d.ellipse((center[0] - radius, center[1] - radius, center[0] + radius, center[1] + radius), outline=color, width=width)
    d.line((238, 225, 402, 225), fill="#58b8a3", width=3)
    d.line((320, 143, 320, 307), fill="#58b8a3", width=3)
    for angle in range(0, 360, 45):
        x = center[0] + int(math.cos(math.radians(angle)) * 58)
        y = center[1] + int(math.sin(math.radians(angle)) * 58)
        d.polygon([(x, y - 6), (x + 5, y), (x, y + 6), (x - 5, y)], fill=BRASS_HI)

    # Smaller in-world braziers, symmetrically inset and never clipped.
    for bx, by in ((78, 128), (562, 128), (78, 314), (562, 314)):
        d.ellipse((bx - 25, by - 15, bx + 25, by + 15), fill="#755a3e")
        d.rectangle((bx - 10, by - 5, bx + 10, by + 13), fill="#866239", outline=INK, width=3)
        d.rectangle((bx - 14, by + 10, bx + 14, by + 15), fill="#b18448", outline=INK, width=2)
        d.polygon([(bx, by - 7), (bx - 7, by - 22), (bx - 2, by - 19), (bx, by - 33), (bx + 9, by - 18), (bx + 5, by - 7)], fill=FIRE)
        d.polygon([(bx, by - 10), (bx - 3, by - 21), (bx + 4, by - 18)], fill=CANDLE)
    im.save(OUT / "courtyard.png", optimize=True)


def draw_login_dungeon():
    rng = random.Random(20260905)
    im = Image.new("RGB", (960, 600), "#111a17")
    d = ImageDraw.Draw(im)
    # Deep stone hall, authored to sit behind readable parchment panels.
    for row, y in enumerate(range(0, 600, 48)):
        offset = -40 if row % 2 else 0
        for x in range(offset, 960, 80):
            shade = rng.choice(["#26362e", "#2d4035", "#33483a", "#223129"])
            d.rectangle((x + 2, y + 2, x + 77, y + 45), fill=shade, outline="#17251f", width=3)
            d.line((x + 9, y + 9, x + 68, y + 9), fill="#465b49", width=2)
    # Three receding dungeon arches.
    for cx, scale in ((155, 1.0), (480, 1.35), (805, 1.0)):
        width, height = int(150 * scale), int(270 * scale)
        left, top = cx - width // 2, 95 - int((scale - 1) * 80)
        d.rectangle((left, top + width // 2, left + width, top + height), fill="#080e0c")
        d.pieslice((left, top, left + width, top + width), 180, 360, fill="#080e0c")
        d.arc((left - 9, top - 9, left + width + 9, top + width + 9), 180, 360, fill="#7f714b", width=10)
        d.line((left - 9, top + width // 2, left - 9, top + height), fill="#7f714b", width=10)
        d.line((left + width + 9, top + width // 2, left + width + 9, top + height), fill="#7f714b", width=10)
    # Perspective floor path.
    d.polygon([(330, 600), (630, 600), (545, 340), (415, 340)], fill="#394b3e")
    for y in range(370, 600, 42):
        spread = int((y - 340) * .55)
        d.line((415 - spread, y, 545 + spread, y), fill="#5d6d54", width=3)
    # Torch pairs and warm pools.
    for tx, ty in ((82, 175), (878, 175), (270, 300), (690, 300)):
        d.ellipse((tx - 70, ty - 45, tx + 70, ty + 45), fill="#553e27")
        d.rectangle((tx - 8, ty, tx + 8, ty + 70), fill="#74482d", outline=INK, width=3)
        d.polygon([(tx, ty + 5), (tx - 12, ty - 24), (tx - 3, ty - 17), (tx, ty - 43), (tx + 15, ty - 15), (tx + 7, ty + 5)], fill=FIRE)
        d.polygon([(tx, ty), (tx - 5, ty - 20), (tx + 7, ty - 15)], fill=CANDLE)
    # Organic dark vignette blocks, not repeated frame lines.
    for inset, shade in ((0, "#080d0b"), (18, "#101914"), (36, "#16231c")):
        d.rectangle((inset, inset, 960 - inset, 600 - inset), outline=shade, width=18)
    im.save(OUT / "login_dungeon.png", optimize=True)


def draw_static_atlases():
    # Defenses
    atlas = Image.new("RGBA", (240, 80), (0, 0, 0, 0))
    for index, kind in enumerate(("barricade", "ballista", "ward")):
        frame = Image.new("RGBA", (80, 80), (0, 0, 0, 0)); d = ImageDraw.Draw(frame)
        d.ellipse((8, 62, 72, 76), fill=(10, 20, 13, 130))
        if kind == "barricade":
            for y in (22, 42): rect(d, (8, y, 72, y+13), LEATHER_HI)
            for x in (17, 59): rect(d, (x, 15, x+7, 64), STEEL)
            for x in range(12, 72, 15): d.polygon([(x, 22), (x+7, 10), (x+14, 22)], fill=LEATHER_HI, outline=INK)
        elif kind == "ballista":
            rect(d, (13, 50, 67, 65), LEATHER)
            rect(d, (36, 24, 45, 59), BRASS)
            d.line((10, 29, 70, 29), fill=INK, width=8); d.line((10, 29, 70, 29), fill=LEATHER_HI, width=4)
            d.line((16, 16, 64, 42), fill=BRASS_HI, width=3); d.line((64, 16, 16, 42), fill=BRASS_HI, width=3)
            d.polygon([(41, 11), (72, 26), (41, 33)], fill=STEEL_HI, outline=INK)
        else:
            rect(d, (22, 27, 58, 67), STEEL)
            rect(d, (14, 60, 66, 70), BRASS)
            d.ellipse((22, 5, 58, 41), fill=INK)
            d.ellipse((27, 10, 53, 36), fill=WARD)
            d.ellipse((33, 16, 47, 30), fill="#d0fff4")
            d.line((17, 25, 6, 15), fill=WARD, width=4); d.line((63, 25, 74, 15), fill=WARD, width=4)
        atlas.alpha_composite(frame, (index*80, 0))
    atlas.save(OUT / "defenses.png", optimize=True)
    # Relics
    relics = Image.new("RGBA", (384, 48), (0, 0, 0, 0))
    colors = [WARD, FIRE, OXBLOOD, CANDLE, BONE, STEEL, "#9ed8e0", BRASS]
    for i, color in enumerate(colors):
        f = Image.new("RGBA", (48, 48), (0,0,0,0)); d = ImageDraw.Draw(f)
        rect(d, (5,5,42,42), "#183127", outline=BRASS, width=3)
        d.ellipse((12,12,35,35), fill=color, outline=INK, width=3)
        d.polygon([(24,10),(30,22),(24,37),(18,22)], fill="#f7ebbd", outline=INK)
        relics.alpha_composite(f,(i*48,0))
    relics.save(OUT / "relics.png", optimize=True)
    # Slashes
    fx = Image.new("RGBA", (384, 64), (0,0,0,0))
    for i in range(6):
        f=Image.new("RGBA",(64,64),(0,0,0,0)); d=ImageDraw.Draw(f)
        start=210-i*16; end=start+55
        d.arc((5,5,59,59),start,end,fill="#eaffd8",width=5)
        d.arc((9,9,55,55),start+4,end-4,fill=WARD,width=3)
        fx.alpha_composite(f,(i*64,0))
    fx.save(OUT / "effects.png", optimize=True)


def main():
    for name, hero_class, jester in [
        ("warden.png", "warden", False),
        ("arcanist.png", "arcanist", False),
        ("jester_warden.png", "warden", True),
        ("jester_arcanist.png", "arcanist", True),
    ]:
        frames = [draw_hero_frame(hero_class, jester, i, False) for i in range(4)]
        frames += [draw_hero_frame(hero_class, jester, i, True) for i in range(4)]
        sheet(frames, name)
    goblins = [draw_goblin_frame(i, False) for i in range(4)]
    goblins += [draw_goblin_frame(i, True) for i in range(4)]
    sheet(goblins, "ash_goblin.png")
    sheet([draw_boss_frame(i) for i in range(4)], "bell_eater.png")
    draw_courtyard()
    draw_login_dungeon()
    draw_static_atlases()
    print(f"generated Verdant Legend assets in {OUT}")


if __name__ == "__main__":
    main()

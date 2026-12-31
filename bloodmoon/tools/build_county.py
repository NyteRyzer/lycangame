"""Builds the models for the county, the rooms and the tunnels, and the hunter's tools.

    python3 tools/build_county.py

Writes assets/environments/props/*.glb and printed pages in assets/environments/print/. Shares
its materials and shapes with build_props.py. Everything faces +Z and stands on Y = 0.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_props as base  # noqa: E402
from build_props import MATERIALS, PRINT, PROPS, Prop, paper, rot, save_gray, text, tile_noise, wear  # noqa: E402

MATERIALS.update({
    "siding": dict(c=(0.50, 0.49, 0.45), r=0.8, tex="siding.png"),
    "siding_blue": dict(c=(0.16, 0.22, 0.27), r=0.8, tex="siding.png"),
    "siding_red": dict(c=(0.24, 0.045, 0.035), r=0.85, tex="siding.png"),
    "siding_grey": dict(c=(0.22, 0.21, 0.19), r=0.9, tex="siding.png"),
    "shingle": dict(c=(0.075, 0.07, 0.07), r=0.95, tex="shingle.png", two=True),
    "plaster": dict(c=(0.42, 0.39, 0.32), r=0.9, tex="grime.png"),
    "plaster_green": dict(c=(0.17, 0.22, 0.17), r=0.9, tex="grime.png"),
    "concrete": dict(c=(0.30, 0.30, 0.29), r=0.9, tex="../../materials/textures/concrete_basecolor.jpg"),
    "concrete_wet": dict(c=(0.15, 0.155, 0.155), r=0.35, tex="../../materials/textures/concrete_basecolor.jpg", two=True),
    "carpet": dict(c=(0.13, 0.045, 0.04), r=1.0, tex="grime.png"),
    "linen": dict(c=(0.52, 0.50, 0.44), r=0.95, tex="grime.png"),
    "blanket": dict(c=(0.10, 0.14, 0.16), r=1.0, tex="grime.png"),
    "sofa": dict(c=(0.16, 0.10, 0.05), r=0.95, tex="grime.png"),
    "glass_dark": dict(c=(0.012, 0.015, 0.02), r=0.08, m=0.1),
    "window_warm": dict(c=(1, 0.8, 0.5), r=0.4, tex="window_warm.png", glow=(1.0, 0.78, 0.48), power=2.2),
    "window_dim": dict(c=(0.03, 0.035, 0.045), r=0.12, m=0.2),
    "stained": dict(c=(1, 1, 1), r=0.3, tex="stained.png", glow=(1, 1, 1), power=1.3),
    "car_black": dict(c=(0.012, 0.013, 0.015), r=0.16, m=0.35),
    "car_white": dict(c=(0.52, 0.52, 0.50), r=0.25, m=0.1),
    "car_order": dict(c=(0.02, 0.024, 0.026), r=0.3, m=0.4),
    "headlight": dict(c=(1, 0.96, 0.85), r=0.2, glow=(1.0, 0.9, 0.7), power=6),
    "taillight": dict(c=(0.4, 0.01, 0.01), r=0.25, glow=(1.0, 0.03, 0.02), power=2.4),
    "beacon_red": dict(c=(0.5, 0.01, 0.01), r=0.25, glow=(1.0, 0.04, 0.03), power=5),
    "beacon_blue": dict(c=(0.01, 0.03, 0.5), r=0.25, glow=(0.05, 0.15, 1.0), power=5),
    "led_green": dict(c=(0.1, 0.9, 0.3), r=0.3, glow=(0.15, 1.0, 0.35), power=3),
    "led_red": dict(c=(0.9, 0.1, 0.05), r=0.3, glow=(1.0, 0.1, 0.04), power=4),
    "crt": dict(c=(1, 1, 1), r=0.3, tex="crt.png", glow=(0.8, 0.9, 1.0), power=1.6),
    "crt_green": dict(c=(1, 1, 1), r=0.3, tex="crt_green.png", glow=(1, 1, 1), power=1.6),
    "beige": dict(c=(0.42, 0.39, 0.31), r=0.6, tex="grime.png"),
    "gunmetal": dict(c=(0.09, 0.095, 0.10), r=0.32, m=0.85),
    "brass": dict(c=(0.55, 0.38, 0.13), r=0.35, m=0.9),
    "brick": dict(c=(0.55, 0.50, 0.48), r=0.9, tex="../../materials/textures/redbrick_basecolor.jpg"),
    "hay": dict(c=(0.36, 0.27, 0.10), r=1.0, tex="wood.png"),
    "stone": dict(c=(0.25, 0.25, 0.24), r=0.95, tex="../../materials/textures/concrete_basecolor.jpg"),
    "earth": dict(c=(0.055, 0.04, 0.028), r=1.0, tex="grime.png"),
    "bone": dict(c=(0.50, 0.44, 0.32), r=0.7, tex="grime.png"),
    "skin_shed": dict(c=(0.42, 0.33, 0.26), r=0.45, tex="grime.png", two=True),
    "petal": dict(c=(0.16, 0.05, 0.34), r=0.7, two=True),
    "stem": dict(c=(0.06, 0.10, 0.045), r=0.9, two=True),
    "gouge": dict(c=(0.015, 0.012, 0.012), r=0.9, two=True),
    "frost": dict(c=(0.6, 0.68, 0.75), r=0.35, tex="grime.png", two=True),
    "candle": dict(c=(0.7, 0.62, 0.45), r=0.6),
    "flame": dict(c=(1, 0.6, 0.2), r=0.5, glow=(1.0, 0.55, 0.18), power=9),
    "bars": dict(c=(0.13, 0.13, 0.135), r=0.45, m=0.8, tex="grime.png"),
    "sign_town": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_town.png"),
    "sign_store": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_store.png", glow=(1, 0.95, 0.85), power=0.35),
    "sign_radio": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_radio.png", glow=(1, 0.95, 0.85), power=0.35),
    "sign_church": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_church.png"),
    "sign_station": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_station.png"),
    "sign_farm": dict(c=(1, 1, 1), r=0.8, tex="../print/sign_farm.png"),
    "map_board": dict(c=(1, 1, 1), r=0.9, tex="../print/map_board.png"),
    "file_page": dict(c=(1, 1, 1), r=0.9, tex="../print/file_cure.png"),
    "letter_page": dict(c=(1, 1, 1), r=0.9, tex="../print/letters.png"),
})


# ------------------------------------------------------------------ pictures

def pictures():
    n = 512
    rows = np.zeros((n, n))
    y = np.arange(n) / n * 8 % 1
    grain = 0.12 * tile_noise(n, (4, 90), 31) + 0.16 * tile_noise(n, (9, 9), 32)
    rows += (0.80 + 0.12 * y - 0.45 * np.clip((y - 0.93) / 0.07, 0, 1))[:, None] + grain - 0.10
    save_gray(rows, os.path.join(PROPS, "siding.png"))
    rng = np.random.default_rng(5)
    tiles = np.zeros((n, n))
    for r in range(8):
        for c in range(-1, 9):
            x0, shade = int((c + 0.5 * (r % 2)) * 64), rng.uniform(0.6, 1.0)
            tiles[r * 64:r * 64 + 64, max(x0, 0):max(x0 + 62, 0)] = shade
        tiles[r * 64 + 58:r * 64 + 64] *= 0.35
    save_gray(tiles * (0.85 + 0.3 * tile_noise(n, (40, 40), 33)), os.path.join(PROPS, "shingle.png"))
    # A lit window: curtains to the sides, a lamp somewhere behind, bars across.
    x, yy = np.meshgrid(np.linspace(-1, 1, 256), np.linspace(-1, 1, 256))
    glow = np.exp(-((x - 0.2) ** 2 + (yy - 0.25) ** 2) * 1.4)
    curtain = np.clip((np.abs(x) - 0.42) * 5, 0, 1) * (0.6 + 0.3 * np.sin(x * 60))
    light = (0.25 + 0.85 * glow) * (1 - 0.55 * curtain)
    img = np.dstack([light, light * 0.80, light * 0.50])
    img[np.abs(x) < 0.03] = img[np.abs(yy) < 0.03] = 0.03
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(os.path.join(PROPS, "window_warm.png"))
    glass = Image.new("RGB", (128, 256), (8, 8, 12))
    d = ImageDraw.Draw(glass)
    colours = [(150, 30, 26), (24, 52, 130), (196, 140, 40), (26, 96, 60), (90, 34, 110)]
    for i in range(16):
        for j in range(8):
            d.polygon([(j * 16 + 2, i * 16 + 2), (j * 16 + 14, i * 16 + 2 + (i + j) % 3), (j * 16 + 14, i * 16 + 14), (j * 16 + 2, i * 16 + 14)], fill=colours[(i * 3 + j * 5 + (i * j) % 4) % 5])
    d.rectangle((58, 40, 70, 216), fill=(240, 220, 170)), d.rectangle((30, 84, 98, 96), fill=(240, 220, 170))
    glass.save(os.path.join(PROPS, "stained.png"))
    crt = Image.new("RGB", (512, 384), (30, 52, 110))
    d = ImageDraw.Draw(crt)
    d.rectangle((26, 30, 486, 330), fill=(214, 214, 206)), d.rectangle((26, 30, 486, 58), fill=(20, 40, 140))
    text(crt, (40, 45), "ASHFORD COUNTY LIBRARY  -  dial-up", "barlow_condensed_600", 20, (255, 255, 255), "lm")
    for i in range(8):
        d.rectangle((46, 82 + i * 29, 46 + [380, 330, 410, 260, 390, 350, 300, 200][i], 92 + i * 29), fill=(70, 70, 80) if i else (120, 20, 20))
    d.rectangle((0, 356, 512, 384), fill=(186, 186, 178))
    crt.save(os.path.join(PROPS, "crt.png"))
    green = Image.new("RGB", (512, 384), (2, 14, 8))
    for i, line in enumerate(("N. RIDGE MONITORING   02 NOV 2006", "", "ASSET 11   MERCER E.   SIGNAL LOST", "ASSET 14   ----------  TRACKING", "", "LUNAR 98%   FULL IN 3D", "SUPPRESSANT STOCK  LOW", "> _")):
        text(green, (26, 40 + i * 42), line, "special_elite", 27, (70, 240, 130), "lm")
    green.save(os.path.join(PROPS, "crt_green.png"))


def sign(name, size, back, lines, border=None, seed=11, worn=0.10):
    img = Image.new("RGB", size, back)
    if border:
        ImageDraw.Draw(img).rounded_rectangle((10, 10, size[0] - 11, size[1] - 11), 18, outline=border, width=7)
    for words, y, face, points, colour in lines:
        text(img, (size[0] / 2, y), words, face, points, colour)
    wear(img, seed, worn).save(os.path.join(PRINT, name + ".png"))


def printed():
    white, dark = (232, 230, 220), (26, 26, 28)
    sign("sign_town", (900, 420), (18, 78, 52), [("Hollow Creek", 150, "barlow_condensed_600", 150, white), ("POP. 212", 300, "barlow_condensed_600", 96, white)], white)
    sign("sign_store", (1400, 260), (118, 26, 22), [("KETTERING'S", 104, "alfa_slab_one", 128, (240, 226, 190)), ("GENERAL STORE  ·  BAIT  ·  FEED  ·  FILM", 212, "bebas_neue", 56, (240, 226, 190))], (240, 226, 190))
    sign("sign_radio", (1000, 360), (22, 26, 44), [("WHCR 88.7", 130, "alfa_slab_one", 150, (232, 196, 96)), ("THE VOICE OF THE VALLEY", 270, "bebas_neue", 74, white)], (232, 196, 96))
    sign("sign_church", (700, 460), (222, 216, 198), [("ST. BRENDAN'S", 96, "alfa_slab_one", 74, dark), ("SUNDAY 9:30", 196, "bebas_neue", 66, dark), ("ALL SOULS SUPPER NOV 2", 278, "bebas_neue", 58, dark), ("COME BEFORE DARK", 370, "bebas_neue", 72, (134, 22, 30))], dark)
    sign("sign_station", (900, 520), (214, 210, 196), [("NORTH RIDGE", 110, "bebas_neue", 130, dark), ("WEATHER STATION", 226, "bebas_neue", 104, dark), ("NO TRESPASSING", 350, "bebas_neue", 96, (150, 24, 22)), ("SURVEILLANCE IN USE", 446, "bebas_neue", 56, dark)], dark)
    sign("sign_farm", (800, 300), (66, 46, 30), [("PRUITT", 110, "alfa_slab_one", 130, (226, 206, 150)), ("EGGS  -  ROOMS TO LET", 232, "bebas_neue", 70, (226, 206, 150))], None, 14, 0.14)
    ink, red = (30, 28, 30), (140, 24, 28)
    # The county as the Order sees it.
    board = paper((1400, 900), (0.86, 0.84, 0.74), 40)
    d = ImageDraw.Draw(board)
    text(board, (700, 60), "ASHFORD CO.  -  OPERATIONS", "special_elite", 50, ink)
    d.line([(160, 640), (330, 610), (560, 560), (760, 500), (900, 380), (880, 240), (640, 200), (500, 420), (330, 610)], fill=ink, width=5)
    for at, words, colour in (((330, 610), "ASHFORD", ink), ((150, 500), "MILL - FLUME ACCESS", red), ((900, 380), "HOLLOW CREEK", ink), ((1040, 210), "WHCR", ink), ((880, 180), "STATION", ink), ((560, 330), "11 LAST FIX", red)):
        d.ellipse((at[0] - 9, at[1] - 9, at[0] + 9, at[1] + 9), fill=colour)
        text(board, (at[0], at[1] + 34), words, "covered_by_your_grace", 46, colour)
    for r in (60, 66):
        d.ellipse((150 - r * 1.8, 500 - r, 150 + r * 1.8, 500 + r), outline=red, width=4)
    board.save(os.path.join(PRINT, "map_board.png"))

    def typed(name, seed, head, body, scrawl=()):
        page = paper((1100, 1400), (0.90, 0.88, 0.80), seed)
        text(page, (550, 110), head, "special_elite", 46, ink)
        text(page, (110, 190), body, "special_elite", 33, ink, "la", spacing=17)
        for words, at, points, tilt in scrawl:
            text(page, at, words, "covered_by_your_grace", points, red, angle=tilt)
        wear(page, seed, 0.12).save(os.path.join(PRINT, name + ".png"))

    typed("file_cure", 51, "RE: REVERSIBILITY", "NORTH RIDGE  -  EYES ONLY\nMarch 9, 2003\n\n1. Reversal is confirmed in 6 of 6 subjects.\n\n2. Method: blood of the originating animal,\n   taken into a fresh wound, under a full\n   moon. Effective to at least 14 months.\n\n3. The originating animal must be alive\n   when it is taken.\n\n4. Reversed subjects have no further value\n   to the tracking program.\n\n5. Field staff will continue to be told that\n   the condition can not be reversed. This\n   avoids requests.",
          [("they always knew", (700, 1230), 84, 6)])
    typed("file_mercer", 52, "ASSET 11", "NAME      MERCER, Elias J.\nSTATUS    Field agent, to Nov. 2004\n          Tracker, from Dec. 2004\n\nEXPOSED   In the line of duty. Partner was\n          told he had been killed.\n\nREVERSAL  Asked for, 4 times. Denied.\n\n06/2006   Removed collar. Two staff dead.\n08/2006   Sighted, Blackwood flume tunnels.\n09/2006   Suspected in case PRICE, J.\n10/30     ORDER: do not engage. Send his old\n          partner. He will come out for them.",
          [("your partner", (760, 330), 70, -5), ("he scratched you on purpose?", (640, 1180), 70, 4)])
    typed("file_tracker", 53, "TRACKING PROGRAM", "Exposed persons find others of their kind at\nup to nine miles.\n\nThey are to be told the change is final, that\nthe Order alone can keep them safe, and that\nthe suppressant is a treatment.\n\nControl fails in most subjects within two\nyears. See form 12, Retirement.\n\nCURRENT ASSETS          3\nRETIRED TO DATE        31")
    letters = paper((1100, 1400), (0.88, 0.84, 0.72), 54)
    text(letters, (120, 130), "October 11, 1957\n\nMy Lenny,\n\nThey say the line will be up by Christmas and\nthen I can hear you every night on Father's\nset, all the way from Ashford.\n\nI have kept every one of yours. Thirty-one.\nThey are in the tin under the step at the mast\nhouse where nobody will laugh at them.\n\nCome Friday. I will wait up. I'll leave the\nlight on till you do.\n\nYour Ada", "covered_by_your_grace", 58, (36, 40, 84), "la", spacing=16)
    letters.save(os.path.join(PRINT, "letters.png"))
    clip = paper((1100, 1400), (0.84, 0.81, 0.70), 55)
    text(clip, (550, 120), "The Ashford Ledger", "yellowtail", 100, ink)
    text(clip, (550, 206), "SATURDAY, OCTOBER 19, 1957", "special_elite", 32, ink)
    ImageDraw.Draw(clip).line((90, 240, 1010, 240), fill=ink, width=3)
    text(clip, (550, 330), "OPERATOR, 19,\nLOST IN MAST HOUSE FIRE", "alfa_slab_one", 62, ink)
    text(clip, (100, 450), "HOLLOW CREEK - Miss Ada Marsh, who read the\nevening weather for the new radio mast, died\nFriday night when the wooden mast house burned.\n\nShe had stayed late to wait for a caller, her\nfather said. The road was out. Nobody came.\n\nHer remains were not recovered. The county will\nbuild again in brick on the same ground.\n\nThe clocks in the house had stopped at 9:14.", "special_elite", 32, ink, "la", spacing=18)
    wear(clip, 55, 0.12).save(os.path.join(PRINT, "ledger_1957.png"))


# ------------------------------------------------------------------- shapes

def loft(p, material, rings, caps=True):
    """Skins a row of rings, each with the same number of points in the same order."""
    rings = [np.asarray(r, float) for r in rings]
    middle = np.mean([r.mean(0) for r in rings], 0)
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        c = (a.mean(0) + b.mean(0)) / 2
        for i in range(n):
            j = (i + 1) % n
            quad = [a[i], a[j], b[j], b[i]]
            normal = np.cross(quad[1] - quad[0], quad[2] - quad[0])
            if np.linalg.norm(normal) < 1e-9:
                normal = np.cross(quad[2] - quad[0], quad[3] - quad[0])
            if normal @ (np.mean(quad, 0) - c) < 0:
                quad = quad[::-1]
            p.quad(material, *quad)
    if caps:
        for ring in (rings[0], rings[-1]):
            centre = ring.mean(0)
            for i in range(n):
                tri = [centre, ring[i], ring[(i + 1) % n]]
                if np.cross(tri[1] - tri[0], tri[2] - tri[0]) @ (centre - middle) < 0:
                    tri = [tri[0], tri[2], tri[1]]
                p.tri(material, tri)


def car(paint, tall=0.0, beacons=False, plate=True):
    """A mid-eighties saloon, or something higher and squarer. Wheels are a model of their own."""
    p = Prop()
    top = 0.98 + tall * 0.35
    def ring(z, half, low, high, tuck=0.06):
        return [(-half + tuck, low, z), (half - tuck, low, z), (half, low + 0.16, z), (half, high - 0.10, z), (half - tuck, high, z), (-half + tuck, high, z), (-half, high - 0.10, z), (-half, low + 0.16, z)]
    long = 2.42
    loft(p, paint, [ring(-long, 0.80, 0.42, top - 0.10), ring(-long + 0.12, 0.87, 0.30, top - 0.03), ring(-1.2, 0.90, 0.27, top), ring(0.9, 0.90, 0.27, top), ring(1.1, 0.90, 0.27, top - 0.02), ring(long - 0.1, 0.87, 0.30, top - 0.12), ring(long, 0.82, 0.40, top - 0.20)])
    # Glass house
    roof = top + 0.46 + tall * 0.12
    back = -1.75 if tall else -1.35
    def upper(z, half, y):
        return [(-half, top - 0.03, z), (half, top - 0.03, z), (half * 0.82, y, z), (-half * 0.82, y, z)]
    base_ring = [(-0.80, top - 0.02, back - 0.38 * (0.3 if tall else 1)), (0.80, top - 0.02, back - 0.38 * (0.3 if tall else 1)), (0.80, top - 0.02, 0.98), (-0.80, top - 0.02, 0.98)]
    roof_ring = [(-0.62, roof, back), (0.62, roof, back), (0.62, roof, 0.30), (-0.62, roof, 0.30)]
    loft(p, "glass_dark", [base_ring, roof_ring], caps=False)
    p.box(paint, (0, roof + 0.012, (back + 0.30) / 2), (1.30, 0.05, 0.36 - back), 0.02)
    b, r = [np.array(q) for q in base_ring], [np.array(q) for q in roof_ring]
    for i in range(4):
        p.tube(paint, [b[i], r[i]], 0.035, 6)
    for s in (-1, 1):  # door posts, handles, mirrors, sills
        for z in ((-0.25,) if not tall else (-0.3, -1.1)):
            p.tube(paint, [(s * 0.80, top - 0.02, z), (s * 0.63, roof, z - 0.02)], 0.035, 6)
            p.box("chrome", (s * 0.905, top - 0.14, z + 0.18), (0.02, 0.025, 0.14), 0.006)
        p.box("black", (s * 0.96, top + 0.10, 0.72), (0.16, 0.11, 0.07), 0.02)
        p.box("chrome", (s * 0.903, 0.62, -0.1), (0.012, 0.03, 4.0), 0.004)
        for z in (-1.42, 1.42):
            p.tube("black", [(s * 0.80, 0.36, z), (s * 0.908, 0.36, z)], 0.40, 20)
        p.box("headlight", (s * 0.60, top - 0.32, long - 0.012), (0.30, 0.14, 0.05), 0.01)
        p.box("taillight", (s * 0.58, top - 0.26, -long + 0.012), (0.38, 0.13, 0.05), 0.01)
    p.box("black", (0, top - 0.32, long - 0.01), (0.84, 0.15, 0.04), 0.01)
    for i in range(7):
        p.box("chrome", (0, top - 0.385 + i * 0.021, long + 0.012), (0.82, 0.006, 0.012), 0.002)
    for s in (-1, 1):
        p.box("chrome" if not tall else "black", (0, 0.42, s * (long + 0.05)), (1.74, 0.13, 0.12), 0.03)
    if plate:
        p.box("white_paint", (0, 0.57, -long - 0.012), (0.31, 0.15, 0.012), 0.004)
    if beacons:
        p.box("black", (0, roof + 0.07, -0.45), (1.05, 0.06, 0.26), 0.02)
        p.box("beacon_red", (-0.30, roof + 0.14, -0.45), (0.42, 0.10, 0.22), 0.03)
        p.box("beacon_blue", (0.30, roof + 0.14, -0.45), (0.42, 0.10, 0.22), 0.03)
        for s in (-1, 1):
            p.box("green_paint", (s * 0.906, 0.72, -0.1), (0.006, 0.13, 3.4), 0.002)
    return p


def wheel():
    """Turns about X. Origin at the hub."""
    p = Prop()
    p.tube("rubber", [(-0.10, 0, 0), (-0.085, 0, 0), (0.085, 0, 0), (0.10, 0, 0)], [0.27, 0.335, 0.335, 0.27], 22)
    p.tube("chrome", [(-0.105, 0, 0), (0.105, 0, 0)], 0.17, 16)
    for i in range(5):
        a = i * 2 * np.pi / 5
        for s in (-1, 1):
            p.box("black", (s * 0.107, 0.10 * np.cos(a), 0.10 * np.sin(a)), (0.006, 0.05, 0.05), 0.002, rot("x", -np.degrees(a)))
    return p


def camera():
    """Held by its right side. The lens looks along -Z."""
    p = Prop()
    p.box("steel_worn", (0, 0, 0), (0.098, 0.060, 0.026), 0.007)
    p.tube("black", [(-0.014, -0.002, -0.012), (-0.014, -0.002, -0.034)], 0.021, 18)
    p.tube("glass_dark", [(-0.014, -0.002, -0.033), (-0.014, -0.002, -0.0355)], 0.015, 16)
    p.box("headlight", (0.030, 0.017, -0.0135), (0.020, 0.010, 0.004), 0.002)
    p.box("crt", (-0.010, 0, 0.0135), (0.046, 0.034, 0.002), 0.001)
    p.tube("steel", [(0.034, 0.029, 0), (0.034, 0.034, 0)], 0.007, 12)
    return p


def revolver():
    """The grip is at the origin and the barrel points along -Z."""
    p = Prop()
    p.tube("wood_dark", [(0, 0.012, 0.006), (0, -0.030, 0.018), (0, -0.066, 0.034), (0, -0.076, 0.036)], [0.0135, 0.0145, 0.0165, 0.012], 10)
    p.box("gunmetal", (0, 0.043, -0.028), (0.017, 0.050, 0.082), 0.004)
    p.tube("gunmetal", [(0, 0.046, -0.012), (0, 0.046, -0.052)], 0.0195, 14)
    for i in range(6):
        a = i * np.pi / 3
        p.tube("brass", [(0.012 * np.cos(a), 0.046 + 0.012 * np.sin(a), -0.0115), (0.012 * np.cos(a), 0.046 + 0.012 * np.sin(a), -0.0095)], 0.0048, 8)
    p.tube("gunmetal", [(0, 0.056, -0.066), (0, 0.056, -0.185)], 0.0088, 12)
    p.box("gunmetal", (0, 0.045, -0.120), (0.009, 0.014, 0.108), 0.003)
    p.box("gunmetal", (0, 0.069, -0.176), (0.003, 0.010, 0.014), 0.001)
    p.tube("gunmetal", [(0, 0.020, -0.012), (0, 0.004, -0.026), (0, 0.008, -0.046), (0, 0.022, -0.050)], 0.0028, 6)
    p.box("gunmetal", (0, 0.070, 0.012), (0.007, 0.022, 0.010), 0.002, rot("x", 24))
    return p


def jaw_trap(shut):
    p = Prop()
    p.tube("rust", [(0.10 * np.cos(a), 0.018, 0.10 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 15)], 0.008, 6)
    p.box("rust", (0, 0.016, 0), (0.62, 0.02, 0.05), 0.004)
    p.tube("rust", [(0, 0.02, 0), (0, 0.035, 0)], 0.055, 14)
    for s in (-1, 1):
        lift = np.radians(84 if shut else 8)
        arc = []
        for a in np.linspace(0, np.pi, 13):
            out = 0.26 * np.sin(a)
            arc.append(np.array([0.26 * np.cos(a), 0.03 + out * np.sin(lift), s * out * np.cos(lift)]))
        p.tube("rust", arc, 0.011, 7)
        for q in arc[2:-2]:
            inward = np.array([0, 0, -s]) if shut else np.array([0, 1.0, 0])
            p.tube("steel_worn", [q, q + inward * 0.045], [0.009, 0.001], 5, caps=False)
        p.tube("rust", [(s * 0.30, 0.02, -0.05), (s * 0.42, 0.06, 0), (s * 0.30, 0.02, 0.05)], 0.010, 6)
    for i in range(7):
        a = i * 0.8
        p.tube("steel_worn", [(-0.36 - i * 0.05, 0.012, 0.03 * np.sin(a)), (-0.40 - i * 0.05, 0.014, 0.03 * np.sin(a + 0.8))], 0.010, 5)
    return p


def window(p, x, y, z, w, h, lit=False, frame="white_paint", r=np.eye(3)):
    """A window in a wall. (x, y, z) is its middle on the wall, before turning by r."""
    at = lambda *q: r @ np.array(q, float)
    p.page("window_warm" if lit else "window_dim", at(x, y, z + 0.012), w, h, r)
    for dx, dy, sx, sy in ((0, h / 2, w + 0.16, 0.08), (0, -h / 2, w + 0.22, 0.10), (-w / 2, 0, 0.08, h), (w / 2, 0, 0.08, h), (0, 0, 0.035, h), (0, 0, w, 0.035)):
        p.box(frame, at(x + dx, y + dy, z + 0.03), (sx, sy, 0.07), 0.006, r)


def door(p, x, z, paint="green_paint", w=0.95, h=2.05, base_y=0.0, frame="white_paint"):
    p.box(paint, (x, base_y + h / 2, z + 0.02), (w, h, 0.05), 0.006)
    for y0, y1 in ((0.18, 0.85), (1.05, h - 0.18)):
        for dx in (-0.21, 0.21):
            p.box(paint, (x + dx, base_y + (y0 + y1) / 2, z + 0.05), (0.32, y1 - y0, 0.02), 0.012)
    for dx, sx, sy, dy in ((-w / 2 - 0.05, 0.10, h + 0.1, h / 2 + 0.05), (w / 2 + 0.05, 0.10, h + 0.1, h / 2 + 0.05), (0, w + 0.24, 0.12, h + 0.06)):
        p.box(frame, (x + dx, base_y + dy, z + 0.03), (sx, sy, 0.09), 0.008)
    p.tube("brass", [(x + w / 2 - 0.09, base_y + 1.0, z + 0.04), (x + w / 2 - 0.09, base_y + 1.0, z + 0.10)], 0.026, 10)


def gable(p, w, d, wall, rise, material="shingle", over=0.4, gable_wall="siding", along="x", y0=0.0):
    """A pitched roof on walls `wall` high. `along` is the way the ridge runs."""
    if along == "z":
        w, d = d, w
    turn = (lambda q: np.array(q, float)) if along == "x" else (lambda q: np.array((q[2], q[1], -q[0]), float))
    half = d / 2
    drop = rise / half * over
    for s in (-1, 1):
        a = [(-w / 2 - over, wall - drop, s * (half + over)), (w / 2 + over, wall - drop, s * (half + over)), (w / 2 + over, wall + rise, 0), (-w / 2 - over, wall + rise, 0)]
        for lift in (0.10, 0.0):
            q = [turn((x, y + lift + y0, z)) for x, y, z in a]
            p.quad(material, *(q if (s > 0) == (lift > 0) else q[::-1]), uvs=[(0, 0), (w * 0.5, 0), (w * 0.5, np.hypot(half, rise) * 0.5), (0, np.hypot(half, rise) * 0.5)])
        p.box("white_paint", turn((0, wall - drop + 0.05 + y0, s * (half + over))), np.abs(turn((w + 2 * over, 0.14, 0.05))), 0.006)
        end = [turn((s * w / 2, wall + y0, -half)), turn((s * w / 2, wall + y0, half)), turn((s * w / 2, wall + rise + y0, 0))]
        if np.cross(end[1] - end[0], end[2] - end[0]) @ turn((s, 0, 0)) < 0:
            end = end[::-1]
        p.tri(gable_wall, end)


def chimney(p, x, z, low, high):
    p.box("brick", (x, (low + high) / 2, z), (0.62, high - low, 0.62), 0.01)
    p.box("stone", (x, high + 0.04, z), (0.74, 0.10, 0.74), 0.01)


def farmhouse():
    """Two floors and a porch, 9 by 7 metres."""
    p = Prop()
    p.box("stone", (0, 0.2, 0), (9.1, 0.4, 7.1), 0.01)
    p.box("siding", (0, 3.0, 0), (9, 5.2, 7), 0.02)
    gable(p, 9, 7, 5.6, 2.6)
    chimney(p, 3.0, -1.4, 5.4, 9.0)
    door(p, 0, 3.5, "blue_paint", base_y=0.4)
    for x in (-2.9, 2.9):
        window(p, x, 1.75, 3.5, 1.1, 1.45, x < 0)
    for x, lit in ((-2.9, False), (0, False), (2.9, True)):
        window(p, x, 4.35, 3.5, 0.95, 1.35, lit)
    for s in (-1, 1):
        for x in (-1.7, 1.7):
            window(p, x, 1.75, 4.5, 1.0, 1.4, False, r=rot("y", 90 * s))
            window(p, x, 4.35, 4.5, 0.9, 1.3, s > 0 and x > 0, r=rot("y", 90 * s))
    p.box("wood_dark", (0, 0.2, 4.6), (9, 0.4, 2.2), 0.01)
    p.box("wood_dark", (0, 0.1, 5.95), (2.0, 0.2, 0.5), 0.01)
    p.box("shingle", (0, 3.02, 4.65), (9.3, 0.08, 2.5), 0.01, rot("x", 7))
    for x in (-4.3, -1.5, 1.5, 4.3):
        p.box("white_paint", (x, 1.6, 5.55), (0.14, 2.5, 0.14), 0.01)
    for a, b in ((-4.3, -1.5), (1.5, 4.3)):
        p.box("white_paint", ((a + b) / 2, 1.25, 5.55), (b - a, 0.07, 0.06), 0.006)
        for x in np.arange(a + 0.2, b, 0.24):
            p.box("white_paint", (x, 0.82, 5.55), (0.04, 0.82, 0.03), 0.004)
    return p


def cottage(wall, lit, seed):
    """A small house, 7 by 6 metres."""
    p = Prop()
    p.box("stone", (0, 0.12, 0), (7.1, 0.24, 6.1), 0.01)
    p.box(wall, (0, 1.6, 0), (7, 2.8, 6), 0.02)
    gable(p, 7, 6, 3.0, 2.1, gable_wall=wall)
    chimney(p, -2.2 if seed % 2 else 2.2, 0.6, 3.2, 6.0)
    door(p, -0.9, 3.0, ("red_paint", "green_paint", "blue_paint")[seed % 3], base_y=0.2)
    p.box("stone", (-0.9, 0.1, 3.4), (1.5, 0.2, 0.8), 0.01)
    p.box("shingle", (-0.9, 2.62, 3.5), (1.9, 0.06, 1.1), 0.01, rot("x", 12))
    for x, on in ((1.7, lit), (-2.7, False)):
        window(p, x, 1.65, 3.0, 1.1, 1.2, on)
    for s in (-1, 1):
        window(p, 0.6, 1.65, 3.5, 1.0, 1.2, lit and s > 0, r=rot("y", 90 * s))
    window(p, 0, 1.65, 3.0, 1.0, 1.2, False, r=rot("y", 180))
    return p


def store():
    """Kettering's: 11 by 8, a false front, a porch and one petrol pump."""
    p = Prop()
    p.box("stone", (0, 0.15, 0), (11.1, 0.3, 8.1), 0.01)
    p.box("siding_grey", (0, 1.95, 0), (11, 3.5, 8), 0.02)
    p.box("siding_grey", (0, 4.5, 3.9), (11, 2.0, 0.3), 0.02)
    p.box("white_paint", (0, 5.55, 3.92), (11.3, 0.16, 0.45), 0.01)
    p.box("shingle", (0, 4.0, -0.3), (11.2, 0.1, 8.2), 0.01, rot("x", -5))
    p.page("sign_store", (0, 4.55, 4.075), 7.4, 1.37)
    door(p, 0, 4.0, "red_paint", 1.05, 2.1, 0.3)
    for x in (-3.3, 3.3):
        window(p, x, 1.75, 4.0, 2.6, 1.6, True)
    for s in (-1, 1):
        window(p, 0, 2.0, 5.5, 1.0, 1.0, False, r=rot("y", 90 * s))
    p.box("wood_dark", (0, 0.15, 5.1), (11, 0.3, 2.2), 0.01)
    p.box("shingle", (0, 3.35, 5.2), (11.2, 0.08, 2.6), 0.01, rot("x", 8))
    for x in (-5.2, -1.8, 1.8, 5.2):
        p.box("wood", (x, 1.75, 6.1), (0.13, 2.9, 0.13), 0.01)
    return p


def pump():
    p = Prop()
    p.box("concrete", (0, 0.08, 0), (1.3, 0.16, 0.8), 0.02)
    p.box("red_paint", (0, 0.85, 0), (0.62, 1.4, 0.42), 0.04)
    p.box("white_paint", (0, 1.68, 0), (0.66, 0.30, 0.44), 0.06)
    p.box("glass_dark", (0, 1.30, 0.215), (0.42, 0.26, 0.012), 0.004)
    p.tube("rubber", [(0.33, 1.1, 0), (0.46, 0.8, 0.02), (0.44, 0.35, 0.05), (0.36, 0.55, 0.1), (0.33, 1.0, 0.1)], 0.014, 7)
    p.box("steel_worn", (0.35, 1.05, 0.1), (0.05, 0.18, 0.08), 0.01)
    return p


def church():
    """A white frame church, 8 by 14, with a steeple over the door."""
    p = Prop()
    p.box("stone", (0, 0.25, 0), (8.2, 0.5, 14.2), 0.01)
    p.box("siding", (0, 2.7, 0), (8, 4.4, 14), 0.02)
    gable(p, 8, 14, 4.9, 3.6, along="z")
    p.box("siding", (0, 4.7, 7.6), (3.0, 9.0, 2.6), 0.02)
    door(p, 0, 8.9, "red_paint", 1.5, 2.5, 0.5)
    for i in range(3):
        p.box("stone", (0, 0.42 - i * 0.16, 9.3 + i * 0.35), (2.6, 0.16, 0.8), 0.01)
    p.page("stained", (0, 5.2, 8.93), 0.8, 1.6)
    p.box("siding", (0, 10.0, 7.6), (2.3, 1.7, 2.0), 0.02)
    for r in (0, 90, 180, 270):
        turn = rot("y", r)
        for k in range(5):
            p.box("wood_dark", np.array([0, 0, 7.6]) + turn @ np.array([0, 9.6 + k * 0.2, (1.0 if r % 180 == 0 else 1.15)]), (0.9, 0.12, 0.05), 0.004, turn @ rot("x", 35))
    tip = np.array([0, 16.2, 7.6])
    corners = [np.array([sx * 1.35, 10.85, 7.6 + sz * 1.2]) for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
    for a, b in zip(corners, corners[1:] + corners[:1]):
        p.tri("shingle", [a, b, tip])
    p.box("white_paint", (0, 16.8, 7.6), (0.09, 1.3, 0.09), 0.01)
    p.box("white_paint", (0, 17.0, 7.6), (0.7, 0.09, 0.09), 0.01)
    for s in (-1, 1):
        for z in (-4.6, -1.6, 1.6, 4.6):
            r = rot("y", 90 * s)
            p.page("stained", r @ np.array([-s * z, 2.9, 4.012]), 0.9, 2.2, r)
            for dy, sy in ((1.15, 0.1), (-1.15, 0.1)):
                p.box("white_paint", r @ np.array([-s * z, 2.9 + dy, 4.03]), (1.1, sy, 0.08), 0.006, r)
            for dx in (-0.5, 0.5):
                p.box("white_paint", r @ np.array([-s * z + dx, 2.9, 4.03]), (0.08, 2.3, 0.08), 0.006, r)
    return p


def barn():
    """Red, 9 by 13, its big doors open a crack."""
    p = Prop()
    p.box("siding_red", (0, 2.2, 0), (9, 4.4, 13), 0.02)
    gable(p, 9, 13, 4.4, 3.4, "roof_tin", 0.5, "siding_red", "z")
    for s in (-1, 1):
        p.box("siding_red", (s * 1.05, 1.7, 6.58), (2.0, 3.4, 0.08), 0.01)
        for a in (-1, 1):
            p.box("white_paint", (s * 1.05, 1.7, 6.64), (0.12, 3.7, 0.03), 0.004, rot("z", a * 30))
        for y in (0.08, 3.32):
            p.box("white_paint", (s * 1.05, y, 6.64), (2.0, 0.14, 0.03), 0.004)
    p.box("wood_dark", (0, 5.6, 6.53), (1.3, 1.3, 0.05), 0.01)
    p.box("white_paint", (0, 6.3, 6.56), (1.5, 0.12, 0.05), 0.01)
    return p


def silo():
    p = Prop()
    p.tube("steel_worn", [(0, 0, 0), (0, 9, 0)], 1.8, 24)
    for y in np.arange(0.9, 9, 0.9):
        p.tube("steel", [(0, y - 0.03, 0), (0, y + 0.03, 0)], 1.83, 24, caps=False)
    p.tube("steel_worn", [(0, 9, 0), (0, 9.7, 0), (0, 10.2, 0)], [1.8, 1.25, 0.05], 24)
    return p


def radio_house():
    """WHCR: brick, one room, 8 by 6."""
    p = Prop()
    p.box("concrete", (0, 0.1, 0), (8.3, 0.2, 6.3), 0.01)
    p.box("brick", (0, 1.75, 0), (8, 3.3, 6), 0.02)
    p.box("concrete", (0, 3.45, 0), (8.4, 0.18, 6.4), 0.02)
    door(p, 2.4, 3.0, "blue_paint", base_y=0.2)
    window(p, -1.6, 1.9, 3.0, 2.6, 1.1, True)
    for s in (-1, 1):
        window(p, 0, 1.9, 4.0, 1.2, 1.0, False, r=rot("y", 90 * s))
    p.page("sign_radio", (-1.6, 2.98, 3.03), 2.5, 0.9)
    p.box("steel_worn", (2.6, 3.9, -1.2), (1.2, 0.8, 1.0), 0.03)
    return p


def mast():
    """A lattice radio mast, 36 metres, with a red lamp on top."""
    p = Prop()
    legs = [np.array([np.cos(a), 0, np.sin(a)]) * 0.62 for a in (np.pi / 2, np.pi / 2 + 2.0944, np.pi / 2 + 4.1888)]
    p.box("concrete", (0, 0.2, 0), (2.4, 0.4, 2.4), 0.03)
    for leg in legs:
        p.tube("red_paint", [leg + [0, 0.3, 0], leg + [0, 36, 0]], 0.045, 6)
    for i in range(24):
        y = 0.6 + i * 1.5
        for a, b in zip(legs, legs[1:] + legs[:1]):
            paint = "white_paint" if i // 4 % 2 else "red_paint"
            p.tube(paint, [a + [0, y, 0], b + [0, y + 1.4, 0]], 0.018, 4)
            p.tube(paint, [a + [0, y, 0], b + [0, y, 0]], 0.018, 4)
    p.tube("led_red", [(0, 36, 0), (0, 36.35, 0)], 0.16, 12)
    for a in (0.5, 2.6, 4.7):
        for h in (18, 35):
            p.tube("steel_worn", [(0.5 * np.cos(a), h, 0.5 * np.sin(a)), (13 * np.cos(a), 0, 13 * np.sin(a))], 0.012, 4)
    return p


def cabin():
    """Wade Tully's: logs, a tin roof, one window."""
    p = Prop()
    for s in (-1, 1):
        for i in range(10):
            y = 0.18 + i * 0.27
            p.tube("bark", [(-3.2, y, s * 2.4), (3.2, y, s * 2.4)], 0.145, 8)
            p.tube("bark", [(s * 2.95, y + 0.13, -2.65), (s * 2.95, y + 0.13, 2.65)], 0.145, 8)
    p.box("barn", (0, 1.4, 0), (5.8, 2.7, 4.7), 0.01)
    gable(p, 6.2, 5.0, 2.85, 1.7, "roof_tin", 0.5, "barn")
    door(p, 0.9, 2.52, "wood_dark", 0.95, 2.0, 0.05, "wood")
    window(p, -1.5, 1.55, 2.56, 0.9, 0.8, True, "wood")
    p.tube("steel_worn", [(-1.8, 3.4, -0.8), (-1.8, 5.2, -0.8)], 0.11, 10)
    p.box("wood_dark", (0, 0.06, 3.3), (6.0, 0.12, 1.6), 0.01)
    return p


def bunker():
    """The way into the Order's station: a concrete block with a steel door."""
    p = Prop()
    p.box("concrete", (0, 1.7, 0), (10, 3.4, 7), 0.05)
    p.box("concrete", (0, 3.55, 0.3), (10.6, 0.3, 8.0), 0.04)
    p.box("steel_worn", (0, 1.2, 3.52), (1.5, 2.4, 0.10), 0.02)
    for y in (0.4, 1.2, 2.0):
        p.box("steel", (0, y, 3.58), (1.4, 0.08, 0.03), 0.01)
    for dx, sx, sy, dy in ((-0.85, 0.16, 2.6, 1.3), (0.85, 0.16, 2.6, 1.3), (0, 1.9, 0.18, 2.55)):
        p.box("yellow_paint", (dx, dy, 3.54), (sx, sy, 0.14), 0.01)
    p.box("black", (1.25, 1.3, 3.54), (0.16, 0.24, 0.06), 0.01)
    p.box("led_red", (1.25, 1.37, 3.575), (0.03, 0.03, 0.01), 0.003)
    for x in (-3.4, 3.4):
        p.box("black", (x, 2.5, 3.51), (1.6, 0.35, 0.06), 0.01)
        for i in range(6):
            p.box("steel_worn", (x - 0.65 + i * 0.26, 2.5, 3.55), (0.03, 0.35, 0.03), 0.004)
    p.tube("steel_worn", [(-3.6, 3.7, -1.5), (-3.6, 6.6, -1.5)], 0.05, 8)
    p.tube("white_paint", [(-3.6, 6.2, -1.5), (-3.6, 6.35, -1.1)], [0.05, 0.75], 20)
    p.box("steel_worn", (2.6, 4.15, -1.0), (2.2, 0.9, 1.4), 0.04)
    return p


def cave_mouth():
    """An opening in a rock face, for the shapeshifter's nest."""
    p, rng = Prop(), np.random.default_rng(12)
    arch = [(-1.5, 0.0), (-1.55, 1.1), (-1.15, 1.95), (-0.3, 2.35), (0.6, 2.25), (1.3, 1.7), (1.6, 0.9), (1.55, 0.0)]
    outer = [(-5.5, 0.0), (-5.0, 2.6), (-3.2, 4.4), (-0.6, 5.2), (1.6, 5.0), (3.8, 4.0), (5.2, 2.2), (5.6, 0.0)]
    rows = []
    for t in np.linspace(0, 1, 6):
        row = []
        for (ax, ay), (ox, oy) in zip(arch, outer):
            q = np.array([ax + (ox - ax) * t, ay + (oy - ay) * t - (0.3 if ay == 0 else 0), 1.4 - 2.4 * t ** 1.5])
            row.append(q + rng.uniform(-0.22, 0.22, 3) * (1 if 0 < t else 0.4))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a) - 1):
            p.quad("rock", a[i], a[i + 1], b[i + 1], b[i])
    deep = [[np.array([x * (1 - 0.05 * k), y * (1 - 0.06 * k) - (0.3 if y == 0 else 0), 1.4 - 1.3 * k]) + rng.uniform(-0.15, 0.15, 3) * (k > 0) for x, y in arch] for k in range(5)]
    deep[0] = rows[0]
    for a, b in zip(deep, deep[1:]):
        for i in range(len(a) - 1):
            p.quad("rock", a[i], b[i], b[i + 1], a[i + 1])
    last = deep[-1]
    for i in range(1, len(last) - 1):
        p.tri("gouge", [last[0], last[i + 1], last[i]])
    return p


def grave(kind):
    p = Prop()
    if kind == 0:
        p.box("stone", (0, 0.45, 0), (0.62, 0.95, 0.14), 0.05, rot("z", 2))
    elif kind == 1:
        p.box("stone", (0, 0.10, 0), (0.7, 0.2, 0.4), 0.02)
        p.box("stone", (0, 0.75, 0), (0.12, 1.2, 0.12), 0.02, rot("x", -4))
        p.box("stone", (0, 1.0, 0.0), (0.6, 0.12, 0.11), 0.02, rot("x", -4))
    else:  # Ada's, never filled
        p.box("stone", (0, 0.36, 0), (0.55, 0.75, 0.12), 0.04, rot("x", -8))
        p.box("earth", (0, 0.03, 1.1), (0.9, 0.10, 1.9), 0.04)
    return p


def field_fence():
    """Three metres of post and rail along X."""
    p = Prop()
    for x in (0,):
        p.box("wood_dark", (x, 0.55, 0), (0.12, 1.1, 0.12), 0.01)
    for y in (0.38, 0.68, 0.98):
        p.box("wood_dark", (1.5, y, 0.05), (3.0, 0.12, 0.04), 0.006, rot("z", 0.8 * (y - 0.6)))
    return p


def guardrail():
    p = Prop()
    for x in (0.4, 2.4, 3.6):
        p.box("wood_dark", (x, 0.35, 0), (0.15, 0.75, 0.18), 0.01)
    for y, z in ((0.52, 0.12), (0.64, 0.15)):
        p.box("steel_worn", (2, y, z), (4.0, 0.13, 0.03), 0.01)
    return p


def road_bridge():
    """Carries the county road over Hollow Creek: 14 metres along Z, 7 wide."""
    p = Prop()
    p.box("concrete", (0, -0.2, 0), (7.4, 0.4, 14), 0.02)
    for s in (-1, 1):
        p.box("concrete", (s * 3.55, 0.35, 0), (0.3, 0.7, 14), 0.03)
        p.box("steel_worn", (s * 3.55, 0.95, 0), (0.08, 0.08, 14), 0.01)
        for z in np.arange(-6.5, 7, 1.6):
            p.box("steel_worn", (s * 3.55, 0.8, z), (0.07, 0.36, 0.07), 0.01)
        p.box("concrete", (0, -1.9, s * 5.2), (6.6, 3.2, 0.9), 0.04)
    return p


def mailbox():
    p = Prop()
    p.box("wood_dark", (0, 0.5, 0), (0.09, 1.0, 0.09), 0.01)
    p.box("steel_worn", (0, 1.08, 0.05), (0.19, 0.2, 0.48), 0.05)
    p.box("red_paint", (0.105, 1.18, 0.0), (0.01, 0.16, 0.05), 0.002)
    return p


def hay_bale():
    p = Prop()
    p.tube("hay", [(-0.62, 0.68, 0), (-0.55, 0.68, 0), (0.55, 0.68, 0), (0.62, 0.68, 0)], [0.6, 0.68, 0.68, 0.6], 20)
    return p


def dead_tree(seed):
    p, rng = Prop(), np.random.default_rng(seed)

    def limb(at, way, length, r, depth):
        points, w = [np.array(at, float)], np.array(way, float)
        for _ in range(4):
            w = w + rng.uniform(-0.22, 0.22, 3)
            w /= np.linalg.norm(w)
            points.append(points[-1] + w * length / 4)
        p.tube("bark", points, np.linspace(r, r * 0.45, 5), 9 if depth == 0 else 6, caps=False)
        if depth < 3:
            for i in range(3 if depth else 5):
                start = points[2 + i % 3]
                out = w + rng.normal(0, 0.75, 3) + [0, 0.25, 0]
                limb(start, out / np.linalg.norm(out), length * rng.uniform(0.45, 0.62), r * 0.42, depth + 1)
    limb((0, -0.2, 0), (0, 1, 0), 5.2, 0.24, 0)
    return p


def wolfsbane(trampled=False):
    p, rng = Prop(), np.random.default_rng(4)
    for i in range(16):
        a, r = rng.uniform(0, 6.28), rng.uniform(0, 0.42)
        foot = np.array([r * np.cos(a), 0, r * np.sin(a)])
        h = rng.uniform(0.55, 0.95)
        lean = np.array([np.cos(a), 0, np.sin(a)]) * (rng.uniform(0.03, 0.14) if not trampled else 0.75) * h
        tip = foot + lean + [0, h if not trampled else rng.uniform(0.03, 0.15), 0]
        p.tube("stem", [foot, foot + (tip - foot) * 0.6, tip], [0.006, 0.005, 0.003], 5, caps=False)
        for k in range(7):  # hoods up the top of the stem
            at = foot + (tip - foot) * (0.55 + 0.065 * k)
            t = k * 2.4
            side = np.array([np.cos(t), 0.25, np.sin(t)]) * 0.026
            p.tube("petal", [at, at + side * 0.7, at + side * 1.3 + [0, 0.012, 0]], [0.004, 0.015, 0.003], 6, caps=False)
        for k in range(4):
            at = foot + (tip - foot) * (0.12 + 0.11 * k)
            t = rng.uniform(0, 6.28)
            out = np.array([np.cos(t), 0.15, np.sin(t)]) * 0.12
            side = np.array([-np.sin(t), 0, np.cos(t)]) * 0.035
            p.quad("stem", at, at + out * 0.6 - side, at + out, at + out * 0.6 + side)
    if trampled:
        p.box("earth", (0.1, 0.012, 0.05), (0.7, 0.03, 0.55), 0.01, rot("y", 20))
    return p


def claw_marks():
    """Four grooves, to lay on a wall. Two metres high at the top."""
    p = Prop()
    for i in range(4):
        x = -0.12 + i * 0.075
        top = 0.55 - abs(i - 1.4) * 0.07
        path = [np.array([x + 0.10 * t + 0.02 * np.sin(t * 7 + i), top - t * (0.95 - abs(i - 1.5) * 0.09), 0.0]) for t in np.linspace(0, 1, 9)]
        for k, (a, b) in enumerate(zip(path, path[1:])):
            wa, wb = (0.016 * np.sin(np.pi * min((k + j) / 8 * 0.94 + 0.05, 1)) for j in (0, 1))
            p.quad("gouge", a + [-wa, 0, 0], b + [-wb, 0, 0], b + [wb, 0, 0], a + [wa, 0, 0])
    return p


def shed_skin():
    """Something that was a person's outside, folded on itself like wet paper."""
    p, rng = Prop(), np.random.default_rng(6)
    n = 22
    x, z = np.meshgrid(np.linspace(-0.8, 0.8, n), np.linspace(-0.32, 0.32, n // 2))
    y = 0.05 + 0.06 * np.abs(np.sin(x * 9 + z * 5)) + 0.05 * np.abs(np.sin(z * 17 + x * 4)) + rng.uniform(0, 0.015, x.shape)
    edge = np.minimum(1, (1 - np.abs(z) / 0.33) * 5) * np.minimum(1, (0.82 - np.abs(x)) * 9)
    y *= np.clip(edge, 0.1, 1)
    waist = 0.75 + 0.25 * np.cos(x * 4)
    q = np.dstack([x, y, z * waist])
    for i in range(q.shape[0] - 1):
        for j in range(q.shape[1] - 1):
            p.quad("skin_shed", q[i, j], q[i + 1, j], q[i + 1, j + 1], q[i, j + 1])
    return p


# ------------------------------------------------------------------- indoors

def bed():
    p = Prop()
    p.box("wood_dark", (0, 0.55, -1.02), (1.5, 1.1, 0.06), 0.02)
    p.box("wood_dark", (0, 0.22, 0), (1.45, 0.24, 2.0), 0.01)
    p.box("linen", (0, 0.43, 0), (1.4, 0.22, 1.95), 0.06)
    p.box("blanket", (0, 0.50, 0.28), (1.47, 0.14, 1.45), 0.05)
    for x in (-0.36, 0.36):
        p.box("linen", (x, 0.60, -0.76), (0.58, 0.13, 0.36), 0.06, rot("x", -10))
    return p


def cot():
    p = Prop()
    for x in (-0.36, 0.36):
        for z in (-0.9, 0.9):
            p.tube("steel_worn", [(x, 0, z), (x, 0.42, z)], 0.018, 8)
    p.box("steel_worn", (0, 0.40, 0), (0.78, 0.05, 1.9), 0.01)
    p.box("linen", (0, 0.47, 0), (0.74, 0.10, 1.86), 0.04)
    return p


def table(w, d, material="wood"):
    p = Prop()
    p.box(material, (0, 0.745, 0), (w, 0.04, d), 0.01)
    for x in (-w / 2 + 0.07, w / 2 - 0.07):
        for z in (-d / 2 + 0.07, d / 2 - 0.07):
            p.box("wood_dark", (x, 0.36, z), (0.06, 0.73, 0.06), 0.006)
    return p


def chair():
    p = Prop()
    p.box("wood", (0, 0.45, 0), (0.42, 0.035, 0.42), 0.01)
    for x in (-0.18, 0.18):
        p.box("wood_dark", (x, 0.22, 0.18), (0.04, 0.45, 0.04), 0.005)
        p.box("wood_dark", (x, 0.46, -0.19), (0.04, 0.92, 0.04), 0.005)
    for y in (0.62, 0.74, 0.87):
        p.box("wood", (0, y, -0.19), (0.36, 0.06, 0.02), 0.006)
    return p


def dresser():
    p = Prop()
    p.box("wood_dark", (0, 0.45, 0), (1.2, 0.9, 0.48), 0.012)
    for y in (0.2, 0.47, 0.74):
        for x in (-0.29, 0.29):
            p.box("wood", (x, y, 0.245), (0.54, 0.23, 0.02), 0.008)
            p.tube("brass", [(x, y, 0.25), (x, y, 0.28)], 0.016, 8)
    return p


def computer():
    """A beige PC of 2001, on for good."""
    p = Prop()
    p.box("beige", (0, 0.06, -0.05), (0.42, 0.12, 0.42), 0.012)
    p.box("beige", (0, 0.33, -0.05), (0.42, 0.36, 0.38), 0.03)
    p.page("crt", (0, 0.345, 0.142), 0.33, 0.25)
    p.box("beige", (0, 0.018, 0.33), (0.45, 0.025, 0.16), 0.006, rot("x", 4))
    for r in range(4):
        for c in range(12):
            p.box("cream", (-0.19 + c * 0.0345, 0.036 + r * -0.003, 0.28 + r * 0.032), (0.026, 0.008, 0.024), 0.003)
    p.box("beige", (0.32, 0.016, 0.33), (0.06, 0.03, 0.10), 0.012)
    p.box("led_green", (0.17, 0.06, 0.162), (0.008, 0.008, 0.004), 0.001)
    return p


def table_lamp():
    p = Prop()
    p.tube("brass", [(0, 0, 0), (0, 0.02, 0), (0, 0.04, 0), (0, 0.30, 0)], [0.075, 0.07, 0.018, 0.012], 14)
    p.tube("lamp_glow", [(0, 0.27, 0), (0, 0.46, 0)], [0.135, 0.085], 18, caps=False)
    return p


def sofa():
    p = Prop()
    p.box("sofa", (0, 0.24, 0.05), (1.9, 0.30, 0.85), 0.05)
    p.box("sofa", (0, 0.62, -0.32), (1.9, 0.62, 0.22), 0.08, rot("x", -8))
    for x in (-0.95, 0.95):
        p.box("sofa", (x, 0.42, 0.05), (0.2, 0.50, 0.86), 0.07)
    for x in (-0.44, 0.44):
        p.box("sofa", (x, 0.44, 0.10), (0.84, 0.15, 0.68), 0.05)
    return p


def stove():
    p = Prop()
    p.box("black", (0, 0.45, 0), (0.75, 0.9, 0.62), 0.02)
    p.box("gunmetal", (0, 0.92, 0), (0.8, 0.05, 0.66), 0.01)
    p.box("flame", (0, 0.42, 0.312), (0.34, 0.13, 0.01), 0.003)
    p.tube("black", [(0.22, 0.94, -0.18), (0.22, 2.6, -0.18)], 0.07, 12)
    return p


def console():
    """The desk at WHCR: faders, meters, a microphone and a turntable."""
    p = Prop()
    p.box("wood_dark", (0, 0.36, 0), (2.2, 0.72, 0.8), 0.01)
    p.box("steel_worn", (0, 0.76, 0.02), (2.1, 0.08, 0.74), 0.01, rot("x", 6))
    for i in range(12):
        p.box("black", (-0.55 + i * 0.1, 0.80, 0.12), (0.014, 0.006, 0.26), 0.002, rot("x", 6))
        p.box("red_paint" if i % 4 == 0 else "cream", (-0.55 + i * 0.1, 0.815, 0.10 + 0.05 * np.sin(i * 2.1)), (0.034, 0.02, 0.05), 0.005, rot("x", 6))
    p.box("black", (0, 1.02, -0.28), (1.3, 0.34, 0.16), 0.02)
    for x in (-0.42, 0, 0.42):
        p.box("lamp_glow", (x, 1.03, -0.195), (0.32, 0.17, 0.01), 0.004)
        p.box("black", (x + 0.03, 1.02, -0.188), (0.006, 0.13, 0.004), 0.001, rot("z", -28))
    p.box("black", (0.86, 0.84, 0.05), (0.42, 0.06, 0.42), 0.01)
    p.tube("rubber", [(0.84, 0.875, 0.05), (0.84, 0.882, 0.05)], 0.15, 24)
    p.tube("steel", [(-0.8, 0.8, -0.2), (-0.8, 1.15, -0.2), (-0.45, 1.25, 0.1), (-0.35, 1.18, 0.22)], 0.010, 7)
    p.tube("chrome", [(-0.35, 1.20, 0.21), (-0.34, 1.10, 0.25)], [0.026, 0.03], 12)
    return p


def wall_clock():
    """Stopped at fourteen minutes past nine."""
    p = Prop()
    p.tube("black", [(0, 0, 0), (0, 0, 0.05)], 0.17, 24)
    p.tube("cream", [(0, 0, 0.045), (0, 0, 0.054)], 0.15, 24)
    for i in range(12):
        a = i * np.pi / 6
        p.box("black", (0.128 * np.sin(a), 0.128 * np.cos(a), 0.056), (0.008, 0.026, 0.003), 0.001, rot("z", -np.degrees(a)))
    for a, length, w in (((9 + 14 / 60) * 30, 0.08, 0.012), (14 * 6, 0.115, 0.008)):
        t = np.radians(a)
        p.box("black", (length / 2 * np.sin(t), length / 2 * np.cos(t), 0.059), (w, length, 0.003), 0.001, rot("z", -a))
    return p


def cabinet():
    p = Prop()
    p.box("steel_worn", (0, 0.68, 0), (0.48, 1.36, 0.62), 0.01)
    for i in range(4):
        p.box("steel_worn", (0, 0.18 + i * 0.33, 0.315), (0.43, 0.30, 0.02), 0.006)
        p.box("steel", (0, 0.24 + i * 0.33, 0.335), (0.13, 0.02, 0.02), 0.004)
    return p


def monitor_wall():
    p = Prop()
    p.box("gunmetal", (0, 0.4, 0), (2.4, 0.8, 0.8), 0.02)
    p.box("gunmetal", (0, 1.35, -0.25), (2.4, 1.1, 0.35), 0.02)
    for i, x in enumerate((-0.78, 0, 0.78)):
        p.box("black", (x, 1.40, -0.07), (0.68, 0.54, 0.03), 0.01)
        p.page("crt_green", (x, 1.40, -0.05), 0.60, 0.46)
    for i in range(22):
        p.box("led_green" if i % 5 else "led_red", (-1.05 + (i % 11) * 0.21, 0.83 + (i // 11) * 0.05, 0.22), (0.025, 0.012, 0.025), 0.003)
    return p


def cell_bars():
    """Three metres of bars, with nothing left of the lock."""
    p = Prop()
    for i in range(22):
        x = -1.5 + i * 0.143
        if 9 <= i <= 14:
            continue
        p.tube("bars", [(x, 0, 0), (x, 2.7, 0)], 0.016, 8)
    for y in (0.04, 1.35, 2.68):
        for a, b in ((-1.5, -0.24), (0.52, 1.5)) if y < 2 else ((-1.5, 1.5),):
            p.box("bars", ((a + b) / 2, y, 0), (b - a, 0.06, 0.03), 0.004)
    for i, (x, bend) in enumerate(((-0.2, -0.3), (0.05, -0.22), (0.3, 0.2), (0.48, 0.3))):
        p.tube("bars", [(x, 0.05, 0), (x + bend * 0.4, 0.5, 0.18), (x + bend, 0.95, 0.42)], 0.016, 8)
    return p


def board_on_wall(material, w, h):
    p = Prop()
    p.box("wood_dark", (0, 0, 0.012), (w + 0.1, h + 0.1, 0.03), 0.008)
    p.page(material, (0, 0, 0.029), w, h)
    return p


def paper_on_table(material, w, h):
    p = Prop()
    p.page(material, (0, 0.006, 0), w, h, rot("x", -90))
    return p


def pew():
    p = Prop()
    p.box("wood_dark", (0, 0.44, 0), (2.4, 0.05, 0.42), 0.01)
    p.box("wood_dark", (0, 0.75, -0.20), (2.4, 0.62, 0.05), 0.01, rot("x", -8))
    for x in (-1.2, 1.2):
        p.box("wood_dark", (x, 0.5, -0.02), (0.06, 1.0, 0.5), 0.02)
    return p


def counter():
    p = Prop()
    p.box("wood", (0, 0.5, 0), (2.6, 1.0, 0.6), 0.01)
    p.box("wood_dark", (0, 1.02, 0), (2.75, 0.05, 0.72), 0.01)
    p.box("black", (0.8, 1.16, 0), (0.4, 0.24, 0.42), 0.03)
    return p


def candles():
    p = Prop()
    for x, z, h in ((0, 0, 0.18), (0.09, 0.05, 0.12), (-0.07, 0.07, 0.09)):
        p.tube("candle", [(x, 0, z), (x, h, z)], 0.024, 10)
        p.tube("flame", [(x, h + 0.01, z), (x, h + 0.025, z), (x, h + 0.055, z)], [0.004, 0.009, 0.001], 8)
    return p


def tin_box():
    p = Prop()
    p.box("rust", (0, 0.06, 0), (0.30, 0.12, 0.20), 0.012)
    p.box("rust", (0, 0.13, 0), (0.31, 0.03, 0.21), 0.01)
    return p


def bones():
    p, rng = Prop(), np.random.default_rng(3)
    p.tube("bone", [(0, 0.02, 0), (0.02, 0.09, 0), (0.0, 0.17, 0.01), (0, 0.20, 0.02)], [0.045, 0.085, 0.08, 0.02], 12)
    for i in range(8):
        a, x, z = rng.uniform(0, 3.1), rng.uniform(-0.3, 0.45), rng.uniform(-0.2, 0.3)
        way = np.array([np.cos(a), 0, np.sin(a)]) * rng.uniform(0.09, 0.2)
        at = np.array([x, 0.025, z])
        p.tube("bone", [at - way, at - way * 0.8, at + way * 0.8, at + way], [0.022, 0.012, 0.012, 0.022], 7)
    return p


def flume(kind):
    """The timber company's tunnels: a round brick bore three metres across, with a ledge."""
    p = Prop()
    n = 18
    ring = lambda z, r=1.9: [np.array([r * np.cos(a), 1.35 + r * np.sin(a), z]) for a in np.linspace(-0.62, np.pi + 0.62, n)]
    if kind == "straight":
        for z0, z1 in ((-3, -1), (-1, 1), (1, 3)):
            a, b = ring(z0), ring(z1)
            for i in range(n - 1):
                p.quad("concrete_wet", a[i], a[i + 1], b[i + 1], b[i])
        for z in (-3, 0):
            rib = ring(z + 0.15, 1.88)
            p.tube("rust", rib, 0.07, 6, caps=False)
        p.box("concrete_wet", (0, 0.12, 0), (3.2, 0.24, 6), 0.01)
        p.tube("rust", [(1.55, 2.1, -3), (1.55, 2.1, 3)], 0.09, 10, caps=False)
    else:  # an end wall with the grate still in it
        a = ring(0)
        middle = np.array([0, 1.35, 0])
        for i in range(n - 1):
            p.tri("concrete_wet", [middle, a[i], a[i + 1]])
        for x in np.arange(-1.4, 1.5, 0.28):
            p.tube("rust", [(x, 0.2, 0.06), (x, 2.9, 0.06)], 0.025, 6)
    return p


def pillar():
    p = Prop()
    p.box("concrete_wet", (0, 0.3, 0), (1.3, 0.6, 1.3), 0.05)
    p.box("concrete_wet", (0, 3.0, 0), (0.95, 5.4, 0.95), 0.06)
    p.box("concrete_wet", (0, 5.7, 0), (1.5, 0.6, 1.5), 0.05)
    return p


def sluice_wheel():
    p = Prop()
    p.tube("rust", [(0, 0, 0), (0, 1.0, 0)], 0.05, 10)
    circle = [np.array([0.34 * np.cos(a), 1.02, 0.34 * np.sin(a)]) for a in np.linspace(0, 2 * np.pi, 19)]
    p.tube("red_paint", circle, 0.022, 7, caps=False)
    for a in np.arange(0, np.pi, np.pi / 3):
        p.tube("red_paint", [(-0.34 * np.cos(a), 1.02, -0.34 * np.sin(a)), (0.34 * np.cos(a), 1.02, 0.34 * np.sin(a))], 0.016, 6)
    return p


def main():
    base.textures()
    pictures()
    printed()
    props = {
        "car_black": car("car_black"), "car_sheriff": car("car_white", beacons=True), "car_order": car("car_order", 0.9), "wheel": wheel(),
        "camera": camera(), "revolver": revolver(), "jaw_trap_open": jaw_trap(False), "jaw_trap_shut": jaw_trap(True),
        "farmhouse": farmhouse(), "cottage_a": cottage("siding_blue", True, 1), "cottage_b": cottage("siding", False, 2), "cottage_c": cottage("siding_grey", False, 3),
        "store": store(), "pump": pump(), "church": church(), "barn": barn(), "silo": silo(), "radio_house": radio_house(), "mast": mast(), "cabin": cabin(), "bunker": bunker(), "cave_mouth": cave_mouth(),
        "grave_a": grave(0), "grave_b": grave(1), "grave_ada": grave(2), "field_fence": field_fence(), "guardrail": guardrail(), "road_bridge": road_bridge(), "mailbox": mailbox(), "hay_bale": hay_bale(),
        "dead_tree_a": dead_tree(1), "dead_tree_b": dead_tree(2), "wolfsbane": wolfsbane(), "wolfsbane_trampled": wolfsbane(True), "claw_marks": claw_marks(), "shed_skin": shed_skin(),
        "town_sign": base.signpost("sign_town", 1.8, 0.84, 1.1, (-0.7, 0.7)), "church_sign": base.signpost("sign_church", 1.4, 0.92, 0.7, (-0.6, 0.6)), "station_sign": base.signpost("sign_station", 1.5, 0.87, 0.9, (-0.6, 0.6)), "farm_sign": base.signpost("sign_farm", 1.6, 0.6, 1.0, (-0.6, 0.6)),
        "bed": bed(), "cot": cot(), "table": table(1.4, 0.8), "nightstand": table(0.5, 0.45, "wood_dark"), "chair": chair(), "dresser": dresser(), "computer": computer(), "table_lamp": table_lamp(), "sofa": sofa(), "stove": stove(),
        "console": console(), "wall_clock": wall_clock(), "cabinet": cabinet(), "monitor_wall": monitor_wall(), "cell_bars": cell_bars(), "map_board": board_on_wall("map_board", 2.1, 1.35), "file_page": paper_on_table("file_page", 0.21, 0.27), "letter_page": paper_on_table("letter_page", 0.18, 0.23),
        "pew": pew(), "counter": counter(), "candles": candles(), "tin_box": tin_box(), "bones": bones(),
        "flume_straight": flume("straight"), "flume_end": flume("end"), "pillar": pillar(), "sluice_wheel": sluice_wheel(),
    }
    for name, prop in props.items():
        print(f"{name:19} {prop.save(name)} triangles")


if __name__ == "__main__":
    main()

"""Builds the props added for version 1.0. Same way as build_props.py, which has the basics.

    python3 tools/build_more.py [name ...]
"""
import sys

import numpy as np

import build_county
from build_props import MATERIALS, Prop, rot

MATERIALS.update({
    "car_tan": dict(c=(0.34, 0.27, 0.18), r=0.3, m=0.2),
    "car_teal": dict(c=(0.03, 0.14, 0.15), r=0.22, m=0.3),
    "hide": dict(c=(0.24, 0.15, 0.085), r=0.95, tex="grime.png"),
    "bone_old": dict(c=(0.58, 0.52, 0.40), r=0.7),
    "meat": dict(c=(0.20, 0.018, 0.015), r=0.35),
    "blood_wet": dict(c=(0.07, 0.004, 0.005), r=0.12),
    "ice": dict(c=(0.50, 0.66, 0.74), r=0.12, a=0.72),
    "blood_glass": dict(c=(0.16, 0.006, 0.008), r=0.15),
    "wool": dict(c=(0.42, 0.012, 0.02), r=0.95),
    "bottle_glass": dict(c=(0.16, 0.24, 0.17), r=0.1, a=0.45),
    "jar_dark": dict(c=(0.05, 0.03, 0.03), r=0.15),
    "jar_gold": dict(c=(0.42, 0.22, 0.04), r=0.15),
    "jar_red": dict(c=(0.24, 0.03, 0.03), r=0.15),
    "sign_bank": dict(c=(1, 1, 1), r=0.6, tex="../print/sign_bank.png"),
    "sign_mill": dict(c=(1, 1, 1), r=0.8, tex="../print/sign_mill.png"),
    "page_bounties": dict(c=(1, 1, 1), r=0.9, tex="../print/bounties.png"),
})


def hatchet():
    """Origin is where the palm holds it; the haft is Y with the head up, the edge faces +Z."""
    p = Prop()
    p.tube("wood", [(0, -0.12, 0.012), (0, -0.07, 0.002), (0, 0.10, 0.0), (0, 0.27, 0.004)], [0.019, 0.0145, 0.015, 0.016], 10)
    back = [(-0.015, 0.215, -0.032), (0.015, 0.215, -0.032), (0.015, 0.268, -0.032), (-0.015, 0.268, -0.032)]
    eye = [(-0.018, 0.212, 0.026), (0.018, 0.212, 0.026), (0.018, 0.272, 0.026), (-0.018, 0.272, 0.026)]
    edge = [(-0.0015, 0.180, 0.100), (0.0015, 0.180, 0.100), (0.0015, 0.282, 0.100), (-0.0015, 0.282, 0.100)]
    p.quad("steel_worn", *[back[i] for i in (1, 0, 3, 2)])
    for a, b, paint in ((back, eye, "steel_worn"), (eye, edge, "steel")):
        for i in range(4):
            j = (i + 1) % 4
            p.quad(paint, a[i], a[j], b[j], b[i])
    p.quad("steel", *edge)
    return p


def stake():
    """Held in the middle, the point down -Y."""
    p = Prop()
    p.tube("wood", [(0, 0.15, 0), (0, 0.02, 0.003), (0, -0.13, 0), (0, -0.24, 0)], [0.018, 0.0195, 0.016, 0.001], 9)
    p.tube("wood_dark", [(0, 0.152, 0), (0, 0.149, 0)], 0.0165, 9)
    return p


def sawn_off():
    """The grip is at the origin and the barrels point along -Z, as the revolver's does."""
    p = Prop()
    for x in (-0.0135, 0.0135):
        p.tube("gunmetal", [(x, 0.052, -0.03), (x, 0.052, -0.37)], 0.0128, 12)
        p.tube("black", [(x, 0.052, -0.3695), (x, 0.052, -0.3705)], 0.0095, 12)
    p.box("gunmetal", (0, 0.040, -0.035), (0.046, 0.052, 0.11), 0.005)
    p.box("wood_dark", (0, 0.030, -0.17), (0.044, 0.026, 0.15), 0.010)
    p.tube("wood_dark", [(0, 0.032, 0.012), (0, 0.004, 0.030), (0, -0.045, 0.048), (0, -0.075, 0.052)], [0.020, 0.0185, 0.019, 0.013], 10)
    p.tube("gunmetal", [(0, 0.018, -0.014), (0, -0.002, -0.028), (0, 0.000, -0.052), (0, 0.016, -0.058)], 0.0028, 6)
    for x in (-0.012, 0.012):
        p.box("gunmetal", (x, 0.073, 0.012), (0.006, 0.018, 0.010), 0.002, rot("x", 28))
    return p


def hawthorn():
    """A hedge tree, all elbows and thorns, with the last of its berries on."""
    p, rng = Prop(), np.random.default_rng(17)

    def grow(at, way, r, length, depth):
        points = [at]
        for _ in range(3):
            way = way + rng.normal(0, 0.28, 3) * (0.5 if depth == 0 else 1)
            way /= np.linalg.norm(way)
            points.append(points[-1] + way * length / 3)
        p.tube("bark", points, [r, r * 0.86, r * 0.72, r * 0.55], 6 if depth < 2 else 4, caps=False)
        if depth:
            for _ in range(3):
                q, out = points[1 + rng.integers(3)], rng.normal(0, 1, 3)
                out /= np.linalg.norm(out)
                p.tube("bark", [q, q + out * 0.07], [0.006, 0.001], 4, caps=False)
        if depth == 3:
            for _ in range(2):
                q = points[-1] + rng.normal(0, 0.03, 3)
                p.tube("red_paint", [q - [0, 0.012, 0], q, q + [0, 0.012, 0]], [0.004, 0.014, 0.004], 5, caps=False)
            return
        for _ in range(3 if depth else 5):
            turn = rng.normal(0, 0.75, 3) + way * 0.9 + [0, 0.15, 0]
            grow(points[1 + rng.integers(3)] if depth else points[-1 - rng.integers(2)], turn / np.linalg.norm(turn), r * 0.5, length * 0.72, depth + 1)

    grow(np.zeros(3), np.array([0.15, 1.0, 0.05]), 0.085, 0.9, 0)
    return p


def scrap_iron():
    """Hinges, a strap and a handful of cut nails."""
    p, rng = Prop(), np.random.default_rng(3)
    p.box("rust", (0, 0.02, 0), (0.42, 0.012, 0.05), 0.004, rot("y", 20))
    p.box("rust", (0.05, 0.035, 0.02), (0.36, 0.012, 0.045), 0.004, rot("y", -34))
    for x in (-0.12, 0.14):
        p.box("rust", (x, 0.03, 0.12), (0.10, 0.01, 0.12), 0.003, rot("y", x * 200))
        p.tube("rust", [(x, 0.045, 0.06), (x, 0.045, 0.18)], 0.011, 7)
    for _ in range(16):
        at, a = rng.uniform(-0.16, 0.16, 2), rng.uniform(0, 3.14)
        p.box("rust", (at[0], 0.055 + rng.uniform(0, 0.02), at[1]), (0.085, 0.008, 0.007), 0.002, rot("y", np.degrees(a)))
    return p


# ------------------------------------------------------------------ Room 6

def workbench():
    """A plank top on trestles, a vice, and a board of tools above it. Stands against a wall at -Z."""
    p = Prop()
    for i in range(3):
        p.box("wood", (0, 0.86, -0.20 + i * 0.20), (1.5, 0.05, 0.19), 0.006)
    for x in (-0.62, 0.62):
        for z in (-0.24, 0.24):
            p.box("wood_dark", (x, 0.42, z), (0.08, 0.84, 0.08), 0.006)
        p.box("wood_dark", (x, 0.22, 0), (0.06, 0.09, 0.44), 0.005)
    p.box("wood_dark", (0, 0.20, 0.0), (1.3, 0.03, 0.40), 0.005)
    p.box("gunmetal", (-0.52, 0.94, 0.22), (0.12, 0.11, 0.10), 0.01)
    p.box("gunmetal", (-0.52, 0.95, 0.33), (0.13, 0.09, 0.03), 0.006)
    p.tube("steel", [(-0.52, 0.92, 0.34), (-0.52, 0.92, 0.44)], 0.011, 8)
    p.tube("steel", [(-0.60, 0.92, 0.43), (-0.44, 0.92, 0.43)], 0.006, 6)
    p.box("wood", (0, 1.55, -0.30), (1.4, 0.75, 0.025), 0.004)
    for x, l in ((-0.55, 0.30), (-0.42, 0.26), (-0.30, 0.22)):  # files and drivers
        p.tube("red_paint" if x < -0.5 else "wood_dark", [(x, 1.80, -0.27), (x, 1.70, -0.27)], 0.016, 8)
        p.tube("steel", [(x, 1.70, -0.27), (x, 1.70 - l * 0.7, -0.27)], 0.006, 6)
    p.tube("wood", [(0.0, 1.82, -0.27), (0.0, 1.48, -0.27)], 0.015, 8)  # a hammer
    p.box("gunmetal", (0.0, 1.82, -0.27), (0.13, 0.045, 0.04), 0.006)
    p.quad("steel", (0.20, 1.44, -0.275), (0.60, 1.52, -0.275), (0.60, 1.56, -0.275), (0.20, 1.62, -0.275))  # a saw
    p.box("wood_dark", (0.17, 1.53, -0.27), (0.10, 0.15, 0.022), 0.01)
    p.box("rust", (0.35, 0.93, -0.12), (0.30, 0.09, 0.18), 0.01)
    p.box("cardboard", (0.52, 0.91, 0.14), (0.18, 0.05, 0.13), 0.004, rot("y", 14))
    return p


def window_box():
    p, rng = Prop(), np.random.default_rng(8)
    p.box("wood_dark", (0, 0.09, 0), (1.0, 0.18, 0.22), 0.006)
    p.box("earth", (0, 0.175, 0), (0.94, 0.03, 0.17), 0.004)
    for i in range(9):
        foot = np.array([-0.40 + i * 0.10, 0.17, rng.uniform(-0.05, 0.05)])
        h = rng.uniform(0.22, 0.36)
        tip = foot + [rng.uniform(-0.03, 0.03), h, rng.uniform(-0.02, 0.03)]
        p.tube("stem", [foot, tip], [0.005, 0.003], 5, caps=False)
        for k in range(5):
            at = foot + (tip - foot) * (0.5 + 0.11 * k)
            side = np.array([np.cos(k * 2.4), 0.2, np.sin(k * 2.4)]) * 0.022
            p.tube("petal", [at, at + side * 0.7, at + side * 1.3 + [0, 0.01, 0]], [0.004, 0.013, 0.003], 6, caps=False)
        for k in range(3):
            at, t = foot + (tip - foot) * (0.1 + 0.13 * k), rng.uniform(0, 6.28)
            out, side = np.array([np.cos(t), 0.2, np.sin(t)]) * 0.08, np.array([-np.sin(t), 0, np.cos(t)]) * 0.022
            p.quad("stem", at, at + out * 0.6 - side, at + out, at + out * 0.6 + side)
    return p


def bolts():
    """Three bolts for the inside of a door, its face at z 0, the jamb at +X."""
    p = Prop()
    for y in (0.35, 1.25, 1.85):
        p.box("gunmetal", (0.06, y, 0.006), (0.24, 0.075, 0.012), 0.003)
        p.tube("steel", [(-0.05, y, 0.028), (0.26, y, 0.028)], 0.013, 10)
        p.tube("steel", [(0.02, y, 0.028), (0.02, y + 0.03, 0.062)], 0.007, 6)
        for x in (-0.03, 0.14):
            p.box("gunmetal", (x, y, 0.024), (0.03, 0.05, 0.040), 0.006)
        p.box("gunmetal", (0.25, y, 0.022), (0.05, 0.085, 0.044), 0.005)
    return p


def scanner():
    p = Prop()
    p.box("black", (0, 0.055, 0), (0.30, 0.10, 0.20), 0.01)
    p.box("gunmetal", (0, 0.055, 0.101), (0.28, 0.08, 0.006), 0.002)
    for i in range(6):
        p.box("led_red" if i == 3 else "glass_dark", (-0.10 + i * 0.026, 0.078, 0.106), (0.014, 0.008, 0.004), 0.001)
    for x in (0.08, 0.115):
        p.tube("black", [(x, 0.045, 0.104), (x, 0.045, 0.122)], 0.013, 12)
    for i in range(7):
        p.box("black", (-0.09, 0.028 + i * 0.006, 0.105), (0.08, 0.002, 0.003), 0.0005)
    p.tube("chrome", [(0.12, 0.10, -0.08), (0.17, 0.56, -0.13)], [0.004, 0.002], 6)
    return p


# --------------------------------------------------------------- the ice house

def punch_clock():
    """Hangs on a wall at z 0, two racks of cards beside it."""
    p = Prop()
    p.box("wood_dark", (0, 0, 0.09), (0.40, 0.62, 0.18), 0.02)
    p.tube("cream", [(0, 0.14, 0.18), (0, 0.14, 0.192)], 0.135, 28)
    p.tube("brass", [(0, 0.14, 0.178), (0, 0.14, 0.186)], 0.15, 28)
    for i in range(12):
        a = i * np.pi / 6
        p.box("black", (0.115 * np.sin(a), 0.14 + 0.115 * np.cos(a), 0.193), (0.006, 0.022 if i % 3 == 0 else 0.012, 0.002), 0.0005, rot("z", -np.degrees(a)))
    p.box("black", (-0.028, 0.155, 0.195), (0.010, 0.075, 0.003), 0.001, rot("z", 62))
    p.box("black", (0.0, 0.195, 0.197), (0.007, 0.11, 0.003), 0.001, rot("z", 0))
    p.box("gunmetal", (0, -0.15, 0.185), (0.26, 0.10, 0.03), 0.006)
    p.box("black", (0, -0.13, 0.202), (0.13, 0.008, 0.004), 0.001)
    p.tube("steel", [(0.20, -0.14, 0.10), (0.27, -0.14, 0.13), (0.27, -0.24, 0.13)], 0.010, 8)
    for s in (-1, 1):
        p.box("green_paint", (s * 0.52, 0, 0.02), (0.34, 0.90, 0.04), 0.006)
        for i in range(12):
            y = 0.38 - i * 0.068
            p.box("green_paint", (s * 0.52, y - 0.02, 0.05), (0.30, 0.03, 0.03), 0.003)
            if (i * 5 + (s > 0) * 3) % 7 < (2 if s < 0 else 5):
                p.box("cream", (s * 0.52, y + 0.018, 0.046), (0.20, 0.07, 0.004), 0.001)
    return p


def lockers(open_one=False):
    """Three tall steel lockers, backs at -Z. The middle one can be standing open, with a bed of sacking in it."""
    p = Prop()
    for i, x in enumerate((-0.62, 0, 0.62)):
        if open_one and i == 1:
            p.box("black", (x, 1.05, -0.28), (0.58, 2.1, 0.02), 0.002)
            for s in (-1, 1):
                p.box("green_paint", (x + s * 0.295, 1.05, 0), (0.02, 2.1, 0.60), 0.003)
            p.box("green_paint", (x, 2.09, 0), (0.60, 0.02, 0.60), 0.003)
            p.box("bag", (x, 0.06, 0), (0.54, 0.12, 0.54), 0.03)
            p.box("blanket", (x, 1.2, -0.24), (0.50, 1.5, 0.05), 0.02)
            p.box("green_paint", (x + 0.30 + 0.28, 1.05, 0.33), (0.58, 2.08, 0.02), 0.003)
            continue
        p.box("green_paint", (x, 1.05, 0), (0.60, 2.1, 0.60), 0.006)
        p.box("green_paint", (x, 1.05, 0.305), (0.55, 2.02, 0.02), 0.005)
        for k in range(5):
            p.box("black", (x, 1.80 - k * 0.035, 0.317), (0.30, 0.010, 0.004), 0.001)
        p.box("steel", (x + 0.21, 1.05, 0.325), (0.03, 0.14, 0.02), 0.004)
        p.box("cream", (x, 1.60, 0.317), (0.16, 0.05, 0.003), 0.001)
    return p


def ice_block():
    p = Prop()
    p.box("ice", (0, 0.28, 0), (0.56, 0.56, 1.1), 0.03)
    return p


def ice_rail():
    """Four metres of overhead rail along X with tongs hanging from it. The origin is on the ceiling."""
    p = Prop()
    p.box("gunmetal", (0, -0.32, 0), (4.0, 0.10, 0.07), 0.006)
    for x in (-1.8, 0, 1.8):
        p.box("gunmetal", (x, -0.15, 0), (0.05, 0.30, 0.05), 0.004)
    for x in (-1.2, 0.5, 1.45):
        p.tube("steel", [(x, -0.37, 0), (x, -0.70, 0)], 0.010, 7)
        for s in (-1, 1):
            p.tube("rust", [(x, -0.70, 0), (x + s * 0.17, -0.88, 0), (x + s * 0.20, -1.06, 0), (x + s * 0.08, -1.20, 0)], [0.013, 0.013, 0.012, 0.003], 7)
    return p


def blood_crate():
    """A milk crate, and it isn't milk."""
    p = Prop()
    for y in (0.03, 0.15, 0.27):
        for z in (-0.19, 0.19):
            p.box("wood", (0, y, z), (0.50, 0.07, 0.02), 0.003)
        for x in (-0.24, 0.24):
            p.box("wood", (x, y, 0), (0.02, 0.07, 0.38), 0.003)
    p.box("wood", (0, 0.01, 0), (0.48, 0.02, 0.38), 0.003)
    for i in range(4):
        for k in range(3):
            x, z = -0.17 + i * 0.113, -0.12 + k * 0.12
            p.tube("blood_glass", [(x, 0.03, z), (x, 0.24, z), (x, 0.30, z), (x, 0.36, z)], [0.045, 0.045, 0.020, 0.018], 10)
            p.tube("cream", [(x, 0.36, z), (x, 0.375, z)], 0.022, 10)
    return p


def mirror(painted=True):
    """A washroom mirror over a basin, against a wall at z 0."""
    p = Prop()
    p.box("steel_worn", (0, 1.55, 0.012), (0.62, 0.82, 0.024), 0.004)
    p.box("black" if painted else "glass_dark", (0, 1.55, 0.026), (0.56, 0.76, 0.004), 0.001)
    if painted:
        for i in range(7):  # the brush marks, and one scraped corner
            p.box("gunmetal", (-0.22 + i * 0.074, 1.55 + 0.03 * np.sin(i * 2.0), 0.0285), (0.05, 0.70, 0.002), 0.0005, rot("z", 3 * np.sin(i)))
        p.box("chrome", (0.20, 1.24, 0.030), (0.10, 0.07, 0.002), 0.0005, rot("z", 12))
    p.box("white_paint", (0, 0.84, 0.22), (0.55, 0.16, 0.44), 0.03)
    p.box("plaster", (0, 0.922, 0.23), (0.42, 0.01, 0.30), 0.004)
    p.tube("chrome", [(0, 0.92, 0.05), (0, 1.04, 0.06), (0, 1.03, 0.17)], 0.012, 8)
    p.tube("steel_worn", [(0, 0.76, 0.15), (0, 0.35, 0.15), (0, 0.35, 0.0)], 0.022, 8)
    return p


# ------------------------------------------------------------- Old Mill District

def rail_track():
    """Six metres of track along Z, the rails standing on the ground at y 0."""
    p = Prop()
    for i in range(9):
        p.box("wood_dark", (0, 0.03, -2.68 + i * 0.67), (2.3, 0.10, 0.22), 0.01, rot("y", 1.5 * np.sin(i * 2.7)))
    for x in (-0.72, 0.72):
        p.box("rust", (x, 0.10, 0), (0.12, 0.03, 6.0), 0.004)
        p.box("rust", (x, 0.15, 0), (0.025, 0.09, 6.0), 0.003)
        p.box("steel_worn", (x, 0.205, 0), (0.065, 0.035, 6.0), 0.006)
    return p


def boxcar():
    """A wooden goods wagon eight metres long, along Z, its near door open a little."""
    p = Prop()
    p.box("gunmetal", (0, 0.95, 0), (2.5, 0.25, 8.0), 0.02)
    for s in (-1, 1):
        x = s * 1.3
        for i in range(20):
            z = -3.9 + i * 0.41
            if s > 0 and 7 <= i <= 11:
                continue
            p.box("barn", (x, 2.35, z), (0.05, 2.6, 0.40), 0.006)
        for z in (-3.95, -1.3, 1.3, 3.95):
            p.box("rust", (x + s * 0.04, 2.35, z), (0.05, 2.65, 0.10), 0.006)
    p.box("barn", (1.38, 2.30, -1.5), (0.05, 2.5, 2.0), 0.01)
    p.box("gunmetal", (1.40, 3.65, 0), (0.06, 0.08, 5.0), 0.006)
    for z in (-3.97, 3.97):
        p.box("barn", (0, 2.35, z), (2.6, 2.6, 0.06), 0.01)
    p.box("barn", (0, 1.10, 0), (2.5, 0.06, 7.9), 0.004)
    for s in (-1, 1):
        p.box("roof_tin", (s * 0.69, 3.80, 0), (1.46, 0.05, 8.3), 0.006, rot("z", -s * 12))
    for z in (-2.7, 2.7):
        for dz in (-0.85, 0.85):
            for x in (-0.72, 0.72):
                p.tube("rust", [(x - 0.06, 0.62, z + dz), (x + 0.06, 0.62, z + dz)], 0.42, 20)
        p.box("gunmetal", (0, 0.68, z), (1.9, 0.22, 2.3), 0.03)
    for z in (-4.25, 4.25):
        p.box("rust", (0, 0.95, z), (0.25, 0.22, 0.5), 0.03)
    return p


def water_tower():
    p = Prop()
    for a in range(4):
        t = np.pi / 4 + a * np.pi / 2
        foot, top = np.array([2.3 * np.cos(t), 0, 2.3 * np.sin(t)]), np.array([1.5 * np.cos(t), 9.0, 1.5 * np.sin(t)])
        p.tube("rust", [foot, top], 0.10, 8)
        u = t + np.pi / 2
        for h in (0.3, 0.62):
            q = foot + (top - foot) * h
            r = np.linalg.norm(q[[0, 2]])
            nxt = np.array([r * np.cos(u), q[1], r * np.sin(u)])
            p.tube("rust", [q, nxt], 0.045, 6)
    p.tube("roof_tin", [(0, 8.9, 0), (0, 9.1, 0), (0, 12.4, 0)], [2.1, 2.2, 2.2], 24)
    p.tube("rust", [(0, 12.4, 0), (0, 13.5, 0)], [2.4, 0.05], 24)
    for y in (9.6, 10.9, 12.1):
        p.tube("rust", [(0, y, 0), (0, y + 0.06, 0)], 2.23, 24)
    p.tube("rust", [(0, 9.0, 0), (0, 0.0, 0)], 0.14, 8)
    return p


def gas_lamp():
    """A bracket lamp for brick walls, still lit. Against a wall at z 0."""
    p = Prop()
    p.box("gunmetal", (0, 0, 0.015), (0.10, 0.26, 0.03), 0.006)
    p.tube("gunmetal", [(0, 0.05, 0.02), (0, 0.16, 0.22), (0, 0.14, 0.42)], 0.014, 7)
    p.tube("gunmetal", [(0, 0.14, 0.42), (0, 0.10, 0.42), (0, 0.02, 0.42)], [0.03, 0.10, 0.19], 14)
    p.tube("warm_glow", [(0, 0.02, 0.42), (0, -0.07, 0.42)], [0.055, 0.045], 12)
    return p


# ------------------------------------------------------------------- the roads

def carcass():
    """What is left of a deer, lying on its side with its back to -Z."""
    p, rng = Prop(), np.random.default_rng(5)
    body = [(-0.62, 0.17, 0), (-0.35, 0.20, 0.02), (0.0, 0.20, 0.03), (0.36, 0.19, 0), (0.58, 0.16, -0.02)]
    p.tube("hide", body, [0.10, 0.19, 0.21, 0.19, 0.10], 12)
    p.tube("hide", [(0.55, 0.17, 0), (0.80, 0.11, 0.10), (0.96, 0.07, 0.20)], [0.10, 0.065, 0.055], 9)
    p.tube("hide", [(0.95, 0.07, 0.19), (1.08, 0.07, 0.27), (1.20, 0.055, 0.36)], [0.065, 0.06, 0.028], 9)
    for x, z in ((1.00, 0.10), (1.10, 0.14)):
        p.tube("hide", [(x, 0.10, z), (x - 0.02, 0.15, z - 0.12)], [0.025, 0.006], 6)
    for s in (0, 1):
        a = np.array([1.02, 0.12, 0.17 + s * 0.06])
        tips = [a, a + [-0.03, 0.16, -0.10], a + [0.06, 0.30, -0.20 + s * 0.1], a + [0.16, 0.38, -0.20 + s * 0.14]]
        p.tube("bone_old", tips, [0.014, 0.012, 0.010, 0.003], 6)
        p.tube("bone_old", [tips[1], tips[1] + [0.10, 0.10, 0.02]], [0.010, 0.003], 5)
        p.tube("bone_old", [tips[2], tips[2] + [-0.04, 0.12, 0.02]], [0.009, 0.003], 5)
    for x, k in ((-0.50, -1), (-0.44, -1), (0.42, 1), (0.50, 1)):
        knee = np.array([x + k * rng.uniform(0.05, 0.22), 0.07 + rng.uniform(0, 0.05), 0.42])
        p.tube("hide", [(x, 0.16, 0.10), knee, knee + [k * rng.uniform(-0.25, 0.1), -0.03, 0.34]], [0.075, 0.032, 0.020], 7)
        p.tube("black", [knee + [0, -0.03, 0.34], knee + [0.0, -0.03, 0.40]], 0.022, 6)
    for i in range(6):  # opened along the ribs
        x = -0.16 + i * 0.085
        p.tube("bone_old", [(x, 0.34, -0.02), (x + 0.01, 0.38, 0.10), (x, 0.28, 0.22)], [0.010, 0.011, 0.006], 6)
    p.tube("meat", [(-0.24, 0.27, 0.10), (0.0, 0.29, 0.12), (0.30, 0.26, 0.10)], [0.05, 0.13, 0.05], 10)
    for i in range(9):
        t = rng.uniform(0, 6.28)
        r = rng.uniform(0.1, 0.5)
        c = np.array([0.1 + r * np.cos(t), 0.006 + i * 0.0008, 0.30 + r * np.sin(t)])
        size = rng.uniform(0.08, 0.30)
        ring = [c + [size * np.cos(a) * rng.uniform(0.7, 1.2), 0, size * np.sin(a) * rng.uniform(0.7, 1.2)] for a in np.linspace(0, 2 * np.pi, 11)[:-1]]
        for k in range(10):
            p.tri("blood_wet", [c, ring[(k + 1) % 10], ring[k]])
    return p


def _opened(p, paint, hood=False, side=False):
    """Stands a car's hood up, or its driver's door open."""
    if hood:
        tilt = rot("x", -62)
        p.box("black", (0, 0.93, 1.72), (1.45, 0.06, 1.15), 0.01)
        p.box("gunmetal", (0, 0.985, 1.70), (0.62, 0.10, 0.62), 0.03)
        p.tube("gunmetal", [(-0.3, 1.0, 1.5), (-0.1, 1.05, 1.9), (0.3, 1.0, 2.1)], 0.03, 7)
        p.box(paint, np.array([0, 1.00, 1.05]) + tilt @ np.array([0, 0, 0.62]), (1.60, 0.045, 1.24), 0.015, tilt)
        p.tube("steel", [(0.6, 0.98, 2.1), (0.62, 1.66, 1.55)], 0.008, 5)
    if side:
        turn = rot("y", -62)
        hinge = np.array([0.91, 0, 0.92])
        at = lambda v: hinge + turn @ np.asarray(v, float)
        p.box(paint, at((0, 0.64, -0.56)), (0.07, 0.66, 1.12), 0.02, turn)
        p.tube(paint, [at((0, 0.96, -0.02)), at((-0.10, 1.42, -0.42)), at((-0.10, 1.42, -1.00)), at((0, 0.96, -1.10))], 0.022, 6)
        p.box("vinyl", at((-0.045, 0.66, -0.56)), (0.03, 0.46, 0.96), 0.01, turn)
        p.box("black", (0.896, 0.66, 0.34), (0.03, 0.62, 1.06), 0.01)
        p.box("warm_glow", (0, 1.38, -0.3), (0.16, 0.02, 0.10), 0.004)
    return p


def car_stranded():
    return _opened(build_county.car("car_tan"), "car_tan", hood=True)


def car_empty():
    return _opened(build_county.car("car_teal"), "car_teal", side=True)


# -------------------------------------------------------------- the long sleep

def knots():
    """Red wool tied across a door in nine knots, its face at z 0."""
    p = Prop()
    line = [np.array([-0.52 + i * 0.13, 1.35 + 0.05 * np.sin(i * 1.9) - 0.10 * np.sin(i * np.pi / 8), 0.03]) for i in range(9)]
    p.tube("wool", line, 0.009, 6)
    for i, at in enumerate(line):
        p.tube("wool", [at + [-0.022, 0, 0], at + [0, 0, 0.004], at + [0.022, 0, 0]], [0.008, 0.026, 0.008], 8)
        if i % 2 == 0:
            p.tube("wool", [at, at + [0.012, -0.10 - 0.02 * (i % 3), 0.006]], [0.006, 0.004], 5)
    return p


def witch_bottle():
    """Hangs from its string: the origin is the top of it. Nails, hair, and something brown."""
    p = Prop()
    p.tube("rope", [(0, 0, 0), (0, -0.55, 0)], 0.006, 5)
    p.tube("bottle_glass", [(0, -0.55, 0), (0, -0.64, 0), (0, -0.70, 0), (0, -0.92, 0), (0, -0.95, 0)], [0.022, 0.024, 0.07, 0.075, 0.05], 14)
    p.tube("wood", [(0, -0.53, 0), (0, -0.57, 0)], 0.021, 8)
    rng = np.random.default_rng(2)
    for i in range(7):
        a = rng.uniform(0, 6.28)
        at = np.array([0.03 * np.cos(a), -0.88, 0.03 * np.sin(a)])
        p.tube("rust", [at, at + [rng.uniform(-0.03, 0.03), 0.13, rng.uniform(-0.03, 0.03)]], [0.004, 0.003], 5)
    p.tube("wool", [(0.02, -0.90, 0.02), (-0.03, -0.84, 0.02), (0.02, -0.80, -0.02), (-0.01, -0.76, 0.02)], 0.006, 5)
    return p


def spinning_wheel():
    p = Prop()
    p.box("wood_dark", (0, 0.45, 0), (0.95, 0.06, 0.18), 0.01, rot("z", -8))
    for x, z in ((-0.42, 0.14), (-0.42, -0.14), (0.40, 0)):
        p.tube("wood_dark", [(x * 0.9, 0.46, z * 0.5), (x, 0, z)], 0.022, 8)
    n, mid = 20, np.array([0.22, 0.86, 0])
    for s in (0.40, 0.37):
        ring = [mid + [s * np.cos(a), s * np.sin(a), 0] for a in np.linspace(0, 2 * np.pi, n + 1)]
        p.tube("wood", ring, 0.018, 6)
    for i in range(10):
        a = i * np.pi / 5
        p.tube("wood", [mid, mid + [0.38 * np.cos(a), 0.38 * np.sin(a), 0]], 0.009, 6)
    for z in (-0.07, 0.07):
        p.tube("wood_dark", [(0.22, 0.48, z), (0.22, 0.90, z)], 0.018, 7)
    p.tube("wood_dark", [(-0.30, 0.48, 0), (-0.30, 0.82, 0)], 0.016, 7)
    p.tube("wool", [(-0.42, 0.82, 0), (-0.34, 0.82, 0), (-0.26, 0.82, 0), (-0.18, 0.82, 0)], [0.01, 0.05, 0.05, 0.01], 10)
    p.tube("wool", [(-0.30, 0.86, 0), (0.22, 1.25, 0)], 0.003, 4)
    return p


def cellar_hatch():
    """A storm cellar: a low sloping frame with one leaf thrown open. Opens towards +Z."""
    p = Prop()
    for s in (-1, 1):
        p.quad("stone", (s * 0.95, 0, 0.9), (s * 0.95, 0, -0.9), (s * 0.95, 0.85, -0.9), (s * 0.95, 0.18, 0.9)) if s > 0 else p.quad("stone", (-0.95, 0, -0.9), (-0.95, 0, 0.9), (-0.95, 0.18, 0.9), (-0.95, 0.85, -0.9))
        p.box("stone", (s * 0.95, 0.12, 0), (0.18, 0.24, 1.9), 0.02)
    p.box("stone", (0, 0.44, -0.95), (2.08, 0.88, 0.18), 0.02)
    p.box("stone", (0, 0.10, 0.95), (2.08, 0.20, 0.16), 0.02)
    p.box("black", (0, 0.05, 0), (1.72, 0.04, 1.72), 0.002)
    slope = rot("x", 20.4)
    for i in range(4):
        p.box("wood", (-0.80 + i * 0.22 - 0.03, 0.535, 0.0), (0.205, 0.045, 1.9), 0.006, slope)
    p.box("wood_dark", (-0.49, 0.575, 0.0), (0.86, 0.04, 0.10), 0.005, slope)
    for i in range(4):  # the other leaf, lying open
        p.box("wood", (1.14 + i * 0.20, 0.30 - i * 0.03, 0.02), (0.19, 0.045, 1.85), 0.006, rot("z", -9))
    p.tube("steel_worn", [(-0.12, 0.44, 0.45), (-0.12, 0.50, 0.50), (-0.12, 0.37, 0.62)], 0.012, 7)
    return p


def jar_shelf():
    p, rng = Prop(), np.random.default_rng(12)
    for x in (-0.72, 0.72):
        p.box("wood_dark", (x, 0.95, 0), (0.05, 1.9, 0.30), 0.005)
    for y in (0.25, 0.72, 1.19, 1.66):
        p.box("wood_dark", (0, y, 0), (1.45, 0.04, 0.30), 0.005)
        x = -0.60
        while x < 0.60:
            r, h = rng.uniform(0.045, 0.07), rng.uniform(0.12, 0.24)
            inside = ("bottle_glass", "jar_dark", "jar_gold", "jar_red")[rng.integers(4)]
            p.tube(inside, [(x, y + 0.02, 0.02), (x, y + 0.02 + h, 0.02), (x, y + 0.03 + h, 0.02)], [r, r, r * 0.8], 12)
            p.tube("steel_worn", [(x, y + 0.03 + h, 0.02), (x, y + 0.05 + h, 0.02)], r * 0.85, 12)
            x += r * 2 + rng.uniform(0.02, 0.07)
    return p


def school_wall():
    """A corner of the old school, as high as the fire left it."""
    p, rng = Prop(), np.random.default_rng(21)
    for i in range(9):
        h = 1.1 + 1.5 * abs(np.sin(i * 1.3)) * (0.4 + 0.07 * i)
        p.box("brick", (-3.6 + i * 0.9, h / 2, 0), (0.9, h, 0.34), 0.02)
    for i in range(6):
        h = 0.8 + 1.1 * abs(np.cos(i * 1.7))
        p.box("brick", (4.0, h / 2, 0.55 + i * 0.9), (0.34, h, 0.9), 0.02)
    for i in range(26):
        s = rng.uniform(0.10, 0.26)
        p.box("brick", (rng.uniform(-3.5, 3.6), s * 0.3, rng.uniform(0.4, 2.6)), (s * 1.6, s * 0.8, s), 0.01, rot("y", rng.uniform(0, 180)))
    p.box("wood_dark", (-1.2, 0.30, 1.3), (3.4, 0.16, 0.18), 0.02, rot("y", 24) @ rot("z", 6))
    return p


# --------------------------------------------------------------- easy terms

def teller_counter():
    """Three metres of counter with brass grilles. Customers stand at +Z."""
    p = Prop()
    p.box("wood_dark", (0, 0.53, 0), (3.0, 1.06, 0.60), 0.01)
    p.box("stone", (0, 1.08, 0.02), (3.06, 0.05, 0.70), 0.01)
    for i in range(3):
        p.box("wood", (-1.0 + i, 0.55, 0.305), (0.84, 0.80, 0.02), 0.008)
    for i in range(4):
        p.box("wood_dark", (-1.47 + i * 0.98, 1.55, 0), (0.07, 0.92, 0.10), 0.006)
    p.box("wood_dark", (0, 2.03, 0), (3.06, 0.10, 0.14), 0.01)
    for i in range(3):
        x0 = -1.47 + i * 0.98
        for k in range(1, 9):
            low = 1.38 if 3 <= k <= 5 else 1.11
            p.tube("brass", [(x0 + k * 0.109, low, 0), (x0 + k * 0.109, 1.98, 0)], 0.007, 6)
        p.tube("brass", [(x0 + 0.04, 1.38, 0), (x0 + 0.94, 1.38, 0)], 0.009, 6)
    return p


def vault_door():
    """A round vault door standing open. The hole is two metres across, its wall at z 0, and the door hangs at -X."""
    p = Prop()
    n = 28
    ring = [np.array([1.08 * np.cos(a), 1.12 + 1.08 * np.sin(a), 0.05]) for a in np.linspace(0, 2 * np.pi, n + 1)]
    p.tube("steel_worn", ring, 0.13, 8)
    turn = rot("y", -105)
    hinge = np.array([-1.22, 1.12, 0.14])
    at = lambda v: hinge + turn @ np.asarray(v, float)
    p.tube("steel", [at((1.1, 0, -0.16)), at((1.1, 0, -0.10)), at((1.1, 0, 0.16)), at((1.1, 0, 0.20))], [0.88, 0.96, 1.02, 0.98], n)
    for i in range(10):
        a = i * np.pi / 5
        c = np.array([1.1 + 0.80 * np.cos(a), 0.80 * np.sin(a), 0])
        p.tube("chrome", [at(c + [0, 0, -0.26]), at(c + [0, 0, -0.14])], 0.045, 10)
    p.tube("brass", [at((1.1, 0, 0.18)), at((1.1, 0, 0.30))], 0.05, 10)
    for i in range(5):
        a = i * np.pi * 0.4
        p.tube("brass", [at((1.1, 0, 0.28)), at((1.1 + 0.30 * np.cos(a), 0.30 * np.sin(a), 0.28))], 0.016, 8)
    for y in (0.55, -0.55):
        p.tube("steel", [at((-0.02, y - 0.14, 0.05)), at((-0.02, y + 0.14, 0.05))], 0.07, 12)
        p.box("steel", at((0.16, y, 0.10)), (0.36, 0.16, 0.10), 0.01, turn)
    return p


def deposit_boxes():
    """Two metres of safe deposit boxes against a wall at z 0."""
    p = Prop()
    p.box("steel_worn", (0, 1.1, 0.10), (2.0, 2.2, 0.20), 0.006)
    for r in range(11):
        for c in range(7):
            ajar = (r, c) in ((4, 5), (7, 1))
            at = (-0.85 + c * 0.283, 0.13 + r * 0.196, 0.205 + (0.03 if ajar else 0))
            p.box("brass" if (r + c) % 9 else "steel", at, (0.265, 0.178, 0.012), 0.004, rot("y", 14 if ajar else 0))
            p.tube("black", [(at[0] + 0.085, at[1], at[2] + 0.005), (at[0] + 0.085, at[1], at[2] + 0.009)], 0.010, 8)
    return p


def bank_sign():
    """Letters for the front of the Savings & Loan, its back at z 0."""
    p = Prop()
    p.box("stone", (0, 0, 0.05), (3.9, 0.62, 0.10), 0.01)
    p.page("sign_bank", (0, 0, 0.102), 3.7, 0.50)
    return p


def mill_sign():
    p = Prop()
    for x in (-0.95, 0.95):
        p.box("wood_dark", (x, 0.9, 0), (0.10, 1.8, 0.10), 0.01)
    p.box("wood_dark", (0, 1.45, 0), (2.3, 0.85, 0.05), 0.01)
    p.page("sign_mill", (0, 1.45, 0.027), 2.2, 0.77)
    return p


def bounty_board():
    """The sheriff's list, on a post by the barricade."""
    p = Prop()
    for x in (-0.50, 0.50):
        p.box("wood_dark", (x, 0.95, 0), (0.08, 1.9, 0.08), 0.008)
    p.box("cork", (0, 1.45, 0.01), (1.12, 0.80, 0.03), 0.004)
    p.page("page_bounties", (0, 1.45, 0.028), 0.98, 0.70)
    return p


PROPS = {f.__name__: f for f in (
    hatchet, stake, sawn_off, hawthorn, scrap_iron, workbench, window_box, bolts, scanner, punch_clock, lockers, ice_block, ice_rail, blood_crate,
    rail_track, boxcar, water_tower, gas_lamp, carcass, car_stranded, car_empty, knots, witch_bottle, spinning_wheel, cellar_hatch, jar_shelf, school_wall,
    teller_counter, vault_door, deposit_boxes, bank_sign, mill_sign, bounty_board)}
PROPS["lockers_open"] = lambda: lockers(True)
PROPS["mirror_painted"] = mirror


def printed():
    """The new signs and pages."""
    import os
    from PIL import ImageDraw
    from build_props import PRINT, paper, text, wear
    white, ink, red = (232, 230, 220), (30, 28, 30), (140, 24, 28)
    build_county.sign("sign_bank", (1480, 200), (196, 190, 172), [("ASHFORD SAVINGS & LOAN", 100, "alfa_slab_one", 92, (40, 34, 28))], None, 15, 0.12)
    build_county.sign("sign_mill", (1100, 385), (58, 40, 28), [("OLD MILL DISTRICT", 96, "alfa_slab_one", 72, (222, 200, 150)), ("ASH ICE & COLD STORAGE  -  EST. 1911", 196, "bebas_neue", 58, white), ("CONDEMNED BY ORDER OF THE COUNTY, 1984", 300, "bebas_neue", 54, (214, 90, 70))], None, 16, 0.2)

    def typed(name, seed, head, body, scrawl=(), face="special_elite", size=33, width=1100, tall=1400):
        page = paper((width, tall), (0.90, 0.88, 0.80), seed)
        text(page, (width / 2, 110), head, "special_elite", 46, ink)
        text(page, (110, 190), body, face, size, ink, "la", spacing=17)
        for words, at, points, tilt in scrawl:
            text(page, at, words, "covered_by_your_grace", points, red, angle=tilt)
        wear(page, seed, 0.12).save(os.path.join(PRINT, name + ".png"))

    board = paper((1400, 1000), (0.88, 0.86, 0.78), 61)
    text(board, (700, 80), "ASHFORD COUNTY SHERIFF", "alfa_slab_one", 62, ink)
    text(board, (700, 158), "WANTED, OR AT LEAST WANTED GONE", "special_elite", 40, ink)
    ImageDraw.Draw(board).line((90, 205, 1310, 205), fill=ink, width=4)
    text(board, (110, 250), "1. What has been at the Pruitts' sheep.\n\n2. Two in the Blackwood yard, by the log piles.\n\n3. Whoever is stopping cars on the creek road.\n\n4. The thing on Mill Row that answers when\n    you call a name.", "special_elite", 42, ink, "la", spacing=14)
    text(board, (1010, 880), "See me. Bring nothing. - D.H.", "covered_by_your_grace", 62, red, angle=4)
    wear(board, 61, 0.12).save(os.path.join(PRINT, "bounties.png"))
    typed("time_card", 62, "ASH ICE & COLD STORAGE", "NAME   PIKE, Augustus T.    No. 41\nSHIFT  Night watch\n\n            IN          OUT\n\nOct  9      6:00 p      6:00 a\nOct 10      6:00 p      6:00 a\nOct 11      6:00 p      6:01 a\nOct 12      6:00 p      ......\nOct 13      ......      ......\nOct 14      ......      ......\nOct 15      ......      ......\nOct 16      6:00 p      6:00 a\nOct 17      6:00 p      6:00 a\nOct 18      6:00 p      6:00 a\nOct 19      6:00 p      6:00 a", [("fell. Oct 12", (760, 620), 70, -5), ("buried the 13th", (700, 770), 70, 4)])
    typed("blood_ledger", 63, "NIGHT RECEIVING", "Kemp & Sons, Slaughterers\n\n1911   two churns, weekly\n1934   two churns, weekly\n1957   two churns, weekly\n1988   in bottles, thank God\n\n2006\nSept 25    24 pints      C. Ash\nOct   2    24 pints      C. Ash\nOct   9    24 pints      C. Ash\nOct  16    48 pints      C. Ash\nOct  23    48 pints      C. Ash\nOct  30    60 pints      C. Ash", [("same hand. all of it.", (650, 1180), 78, 5)])
    typed("school_register", 64, "HOLLOW CREEK SCHOOL, 1961 - 2001", "E. Crane, mistress\n\nBarlow, Ruth      present   present   present\nDorsey, Harold    present   present   absent\nFinch, Agnes      present   present   present\nKettering, Mabel  present   present   present\nLowe, Peter       present   present   present\nMoss, Brendan     present   late      present\nOakes, William    present   present   absent\nPrice, Martin     present   present   present\n\n\nI said I would not lose another one.\n\nNine knots to a door. Say the name of the\nhouse. Hang the bottle where you can hear it.", [("present. present. present.", (610, 1270), 72, -3)])
    typed("price_diary", 65, "J. PRICE  -  DESK", "Aug 14   Mr. Whitcomb wore gloves all day.\n\nAug 28   Mrs. Lowe could not think what her\n         husband is called. She laughed.\n         She had just signed for a roof.\n\nSep  5   Loan papers in the vault, 1946. Same\n         hand as Mr. W's. Same flourish.\n         He was born in '51.\n\nSep 19   The handle of his door is too hot\n         to hold.\n\nOct  2   He offered ME terms. He knows about\n         September. He said it could all\n         stop. I only had to sign.\n\nOct  6   Did not sign.", [("good for you, Joanna", (720, 1290), 70, 4)], size=31)
    typed("loan_1946", 66, "DEED OF LOAN", "Ashford Savings & Loan\nNovember 9, 1946\n\nTo Thomas Pruitt, for one farm, entire:\nnine hundred dollars, at no interest.\n\nSecured against the NAME of his first son,\nto be surrendered upon the signing.\n\n\nFor the Lender, and entered here in full as\nthe law of contracts requires of his kind:", [("Orrin Sallow", (560, 1010), 130, -4), ("same hand as Whitcomb's", (690, 1290), 60, 3)])


if __name__ == "__main__":
    if not sys.argv[1:]:
        printed()
    for name in sys.argv[1:] or PROPS:
        print(f"{name:19} {PROPS[name]().save(name)} triangles")

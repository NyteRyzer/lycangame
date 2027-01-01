"""Builds the townspeople's bodies, assets/characters/people/man.glb and woman.glb, from the
Quaternius packs, and the hats they wear.

    python3 tools/build_people.py <folder with the extracted packs> [man|woman|hats]

Same clothes-from-the-body method as build_hunter.py. Everything is painted in light grey, so
the scenes in scenes/people/ can give each person their own colours (see Costume). A model
holds all the clothes and hair there are; each person leaves out what they don't wear.
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_hunter as h  # noqa: E402
from build_hunter import Body, Gltf, Output, Rig, band, find, garment, mix, noise, normals, position_map, read_clip, rot, step, strike, through, top_four  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "characters", "people")
SIZE = 1024

# Library clips used as they are: game clip -> (library clip, keep the feet on the floor).
KEPT = {
    "Arms_Folded_Loop": ("Idle_FoldArms_Loop", True), "Phone_Loop": ("Idle_TalkingPhone_Loop", True),
    "Lean_Loop": ("Idle_Rail_Loop", True), "Say_No_Loop": ("Idle_No_Loop", True), "Say_Yes": ("Yes", True),
    "Work_Loop": ("Farm_PlantSeed", True), "Water_Loop": ("Farm_Watering", True), "Drink": ("Consume", True),
    "Lurch_Loop": ("Zombie_Walk_Fwd_Loop", False), "Loom_Loop": ("Zombie_Idle_Loop", True), "Scratch": ("Zombie_Scratch", False),
}

MAN = dict(
    name="man", source="Superhero_Male_FullBody.gltf", node="SuperHero_Male",
    skins=("T_Superhero_Male_Ligh.png", "T_Superhero_Male_Dark.png"), normal="T_Superhero_Male_Normal.png", rough="T_Superhero_Male_Roughness.png",
    hair={"Parted": "Hair_SimpleParted", "Buzzed": "Hair_Buzzed", "Beard": "Hair_Beard"}, hair_texture="T_Hair_1",
    arm=0.215, shoulder=(1.455, -0.068), sleeve=0.69, neck=1.535, waist=0.865,
    trunk=([0.87, 1.05, 1.3], [0.205, 0.195, 0.19], [0.150, 0.142, 0.13]), chest=(1.28, 1.36), leg=0.114, hips=(0.205, 0.158))
WOMAN = dict(
    name="woman", source="Superhero_Female_FullBody.gltf", node="Superhero_Female",
    skins=("T_Superhero_Female_Light_BaseColor.png", "T_Superhero_Female_Dark_BaseColor.png"), normal="T_Superhero_Female_Normal.png", rough="T_Superhero_Female_Roughness.png",
    hair={"Long": "Hair_Long", "Buns": "Hair_Buns", "Short": "Hair_BuzzedFemale"}, hair_texture="T_Hair_2",
    arm=0.168, shoulder=(1.418, -0.055), sleeve=0.625, neck=1.50, waist=0.86,
    trunk=([0.87, 1.05, 1.17, 1.3], [0.212, 0.180, 0.150, 0.158], [0.150, 0.128, 0.108, 0.13]), chest=(1.26, 1.33), leg=0.111, hips=(0.212, 0.158))


# ----------------------------------------------------------------- clothes

def cloth_paint(who, kind):
    """A painter in light grey: weave, creases, seams, and buttons or a placket down the front."""
    def painter(p, size):
        x, y, z = np.moveaxis(p, -1, 0)
        ax = np.abs(x)
        blotch = noise((size, size), 48, 11) * 0.6 + noise((size, size), 14, 12) * 0.4
        weave = 0.5 + 0.5 * np.sin((np.arange(size)[None, :] + np.arange(size)[:, None]) * 1.9)
        arm = ax > who["arm"]
        trunk = ~arm
        colour = np.ones((size, size, 3)) * (0.50 + 0.16 * blotch + 0.05 * weave)[..., None]
        height = 0.22 * weave + 0.3 * blotch
        rough = 0.84 + 0.1 * blotch
        seams = np.zeros((size, size))
        if kind == "pants":
            lines = [band(z, -0.038, 0.0014, 0.0015) * (ax > who["leg"]), band(y, 0.985, 0.0014, 0.0015), band(x, 0, 0.0014, 0.0015) * (y > 0.86), band(y, 0.09, 0.0014, 0.0015)]
            crease = band(ax, who["leg"], 0.004, 0.012) * (y < 0.8) * 0.5
            colour += crease[..., None] * 0.08
        else:
            lines = [band(ax, who["arm"] + 0.006, 0.0014, 0.002), band(ax, who["sleeve"] - 0.04, 0.0016, 0.002), band(z, -0.05, 0.0013, 0.0015) * trunk]
            front = (z > 0.0) & trunk
            if kind == "jacket":
                lapel = np.clip((y - 1.12) * 0.28, 0, 0.09)
                under = step(lapel - ax, 0.0, 0.004) * front * (y > 1.12)
                colour = mix(colour, [0.80, 0.80, 0.80], under)
                height = height * (1 - under) + 0.3 * under
                lines += [band(ax - lapel, 0.003, 0.003, 0.002) * front, band(x, 0.004, 0.0016, 0.002) * front * (y <= 1.125),
                          band(np.maximum(np.abs(ax - 0.115) / 0.055, np.abs(y - 0.96) / 0.05), 1, 0.025, 0.03) * front]
                buttons = (np.hypot(x - 0.016, (np.mod(y - 0.9, 0.09) - 0.045)) < 0.008) & front & (y < 1.12)
            else:
                lines += [band(ax, 0.017, 0.0011, 0.0013) * front, band(np.maximum(np.abs(ax - 0.088) / 0.045, np.abs(y - 1.27) / 0.05), 1, 0.025, 0.03) * front * (x > 0)]
                buttons = (np.hypot(x, (np.mod(y - 0.9, 0.078) - 0.039)) < 0.0052) & front
            colour = mix(colour, [0.9, 0.9, 0.88], buttons.astype(float))
            height += buttons * 0.8
            rough = np.where(buttons, 0.35, rough)
        for s in lines:
            seams = np.maximum(seams, s)
        colour = mix(colour, [0.2, 0.2, 0.2], seams * 0.7)
        height -= seams * 0.4
        return colour, height, rough
    return painter


def shoes(who, rig):
    """A pair of plain boots, made outright: the feet underneath have toes, and boots don't."""
    order = rig.skin_order
    pos, uv, weights, faces = [], [], [], []

    def rings(rows, side):
        base, count = len(pos), len(rows[0])
        for r, row in enumerate(rows):
            for k, (point, share) in enumerate(row):
                pos.append(point)
                uv.append((k * 0.05, r * 0.05))
                w = np.zeros(len(order))
                for bone, much in share.items():
                    w[order.index(f"{bone}_{side}")] = much
                weights.append(w)
        for r in range(len(rows) - 1):
            for k in range(count):
                a, b = base + r * count + k, base + r * count + (k + 1) % count
                faces.extend([(a, b, b + count), (a, b + count, a + count)])

    for side, sign in (("l", 1), ("r", -1)):
        rows = []
        for z in (-0.176, -0.168, -0.14, -0.10, -0.05, 0.0, 0.045, 0.085, 0.120, 0.142, 0.150):
            wide = np.interp(z, [-0.176, -0.168, -0.14, -0.08, 0.05, 0.10, 0.142, 0.150], [0.004, 0.030, 0.045, 0.047, 0.058, 0.054, 0.030, 0.004])
            tall = np.interp(z, [-0.176, -0.168, -0.14, -0.05, 0.0, 0.06, 0.12, 0.142, 0.150], [0.03, 0.09, 0.125, 0.125, 0.100, 0.072, 0.056, 0.040, 0.02])
            middle = who["leg"] + 0.006 * np.interp(z, [-0.1, 0.1], [0, 1])
            toe = np.clip((z - 0.03) / 0.05, 0, 1)
            row = []
            for a in np.linspace(0, 2 * np.pi, 16, endpoint=False):
                c, up = np.cos(a), np.sin(a)
                x = np.sign(c) * abs(c) ** 0.7 * wide
                y = -0.004 if up < -0.35 else np.interp(up, [-0.35, 1], [0.004, 1]) ** 0.8 * tall
                row.append(((sign * middle + x, y, z), {"foot": 1 - toe, "ball": toe}))
            rows.append(row)
        rings(rows, side)
        rows = []
        for y in (0.07, 0.11, 0.15, 0.19, 0.215, 0.212):
            wide = np.interp(y, [0.07, 0.15, 0.215], [0.046, 0.050, 0.056]) - (0.012 if y == 0.212 else 0)
            back = np.interp(y, [0.07, 0.215], [-0.095, -0.090])
            shin = np.clip((y - 0.10) / 0.06, 0, 1)
            rows.append([((sign * who["leg"] + np.cos(-a) * wide, y, back + np.sin(-a) * wide * 1.15), {"foot": 1 - shin, "calf": shin}) for a in np.linspace(0, 2 * np.pi, 16, endpoint=False)])
        rings(rows, side)
    pos, faces = np.array(pos), np.array(faces)
    n = normals(pos, faces)
    return pos, n, np.array(uv), np.array(weights), faces


def fabric(size=256):
    """A repeating light grey cloth for skirts, coat tails and aprons."""
    a = np.arange(size)
    weave = 0.5 + 0.5 * np.sin((a[None, :] + a[:, None]) * 2 * np.pi * 40 / size)
    blotch = np.asarray(Image.fromarray((np.random.default_rng(3).random((16, 16)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC), float) / 255
    grey = 0.50 + 0.12 * blotch + 0.05 * weave
    return np.repeat(grey[..., None], 3, 2), 0.2 * weave + 0.2 * blotch, 0.86 + 0.08 * blotch


def hanging(who, rig, top, hem, flare, gap=0.012, from_angle=-180.0, to_angle=180.0, folds=0.0):
    """Cloth hanging around the legs: a skirt, the tail of a coat, or an apron. Angle 0 is the
    front. It follows the hips at the top and whichever leg is nearer lower down."""
    rows = max(int((top - hem) / 0.045), 6)
    around = int(48 * (to_angle - from_angle) / 360) + 1
    order = rig.skin_order
    pos, uv, weights = [], [], []
    for r in range(rows + 1):
        t = r / rows
        y = top + (hem - top) * t
        half_w = np.interp(y, [0.80, 0.90, 1.06], [who["hips"][0], who["hips"][0] - 0.004, np.interp(1.06, who["trunk"][0], who["trunk"][1])]) + gap + flare * max(0.9 - y, 0)
        half_d = np.interp(y, [0.80, 0.90, 1.06], [who["hips"][1] - 0.02, who["hips"][1] - 0.012, np.interp(1.06, who["trunk"][0], who["trunk"][2])]) + gap + flare * max(0.9 - y, 0)
        for k in range(around):
            a = np.radians(from_angle + (to_angle - from_angle) * k / (around - 1))
            ripple = 1 + folds * np.sin(a * 9) * np.clip((0.95 - y) * 2.2, 0, 1)
            x, z = np.sin(a) * half_w * ripple, np.cos(a) * half_d * ripple - 0.03
            pos.append((x, y, z))
            uv.append((a * 0.35 * 1.6, -y * 1.6))
            w = np.zeros(len(order))
            legs = np.clip((0.96 - y) / 0.42, 0, 1) ** 1.2 * 0.92
            left = np.clip(x / 0.16 * 0.5 + 0.5, 0, 1)
            shin = np.clip((0.52 - y) / 0.4, 0, 1) * 0.55
            w[order.index("pelvis")] = 1 - legs
            for side, share in (("l", left), ("r", 1 - left)):
                w[order.index(f"thigh_{side}")] = legs * share * (1 - shin)
                w[order.index(f"calf_{side}")] = legs * share * shin
            weights.append(w)
    faces = []
    for r in range(rows):
        for k in range(around - 1):
            a, b, c, d = r * around + k, r * around + k + 1, (r + 1) * around + k + 1, (r + 1) * around + k
            faces += [(a, d, c), (a, c, b)]
    pos, faces = np.array(pos), np.array(faces)
    n = normals(pos, faces)
    if to_angle - from_angle >= 360:  # the seam at the back
        for r in range(rows + 1):
            i, j = r * around, r * around + around - 1
            n[i] = n[j] = (n[i] + n[j]) / np.linalg.norm(n[i] + n[j])
    return pos, n, np.array(uv), np.array(weights), faces


# ------------------------------------------------------------------- clips

def sit(stand, rig, height, thigh=86, shin=88, lean=4):
    p = stand.copy()
    for side, sign in (("l", 1), ("r", -1)):
        splay = rot("y", 6 * sign)
        p.set_branch(f"thigh_{side}", splay @ rot("x", -thigh))
        p.set_branch(f"calf_{side}", splay @ rot("x", -thigh + shin))
        p.set_branch(f"foot_{side}", splay @ rot("x", -thigh + shin if shin < 60 else 0))
        p.bend(f"upperarm_{side}", rot("x", -24) @ rot("z", -4 * sign))
        p.bend(f"lowerarm_{side}", rot("x", -48))
    for bone in ("spine_01", "spine_03"):
        p.bend(bone, rot("x", lean))
    p.hips = rig.rest_pos["pelvis"] * [1, 0, 1] + [0, height, 0]
    return p


def kneel(stand, rig):
    p = stand.copy()
    for side, sign in (("l", 1), ("r", -1)):
        p.set_branch(f"thigh_{side}", rot("y", 7 * sign) @ rot("x", -8 if side == "l" else -20))
        p.set_branch(f"calf_{side}", rot("x", 84))
        p.set_branch(f"foot_{side}", rot("x", 120))
        p.bend(f"upperarm_{side}", rot("x", -16) @ rot("z", -10 * sign))
        p.bend(f"lowerarm_{side}", rot("x", -30))
    for bone in ("spine_01", "spine_02", "spine_03"):
        p.bend(bone, rot("x", 9))
    p.bend("Head", rot("x", -12))
    p.hips = rig.rest_pos["pelvis"] * [1, 0, 1] + [0, 0.50, 0]
    return p


def breathing(pose, seconds=3.0, much=1.2):
    count = round(seconds * h.FPS)
    out = []
    for i in range(count + 1):
        p = pose.copy()
        a = 2 * np.pi * i / count
        p.bend("spine_02", rot("x", much * np.sin(a)))
        p.bend("Head", rot("y", 2.5 * np.sin(a)) @ rot("x", -much * np.sin(a)))
        out.append(p)
    out[-1] = out[0]
    return out


def talking(idle):
    """Standing and making a point with one hand, then the other."""
    out, count = [], len(idle) - 1
    for i, base in enumerate(idle):
        p = base.copy()
        a = 2 * np.pi * i / count
        for side, sign, much in (("r", -1, max(np.sin(a), 0) ** 0.7), ("l", 1, max(np.sin(a + np.pi), 0) ** 0.7 * 0.7)):
            p.bend(f"upperarm_{side}", rot("x", -26 * much) @ rot("z", 7 * sign * much))
            p.bend(f"lowerarm_{side}", rot("x", -(52 + 10 * np.sin(a * 5)) * much))
        p.bend("Head", rot("x", 3 * np.sin(a * 3)) @ rot("y", 4 * np.sin(a)))
        out.append(p)
    out[-1] = out[0]
    return out


def at_ease(poses):
    """The library stands like a hero. This stands like somebody waiting for a bus."""
    out = []
    for base in poses:
        p = base.copy()
        for side, sign in (("l", 1), ("r", -1)):
            for bone in ("thigh", "calf", "foot", "ball"):
                turn = rot("y", 7 * sign) @ rot("z", {"thigh": -1.5, "calf": 1.0}.get(bone, 0) * -sign)
                p.turn[f"{bone}_{side}"] = h.slerp(base.turn[f"{bone}_{side}"], turn, 0.88)
            for n in p.rig.below(f"hand_{side}"):
                if n != f"hand_{side}":  # hands open
                    p.turn[n] = h.slerp(p.turn[n], p.turn[f"hand_{side}"], 0.55)
            p.bend(f"upperarm_{side}", rot("z", -9 * sign) @ rot("x", 5))
            p.bend(f"lowerarm_{side}", rot("z", -5 * sign))
        p.hips[[0, 2]] = p.rig.rest_pos["pelvis"][[0, 2]]
        out.append(p)
    return h.ground(out)


def with_gun(legs, arms):
    """The legs of one clip under the arms of another."""
    out = []
    for base in legs:
        p = arms.copy()
        for bone in ("pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"):
            p.turn[bone] = base.turn[bone]
        p.hips = base.hips.copy()
        out.append(p)
    return out


def aiming(stand):
    """A long gun held to the shoulder."""
    p = stand.copy()
    # From arms straight down: set each bone's direction outright.
    rig = p.rig
    p.bend("spine_01", rot("y", -30))
    for n in ("neck_01", "Head"):
        p.turn[n] = rot("x", 5) @ rot("y", -6) @ rot("z", -5)

    def point(bone, side, way):
        """Turns an arm bone from its rest direction (out to the side) to `way`."""
        rest = np.array([1.0 if side == "l" else -1.0, 0, 0])
        way = np.asarray(way, float) / np.linalg.norm(way)
        axis = np.cross(rest, way)
        s, c = np.linalg.norm(axis), rest @ way
        k = axis / max(s, 1e-9)
        cross = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
        turn = np.eye(3) + s * cross + (1 - c) * cross @ cross
        for n in rig.below(f"{bone}_{side}"):
            p.turn[n] = turn

    point("upperarm", "r", (-0.62, -0.62, 0.30))
    point("lowerarm", "r", (0.50, 0.30, 0.80))
    point("upperarm", "l", (0.05, -0.42, 0.90))
    point("lowerarm", "l", (-0.42, 0.18, 0.88))
    for side in "lr":
        for n in rig.below(f"hand_{side}"):
            if n != f"hand_{side}" and "thumb" not in n:
                p.turn[n] = p.turn[f"hand_{side}"] @ rot("z", (-50 if side == "l" else 50) * (1 if "01" in n else 1.7))
    return p


def clips(library, rig, out):
    idle = at_ease(h.make_idle(library, rig))
    stand = idle[0]
    out.clip("Idle_Loop", idle)
    out.clip("Walk_Loop", h.make_walk(stand, rig))
    out.clip("Sprint_Loop", h.make_sprint(library, rig))
    for name, (source, feet) in KEPT.items():
        poses = [p.copy() for p in read_clip(library, rig, source)]
        if feet and name not in ("Work_Loop", "Lean_Loop"):
            poses = [p.blend(q, 0.0) if name in ("Loom_Loop",) else p for p, q in zip(poses, poses)]
            for p in poses:
                eased = at_ease([p])[0]
                for bone in ("thigh", "calf", "foot", "ball"):
                    for side in "lr":
                        if name != "Loom_Loop":
                            p.turn[f"{bone}_{side}"] = eased.turn[f"{bone}_{side}"]
            h.ground(poses)
        for p in poses:
            p.hips[[0, 2]] = rig.rest_pos["pelvis"][[0, 2]] + (p.hips[[0, 2]] - poses[0].hips[[0, 2]]) * (0 if "Walk" in source else 1)
        if name.endswith("_Loop"):
            poses[-1] = poses[0]
        out.clip(name, poses)
    out.clip("Talk_Loop", talking(idle))
    out.clip("Sit_Loop", breathing(sit(stand, rig, 0.52)))
    out.clip("Sit_Floor_Loop", breathing(sit(stand, rig, 0.12, thigh=100, shin=62, lean=9), 4.0, 1.8))
    out.clip("Kneel_Loop", breathing(kneel(stand, rig), 2.4, 3.0))
    aim = aiming(stand)
    kick = aim.copy()
    for bone in ("spine_02", "spine_03"):
        kick.bend(bone, rot("x", -7))
    out.clip("Aim_Loop", breathing(aim, 2.0, 0.5))
    ready = aim.copy()  # the gun down across the body
    for bone in ("upperarm_r", "upperarm_l"):
        ready.bend(bone, rot("x", 34))
    for n in ("neck_01", "Head"):
        ready.turn[n] = stand.turn[n]
    out.clip("Guard_Loop", breathing(ready, 3.0, 0.8))
    out.clip("Patrol_Loop", with_gun(h.make_walk(stand, rig), ready))
    out.clip("Charge_Loop", with_gun(h.make_sprint(library, rig), ready))
    out.clip("Shoot", through([(0, ready), (0.35, aim), (0.95, aim), (1.0, kick), (1.3, aim), (1.7, ready)]))
    out.clip("Hurt", h.make_hurt(library, rig, stand))
    out.clip("Fall", h.make_fall(library, rig, stand))
    out.clip("Punch_R", strike(library, rig, "Melee_Hook", 0.10, 0.47))
    out.clip("Punch_L", strike(library, rig, "Melee_Hook", 0.10, 0.47, mirrored=True))
    out.clip("Jump_Land", h.make_hurt(library, rig, stand)[:8])
    out.clip("Lie_Loop", breathing(h.make_fall(library, rig, stand)[-1], 4.0, 0.6))
    out.clip("Cast", strike(library, rig, "OverhandThrow", 0.0, 1.25))
    out.clip("Swing_R", strike(library, rig, "Sword_Regular_A", 0.0, 0.60))
    out.clip("Swing_L", strike(library, rig, "Sword_Regular_B", 0.0, 0.60))
    out.clip("Lunge", strike(library, rig, "Sword_Dash", 0.0, 1.2))


# ------------------------------------------------------------------ people

class AnyBody(Body):
    def __init__(self, gltf, node):
        for n in gltf.nodes:
            if n.get("name") == node:
                n["name"] = "SuperHero_Male"
        super().__init__(gltf)


def build(who, packs):
    h.OUT = OUT
    character = Gltf(find(packs, who["source"]))
    library = Gltf(find(packs, "UAL2_Standard.glb"))
    rig = Rig(character)
    out = Output(rig)
    body = AnyBody(character, who["node"])
    n = who["name"]
    for source, target, size in ((who["skins"][0], f"{n}_skin_light", 1024), (who["skins"][1], f"{n}_skin_dark", 1024), (who["normal"], f"{n}_skin_normal", 1024),
                                 (who["rough"], f"{n}_skin_orm", 512), ("T_Eye_Brown.png", "eye_color", 256), (who["hair_texture"] + "_BaseColor.png", f"{n}_hair_color", 1024),
                                 (who["hair_texture"] + "_Normal.png", f"{n}_hair_normal", 1024)):
        Image.open(find(packs, source)).convert("RGB").resize((size, size), Image.LANCZOS).save(os.path.join(OUT, target + ".png"))

    heights, widths, depths = who["trunk"]
    shoulder_y, shoulder_z = who["shoulder"]
    fill = lambda distance, target, least: np.maximum(target - distance, least)

    def top_gap(loose):
        def gap(p):
            px, py, pz = p.T
            arm = np.abs(px) > who["arm"]
            reach = who["sleeve"]
            sleeve = fill(np.hypot(py - shoulder_y, pz - shoulder_z), np.interp(np.abs(px), [who["arm"] + 0.03, reach * 0.65, reach], [0.066, 0.056, 0.044]) + loose, 0.007 + loose * 0.5)
            r = np.hypot(px / (np.interp(py, heights, widths) + loose), (pz + 0.03) / (np.interp(py, heights, depths) + loose))
            trunk = np.clip((1 - r) * 0.16, 0.008 + loose, 0.05) * np.interp(py, who["chest"], [1, 0]) + (0.008 + loose) * np.interp(py, who["chest"], [0, 1])
            return np.where(arm, sleeve, trunk)
        return gap

    def top_area(low, sleeve, neck):
        def area(p):
            px, py, pz = p.T
            return (py > low) & (np.abs(px) < sleeve) & (py < who["neck"] + neck - 0.35 * np.clip(pz + 0.02, -0.06, 0.12))
        return area

    def pants_gap(p):
        px, py, pz = p.T
        leg = fill(np.hypot(np.abs(px) - who["leg"], pz + 0.045), np.interp(py, [0.05, 0.3, 0.55], [0.084, 0.078, 0.076]), 0.008)
        return np.where(py < 0.6, leg, np.interp(py, [0.6, 0.75, 0.9, 1.0], [0.011, 0.010, 0.012, 0.013]))

    pieces = {
        "Shirt": (top_area(0.955, who["sleeve"], 0.038), top_gap(0.0), 10, 0.008, cloth_paint(who, "shirt")),
        "Jacket": (top_area(0.965, who["sleeve"] + 0.012, 0.012), top_gap(0.012), 12, 0.012, cloth_paint(who, "jacket")),
        "Pants": (lambda p: (p[:, 1] > 0.045) & (p[:, 1] < 1.03) & (np.abs(p[:, 0]) < 0.3), pants_gap, 8, 0.008, cloth_paint(who, "pants")),
    }
    y, ax = body.wpos[:, 1], np.abs(body.wpos[:, 0])
    covered = (y < shoulder_y - 0.01) & (ax < who["sleeve"] - 0.035) & (y > 0.95) | (y < 1.0) | (ax > who["arm"]) & (ax < who["sleeve"] - 0.035)
    faces = body.faces[~covered[body.wfaces].all(1)]
    used, remap = np.unique(faces, return_inverse=True)
    skin = out.material("Skin", f"{n}_skin_light.png", f"{n}_skin_normal.png", f"{n}_skin_orm.png")
    out.mesh("Body", body.pos[used], body.nrm[used], body.uv[used], body.joints[used], body.weights[used], remap, skin)

    # Bare legs, for skirts and for people without shoes.
    legs = body.faces[(y < 0.50)[body.wfaces].all(1)]
    used, remap = np.unique(legs, return_inverse=True)
    out.mesh("Legs", body.pos[used], body.nrm[used], body.uv[used], body.joints[used], body.weights[used], remap, skin)

    for name, (inside, gap, smoothing, rim, painter) in pieces.items():
        piece = garment(body, inside, gap, smoothing, rim)
        if name == "Jacket":
            h.add_collar(piece, body)
        texture = f"{n}_{name.lower()}"
        colour, height, rough = h.paint(SIZE, position_map([piece], SIZE), painter)
        if name == "Jacket":  # the collar's own corner
            colour[: SIZE * 14 // 100, : SIZE * 35 // 100] = 0.5
        h.save_material(texture, colour, height, rough, bump=3)
        pos, f = piece["pos"], piece["faces"]
        _, first, weld = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
        nrm = normals(pos[first], weld.reshape(-1)[f])[weld.reshape(-1)]
        joints, weights = top_four(piece["weights"])
        out.mesh(name, pos, nrm, piece["uv"], joints, weights, f, out.material(name, f"{texture}_color.png", f"{texture}_normal.png", f"{texture}_orm.png", two_sided=True))

    h.save_material("fabric", *fabric(), bump=2)
    for name, args in {"Hem": dict(top=1.03, hem=0.82, flare=0.10, gap=0.026, from_angle=3, to_angle=357), "Belt": dict(top=1.032, hem=0.992, flare=0, gap=0.020), "Skirt": dict(top=1.04, hem=0.42, flare=0.07, folds=0.03), "LongSkirt": dict(top=1.04, hem=0.10, flare=0.06, folds=0.03),
                       "CoatTail": dict(top=0.93, hem=0.42, flare=0.09, gap=0.032, from_angle=8, to_angle=352),
                       "Apron": dict(top=1.05, hem=0.46, flare=0.08, gap=0.026, from_angle=-62, to_angle=62)}.items():
        pos, nrm, uv, weights, f = hanging(who, rig, **args)
        joints, four = top_four(weights)
        out.mesh(name, pos, nrm, uv, joints, four, f, out.material(name, "fabric_color.png", "fabric_normal.png", "fabric_orm.png", two_sided=True))

    pos, nrm, uv, weights, f = shoes(who, rig)
    joints, four = top_four(weights)
    out.mesh("Boots", pos, nrm, uv, joints, four, f, out.material("Boots", "fabric_color.png", roughness=0.5, two_sided=True))

    hair = out.material("Hair", f"{n}_hair_color.png", f"{n}_hair_normal.png", roughness=0.75, two_sided=True)
    eyes = out.material("Eyes", "eye_color.png", roughness=0.3)
    out.copy_mesh(character, "Eyebrows", "Eyebrows", hair)
    out.copy_mesh(character, "Eyes", "Eyes", eyes)
    rigged = os.path.dirname(find(packs, os.path.join("Rigged to Head Bone", "glTF*", "Hair_SimpleParted.gltf")))
    for name, file in who["hair"].items():
        out.copy_mesh(Gltf(os.path.join(rigged, file + ".gltf")), None, name, hair)
    clips(library, rig, out)
    path = os.path.join(OUT, f"{n}.glb")
    out.glb.save(path)
    print(f"{n}.glb", os.path.getsize(path) // 1024, "KB")


# -------------------------------------------------------------------- hats

def hats():
    """Origins are the middle of the rim; the front faces +Z. Sizes fit the heads above."""
    from build_props import MATERIALS, Prop
    MATERIALS.update({
        "hat_felt": dict(c=(0.105, 0.066, 0.036), r=0.95, two=True), "hat_cloth": dict(c=(0.016, 0.018, 0.024), r=0.9, two=True),
        "hat_wool": dict(c=(0.035, 0.018, 0.014), r=1.0, two=True), "hat_band": dict(c=(0.03, 0.025, 0.02), r=0.6),
        "wire_black": dict(c=(0.02, 0.02, 0.022), r=0.35, m=0.6), "brass_star": dict(c=(0.62, 0.45, 0.16), r=0.3, m=0.9, two=True),
        "collar_white": dict(c=(0.8, 0.8, 0.78), r=0.7)})

    def crown(p, material, wide, deep, tall, dent=0.0, steps=6):
        rings = []
        a = np.linspace(0, 2 * np.pi, 25)
        for i in range(steps + 1):
            t = i / steps
            r = np.interp(t, [0, 0.75, 0.93, 1.0], [1, 0.9, 0.72, 0.0]) if dent else np.cos(t * np.pi / 2) ** 0.75
            pinch = 1 - dent * t * np.clip(np.cos(a), 0, 1) ** 2
            rings.append(np.stack([np.sin(a) * wide * r * pinch, np.full(25, tall * min(t / 0.93, 1.0) - 0.018 * (t == 1) if dent else tall * np.sin(t * np.pi / 2)), np.cos(a) * deep * r], 1))
        for low, high in zip(rings, rings[1:]):
            for k in range(24):
                p.quad(material, low[k], low[k + 1], high[k + 1], high[k])
        return rings[0]

    def brim(p, material, ring, out_x, out_z, droop, front_only=False):
        a = np.linspace(0, 2 * np.pi, 25)
        reach = np.clip(np.cos(a), 0, 1) ** 0.6 if front_only else np.ones(25)
        edge = ring + np.stack([np.sin(a) * out_x * reach, -droop * reach * (1 if front_only else np.cos(a) ** 2), np.cos(a) * out_z * reach], 1)
        for k in range(24):
            p.quad(material, edge[k], edge[k + 1], ring[k + 1], ring[k])
            p.quad(material, ring[k] - (0, 0.004, 0), ring[k + 1] - (0, 0.004, 0), edge[k + 1] - (0, 0.004, 0), edge[k] - (0, 0.004, 0))

    p = Prop()
    brim(p, "hat_felt", crown(p, "hat_felt", 0.112, 0.140, 0.115, dent=0.35), 0.075, 0.075, 0.022)
    p.tube("hat_band", [(np.sin(t) * 0.111, 0.012, np.cos(t) * 0.135) for t in np.linspace(0, 2 * np.pi, 25)], 0.006, 6)
    yield "sheriff_hat", p
    p = Prop()
    brim(p, "hat_cloth", crown(p, "hat_cloth", 0.110, 0.138, 0.115), 0.03, 0.085, 0.018, front_only=True)
    yield "cap", p
    p = Prop()
    crown(p, "hat_wool", 0.112, 0.140, 0.125)
    p.tube("hat_wool", [(np.sin(t) * 0.113, 0.014, np.cos(t) * 0.135) for t in np.linspace(0, 2 * np.pi, 25)], 0.014, 8)
    yield "beanie", p
    p = Prop()  # round glasses, worn 0.10 ahead of the head bone
    for side in (-1, 1):
        p.tube("wire_black", [(side * 0.031 + np.sin(t) * 0.022, np.cos(t) * 0.019, 0) for t in np.linspace(0, 2 * np.pi, 17)], 0.0016, 5)
        p.tube("wire_black", [(side * 0.053, 0.004, 0), (side * 0.070, 0.006, -0.03), (side * 0.076, 0.004, -0.095)], 0.0014, 5)
    p.tube("wire_black", [(-0.010, 0.004, 0.0), (0.0, 0.008, 0.003), (0.010, 0.004, 0.0)], 0.0015, 5)
    yield "glasses", p
    p = Prop()  # a priest's collar, on the neck bone
    p.tube("collar_white", [(np.sin(t) * 0.066, 0.0, np.cos(t) * 0.070) for t in np.linspace(0, 2 * np.pi, 25)], 0.011, 8)
    yield "collar", p
    p = Prop()  # a star on the chest, facing +Z
    points = [(np.sin(k * np.pi / 5) * (0.024 if k % 2 == 0 else 0.011), np.cos(k * np.pi / 5) * (0.024 if k % 2 == 0 else 0.011), 0.004) for k in range(10)]
    for k in range(10):
        p.tri("brass_star", [(0, 0, 0.008), points[(k + 1) % 10], points[k]], [(0, 0, 1)] * 3)
    yield "badge", p


def shotgun():
    """Held by the grip; the barrel points along +Z and up is +Y."""
    from build_props import Prop
    p = Prop()
    p.tube("wire_black", [(0, 0.035, 0.06), (0, 0.035, 0.74)], 0.011, 10)
    p.tube("wire_black", [(0, 0.012, 0.06), (0, 0.012, 0.60)], 0.012, 10)
    p.box("hat_felt", (0, 0.012, 0.36), (0.042, 0.036, 0.17), 0.012)
    p.box("wire_black", (0, 0.022, 0.0), (0.032, 0.058, 0.20), 0.008)
    p.box("hat_felt", (0, -0.026, -0.24), (0.034, 0.075, 0.30), 0.012)
    p.box("hat_felt", (0, -0.012, -0.10), (0.032, 0.05, 0.10), 0.012)
    p.tube("wire_black", [(0, -0.008, 0.05), (0, -0.034, 0.03), (0, -0.030, -0.01), (0, -0.008, -0.03)], 0.003, 5)
    return p


def main(packs, parts):
    os.makedirs(OUT, exist_ok=True)
    if "man" in parts:
        build(MAN, packs)
    if "woman" in parts:
        build(WOMAN, packs)
    if "hats" in parts:
        for name, prop in [*hats(), ("shotgun", shotgun())]:
            print(f"{name:12} {prop.save(name)} triangles")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2:] or ["man", "woman", "hats"])

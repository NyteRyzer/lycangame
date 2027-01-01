"""Builds the stand-in hybrid and full wolf.

    python3 tools/build_beasts.py <folder with the extracted packs> [hybrid|wolf]

Needs NumPy, Pillow, scikit-image and fast-simplification. The bodies are sculpted in
code. The hybrid moves with the library's clips, bent into a werewolf's stance. The
wolf's clips are all made here.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_hunter as human  # noqa: E402
from build_hunter import FPS, Output, Pose, Rig, normals, rot, smooth, top_four  # noqa: E402
from gltf_io import Gltf  # noqa: E402
from sculpt import Shape, both_sides, coat, skin, surface  # noqa: E402

CHARACTERS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "characters")

DARK, COAL = (0.030, 0.025, 0.022), (0.016, 0.014, 0.014)
SILVER, TAN = (0.115, 0.106, 0.095), (0.070, 0.050, 0.034)
LEATHER = (0.012, 0.010, 0.011)
V = lambda *p: np.array(p, float)


# --------------------------------------------------------------- skeletons

class MadeRig(Rig):
    """A skeleton given as {bone: (parent, position)}. Every bone rests unturned."""

    def __init__(self, bones):
        self.finish(list(bones), {n: p for n, (p, _) in bones.items()}, {n: V(*at) for n, (_, at) in bones.items()},
                    {n: np.eye(3) for n in bones})

    def finish(self, names, parent, rest_pos, rest_rot):
        self.names = self.skin_order = names
        self.parent, self.rest_pos, self.rest_rot = parent, rest_pos, rest_rot
        self.offset = {n: rest_rot[parent[n]].T @ (rest_pos[n] - rest_pos[parent[n]]) if parent[n] else rest_pos[n] for n in names}
        self.kids = {n: [k for k in names if parent[k] == n] for n in names}
        self.ibm = {}
        for n in names:
            m = np.eye(4)
            m[:3, :3], m[:3, 3] = rest_rot[n], rest_pos[n]
            self.ibm[n] = np.linalg.inv(m)


def arc(a, b):
    """Shortest rotation that points a along b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / max(1 + c, 1e-6)


def two_bones(top, end, upper, lower, pole):
    """Where the joint between two bones goes, bending toward pole. Also the end it can reach."""
    way = end - top
    far = np.linalg.norm(way)
    reach = np.clip(far, abs(upper - lower) + 0.01, (upper + lower) * 0.995)
    way /= far
    side = pole - (pole @ way) * way
    side /= np.linalg.norm(side)
    along = (upper ** 2 + reach ** 2 - lower ** 2) / (2 * reach)
    return top + way * along + side * np.sqrt(max(upper ** 2 - along ** 2, 0)), top + way * reach


def aim_leg(pose, bones, base, top, foot, shank, pole):
    """Points a four-part leg so its ball lands on foot. shank runs from the ball up to the heel."""
    rest = pose.rig.rest_pos
    upper, lower, heel, ball = bones
    length = lambda a, b: np.linalg.norm(rest[b] - rest[a])
    joint, heel_at = two_bones(top, foot + shank, length(upper, lower), length(lower, heel), pole)
    for bone, end, a, b in ((upper, lower, top, joint), (lower, heel, joint, heel_at), (heel, ball, heel_at, foot)):
        pose.turn[bone] = arc(base @ (rest[end] - rest[bone]), b - a) @ base


# -------------------------------------------------------------------- head

def head_shapes(at, size, mane):
    """A wolf's head looking along +Z, jaw hanging a little open."""
    p = lambda x, y, z: V(*at) + size * V(x, y, z)
    s = size
    down, back = (0, -0.4, -1), (0, 0.25, -1)
    shapes = [
        Shape("Head", p(0, 0.022, -0.035), p(0, 0.030, 0.045), 0.088 * s, 0.074 * s, 0.05 * s, 0.022 * s, DARK, back),
        Shape("Head", p(0.030, 0.052, 0.065), p(0.066, 0.046, 0.030), 0.024 * s, 0.022 * s, 0.03 * s, 0.012 * s, COAL, (0.3, 0.2, -1)),
        Shape("Head", p(0, 0.028, 0.065), p(0, -0.004, 0.225), 0.042 * s, 0.023 * s, 0.03 * s, 0.006 * s, COAL, back),
        Shape("Head", p(0.026, -0.010, 0.075), p(0.017, -0.020, 0.222), 0.042 * s, 0.025 * s, 0.03 * s, 0.007 * s, TAN, (0.2, -0.2, -1)),
        Shape("Head", p(0, 0.003, 0.246), p(0, -0.010, 0.250), 0.018 * s, 0.013 * s, 0.012 * s, 0.0, LEATHER, down),
        Shape("Head", p(0.066, -0.020, 0.030), p(0.085, -0.055, -0.045), 0.046 * s, 0.040 * s, 0.05 * s, 0.055 * s, SILVER, (0.5, -0.7, -0.9)),
        Shape("Head", p(0.047, 0.026, 0.094), p(0.050, 0.026, 0.098), 0.012 * s, 0.012 * s, 0.014 * s, cut=True),
        Shape("Head", p(0.0095, -0.004, 0.268), p(0.013, -0.006, 0.262), 0.0045 * s, 0.004 * s, 0.004 * s, cut=True),
        Shape("jaw", p(0.034, -0.066, 0.030), p(0.017, -0.112, 0.178), 0.028 * s, 0.017 * s, 0.030 * s, 0.010 * s, TAN, down),
        Shape("jaw", p(0, -0.074, 0.050), p(0, -0.116, 0.186), 0.022 * s, 0.015 * s, 0.028 * s, 0.010 * s, TAN, down),
        Shape("Head", p(0, -0.046, 0.080), p(0, -0.072, 0.270), 0.020 * s, 0.026 * s, 0.016 * s, cut=True),
        Shape("ear_l", p(0.056, 0.082, -0.030), p(0.094, 0.205, -0.062), 0.040 * s, 0.006 * s, 0.028 * s, 0.018 * s, COAL, (0.2, 1, -0.3),
              squash=((0.45, 0.1, 1.0), 0.42)),
        Shape("ear_l", p(0.060, 0.098, 0.002), p(0.092, 0.180, -0.036), 0.022 * s, 0.004 * s, 0.010 * s, cut=True, squash=((0.45, 0.1, 1.0), 0.45)),
        Shape("neck_01", p(0, -0.010, -0.075), p(0, -0.085, -0.200), 0.098 * s, 0.128 * s, 0.07 * s, mane, DARK, (0, -0.55, -1)),
        Shape("neck_01", p(0, -0.080, -0.060), p(0, -0.165, -0.150), 0.070 * s, 0.090 * s, 0.08 * s, mane * 0.75, SILVER, (0, -1, -0.45)),
    ]
    return shapes


def head_details(at, size):
    """Eyes, teeth and tongue: (part, bone, position, normal, faces)."""
    p = lambda x, y, z: V(*at) + size * V(x, y, z)
    out = []
    for side in (1, -1):
        out.append(("Eyes", "Head", *ball(p(side * 0.0445, 0.0265, 0.0880), 0.0138 * size)))
        for x, z, long in ((0.021, 0.214, 0.036), (0.033, 0.165, 0.014), (0.036, 0.135, 0.017), (0.009, 0.238, 0.012)):
            out.append(("Bone", "Head", *spike(p(side * x, -0.032, z), p(side * x * 1.05, -0.036 - long, z + 0.004), 0.0062 * size * (1.25 if long > 0.03 else 1))))
        for x, y, z, long in ((0.016, -0.106, 0.186, 0.030), (0.024, -0.092, 0.140, 0.014), (0.007, -0.108, 0.196, 0.010)):
            out.append(("Bone", "jaw", *spike(p(side * x, y, z), p(side * x * 1.1, y + long, z + 0.008), 0.0056 * size * (1.25 if long > 0.02 else 1))))
    out.append(("Tongue", "jaw", *ball(p(0, -0.083, 0.115), 0.022 * size, (0.75, 0.32, 2.6), rot("x", 16))))
    return out


def ball(centre, radius, stretch=(1, 1, 1), turn=np.eye(3)):
    rings, sides = 8, 12
    pos, faces = [], []
    for r in range(rings + 1):
        for s in range(sides):
            a, b = np.pi * r / rings, 2 * np.pi * s / sides
            pos.append((np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)))
    for r in range(rings):
        for s in range(sides):
            a, b, c, d = (r * sides + s, r * sides + (s + 1) % sides, (r + 1) * sides + s, (r + 1) * sides + (s + 1) % sides)
            faces += [(a, b, c), (b, d, c)]
    unit = np.array(pos)
    return centre + unit * radius * np.array(stretch) @ turn.T, unit @ turn.T, np.array(faces)


def spike(base, tip, radius, hook=0.0, sides=7):
    """A tooth or claw. hook bends it down."""
    way = tip - base
    side = np.cross(way, [0, 1, 0.01])
    side /= np.linalg.norm(side)
    up = np.cross(side, way / np.linalg.norm(way))
    pos, nrm, faces = [], [], []
    rows = 5
    for r in range(rows):
        t = r / (rows - 1)
        c = base + way * t - V(0, 1, 0) * hook * t * t
        for s in range(sides):
            a = 2 * np.pi * s / sides
            n = np.cos(a) * side + np.sin(a) * up
            pos.append(c + n * radius * (1 - t) ** 0.7)
            nrm.append(n)
    for r in range(rows - 1):
        for s in range(sides):
            a, b, c, d = (r * sides + s, r * sides + (s + 1) % sides, (r + 1) * sides + s, (r + 1) * sides + (s + 1) % sides)
            faces += [(a, b, c), (b, d, c)]
    pos, nrm, faces = np.array(pos), np.array(nrm), np.array(faces)
    f = pos[faces[0]]
    if np.cross(f[1] - f[0], f[2] - f[0]) @ nrm[faces[0][0]] < 0:
        faces = faces[:, ::-1]
    return pos, nrm, faces


# ------------------------------------------------------------------ output

def write_body(out, shapes, cell, triangles):
    """The furry body. The fur shader reads rest position, length, lie and colour from the vertices."""
    rig = out.rig
    pos, faces = surface(shapes, cell, triangles)
    nrm = normals(pos, faces)
    weights = smooth(skin(shapes, pos, rig.skin_order), faces, 3, 0.5)
    length, tone, comb, open_air = coat(shapes, pos, nrm)
    joints, weights = top_four(weights)
    g = out.glb
    f32 = lambda a: np.asarray(a, np.float32)
    col = lambda *a: f32(np.column_stack(a))
    prim = {"attributes": {"POSITION": g.accessor(f32(pos), "VEC3", True, 34962), "NORMAL": g.accessor(f32(nrm), "VEC3", target=34962),
                           "TANGENT": g.accessor(col(comb, np.ones(len(pos))), "VEC4", target=34962),
                           "TEXCOORD_0": g.accessor(col(pos[:, 0], pos[:, 1]), "VEC2", target=34962),
                           "TEXCOORD_1": g.accessor(col(pos[:, 2], length), "VEC2", target=34962),
                           "COLOR_0": g.accessor(col(np.sqrt(np.clip(tone, 0, 1)), open_air), "VEC4", target=34962),
                           "JOINTS_0": g.accessor(joints, "VEC4", target=34962), "WEIGHTS_0": g.accessor(weights, "VEC4", target=34962)},
            "indices": g.accessor(np.asarray(faces, np.uint16).reshape(-1), "SCALAR", target=34963), "material": plain(out, "Fur", DARK, 0.9)}
    node = g.add("nodes", {"name": "Body", "skin": out.skin, "mesh": g.add("meshes", {"name": "Body", "primitives": [prim]})})
    g.json["nodes"][out.root]["children"].append(node)
    print(f"  body {len(faces)} triangles, height {pos[:, 1].min():.2f} to {pos[:, 1].max():.2f}")
    return pos, nrm, faces, joints, weights


def plain(out, name, colour, roughness, glow=None):
    m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*colour, 1], "metallicFactor": 0, "roughnessFactor": roughness}}
    if glow:
        m["emissiveFactor"] = list(glow)
    return out.glb.add("materials", m)


def write_details(out, details):
    looks = {"Eyes": ((0.55, 0.27, 0.03), 0.15, (1.0, 0.42, 0.04)), "Bone": ((0.62, 0.55, 0.42), 0.35, None),
             "Claws": ((0.045, 0.038, 0.034), 0.3, None), "Tongue": ((0.30, 0.07, 0.07), 0.35, None)}
    for part, look in looks.items():
        mine = [d for d in details if d[0] == part]
        if not mine:
            continue
        pos, nrm, faces, joints, base = [], [], [], [], 0
        for _, bone, p, n, f in mine:
            pos.append(p), nrm.append(n), faces.append(f + base)
            joints.append(np.tile([out.rig.skin_order.index(bone), 0, 0, 0], (len(p), 1)))
            base += len(p)
        pos = np.vstack(pos)
        weights = np.tile([1.0, 0, 0, 0], (len(pos), 1))
        out.mesh(part, pos, np.vstack(nrm), pos[:, :2], np.vstack(joints), weights, np.vstack(faces), plain(out, part, *look))


# ---------------------------------------------------------------- the wolf

WOLF = {
    "root": (None, (0, 0, 0)), "pelvis": ("root", (0, 0.98, -0.55)), "spine_01": ("pelvis", (0, 1.00, -0.30)),
    "spine_02": ("spine_01", (0, 1.00, -0.02)), "spine_03": ("spine_02", (0, 0.99, 0.25)),
    "neck_01": ("spine_03", (0, 1.13, 0.52)), "Head": ("neck_01", (0, 1.31, 0.80)), "jaw": ("Head", (0, 1.27, 0.86)),
    "tail_01": ("pelvis", (0, 1.00, -0.78)), "tail_02": ("tail_01", (0, 0.86, -0.95)),
    "tail_03": ("tail_02", (0, 0.68, -1.05)), "tail_04": ("tail_03", (0, 0.50, -1.10)),
}
for _s, _x in (("l", 1), ("r", -1)):
    WOLF.update({
        f"ear_{_s}": ("Head", (_x * 0.075, 1.43, 0.80)), f"clavicle_{_s}": ("spine_03", (_x * 0.11, 1.10, 0.34)),
        f"upperarm_{_s}": (f"clavicle_{_s}", (_x * 0.17, 0.84, 0.50)), f"lowerarm_{_s}": (f"upperarm_{_s}", (_x * 0.18, 0.62, 0.28)),
        f"hand_{_s}": (f"lowerarm_{_s}", (_x * 0.17, 0.23, 0.36)), f"palm_{_s}": (f"hand_{_s}", (_x * 0.17, 0.055, 0.39)),
        f"thigh_{_s}": ("pelvis", (_x * 0.13, 0.92, -0.58)), f"calf_{_s}": (f"thigh_{_s}", (_x * 0.17, 0.60, -0.40)),
        f"foot_{_s}": (f"calf_{_s}", (_x * 0.16, 0.33, -0.76)), f"ball_{_s}": (f"foot_{_s}", (_x * 0.16, 0.055, -0.70)),
    })
WOLF_HEAD, WOLF_HEAD_SIZE = (0, 1.345, 0.895), 1.22
FORE, HIND = ("upperarm", "lowerarm", "hand", "palm"), ("thigh", "calf", "foot", "ball")


# -------------------------------------------------------------- the hybrid

# Where the hunter's joints move to: longer arms, broader shoulders, a wolf's hind legs.
HYBRID = {
    "pelvis": (0, 1.10, -0.045), "spine_01": (0, 1.24, -0.01), "spine_02": (0, 1.37, 0.0), "spine_03": (0, 1.53, 0.0),
    "neck_01": (0, 1.76, -0.04), "Head": (0, 1.87, 0.03), "clavicle_l": (0.04, 1.72, 0.03), "upperarm_l": (0.28, 1.67, -0.07),
    "lowerarm_l": (0.62, 1.67, -0.08), "hand_l": (0.95, 1.67, -0.07), "thigh_l": (0.125, 1.12, -0.035), "calf_l": (0.16, 0.68, 0.05),
    "foot_l": (0.16, 0.30, -0.20), "ball_l": (0.16, 0.05, -0.03), "ball_leaf_l": (0.16, 0.02, 0.11),
}
HYBRID_HEAD, HYBRID_HEAD_SIZE = (0, 1.905, 0.085), 1.14
FINGERS = 1.55
FINGER_NAMES = ("index", "middle", "ring", "pinky", "thumb")


class HybridRig(MadeRig):
    """The hunter's skeleton with its joints moved, plus a jaw and ears."""

    def __init__(self, hunter):
        flip = V(-1, 1, 1)
        at = {}
        for n in hunter.names:
            side = V(1, 1, 1) if not n.endswith("_r") else flip
            left = n[:-2] + "_l" if n.endswith("_r") else n
            if left in HYBRID:
                at[n] = V(*HYBRID[left]) * side
            elif hunter.rest_pos[n] is not None and any(f in n for f in FINGER_NAMES):
                hand = "hand" + n[-2:]
                at[n] = V(*HYBRID["hand_l"]) * side + FINGERS * (hunter.rest_pos[n] - hunter.rest_pos[hand])
            else:
                at[n] = hunter.rest_pos[n].copy()
        parent, turned = dict(hunter.parent), dict(hunter.rest_rot)
        head = V(*HYBRID_HEAD)
        extra = {"jaw": head + V(0, -0.055, 0.03), "ear_l": head + V(0.065, 0.09, -0.03), "ear_r": head + V(-0.065, 0.09, -0.03)}
        for n, p in extra.items():
            at[n], parent[n], turned[n] = p, "Head", np.eye(3)
        self.finish(list(hunter.names) + list(extra), parent, at, turned)


def hybrid_shapes(rig):
    at = rig.rest_pos
    b = Shape
    down = (0, -1, -0.15)
    shapes = [
        b("pelvis", (0, 1.10, -0.04), (0.06, 1.09, -0.045), 0.140, 0.135, k=0.08, fur=0.0, tone=DARK, comb=down),
        b("spine_01", (0, 1.20, -0.02), (0.02, 1.36, 0.0), 0.132, 0.145, k=0.08, fur=0.028, tone=TAN, comb=down),
        b("spine_02", (0.05, 1.38, 0.0), (0.085, 1.52, 0.0), 0.140, 0.165, k=0.08, fur=0.034, tone=DARK, comb=down),
        b("spine_03", (0.08, 1.54, 0.0), (0.11, 1.65, -0.01), 0.165, 0.145, k=0.08, fur=0.045, tone=DARK, comb=down),
        b("spine_03", (0.075, 1.565, 0.115), (0.165, 1.62, 0.075), 0.072, 0.070, k=0.06, fur=0.030, tone=TAN, comb=(-0.3, -1, 0.1)),
        b("spine_03", (0, 1.52, -0.12), (0, 1.74, -0.11), 0.095, 0.110, k=0.10, fur=0.100, tone=COAL, comb=(0, -1, -0.5)),
        b("spine_03", (0.04, 1.71, -0.08), (0.20, 1.71, -0.08), 0.110, 0.095, k=0.09, fur=0.095, tone=COAL, comb=(0.5, -1, -0.5)),
        b("spine_03", (0, 1.66, 0.08), (0, 1.58, 0.13), 0.075, 0.055, k=0.08, fur=0.070, tone=SILVER, comb=(0, -1, 0.1)),
        b("upperarm_l", (0.27, 1.675, -0.07), (0.38, 1.67, -0.075), 0.108, 0.092, k=0.07, fur=0.055, tone=DARK, comb=(1, -0.5, -0.4)),
        b("upperarm_l", (0.38, 1.67, -0.075), at["lowerarm_l"], 0.088, 0.066, k=0.05, fur=0.034, tone=DARK, comb=(1, -0.3, -0.3)),
        b("lowerarm_l", at["lowerarm_l"], (0.74, 1.67, -0.08), 0.066, 0.076, k=0.05, fur=0.048, tone=DARK, comb=(1, -0.3, -0.6)),
        b("lowerarm_l", (0.74, 1.67, -0.08), at["hand_l"], 0.076, 0.044, k=0.05, fur=0.052, tone=DARK, comb=(1, -0.3, -0.6)),
        b("hand_l", at["hand_l"], (1.055, 1.665, -0.068), 0.046, 0.060, k=0.04, fur=0.010, tone=COAL, comb=(1, 0, 0), squash=((0, 1, 0), 0.62)),
        b("thigh_l", (0.12, 1.08, -0.04), (0.145, 0.84, 0.015), 0.128, 0.110, k=0.07, fur=0.0, tone=DARK, comb=down),
        b("thigh_l", (0.145, 0.84, 0.015), at["calf_l"], 0.108, 0.080, k=0.05, fur=0.030, tone=DARK, comb=down),
        b("calf_l", at["calf_l"], (0.16, 0.52, -0.06), 0.078, 0.082, k=0.05, fur=0.040, tone=DARK, comb=(0, -1, -0.5)),
        b("calf_l", (0.16, 0.52, -0.06), at["foot_l"], 0.080, 0.043, k=0.05, fur=0.042, tone=DARK, comb=(0, -1, -0.5)),
        b("foot_l", at["foot_l"], (0.16, 0.06, -0.03), 0.043, 0.050, k=0.04, fur=0.016, tone=COAL, comb=(0, -1, 0.2)),
    ]
    details = []
    flip = V(-1, 1, 1)

    def claw(bone, base, tip, radius, hook):
        details.append(("Claws", bone, *spike(base, tip, radius, hook)))
        details.append(("Claws", bone[:-1] + "r", *spike(base * flip, tip * flip, radius, hook)))
    for finger in FINGER_NAMES:
        joints = [f"{finger}_0{i}_l" for i in (1, 2, 3)] + [next(n for n in rig.names if n.startswith(finger + "_04"))[:-1] + "l"]
        points = [at[j] for j in joints]
        for i in range(3):
            thick = (0.023, 0.020, 0.017)[i]
            shapes.append(b(joints[i], points[i], points[i + 1], thick, thick - 0.002, k=0.02, fur=0.0 if i else 0.006, tone=LEATHER if i else COAL))
        way = points[3] - points[2]
        way /= np.linalg.norm(way)
        claw(joints[2], points[3] - way * 0.004, points[3] + way * 0.062, 0.0105, 0.020)
    for i, dx in enumerate((-0.05, -0.017, 0.017, 0.05)):
        reach = 0.150 if i in (1, 2) else 0.120
        tip = V(0.16 + dx * 1.2, 0.028, -0.03 + reach)
        shapes.append(b("ball_l", (0.16 + dx * 0.75, 0.052, -0.02), tip, 0.034, 0.025, k=0.02, fur=0.008, tone=COAL, comb=(0, -0.3, 1)))
        claw("ball_l", tip + V(0, 0.008, 0.012), tip + V(dx * 0.1, 0.0, 0.074), 0.0105, 0.018)
    return both_sides(shapes + head_shapes(HYBRID_HEAD, HYBRID_HEAD_SIZE, 0.085)), details + head_details(HYBRID_HEAD, HYBRID_HEAD_SIZE)


def torn_jeans(out, rig):
    """What is left of the jeans: waist to mid-thigh, ragged below."""
    b = Shape
    cloth = both_sides([
        b("spine_01", (0, 1.21, -0.02), (0.03, 1.22, -0.02), 0.150, 0.148, k=0.06), b("pelvis", (0, 1.10, -0.04), (0.06, 1.09, -0.045), 0.156, 0.151, k=0.08),
        b("thigh_l", (0.12, 1.08, -0.04), (0.145, 0.84, 0.015), 0.146, 0.134, k=0.05), b("calf_l", (0.145, 0.84, 0.015), (0.16, 0.66, 0.05), 0.134, 0.122, k=0.05)])
    pos, faces = surface(cloth, 0.012, 7000)
    x, y, z = pos.T
    angle = np.arctan2(np.abs(x) - 0.145, z)
    hem = 0.735 + 0.035 * np.sin(angle * 3 + np.sign(x) * 1.2) + 0.030 * np.sin(angle * 11 + 2 * np.sign(x)) + 0.022 * np.sin(angle * 23)
    keep = ((y > hem) & (y < 1.215))[faces].all(1)
    used, faces = np.unique(faces[keep], return_inverse=True)
    faces = faces.reshape(-1, 3)
    weights = skin(cloth, pos, rig.skin_order, 0.03)[used]
    pos = pos[used]
    size = 512
    twill = 0.5 + 0.5 * np.sin((np.arange(size)[None, :] + np.arange(size)[:, None]) * 2 * np.pi * 40 / size)
    wear = human.noise((size, size), 64, 3) * 0.6 + human.noise((size, size), 16, 4) * 0.4
    colour = np.array([0.036, 0.048, 0.074]) * (0.55 + 0.7 * wear + 0.25 * twill)[..., None]
    human.save_material("jeans", colour, 0.4 * twill + 0.2 * wear, 0.9 + 0 * wear, 2)
    joints, weights = top_four(smooth(weights, faces, 3, 0.5))
    uv = np.column_stack([np.where(np.abs(normals(pos, faces)[:, 0]) > 0.7, pos[:, 2], pos[:, 0]), pos[:, 1]]) * 3.0
    out.mesh("Jeans", pos, normals(pos, faces), uv, joints, weights, faces, out.material("TornDenim", "jeans_color.png", "jeans_normal.png", "jeans_orm.png", two_sided=True))


def beastly(pose, rig, hunter, crouch=0.05, lean=1.2, wide=1.12, claws=1.0, jaw=-12, nod=0, grounded=True):
    """Moves a hunter pose onto the hybrid: hunched, on its toes, head up. nod lifts the nose."""
    p = Pose(rig)
    for n in hunter.names:
        p.turn[n] = pose.turn[n]
    k = rig.rest_pos["pelvis"][1] / hunter.rest_pos["pelvis"][1]
    _, was = pose.world()
    p.hips = pose.hips * k - V(0, crouch, 0)
    for bone, degrees in (("spine_01", 9), ("spine_02", 17), ("spine_03", 25), ("neck_01", 30)):
        p.turn[bone] = rot("x", degrees * lean) @ pose.turn[bone]
    for side, sign in (("l", 1), ("r", -1)):
        p.turn[f"clavicle_{side}"] = rot("x", 25 * lean) @ pose.turn[f"clavicle_{side}"]
        for n in rig.below(f"upperarm_{side}"):
            p.turn[n] = rot("x", -6) @ rot("z", 9 * sign) @ pose.turn[n]
        for n in rig.below(f"lowerarm_{side}"):
            p.turn[n] = rot("x", -14) @ p.turn[n]
        for finger in FINGER_NAMES:  # open, with the claws hooked
            for i, n in enumerate([f for f in rig.names if f.startswith(finger) and f.endswith(f"_{side}")]):
                bend = (4 + 22 * i) * claws if finger != "thumb" else 10 * claws
                p.turn[n] = p.turn[f"hand_{side}"] @ rot("z", -sign * bend) @ rot("y", -sign * {"index": 9, "ring": -8, "pinky": -17}.get(finger, 0))
    p.turn["Head"] = pose.turn["Head"] @ rot("x", 6 * lean - nod)
    p.turn["jaw"] = p.turn["Head"] @ rot("x", jaw)
    p.turn["ear_l"] = p.turn["ear_r"] = p.turn["Head"]
    _, pos = p.world()
    feet = {}
    for side, sign in (("l", 1), ("r", -1)):
        target = was[f"ball_{side}"] * k * V(wide, 1, 1)
        target[1] = 0.05 + (was[f"ball_{side}"][1] - 0.015) * k
        feet[side] = target
    if grounded:
        low = min(f[1] for f in feet.values()) - 0.05
        for f in feet.values():
            f[1] -= low
    for side in "lr":
        names = [f"{n}_{side}" for n in HIND]
        shank = pose.turn[f"foot_{side}"] @ (rig.rest_pos[names[2]] - rig.rest_pos[names[3]])
        base = pose.turn["pelvis"]
        aim_leg(p, names, base, pos[names[0]], feet[side], shank, base @ V(0, 0, 1))
        p.turn[f"ball_leaf_{side}"] = p.turn[names[3]] = pose.turn[f"ball_{side}"]
    return p


def both_arms(pose, side):
    """The pose with the arm on `side` ("l" or "r") done by both."""
    p, other = pose.copy(), pose.mirrored()
    for name in p.turn:
        if name.endswith("_r" if side == "l" else "_l") and not name.startswith(("thigh", "calf", "foot", "ball")):
            p.turn[name] = other.turn[name]
    return p


def build_hybrid(packs):
    human.OUT = os.path.join(CHARACTERS, "hybrid")
    os.makedirs(human.OUT, exist_ok=True)
    hunter = Rig(Gltf(human.find(packs, "Superhero_Male_FullBody.gltf")))
    library = Gltf(human.find(packs, "UAL2_Standard.glb"))
    rig = HybridRig(hunter)
    out = Output(rig)
    print("hybrid")
    shapes, details = hybrid_shapes(rig)
    write_body(out, shapes, 0.010, 11000)
    write_details(out, details)
    torn_jeans(out, rig)
    idle = human.make_idle(library, hunter)
    stand = idle[0]
    dash = human.strike(library, hunter, "Sword_Dash", 0.0, 1.57)
    risen = human.read_clip(library, hunter, "Idle_Shield_Break")[7]
    crouched = human.make_change_in(library, hunter, stand)[6]
    beast = lambda poses, **kw: [beastly(p, rig, hunter, **kw) for p in poses]
    clips = {
        "Idle_Loop": beast(idle), "Walk_Loop": beast(human.make_walk(stand, hunter)),
        "Sprint_Loop": beast(human.make_sprint(library, hunter), lean=1.5, crouch=0.10, jaw=-6, nod=12, grounded=False),
        "Dart_Start": beast(dash[2:16], jaw=-4, nod=20), "Low_Loop": beast([dash[20].blend(dash[28], 0.5 - 0.5 * np.cos(2 * np.pi * i / 30)) for i in range(31)], nod=20),
        "Dart_End": beast(dash[33:]),
        "Claw_R": beast(human.strike(library, hunter, "Sword_Regular_A", 0.03, 0.40), jaw=2, nod=8),
        "Claw_L": beast(human.strike(library, hunter, "Sword_Regular_B", 0.0, 0.43), jaw=2, nod=8),
        "Slam": beast(human.strike(library, hunter, "Sword_Regular_C", 0.10, 1.10), jaw=12, nod=10, grounded=False),
        "Change_Out": beast(human.make_change_out(library, hunter, stand), jaw=4),
    }
    clips["Hurt"] = beast(human.make_hurt(library, hunter, stand), jaw=14, nod=6)
    clips["Fall"] = []
    for p in human.make_fall(library, hunter, stand):
        down = np.clip(1.3 - 1.6 * p.hips[1] / stand.hips[1], 0, 1)  # its back is thicker than a man's
        clips["Fall"].append(beastly(p, rig, hunter, jaw=6, lean=1.2 - 0.9 * down, crouch=0.05 - 0.21 * down, grounded=False))
    for name in ("Jump_Start", "Jump_Air_Loop", "Jump_Land", "Climb"):
        poses, rate = human.cut_clip(library, hunter, name, stand)
        clips[name] = beast(poses, grounded=name != "Climb")
    roar = human.through([(0, crouched), (0.30, crouched), (0.58, risen), (1.0, risen), (1.25, stand)])
    clips["Change_In"] = []
    for i, p in enumerate(roar):
        up = np.clip(min((i / FPS - 0.36) / 0.2, (1.2 - i / FPS) / 0.25), 0, 1)
        clips["Change_In"].append(beastly(p, rig, hunter, lean=1.2 - 1.3 * up, jaw=-12 + 34 * up + 3 * up * np.sin(i * 2.1), nod=34 * up, claws=1 - 0.5 * up))
    clips["Roar"] = clips["Change_In"][8:]
    # Close fighting: both forearms up, both fists into the ground, and a man held up and thrown.
    shielded = both_arms(human.strike(library, hunter, "Idle_Shield_Loop", 0.0, 0.1)[0], "l")
    fists = both_arms(crouched, "l")
    clips["Guard_Loop"] = beast(human.through([(0, shielded), (0.6, shielded.blend(stand, 0.06)), (1.2, shielded)]), crouch=0.14, lean=1.35, jaw=4, nod=6)
    clips["Pound"] = []
    for i, p in enumerate(human.through([(0, stand), (0.26, risen), (0.40, risen), (0.52, fists), (0.74, fists), (1.1, stand)])):
        up = np.clip(min((i / FPS - 0.05) / 0.2, (0.48 - i / FPS) / 0.1), 0, 1)
        clips["Pound"].append(beastly(p, rig, hunter, lean=1.2 - 1.3 * up, jaw=-6 + 30 * up, nod=26 * up, claws=1 - 0.5 * up))
    def reaching(up, lean):  # both arms out in front, hands this many degrees above hanging
        p = stand.copy()
        for side, sign in (("l", 1), ("r", -1)):
            p.bend(f"upperarm_{side}", rot("x", -up) @ rot("z", -6 * sign))
            p.bend(f"lowerarm_{side}", rot("x", -12))
        for bone in ("spine_01", "spine_02", "spine_03"):
            p.bend(bone, rot("x", lean / 3))
        return p
    clips["Grab"] = beast(human.through([(0, stand), (0.14, reaching(78, 24)), (0.32, reaching(74, 14)), (0.62, reaching(112, -12))]), jaw=14, nod=8)
    clips["Throw"] = beast(human.through([(0, reaching(112, -12)), (0.12, reaching(128, -24)), (0.24, reaching(66, 34)), (0.42, reaching(50, 30)), (0.85, stand)]), jaw=18, nod=8)
    for name, poses in clips.items():
        out.clip(name, poses)
    out.glb.save(os.path.join(human.OUT, "hybrid.glb"))


def wolf_shapes():
    at = {n: V(*p) for n, (_, p) in WOLF.items()}
    b = lambda bone, a, c, ra, rb, **kw: Shape(bone, a, c, ra, rb, **kw)
    back = (0, -0.25, -1)
    shapes = [
        b("pelvis", (0, 0.95, -0.66), (0, 0.97, -0.46), 0.150, 0.158, k=0.10, fur=0.050, tone=DARK, comb=back),
        b("spine_01", (0, 0.95, -0.40), (0, 0.93, -0.14), 0.155, 0.185, k=0.10, fur=0.050, tone=DARK, comb=back),
        b("spine_02", (0, 0.92, -0.10), (0, 0.88, 0.14), 0.190, 0.225, k=0.10, fur=0.055, tone=DARK, comb=back),
        b("spine_03", (0, 0.88, 0.20), (0, 0.90, 0.42), 0.232, 0.190, k=0.10, fur=0.070, tone=DARK, comb=back),
        b("spine_03", (0, 1.11, 0.16), (0, 1.13, 0.40), 0.085, 0.115, k=0.12, fur=0.105, tone=COAL, comb=(0, 0.25, -1)),
        b("spine_02", (0, 1.06, -0.20), (0, 1.10, 0.10), 0.055, 0.075, k=0.12, fur=0.085, tone=COAL, comb=(0, 0.2, -1)),
        b("spine_02", (0, 0.78, -0.18), (0, 0.72, 0.16), 0.090, 0.130, k=0.10, fur=0.060, tone=SILVER, comb=(0, -0.6, -1)),
        b("spine_03", (0, 0.74, 0.30), (0, 0.96, 0.58), 0.125, 0.125, k=0.14, fur=0.085, tone=SILVER, comb=(0, -1, -0.3)),
        b("neck_01", (0, 1.04, 0.46), (0, 1.27, 0.76), 0.190, 0.125, k=0.10, fur=0.110, tone=DARK, comb=(0, -0.3, -1)),
        b("neck_01", (0, 1.17, 0.42), (0, 1.36, 0.70), 0.090, 0.080, k=0.08, fur=0.120, tone=COAL, comb=(0, 0.2, -1)),
        b("clavicle_l", (0.10, 1.05, 0.32), (0.16, 0.84, 0.46), 0.110, 0.115, k=0.08, fur=0.060, tone=DARK, comb=(0.1, -1, -0.5)),
        b("upperarm_l", at["upperarm_l"], at["lowerarm_l"], 0.112, 0.074, k=0.07, fur=0.045, tone=DARK, comb=(0.1, -1, -0.5)),
        b("lowerarm_l", at["lowerarm_l"], at["hand_l"], 0.070, 0.042, k=0.05, fur=0.026, tone=DARK, comb=(0, -1, -0.45)),
        b("hand_l", at["hand_l"], at["palm_l"] + V(0, 0.01, 0), 0.043, 0.048, k=0.04, fur=0.014, tone=COAL, comb=(0, -1, -0.2)),
        b("thigh_l", at["thigh_l"] + V(-0.01, 0.0, 0.0), at["calf_l"], 0.148, 0.088, k=0.09, fur=0.050, tone=DARK, comb=(0.1, -1, -0.6)),
        b("calf_l", at["calf_l"], at["foot_l"], 0.082, 0.040, k=0.05, fur=0.036, tone=DARK, comb=(0, -1, -0.5)),
        b("foot_l", at["foot_l"], at["ball_l"] + V(0, 0.01, 0), 0.040, 0.044, k=0.04, fur=0.016, tone=COAL, comb=(0, -1, -0.2)),
        b("tail_01", (0, 0.99, -0.74), at["tail_02"], 0.060, 0.062, k=0.06, fur=0.070, tone=DARK, comb=(0, -0.7, -1)),
        b("tail_02", at["tail_02"], at["tail_03"], 0.062, 0.062, k=0.05, fur=0.085, tone=DARK, comb=(0, -1, -0.5)),
        b("tail_03", at["tail_03"], at["tail_04"], 0.060, 0.050, k=0.05, fur=0.085, tone=DARK, comb=(0, -1, -0.3)),
        b("tail_04", at["tail_04"], (0, 0.36, -1.11), 0.046, 0.020, k=0.05, fur=0.080, tone=COAL, comb=(0, -1, 0)),
    ]
    details = []
    for paw, x0, z0, wide in (("palm_l", 0.17, 0.39, 1.15), ("ball_l", 0.16, -0.70, 1.0)):
        for i, dx in enumerate((-0.045, -0.016, 0.016, 0.045)):
            dx *= wide
            reach = 0.088 if i in (1, 2) else 0.066
            tip = V(x0 + dx * 1.25, 0.026, z0 + reach)
            shapes.append(b(paw, (x0 + dx * 0.8, 0.050, z0 + 0.005), tip, 0.030, 0.024, k=0.018, fur=0.008, tone=COAL, comb=(0, -0.3, 1)))
            for m in (1, -1):
                f = V(m, 1, 1)
                details.append(("Claws", paw if m > 0 else paw[:-1] + "r", *spike((tip + V(0, 0.008, 0.012)) * f, (tip + V(dx * 0.1, 0.004, 0.078)) * f, 0.0095, 0.022)))
    return both_sides(shapes + head_shapes(WOLF_HEAD, WOLF_HEAD_SIZE, 0.10)), details + head_details(WOLF_HEAD, WOLF_HEAD_SIZE)


# How the wolf stands. Angles in degrees, distances in metres. Paws: (sideways, up, forward,
# heel lean, toe curl). Lean tips the part above the paw forward, curl bends the toes down.
STAND = {"y": 0.0, "z": 0.0, "pelvis": 0.0, "chest": 0.0, "neck": 0.0, "head": 0.0, "look": 0.0, "roll": 0.0, "jaw": -13.0, "ears": 0.0,
         "tail": 0.0, "wag": 0.0, "fl": (0.17, 0.0, 0.40, -8, 0), "fr": (-0.17, 0.0, 0.40, -8, 0),
         "hl": (0.16, 0.0, -0.70, -12, 0), "hr": (-0.16, 0.0, -0.70, -12, 0)}


def stance(rig, **change):
    """A wolf pose from the settings in STAND. Positive pitch lifts the nose."""
    s = {**STAND, **change}
    p = Pose(rig)
    p.hips = rig.rest_pos["pelvis"] + V(0, s["y"], s["z"])
    lift = lambda degrees: rot("x", -degrees)
    roll = rot("z", s["roll"])
    p.set_branch("pelvis", roll @ lift(s["pelvis"]))
    for bone, share in (("spine_01", 0.3), ("spine_02", 0.65), ("spine_03", 1.0)):
        p.turn[bone] = roll @ lift(s["pelvis"] + (s["chest"] - s["pelvis"]) * share)
    chest = p.turn["spine_03"]
    neck = rot("y", s["look"] * 0.5) @ lift(s["chest"] * 0.5 + s["neck"])
    p.set_branch("neck_01", neck)
    p.set_branch("Head", rot("y", s["look"]) @ lift(s["head"]))
    p.turn["jaw"] = p.turn["Head"] @ rot("x", s["jaw"])
    for side in "lr":
        p.turn[f"ear_{side}"] = p.turn["Head"] @ rot("x", s["ears"])
    for i, bone in enumerate(("tail_01", "tail_02", "tail_03", "tail_04")):
        p.turn[bone] = rot("y", s["wag"] * (i + 1) / 2.5) @ lift(s["tail"] * (1 - 0.12 * i)) @ p.turn["pelvis"]
    for side in "lr":
        p.turn[f"clavicle_{side}"] = chest
        for leg, bones, pole in (("f", FORE, V(0, 0, -1)), ("h", HIND, V(0, 0, 1))):
            x, y, z, lean, curl = s[leg + side]
            names = [f"{n}_{side}" for n in bones]
            _, pos = p.world()
            shank = rot("x", lean) @ V(0, np.linalg.norm(rig.rest_pos[names[2]] - rig.rest_pos[names[3]]), 0)
            aim_leg(p, names, chest if leg == "f" else p.turn["pelvis"], pos[names[0]], V(x, 0.055 + y, z), shank, pole)
            p.turn[names[3]] = rot("x", curl)
    return p


def mix_stance(a, b, t):
    out = {}
    for key in STAND:
        va, vb = a.get(key, STAND[key]), b.get(key, STAND[key])
        out[key] = tuple(np.array(va) * (1 - t) + np.array(vb) * t) if isinstance(va, tuple) else va * (1 - t) + vb * t
    return out


def keyed(rig, keys, loop=False):
    """Poses at FPS through (seconds, settings) keys, easing in and out of each."""
    out = []
    for f in range(round(keys[-1][0] * FPS) + 1):
        t = f / FPS
        i = min(max(sum(k[0] <= t for k in keys) - 1, 0), len(keys) - 2)
        (ta, a), (tb, b) = keys[i], keys[i + 1]
        u = np.clip((t - ta) / (tb - ta), 0, 1)
        out.append(stance(rig, **mix_stance(a, b, u * u * (3 - 2 * u))))
    if loop:
        out[-1] = out[0]
    return out


def paw_path(phase, duty, travel, height, centre):
    """One paw through a stride: planted and moving back, then swinging forward."""
    x, z = centre
    if phase < duty:
        u = phase / duty
        return (x, 0.0, z + travel * (0.5 - u), -30 * (u - 0.35), np.clip((u - 0.75) * 4, 0, 1) * 20)
    u = (phase - duty) / (1 - duty)
    ease = u - np.sin(2 * np.pi * u) / (2 * np.pi) * 0.8
    tuck = np.sin(np.pi * u) ** 0.8
    return (x, height * tuck, z + travel * (ease - 0.5), -20 + 45 * np.sin(np.pi * u) * (1 - u) * 1.6 - 12 * u, 65 * np.sin(np.pi * min(u * 1.15, 1)))


def wolf_gait(rig, frames, duty, travel, height, phases, body):
    out = []
    for f in range(frames + 1):
        t = f / frames
        s = body(t % 1.0)
        for paw, start in phases.items():
            x, _, z, _, _ = STAND[paw]
            s[paw] = paw_path((t - start) % 1.0, duty, travel, height, (x * s.pop("narrow_" + paw, 0.8), z + s.get("z", 0)))
        s.pop("z", None)
        out.append(stance(rig, **s))
    out[-1] = out[0]
    return out


def wolf_clips(rig):
    fine = 4
    wave = lambda t, turns=1, shift=0.0: np.sin(2 * np.pi * (t * turns - shift))
    idle = []
    count = 90
    for f in range(count + 1):
        t = f / count
        idle.append(stance(rig, y=-0.008 + 0.006 * wave(t, 2), chest=0.8 * wave(t, 2), neck=1.5 * wave(t, 2, 0.1), look=9 * wave(t) + 4 * wave(t, 2, 0.3),
                           head=2 * wave(t, 1, 0.2), jaw=-12 + 2 * wave(t, 2), ears=6 * max(wave(t, 3), 0) ** 6, wag=7 * wave(t, 1, 0.1)))
    idle[-1] = idle[0]
    walk_body = lambda t: {"y": -0.03 + 0.012 * wave(t, 2, 0.1), "pelvis": 1.5 * wave(t, 2), "chest": 1.5 * wave(t, 2, 0.4), "roll": 1.8 * wave(t),
                           "neck": -8 + 2.5 * wave(t, 2, 0.2), "head": -4 + 1.5 * wave(t, 2, 0.3), "wag": 8 * wave(t), "tail": -4}
    walk = wolf_gait(rig, 30, 0.64, 0.90, 0.13, {"hl": 0.0, "fl": 0.25, "hr": 0.5, "fr": 0.75}, walk_body)

    def run_body(t):
        flex = wave(t, 1, 0.15)  # 1 when stretched out, -1 when gathered
        return {"y": -0.09 + 0.055 * wave(t, 2, 0.20), "pelvis": -7 - 15 * -flex, "chest": -2 + 8 * wave(t, 1, 0.98), "neck": -12 + 5 * wave(t, 1, 0.45),
                "head": -6 + 3 * wave(t, 1, 0.4), "jaw": -6 + 3 * wave(t), "ears": -26, "tail": -52 + 10 * flex, "z": 0.05 * flex}
    # A paw covers 30 cm in a thirtieth of a second, so this one is stored more finely.
    run = wolf_gait(rig, 14 * fine, 0.27, 1.15, 0.24, {"hl": 0.0, "hr": 0.11, "fl": 0.47, "fr": 0.60}, run_body)

    paws = lambda **k: {n: tuple(np.array(STAND[n]) + np.array(d)) for n, d in k.items()}
    gather = {"y": -0.20, "pelvis": 10, "chest": 4, "neck": -10, "head": 2, "ears": -20, "tail": -20}
    stretch = {"y": 0.02, "pelvis": 10, "chest": 14, "neck": -4, "head": 4, "ears": -26, "tail": -45,
               **paws(fl=(0, 0.42, 0.34, 40, 40), fr=(0, 0.36, 0.26, 45, 45), hl=(0, 0.10, -0.46, -52, -30), hr=(0, 0.10, -0.42, -52, -30))}
    glide = {"y": 0.04, "pelvis": -4, "chest": 3, "neck": -6, "head": 2, "ears": -26, "tail": -38,
             **paws(fl=(0, 0.30, 0.28, 20, 25), fr=(0, 0.34, 0.16, 30, 35), hl=(0, 0.34, -0.10, -40, 30), hr=(0, 0.30, -0.18, -45, 25))}
    glide_2 = {**glide, "pelvis": -6, "tail": -32, "neck": -4}
    pound = {"y": -0.16, "pelvis": -10, "chest": -12, "neck": -2, "head": 3, "ears": -10, "tail": -30, **paws(fl=(0.03, 0, 0.12, 0, 0), fr=(-0.03, 0, 0.10, 0, 0))}
    low = {"y": -0.34, "chest": -3, "neck": -20, "head": 4, "ears": -34, "tail": -8, "jaw": -6,
           **paws(fl=(0.08, 0, 0.26, 8, 0), fr=(-0.08, 0, 0.14, 8, 0), hl=(0.08, 0, 0.10, -30, 0), hr=(-0.08, 0, 0.22, -30, 0))}
    low_2 = {**low, "y": -0.33, "neck": -18, **paws(fl=(0.08, 0, 0.14, 8, 0), fr=(-0.08, 0, 0.26, 8, 0), hl=(0.08, 0, 0.22, -30, 0), hr=(-0.08, 0, 0.10, -30, 0))}
    dart = {"y": -0.30, "pelvis": -4, "chest": -2, "neck": -18, "head": 4, "ears": -36, "tail": -55,
            **paws(fl=(0, 0.12, 0.42, 25, 25), fr=(0, 0.06, 0.34, 20, 20), hl=(0, 0.04, -0.38, -60, -20), hr=(0, 0.04, -0.30, -60, -20))}
    reach = {"y": 0.0, "pelvis": 44, "chest": 40, "neck": 0, "head": 18, "ears": -20, "tail": 10,
             **paws(fl=(0, 0.92, 0.18, 0, -10), fr=(0, 0.78, 0.10, 0, -10), hl=(0, 0.10, 0.18, -30, 0), hr=(0, 0.02, 0.05, -35, 0))}
    haul = {"y": -0.10, "z": 0.06, "pelvis": 26, "chest": 10, "neck": -8, "head": 6, "ears": -20, "tail": -20,
            **paws(fl=(0, 0.06, 0.12, 0, 0), fr=(0, 0.02, 0.16, 0, 0), hl=(0, 0.28, 0.38, -40, 20), hr=(0, 0.06, 0.06, -40, 0))}
    coil = {"y": -0.10, "z": -0.13, "pelvis": 3, "chest": -5, "neck": -14, "head": 4, "jaw": -4, "ears": -34, "tail": -30}
    snap_open = {"y": -0.06, "z": 0.18, "pelvis": 0, "chest": 4, "neck": -16, "head": 14, "jaw": 24, "ears": -36, "tail": -44,
                 **paws(fl=(0, 0.02, 0.30, 0, 0), fr=(0, 0, 0.18, 0, 0))}
    snap_shut = {**snap_open, "z": 0.26, "head": -10, "jaw": -13, "neck": -26, "chest": -6}
    wind_up = {"y": -0.04, "z": -0.05, "pelvis": 6, "chest": 16, "neck": -10, "head": -2, "look": -16, "roll": 6, "jaw": 8, "ears": -30, "tail": -20,
               **paws(fr=(-0.16, 0.62, 0.20, 30, 30))}
    swipe = {"y": -0.07, "z": 0.14, "pelvis": 2, "chest": 2, "neck": -14, "head": -4, "look": 20, "roll": -7, "jaw": 14, "ears": -34, "tail": -34,
             **paws(fr=(0.34, 0.22, 0.52, 20, -20))}
    fangs = {**stretch, "jaw": 26, "head": 10, "neck": -14, "chest": 6, "pelvis": 2,
             **paws(fl=(0.05, 0.50, 0.52, 60, -15), fr=(-0.05, 0.50, 0.52, 60, -15), hl=(0, 0.16, -0.50, -58, -30), hr=(0, 0.16, -0.46, -58, -30))}
    wrench = {"y": -0.12, "pelvis": 8, "chest": 18, "neck": 20, "head": 34, "look": -22, "roll": -9, "jaw": 22, "ears": -36, "tail": 14}
    wrench_2 = {**wrench, "look": 26, "roll": 11, "chest": 22, "jaw": 28}
    curl = {"y": -0.42, "pelvis": -16, "chest": -10, "neck": -42, "head": -48, "jaw": -4, "ears": -30, "tail": 20,
            **paws(fl=(0.04, 0, 0.02, 12, 0), fr=(-0.04, 0, -0.04, 12, 0), hl=(0.06, 0, 0.20, -30, 0), hr=(-0.06, 0, 0.16, -30, 0))}
    shudder = {**curl, "y": -0.36, "roll": 6, "neck": -30, "head": -30, "jaw": 14, "look": 14}
    flinch = {"y": -0.14, "z": -0.15, "pelvis": -8, "chest": 11, "neck": 10, "head": -20, "look": 34, "roll": 12, "jaw": 12, "ears": -36, "tail": -30}
    sink = {"y": -0.30, "pelvis": -8, "chest": -8, "neck": -26, "head": -10, "roll": 9, "jaw": 2, "ears": -30, "tail": -16,
            **paws(fl=(0.08, 0, 0.22, 8, 0), fr=(-0.06, 0, 0.10, 8, 0), hl=(0.10, 0, 0.16, -30, 0), hr=(-0.08, 0, 0.10, -30, 0))}
    lain = {"y": -0.50, "pelvis": -2, "chest": -7, "neck": -66, "head": -12, "roll": 14, "look": 12, "jaw": -4, "ears": -24, "tail": -26,
            **paws(fl=(0.12, 0, 0.36, 10, 0), fr=(-0.10, 0, 0.26, 10, 0), hl=(0.16, 0, 0.24, -30, 0), hr=(-0.12, 0, 0.18, -30, 0))}
    bristle = {"y": -0.15, "z": -0.04, "pelvis": 6, "chest": -8, "neck": -22, "head": 8, "jaw": 12, "ears": -38, "tail": 12,
               **paws(fl=(0.05, 0, 0.10, 0, 0), fr=(-0.05, 0, 0.04, 0, 0), hl=(0.05, 0, -0.06, -6, 0), hr=(-0.05, 0, 0.04, -6, 0))}
    shake_l = {"y": -0.10, "z": 0.05, "pelvis": 4, "chest": 6, "neck": -2, "head": 6, "look": 48, "roll": 13, "jaw": 4, "ears": -36, "tail": -10}
    shake_r = {**shake_l, "look": -48, "roll": -13}
    howl = {"y": -0.02, "pelvis": 4, "chest": 15, "neck": 26, "head": 58, "jaw": 12, "ears": -30, "tail": -10}
    return {
        "Idle_Loop": (idle, 1), "Walk_Loop": (walk, 1), "Sprint_Loop": (run, fine),
        "Jump_Start": (keyed(rig, [(0, gather), (0.13, stretch), (0.34, glide)]), 1),
        "Jump_Air_Loop": (keyed(rig, [(0, glide), (0.5, glide_2), (1.0, glide)], True), 1),
        "Jump_Land": (keyed(rig, [(0, glide), (0.10, pound), (0.24, gather), (0.55, {})]), 1),
        "Dart_Start": (keyed(rig, [(0, gather), (0.10, dart), (0.32, dart), (0.45, low)]), 1),
        "Low_Loop": (keyed(rig, [(0, low), (0.4, low_2), (0.8, low)], True), 1),
        "Dart_End": (keyed(rig, [(0, low), (0.3, {})]), 1),
        "Climb": (keyed(rig, [(0, gather), (0.14, reach), (0.34, reach), (0.52, haul), (0.70, {})]), 1),
        "Bite": (keyed(rig, [(0, {}), (0.12, coil), (0.23, snap_open), (0.29, snap_shut), (0.36, snap_shut), (0.60, {})]), 1),
        "Swipe": (keyed(rig, [(0, {}), (0.14, wind_up), (0.25, swipe), (0.33, swipe), (0.60, {})]), 1),
        "Pounce": (keyed(rig, [(0, gather), (0.12, fangs), (0.70, fangs)]), 1),
        "Guard_Loop": (keyed(rig, [(0, bristle), (0.5, {**bristle, "jaw": 17, "y": -0.16}), (1.0, bristle)], True), 1),
        "Howl": (keyed(rig, [(0, {}), (0.10, gather), (0.34, howl), (0.95, {**howl, "jaw": 20}), (1.25, {})]), 1),
        "Grab": (keyed(rig, [(0, {}), (0.10, coil), (0.20, snap_open), (0.27, snap_shut), (0.40, shake_l)]), 1),
        "Shake": (keyed(rig, [(0, shake_l), (0.14, shake_r), (0.28, shake_l), (0.42, shake_r), (0.56, shake_l), (0.70, shake_r), (0.84, {**shake_l, "look": 62, "jaw": 20}), (1.10, {})]), 1),
        "Hurt": (keyed(rig, [(0, {}), (0.08, flinch), (0.20, flinch), (0.48, {})]), 1),
        "Fall": (keyed(rig, [(0, {}), (0.10, flinch), (0.42, sink), (0.62, lain), (0.72, {**lain, "y": -0.45}), (0.90, lain)]), 1),
        "Change_Out": (keyed(rig, [(0, {}), (0.18, shudder), (0.30, curl), (0.42, wrench), (0.50, wrench), (0.64, curl), (0.80, wrench_2), (0.88, wrench_2), (1.02, shudder), (1.20, curl)]), 1),
        "Change_In": (keyed(rig, [(0, curl), (0.16, shudder), (0.45, howl), (0.80, howl), (1.05, {})]), 1),
    }


def build_wolf():
    human.OUT = os.path.join(CHARACTERS, "wolf")
    os.makedirs(human.OUT, exist_ok=True)
    rig = MadeRig(WOLF)
    out = Output(rig)
    print("wolf")
    shapes, details = wolf_shapes()
    write_body(out, shapes, 0.011, 9000)
    write_details(out, details)
    for name, (poses, rate) in wolf_clips(rig).items():
        out.clip(name, poses, rate)
    out.glb.save(os.path.join(human.OUT, "wolf.glb"))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    which = sys.argv[2] if len(sys.argv) > 2 else "both"
    if which in ("hybrid", "both"):
        build_hybrid(sys.argv[1])
    if which in ("wolf", "both"):
        build_wolf()

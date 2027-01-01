"""Builds assets/characters/hunter/hunter.glb from the Quaternius packs.

    python3 tools/build_hunter.py <folder with the extracted packs>

The folder must contain "Universal Base Characters[Standard]" and
"Universal Animation Library 2[Standard]". Needs NumPy and Pillow.

What it does:
  1. Moves the library's clips onto the hunter's skeleton (the two rest poses differ).
  2. Makes the clips Library 2 lacks: idle, walk and sprint. To use Library 1's
     versions instead, point CLIPS at them and delete the matching make_* call.
  3. Grows a jacket, jeans and boots out of the body mesh and paints them.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gltf_io import GlbWriter, Gltf  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "characters", "hunter")
FPS = 30

# game clip: (library clip, first second, last second, playback rate).
# Godot loops clips that end in _Loop and drops the ending, so Walk_Loop is "Walk" in game.
CLIPS = {
    "Jump_Start": ("NinjaJump_Start", 0.06, 0.40, 1.0),
    "Jump_Air_Loop": ("NinjaJump_Idle_Loop", 0.0, 2.0, 1.0),
    "Jump_Land": ("NinjaJump_Land", 0.12, 1.20, 1.0),
    "Slide_Start": ("Slide_Start", 0.0, 0.50, 1.0),
    "Slide_Hold_Loop": ("Slide_Loop", 0.0, 2.0, 1.0),
    "Slide_Exit": ("Slide_Exit", 0.0, 0.50, 1.0),
    "Climb": ("ClimbUp_1m", 0.0, 0.67, 1.0),
    "Phone_Loop": ("Idle_TalkingPhone_Loop", 0.0, 2.93, 1.0),
    "Read_Loop": ("Idle_FoldArms_Loop", 0.0, 2.5, 1.0),
}


# ---------------------------------------------------------------- rotations

def quat_to_mat(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
                     2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
                     2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1).reshape(x.shape + (3, 3))


def mat_to_quat(m):
    """Unit quaternion (x, y, z, w) of one rotation matrix."""
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0],
                  [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3
    _, vectors = np.linalg.eigh(k)
    return vectors[:, -1]


def rot(axis, degrees):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]),
            "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]),
            "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


def slerp(a, b, t):
    """Blend between two rotation matrices."""
    qa, qb = mat_to_quat(a), mat_to_quat(b)
    d = qa @ qb
    if d < 0:
        qb, d = -qb, -d
    if d > 0.9995:
        q = qa + (qb - qa) * t
    else:
        angle = np.arccos(d)
        q = (np.sin((1 - t) * angle) * qa + np.sin(t * angle) * qb) / np.sin(angle)
    return quat_to_mat(q / np.linalg.norm(q))


# ----------------------------------------------------------------- skeleton

class Rig:
    """Bones in parent-first order with their rest pose in model space."""

    def __init__(self, gltf):
        self.gltf = gltf
        self.joints = gltf.json["skins"][0]["joints"]
        ibm = gltf.accessor(gltf.json["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        rest = np.linalg.inv(ibm)
        names = [gltf.nodes[j]["name"] for j in self.joints]
        by_name = dict(zip(names, rest))
        parents = {n: gltf.nodes[gltf.parent[j]]["name"] if gltf.parent.get(j) in self.joints else None
                   for n, j in zip(names, self.joints)}
        self.names, left = [], list(names)
        while left:
            ready = [n for n in left if parents[n] is None or parents[n] in self.names]
            self.names += ready
            left = [n for n in left if n not in ready]
        self.skin_order = names
        self.ibm = dict(zip(names, ibm))
        self.parent = parents
        self.rest_rot = {n: by_name[n][:3, :3] / np.linalg.norm(by_name[n][:3, :3], axis=0) for n in names}
        self.rest_pos = {n: by_name[n][:3, 3] for n in names}
        self.offset = {n: (self.rest_rot[parents[n]].T @ (self.rest_pos[n] - self.rest_pos[parents[n]])
                           if parents[n] else self.rest_pos[n]) for n in names}
        self.kids = {n: [k for k in names if parents[k] == n] for n in names}

    def below(self, bone):
        out = [bone]
        for kid in self.kids[bone]:
            out += self.below(kid)
        return out


class Pose:
    """How far each bone has turned from rest, in model space, plus the hip position.

    Working in model space means a pose copies between rigs with different rest poses.
    """

    def __init__(self, rig, turn=None, hips=None):
        self.rig = rig
        self.turn = {n: np.eye(3) for n in rig.names} if turn is None else turn
        self.hips = rig.rest_pos["pelvis"].copy() if hips is None else hips

    def copy(self):
        return Pose(self.rig, dict(self.turn), self.hips.copy())

    def bend(self, bone, r):
        """Turn a bone and everything attached to it, around model-space axes."""
        for n in self.rig.below(bone):
            self.turn[n] = r @ self.turn[n]

    def set_branch(self, bone, r):
        for n in self.rig.below(bone):
            self.turn[n] = r

    def mirrored(self):
        flip = np.diag([-1.0, 1.0, 1.0])
        swap = lambda n: n[:-1] + {"l": "r", "r": "l"}[n[-1]] if n.endswith(("_l", "_r")) else n
        return Pose(self.rig, {n: flip @ self.turn[swap(n)] @ flip for n in self.rig.names}, self.hips * [-1, 1, 1])

    def blend(self, other, t):
        return Pose(self.rig, {n: slerp(self.turn[n], other.turn[n], t) for n in self.rig.names},
                    self.hips * (1 - t) + other.hips * t)

    def world(self):
        """Model-space rotation and position of every bone."""
        rig, rots, pos = self.rig, {}, {}
        for n in rig.names:
            rots[n] = self.turn[n] @ rig.rest_rot[n]
            p = rig.parent[n]
            pos[n] = self.hips if n == "pelvis" else rig.rest_pos[n] if p is None else pos[p] + rots[p] @ rig.offset[n]
        return rots, pos

    def foot_low(self):
        """Lowest point of either foot, using sole points fixed to the foot and toe bones."""
        rots, pos = self.world()
        low = np.inf
        for s in "lr":
            for bone, points in SOLE.items():
                b = f"{bone}_{s}"
                for point in points:
                    rest = np.array(point) * [1 if s == "l" else -1, 1, 1]
                    local = self.rig.rest_rot[b].T @ (rest - self.rig.rest_pos[b])
                    low = min(low, (pos[b] + rots[b] @ local)[1])
        return low


# Points on the sole in the rest pose (left foot, metres): heel, ball, toe tip.
SOLE = {"foot": [(0.114, 0.0, -0.135), (0.114, 0.0, 0.03)], "ball": [(0.114, 0.0, 0.055), (0.114, 0.0, 0.125)]}


def read_clip(library, rig, clip):
    """All poses of a library clip at FPS, moved onto the hunter's rig."""
    source = Rig(library) if not hasattr(library, "rig") else library.rig
    library.rig = source
    anim = next(a for a in library.json["animations"] if a["name"] == clip)
    tracks, length = {}, 0.0
    for ch in anim["channels"]:
        s = anim["samplers"][ch["sampler"]]
        times = library.accessor(s["input"])[:, 0]
        length = max(length, times[-1])
        tracks[(library.nodes[ch["target"]["node"]]["name"], ch["target"]["path"])] = (times, library.accessor(s["output"]))
    leg = lambda r: r.rest_pos["pelvis"][1]
    scale = leg(rig) / leg(source)
    poses = []
    for t in np.arange(0, length + 1e-4, 1 / FPS):
        rots, turn = {}, {}
        for n in source.names:
            node = library.nodes[library.index[n]]
            q = node.get("rotation", [0, 0, 0, 1])
            if (n, "rotation") in tracks:
                times, values = tracks[(n, "rotation")]
                k = min(np.searchsorted(times, t, side="right"), len(times) - 1)
                lo = max(k - 1, 0)
                f = 0 if times[k] == times[lo] else np.clip((t - times[lo]) / (times[k] - times[lo]), 0, 1)
                a, b = values[lo], values[k]
                q = a * (1 - f) + (b if a @ b > 0 else -b) * f
                q = q / np.linalg.norm(q)
            local = quat_to_mat(q)
            p = source.parent[n]
            rots[n] = rots[p] @ local if p else local
            turn[n] = rots[n] @ source.rest_rot[n].T
        times, values = tracks[("pelvis", "translation")]
        hips = np.array([np.interp(t, times, values[:, i]) for i in range(3)])
        hips = source.rest_rot["root"] @ hips
        poses.append(Pose(rig, turn, hips * scale))
    return poses


def ground(poses, lift=None):
    """Raise or lower the hips so the lower foot meets the floor (plus an optional lift)."""
    for i, p in enumerate(poses):
        p.hips[1] += (0 if lift is None else lift[i]) - p.foot_low()
    return poses


# ------------------------------------------------------- clips made here

def curve(points):
    """Smooth closed curve through (percent of stride, value) keys."""
    x, y = np.array(points, float).T
    n = len(x)
    x = np.concatenate([x - 100, x, x + 100])
    y = np.tile(y, 3)
    slope = np.gradient(y, x)

    def at(percent):
        percent = percent % 100
        k = np.searchsorted(x, percent, side="right") - 1
        h = x[k + 1] - x[k]
        t = (percent - x[k]) / h
        return ((2 * t ** 3 - 3 * t ** 2 + 1) * y[k] + (t ** 3 - 2 * t ** 2 + t) * h * slope[k]
                + (-2 * t ** 3 + 3 * t ** 2) * y[k + 1] + (t ** 3 - t ** 2) * h * slope[k + 1])
    assert n > 2
    return at


# Joint angles in degrees through one stride, starting at that foot's heel strike.
# Positive hip = thigh forward, knee = bend, ankle = toes up, toe = toes bent back.
WALK = {
    "hip": curve([(0, 32), (12, 26), (30, 5), (50, -18), (60, -11), (73, 17), (87, 34)]),
    "knee": curve([(0, 5), (13, 18), (38, 6), (50, 11), (60, 36), (72, 60), (86, 26), (96, 4)]),
    "ankle": curve([(0, 1), (7, -6), (28, 7), (46, 13), (61, -16), (74, 0), (88, 3)]),
    "toe": curve([(0, 8), (10, 0), (38, 0), (52, 24), (61, 18), (72, 0), (88, 6)]),
}
SPRINT = {
    "hip": curve([(0, 45), (14, 24), (30, -11), (38, -24), (50, -14), (66, 34), (82, 66), (92, 60)]),
    "knee": curve([(0, 20), (13, 38), (28, 24), (37, 18), (52, 72), (66, 112), (80, 84), (92, 32)]),
    "ankle": curve([(0, 2), (14, 20), (28, 6), (38, -24), (52, -14), (70, 4), (90, 6)]),
    "toe": curve([(0, 6), (12, 0), (24, 8), (36, 28), (46, 6), (70, 0), (90, 4)]),
}


def pose_leg(pose, side, table, percent, pelvis):
    """Point one leg using the joint table. Angles add up from the hips down."""
    hip, knee, ankle, toe = (table[k](percent) for k in ("hip", "knee", "ankle", "toe"))
    splay = rot("y", 5 if side == "l" else -5)
    pose.set_branch(f"thigh_{side}", pelvis @ splay @ rot("x", -hip))
    pose.set_branch(f"calf_{side}", pelvis @ splay @ rot("x", -hip + knee))
    pose.set_branch(f"foot_{side}", pelvis @ splay @ rot("x", -hip + knee - ankle))
    pose.set_branch(f"ball_{side}", pelvis @ splay @ rot("x", -hip + knee - ankle - toe))


def turn_torso(pose, base, pelvis, lean, twist):
    """Stand the base pose's upper body on a new pelvis, twisting gradually up the spine."""
    pose.turn["pelvis"] = pelvis
    for bone, share in (("spine_01", 0.3), ("spine_02", 0.65), ("spine_03", 1.0)):
        r = rot("y", twist * share) @ rot("x", lean * share)
        pose.turn[bone] = r @ base.turn[bone]
        for kid in pose.rig.kids[bone]:
            if kid not in ("spine_02", "spine_03"):
                for n in pose.rig.below(kid):
                    pose.turn[n] = r @ base.turn[n]
    for n in ("neck_01", "Head"):  # eyes stay on the road
        pose.turn[n] = rot("y", twist * 0.25) @ rot("x", lean * 0.35) @ base.turn[n]


def make_idle(library, rig):
    """The library's head-shake idle with the head held still, so only the body breathes."""
    poses = read_clip(library, rig, "Idle_No_Loop")
    count = len(poses) - 1
    calm = poses[0]
    out = []
    for i in range(count + 1):
        p = poses[i].copy()
        sway = np.sin(2 * np.pi * i / count)
        p.turn["neck_01"] = rot("y", 1.5 * sway) @ calm.turn["neck_01"]
        p.turn["Head"] = rot("y", 4 * sway) @ rot("x", 1.0 * np.cos(2 * np.pi * i / count)) @ calm.turn["Head"]
        out.append(p)
    out[-1] = out[0]
    return ground(out)


def make_walk(stand, rig, frames=32):
    out = []
    for i in range(frames + 1):
        percent = 100.0 * i / frames
        wave = np.sin(2 * np.pi * percent / 100)
        swing = np.cos(2 * np.pi * percent / 100)  # 1 when the left heel lands
        p = stand.copy()
        pelvis = rot("y", -5 * swing) @ rot("z", -3 * wave)
        turn_torso(p, stand, pelvis, 3, 6 * swing)
        for side, sign in (("l", 1), ("r", -1)):
            pose_leg(p, side, WALK, percent + (0 if side == "l" else 50), pelvis)
            forward = -sign * swing  # arms oppose legs
            p.bend(f"upperarm_{side}", rot("x", -20 * forward + 2))
            p.bend(f"lowerarm_{side}", rot("x", -10 - 9 * forward))
        p.hips = rig.rest_pos["pelvis"] + [0.018 * wave, 0, 0]
        out.append(p)
    return ground(out)


def make_sprint(library, rig, frames=20):
    """Upper body from the running pose that opens the library's slide, mirrored each step."""
    left = read_clip(library, rig, "Slide_Start")[0]
    right = left.mirrored()
    out, lift = [], []
    for i in range(frames + 1):
        percent = 100.0 * i / frames
        swing = np.cos(2 * np.pi * percent / 100)
        base = right.blend(left, 0.5 + 0.5 * np.sign(swing) * abs(swing) ** 0.8)
        p = base.copy()
        pelvis = rot("y", -9 * swing) @ rot("x", 8)
        turn_torso(p, base, pelvis, 5, 3 * swing)
        for side in "lr":
            pose_leg(p, side, SPRINT, percent + (0 if side == "l" else 50), pelvis)
        p.hips = rig.rest_pos["pelvis"].copy()
        step = percent % 50  # each foot is down for the first 38% of its stride
        air = np.clip((step - 36) / 14, 0, 1)
        lift.append(0.07 * np.sin(np.pi * air))
        out.append(p)
    return ground(out, lift)


def cut_clip(library, rig, name, stand):
    source, start, end, rate = CLIPS[name]
    poses = read_clip(library, rig, source)
    first, last = round(start * FPS), min(round(end * FPS), len(poses) - 1)
    poses = [p.copy() for p in poses[first : last + 1]]
    if name in ("Jump_Start", "Jump_Air_Loop"):
        # The library's jump is a tight ninja tuck. Loosen it into an ordinary jump.
        poses = [p.blend(stand, 0.42) for p in poses]
    if name == "Jump_Land":
        poses = [p.blend(stand, 0.42 * (1 - i / (len(poses) - 1))) for i, p in enumerate(poses)]
    if name.startswith("Jump") or name in ("Phone_Loop", "Read_Loop"):
        ground(poses)  # physics lifts the body in a jump, so take the lift out of the clip
    if name.endswith("_Loop"):
        poses[-1] = poses[0]
    return poses, rate


def strike(library, rig, clip, start, end, mirrored=False):
    """A blow from the library, kept on the spot. The game moves the body forward itself."""
    poses = [p.copy() for p in read_clip(library, rig, clip)[round(start * FPS) : round(end * FPS) + 1]]
    if mirrored:
        poses = [p.mirrored() for p in poses]
    for p in poses:
        p.hips[[0, 2]] = rig.rest_pos["pelvis"][[0, 2]]
    return poses


def through(keys):
    """Poses at FPS through (seconds, pose) keys, easing in and out of each."""
    out = []
    for f in range(round(keys[-1][0] * FPS) + 1):
        t = f / FPS
        i = min(max(sum(k[0] <= t for k in keys) - 1, 0), len(keys) - 2)
        (ta, a), (tb, b) = keys[i], keys[i + 1]
        u = np.clip((t - ta) / (tb - ta), 0, 1)
        out.append(a.blend(b, u * u * (3 - 2 * u)))
    return out


def make_change_out(library, rig, stand):
    """Fights it: doubles over, is wrenched back, twice, and goes down. The model is swapped at the end."""
    pain = read_clip(library, rig, "Chest_Open")
    low, lower = pain[15].copy(), pain[17].copy()
    for p, twist, dip in ((low, 9, 0.03), (lower, -9, 0.12)):
        for bone in ("spine_02", "spine_03", "neck_01"):
            p.bend(bone, rot("x", 9) @ rot("y", twist / 2))
        p.hips[1] -= dip
    keys = [(0, stand), (0.18, low), (0.28, lower)]
    for at, twist, back in ((0.42, 16, 26), (0.80, -20, 36)):
        wrench = stand.blend(low, 0.25)
        for bone in ("spine_01", "spine_02", "spine_03", "neck_01", "Head"):
            wrench.bend(bone, rot("x", -back * (0.5 if bone == "spine_01" else 0.8)) @ rot("y", twist / 4))
        for side, sign in (("l", 1), ("r", -1)):
            wrench.bend(f"upperarm_{side}", rot("x", 34 - twist * sign) @ rot("z", 44 * sign))
            wrench.bend(f"lowerarm_{side}", rot("x", -34 + twist * sign))
        keys += [(at, wrench), (at + 0.07, wrench.blend(low, 0.12)), (at + 0.20, lower), (at + 0.27, low.blend(lower, 0.6))]
    return ground(through(keys + [(1.20, lower)]))


def make_fall(library, rig, stand):
    """Thrown onto the back, and stays there."""
    poses = strike(library, rig, "Hit_Knockback", 0.0, 0.66)
    return [stand.blend(p, min((i + 1) / 3, 1)) for i, p in enumerate([stand] + poses)]


def make_hurt(library, rig, stand):
    """Folds around a blow and straightens."""
    struck = stand.blend(strike(library, rig, "Hit_Knockback", 0.0, 0.1)[0], 0.55)
    for bone in ("spine_02", "spine_03", "neck_01"):
        struck.bend(bone, rot("y", 9))
    struck.bend("Head", rot("z", 14))
    return ground(through([(0, stand), (0.07, struck), (0.17, struck.blend(stand, 0.15)), (0.50, stand)]))


def make_chop(library, rig, stand):
    """Raises an axe where it can be seen, then brings it across."""
    chop = strike(library, rig, "TreeChopping_Loop", 0.0, 0.50)
    chop[0].bend("spine_03", rot("y", -14))
    raise_it = through([(0, stand), (0.28, chop[0]), (0.40, chop[0])])
    return raise_it[:-1] + chop + through([(0, chop[-1]), (0.35, stand)])[1:]


def make_stake(library, rig, stand):
    """Down on one knee over something, with all the weight on the one hand."""
    low = strike(library, rig, "Farm_PlantSeed", 0.0, 3.0)
    low = min(low, key=lambda p: p.hips[1])
    high = low.copy()
    for bone in ("spine_02", "spine_03"):
        high.bend(bone, rot("x", -16))
    high.bend("upperarm_r", rot("x", -70))
    return ground(through([(0, stand), (0.34, high), (0.50, high), (0.60, low), (0.95, low), (1.35, stand)]))


def make_change_in(library, rig, stand):
    """Comes to on hands and knees and gets up."""
    poses = [p.copy() for p in read_clip(library, rig, "LayToIdle")[22:]]
    for i, p in enumerate(poses):
        p.hips[[0, 2]] = rig.rest_pos["pelvis"][[0, 2]]
        poses[i] = p.blend(stand, np.clip((i - len(poses) + 8) / 7, 0, 1))
    return poses


# ----------------------------------------------------------------- clothes

class Body:
    def __init__(self, gltf):
        prim = next(gltf.json["meshes"][n["mesh"]]["primitives"][0] for n in gltf.nodes if n.get("name") == "SuperHero_Male")
        at = prim["attributes"]
        self.pos = gltf.accessor(at["POSITION"]).astype(float)
        self.uv = gltf.accessor(at["TEXCOORD_0"])
        self.nrm = gltf.accessor(at["NORMAL"])
        self.joints = gltf.accessor(at["JOINTS_0"]).astype(int)
        self.weights = gltf.accessor(at["WEIGHTS_0"]).astype(float)
        self.faces = gltf.accessor(prim["indices"]).reshape(-1, 3).astype(int)
        # Weld vertices the UV seams split, so smoothing does not tear the cloth.
        _, first, self.weld = np.unique(np.round(self.pos, 5), axis=0, return_index=True, return_inverse=True)
        self.weld = self.weld.reshape(-1)
        self.wpos = self.pos[first]
        self.wfaces = self.weld[self.faces]
        dense = np.zeros((len(self.wpos), 65))
        for k in range(4):
            np.add.at(dense, (np.arange(len(first)), self.joints[first][:, k]), self.weights[first][:, k])
        self.wweights = dense / dense.sum(1, keepdims=True)
        self.arm = np.abs(self.wpos[:, 0]) > 0.215


def normals(pos, faces):
    n = np.zeros_like(pos)
    fn = np.cross(pos[faces[:, 1]] - pos[faces[:, 0]], pos[faces[:, 2]] - pos[faces[:, 0]])
    for k in range(3):
        np.add.at(n, faces[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def smooth(values, faces, count, amount, keep=None):
    edges = np.unique(np.sort(np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]), axis=1), axis=0)
    degree = np.bincount(edges.reshape(-1), minlength=len(values)).astype(float)
    out = values.copy()
    for _ in range(count):
        total = np.zeros_like(out)
        np.add.at(total, edges[:, 0], out[edges[:, 1]])
        np.add.at(total, edges[:, 1], out[edges[:, 0]])
        step = out + amount * (total / np.maximum(degree, 1)[:, None] - out)
        out = np.where((degree > 0)[:, None] if keep is None else ((degree > 0) & ~keep)[:, None], step, out)
    return out


def garment(body, inside, thickness, smoothing, rim):
    """Copies the faces where inside() holds, smooths the muscles away and pushes them off the skin.

    thickness maps welded positions to metres. rim folds the open edges back to the body.
    """
    mask = inside(body.wpos)
    chosen = mask[body.wfaces].all(1)
    wfaces, faces = body.wfaces[chosen], body.faces[chosen]
    body_n = normals(body.wpos, body.wfaces)
    cloth = smooth(body.wpos, wfaces, smoothing, 0.5)
    cloth_n = smooth(body_n, wfaces, 4, 0.5)
    cloth_n /= np.maximum(np.linalg.norm(cloth_n, axis=1, keepdims=True), 1e-9)
    gap = thickness(body.wpos)
    # Smoothing shrinks the mesh; put back at least the full gap everywhere.
    out = np.einsum("ij,ij->i", cloth - body.wpos, body_n)
    cloth = cloth + cloth_n * np.maximum(gap - out, 0)[:, None]
    cloth = smooth(cloth, wfaces, 2, 0.35)
    weights = smooth(body.wweights, wfaces, 3, 0.5)

    used, remap = np.unique(faces, return_inverse=True)
    faces_out = remap.reshape(-1, 3)
    weld = body.weld[used]
    pos, uv, w = cloth[weld], body.uv[used], weights[weld]

    # Fold open edges inward so cuffs, hem and collar look thick.
    count = {}
    for f, wf in zip(faces_out, wfaces):
        for a, b in ((0, 1), (1, 2), (2, 0)):
            count.setdefault(tuple(sorted((wf[a], wf[b]))), []).append((f[a], f[b]))
    extra_faces, base = [], len(pos)
    edge_vertices = {}
    for uses in count.values():
        if len(uses) == 1:
            a, b = uses[0]
            ia, ib = (edge_vertices.setdefault(v, base + len(edge_vertices)) for v in (a, b))
            extra_faces += [(b, a, ia), (b, ia, ib)]
    if edge_vertices:
        vs = np.array(list(edge_vertices))
        inner = pos[vs] - cloth_n[weld[vs]] * rim
        pos, uv, w = np.vstack([pos, inner]), np.vstack([uv, uv[vs]]), np.vstack([w, w[vs]])
        faces_out = np.vstack([faces_out, extra_faces])
    return {"pos": pos, "uv": uv, "weights": w, "faces": faces_out, "from": chosen, "cloth_faces": len(wfaces)}


def add_collar(piece, body):
    """Turns the jacket's neck opening into a folded collar that stops either side of the shirt."""
    pos, faces = piece["pos"], piece["faces"]
    _, first, weld = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
    weld = weld.reshape(-1)
    cloth = faces[: piece["cloth_faces"]]
    count = {}
    for f in cloth:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            count.setdefault(tuple(sorted((weld[f[a]], weld[f[b]]))), []).append((f[a], f[b]))
    ring = [e[0] for e in count.values() if len(e) == 1 and all(pos[v][1] > 1.42 and abs(pos[v][0]) < 0.2 for v in e[0])]
    gap = lambda v: pos[v][2] > 0.0 and abs(pos[v][0]) < 0.05
    ring = [e for e in ring if not (gap(e[0]) or gap(e[1]))]
    vertices = sorted({v for e in ring for v in e})
    base, n = len(pos), len(vertices)
    at = {v: i for i, v in enumerate(vertices)}
    neck = np.array([0, 0, -0.03])
    outward = pos[vertices] - neck
    outward[:, 1] = 0
    outward /= np.linalg.norm(outward, axis=1, keepdims=True)
    up = np.array([0, 1.0, 0])
    rows = [pos[vertices] - outward * 0.004,
            pos[vertices] + up * 0.030 - outward * 0.002,
            pos[vertices] + up * 0.036 + outward * 0.010,
            pos[vertices] - up * 0.012 + outward * 0.046]
    angle = np.arctan2(outward[:, 0], -outward[:, 2]) / (2 * np.pi) + 0.5
    new_pos = np.vstack(rows)
    new_uv = np.vstack([np.stack([0.03 + 0.29 * angle, np.full(n, 0.03 + 0.03 * r)], 1) for r in range(len(rows))])
    new_faces = []
    for a, b in ring:
        for r in range(len(rows) - 1):
            ia, ib = base + r * n + at[a], base + r * n + at[b]
            new_faces += [(ib, ia, ia + n), (ib, ia + n, ib + n)]
    piece["pos"] = np.vstack([pos, new_pos])
    piece["uv"] = np.vstack([piece["uv"], new_uv])
    piece["weights"] = np.vstack([piece["weights"]] + [piece["weights"][vertices]] * len(rows))
    piece["faces"] = np.vstack([faces, new_faces])


def top_four(weights):
    order = np.argsort(-weights, axis=1)[:, :4]
    values = np.take_along_axis(weights, order, 1)
    return order.astype(np.uint8), (values / values.sum(1, keepdims=True)).astype(np.float32)


def position_map(pieces, size):
    """For each texel, the rest-pose position of the cloth there. Lets clothes be painted in metres."""
    out = np.full((size, size, 3), np.nan)
    for piece, f in ((piece, f) for piece in pieces for f in piece["faces"][: piece["cloth_faces"]]):
        uv = piece["uv"][f] * size - 0.5
        lo = np.maximum(np.floor(uv.min(0)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(uv.max(0)).astype(int) + 2, size)
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        (ax, ay), (bx, by), (cx, cy) = uv
        det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(det) < 1e-9:
            continue
        l0 = ((by - cy) * (xs - cx) + (cx - bx) * (ys - cy)) / det
        l1 = ((cy - ay) * (xs - cx) + (ax - cx) * (ys - cy)) / det
        l2 = 1 - l0 - l1
        m = (l0 > -0.02) & (l1 > -0.02) & (l2 > -0.02)
        p = piece["pos"][f]
        out[ys[m], xs[m]] = l0[m][:, None] * p[0] + l1[m][:, None] * p[1] + l2[m][:, None] * p[2]
    return out


def bleed(image, filled, steps=12):
    """Spread colours past the UV edges so mipmaps do not show seams."""
    image, filled = image.copy(), filled.copy()
    for _ in range(steps):
        total, count = np.zeros_like(image), np.zeros(filled.shape)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            f = np.roll(filled, (dy, dx), (0, 1))
            total += np.where(f[..., None], np.roll(image, (dy, dx), (0, 1)), 0)
            count += f
        new = ~filled & (count > 0)
        image[new] = total[new] / count[new][:, None]
        filled |= new
    return image


def noise(shape, scale, seed):
    """Soft blotchy noise from 0 to 1."""
    rng = np.random.default_rng(seed)
    small = Image.fromarray((rng.random((shape[0] // scale + 1, shape[1] // scale + 1)) * 255).astype(np.uint8))
    return np.asarray(small.resize((shape[1], shape[0]), Image.BICUBIC), float) / 255


def band(value, centre, half, soft):
    """1 within half of centre, fading to 0 over soft."""
    return np.clip((half + soft - np.abs(value - centre)) / soft, 0, 1)


def step(value, edge, soft):
    return np.clip((value - edge) / soft + 0.5, 0, 1)


def paint(size, position, painter):
    """Runs a painter over the texels that have a position. Returns colour, height and roughness."""
    filled = ~np.isnan(position[..., 0])
    p = np.where(filled[..., None], position, 0)
    colour, height, rough = painter(p, size)
    if painter is paint_top:  # the collar uses a spare corner of the texture
        c = size * 35 // 100, size * 14 // 100
        ribs = 0.5 + 0.5 * np.sin(np.arange(c[0]) * 0.8)[None, :]
        colour[: c[1], : c[0]] = np.array([0.075, 0.05, 0.035]) * (0.7 + 0.6 * ribs[..., None])
        height[: c[1], : c[0]], rough[: c[1], : c[0]], filled[: c[1], : c[0]] = ribs * 0.8, 0.95, True
    colour = bleed(colour, filled)
    height = bleed(height[..., None], filled)[..., 0]
    rough = bleed(rough[..., None], filled)[..., 0]
    return colour, height, rough


def mix(a, b, t):
    return a * (1 - t[..., None]) + np.asarray(b, float) * t[..., None]


def paint_top(p, size):
    """Waxed canvas jacket, zipped halfway over a grey T-shirt, and leather boots."""
    x, y, z = np.moveaxis(p, -1, 0)
    ax = np.abs(x)
    blotch = noise((size, size), 64, 1) * 0.6 + noise((size, size), 16, 2) * 0.4
    grain = noise((size, size), 2, 3)
    arm = ax > 0.215
    colour = np.ones((size, size, 3)) * [0.205, 0.17, 0.125]
    colour *= (0.78 + 0.44 * blotch)[..., None]
    height = 0.10 * grain + 0.25 * blotch
    rough = 0.70 + 0.15 * blotch

    seams = np.zeros((size, size))
    for s in (band(y, 1.375, 0.0012, 0.0015) * ~arm, band(y, 0.955, 0.0012, 0.0015) * ~arm,
              band(ax, 0.222, 0.0014, 0.002) * (y > 1.25), band(ax, 0.655, 0.0014, 0.002),
              band(z, -0.055, 0.0012, 0.0015) * ~arm * (y < 1.33)):
        seams = np.maximum(seams, s)
    # Chest and hand pockets.
    front = (z > 0.0) & ~arm
    px, py = ax - 0.095, y - 1.285
    box = np.maximum(np.abs(px) / 0.048, np.abs(py) / 0.055)
    seams = np.maximum(seams, band(box, 1.0, 0.025, 0.03) * front)
    seams = np.maximum(seams, band(py, 0.028, 0.0014, 0.0015) * (np.abs(px) < 0.048) * front)
    seams = np.maximum(seams, band(ax - 0.115 - (y - 1.03) * 0.35, 0, 0.0018, 0.002) * (np.abs(y - 1.03) < 0.06) * front)
    colour = mix(colour, [0.07, 0.055, 0.04], seams * 0.75)
    height -= seams * 0.5
    wear = (band(ax, 0.655, 0.02, 0.03) + band(y, 0.92, 0.02, 0.04) * ~arm) * blotch
    colour = mix(colour, [0.36, 0.31, 0.24], np.clip(wear, 0, 1) * 0.45)

    # Open front: T-shirt shows in a V down to mid-chest, zip below it.
    opening = np.clip((y - 1.14) * 0.24, 0, 0.075)
    shirt = step(opening - ax, 0.0, 0.004) * front * (y > 1.14)
    knit = 0.93 + 0.07 * np.sin(x * 2200)
    colour = mix(colour, np.array([0.30, 0.31, 0.33]) * knit[..., None], shirt)
    height = height * (1 - shirt) + shirt * (0.05 + 0.1 * blotch)
    rough = rough * (1 - shirt) + 0.92 * shirt
    placket = band(ax - opening, 0.004, 0.003, 0.002) * front
    zip_line = band(ax, 0, 0.0045, 0.0015) * front * (y <= 1.145)
    colour = mix(colour, [0.42, 0.37, 0.27], np.clip(zip_line + placket * 0.55, 0, 1) * (0.6 + 0.4 * (np.sin(y * 1600) > 0)))
    height += zip_line * 0.6
    rough = rough * (1 - zip_line) + 0.35 * zip_line

    # Boots.
    boot = step(0.30 - y, 0, 0.002)
    leather = np.array([0.105, 0.062, 0.038]) * (0.75 + 0.5 * blotch)[..., None]
    colour = mix(colour, leather, boot)
    height = height * (1 - boot) + boot * 0.3 * blotch
    rough = rough * (1 - boot) + (0.42 + 0.2 * blotch) * boot
    sole = step(0.022 - y, 0, 0.003)
    colour = mix(colour, [0.03, 0.028, 0.026], sole)
    height += sole * 0.6
    rough = rough * (1 - sole) + 0.9 * sole
    lace = (np.abs(ax - 0.114) < 0.022) & (z > -0.06) & (y > 0.05) & (y < 0.19)
    laces = lace * step(np.sin(y * 330 + z * 120), 0.45, 0.3)
    colour = mix(colour, [0.24, 0.2, 0.14], laces * 0.9)
    height += laces * 0.5
    return colour, height, rough


def paint_jeans(p, size):
    x, y, z = np.moveaxis(p, -1, 0)
    ax = np.abs(x)
    blotch = noise((size, size), 48, 5) * 0.6 + noise((size, size), 12, 6) * 0.4
    twill = 0.5 + 0.5 * np.sin((np.arange(size)[None, :] + np.arange(size)[:, None]) * 1.9)
    colour = np.ones((size, size, 3)) * [0.050, 0.068, 0.105]
    fade = np.clip(band(ax, 0.118, 0.03, 0.05) * (z > -0.04) * (band(y, 0.76, 0.1, 0.12) + 0.9 * band(y, 0.52, 0.03, 0.09)), 0, 1)
    colour = mix(colour, [0.17, 0.205, 0.26], fade * (0.3 + 0.5 * blotch))
    colour *= (0.72 + 0.3 * blotch + 0.18 * twill)[..., None]
    colour = mix(colour, [0.11, 0.095, 0.07], step(0.2 - y, 0, 0.12) * blotch * 0.8)  # road dirt
    height = 0.35 * twill + 0.15 * blotch
    seams = np.zeros((size, size))
    for s in (band(z, -0.038, 0.0013, 0.0015) * (ax > 0.12), band(y, 0.985, 0.0012, 0.0015),
              band(x, 0, 0.0013, 0.0015) * (y > 0.86), band(y, 0.092, 0.0013, 0.0015),
              band(np.maximum(np.abs(ax - 0.085) / 0.052, np.abs(y - 0.905) / 0.058), 1, 0.02, 0.025) * (z < -0.05),
              band((ax - 0.075) - (0.985 - y) * 0.9, 0, 0.0015, 0.0015) * (z > 0) * (y > 0.91)):
        seams = np.maximum(seams, s)
    colour = mix(colour, [0.34, 0.24, 0.12], seams * 0.65)
    height -= seams * 0.35
    rough = 0.86 + 0.08 * blotch
    return colour, height, rough


def save_material(name, colour, height, rough, bump):
    size = len(height)
    for axis in (0, 1):  # soften single-texel steps so they do not sparkle
        height = 0.5 * height + 0.25 * (np.roll(height, 1, axis) + np.roll(height, -1, axis))
    gy, gx = np.gradient(height)
    n = np.stack([-gx * bump, gy * bump, np.ones_like(gx)], -1)
    n = n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5
    to_image = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
    srgb = np.where(colour <= 0.0031308, colour * 12.92, 1.055 * np.maximum(colour, 1e-6) ** (1 / 2.4) - 0.055)
    to_image(srgb).save(os.path.join(OUT, f"{name}_color.png"))
    to_image(n).resize((size // 2, size // 2), Image.BOX).save(os.path.join(OUT, f"{name}_normal.png"))
    orm = np.stack([np.ones_like(rough), rough, np.zeros_like(rough)], -1)
    to_image(orm).resize((size // 2, size // 2), Image.BOX).save(os.path.join(OUT, f"{name}_orm.png"))


# ------------------------------------------------------------------- output

class Output:
    def __init__(self, rig):
        self.glb, self.rig, self.textures = GlbWriter(), rig, {}
        g = self.glb
        root = g.add("nodes", {"name": "Armature", "children": []})
        self.node = {}
        for n in rig.names:
            p = rig.parent[n]
            local = (rig.rest_rot[p].T if p else np.eye(3)) @ rig.rest_rot[n]
            self.node[n] = g.add("nodes", {"name": n, "translation": rig.offset[n].tolist(), "rotation": mat_to_quat(local).tolist()})
            g.json["nodes"][self.node[p] if p else root].setdefault("children", []).append(self.node[n])
        self.root = root
        ibm = np.stack([rig.ibm[n].T.reshape(16) for n in rig.skin_order]).astype(np.float32)
        self.skin = g.add("skins", {"joints": [self.node[n] for n in rig.skin_order],
                                    "inverseBindMatrices": g.accessor(ibm, "MAT4")})
        g.json["scenes"], g.json["scene"] = [{"nodes": [root]}], 0

    def texture(self, uri):
        if uri not in self.textures:
            g = self.glb
            g.add("images", {"uri": uri})
            self.textures[uri] = g.add("textures", {"sampler": 0, "source": len(g.json["images"]) - 1})
        return {"index": self.textures[uri]}

    def material(self, name, colour, normal=None, orm=None, roughness=1.0, two_sided=False, tint=None):
        m = {"name": name, "doubleSided": two_sided,
             "pbrMetallicRoughness": {"baseColorTexture": self.texture(colour), "metallicFactor": 0, "roughnessFactor": roughness}}
        if tint:
            m["pbrMetallicRoughness"]["baseColorFactor"] = tint + [1]
        if normal:
            m["normalTexture"] = self.texture(normal)
        if orm:
            m["pbrMetallicRoughness"]["metallicRoughnessTexture"] = self.texture(orm)
        return self.glb.add("materials", m)

    def mesh(self, name, pos, nrm, uv, joints, weights, faces, material):
        g = self.glb
        f32 = lambda a: np.asarray(a, np.float32)
        prim = {"attributes": {"POSITION": g.accessor(f32(pos), "VEC3", True, 34962),
                               "NORMAL": g.accessor(f32(nrm), "VEC3", target=34962),
                               "TEXCOORD_0": g.accessor(f32(uv), "VEC2", target=34962),
                               "JOINTS_0": g.accessor(np.asarray(joints, np.uint8), "VEC4", target=34962),
                               "WEIGHTS_0": g.accessor(f32(weights), "VEC4", target=34962)},
                "indices": g.accessor(np.asarray(faces, np.uint16).reshape(-1), "SCALAR", target=34963), "material": material}
        node = g.add("nodes", {"name": name, "skin": self.skin, "mesh": g.add("meshes", {"name": name, "primitives": [prim]})})
        g.json["nodes"][self.root]["children"].append(node)

    def copy_mesh(self, gltf, node_name, name, material):
        prim = next(gltf.json["meshes"][n["mesh"]]["primitives"][0] for n in gltf.nodes if "mesh" in n and node_name in (None, n["name"]))
        at = prim["attributes"]
        order = [gltf.nodes[j]["name"] for j in gltf.json["skins"][0]["joints"]]
        remap = np.array([self.rig.skin_order.index(n) for n in order])
        self.mesh(name, gltf.accessor(at["POSITION"]), gltf.accessor(at["NORMAL"]), gltf.accessor(at["TEXCOORD_0"]),
                  remap[gltf.accessor(at["JOINTS_0"]).astype(int)], gltf.accessor(at["WEIGHTS_0"]),
                  gltf.accessor(prim["indices"]), material)

    def clip(self, name, poses, rate=1.0):
        g = self.glb
        times = g.accessor((np.arange(len(poses)) / FPS / rate).astype(np.float32), "SCALAR", True)
        channels, samplers = [], []

        def track(bone, path, values, kind):
            samplers.append({"input": times, "interpolation": "LINEAR", "output": g.accessor(np.asarray(values, np.float32), kind)})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": self.node[bone], "path": path}})

        world = [p.world()[0] for p in poses]
        for n in self.rig.names:
            parent, quats = self.rig.parent[n], []
            for w in world:
                q = mat_to_quat((w[parent].T if parent else np.eye(3)) @ w[n])
                quats.append(q if not quats or q @ quats[-1] > 0 else -q)
            track(n, "rotation", quats, "VEC4")
        track("pelvis", "translation", [self.rig.rest_rot["root"].T @ p.hips for p in poses], "VEC3")
        g.add("animations", {"name": name, "channels": channels, "samplers": samplers})


def find(folder, pattern):
    hits = glob.glob(os.path.join(glob.escape(folder), "**", pattern), recursive=True)
    if not hits:
        sys.exit(f"Could not find {pattern} under {folder}")
    return sorted(hits)[0]


def main(packs):
    os.makedirs(OUT, exist_ok=True)
    character = Gltf(find(packs, "Superhero_Male_FullBody.gltf"))
    library = Gltf(find(packs, "UAL2_Standard.glb"))
    rig = Rig(character)
    out = Output(rig)
    body = Body(character)

    # Textures from the pack, at the size a third-person camera needs.
    for source, target, size in (("T_Superhero_Male_Dark.png", "skin_color", 1024), ("T_Superhero_Male_Normal.png", "skin_normal", 1024),
                                 ("T_Superhero_Male_Roughness.png", "skin_orm", 512), ("T_Eye_Brown.png", "eye_color", 256),
                                 ("T_Hair_1_BaseColor.png", "hair_color", 1024), ("T_Hair_1_Normal.png", "hair_normal", 1024)):
        Image.open(os.path.join(character.dir, source)).convert("RGB").resize((size, size), Image.LANCZOS).save(os.path.join(OUT, target + ".png"))

    y, ax = body.wpos[:, 1], np.abs(body.wpos[:, 0])

    def fill(distance, target, least):
        """Gap that brings cloth out to a target radius, so it hangs instead of clinging."""
        return np.maximum(target - distance, least)

    def jacket_gap(p):
        px, py, pz = p.T
        arm = np.abs(px) > 0.215
        sleeve = fill(np.hypot(py - 1.455, pz + 0.068), np.interp(np.abs(px), [0.25, 0.45, 0.69], [0.074, 0.066, 0.050]), 0.010)
        # Straight sides from the chest to the hem.
        depth = np.interp(py, [0.87, 1.05, 1.3], [0.150, 0.142, 0.13])
        width = np.interp(py, [0.87, 1.05, 1.3], [0.205, 0.195, 0.19])
        r = np.hypot(px / width, (pz + 0.03) / depth)
        trunk = np.clip((1 - r) * 0.16, 0.011, 0.05) * np.interp(py, [1.28, 1.36], [1, 0]) + 0.011 * np.interp(py, [1.28, 1.36], [0, 1])
        return np.where(arm, sleeve, trunk)

    def jeans_gap(p):
        px, py, pz = p.T
        r = np.hypot(np.abs(px) - 0.114, pz + 0.045)
        leg = fill(r, np.interp(py, [0.05, 0.3, 0.55], [0.088, 0.080, 0.076]), 0.008)
        return np.where(py < 0.6, leg, np.interp(py, [0.6, 0.75, 1.0], [0.012, 0.010, 0.006]))

    def jacket_area(p):
        px, py, pz = p.T
        neckline = 1.535 - 0.35 * np.clip(pz + 0.02, -0.06, 0.12)
        return (py > 0.865) & (np.abs(px) < 0.70) & (py < neckline)

    pieces = {
        "Jacket": (jacket_area, jacket_gap, 10, 0.012),
        "Jeans": (lambda p: (p[:, 1] > 0.045) & (p[:, 1] < 1.03) & (np.abs(p[:, 0]) < 0.3), jeans_gap, 8, 0.008),
        "Boots": (lambda p: p[:, 1] < 0.20, lambda p: 0.013 + 0 * p[:, 0], 16, 0.006),
    }
    hidden = np.zeros(len(body.faces), bool)
    built = {}
    for name, (inside, gap, smoothing, rim) in pieces.items():
        built[name] = garment(body, inside, gap, smoothing, rim)
    # Skin well inside the cloth is never seen; dropping it stops it poking through.
    covered = (y < 1.45) & (ax < 0.66) | (y < 1.02) | (ax > 0.215) & (ax < 0.66)
    hidden |= covered[body.wfaces].all(1)
    add_collar(built["Jacket"], body)

    faces = body.faces[~hidden]
    used, remap = np.unique(faces, return_inverse=True)
    skin = out.material("Skin", "skin_color.png", "skin_normal.png", "skin_orm.png")
    out.mesh("Body", body.pos[used], body.nrm[used], body.uv[used], body.joints[used], body.weights[used], remap, skin)

    size = 2048
    save_material("jacket_boots", *paint(size, position_map([built["Jacket"], built["Boots"]], size), paint_top), bump=5)
    save_material("jeans", *paint(size, position_map([built["Jeans"]], size), paint_jeans), bump=3)
    top = out.material("JacketAndBoots", "jacket_boots_color.png", "jacket_boots_normal.png", "jacket_boots_orm.png", two_sided=True)
    denim = out.material("Denim", "jeans_color.png", "jeans_normal.png", "jeans_orm.png", two_sided=True)
    for name, piece in built.items():
        pos, f = piece["pos"], piece["faces"]
        _, first, weld = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True)
        n = normals(pos[first], weld.reshape(-1)[f])[weld.reshape(-1)]
        joints, weights = top_four(piece["weights"])
        out.mesh(name, pos, n, piece["uv"], joints, weights, f, denim if name == "Jeans" else top)

    hair = out.material("Hair", "hair_color.png", "hair_normal.png", roughness=0.75, two_sided=True, tint=[0.26, 0.165, 0.105])
    eyes = out.material("Eyes", "eye_color.png", roughness=0.3)
    out.copy_mesh(character, "Eyebrows", "Eyebrows", hair)
    out.copy_mesh(character, "Eyes", "Eyes", eyes)
    rigged = os.path.dirname(find(packs, os.path.join("Rigged to Head Bone", "glTF*", "Hair_SimpleParted.gltf")))
    out.copy_mesh(Gltf(os.path.join(rigged, "Hair_SimpleParted.gltf")), None, "Hair", hair)
    out.copy_mesh(Gltf(os.path.join(rigged, "Hair_Beard.gltf")), None, "Beard", hair)

    idle = make_idle(library, rig)
    out.clip("Idle_Loop", idle)
    out.clip("Walk_Loop", make_walk(idle[0], rig))
    out.clip("Sprint_Loop", make_sprint(library, rig))
    for name in CLIPS:
        out.clip(name, *cut_clip(library, rig, name, idle[0]))
    out.clip("Punch_R", strike(library, rig, "Melee_Hook", 0.10, 0.47))
    out.clip("Punch_L", strike(library, rig, "Melee_Hook", 0.10, 0.47, mirrored=True))
    out.clip("Hurt", make_hurt(library, rig, idle[0]))
    out.clip("Fall", make_fall(library, rig, idle[0]))
    out.clip("Chop", make_chop(library, rig, idle[0]))
    out.clip("Axe_Leap", strike(library, rig, "Sword_Regular_C", 0.0, 1.35))
    out.clip("Swing_R", strike(library, rig, "Sword_Regular_A", 0.0, 0.42) + through([(0, strike(library, rig, "Sword_Regular_A", 0.0, 0.42)[-1]), (0.25, idle[0])])[1:])
    out.clip("Swing_L", strike(library, rig, "Sword_Regular_B", 0.0, 0.45) + through([(0, strike(library, rig, "Sword_Regular_B", 0.0, 0.45)[-1]), (0.25, idle[0])])[1:])
    out.clip("Stake", make_stake(library, rig, idle[0]))
    out.clip("Change_Out", make_change_out(library, rig, idle[0]))
    out.clip("Change_In", make_change_in(library, rig, idle[0]))
    out.glb.save(os.path.join(OUT, "hunter.glb"))
    print("hunter.glb", os.path.getsize(os.path.join(OUT, "hunter.glb")) // 1024, "KB")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])

"""Sculpts a skinned mesh out of rounded shapes that melt into each other.

Every shape belongs to a bone and carries how long, which colour and which way its fur
lies. Those blend across the surface the same way the shapes do.
"""
import fast_simplification
import numpy as np
from skimage.measure import marching_cubes


class Shape:
    def __init__(self, bone, a, b, ra, rb, k=0.05, fur=0.03, tone=(0.1, 0.08, 0.065), comb=None, squash=None, cut=False):
        self.bone, self.k, self.fur, self.tone, self.cut = bone, k, fur, np.array(tone, float), cut
        self.a, self.b = np.array(a, float), np.array(b, float)
        self.ra, self.rb = ra, rb
        along = self.b - self.a
        self.comb = np.array(comb if comb is not None else along if np.linalg.norm(along) > 1e-6 else (0, -1, 0), float)
        # squash = (direction, factor): thinner than round along that direction.
        self.squash = None if squash is None else (np.array(squash[0], float) / np.linalg.norm(squash[0]), squash[1])

    def distance(self, p):
        q, factor = p - self.a, 1.0
        along = self.b - self.a
        if self.squash:
            axis, factor = self.squash
            stretch = lambda v: v + (v @ axis)[..., None] * axis * (1 / factor - 1)
            q, along = stretch(q), stretch(along[None])[0]
        size = along @ along
        t = np.clip(q @ along / size, 0, 1) if size > 1e-12 else np.zeros(q.shape[:-1])
        d = np.linalg.norm(q - t[..., None] * along, axis=-1) - (self.ra + (self.rb - self.ra) * t)
        return d * (1 if factor >= 1 else factor ** 0.5)

    def mirrored(self):
        flip = np.array([-1.0, 1, 1])
        bone = self.bone[:-1] + {"l": "r"}[self.bone[-1]] if self.bone.endswith("_l") else self.bone
        s = Shape(bone, self.a * flip, self.b * flip, self.ra, self.rb, self.k, self.fur, self.tone, self.comb * flip, None, self.cut)
        s.squash = None if self.squash is None else (self.squash[0] * flip, self.squash[1])
        return s


def both_sides(shapes):
    """Shapes off the centre line are given for the left only; this adds the right."""
    out = []
    for s in shapes:
        out.append(s)
        if abs(s.a[0]) > 1e-6 or abs(s.b[0]) > 1e-6:
            out.append(s.mirrored())
    return out


def melt(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def field(shapes, p, start=None):
    d = np.full(p.shape[:-1], 1.0) if start is None else start
    for s in shapes:
        if not s.cut:
            d = melt(d, s.distance(p), s.k)
    for s in shapes:
        if s.cut:
            d = -melt(-d, s.distance(p), s.k)
    return d


def surface(shapes, cell, triangles):
    """Mesh of the melted shapes with about this many triangles."""
    solid = [s for s in shapes if not s.cut]
    low = np.min([np.minimum(s.a, s.b) - max(s.ra, s.rb) for s in solid], 0) - 0.06
    high = np.max([np.maximum(s.a, s.b) + max(s.ra, s.rb) for s in solid], 0) + 0.06
    axes = [np.arange(l, h, cell, dtype=np.float32) for l, h in zip(low, high)]
    d = np.full([len(a) for a in axes], 1.0, np.float32)
    for pass_cut in (False, True):  # each shape only touches the cells near it
        for s in shapes:
            if s.cut != pass_cut:
                continue
            reach = max(s.ra, s.rb) + s.k + 0.08
            lo, hi = np.minimum(s.a, s.b) - reach, np.maximum(s.a, s.b) + reach
            box = tuple(slice(*np.searchsorted(a, (l, h))) for a, l, h in zip(axes, lo, hi))
            grid = np.stack(np.meshgrid(*[a[c] for a, c in zip(axes, box)], indexing="ij"), -1)
            near = s.distance(grid).astype(np.float32)
            d[box] = -melt(-d[box], near, s.k) if s.cut else melt(d[box], near, s.k)
    pos, faces, _, _ = marching_cubes(d, 0.0, spacing=(cell,) * 3)
    pos = (pos + low).astype(np.float32)
    pos, faces = fast_simplification.simplify(pos, faces.astype(np.int32), target_count=triangles, agg=4)
    a, b, c = (pos[faces[:, i]] for i in range(3))
    centre, face = (a + b + c) / 3, np.cross(b - a, c - a)
    outside = field(shapes, centre + 0.004 * face / np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12))
    if np.mean(outside < field(shapes, centre)) > 0.5:
        faces = faces[:, ::-1]
    return pos.astype(float), faces.astype(int)


def blended(shapes, pos, softness):
    """How much each solid shape owns each point. Rows add up to 1."""
    solid = [s for s in shapes if not s.cut]
    d = np.stack([s.distance(pos) for s in solid], 1)
    w = np.exp(-(d - d.min(1, keepdims=True)) / softness)
    return solid, w / w.sum(1, keepdims=True)


def skin(shapes, pos, bones, softness=0.022):
    solid, share = blended(shapes, pos, softness)
    out = np.zeros((len(pos), len(bones)))
    for i, s in enumerate(solid):
        out[:, bones.index(s.bone)] += share[:, i]
    return out


def coat(shapes, pos, nrm):
    """Fur length, colour and lie at each point, plus how enclosed the point is."""
    solid, share = blended(shapes, pos, 0.03)
    length = share @ np.array([s.fur for s in solid])
    tone = share @ np.array([s.tone for s in solid])
    comb = share @ np.array([s.comb / max(np.linalg.norm(s.comb), 1e-9) for s in solid])
    comb -= np.einsum("ij,ij->i", comb, nrm)[:, None] * nrm
    size = np.linalg.norm(comb, axis=1, keepdims=True)
    spare = np.cross(nrm, [1.0, 0, 0])
    spare /= np.maximum(np.linalg.norm(spare, axis=1, keepdims=True), 1e-9)
    comb = np.where(size > 0.05, comb / np.maximum(size, 1e-9), spare)
    open_air = np.mean([np.clip(field(shapes, pos + nrm * r) / r, 0, 1) for r in (0.03, 0.07, 0.14)], 0)
    return length, tone, comb, open_air

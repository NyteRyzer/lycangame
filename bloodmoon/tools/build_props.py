"""Builds the 2006 street props the asset packs do not have.

    python3 tools/build_props.py [portrait.png]

Writes assets/environments/props/*.glb and the printed pages in assets/environments/print/.
The optional portrait goes on the missing-person notice. Needs NumPy and Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gltf_io import GlbWriter  # noqa: E402

PROPS = os.path.join(HERE, "..", "assets", "environments", "props")
PRINT = os.path.join(HERE, "..", "assets", "environments", "print")
FONTS = os.path.join(HERE, "..", "assets", "fonts")

# name: colour (linear), roughness, metalness, then optional texture, glow and see-through
MATERIALS = {
    "wood": dict(c=(0.36, 0.265, 0.18), r=0.85, tex="wood.png"),
    "wood_dark": dict(c=(0.16, 0.11, 0.075), r=0.8, tex="wood.png"),
    "steel": dict(c=(0.42, 0.44, 0.46), r=0.38, m=0.9),
    "steel_worn": dict(c=(0.55, 0.56, 0.57), r=0.6, m=0.6, tex="grime.png"),
    "chrome": dict(c=(0.75, 0.76, 0.78), r=0.18, m=1.0),
    "black": dict(c=(0.018, 0.018, 0.02), r=0.45),
    "rubber": dict(c=(0.02, 0.02, 0.022), r=0.8),
    "pole": dict(c=(0.10, 0.11, 0.115), r=0.5, m=0.7, tex="grime.png"),
    "green_paint": dict(c=(0.05, 0.16, 0.10), r=0.55, m=0.2, tex="grime.png"),
    "blue_paint": dict(c=(0.03, 0.09, 0.26), r=0.45, m=0.1, tex="grime.png"),
    "red_paint": dict(c=(0.36, 0.035, 0.03), r=0.45, m=0.1, tex="grime.png"),
    "rust": dict(c=(0.25, 0.10, 0.045), r=0.85, m=0.3, tex="grime.png"),
    "cardboard": dict(c=(0.42, 0.28, 0.16), r=0.9, tex="grime.png"),
    "bag": dict(c=(0.012, 0.012, 0.014), r=0.35),
    "bark": dict(c=(0.11, 0.08, 0.06), r=0.95, tex="wood.png"),
    "needles": dict(c=(0.022, 0.05, 0.028), r=0.95, two=True),
    "needles_light": dict(c=(0.035, 0.07, 0.036), r=0.95, two=True),
    "cork": dict(c=(0.42, 0.27, 0.15), r=0.95, tex="grime.png"),
    "white_paint": dict(c=(0.62, 0.61, 0.57), r=0.6, tex="grime.png"),
    "lamp_glow": dict(c=(1, 0.62, 0.25), r=0.5, glow=(1.0, 0.52, 0.16), power=9),
    "tube_glow": dict(c=(1, 1, 0.95), r=0.5, glow=(0.86, 1.0, 0.92), power=7),
    "sign_glow": dict(c=(1, 1, 1), r=0.5, tex="phone_sign.png", glow=(1, 1, 1), power=1.6),
    "page_missing": dict(c=(1, 1, 1), r=0.9, tex="../print/missing_person.png"),
    "page_yard_sale": dict(c=(1, 1, 1), r=0.9, tex="../print/yard_sale.png"),
    "page_supper": dict(c=(1, 1, 1), r=0.9, tex="../print/church_supper.png"),
    "page_dog": dict(c=(1, 1, 1), r=0.9, tex="../print/lost_dog.png"),
    "page_paper": dict(c=(1, 1, 1), r=0.9, tex="../print/newspaper.png"),
    "page_closed": dict(c=(1, 1, 1), r=0.8, tex="../print/closing_at_dark.png"),
    "checker": dict(c=(0.75, 0.72, 0.66), r=0.35, tex="checker.png"),
    "cream": dict(c=(0.50, 0.42, 0.30), r=0.6),
    "teal": dict(c=(0.04, 0.17, 0.16), r=0.5),
    "vinyl": dict(c=(0.38, 0.02, 0.025), r=0.32, two=True),
    "laminate": dict(c=(0.55, 0.52, 0.47), r=0.25),
    "pie": dict(c=(0.45, 0.22, 0.07), r=0.8),
    "menu": dict(c=(1, 1, 1), r=0.5, tex="menu.png", glow=(1, 0.93, 0.8), power=1.1),
    "warm_glow": dict(c=(1, 0.8, 0.55), r=0.5, glow=(1.0, 0.74, 0.42), power=5),
    "barn": dict(c=(0.20, 0.165, 0.135), r=0.92, tex="wood.png"),
    "log_end": dict(c=(0.46, 0.32, 0.19), r=0.9, tex="log_end.png"),
    "roof_tin": dict(c=(0.20, 0.13, 0.10), r=0.6, m=0.5, tex="grime.png", two=True),
    "rock": dict(c=(0.24, 0.205, 0.175), r=0.95, tex="../../materials/textures/concrete_basecolor.jpg"),
    "red_cloth": dict(c=(0.30, 0.018, 0.02), r=0.9, two=True),
    "rope": dict(c=(0.24, 0.19, 0.12), r=0.95),
    "yellow_paint": dict(c=(0.55, 0.32, 0.03), r=0.5, m=0.2, tex="grime.png"),
    "work_glow": dict(c=(1, 0.95, 0.85), r=0.5, glow=(1.0, 0.88, 0.66), power=14),
    "phone_glow": dict(c=(0.5, 0.75, 1.0), r=0.4, tex="phone_screen.png", glow=(0.6, 0.8, 1.0), power=2.2),
    "turf": dict(c=(0.075, 0.06, 0.035), r=0.95, tex="grime.png", two=True),
    "grass": dict(c=(0.085, 0.10, 0.05), r=0.95, two=True),
    "page_yard": dict(c=(1, 1, 1), r=0.8, tex="../print/yard_sign.png"),
    "page_trail": dict(c=(1, 1, 1), r=0.8, tex="../print/trail_sign.png"),
    "page_calendar": dict(c=(1, 1, 1), r=0.9, tex="../print/calendar.png"),
    "road_closed": dict(c=(1, 1, 1), r=0.6, tex="road_closed.png"),
    "chain_link": dict(c=(0.55, 0.57, 0.58), r=0.45, m=0.8, tex="chain_link.png", mask=True, two=True),
}


def rot(axis, degrees):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


class Prop:
    def __init__(self):
        self.parts = {}

    def tri(self, material, points, normals=None, uvs=None):
        p = np.asarray(points, float)
        if normals is None:
            n = np.cross(p[1] - p[0], p[2] - p[0])
            length = np.linalg.norm(n)
            if length < 1e-12:
                return
            normals = np.repeat([n / length], 3, 0)
        if uvs is None:  # flat projection in metres, along whichever axis the face looks
            axis = np.argmax(np.abs(np.mean(normals, 0)))
            uvs = p[:, [i for i in (2, 0, 1) if i != axis][:2]] if axis != 1 else p[:, [0, 2]]
            if axis == 0:
                uvs = p[:, [2, 1]]
            elif axis == 2:
                uvs = p[:, [0, 1]]
        self.parts.setdefault(material, []).append((p, np.asarray(normals, float), np.asarray(uvs, float)))

    def quad(self, material, a, b, c, d, uvs=None):
        """Corners anticlockwise seen from the front."""
        uv = [None, None] if uvs is None else [[uvs[0], uvs[1], uvs[2]], [uvs[0], uvs[2], uvs[3]]]
        self.tri(material, [a, b, c], uvs=uv[0])
        self.tri(material, [a, c, d], uvs=uv[1])

    def page(self, material, centre, width, height, r=np.eye(3)):
        """A flat picture facing +Z."""
        w, h = width / 2, height / 2
        corners = [np.asarray(centre) + r @ np.array(p) for p in ((-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0))]
        self.quad(material, *corners, uvs=[(0, 1), (1, 1), (1, 0), (0, 0)])

    def box(self, material, centre, size, bevel=0.006, r=np.eye(3)):
        h = np.asarray(size, float) / 2
        b = min(bevel, h.min() * 0.6)
        corner = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    s = np.array([sx, sy, sz])
                    for axis in range(3):
                        inset = np.where(np.arange(3) == axis, 0, b)
                        corner[(sx, sy, sz, axis)] = np.asarray(centre) + r @ (s * (h - inset))
        grain = None
        if material.startswith("wood"):  # run the grain along the plank, starting somewhere different on each
            longest = int(np.argmax(h))
            shift = np.abs(np.sin(np.asarray(centre) * [12.9, 78.2, 37.7]).sum()) * 7
            grain = (r[:, longest], r[:, (longest + 1) % 3] + r[:, (longest + 2) % 3], shift)
        out = lambda pts: self._facing(material, pts, np.asarray(centre), grain)
        for axis in range(3):
            u, v = [i for i in range(3) if i != axis]
            for s in (-1, 1):
                pts = []
                for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    k = [0, 0, 0]
                    k[axis], k[u], k[v] = s, su, sv
                    pts.append(corner[(*k, axis)])
                out(pts)
                for near, along in ((u, v), (v, u)):
                    if axis > near:
                        continue  # each edge joins two faces; bevel it once
                    for t in (-1, 1):
                        a, c = [0, 0, 0], [0, 0, 0]
                        a[axis] = c[axis] = s
                        a[near] = c[near] = t
                        a[along], c[along] = -1, 1
                        out([corner[(*a, axis)], corner[(*c, axis)], corner[(*c, near)], corner[(*a, near)]])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    out([corner[(sx, sy, sz, a)] for a in range(3)])

    def _facing(self, material, pts, centre, grain):
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if n @ (np.mean(pts, 0) - centre) < 0:
            pts = pts[::-1]
        for tri in ([pts[:3], [pts[0], pts[2], pts[3]]] if len(pts) == 4 else [pts]):
            uvs = None
            if grain:
                along, across, shift = grain
                uvs = [((q - centre) @ across + shift, (q - centre) @ along * 0.5 + shift) for q in tri]
            self.tri(material, tri, uvs=uvs)

    def tube(self, material, points, radii, sides=12, caps=True):
        """A round bar along a path. radii is one number or one per point."""
        pts = np.asarray(points, float)
        radii = np.broadcast_to(np.asarray(radii, float), len(pts))
        tangents = np.gradient(pts, axis=0) if len(pts) > 2 else np.repeat([pts[-1] - pts[0]], len(pts), 0)
        tangents /= np.linalg.norm(tangents, axis=1, keepdims=True)
        up = np.array([0, 0, 1.0]) if abs(tangents[0][2]) < 0.9 else np.array([1.0, 0, 0])
        rings, ns, along = [], [], 0.0
        lengths = [0]
        for i, (p, t, radius) in enumerate(zip(pts, tangents, radii)):
            side = np.cross(up, t)
            side /= np.linalg.norm(side)
            up = np.cross(t, side)
            a = np.linspace(0, 2 * np.pi, sides + 1)
            n = np.outer(np.cos(a), side) + np.outer(np.sin(a), up)
            rings.append(p + n * radius)
            ns.append(n)
            if i:
                along += np.linalg.norm(p - pts[i - 1])
                lengths.append(along)
        for i in range(len(pts) - 1):
            for k in range(sides):
                u0, u1 = (2 * np.pi * radii[i] * j / sides for j in (k, k + 1))
                quad = [(i, k, u0), (i, k + 1, u1), (i + 1, k + 1, u1), (i + 1, k, u0)]
                for tri in ((0, 1, 2), (0, 2, 3)):
                    c = [quad[t] for t in tri]
                    self.tri(material, [rings[a][b] for a, b, _ in c], [ns[a][b] for a, b, _ in c], [(u, lengths[a]) for a, _, u in c])
        if caps:
            for ring, t in ((rings[0][::-1], -1), (rings[-1], 1)):
                centre = ring[:-1].mean(0)
                for k in range(sides):
                    self.tri(material, [centre, ring[k], ring[k + 1]])

    def save(self, name):
        glb = GlbWriter()
        prims = []
        for material, tris in self.parts.items():
            m = MATERIALS[material]
            spec = {"name": material, "doubleSided": m.get("two", False),
                    "pbrMetallicRoughness": {"baseColorFactor": [*m["c"], m.get("a", 1)], "metallicFactor": m.get("m", 0), "roughnessFactor": m["r"]}}
            if "tex" in m:
                glb.add("images", {"uri": m["tex"]})
                texture = {"index": glb.add("textures", {"sampler": 0, "source": len(glb.json["images"]) - 1})}
                spec["pbrMetallicRoughness"]["baseColorTexture"] = texture
                if "glow" in m:
                    spec["emissiveTexture"] = texture
            if "glow" in m:
                spec["emissiveFactor"] = list(m["glow"])
                spec["extensions"] = {"KHR_materials_emissive_strength": {"emissiveStrength": m["power"]}}
                glb.json["extensionsUsed"] = ["KHR_materials_emissive_strength"]
            if "a" in m:
                spec["alphaMode"] = "BLEND"
            if m.get("mask"):
                spec["alphaMode"], spec["alphaCutoff"] = "MASK", 0.4
            pos, nrm, uv = (np.concatenate([t[i] for t in tris]).astype(np.float32) for i in range(3))
            packed, index = np.unique(np.round(np.hstack([pos, nrm, uv]), 5), axis=0, return_inverse=True)
            packed = packed.astype(np.float32)
            prims.append({"attributes": {"POSITION": glb.accessor(packed[:, :3], "VEC3", True, 34962),
                                         "NORMAL": glb.accessor(packed[:, 3:6], "VEC3", target=34962),
                                         "TEXCOORD_0": glb.accessor(packed[:, 6:], "VEC2", target=34962)},
                          "indices": glb.accessor(index.reshape(-1).astype(np.uint32), "SCALAR", target=34963),
                          "material": glb.add("materials", spec)})
        glb.add("nodes", {"name": name, "mesh": glb.add("meshes", {"name": name, "primitives": prims})})
        glb.json["scenes"], glb.json["scene"] = [{"nodes": [0]}], 0
        glb.save(os.path.join(PROPS, name + ".glb"))
        return sum(len(t) for t in self.parts.values())


# ---------------------------------------------------------------- textures

def tile_noise(size, cells, seed):
    """Smooth noise that repeats at the edges, 0 to 1."""
    rng = np.random.default_rng(seed)
    grid = rng.random((cells[1], cells[0]))
    ys, xs = np.arange(size) * cells[1] / size, np.arange(size) * cells[0] / size
    y0, x0 = ys.astype(int), xs.astype(int)
    fy, fx = (3 * f ** 2 - 2 * f ** 3 for f in (ys - y0, xs - x0))
    g = lambda dy, dx: grid[np.ix_((y0 + dy) % cells[1], (x0 + dx) % cells[0])]
    top = g(0, 0) * (1 - fx) + g(0, 1) * fx
    low = g(1, 0) * (1 - fx) + g(1, 1) * fx
    return top * (1 - fy[:, None]) + low * fy[:, None]


def save_gray(array, path):
    Image.fromarray((np.clip(array, 0, 1) * 255).astype(np.uint8)).convert("RGB").save(path)


def textures():
    n = 512
    grain = 0.45 * tile_noise(n, (64, 4), 1) + 0.3 * tile_noise(n, (128, 6), 2) + 0.25 * tile_noise(n, (24, 3), 3)
    save_gray(0.45 + 0.65 * grain, os.path.join(PROPS, "wood.png"))
    blot = 0.5 * tile_noise(n, (6, 6), 4) + 0.3 * tile_noise(n, (18, 18), 5) + 0.2 * tile_noise(n, (80, 80), 6)
    save_gray(0.5 + 0.6 * blot, os.path.join(PROPS, "grime.png"))
    tiles = Image.new("RGB", (256, 256), (225, 220, 208))
    d = ImageDraw.Draw(tiles)
    d.rectangle((0, 0, 127, 127), fill=(24, 22, 24))
    d.rectangle((128, 128, 255, 255), fill=(24, 22, 24))
    tiles.save(os.path.join(PROPS, "checker.png"))
    menu = Image.new("RGB", (1536, 192), (242, 232, 208))
    text(menu, (190, 96), "Ruby's", "yellowtail", 130, (170, 24, 24))
    for i, (dish, price) in enumerate((("COFFEE", ".85"), ("PIE", "2.25"), ("MEAT LOAF", "5.95"), ("CHILI", "3.50"),
                                       ("HOT TURKEY", "6.25"), ("STEAK, RARE", "8.95"))):
        x, y = 420 + i % 3 * 385, 58 + i // 3 * 78
        text(menu, (x, y), dish, "bebas_neue", 58, (30, 30, 34), "lm")
        text(menu, (x + 330, y), price, "bebas_neue", 58, (170, 24, 24), "rm")
    menu.save(os.path.join(PROPS, "menu.png"))
    # Chain link: a diamond mesh 1/8 m across.
    big = 1024
    y, x = np.mgrid[0:big, 0:big] / big * 8
    wire = np.minimum(np.abs((x + y) % 1 - 0.5), np.abs((x - y) % 1 - 0.5))
    alpha = np.clip((0.075 - wire) / 0.03, 0, 1)
    shade = np.clip(1 - wire * 7, 0.4, 1)
    link = np.dstack([shade, shade, shade, alpha])
    Image.fromarray((link * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(os.path.join(PROPS, "chain_link.png"))
    sign = Image.new("RGB", (512, 128), (16, 48, 128))
    text(sign, (256, 64), "PHONE", "bebas_neue", 112, (240, 244, 255))
    sign.save(os.path.join(PROPS, "phone_sign.png"))
    closed = Image.new("RGB", (1024, 512), (222, 218, 206))
    d = ImageDraw.Draw(closed)
    d.rectangle((14, 14, 1009, 497), outline=(20, 20, 20), width=10)
    text(closed, (512, 160), "ROAD CLOSED", "bebas_neue", 210, (20, 20, 20))
    text(closed, (512, 352), "BRIDGE OUT AT HOLLOW CREEK", "bebas_neue", 88, (20, 20, 20))
    text(closed, (512, 438), "ASHFORD COUNTY ROADS", "bebas_neue", 52, (70, 70, 70))
    closed.save(os.path.join(PROPS, "road_closed.png"))


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name + ".woff2"), size)


def text(image, at, words, face, size, colour, anchor="mm", angle=0, spacing=10):
    if angle:
        layer = Image.new("RGBA", image.size, (*colour, 0))
        ImageDraw.Draw(layer).multiline_text(at, words, font=font(face, size), fill=(*colour, 235), anchor=anchor, spacing=spacing, align="center")
        layer = layer.rotate(angle, Image.BICUBIC, center=at)
        image.paste(layer, (0, 0), layer)
    else:
        ImageDraw.Draw(image).multiline_text(at, words, font=font(face, size), fill=colour, anchor=anchor, spacing=spacing, align="center")


def paper(size, tint, seed):
    """Paper with faint blotches, folds and darkened edges."""
    w, h = size
    n = 0.5 * tile_noise(1024, (7, 9), seed) + 0.5 * tile_noise(1024, (60, 60), seed + 1)
    n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize(size), float) / 255
    y, x = np.mgrid[0:h, 0:w]
    edge = np.clip(np.minimum.reduce([x, w - 1 - x, y, h - 1 - y]) / (w * 0.09), 0, 1)
    shade = 0.90 + 0.10 * n - 0.10 * (1 - edge) ** 2
    shade -= 0.05 * np.exp(-((y - h * 0.5) / 2.0) ** 2) + 0.03 * np.exp(-((x - w * 0.5) / 2.0) ** 2)
    return Image.fromarray((np.clip(shade[..., None] * np.array(tint), 0, 1) * 255).astype(np.uint8))


def wear(image, seed, amount=0.10):
    """Patchy toner, as from an old copier."""
    a = np.asarray(image, float) / 255
    n = np.asarray(Image.fromarray((tile_noise(1024, (90, 120), seed) * 255).astype(np.uint8)).resize(image.size), float) / 255
    a += ((n > 0.72) * (n - 0.72) * amount * 6)[..., None] * (1 - a)
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.4))


def missing_person(portrait):
    w, h = 1200, 1600
    ink, pen = (26, 24, 24), (134, 22, 30)
    page = paper((w, h), (0.93, 0.91, 0.85), 11)
    text(page, (w // 2, 150), "MISSING", "alfa_slab_one", 218, ink)
    box = (300, 300, 900, 960)
    photo = Image.new("L", (600, 660), 120)
    if portrait:
        photo = ImageOps.autocontrast(ImageOps.fit(Image.open(portrait).convert("L"), (600, 660)), cutoff=1)
    grit = np.random.default_rng(3).normal(0, 13, (660, 600))
    tone = np.asarray(photo, float) / 255
    tone = 0.10 + 0.80 * (tone ** 0.85)  # photocopy contrast
    photo = Image.fromarray(np.clip(tone * 255 + grit, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
    page.paste(Image.merge("RGB", [photo] * 3), box[:2])
    ImageDraw.Draw(page).rectangle(box, outline=ink, width=6)
    text(page, (w // 2, 1035), "JOANNA PRICE", "alfa_slab_one", 92, ink)
    body = ("Age 29.  5 ft 6.  Brown hair, green eyes.\n"
            "Last seen Friday, October 6, 2006, about 9 p.m.,\n"
            "walking home on HOLLOW CREEK ROAD\nin a tan work coat and boots.")
    text(page, (w // 2, 1196), body, "special_elite", 41, ink, spacing=16)
    ImageDraw.Draw(page).line((180, 1330, 1020, 1330), fill=ink, width=4)
    text(page, (w // 2, 1390), "ASHFORD COUNTY SHERIFF   555-0142", "special_elite", 46, ink)
    text(page, (w // 2, 1452), "Any information, any hour.", "special_elite", 36, ink)
    page = wear(page, 21)
    text(page, (600, 1535), "full moon. same as the other two.", "covered_by_your_grace", 74, pen, angle=3)
    page.save(os.path.join(PRINT, "missing_person.png"))


def small_pages():
    ink = (28, 28, 34)
    a = paper((512, 660), (0.98, 0.90, 0.45), 31)
    text(a, (256, 130), "YARD\nSALE", "covered_by_your_grace", 150, ink, spacing=-20)
    text(a, (256, 420), "SAT + SUN  8 til ?\n114 Mill St.\ntools, records, crib,\nalmost new VCR", "covered_by_your_grace", 50, ink)
    a.save(os.path.join(PRINT, "yard_sale.png"))
    b = paper((512, 660), (0.90, 0.93, 0.97), 41)
    text(b, (256, 90), "HARVEST SUPPER", "alfa_slab_one", 46, (40, 40, 90))
    text(b, (256, 310), "First Methodist Church\nSaturday, October 21\n5 to 7 p.m.\n\nHam, beans, rolls and pie\nAdults $6   Kids $3", "special_elite", 32, ink, spacing=14)
    text(b, (256, 570), "HOME BEFORE DARK, PLEASE", "special_elite", 28, (120, 20, 30))
    b.save(os.path.join(PRINT, "church_supper.png"))
    c = paper((512, 660), (0.95, 0.94, 0.90), 51)
    text(c, (256, 80), "LOST DOG", "alfa_slab_one", 74, ink)
    d = ImageDraw.Draw(c)
    d.ellipse((186, 190, 326, 350), fill=ink)
    d.polygon([(204, 206), (158, 222), (148, 300), (172, 326), (194, 290)], fill=ink)
    d.polygon([(308, 206), (354, 222), (364, 300), (340, 326), (318, 290)], fill=ink)
    d.ellipse((222, 290, 290, 350), fill=(200, 196, 186))
    d.ellipse((244, 300, 268, 318), fill=ink)
    text(c, (256, 470), "BISCUIT\nblack lab, red collar.\nBroke his chain Oct. 6\nand ran for the road.", "special_elite", 34, ink, spacing=12)
    text(c, (256, 610), "555-0188", "alfa_slab_one", 48, ink)
    c.save(os.path.join(PRINT, "lost_dog.png"))
    s = paper((660, 420), (0.96, 0.95, 0.92), 81)
    text(s, (330, 110), "CLOSING AT DARK", "alfa_slab_one", 58, (150, 24, 30))
    text(s, (330, 215), "until further notice", "covered_by_your_grace", 66, ink)
    text(s, (330, 325), "Go home, folks.  - Ruby", "covered_by_your_grace", 58, ink)
    s.save(os.path.join(PRINT, "closing_at_dark.png"))
    m = paper((512, 660), (0.95, 0.94, 0.90), 71)
    d = ImageDraw.Draw(m)
    d.rectangle((0, 0, 512, 210), fill=(38, 56, 48))
    text(m, (256, 80), "KESSLER HARDWARE", "alfa_slab_one", 40, (225, 218, 196))
    text(m, (256, 148), "Ashford's own since 1931", "yellowtail", 38, (225, 218, 196))
    text(m, (256, 250), "NOVEMBER 2006", "bebas_neue", 54, ink)
    for i, day in enumerate("SMTWTFS"):
        text(m, (52 + i * 68, 300), day, "bebas_neue", 28, (120, 30, 30))
    for day in range(1, 31):  # the 1st was a Wednesday; the moon was full on the 5th
        slot = day + 2
        x, y = 52 + slot % 7 * 68, 346 + slot // 7 * 62
        text(m, (x, y), str(day), "bebas_neue", 36, ink)
        if day < 3:
            d.line((x - 20, y - 18, x + 20, y + 18), fill=(150, 24, 30), width=5)
            d.line((x + 20, y - 18, x - 20, y + 18), fill=(150, 24, 30), width=5)
        if day == 5:
            for o in range(3):
                d.ellipse((x - 27 + o, y - 26 - o, x + 27 + 2 * o, y + 26 + o), outline=(150, 24, 30), width=4)
    m.save(os.path.join(PRINT, "calendar.png"))
    n = paper((768, 512), (0.86, 0.84, 0.78), 61)
    text(n, (384, 52), "The Ashford Ledger", "alfa_slab_one", 56, ink)
    d = ImageDraw.Draw(n)
    d.line((30, 96, 738, 96), fill=ink, width=3)
    text(n, (384, 170), "THIRD PERSON GONE\nSINCE AUGUST", "bebas_neue", 74, ink, spacing=4)
    for col in range(3):
        for row in range(15):
            x = 34 + col * 240
            d.line((x, 270 + row * 15, x + (216 if row % 5 != 4 else 120), 270 + row * 15), fill=(96, 92, 88), width=5)
    n.save(os.path.join(PRINT, "newspaper.png"))


# ------------------------------------------------------------------- props

def crate(w, h, d):
    p, t, frame = Prop(), 0.03, 0.10
    p.box("wood_dark", (0, h / 2, 0), (w - 0.06, h - 0.06, d - 0.06), 0)
    planks = max(3, round(h / 0.19))
    for i in range(planks):
        y = h * (i + 0.5) / planks
        size = h / planks - 0.012
        for s in (-1, 1):
            p.box("wood", (0, y, s * (d / 2 - t)), (w - 0.04, size, t), 0.004)
            p.box("wood", (s * (w / 2 - t), y, 0), (t, size, d - 0.04), 0.004)
    across = max(3, round(w / 0.2))
    for i in range(across):
        p.box("wood", (w * ((i + 0.5) / across - 0.5), h - t / 2, 0), (w / across - 0.012, t, d - 0.01), 0.004)
    for s in (-1, 1):
        for e in (-1, 1):
            p.box("wood", (e * (w / 2 - frame / 2), h / 2, s * (d / 2 - t * 0.35)), (frame, h - 0.02, t), 0.005)
            p.box("wood", (e * (w / 2 - t * 0.35), h / 2, s * (d / 2 - frame / 2)), (t, h - 0.02, frame), 0.005)
            p.box("wood", (0, h / 2 + e * (h / 2 - frame / 2 - 0.02), s * (d / 2 - t * 0.35)), (w - 2 * frame, frame, t), 0.005)
            p.box("wood", (e * (w / 2 - t * 0.35), h / 2 + s * (h / 2 - frame / 2 - 0.02), 0), (t, frame, d - 2 * frame), 0.005)
    return p


def pallet():
    p = Prop()
    for i in range(6):
        p.box("wood", (0, 0.13, -0.5 + i * 0.2), (1.2, 0.022, 0.11), 0.003)
    for x in (-0.55, 0, 0.55):
        p.box("wood_dark", (x, 0.065, 0), (0.05, 0.1, 1.1), 0.003)
    for z in (-0.45, 0, 0.45):
        p.box("wood", (0, 0.011, z), (1.2, 0.02, 0.1), 0.003)
    return p


def barrel():
    p, r = Prop(), 0.29
    ys = [0, 0.02, 0.28, 0.295, 0.31, 0.57, 0.585, 0.6, 0.86, 0.88]
    rs = [r + 0.008, r, r, r + 0.012, r, r, r + 0.012, r, r, r + 0.008]
    p.tube("blue_paint", [(0, y, 0) for y in ys], rs, 24, caps=False)
    p.tube("rust", [(0, 0.85, 0), (0, 0.862, 0)], r - 0.005, 24)
    p.tube("steel_worn", [(0.17, 0.86, 0), (0.17, 0.882, 0)], 0.035, 10)
    return p


def dumpster():
    p = Prop()
    w, d = 1.9, 1.25
    p.box("green_paint", (0, 0.62, 0), (w, 0.94, d), 0.02)
    for x in (-0.8, -0.4, 0, 0.4, 0.8):
        for s in (-1, 1):
            p.box("green_paint", (x, 0.62, s * (d / 2 + 0.02)), (0.07, 0.9, 0.05), 0.008)
    p.box("green_paint", (0, 1.09, 0), (w + 0.08, 0.07, d + 0.08), 0.01)
    for x in (-0.48, 0.48):
        p.box("rubber", (x, 1.15, 0.0), (0.93, 0.05, d + 0.04), 0.015, rot("x", 1.5))
        p.tube("rubber", [(x - 0.4, 1.17, -d / 2), (x + 0.4, 1.17, -d / 2)], 0.025, 8)
    for x in (-w / 2 - 0.05, w / 2 + 0.05):
        p.box("green_paint", (x, 0.72, 0), (0.09, 0.16, 0.9), 0.01)
        p.box("rust", (x, 0.72, 0), (0.095, 0.10, 0.8), 0.01)
    for x in (-0.75, 0.75):
        for z in (-0.45, 0.45):
            p.tube("rubber", [(x - 0.03, 0.08, z), (x + 0.03, 0.08, z)], 0.08, 14)
            p.box("steel_worn", (x, 0.13, z), (0.12, 0.08, 0.08), 0.004)
    return p


def trash_bag(seed):
    p, rng = Prop(), np.random.default_rng(seed)
    rings, sides = 8, 14
    wob = rng.random((rings, sides)) * 0.3 + 0.82
    prof = [0.22, 0.30, 0.33, 0.32, 0.28, 0.2, 0.09, 0.03]
    ys = [0.0, 0.05, 0.14, 0.25, 0.36, 0.45, 0.52, 0.60]
    grid = np.array([[[prof[i] * wob[i, k] * np.cos(2 * np.pi * k / sides), ys[i], prof[i] * wob[i, k] * np.sin(2 * np.pi * k / sides)]
                      for k in range(sides)] for i in range(rings)])
    for i in range(rings - 1):
        for k in range(sides):
            j = (k + 1) % sides
            p.quad("bag", grid[i, k], grid[i + 1, k], grid[i + 1, j], grid[i, j])
    return p


def cardboard(w, h, d):
    p = Prop()
    p.box("cardboard", (0, h / 2, 0), (w, h, d), 0.004)
    p.box("white_paint", (0, h + 0.0005, 0), (0.05, 0.002, d * 0.98), 0)
    return p


def streetlight():
    p = Prop()
    p.tube("pole", [(0, 0, 0), (0, 0.45, 0)], [0.16, 0.13], 12)
    p.tube("pole", [(0, 0.45, 0), (0, 6.4, 0)], [0.085, 0.055], 12)
    arm = [(0, 6.3 + 0.75 * np.sin(a), 1.7 * (1 - np.cos(a))) for a in np.linspace(0, np.pi / 2, 10)]
    p.tube("pole", arm, 0.034, 10)
    p.box("steel_worn", (0, 7.05, 2.0), (0.26, 0.13, 0.7), 0.045)
    p.tube("lamp_glow", [(0, 6.985, 2.02), (0, 6.955, 2.02), (0, 6.93, 2.02)], [0.115, 0.10, 0.05], 14)
    return p


def axe():
    """Origin is where the right palm holds it; the haft is Y with the head up, the edge faces +Z."""
    p = Prop()
    p.tube("wood", [(0, -0.42, 0.012), (0, -0.36, 0.0), (0, 0.1, 0.0), (0, 0.42, 0.006)], [0.021, 0.016, 0.0165, 0.018], 10)
    # The head: thick at the haft, thinning to a wide edge.
    back, eye, edge = [(-0.018, 0.365, -0.045), (0.018, 0.365, -0.045), (0.018, 0.435, -0.045), (-0.018, 0.435, -0.045)], None, None
    eye = [(-0.021, 0.36, 0.03), (0.021, 0.36, 0.03), (0.021, 0.44, 0.03), (-0.021, 0.44, 0.03)]
    edge = [(-0.0015, 0.318, 0.135), (0.0015, 0.318, 0.135), (0.0015, 0.462, 0.135), (-0.0015, 0.462, 0.135)]
    p.quad("red_paint", *[back[i] for i in (1, 0, 3, 2)])
    for a, b, paint in ((back, eye, "red_paint"), (eye, edge, "steel")):
        for i in range(4):
            j = (i + 1) % 4
            p.quad(paint, a[i], a[j], b[j], b[i])
    p.quad("steel", *edge)
    return p


def hard_hat():
    """Origin is the middle of the rim; the peak faces +Z."""
    p = Prop()
    rings = []
    for up in np.linspace(0, np.pi / 2, 7):
        a = np.linspace(0, 2 * np.pi, 21)
        rings.append(np.stack([np.sin(a) * 0.112 * np.cos(up), np.full(21, 0.118 * np.sin(up)), np.cos(a) * 0.138 * np.cos(up)], 1))
    for low, high in zip(rings, rings[1:]):
        for k in range(20):
            corners = [low[k], low[k + 1], high[k + 1], high[k]]
            normal = [np.array(c) * (1 / 0.112 ** 2, 1 / 0.118 ** 2, 1 / 0.138 ** 2) for c in corners]
            normal = [n / np.linalg.norm(n) for n in normal]
            for tri in ((0, 1, 2), (0, 2, 3)):
                p.tri("yellow_paint", [corners[t] for t in tri], [normal[t] for t in tri])
    rim = rings[0]
    brim = rim * (1.10, 1, 1.08) + np.stack([0 * rim[:, 0], np.full(21, -0.006), np.clip(rim[:, 2], 0, None) * 0.30], 1)
    for k in range(20):
        p.quad("yellow_paint", brim[k], brim[k + 1], rim[k + 1], rim[k])
        p.quad("yellow_paint", rim[k], rim[k + 1], brim[k + 1], brim[k])
    for x in (-0.028, 0.0, 0.028):
        a = np.linspace(-1.1, 1.1, 9)
        p.tube("yellow_paint", [(x, 0.119 * np.cos(t) - abs(x) * 0.12, 0.139 * np.sin(t)) for t in a], 0.006, 6)
    return p


def handset():
    """Origin is where the palm holds it; the long axis is Y, the ear and mouth face +Z."""
    p = Prop()
    p.box("black", (0, 0, 0), (0.030, 0.15, 0.026), 0.009)
    for y, tilt in ((0.088, 18), (-0.088, -18)):
        r = rot("x", tilt)
        p.box("black", (0, y, 0.012), (0.046, 0.05, 0.03), 0.01, r)
        p.tube("black", [np.array((0, y, 0.02)), np.array((0, y, 0.02)) + r @ np.array((0, 0, 0.022))], 0.027, 14)
    return p


def payphone():
    """Stands with its back at Z = 0 and faces +Z."""
    p = Prop()
    p.box("steel_worn", (0, 0.45, 0.1), (0.16, 0.9, 0.12), 0.01)
    p.box("steel_worn", (0, 0.015, 0.12), (0.4, 0.03, 0.34), 0.008)
    p.box("steel_worn", (0, 1.45, 0.03), (0.78, 1.12, 0.04), 0.008)
    for s in (-1, 1):
        p.box("blue_paint", (s * 0.39, 1.45, 0.19), (0.03, 1.12, 0.36), 0.01)
        p.box("chrome", (s * 0.39, 1.45, 0.372), (0.036, 1.12, 0.012), 0.004)
    p.box("steel_worn", (0, 0.90, 0.19), (0.76, 0.025, 0.36), 0.006)
    p.box("blue_paint", (0, 2.10, 0.20), (0.84, 0.2, 0.42), 0.015)
    p.page("sign_glow", (0, 2.10, 0.4115), 0.76, 0.155)
    for s in (-1, 1):
        p.page("sign_glow", (s * 0.4215, 2.10, 0.2), 0.38, 0.12, rot("y", 90 * s))
    p.box("tube_glow", (0, 1.985, 0.2), (0.5, 0.018, 0.05), 0.004)
    # The phone itself.
    p.box("black", (0.03, 1.42, 0.115), (0.34, 0.56, 0.14), 0.016)
    p.box("chrome", (0.075, 1.52, 0.187), (0.2, 0.30, 0.008), 0.003)
    p.box("chrome", (0.03, 1.24, 0.187), (0.28, 0.14, 0.008), 0.003)
    for row in range(4):
        for col in range(3):
            p.box("steel", (0.035 + col * 0.04, 1.575 - row * 0.038, 0.196), (0.027, 0.025, 0.012), 0.004)
    p.box("black", (0.13, 1.645, 0.193), (0.035, 0.006, 0.006), 0.001)  # coin slot
    p.box("black", (-0.05, 1.205, 0.193), (0.06, 0.045, 0.01), 0.004)  # coin return
    p.box("white_paint", (0.075, 1.40, 0.193), (0.17, 0.035, 0.003), 0.001)
    p.box("chrome", (-0.105, 1.625, 0.205), (0.055, 0.03, 0.05), 0.006)  # hook
    cord = [(-0.105, 1.36, 0.2), (-0.13, 1.24, 0.24), (-0.10, 1.10, 0.25), (-0.02, 1.06, 0.235), (0.03, 1.10, 0.2), (0.03, 1.16, 0.18)]
    k = np.linspace(0, 1, len(cord))
    fine = np.linspace(0, 1, 22)
    p.tube("steel", np.stack([np.interp(fine, k, np.array(cord)[:, i]) for i in range(3)], 1), 0.007, 8)
    p.box("black", (0.0, 0.935, 0.2), (0.5, 0.05, 0.22), 0.01)  # phone book
    return p


def notice_board():
    """Faces +Z. The missing-person page is at eye height in the middle."""
    p = Prop()
    for s in (-1, 1):
        p.box("wood_dark", (s * 0.78, 1.08, 0), (0.09, 2.16, 0.09), 0.008)
    p.box("cork", (0, 1.48, 0), (1.47, 1.02, 0.035), 0.003)
    for y in (0.95, 2.01):
        p.box("wood_dark", (0, y, 0.01), (1.56, 0.07, 0.07), 0.006)
    for s in (-1, 1):
        p.box("wood_dark", (0, 2.21, s * 0.13), (1.95, 0.03, 0.34), 0.005, rot("x", s * 28))
    p.page("page_missing", (-0.02, 1.50, 0.0215), 0.50, 0.667, rot("z", 1.2))
    p.page("page_yard_sale", (-0.51, 1.62, 0.0205), 0.27, 0.35, rot("z", -4))
    p.page("page_supper", (0.49, 1.66, 0.0205), 0.29, 0.374, rot("z", 2.5))
    p.page("page_dog", (0.50, 1.24, 0.0205), 0.25, 0.322, rot("z", -3))
    p.page("page_yard_sale", (-0.50, 1.18, 0.0200), 0.24, 0.31, rot("z", 5))
    for x, y in ((-0.02, 1.815), (-0.51, 1.78), (0.49, 1.83), (0.50, 1.385), (-0.50, 1.32)):
        p.tube("red_paint", [(x, y, 0.022), (x, y, 0.034)], 0.009, 8)
    return p


def newspaper_box():
    p = Prop()
    p.box("red_paint", (0, 0.82, 0), (0.46, 0.62, 0.40), 0.015)
    p.box("black", (0, 0.86, 0.205), (0.38, 0.34, 0.01), 0.004)
    p.page("page_paper", (0, 0.86, 0.212), 0.36, 0.30)
    p.box("chrome", (0, 1.06, 0.215), (0.16, 0.022, 0.03), 0.006)
    p.box("steel_worn", (0.15, 1.18, 0.05), (0.10, 0.12, 0.14), 0.01)
    for x in (-0.18, 0.18):
        for z in (-0.15, 0.15):
            p.tube("steel_worn", [(x, 0, z), (x, 0.52, z)], 0.016, 8)
    return p


def hydrant():
    p = Prop()
    p.tube("red_paint", [(0, y, 0) for y in (0, 0.05, 0.06, 0.5, 0.52, 0.56, 0.64, 0.69, 0.70, 0.75)],
           [0.15, 0.15, 0.10, 0.10, 0.135, 0.135, 0.11, 0.05, 0.03, 0.03], 16)
    p.tube("red_paint", [(-0.19, 0.42, 0), (0.19, 0.42, 0)], 0.05, 12)
    p.tube("steel_worn", [(-0.21, 0.42, 0), (-0.18, 0.42, 0)], 0.06, 6)
    p.tube("steel_worn", [(0.18, 0.42, 0), (0.21, 0.42, 0)], 0.06, 6)
    p.tube("red_paint", [(0, 0.38, 0), (0, 0.38, 0.17)], 0.065, 12)
    p.tube("steel_worn", [(0, 0.38, 0.16), (0, 0.38, 0.19)], 0.075, 6)
    return p


def bench():
    p = Prop()
    for i in range(4):
        p.box("wood", (0, 0.44, -0.16 + i * 0.12), (1.7, 0.035, 0.1), 0.006)
    for i in range(3):
        p.box("wood", (0, 0.60 + i * 0.13, -0.27 - i * 0.03), (1.7, 0.1, 0.035), 0.006, rot("x", -10))
    for x in (-0.7, 0.7):
        p.box("pole", (x, 0.21, 0.16), (0.05, 0.42, 0.05), 0.006)
        p.box("pole", (x, 0.45, -0.25), (0.05, 0.92, 0.05), 0.006, rot("x", -10))
        p.box("pole", (x, 0.41, -0.02), (0.05, 0.04, 0.42), 0.006)
    return p


def barricade(sign):
    """A striped trestle facing +Z, with or without the ROAD CLOSED sign."""
    p = Prop()
    for y in (0.5, 0.9):
        n = 8
        for i in range(n):
            p.box("red_paint" if i % 2 else "white_paint", (-1.4 + 2.8 * (i + 0.5) / n, y, 0), (2.8 / n, 0.2, 0.035), 0)
    for x in (-1.15, 1.15):
        for s in (-1, 1):
            p.box("wood", (x, 0.55, s * 0.17), (0.07, 1.14, 0.045), 0.005, rot("x", -s * 16))
    if sign:
        p.box("wood", (0, 1.35, -0.02), (1.3, 0.66, 0.02), 0.003)
        p.page("road_closed", (0, 1.35, -0.009), 1.28, 0.64)
        for x in (-0.55, 0.55):
            p.box("wood", (x, 0.95, -0.045), (0.06, 1.0, 0.03), 0.004)
    p.tube("lamp_glow", [(1.2, 1.12, 0), (1.2, 1.16, 0), (1.2, 1.22, 0), (1.2, 1.25, 0)], [0.05, 0.07, 0.07, 0.03], 12)
    return p


def scaffold():
    """A low painter's platform. Too low to walk under, high enough to slide under."""
    p = Prop()
    for x in (-1.25, 1.25):
        for z in (-0.62, 0.62):
            p.tube("steel_worn", [(x, 0, z), (x, 1.62 if x > 0 else 1.12, z)], 0.024, 10)
        for y in (0.98, 0.55 if x > 0 else 0.98):
            p.tube("steel_worn", [(x, y, -0.62), (x, y, 0.62)], 0.018, 8)
    for z in (-0.62, 0.62):
        p.tube("steel_worn", [(-1.25, 1.0, z), (1.25, 1.0, z)], 0.022, 8)
    for i in range(5):
        p.box("wood", (0.04 * (-1) ** i, 1.06, -0.52 + i * 0.26), (2.7, 0.04, 0.24), 0.004)
    p.tube("white_paint", [(0.7, 1.08, 0.2), (0.7, 1.27, 0.2)], 0.09, 16)
    p.tube("rust", [(0.95, 1.08, -0.1), (0.95, 1.22, -0.1)], 0.07, 14)
    return p


def shelf():
    p = Prop()
    for x in (-0.6, 0.6):
        for z in (-0.2, 0.2):
            p.box("green_paint", (x, 1.0, z), (0.04, 2.0, 0.04), 0.003)
    for y in (0.12, 0.72, 1.32, 1.94):
        p.box("steel_worn", (0, y, 0), (1.26, 0.03, 0.46), 0.004)
    return p


def diner_interior():
    """The room behind Ruby's windows. Front edge at Z = 0, 11.5 m wide, door at X = -1."""
    p, w, d = Prop(), 11.5, 7.4
    tile = 0.8  # a pair of checks
    x0, x1 = -w / 2, w / 2
    p.quad("checker", (x0, 0.01, 0), (x1, 0.01, 0), (x1, 0.01, -d), (x0, 0.01, -d),
           uvs=[(0, 0), (w / tile, 0), (w / tile, d / tile), (0, d / tile)])
    p.quad("cream", (x0, 2.95, -d), (x1, 2.95, -d), (x1, 2.95, 0), (x0, 2.95, 0))
    for low, high, paint in ((0, 1.0, "teal"), (1.0, 2.95, "cream")):
        p.quad(paint, (x0, low, -d), (x1, low, -d), (x1, high, -d), (x0, high, -d))
        p.quad(paint, (x0, low, 0), (x0, low, -d), (x0, high, -d), (x0, high, 0))
        p.quad(paint, (x1, low, -d), (x1, low, 0), (x1, high, 0), (x1, high, -d))
    # Counter, stools, and the back shelf with its coffee machines.
    p.box("teal", (0.3, 0.5, -4.9), (9.6, 1.0, 0.55), 0.01)
    p.box("chrome", (0.3, 0.98, -4.6), (9.7, 0.05, 0.03), 0.005)
    p.box("laminate", (0.3, 1.04, -4.85), (9.8, 0.05, 0.8), 0.012)
    for i in range(8):
        x = -4.1 + i * 1.22
        p.tube("chrome", [(x, 0, -4.05), (x, 0.03, -4.05), (x, 0.06, -4.05), (x, 0.68, -4.05)], [0.2, 0.19, 0.035, 0.035], 14)
        p.tube("chrome", [(x, 0.68, -4.05), (x, 0.72, -4.05)], 0.19, 18)
        p.tube("vinyl", [(x, 0.72, -4.05), (x, 0.78, -4.05), (x, 0.80, -4.05)], [0.185, 0.18, 0.14], 18)
    p.box("cream", (0.3, 0.45, -7.1), (9.6, 0.9, 0.55), 0.01)
    p.box("steel", (0.3, 0.92, -7.1), (9.7, 0.04, 0.6), 0.006)
    for x in (-3.4, -2.8):
        p.box("steel", (x, 1.18, -7.1), (0.42, 0.5, 0.4), 0.02)
        p.tube("black", [(x, 0.95, -6.85), (x, 1.05, -6.85), (x, 1.1, -6.85)], [0.075, 0.08, 0.05], 12)
    p.box("black", (1.4, 1.62, -7.38), (2.6, 0.72, 0.04), 0.004)  # hatch to the kitchen
    p.box("steel", (1.4, 1.24, -7.25), (2.7, 0.04, 0.3), 0.004)
    p.page("menu", (0.3, 2.45, -7.36), 7.2, 0.9)
    for x in (2.6, 3.0, 3.4):  # pies on the counter
        p.tube("chrome", [(x, 1.065, -4.85), (x, 1.16, -4.85), (x, 1.17, -4.85)], [0.07, 0.02, 0.17], 14)
        p.tube("pie", [(x, 1.17, -4.85), (x, 1.21, -4.85), (x, 1.23, -4.85)], [0.13, 0.15, 0.10], 16)
    for x in (-3.2, -0.6, 1.9, 4.2):
        p.box("chrome", (x, 1.13, -4.75), (0.12, 0.12, 0.09), 0.01)
        p.box("white_paint", (x + 0.45, 1.115, -4.8), (0.08, 0.1, 0.08), 0.012)
    # Booths under the windows.
    for x in (-3.9, 1.75, 4.15):
        for s in (-1, 1):
            p.box("vinyl", (x + s * 0.78, 0.36, -0.95), (0.52, 0.18, 1.25), 0.04)
            p.box("teal", (x + s * 0.78, 0.14, -0.95), (0.5, 0.27, 1.22), 0.01)
            p.box("vinyl", (x + s * 1.02, 0.78, -0.95), (0.13, 0.72, 1.25), 0.04)
        p.box("laminate", (x, 0.75, -0.9), (0.72, 0.04, 1.2), 0.012)
        p.box("chrome", (x, 0.75, -0.9), (0.735, 0.028, 1.215), 0.004)
        p.tube("chrome", [(x, 0, -0.95), (x, 0.03, -0.95), (x, 0.05, -0.95), (x, 0.73, -0.95)], [0.22, 0.2, 0.035, 0.035], 14)
        p.box("chrome", (x, 0.85, -0.45), (0.11, 0.15, 0.08), 0.01)
        p.tube("vinyl", [(x + 0.12, 0.77, -0.45), (x + 0.12, 0.89, -0.45), (x + 0.12, 0.95, -0.45)], [0.03, 0.03, 0.01], 10)
    p.box("white_paint", (4.0, 0.80, -1.1), (0.09, 0.09, 0.09), 0.02)  # one cup nobody cleared
    for x in (-3.9, 1.75, 4.15):
        pendant(p, x, 2.0, -0.95)
    for x in (-3.0, -0.8, 1.4, 3.6):
        pendant(p, x, 2.15, -4.7)
    return p


def pendant(p, x, y, z):
    p.tube("black", [(x, y + 0.1, z), (x, 2.95, z)], 0.008, 6)
    p.tube("vinyl", [(x, y + 0.14, z), (x, y + 0.10, z), (x, y, z)], [0.04, 0.07, 0.2], 18, caps=False)
    p.tube("warm_glow", [(x, y + 0.09, z), (x, y + 0.04, z), (x, y - 0.01, z)], [0.03, 0.055, 0.03], 12)


def door_notice():
    p = Prop()
    p.page("page_closed", (0, 0, 0.002), 0.44, 0.28)
    return p


def calendar():
    p = Prop()
    p.page("page_calendar", (0, 0, 0.006), 0.4, 0.515)
    p.box("white_paint", (0, 0, 0.002), (0.4, 0.515, 0.004), 0.001)
    return p


def pine(seed, height):
    """Tiers of drooping, ragged boughs. Meant to be seen as a dark shape in fog."""
    p, rng = Prop(), np.random.default_rng(seed)
    p.tube("bark", [(0, 0, 0), (0, height * 0.5, 0), (0, height * 0.97, 0)], [height * 0.018, height * 0.011, 0.015], 8)
    tiers = int(height * 1.7)
    for t in range(tiers):
        f = t / (tiers - 1)
        y = height * (0.16 + 0.82 * f)
        reach = height * 0.20 * (1 - f) ** 0.85 + 0.12
        boughs = max(5, int(11 - 5 * f))
        start = rng.random() * 6.3
        for b in range(boughs):
            a = start + 2 * np.pi * (b + rng.uniform(-0.25, 0.25)) / boughs
            r = reach * rng.uniform(0.7, 1.12)
            out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
            base = np.array([0, y + rng.uniform(-0.1, 0.1), 0])
            width = r * 0.42
            droop = r * rng.uniform(0.30, 0.5)
            mat = "needles" if rng.random() < 0.65 else "needles_light"
            steps = 5
            for s in range(steps):  # overlapping leaf shapes along the bough
                f0, f1 = s / steps, (s + 1.5) / steps
                w0 = width * (1 - f0) * rng.uniform(0.8, 1.15)
                c0 = base + out * r * f0 - np.array([0, droop * f0 ** 1.6, 0])
                c1 = base + out * r * min(f1, 1.05) - np.array([0, droop * min(f1, 1.05) ** 1.6, 0])
                sag = np.array([0, -0.22 * w0, 0])
                for sgn in (-1, 1):
                    p.tri(mat, [c0, c1, c0 + (c1 - c0) * 0.55 + side * sgn * w0 + sag])
    return p


def fence():
    """A 3 m panel of chain link, 2.4 m tall."""
    p = Prop()
    for x in (-1.5, 1.5):
        p.tube("steel_worn", [(x, 0, 0), (x, 2.45, 0)], 0.03, 10)
    for y in (0.08, 2.4):
        p.tube("steel_worn", [(-1.5, y, 0), (1.5, y, 0)], 0.02, 8)
    p.quad("chain_link", (-1.5, 0.05, 0), (1.5, 0.05, 0), (1.5, 2.4, 0), (-1.5, 2.4, 0), uvs=[(0, 2.35), (3, 2.35), (3, 0), (0, 0)])
    return p


def utility_pole():
    p = Prop()
    p.tube("bark", [(0, 0, 0), (0, 9.5, 0)], [0.15, 0.10], 12)
    p.box("wood_dark", (0, 8.8, 0), (2.2, 0.11, 0.09), 0.008)
    for x in (-1.0, -0.5, 0.5, 1.0):
        p.tube("steel_worn", [(x, 8.86, 0), (x, 8.98, 0)], [0.035, 0.022], 8)
    p.tube("steel_worn", [(0.28, 7.3, 0), (0.28, 8.15, 0)], 0.19, 14)
    return p


def wire(length, sag):
    p = Prop()
    t = np.linspace(-1, 1, 17)
    for x in (-1.0, -0.5, 0.5, 1.0):
        p.tube("black", [(x, 8.98 - sag * (1 - k * k), length / 2 * (1 + k)) for k in t], 0.011, 5, caps=False)
    return p


def tube_light():
    p = Prop()
    p.box("white_paint", (0, -0.03, 0), (1.25, 0.06, 0.2), 0.008)
    for z in (-0.05, 0.05):
        p.tube("tube_glow", [(-0.6, -0.08, z), (0.6, -0.08, z)], 0.017, 10)
    return p


def wall_lamp():
    """Fixes to a wall at Z = 0 and reaches out along +Z."""
    p = Prop()
    p.box("pole", (0, 0, 0.015), (0.12, 0.16, 0.03), 0.006)
    p.tube("pole", [(0, 0.03, 0.02), (0, 0.10, 0.14), (0, 0.08, 0.28), (0, 0.02, 0.32)], 0.014, 8)
    p.tube("green_paint", [(0, 0.03, 0.32), (0, 0.0, 0.32), (0, -0.07, 0.32)], [0.04, 0.08, 0.17], 18, caps=False)
    p.tube("lamp_glow", [(0, -0.01, 0.32), (0, -0.05, 0.32), (0, -0.09, 0.32)], [0.03, 0.045, 0.02], 12)
    return p


def yard_textures():
    """The sawn end of a log, a phone screen, and the painted signs."""
    size = 256
    y, x = np.mgrid[0:size, 0:size] / size - 0.5
    noise = tile_noise(size, (6, 6), 21)
    radius = np.hypot(x, y) * (1 + 0.12 * (noise - 0.5))
    rings = 0.80 + 0.16 * np.sin(radius * 150 + noise * 3)
    angle = np.arctan2(y, x)
    cracks = np.clip(1 - np.abs(np.sin(angle * 2.5 + noise)) * 26, 0, 1) * (radius < 0.36)
    save_gray(np.where(radius > 0.45, 0.22, rings - 0.5 * cracks), os.path.join(PROPS, "log_end.png"))

    screen = Image.new("RGB", (128, 160), (168, 196, 214))
    text(screen, (64, 26), "NO SERVICE", "bebas_neue", 24, (24, 36, 60), spacing=2)
    text(screen, (64, 78), "11:52", "bebas_neue", 58, (24, 36, 60), spacing=2)
    text(screen, (64, 130), "1 MEMO", "bebas_neue", 30, (130, 24, 24), spacing=2)
    screen.save(os.path.join(PROPS, "phone_screen.png"))

    board = Image.fromarray((np.stack([tile_noise(768, (3, 90), 4) * 14 + c for c in (44, 38, 31)], -1)).astype(np.uint8)).crop((0, 0, 768, 420))
    cream = (206, 194, 160)
    text(board, (384, 92), "BLACKWOOD", "alfa_slab_one", 96, cream)
    text(board, (384, 186), "TIMBER & MILL CO.", "alfa_slab_one", 48, cream)
    ImageDraw.Draw(board).line((90, 236, 678, 236), fill=cream, width=4)
    text(board, (384, 288), "ACTIVE LOGGING AREA", "bebas_neue", 46, (216, 150, 60))
    text(board, (384, 350), "NO ENTRY AFTER SUNSET", "bebas_neue", 46, (216, 150, 60))
    wear(board, 9, 0.16).save(os.path.join(PRINT, "yard_sign.png"))

    trail = Image.fromarray((np.stack([tile_noise(640, (3, 60), 6) * 14 + c for c in (66, 44, 26)], -1)).astype(np.uint8)).crop((0, 0, 640, 200))
    text(trail, (330, 66), "BLACKWOOD TRAIL", "alfa_slab_one", 46, (226, 206, 150))
    text(trail, (330, 136), "LOGGING YARD  0.8 MI", "bebas_neue", 50, (226, 206, 150))
    wear(trail, 12, 0.12).save(os.path.join(PRINT, "trail_sign.png"))


def add_log(p, a, b, radius, taper=0.92):
    """A felled trunk from a to b with sawn ends."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    way = (b - a) / np.linalg.norm(b - a)
    p.tube("bark", [a, a + (b - a) * 0.33, a + (b - a) * 0.66, b], [radius, radius * 0.98, radius * (0.96 + taper - 0.94), radius * taper], 14, caps=False)
    side = np.cross(way, [0, 1.0, 0]) if abs(way[1]) < 0.9 else np.array([1.0, 0, 0])
    side /= np.linalg.norm(side)
    up = np.cross(side, way)
    for centre, s, r in ((a, -1, radius), (b, 1, radius * taper)):
        ring = [(np.cos(t), np.sin(t)) for t in np.linspace(0, 2 * np.pi, 15)]
        for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
            points = [centre + way * s * 0.002, centre + (side * c0 + up * s0) * r, centre + (side * c1 + up * s1) * r]
            uvs = [(0.5, 0.5), (0.5 + 0.47 * c0, 0.5 + 0.47 * s0), (0.5 + 0.47 * c1, 0.5 + 0.47 * s1)]
            if np.cross(points[1] - points[0], points[2] - points[0]) @ (way * s) < 0:
                points, uvs = points[::-1], uvs[::-1]
            p.tri("log_end", points, uvs=uvs)


def log_pile(seed, rows, length=6.0, radius=0.29):
    """Logs along X, stacked in a pyramid between stakes. Rows count down going up."""
    p, rng = Prop(), np.random.default_rng(seed)
    for level in range(rows):
        count = rows + 1 - level
        for i in range(count):
            z = (i - (count - 1) / 2) * radius * 2.02
            y = radius + level * radius * 1.74
            r, slip, tilt = radius * rng.uniform(0.9, 1.0), rng.uniform(-0.25, 0.25), rng.uniform(-0.02, 0.02)
            add_log(p, (-length / 2 + slip, y, z - tilt), (length / 2 + slip, y, z + tilt), r)
    edge = (rows + 0.2) * radius + 0.12
    for x in (-length * 0.32, length * 0.32):
        for s in (-1, 1):
            p.tube("wood_dark", [(x, 0, s * edge), (x + 0.02, 1.0, s * (edge + 0.05))], 0.05, 8)
    return p


def stump():
    p = Prop()
    p.tube("bark", [(0, -0.05, 0), (0, 0.1, 0), (0, 0.46, 0)], [0.52, 0.38, 0.33], 14, caps=False)
    ring = np.linspace(0, 2 * np.pi, 15)
    for a, b in zip(ring, ring[1:]):
        p.tri("log_end", [(0, 0.46, 0), (0.33 * np.cos(b), 0.46, 0.33 * np.sin(b)), (0.33 * np.cos(a), 0.46, 0.33 * np.sin(a))],
              uvs=[(0.5, 0.5), (0.5 + 0.47 * np.cos(b), 0.5 + 0.47 * np.sin(b)), (0.5 + 0.47 * np.cos(a), 0.5 + 0.47 * np.sin(a))])
    return p


def felled_log():
    p = Prop()
    add_log(p, (-4.2, 0.42, 0), (4.2, 0.36, 0.1), 0.42, 0.84)
    for x, a, r in ((-1.8, 0.7, 0.05), (0.6, -0.9, 0.045), (1.9, 0.3, 0.04), (3.0, 2.4, 0.035)):
        p.tube("bark", [(x, 0.5, 0), (x + 0.15, 0.5 + 0.55 * np.cos(a), 0.55 * np.sin(a))], [r, r * 0.5], 7)
    return p


def work_light():
    """Twin halogen lamps on a tripod, shining along +Z."""
    p = Prop()
    for a in (0.5, 2.6, 4.7):
        p.tube("yellow_paint", [(0.55 * np.cos(a), 0, 0.55 * np.sin(a)), (0, 0.95, 0)], 0.014, 8)
    p.tube("yellow_paint", [(0, 0.6, 0), (0, 2.0, 0)], 0.018, 10)
    p.box("yellow_paint", (0, 2.0, 0), (0.75, 0.035, 0.035))
    tip = rot("x", 14)
    for x in (-0.24, 0.24):
        p.box("yellow_paint", (x, 2.14, 0), (0.30, 0.21, 0.12), 0.01, tip)
        p.box("work_glow", np.array([x, 2.14, 0]) + tip @ np.array([0, 0, 0.062]), (0.24, 0.15, 0.006), 0.002, tip)
        for i in range(4):
            p.box("black", np.array([x, 2.08 + i * 0.04, 0]) + tip @ np.array([0, 0, 0.075]), (0.27, 0.006, 0.006), 0.001, tip)
    p.tube("black", [(0, 1.0, 0), (0.12, 0.4, -0.05), (0.3, 0.015, -0.3), (0.9, 0.015, -0.8), (1.6, 0.015, -0.7)], 0.01, 6)
    return p


def signpost(page, width, height, lift, posts):
    p = Prop()
    for x in posts:
        p.box("wood_dark", (x, (lift + height) / 2 + 0.05, -0.06), (0.10, lift + height + 0.1, 0.10), 0.01)
    p.box("wood_dark", (0, lift + height / 2, 0), (width + 0.06, height + 0.06, 0.05), 0.008)
    p.page(page, (0, lift + height / 2, 0.027), width, height)
    return p


def pipe_gate():
    """A forestry gate across a track, five metres wide, shut and chained."""
    p = Prop()
    for x in (-2.55, 2.55):
        p.tube("yellow_paint", [(x, 0, 0), (x, 1.35, 0)], 0.07, 14)
    for y in (0.5, 0.82, 1.14):
        p.tube("yellow_paint", [(-2.5, y, 0), (2.4, y, 0)], 0.032, 10)
    for x in (-2.4, -0.8, 0.8, 2.35):
        p.tube("yellow_paint", [(x, 0.5, 0), (x, 1.14, 0)], 0.026, 8)
    p.tube("yellow_paint", [(-2.45, 0.5, 0), (-0.8, 1.14, 0)], 0.02, 8)
    for i in range(9):
        a = i * 0.7
        p.tube("steel_worn", [(2.45 + 0.05 * np.cos(a), 0.98 - 0.015 * i, 0.08 * np.sin(a)), (2.45 + 0.05 * np.cos(a + 0.7), 0.965 - 0.015 * i, 0.08 * np.sin(a + 0.7))], 0.012, 6)
    p.box("steel_worn", (2.5, 0.80, 0.10), (0.06, 0.07, 0.025), 0.008)
    return p


def torn_jacket():
    """Snagged on a broken post by the hood, one sleeve gone."""
    p, rng = Prop(), np.random.default_rng(8)
    p.tube("wood_dark", [(0, 0, 0), (0.03, 0.8, 0), (0.02, 1.32, 0.02)], [0.075, 0.07, 0.05], 9)
    around, down = 20, 12
    grid = np.zeros((down + 1, around + 1, 3))
    for i in range(down + 1):
        t = i / down
        for k in range(around + 1):
            a = -2.5 + 5.0 * k / around
            fold = 0.035 * np.sin(a * 5 + 1.5) * t + 0.02 * np.sin(a * 9 + t * 5)
            r = 0.075 + 0.17 * t ** 0.7 + fold
            grid[i, k] = (0.02 + np.sin(a) * r * 1.25, 1.36 - 0.80 * t + 0.03 * np.sin(k * 0.9), 0.02 + np.cos(a) * r * 0.62)
    grid[-1, :, 1] += rng.uniform(-0.05, 0.10, around + 1)
    for i in range(down):
        for k in range(around):
            if (i > 6 and k in (6, 7)) or (i > 8 and k in (13,)):
                continue  # claw slits
            p.quad("red_cloth", grid[i, k], grid[i + 1, k], grid[i + 1, k + 1], grid[i, k + 1])
    p.tube("red_cloth", [(0.20, 1.16, 0.04), (0.29, 0.98, 0.07), (0.31, 0.72, 0.09), (0.30, 0.52, 0.08)], [0.05, 0.062, 0.055, 0.06], 12, caps=False)
    return p


def flip_phone():
    """Open, lying on its back. The hinge is along X."""
    p = Prop()
    p.box("black", (0, 0.008, 0.045), (0.048, 0.016, 0.088), 0.005)
    lid = rot("x", 68)
    p.box("black", np.array([0, 0.014, 0]) + lid @ np.array([0, 0.005, -0.045]), (0.048, 0.011, 0.088), 0.004, lid)
    p.page("phone_glow", np.array([0, 0.014, 0]) + lid @ np.array([0, 0.0112, -0.048]), 0.036, 0.045, lid @ rot("x", -90))
    for row in range(4):
        for col in range(3):
            p.box("steel_worn", (-0.014 + col * 0.014, 0.0165, 0.03 + row * 0.014), (0.011, 0.002, 0.009), 0.001)
    p.tube("steel_worn", [(-0.024, 0.014, 0), (0.024, 0.014, 0)], 0.006, 10)
    return p


def saw_bench():
    p = Prop()
    for x in (-1.6, 1.6):
        for z in (-0.4, 0.4):
            p.box("wood_dark", (x, 0.4, z), (0.14, 0.8, 0.14), 0.01)
    p.box("wood", (0, 0.84, -0.27), (3.8, 0.08, 0.46), 0.008)
    p.box("wood", (0, 0.84, 0.27), (3.8, 0.08, 0.46), 0.008)
    teeth, r = 36, 0.62
    for i in range(teeth):
        a0, a1 = 2 * np.pi * i / teeth, 2 * np.pi * (i + 1) / teeth
        ring = [np.array([np.cos(a) * k, 0.86 + np.sin(a) * k, 0]) for a, k in ((a0, r), (a1, r), (a1, r + 0.045))]
        for s in (-1, 1):
            off = np.array([0, 0, 0.004 * s])
            centre = np.array([0, 0.86, 0])
            tri = [centre + off, ring[0] + off, ring[1] + off]
            tip = [ring[0] + off, ring[2] + off, ring[1] + off]
            p.tri("steel_worn", tri if s > 0 else tri[::-1])
            p.tri("steel_worn", tip if s > 0 else tip[::-1])
    p.tube("steel", [(0, 0.86, -0.3), (0, 0.86, 0.3)], 0.05, 12)
    return p


def desk():
    p = Prop()
    p.box("wood_dark", (0, 0.74, 0), (1.5, 0.05, 0.75), 0.008)
    for x in (-0.55, 0.55):
        p.box("wood_dark", (x, 0.36, 0), (0.36, 0.72, 0.68), 0.006)
        for i in range(3):
            p.box("wood", (x, 0.14 + i * 0.23, 0.345), (0.31, 0.20, 0.02), 0.004)
            p.box("steel_worn", (x, 0.15 + i * 0.23, 0.362), (0.09, 0.015, 0.012), 0.003)
    p.box("cream", (-0.35, 0.768, 0.05), (0.21, 0.006, 0.28), 0.001, rot("y", 12))
    p.box("white_paint", (-0.33, 0.775, 0.07), (0.21, 0.006, 0.28), 0.001, rot("y", -7))
    p.tube("green_paint", [(0.52, 0.765, -0.18), (0.52, 0.785, -0.18)], 0.09, 16)
    p.tube("steel_worn", [(0.52, 0.78, -0.18), (0.50, 1.02, -0.20), (0.40, 1.16, -0.10)], 0.009, 8)
    p.tube("green_paint", [(0.40, 1.17, -0.10), (0.38, 1.13, -0.07), (0.34, 1.05, -0.02)], [0.03, 0.05, 0.095], 16, caps=False)
    return p


def broken_bridge():
    """What is left of a footbridge: two posts, and the deck hanging down the bank along -Z."""
    p, rng = Prop(), np.random.default_rng(3)
    for x in (-0.75, 0.75):
        p.box("wood_dark", (x, 0.6, 0.35), (0.16, 1.5, 0.16), 0.012)
        p.tube("rope", [(x, 1.15, 0.30), (x * 1.02, 0.55, 0.02), (x * 0.96, -0.6, -0.12), (x * 0.9, -2.1, -0.10), (x * 0.8, -3.4, -0.22)], 0.022, 7)
        p.tube("rope", [(x, 0.05, 0.3), (x, -0.05, 0.02), (x * 0.97, -1.0, -0.06), (x * 0.92, -3.0, -0.08)], 0.022, 7)
    for i in range(11):
        if i in (3, 7, 8):
            continue
        p.box("wood", (rng.uniform(-0.05, 0.05), -0.22 - i * 0.27, -0.09 - 0.012 * i), (1.55, 0.18, 0.035), 0.004, rot("z", rng.uniform(-7, 7) * (1 + i * 0.25)))
    for i in range(3):
        p.box("wood", (0, 0.02, 0.9 - i * 0.24), (1.6, 0.04, 0.19), 0.004, rot("y", rng.uniform(-3, 3)))
    return p


def rock_wall(seed, length=52.0, height=5.7):
    """A cut earth and rock face along X, top edge at Y = 0, facing +Z. The rock stands 0.05 to 0.5 out from Z = 0."""
    p, rng = Prop(), np.random.default_rng(seed)
    nx, ny = int(length / 0.95), 7
    points = np.zeros((ny + 1, nx + 1, 3))
    for i in range(ny + 1):
        for k in range(nx + 1):
            out = rng.uniform(0.05, 0.5) if 0 < i < ny else rng.uniform(0.08, 0.2)
            loose = 0 < i < ny
            points[i, k] = (length * (k / nx - 0.5) + rng.uniform(-0.28, 0.28) * (0 < k < nx),
                            -height * i / ny + rng.uniform(-0.24, 0.24) * loose, out)
    for i in range(ny):
        for k in range(nx):
            a, b, c, d = points[i, k], points[i + 1, k], points[i + 1, k + 1], points[i, k + 1]
            for tri in ((a, b, c), (a, c, d)) if rng.random() < 0.5 else ((a, b, d), (b, c, d)):
                p.tri("rock", tri)
    for a, b in zip(points[0], points[0][1:]):  # turf over the edge
        back = np.array([1, 0, 0])
        p.quad("turf", a * back + [0, 0.012, -0.05], a + [0, 0.012, 0.03], b + [0, 0.012, 0.03], b * back + [0, 0.012, -0.05])
        p.quad("turf", a + [0, 0.012, 0.03], a + [0, -rng.uniform(0.1, 0.3), 0.05], b + [0, -rng.uniform(0.1, 0.3), 0.05], b + [0, 0.012, 0.03])
    return p


def boulder(seed):
    p, rng = Prop(), np.random.default_rng(seed)
    bumps = rng.normal(size=(7, 3))
    bumps /= np.linalg.norm(bumps, axis=1, keepdims=True)
    size = rng.uniform(0.75, 1.0, 7)

    def at(i, k):
        a, b = np.pi * i / 7, 2 * np.pi * (k % 11) / 11
        n = np.array([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)])
        return n * min(s / max(n @ d, 0.5) for s, d in zip(size, bumps)) * np.array([0.62, 0.46, 0.55]) + np.array([0, 0.25, 0])

    for i in range(7):
        for k in range(11):
            a, b, c, d = at(i, k), at(i + 1, k), at(i + 1, k + 1), at(i, k + 1)
            for tri in ((a, c, b), (a, d, c)):
                if np.linalg.norm(np.cross(tri[1] - tri[0], tri[2] - tri[0])) > 1e-6:
                    p.tri("rock", tri)
    return p


def grass_tuft(seed):
    p, rng = Prop(), np.random.default_rng(seed)
    for _ in range(24):
        a, lean, tall = rng.uniform(0, 6.3), rng.uniform(0.12, 0.40), rng.uniform(0.18, 0.46)
        foot = np.array([rng.normal(0, 0.09), 0, rng.normal(0, 0.09)])
        out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)]) * 0.012
        middle = foot + out * lean * 0.35 + np.array([0, tall * 0.65, 0])
        tip = foot + out * lean + np.array([0, tall * 0.92, 0])
        p.tri("grass", [foot - side, foot + side, middle + side * 0.8])
        p.tri("grass", [foot - side, middle + side * 0.8, middle - side * 0.8])
        p.tri("grass", [middle - side * 0.8, middle + side * 0.8, tip])
    return p


# The mill: front at Z = 0 facing +Z, running back along -Z. Collision in the yard scene uses the same numbers.
MILL = dict(half=9.0, deep=11.0, loft=3.9, eave=6.6, ridge=9.2, opening=2.3, lintel=6.9, room=-6.0, room_side=-1.0, door=(3.05, 4.95), door_top=6.5)


def mill():
    p, rng, m = Prop(), np.random.default_rng(17), MILL
    half, deep, loft, eave, ridge = (m[k] for k in ("half", "deep", "loft", "eave", "ridge"))
    top = lambda x: eave + (ridge - eave) * (1 - abs(x) / half)

    def board(at, y0, y1, along_x, wide=0.3):
        """One upright plank, a little out of true."""
        if y1 - y0 < 0.05:
            return
        x, z = at
        size = (wide - 0.012, y1 - y0, 0.035) if along_x else (0.035, y1 - y0, wide - 0.012)
        nudge = rng.uniform(-0.008, 0.008)
        p.box("barn", (x + (0 if along_x else nudge), (y0 + y1) / 2, z + (nudge if along_x else 0)), size, 0.004)

    count = int(half * 2 / 0.3)
    for i in range(count):
        x = -half + 0.15 + i * 0.3
        ragged = rng.uniform(0, 0.05)
        board((x, 0), ragged, loft - 0.02, True)  # front, lower storey
        if abs(x) > m["opening"]:
            board((x, 0), loft + 0.02, top(x) - 0.05, True)
        else:
            board((x, 0), m["lintel"], top(x) - 0.05, True)
        board((x, -deep), ragged, top(x) - 0.05, True)
        if x > m["room_side"]:  # wall of the office
            inside_door = m["door"][0] < x < m["door"][1]
            board((x, m["room"]), m["door_top"] if inside_door else loft, top(x) - 0.05, True)
    for i in range(int(deep / 0.3) + 1):
        z = -0.15 - i * 0.3
        if z < -deep:
            break
        for x in (-half, half):
            gone = x > 0 and i in (28, 29, 30, 31)  # the office window
            board((x, z), rng.uniform(0, 0.05), 5.0 if gone else eave - 0.05, False)
            if gone:
                board((x, z), 6.1, eave - 0.05, False)
        if z < m["room"]:
            board((m["room_side"], z), loft, top(m["room_side"]) - 0.05, False)
    for i in range(count):  # loft floor
        p.box("barn", (-half + 0.15 + i * 0.3, loft - 0.03, -deep / 2), (0.288, 0.05, deep), 0.004)
    for x in (-half + 0.1, -m["opening"] - 0.1, m["opening"] + 0.1, half - 0.1):
        p.box("wood_dark", (x, top(x) / 2 - 0.1, 0.05), (0.2, top(x) - 0.2, 0.14), 0.012)
    p.box("wood_dark", (0, loft - 0.12, 0.05), (half * 2, 0.24, 0.13), 0.01)
    p.box("wood_dark", (0, m["lintel"], 0.05), (m["opening"] * 2 + 0.4, 0.22, 0.13), 0.01)
    for z in (-1.8, -4.2, -7.6, -10.0):  # rafters
        for s in (-1, 1):
            angle = np.degrees(np.arctan2(ridge - eave, half))
            p.box("wood_dark", (s * half / 2, (eave + ridge) / 2 - 0.16, z), (np.hypot(half, ridge - eave), 0.16, 0.10), 0.01, rot("z", -s * angle))
        p.box("wood_dark", (0, eave + 0.55, z), (half * 1.55, 0.14, 0.09), 0.01)
    p.box("wood_dark", (0, 7.75, 0.7), (0.2, 0.24, 1.9), 0.012)  # hoist beam
    p.tube("steel_worn", [(0, 7.62, 1.45), (0, 6.35, 1.45)], 0.018, 7)
    p.tube("steel_worn", [(0, 6.35, 1.45), (0.09, 6.22, 1.45), (0.07, 6.10, 1.45), (-0.05, 6.08, 1.45), (-0.09, 6.17, 1.45)], 0.022, 8)
    for y, h in ((1.7, 3.2),):  # sliding door on its rail
        p.box("steel_worn", (-5.2, 3.42, 0.11), (6.4, 0.07, 0.05), 0.006)
        for i in range(10):
            p.box("wood_dark", (-6.35 + i * 0.3, y, 0.10), (0.288, h, 0.04), 0.004)
        for yy in (0.5, 2.9):
            p.box("wood_dark", (-5.0, yy, 0.14), (3.0, 0.16, 0.04), 0.006)
        p.box("wood_dark", (-5.0, y, 0.14), (3.75, 0.16, 0.035), 0.006, rot("z", 39))
    # Tin roof, corrugated along its length
    ribs = 88
    for s in (-1, 1):
        for i in range(ribs):
            z0, z1 = (0.55 - (deep + 1.1) * k / ribs for k in (i, i + 1))
            y0, y1 = (0.035 * (k % 2) for k in (i, i + 1))
            low, high = s * (half + 0.5), 0.0
            fall = (ridge - eave) / half * 0.5
            quad = [(low, eave - fall + y0, z0), (low, eave - fall + y1, z1), (high, ridge + y1, z1), (high, ridge + y0, z0)]
            if rng.random() < 0.02:
                continue
            p.quad("roof_tin", *(quad if s < 0 else quad[::-1]))
    return p


def yard_props():
    return {
        "log_pile_a": log_pile(1, 4), "log_pile_b": log_pile(2, 3, 5.2, 0.31), "stump": stump(), "felled_log": felled_log(), "work_light": work_light(),
        "yard_sign": signpost("page_yard", 2.0, 1.094, 1.05, (-0.8, 0.8)), "trail_sign": signpost("page_trail", 1.28, 0.40, 1.25, (0,)),
        "pipe_gate": pipe_gate(), "torn_jacket": torn_jacket(), "flip_phone": flip_phone(), "saw_bench": saw_bench(), "desk": desk(),
        "broken_bridge": broken_bridge(), "rock_wall_a": rock_wall(31), "rock_wall_b": rock_wall(44), "boulder_a": boulder(1), "boulder_b": boulder(6),
        "grass_a": grass_tuft(1), "grass_b": grass_tuft(2), "mill": mill(),
    }


def main():
    os.makedirs(PROPS, exist_ok=True)
    os.makedirs(PRINT, exist_ok=True)
    textures()
    yard_textures()
    missing_person(sys.argv[1] if len(sys.argv) > 1 else None)
    small_pages()
    props = {
        "crate_large": crate(1.5, 1.5, 1.5), "crate_medium": crate(1.2, 0.95, 1.0), "crate_small": crate(0.7, 0.6, 0.7),
        "pallet": pallet(), "barrel": barrel(), "dumpster": dumpster(), "trash_bag_a": trash_bag(1), "trash_bag_b": trash_bag(5),
        "cardboard_a": cardboard(0.55, 0.4, 0.45), "cardboard_b": cardboard(0.4, 0.28, 0.32),
        "streetlight": streetlight(), "payphone": payphone(), "handset": handset(), "axe": axe(), "hard_hat": hard_hat(), "notice_board": notice_board(),
        "newspaper_box": newspaper_box(), "hydrant": hydrant(), "bench": bench(), "barricade": barricade(False), "barricade_sign": barricade(True), "scaffold": scaffold(), "shelf": shelf(),
        "pine_a": pine(1, 13), "pine_b": pine(2, 17), "pine_c": pine(3, 9), "fence": fence(),
        "utility_pole": utility_pole(), "wire": wire(24, 0.7), "calendar": calendar(), "diner_interior": diner_interior(), "door_notice": door_notice(), "tube_light": tube_light(), "wall_lamp": wall_lamp(),
    }
    props.update(yard_props())
    for name, prop in props.items():
        print(f"{name:15} {prop.save(name)} triangles")


if __name__ == "__main__":
    main()

"""Copies the city pieces the game uses out of the Downtown City MegaKit.

    python3 tools/import_environment.py "<pack>/Exports/glTF (Godot)"

Add a name to PIECES and run it again to bring in another piece. Each becomes a small .glb in
assets/environments/city/ whose surfaces use the shared materials in assets/materials/, so
changing brick.tres changes every brick wall. Needs NumPy and Pillow.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from gltf_io import GlbWriter, Gltf  # noqa: E402

ASSETS = os.path.join(HERE, "..", "assets")
CITY = os.path.join(ASSETS, "environments", "city")
TEXTURES = os.path.join(ASSETS, "materials", "textures")

PIECES = """
Door_1 Door_2 DoorFrame_Metal_Single DoorFrame_Trim
Metal_FirstFloor_Window Metal_FirstFloor_Wall Metal_FullWindow
Trim_FirstFloor_Window_001 Trim_FirstFloor_Wall
Brick_Plain_1 Brick_Plain_3 Brick_TopTrim Brick_Window_Trim Brick_Window_Square_Single
Brick_RedWhite_DoubleWindow Brick_Window_CurvedDouble Metal_Window
Cornice_Brick_Center Cornice_Trim_Center Cornice_Metal_Center
Brick_InteriorWall_3 Floor_2x2 Roof_4x4
Street_2Lane Street_Asphalt_6x6 Decal_DoubleYellow_Straight Decal_Crosswalk
Prop_ACUnit Prop_Drain Prop_ManholeCover Building_Small_1
""".split()

# The pack's material names -> ours.
MATERIALS = {
    "MI_Asphalt": "asphalt", "MI_Concrete": "concrete", "MI_RedBrick": "brick", "MI_RedBrick_Pale": "brick_pale",
    "MI_Trim": "stone_trim", "MI_Trim_Dark": "metal_trim_dark", "MI_Trim_Green": "metal_trim_green",
    "MI_Trim_MetalConcrete": "metal_concrete", "MI_Glass": "glass", "MI_StreetDecals": "road_paint",
    "MI_Ornaments": "ornaments", "MI_InteriorWall": "brick_inside", "MI_InteriorFloor": "floor_tile", "MI_InteriorRoof": "concrete",
    "MI_FakeInterior": "window_dark", "MI_FakeInterior_1": "window_lit", "MI_FakeInterior_2": "window_dark",
    "MI_FakeInterior_3": "window_dark", "MI_FakeInterior_4": "window_dark",
}

# Extra copies of a piece with one material swapped, or left out: new name -> (piece, from, to).
VARIANTS = {
    "metal_fullwindow_open": ("Metal_FullWindow", "window_dark", None),
    "brick_window_curveddouble_lit": ("Brick_Window_CurvedDouble", "window_dark", "window_lit"),
    "brick_window_trim_lit": ("Brick_Window_Trim", "window_dark", "window_lit"),
}

# file: (pixels, saved as)
IMAGES = {
    "T_Concrete_Asphalt_BaseColor": (2048, "jpg"), "T_Concrete_BaseColor": (1024, "jpg"), "T_Concrete_Normal": (1024, "png"),
    "T_Concrete_ORM": (1024, "jpg"), "T_RedBrick_BaseColor": (2048, "jpg"), "T_RedBrick_Normal": (1024, "png"),
    "T_RedBrick_ORM": (1024, "jpg"), "T_Trim_BaseColor": (2048, "jpg"), "T_Trim_Normal": (1024, "png"), "T_Trim_ORM": (1024, "jpg"),
    "T_MetalConcrete_BaseColor": (2048, "jpg"), "T_MetalConcrete_Normal": (1024, "png"), "T_MetalConcrete_ORM": (1024, "jpg"),
    "T_Ornaments_BaseColor": (1024, "jpg"), "T_Ornaments_Normal": (1024, "png"), "T_Ornaments_ORM": (1024, "jpg"),
    "T_MarbleFloor_BaseColor": (1024, "jpg"), "T_MarbleFloor_Normal": (1024, "png"), "T_MarbleFloor_ORM": (1024, "jpg"),
    "T_Street_Decals": (2048, "png"), "T_lit_interior_2": (512, "jpg"),
}

IMPORT = """[remap]

importer="scene"

[params]

_subresources={{
"materials": {{
{links}
}}
}}
"""


def convert(folder, piece, save_as=None, swap=None):
    source, glb = Gltf(os.path.join(folder, piece + ".gltf")), GlbWriter()
    glb.json["asset"]["generator"] = "bloodmoon import_environment.py"
    index = {}
    nodes = []
    for node in source.json["nodes"]:
        if "mesh" not in node:
            continue
        prims = []
        for prim in source.json["meshes"][node["mesh"]]["primitives"]:
            name = MATERIALS[source.json["materials"][prim["material"]]["name"]]
            position = source.accessor(prim["attributes"]["POSITION"]).astype(np.float32)
            if source.json["materials"][prim["material"]]["name"] == "MI_FakeInterior":
                position = position - np.float32([0, 0, 0.04])  # some share a plane with the glass and flicker
            if swap and name == swap[0]:
                name = swap[1]
                if name is None:
                    continue
            if name not in index:
                index[name] = glb.add("materials", {"name": name, "doubleSided": True})
            a = prim["attributes"]
            prims.append({"attributes": {
                "POSITION": glb.accessor(position, "VEC3", True, 34962),
                "NORMAL": glb.accessor(source.accessor(a["NORMAL"]).astype(np.float32), "VEC3", target=34962),
                "TEXCOORD_0": glb.accessor(source.accessor(a["TEXCOORD_0"]).astype(np.float32), "VEC2", target=34962)},
                "indices": glb.accessor(source.accessor(prim["indices"]).reshape(-1).astype(np.uint32), "SCALAR", target=34963),
                "material": index[name]})
        out = {k: node[k] for k in ("name", "translation", "rotation", "scale") if k in node}
        out["mesh"] = glb.add("meshes", {"name": piece, "primitives": prims})
        nodes.append(glb.add("nodes", out))
    glb.json["scenes"], glb.json["scene"] = [{"nodes": nodes}], 0
    path = os.path.join(CITY, (save_as or piece.lower()) + ".glb")
    glb.save(path)
    if not os.path.exists(path + ".import"):
        links = ",\n".join('"%s": {\n"use_external/enabled": true,\n"use_external/path": "res://assets/materials/%s.tres"\n}' % (n, n)
                           for n in sorted(index))
        with open(path + ".import", "w") as f:
            f.write(IMPORT.format(links=links))
    return os.path.getsize(path)


def main():
    folder = sys.argv[1]
    os.makedirs(CITY, exist_ok=True)
    os.makedirs(TEXTURES, exist_ok=True)
    total = sum(convert(folder, piece) for piece in PIECES)
    total += sum(convert(folder, piece, name, swap) for name, (piece, *swap) in VARIANTS.items())
    print(f"{len(PIECES) + len(VARIANTS)} pieces, {total // 1024} KB")
    for name, (size, kind) in IMAGES.items():
        if os.path.exists(os.path.join(TEXTURES, name[2:].lower() + "." + kind)):
            continue  # delete a texture to have it made again
        image = Image.open(os.path.join(folder, name + ".png"))
        image = image.convert("RGBA" if name == "T_Street_Decals" else "RGB")
        if image.width != size:
            image = image.resize((size, size), Image.LANCZOS)
        out = os.path.join(TEXTURES, name[2:].lower() + "." + kind)
        image.save(out, **({"quality": 92, "subsampling": 0} if kind == "jpg" else {"optimize": True}))


if __name__ == "__main__":
    main()

"""Small glTF reader and GLB writer. Only what build_hunter.py needs."""
import json
import os
import struct

import numpy as np

DTYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Gltf:
    def __init__(self, path):
        self.dir = os.path.dirname(path)
        with open(path, "rb") as f:
            raw = f.read()
        if raw[:4] == b"glTF":
            size = struct.unpack("<I", raw[12:16])[0]
            self.json = json.loads(raw[20 : 20 + size])
            self.buffers = [raw[20 + size + 8 :]]
        else:
            self.json = json.loads(raw)
            self.buffers = []
            for b in self.json["buffers"]:
                with open(os.path.join(self.dir, b["uri"]), "rb") as f:
                    self.buffers.append(f.read())
        self.nodes = self.json["nodes"]
        self.index = {n.get("name"): i for i, n in enumerate(self.nodes)}
        self.parent = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}

    def accessor(self, i):
        a = self.json["accessors"][i]
        view = self.json["bufferViews"][a["bufferView"]]
        dtype, width = DTYPES[a["componentType"]], WIDTHS[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        item = np.dtype(dtype).itemsize * width
        stride = view.get("byteStride", item)
        data = self.buffers[view["buffer"]]
        if stride == item:
            out = np.frombuffer(data, dtype, a["count"] * width, start).reshape(-1, width)
        else:
            out = np.stack([np.frombuffer(data, dtype, width, start + k * stride) for k in range(a["count"])])
        out = out.copy()
        if a.get("normalized"):
            out = out.astype(np.float32) / np.iinfo(dtype).max
        return out


class GlbWriter:
    """Collects accessors into one binary chunk and writes a .glb."""

    def __init__(self):
        self.json = {"asset": {"version": "2.0", "generator": "bloodmoon build_hunter.py"},
                     "accessors": [], "bufferViews": [], "images": [], "textures": [],
                     "samplers": [{"magFilter": 9729, "minFilter": 9987}], "materials": [],
                     "meshes": [], "nodes": [], "skins": [], "animations": []}
        self.blob = bytearray()

    def view(self, data, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        v = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)}
        if target:
            v["target"] = target
        self.blob += data
        self.json["bufferViews"].append(v)
        return len(self.json["bufferViews"]) - 1

    def accessor(self, array, kind, bounds=False, target=None):
        array = np.ascontiguousarray(array)
        component = {np.dtype(v): k for k, v in DTYPES.items()}[array.dtype]
        a = {"bufferView": self.view(array.tobytes(), target), "componentType": component,
             "count": len(array), "type": kind}
        if bounds:
            flat = array.reshape(len(array), -1)
            a["min"], a["max"] = flat.min(0).tolist(), flat.max(0).tolist()
        self.json["accessors"].append(a)
        return len(self.json["accessors"]) - 1

    def image(self, png_bytes, name):
        self.json["images"].append({"bufferView": self.view(png_bytes), "mimeType": "image/png", "name": name})
        self.json["textures"].append({"sampler": 0, "source": len(self.json["images"]) - 1})
        return len(self.json["textures"]) - 1

    def add(self, key, value):
        self.json[key].append(value)
        return len(self.json[key]) - 1

    def save(self, path):
        doc = {k: v for k, v in self.json.items() if v != []}
        doc["buffers"] = [{"byteLength": len(self.blob)}]
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        blob = bytes(self.blob) + b"\0" * (-len(self.blob) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)))
            f.write(struct.pack("<I4s", len(text), b"JSON") + text)
            f.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)

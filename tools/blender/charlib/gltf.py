"""Minimal binary glTF reader and writer for skinned meshes and clips."""
import json
import struct

import numpy as np

_TYPES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
_KINDS = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


class Reader:
    def __init__(self, path):
        blob = open(path, "rb").read()
        size = struct.unpack("<I", blob[12:16])[0]
        self.json = json.loads(blob[20:20 + size])
        self.bin = blob[28 + size:]

    def accessor(self, index):
        a = self.json["accessors"][index]
        view = self.json["bufferViews"][a["bufferView"]]
        kind, width = _KINDS[a["componentType"]], _TYPES[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        flat = np.frombuffer(self.bin, kind, a["count"] * width, start)
        return flat.reshape(a["count"], width) if width > 1 else flat


class Writer:
    def __init__(self):
        self.json = {"asset": {"version": "2.0", "generator": "Tidebreak build_characters.py"}, "scene": 0,
                     "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "skins": [], "materials": [],
                     "accessors": [], "bufferViews": [], "buffers": [{}]}
        self.bin = bytearray()

    def add(self, array, kind, target=None, bounds=False, normalized=False):
        array = np.ascontiguousarray(array)
        while len(self.bin) % 4:
            self.bin.append(0)
        view = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": array.nbytes}
        if target:
            view["target"] = target
        self.bin += array.tobytes()
        self.json["bufferViews"].append(view)
        code = next(k for k, v in _KINDS.items() if v == array.dtype.type)
        entry = {"bufferView": len(self.json["bufferViews"]) - 1, "componentType": code, "count": len(array), "type": kind}
        if normalized:
            entry["normalized"] = True
        if bounds:
            flat = array.reshape(len(array), -1)
            entry["min"] = [float(x) for x in flat.min(0)]
            entry["max"] = [float(x) for x in flat.max(0)]
        self.json["accessors"].append(entry)
        return len(self.json["accessors"]) - 1

    def material(self, name):
        for i, m in enumerate(self.json["materials"]):
            if m["name"] == name:
                return i
        self.json["materials"].append({"name": name, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}})
        return len(self.json["materials"]) - 1

    def node(self, **fields):
        self.json["nodes"].append(fields)
        return len(self.json["nodes"]) - 1

    def save(self, path):
        data = {k: v for k, v in self.json.items() if v not in ([], {})}
        while len(self.bin) % 4:
            self.bin.append(0)
        data["buffers"] = [{"byteLength": len(self.bin)}]
        text = json.dumps(data, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as out:
            out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(self.bin)))
            out.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
            out.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))

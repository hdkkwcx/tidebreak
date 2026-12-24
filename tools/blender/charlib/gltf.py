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

    def view(self, array, **fields):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.json["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": array.nbytes, **fields})
        self.bin += np.ascontiguousarray(array).tobytes()
        return len(self.json["bufferViews"]) - 1

    def sparse(self, moved):
        """A mostly empty list of small vectors, stored as 16-bit fractions of 1."""
        rows = np.flatnonzero(np.abs(moved).max(1) > 0)
        rows = rows if len(rows) else np.array([0])
        values = np.round(np.clip(moved[rows], -1, 1) * 32767).astype(np.int16)
        self.json["accessors"].append({
            "componentType": 5122, "normalized": True, "count": len(moved), "type": "VEC3",
            "min": [int(v) for v in np.minimum(values.min(0), 0)], "max": [int(v) for v in np.maximum(values.max(0), 0)],
            "sparse": {"count": len(rows), "indices": {"bufferView": self.view(rows.astype(np.uint16)), "componentType": 5123},
                       "values": {"bufferView": self.view(values)}}})
        return len(self.json["accessors"]) - 1

    def add(self, array, kind, target=None, bounds=False, normalized=False, stride=0):
        array = np.ascontiguousarray(array)
        fields = {"target": target} if target else {}
        if stride:
            fields["byteStride"] = stride
        view = self.view(array, **fields)
        code = next(k for k, v in _KINDS.items() if v == array.dtype.type)
        entry = {"bufferView": view, "componentType": code, "count": len(array), "type": kind}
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

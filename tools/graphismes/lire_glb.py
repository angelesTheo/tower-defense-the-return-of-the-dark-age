"""Lecture minimale des .glb (maillages fixes, hiérarchie aplatie) pour les outils graphiques."""
import json
import struct

import numpy as np

TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
TAILLES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ouvrir(chemin):
    d = open(chemin, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), d[20 + n + 8:]


def accesseur(js, b, i):
    a = js["accessors"][i]
    v = js["bufferViews"][a["bufferView"]]
    t, k = TYPES[a["componentType"]], TAILLES[a["type"]]
    debut = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    pas = v.get("byteStride", 0) or np.dtype(t).itemsize * k
    brut = np.frombuffer(b, np.uint8, count=pas * (a["count"] - 1) + np.dtype(t).itemsize * k, offset=debut)
    idx = np.arange(a["count"])[:, None] * pas + np.arange(np.dtype(t).itemsize * k)
    out = brut[idx].copy().view(t).reshape(a["count"], k)
    if a.get("normalized") and t != np.float32:
        out = out.astype(np.float32) / np.iinfo(t).max
    return out


def matrice(n):
    if "matrix" in n:
        return np.array(n["matrix"], float).reshape(4, 4).T
    m = np.eye(4)
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = r * np.array(n.get("scale", [1, 1, 1]))
    m[:3, 3] = n.get("translation", [0, 0, 0])
    return m


def triangles(chemin):
    """Tous les triangles du fichier : positions [n,3,3], normales [n,3,3], uv [n,3,2], nom du nœud [n]."""
    js, b = ouvrir(chemin)
    pos, nor, uvs, noms = [], [], [], []

    def visiter(i, parent):
        n = js["nodes"][i]
        m = parent @ matrice(n)
        if "mesh" in n:
            for p in js["meshes"][n["mesh"]]["primitives"]:
                at = p["attributes"]
                v = accesseur(js, b, at["POSITION"]) @ m[:3, :3].T + m[:3, 3]
                nn = accesseur(js, b, at["NORMAL"]) @ np.linalg.inv(m[:3, :3])
                nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-12
                uv = accesseur(js, b, at["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in at else np.zeros((len(v), 2))
                mat = js.get("materials", [{}])[p.get("material", 0)]
                tex = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture", {})
                tr = tex.get("extensions", {}).get("KHR_texture_transform", {})
                uv = uv * np.array(tr.get("scale", [1, 1])) + np.array(tr.get("offset", [0, 0]))
                idx = accesseur(js, b, p["indices"]).reshape(-1, 3).astype(int)
                if np.linalg.det(m[:3, :3]) < 0:
                    idx = idx[:, ::-1]
                pos.append(v[idx])
                nor.append(nn[idx])
                uvs.append(uv[idx])
                noms.extend([n.get("name", "")] * len(idx))
        for c in n.get("children", []):
            visiter(c, m)

    for r in js["scenes"][js.get("scene", 0)]["nodes"]:
        visiter(r, np.eye(4))
    return np.concatenate(pos), np.concatenate(nor), np.concatenate(uvs), noms

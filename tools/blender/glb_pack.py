"""
A FINISHED MODEL, AS IT IS (BitLeveling): reads a .glb (Y up, facing -Z, 1 unit a stud, its feet on the
ground, one mesh a joint) and makes of it what the game's own packers take. Nothing is modelled again:
every face stays where it is, in the colour it came in.

    parts(path)                 {joint: {"at", "parent", "v", "f", "s"}} and {slot: (r, g, b)}: a creature
    mon(id, path, kind, ...)    the same as a mk_core.Mon: mk_pack and mk_solids take it from there
    single(path)                a weapon's or a worn piece's one mesh, {slot: (v, f)} and its colours

A colour is a SLOT, by its material's name (NAMES); what gives light is `glow`. Which creatures there are,
and where they go: mk_carnival.py. The .glb files: sources/carnival/.
"""
import json
import struct

import numpy as np

import mk_core as K

# (their materials' names, as the fitting of the stand-in shapes knows them: mk_rough.LOOK)
NAMES = {"Ink": "ink", "Body": "cloth", "Accent": "accent", "Brass": "brass", "Bone": "bone", "Light": "glow"}
KIND = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def srgb(x):
    x = max(0.0, min(1.0, float(x)))
    return 255 * (12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055)


def load(path):
    """the file's own list of things, and its numbers"""
    b = open(path, "rb").read()
    magic, _, total = struct.unpack("<4sII", b[:12])
    if magic != b"glTF" or total > len(b):
        raise ValueError(path + ": not a .glb")
    o, doc, data = 12, None, b""
    while o + 8 <= total:
        n, what = struct.unpack("<I4s", b[o:o + 8])
        if what == b"JSON":
            doc = json.loads(b[o + 8:o + 8 + n])
        elif what == b"BIN\0":
            data = b[o + 8:o + 8 + n]
        o += 8 + n
    return doc, data


def numbers(doc, data, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    code, size = KIND[a["componentType"]]
    w = WIDE[a["type"]]
    at, step = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride") or size * w
    raw = np.frombuffer(data, np.uint8)
    rows = raw[at + np.arange(a["count"])[:, None] * step + np.arange(size * w)]
    return np.frombuffer(rows.tobytes(), np.dtype("<" + code)).reshape(a["count"], w)


def colours(doc):
    """[(slot, (r, g, b))] by material number: the colour as it is on the screen"""
    out = []
    for m in doc["materials"]:
        c = m.get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1])
        lit = max(m.get("emissiveFactor", [0, 0, 0])) > 0.01
        name = "glow" if lit else NAMES.get(m["name"], m["name"].lower())
        out.append((name, tuple(srgb(x) for x in c[:3])))
    return out


def welded(P, F, S):
    """corners in the same place are one corner; faces with nothing in them go"""
    q = np.round(np.asarray(P, float) * 20000).astype(np.int64)
    _, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True)
    P, F = np.asarray(P, float)[first], inv.reshape(-1)[np.asarray(F, np.int64)]
    ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
    return P, F[ok], [s for s, k in zip(S, ok) if k]


def mesh(doc, data, i, names):
    P, F, S, n = [], [], [], 0
    for q in doc["meshes"][i]["primitives"]:
        if q.get("mode", 4) != 4:
            raise ValueError("only triangles")
        v = numbers(doc, data, q["attributes"]["POSITION"]).astype(float)
        f = numbers(doc, data, q["indices"]).astype(np.int64).reshape(-1, 3) if "indices" in q else np.arange(len(v)).reshape(-1, 3)
        P.append(v)
        F.append(f + n)
        S += [names[q["material"]][0]] * len(f)
        n += len(v)
    return welded(np.concatenate(P), np.concatenate(F), S)


def parts(path):
    doc, data = load(path)
    names = colours(doc)
    up = {c: i for i, n in enumerate(doc["nodes"]) for c in n.get("children", ())}
    at, out = {}, {}

    def place(i):
        if i not in at:
            n = doc["nodes"][i]
            if any(k in n for k in ("matrix", "rotation", "scale")):
                raise ValueError("%s: %s is turned; a joint must only stand somewhere" % (path, n["name"]))
            at[i] = np.array(n.get("translation", (0, 0, 0)), float) + (place(up[i]) if i in up else 0)
        return at[i]

    # (a parent before its child)
    todo = [i for i in range(len(doc["nodes"])) if i not in up]
    while todo:
        i = todo.pop(0)
        n = doc["nodes"][i]
        v, f, s = mesh(doc, data, n["mesh"], names)
        out[n["name"]] = {"at": place(i), "parent": doc["nodes"][up[i]]["name"] if i in up else None, "v": v + place(i), "f": f, "s": s}
        todo += n.get("children", ())
    return out, dict(names)


def single(path):
    p, names = parts(path)
    if len(p) != 1:
        raise ValueError(path + ": one mesh")
    (one,) = p.values()
    return one, names


def lumps(v, f):
    """faces that share corners, together: [faces]"""
    up = np.arange(len(v))

    def find(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i

    for a, b, c in f:
        up[find(a)] = find(b)
        up[find(b)] = find(c)
    by = {}
    for k, (a, _, _) in enumerate(f):
        by.setdefault(find(a), []).append(k)
    return list(by.values())


def boxed(v):
    """the smallest of a few boxes round some points: (middle, turn, size)"""
    best = None
    c = v.mean(0)
    ways = [np.eye(3)]
    if len(v) >= 4:
        ways.append(np.linalg.svd(v - c, full_matrices=False)[2].T)
    for R in ways:
        if np.linalg.det(R) < 0:
            R = R * (1, 1, -1)
        q = v @ R
        lo, hi = q.min(0), q.max(0)
        z = np.maximum(hi - lo, 0.05)
        if best is None or np.prod(z) < 0.8 * np.prod(best[2]):
            best = (R @ ((lo + hi) / 2), R, z)
    return best


def open_faces(v, f):
    """the faces of a sheet with an edge nothing else holds: seen from behind there would be nothing"""
    count = {}
    for t in f:
        for i in range(3):
            e = tuple(sorted((t[i], t[(i + 1) % 3])))
            count[e] = count.get(e, 0) + 1
    out = []
    for L in lumps(v, f):
        edges = [tuple(sorted((f[k][i], f[k][(i + 1) % 3]))) for k in L for i in range(3)]
        if sum(count[e] == 1 for e in edges) > 0:
            out += L
    return out


class AsIs(K.Mon):
    """a model that came finished: not painted, not cut, nothing of it moved (mk_stand, mk_pack ask)"""

    asis = True

    def finish(self):
        return self


def geometry(p, slots=None):
    """a joint's mesh as a mk_core.G, its plain blocks one round each of its lumps"""
    v, f, s = p["v"], p["f"], p["s"]
    bare = open_faces(v, f)
    F, S = [list(map(int, q)) for q in f], list(s)
    # (what is only a sheet has a back too)
    F += [[q[0], q[2], q[1]] for q in (F[k] for k in bare)]
    S += [s[k] for k in bare]
    boxes = []
    for L in lumps(v, f):
        pts = v[np.unique(f[L])]
        c, R, z = boxed(pts)
        kinds = [s[k] for k in L]
        boxes.append((c, R, z, max(set(kinds), key=kinds.count), 1.0, "Block"))
    return K.G(v, F, S, [1.0] * len(F), boxes), len(bare)


def mon(id, path, kind, size, soft=False):
    """a creature. kind: its row (hip, rootY, gait: what mk_stand reads); size: the kind's size, by which the
    game makes it bigger again"""
    P, names = parts(path)
    lo = np.min([p["v"].min(0) for p in P.values()], 0)
    if abs(lo[1]) > 0.05:
        raise ValueError("%s: its feet are at %.2f" % (path, lo[1]))
    slots = {n: c for n, c in names.items()}
    if soft and "cloth" in slots:
        slots["skin"] = slots.pop("cloth")
    m = AsIs(id, kind["root"], kind["rootY"] / size, slots)
    m.size, m.kind, m.glow, m.sheets = size, kind, {"glow"}, {}
    for n, p in P.items():
        m.joint(n, p["parent"], p["at"] / size)
        g, bare = geometry(dict(p, v=p["v"] / size, s=["skin" if soft and x == "cloth" else x for x in p["s"]]))
        m.add(n, g)
        if bare:
            m.sheets[n] = bare
    return m

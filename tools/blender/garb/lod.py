"""
THE FAR SHAPES of the garments and the haircuts: what a figure wears when it's across the street.
A figure in full armour is a hundred meshes and up to 35,000 triangles. Past a few dozen studs
Hunter/GarbFar joins what each limb wears into one mesh made of these instead:
    level 1 (mid range)  the stitches, folds, studs and hair-thin lines gone, the rest simplified
    level 2 (far)        only what still shows at a few pixels: the masses and the broad trims
make.py calls add() while it packs; the results are kept by the shape's hash (out/garb_lod.pkl).
"""
import gzip
import hashlib
import json
import os
import pickle
import re
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "out")
CACHE = os.path.join(OUT, "garb_lod.pkl")
VERSION = 11
# a level: the narrowest thing kept and the smallest face area kept (studs), the share of
# triangles aimed at, the fewest left
LEVELS = [(0.05, 0.035, 0.25, 12), (0.13, 0.16, 0.09, 8)]
# what tells you who's behind the helmet: the slits, lenses and masks stay whole, however far
EYES = [(0, 0, 0.38, 8), (0, 0, 0.11, 4)]  # (a drawn face: every shape stays, in fewer corners)
FACE = [(0.0, 0.0, 0.5, 12), (0.0, 0.0, 0.35, 8)]
FACE_PIECE = re.compile(r"slit|visor|goggle|lens|shades|glasses|eyepatch|_mask|foxmask|^h_full\.dark")
# what's thin but wide, a halo's ring or a strap across the chest: whole, in fewer corners
WHOLE = [(0.0, 0.0, 0.30, 12), (0.0, 0.0, 0.12, 8)]
WHOLE_PIECE = re.compile(r"^b_aura_|^b_rig_(bandolier|knives)")
# leaves apart from each other over a wide place: each too small to keep far off, all of them seen
LEAVES = [LEVELS[0], WHOLE[1]]
LEAVES_PIECE = re.compile(r"^(h_mon|s_front)_bloom\.main$")
HAIR = [(0.0, 0.0, 0.17, 12), (0.0, 0.0, 0.06, 12), (0.0, 0.0, 0.03, 36)]  # (the third: a crowd on a weak device)


def weld(P, T):
    key = np.round(P / 1e-4).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    T = inv.reshape(-1)[T]
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    return P[first], T, first


def islands(n, T):
    root = list(range(n))

    def find(i):
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i

    for a, b, c in T.tolist():
        ra, rb, rc = find(a), find(b), find(c)
        root[rb] = ra
        root[rc] = ra
    return np.array([find(i) for i in range(n)])


def extents(Q):
    """an island's own length, width and thickness (whichever way it lies)"""
    if len(Q) < 3:
        return np.zeros(3)
    X = Q - Q.mean(0)
    _, _, V = np.linalg.svd(X, full_matrices=False)
    Y = X @ V.T
    return np.sort(Y.max(0) - Y.min(0))[::-1]


WAIST = -0.30  # (the narrowest of the feminine figure, make.py's FEM)


def collapse(P, T, target, waist=False):
    import bmesh
    import bpy

    me = bpy.data.meshes.new("lod")
    me.from_pydata(P.tolist(), [], T.tolist())
    bm = bmesh.new()
    bm.from_mesh(me)
    # (what's flat first: it costs nothing to look at)
    bmesh.ops.dissolve_limit(bm, angle_limit=np.radians(4), verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me)
    n = len(bm.faces)
    bm.free()
    ob = bpy.data.objects.new("lod", me)
    bpy.context.scene.collection.objects.link(ob)
    if n > target:
        d = ob.modifiers.new("d", "DECIMATE")
        d.ratio = target / n
        d.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    m = ev.to_mesh()
    m.calc_loop_triangles()
    V = np.array([v.co[:] for v in m.vertices], dtype=float).reshape(-1, 3)
    F = np.array([t.vertices[:] for t in m.loop_triangles], dtype=np.int64).reshape(-1, 3)
    ev.to_mesh_clear()
    if waist and len(F):
        # (corners at the waist, for the figure's bend to move)
        cut = bpy.data.meshes.new("cut")
        cut.from_pydata(V.tolist(), [], F.tolist())
        bm = bmesh.new()
        bm.from_mesh(cut)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4, plane_co=(0, WAIST, 0), plane_no=(0, 1, 0))
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.verts.index_update()
        V = np.array([v.co[:] for v in bm.verts], dtype=float).reshape(-1, 3)
        F = np.array([[v.index for v in f.verts] for f in bm.faces], dtype=np.int64).reshape(-1, 3)
        bm.free()
        bpy.data.meshes.remove(cut)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return V, F


def one(P, C, T, rule, waist=False):
    thin, small, share, least = rule
    full = len(T)
    W, F, first = weld(P, T)
    col = C[first]
    if thin > 0:
        isl = islands(len(W), F)
        keep = np.zeros(len(W), bool)
        each = [(at, extents(W[at])) for at in (isl == r for r in np.unique(isl[F[:, 0]]))] if len(F) else []
        if thin > 0.1:
            # (far: quilting and lattice, thin lines over a wide place, would take the cloth's share)
            X = W[F]
            size = np.linalg.norm(np.cross(X[:, 1] - X[:, 0], X[:, 2] - X[:, 0]), axis=1) / 2
            each = [(at, e) for at, e in each if e[2] > 0.05 or size[at[F].all(1)].sum() > 0.3 * e[0] * e[1]]
        # (many small things over a wide place, plates or leaves, are a mass together: they stay)
        s = np.sort(np.ptp(W, axis=0))[::-1]
        wide = s[0] * s[1] > 1 and sum(e[0] * e[1] for _, e in each) > 0.6
        area = sum(e[0] * e[1] for _, e in each)
        for ease in (1, 0.5, 0.25, 0.12):
            keep[:] = False
            left = 0
            for at, e in each:
                if e[1] >= thin * max(0.5, ease) and e[0] * e[1] >= small * ease:
                    keep |= at
                    left += e[0] * e[1]
            if not wide or left > area * 0.7:
                break
        F = F[keep[F].all(1)]
        if len(F) == 0:
            return None
    V, F = collapse(W, F, max(least, int(full * share)), waist)
    if len(F) == 0:
        return None
    if rule in HAIR:
        # (a small bun or a tail's end folded away: the rest stands as tall as the cut did)
        lo, hi, a, b = W.min(0), W.max(0), V[np.unique(F)].min(0), V[np.unique(F)].max(0)
        k = np.clip((hi - lo) / np.maximum(b - a, 1e-3), 1, 1.6)
        V = np.where(k > 1.04, (V - (a + b) / 2) * k + np.clip((a + b) / 2, lo + (b - a) * k / 2, np.maximum(lo + (b - a) * k / 2, hi - (b - a) * k / 2)), V)
    # each vertex's shade: the nearest of the full mesh's
    from mathutils.kdtree import KDTree

    kd = KDTree(len(W))
    for i, p in enumerate(W):
        kd.insert(p, i)
    kd.balance()
    near = [kd.find(p)[1] for p in V]
    used = np.unique(F)
    new = np.full(len(V), -1)
    new[used] = np.arange(len(used))
    return V[used], col[np.array(near)][used], new[F]


def pack_one(m, mid, size):
    """nv, nt, then x, y, z a byte each (in the full mesh's own box, a sixteenth over its edges),
    a colour in 16 bits, the triangles in one byte or two"""
    import pack_kit as pk

    V, C, F = m
    q = np.clip(np.round((((V - mid) / size) / 1.125 + 0.5) * 255), 0, 255).astype(np.uint8)
    c = ((C[:, 0].astype(int) >> 3) << 11) | ((C[:, 1].astype(int) >> 2) << 5) | (C[:, 2].astype(int) >> 3)
    # (two corners rounded into one: that triangle's gone)
    k, inv = np.unique(np.column_stack([q, c // 1]), axis=0, return_inverse=True)
    F = inv.reshape(-1)[F]
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    raw = struct.pack("<HH", len(k), len(F)) + b"".join(k[:, i].astype(np.uint8).tobytes() for i in range(3))
    raw += k[:, 3].astype("<u2").tobytes()
    raw += F.reshape(-1).astype(np.uint8 if len(k) < 256 else "<u2").tobytes()
    packed = pk.deflate(raw)
    return pk.text85(packed), len(packed), len(raw), len(k), len(F)


def hairs():
    out = {}
    for name, e in pickle.load(open(os.path.join(OUT, "hair.pickle"), "rb")).items():
        out[name + ".main"] = (e["g"] / 4095.0 - 0.5, e["paint"], e["tri"])
    path = os.path.join(OUT, "kit_mesh.json")
    data = json.load(open(path) if os.path.exists(path) else gzip.open(path + ".gz"))
    e = data["roles"].get("beard")
    if e:
        v = np.array(e["v"], dtype=float).reshape(-1, 3)
        c = np.array(e["c"], dtype=np.uint8).reshape(-1, 3) if "c" in e else np.full((len(v), 3), 235, np.uint8)
        out["beard"] = (v, c, np.array(e["t"], dtype=np.int64).reshape(-1, 3))
    return out


def add(data, box_of, more=False):
    """-> { "piece.slot" or "hair_x": [level 1, level 2] }, each (text, packed, raw, nv, nt) or None"""
    cache = CACHE.replace("garb_lod", "garb_%s_lod" % str(more).lower()) if more else CACHE
    old = pickle.load(open(cache, "rb")) if os.path.exists(cache) else {}
    keep, out = {}, {}

    def do(key, P, C, T, rules, mid, size, waist=False):
        h = hashlib.md5(repr((VERSION, rules, waist)).encode() + P.tobytes() + C.tobytes() + T.tobytes()).hexdigest()
        if h not in old:
            old[h] = [None if m is None else pack_one(m, mid, size) for m in (one(P, C, T, r, waist) for r in rules)]
        keep[h] = out[key] = old[h]

    for name, d in data.items():
        for slot, (P, N, C, T) in d["slots"].items():
            do(name + "." + slot, P, C, T, EYES if re.match(r"f[ebmk]_", name) else FACE if d["limb"] == "head" and FACE_PIECE.search(name + "." + slot) else WHOLE if WHOLE_PIECE.search(name) else LEAVES if LEAVES_PIECE.search(name + "." + slot) else LEVELS, *box_of(P), waist=d["limb"] == "torso" and d["fit"] != "stiff")
    for name, (v, c, t) in ({} if more else hairs()).items():
        do(name, v, c, t, HAIR, np.zeros(3), np.ones(3))
    pickle.dump(keep, open(cache, "wb"))
    return out

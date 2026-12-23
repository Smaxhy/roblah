"""
PIECES: a garment part that rides one R6 limb, as one mesh for each colour slot.

    @piece("tor_pauldron", "arm", group="tor")
    def _(p):
        p.add(boxy(...), "main")
        p.add(border(...), "trim", flat=0.9)

limb: "torso", "arm", "leg" (modelled as the right one: +X is outside; the game mirrors it for the
left), "head". group: pieces shaded together (they darken each other where they touch).
slots: any names; the game gives each its colour and material (Hunter/GarbSets).

finish() turns the loose polygons into what the game carries: a normal and a colour for each
corner. The colour is the paint: edges (bevels) lighter, flats a little darker, creases and
undersides darker (rays against the pieces round it), so gear reads as hand-painted low-poly with
no texture. It multiplies the part's own colour.
"""
import math

import numpy as np

PIECES = {}
ORDER = []

LIMB_BOX = {"torso": (1.0, 1.0, 0.5), "arm": (0.5, 1.0, 0.5), "leg": (0.5, 1.0, 0.5), "head": (0.6, 0.6, 0.6)}


class Piece:
    def __init__(self, name, limb, group, fit, sway, ao):
        self.name, self.limb, self.group, self.fit, self.sway, self.ao = name, limb, group, fit, sway, ao
        self.parts = []  # (mesh, slot, flat, edge)

    def add(self, mesh, slot="main", flat=0.82, edge=1.0):
        self.parts.append((_right_way_out(mesh), slot, flat, edge))
        return mesh


def piece(name, limb, group=None, fit=None, sway=None, ao=True):
    def deco(fn):
        assert name not in PIECES, name
        p = Piece(name, limb, group or name, fit, sway, ao)
        PIECES[name] = (p, fn)
        ORDER.append(name)
        return fn

    return deco


def make(name):
    p, fn = PIECES[name]
    if not p.parts:
        fn(p)
        assert p.parts, name + ": empty"
    return p


def _right_way_out(m):
    """each loose component's faces turned to face out"""
    n = len(m.v)
    if not m.f:
        return m
    par = list(range(n))

    def find(a):
        while par[a] != a:
            par[a] = par[par[a]]
            a = par[a]
        return a

    seen = {}
    for i, p in enumerate(m.v):
        k = (round(p[0], 5), round(p[1], 5), round(p[2], 5))
        if k in seen:
            par[find(i)] = find(seen[k])
        else:
            seen[k] = i
    for idx, _, _ in m.f:
        for i in idx[1:]:
            par[find(i)] = find(idx[0])
    comps = {}
    for k, (idx, _, _) in enumerate(m.f):
        comps.setdefault(find(idx[0]), []).append(k)
    faces = list(m.f)
    for fs in comps.values():
        used = {i for k in fs for i in faces[k][0]}
        c = np.mean([m.v[i] for i in used], axis=0)
        flux = 0.0
        for k in fs:
            q = [m.v[i] - c for i in faces[k][0]]
            for a in range(1, len(q) - 1):
                flux += float(np.dot(q[0], np.cross(q[a], q[a + 1])))
        if flux < 0:
            for k in fs:
                i, kind, t = faces[k]
                faces[k] = (tuple(reversed(i)), kind, t[::-1] if isinstance(t, list) else t)
    m.f = faces
    return m


def _newell(q):
    n = np.zeros(3)
    for i in range(len(q)):
        a, b = q[i], q[(i + 1) % len(q)]
        n += np.cross(a, b)
    return n / 2


_DIRS = None


def _dirs(n=20):
    global _DIRS
    if _DIRS is None:
        out = []
        for k in range(n):
            z = 1 - (k + 0.5) / n
            r = math.sqrt(1 - z * z)
            a = k * math.pi * (3 - math.sqrt(5))
            out.append((r * math.cos(a), r * math.sin(a), z))
        _DIRS = np.array(out)
    return _DIRS


def bvh_of(pieces, limb):
    from mathutils.bvhtree import BVHTree

    vs, fs = [], []
    for p in pieces:
        for m, _, _, _ in p.parts:
            k = len(vs)
            vs += [tuple(v) for v in m.v]
            fs += [tuple(i + k for i in idx) for idx, _, _ in m.f]
    hx, hy, hz = [d * 0.97 for d in LIMB_BOX[limb]]
    k = len(vs)
    if limb != "head":
        vs += [(x, y, z) for x in (-hx, hx) for y in (-hy, hy) for z in (-hz, hz)]
        fs += [tuple(k + i for i in q) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    return BVHTree.FromPolygons(vs, fs)


def finish(p, bvh=None):
    """-> { slot: (positions, normals, colours u8, triangles) }"""
    D = _dirs()
    slots = {}
    cache = {}
    ys = [v[1] for m, _, _, _ in p.parts for v in m.v]
    y0, y1 = min(ys), max(ys)
    for m, slot, flat, edge in p.parts:
        P = m.v
        # one id for each place
        ids, place = {}, []
        for v in P:
            k = (round(v[0], 4), round(v[1], 4), round(v[2], 4))
            place.append(ids.setdefault(k, len(ids)))
        N, A = [], []
        near = {}
        for k, (idx, kind, _) in enumerate(m.f):
            n = _newell([P[i] for i in idx])
            a = float(np.linalg.norm(n))
            A.append(a)
            N.append(n / a if a > 1e-12 else np.zeros(3))
            for i in idx:
                near.setdefault(place[i], []).append(k)
        out = slots.setdefault(slot, ([], [], [], [], {}))
        pos, nrm, col, tri, look = out
        for k, (idx, kind, tint) in enumerate(m.f):
            if A[k] < 1e-9:
                continue
            c = np.mean([P[i] for i in idx], axis=0)
            corner = []
            for at_, i in enumerate(idx):
                s = np.zeros(3)
                for f in near[place[i]]:
                    if float(N[f] @ N[k]) > 0.62:
                        s += N[f] * A[f]
                l = np.linalg.norm(s)
                n = s / l if l > 1e-12 else N[k]
                shade = edge if kind == "e" else flat
                if p.ao and bvh is not None:
                    q = P[i] * 0.84 + c * 0.16 + N[k] * 0.035
                    ck = (tuple(np.round(q, 2)), tuple(np.round(N[k], 1)))
                    ao = cache.get(ck)
                    if ao is None:
                        t = np.cross(N[k], (0, 1, 0) if abs(N[k][1]) < 0.9 else (1, 0, 0))
                        t /= np.linalg.norm(t)
                        b = np.cross(N[k], t)
                        hit = 0.0  # (weighed toward straight out: a trim lying on a panel barely shades it)
                        for d in D:
                            w = t * d[0] + b * d[1] + N[k] * d[2]
                            h = bvh.ray_cast(tuple(q), tuple(w), 0.55)
                            if h[0] is not None:
                                hit += (1 - h[3] / 0.55) * d[2] * 2
                        ao = hit / len(D)
                        cache[ck] = ao
                    shade *= 1 - 0.62 * min(1.0, ao * 1.3)
                # (light from above: the lower end a touch darker, what faces down darker still)
                shade *= 0.94 + 0.06 * (P[i][1] - y0) / max(1e-6, y1 - y0)
                if N[k][1] < -0.5:
                    shade *= 0.86
                # (a tint for the face, or, as a list, one for each of its corners)
                t3 = np.ones(3) if tint is None else np.array(tint[at_] if isinstance(tint, list) else tint, float) * np.ones(3)
                rgb = tuple(int(x) for x in np.clip(t3 * shade * 255, 6, 255) // 5 * 5)
                key = (place_key(P[i]), tuple(np.round(n * 60).astype(int)), rgb)
                j = look.get(key)
                if j is None:
                    j = len(pos)
                    look[key] = j
                    pos.append(P[i])
                    nrm.append(n)
                    col.append(rgb)
                corner.append(j)
            for a in range(1, len(corner) - 1):
                t = (corner[0], corner[a], corner[a + 1])
                if len(set(t)) == 3:
                    tri.append(t)
    return {s: (np.array(a), np.array(b), np.array(c, np.uint8), np.array(d, int)) for s, (a, b, c, d, _) in slots.items() if d}


def place_key(v):
    return (round(v[0], 4), round(v[1], 4), round(v[2], 4))

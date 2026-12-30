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


def clib():
    """raster.c, compiled the first time"""
    import ctypes
    import os
    import subprocess

    here = os.path.dirname(os.path.abspath(__file__))
    so, src = os.path.join(here, "..", "out", "raster.so"), os.path.join(here, "raster.c")
    if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(src):
        mine = ".new%d" % os.getpid()  # (each worker its own: they all come here at once)
        subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so + mine, src, "-lm"])
        os.replace(so + mine, so)
    return ctypes.CDLL(so)


def shut_in(tris, samples):
    """how shut in each (place, normal) is among the triangles: 0 open to 1"""
    import ctypes

    f = ctypes.POINTER(ctypes.c_float)
    a, b, c = np.ascontiguousarray(tris, np.float32), np.ascontiguousarray(samples, np.float32), np.ascontiguousarray(_dirs(), np.float32)
    out = np.zeros(len(b), np.float32)
    clib().occlusion(a.ctypes.data_as(f), len(a), b.ctypes.data_as(f), len(b), c.ctypes.data_as(f), len(c), ctypes.c_float(0.55), out.ctypes.data_as(f))
    return out


def bvh_of(pieces, limb):
    """the triangles these pieces (and the limb under them) shade each other with"""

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
    V_ = np.array(vs, np.float32)
    return np.array([[V_[f[0]], V_[f[a]], V_[f[a + 1]]] for f in fs for a in range(1, len(f) - 1)], np.float32).reshape(-1, 9)


CUTS = {"torso": (-0.62, -0.3, 0.1, 0.5)}  # (so the torso's cloth can bend in at the waist)


def _slice(m, ys):
    """a mesh's faces cut along level lines"""
    out = type(m)()
    out.v = list(m.v)
    faces = list(m.f)
    for y in ys:
        nxt, seen = [], {}
        for idx, kind, tint in faces:
            h = [out.v[i][1] - y for i in idx]
            if min(h) > -0.03 or max(h) < 0.03:
                nxt.append((idx, kind, tint))
                continue
            up, dn = [], []
            n = len(idx)
            for a in range(n):
                i, j, hi, hj = idx[a], idx[(a + 1) % n], h[a], h[(a + 1) % n]
                (up if hi >= 0 else dn).append(i)
                if (hi >= 0) != (hj >= 0) and abs(hi - hj) > 1e-9:
                    k = (min(i, j), max(i, j))
                    if k not in seen:
                        t = hi / (hi - hj)
                        out.v.append(out.v[i] + (out.v[j] - out.v[i]) * t)
                        seen[k] = len(out.v) - 1
                    up.append(seen[k])
                    dn.append(seen[k])
            for q in (up, dn):
                if len(q) >= 3:
                    nxt.append((tuple(q), kind, None if isinstance(tint, list) else tint))
        faces = nxt
    out.f = faces
    return out


CLOTH = {"main", "cloth", "white", "navy", "second", "mint"}


def finish(p, bvh=None):
    """-> { slot: (positions, normals, colours u8, triangles) }"""
    rng = np.random.RandomState(len(p.name) * 131 + sum(map(ord, p.name)))
    soft = p.limb != "head" and not p.name.startswith(("a_", "body_", "tor_"))
    slots = {}
    ys = [v[1] for m, _, _, _ in p.parts for v in m.v]
    y0, y1 = min(ys), max(ys)
    for m, slot, flat, edge in p.parts:
        if p.limb in CUTS:
            m = _slice(m, CUTS[p.limb])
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
        # (every corner's shade worked out together)
        ao_of = {}
        if p.ao and bvh is not None:
            want = []
            for k, (idx, _, _) in enumerate(m.f):
                if A[k] < 1e-9:
                    continue
                c = np.mean([P[i] for i in idx], axis=0)
                for i in idx:
                    q = P[i] * 0.84 + c * 0.16 + N[k] * 0.035
                    ao_of[(k, i)] = len(want)
                    want.append(np.concatenate([q, N[k]]))
            shade_ = shut_in(bvh, np.array(want)) if want else []
        out = slots.setdefault(slot, ([], [], [], [], {}))
        pos, nrm, col, tri, look = out
        for k, (idx, kind, tint) in enumerate(m.f):
            if A[k] < 1e-9:
                continue
            c = np.mean([P[i] for i in idx], axis=0)
            # a big plain face of cloth is painted in creased facets round a point off its middle
            facet = None
            if soft and kind == "f" and slot in CLOTH and A[k] > 0.15 and len(idx) >= 3 and not isinstance(tint, list) and (tint is None or np.mean(tint) > 0.6):
                w = rng.dirichlet(np.ones(len(idx)) * 2.2)
                apex = sum(P[i] * x for i, x in zip(idx, w))
                facet = (apex, 0.026 * math.sqrt(A[k]) * rng.choice([-1, 1]))
            corner = []
            shut = p.ao and bvh is not None
            for at_, i in enumerate(idx):
                s = np.zeros(3)
                for f in near[place[i]]:
                    if float(N[f] @ N[k]) > 0.62:
                        s += N[f] * A[f]
                l = np.linalg.norm(s)
                n = s / l if l > 1e-12 else N[k]
                shade = edge if kind == "e" else flat * 0.93
                if p.ao and bvh is not None:
                    ao = float(shade_[ao_of[(k, i)]])
                    shut = shut and ao > 0.965
                    shade *= 1 - 0.8 * min(1.0, ao * 1.35)
                # (light from above: the lower end a touch darker, what faces down darker still)
                shade *= 0.88 + 0.12 * (P[i][1] - y0) / max(1e-6, y1 - y0)
                if N[k][1] < -0.5:
                    shade *= 0.86
                # (a tint for the face, or, as a list, one for each of its corners)
                t3 = np.ones(3) if tint is None else np.array(tint[at_] if isinstance(tint, list) else tint, float) * np.ones(3)
                t3 = t3 * shade
                if facet:
                    crn = (n, t3, P[i])
                    corner.append(crn)
                    continue
                rgb = tuple(int(x) for x in np.clip(t3 * 255, 6, 255) // 5 * 5)
                key = (place_key(P[i]), tuple(np.round(n * 60).astype(int)), rgb)
                j = look.get(key)
                if j is None:
                    j = len(pos)
                    look[key] = j
                    pos.append(P[i])
                    nrm.append(n)
                    col.append(rgb)
                corner.append(j)
            if shut and not p.name.startswith("body_"):
                continue  # (nothing ever sees it: it's against another piece or the body)
            if facet:
                apex, lift = facet
                mean = np.mean([x[1] for x in corner], axis=0) * 1.04
                for a in range(len(corner)):
                    x, y = corner[a], corner[(a + 1) % len(corner)]
                    fn = np.cross(y[2] - x[2], (apex + N[k] * lift) - x[2])
                    ln = np.linalg.norm(fn)
                    if ln < 1e-9 or np.linalg.norm(np.cross(y[2] - x[2], apex - x[2])) < 1e-6:
                        continue
                    fn = fn / ln
                    # (lit from above and the front: what turns down or away is painted darker)
                    lit = 1.0 + 0.24 * float((fn - N[k]) @ np.array((0.25, 0.85, -0.45))) + 0.5 * (fn[1] - N[k][1]) * 0.4
                    tri_ = []
                    for q, nn, cc in ((x[2], x[0], x[1]), (y[2], y[0], y[1]), (apex, N[k], mean)):
                        nn = nn * 0.5 + fn * 0.5
                        nn = nn / np.linalg.norm(nn)
                        rgb = tuple(int(v) for v in np.clip(cc * lit * 255, 6, 255) // 5 * 5)
                        key = (place_key(q), tuple(np.round(nn * 60).astype(int)), rgb)
                        j = look.get(key)
                        if j is None:
                            j = len(pos)
                            look[key] = j
                            pos.append(q)
                            nrm.append(nn)
                            col.append(rgb)
                        tri_.append(j)
                    if len(set(tri_)) == 3:
                        tri.append(tuple(tri_))
                continue
            for a in range(1, len(corner) - 1):
                t = (corner[0], corner[a], corner[a + 1])
                if len(set(t)) == 3:
                    tri.append(t)
    return {s: (np.array(a), np.array(b), np.array(c, np.uint8), np.array(d, int)) for s, (a, b, c, d, _) in slots.items() if d}


def place_key(v):
    return (round(v[0], 4), round(v[1], 4), round(v[2], 4))

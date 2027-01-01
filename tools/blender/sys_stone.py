"""
BLACK STONE (BitLeveling, THE SYSTEM's bodies: mk_system.py). A body is thought of as muscles (round cones, eggs, soft
blocks melted into one another), taken as a surface, cut down to few faces in Blender (bpy), and BROKEN: its faces are
gathered into plates, every plate drawn in a little from the next, so that a crack runs between them, dark or lit from
below. What comes out is a mk_core.G, as everything else the monsters are made of.

    f = Form(k=0.5).cone(a, b, ra, rb).egg(c, r).slab(c, size).cut(c, r)
    g = stone(f, tris=220, plates=36, crack=0.10, deep=0.22, seed=3, lit=fn(middle, rng) -> bool)
"""
import functools
import hashlib
import math
import random

import numpy as np

import mk_core as K

A, unit, G = K.A, K.unit, K.G


# ── the form ─────────────────────────────────────────────────────────────────
class Form:
    def __init__(self, k=0.5):
        self.k, self.p = k, []

    def _add(self, *q):
        self.p.append(tuple(tuple(np.round(np.asarray(x, float).reshape(-1), 4).tolist()) if isinstance(x, (tuple, list, np.ndarray)) else x for x in q))
        return self

    def cone(self, a, b, ra, rb=None, k=None, flat=None, ref=(1, 0, 0)):
        """from a to b, so thick at each; flat: so much as thick the other way (across ref it is ra)"""
        return self._add("cone", a, b, ra, ra if rb is None else rb, k or self.k, flat or 1.0, ref)

    def egg(self, c, r, R=None, k=None):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        return self._add("egg", c, r, np.eye(3) if R is None else R, k or self.k)

    def slab(self, c, size, R=None, rnd=0.3, k=None):
        return self._add("slab", c, size, np.eye(3) if R is None else R, rnd, k or self.k)

    def cut(self, c, r, R=None, k=None):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        return self._add("cut", c, r, np.eye(3) if R is None else R, k or self.k * 0.6)

    def both(self):
        """everything of it on the other side too"""
        out = list(self.p)
        for q in self.p:
            q = list(q)
            M = np.diag([-1.0, 1, 1])
            if q[0] == "cone":
                q[1], q[2] = tuple(M @ A(q[1])), tuple(M @ A(q[2]))
            else:
                q[1] = tuple(M @ A(q[1]))
                q[3] = tuple((M @ A(q[3]).reshape(3, 3) @ M).reshape(-1))
            out.append(tuple(q))
        self.p = out
        return self

    def d(self, P):
        D = np.full(len(P), 1e9)
        for q in self.p:
            if q[0] == "cone":
                a, b, ra, rb, k, flat, ref = A(q[1]), A(q[2]), q[3], q[4], q[5], q[6], A(q[7])
                ab = b - a
                L2 = float(ab @ ab)
                W = P - a
                h = np.clip(W @ ab / L2, 0, 1)
                off = W - h[:, None] * ab
                if flat != 1.0:
                    ax = unit(ab)
                    side = unit(ref - ax * float(ref @ ax))
                    dp = np.cross(ax, side)
                    off = off + np.outer(off @ dp, dp) * (1 / flat - 1)
                d = np.linalg.norm(off, axis=1) - (ra + (rb - ra) * h)
            elif q[0] == "slab":
                R = A(q[3]).reshape(3, 3)
                u = np.abs((P - A(q[1])) @ R) - (A(q[2]) / 2 - q[4])
                d = np.linalg.norm(np.maximum(u, 0), axis=1) + np.minimum(u.max(1), 0) - q[4]
                k = q[5]
            else:
                R, r = A(q[3]).reshape(3, 3), A(q[2])
                u = (P - A(q[1])) @ R
                n = np.linalg.norm(u / r, axis=1)
                m = np.linalg.norm(u / (r * r), axis=1)
                d = n * (n - 1) / np.maximum(m, 1e-9)
                k = q[4]
            if q[0] == "cut":
                h = np.clip(0.5 - 0.5 * (D + d) / k, 0, 1)
                D = D + (-d - D) * h + k * h * (1 - h)
            else:
                h = np.clip(0.5 + 0.5 * (d - D) / k, 0, 1)
                D = d + (D - d) * h - k * h * (1 - h)
        return D

    def box(self):
        lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for q in self.p:
            if q[0] == "cut":
                continue
            if q[0] == "cone":
                for c, r in ((A(q[1]), q[3]), (A(q[2]), q[4])):
                    lo, hi = np.minimum(lo, c - r * max(1, q[6])), np.maximum(hi, c + r * max(1, q[6]))
            else:
                e = np.abs(A(q[3]).reshape(3, 3)) @ (A(q[2]) * (0.5 if q[0] == "slab" else 1))
                lo, hi = np.minimum(lo, A(q[1]) - e), np.maximum(hi, A(q[1]) + e)
        return lo - self.k * 0.5, hi + self.k * 0.5


def surface(form, n=46):
    """its skin, as quads (a net over the cells it goes through)"""
    lo, hi = form.box()
    h = float((hi - lo).max()) / n
    dims = np.ceil((hi - lo) / h).astype(int) + 3
    lo = lo - h
    ax = [lo[i] + h * np.arange(dims[i]) for i in range(3)]
    X = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    D = form.d(X.reshape(-1, 3)).reshape(dims)
    S = D < 0
    nc = dims - 1
    total, count = np.zeros((*nc, 3)), np.zeros(nc)
    idx = np.stack(np.meshgrid(*[np.arange(q) for q in nc], indexing="ij"), -1)
    for a in range(3):
        o1, o2 = [q for q in range(3) if q != a]
        for u in (0, 1):
            for w in (0, 1):
                s0 = [slice(None)] * 3
                s0[a] = slice(0, nc[a])
                s0[o1] = slice(u, u + nc[o1])
                s0[o2] = slice(w, w + nc[o2])
                s1 = list(s0)
                s1[a] = slice(1, nc[a] + 1)
                d0, d1 = D[tuple(s0)], D[tuple(s1)]
                on = (d0 < 0) != (d1 < 0)
                t = np.where(on, d0 / np.where(on, d0 - d1, 1), 0)
                p = np.zeros((*nc, 3))
                p[..., a], p[..., o1], p[..., o2] = t, u, w
                total += p * on[..., None]
                count += on
    live = count > 0
    num = np.full(nc, -1)
    num[live] = np.arange(live.sum())
    V = (idx[live] + total[live] / count[live][:, None]) * h + lo
    F = []
    for a in range(3):
        o1, o2 = (a + 1) % 3, (a + 2) % 3
        s0, s1 = [slice(1, -1)] * 3, [slice(1, -1)] * 3
        s0[a], s1[a] = slice(0, -1), slice(1, None)
        on = S[tuple(s0)] != S[tuple(s1)]
        at = np.argwhere(on)
        at[:, o1] += 1
        at[:, o2] += 1
        flip = S[tuple(at.T)]
        q = []
        for u, w in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            c = at.copy()
            c[:, o1] += u
            c[:, o2] += w
            q.append(num[tuple(c.T)])
        q = np.stack(q, 1)
        q = np.where(flip[:, None], q, q[:, ::-1])
        F.append(q)
    F = np.concatenate(F)
    return V, F[(F >= 0).all(1)]


def fewer(V, F, tris):
    """as few triangles, by Blender's own decimation"""
    import bpy

    me = bpy.data.meshes.new("s")
    me.from_pydata(V.tolist(), [], F.tolist())
    ob = bpy.data.objects.new("s", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = min(1.0, tris / (2.0 * len(F)))
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    q = ev.to_mesh()
    q.calc_loop_triangles()
    v = np.array([x.co[:] for x in q.vertices])
    f = np.array([x.vertices[:] for x in q.loop_triangles])
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return v, f


def rough(form, tris, n=46, half=False):
    """kept on disk: Blender is only asked when a form changed. half: one side of it, and its mirror image"""
    import mk_pack as P

    def do():
        v, f = fewer(*surface(form, n), tris)
        if half:
            v, f = mirrored(v, f)
        return v, f

    return P.kept("stone", repr((form.p, form.k, tris, n, half, 4)), do)


def mirrored(v, f):
    """the half at +x, cut along the middle and folded over: both sides alike to the last corner"""
    V, out = [tuple(p) for p in v], []
    mid = {}

    def cross_(a, b):
        k = (min(a, b), max(a, b))
        if k not in mid:
            p, q = A(V[a]), A(V[b])
            t = p[0] / (p[0] - q[0])
            V.append(tuple((p + (q - p) * t) * A((0, 1, 1))))
            mid[k] = len(V) - 1
        return mid[k]

    for i, p in enumerate(V):
        if abs(p[0]) < 0.06:
            V[i] = (0.0, p[1], p[2])
    for t in f:
        poly = []
        for a, b in zip(t, np.roll(t, -1)):
            xa, xb = V[a][0], V[b][0]
            if xa >= 0:
                poly.append(int(a))
            if xa * xb < 0:
                poly.append(cross_(a, b))
        for i in range(1, len(poly) - 1):
            q = (poly[0], poly[i], poly[i + 1])
            if len(set(q)) == 3 and max(V[j][0] for j in q) > 1e-6:
                out.append(q)
    n = len(V)
    other = {}
    for i in range(n):
        if V[i][0] == 0.0:
            other[i] = i
        else:
            other[i] = len(V)
            V.append((-V[i][0], V[i][1], V[i][2]))
    out += [(other[a], other[c], other[b]) for a, b, c in out]
    return np.array(V), np.array(out)


# ── broken into plates ───────────────────────────────────────────────────────
def gather(v, f, plates, seed, sharp=1.4, sym=False):
    """which plate each face belongs to: seeds as far apart as can be, each face to the nearest along the skin, a
    bend counting as a way"""
    c = v[f].mean(1)
    nn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    ar = np.linalg.norm(nn, axis=1)
    nn = nn / np.maximum(ar, 1e-9)[:, None]
    size = math.sqrt(ar.sum() / 2 / plates)
    by = {}
    for i, t in enumerate(f):
        for a, b in zip(t, np.roll(t, -1)):
            by.setdefault((min(a, b), max(a, b)), []).append(i)
    near = [[] for _ in f]
    rng = random.Random(seed)
    for q in by.values():
        for i in q:
            for j in q:
                if i != j:
                    w = float(np.linalg.norm(c[i] - c[j])) / size + sharp * float(1 - nn[i] @ nn[j])
                    near[i].append((j, w * rng.uniform(0.75, 1.3)))
    import heapq

    D = np.full(len(f), 1e9)
    own = np.zeros(len(f), int)

    def flood(i, k):
        D[i] = 0
        own[i] = k
        todo = [(0.0, i)]
        while todo:
            d, a = heapq.heappop(todo)
            if d > D[a]:
                continue
            for b, w in near[a]:
                if d + w < D[b]:
                    D[b] = d + w
                    own[b] = k
                    heapq.heappush(todo, (d + w, b))

    i = int(np.argmax(c[:, 1] + 0.1 * np.abs(c[:, 0])))
    for k in range(plates):
        flood(i, k)
        i = int(np.argmax(np.where(D > 1e8, 1e8, D)))
        if D[i] < 1e-6:
            break
    return own, c, nn


def stone(form, tris=200, plates=32, crack=0.10, deep=0.2, seed=1, slot="stone", floor="deep", vein="vein", lit=None, lift=0.0, flat=0.35, n=46, half=False, hide=None, tone=1.0, vary=0.12, box=1.0, boxes=None, gap=None, slots=None):
    """crack: half as wide; deep: how deep; lit(middle of an edge, rng) -> is it lit from below?; lift: how far plates
    stand out of each other; flat: how flat each is cut; hide(middle, normal): faces nobody sees, left out;
    gap(middle) -> times crack there; slots(middle, normal, rng) -> a plate's own slot"""
    v, f = rough(form, tris, n, half)
    own, c, nn = gather(v, f, plates, seed)
    rng = random.Random(seed * 7 + 1)
    V, F, S, T, B = [], [], [], [], []
    pn = {}
    for k in sorted(set(own)):
        ids = np.flatnonzero(own == k)
        if hide is not None:
            ids = np.array([i for i in ids if not hide(c[i], nn[i])], int)
            if not len(ids):
                continue
        t = f[ids]
        ar = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1)
        N = unit((nn[ids] * ar[:, None]).sum(0))
        M = (c[ids] * ar[:, None]).sum(0) / ar.sum()
        edges = {}
        for q in t:
            for a, b in zip(q, np.roll(q, -1)):
                edges[(int(a), int(b))] = 1
        rim = {a: b for a, b in edges if (b, a) not in edges}
        back = {b: a for a, b in rim.items()}
        key = (round(abs(M[0]), 2), round(M[1], 2), round(M[2], 2)) if half else k
        if key not in pn:
            pn[key] = (rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1), rng.random())
        r0, r1, r2, r3 = pn[key]
        at = {}
        mine = slots(M, N, r3) if slots else slot
        for i in sorted({int(x) for x in t.reshape(-1)}):
            p = v[i].copy()
            p = p - N * float((p - M) @ N) * flat + N * lift * r0
            w = crack * (gap(v[i]) if gap else 1)
            if i in rim and i in back:
                e0, e1 = v[i] - v[back[i]], v[rim[i]] - v[i]
                s0, s1 = np.cross(N, unit(e0)), np.cross(N, unit(e1))
                m = s0 + s1
                l = float(np.linalg.norm(m))
                m = m / l if l > 0.3 else s0
                p = p + m * w / max(0.55, float(m @ s0))
                # (never past the middle of its own plate)
                if float((M - p) @ (M - v[i])) < 0:
                    p = M + (p - M) * 0.0 + (v[i] - M) * 0.15
            at[i] = len(V)
            V.append(p)
        tn = tone * (1 + vary * r1)
        for q in t:
            F.append([at[int(a)] for a in q])
            S.append(mine)
            T.append(tn)
        low = {}
        for a, b in rim.items():
            for i in (a, b):
                if i not in low:
                    w = 1.0 * (gap(v[i]) ** 0.5 if gap else 1)
                    low[i] = len(V)
                    V.append(v[i] - vn(v, f)[i] * deep * w)
            on = lit is not None and lit((v[a] + v[b]) / 2, random.Random(hash((min(a, b), max(a, b), seed)) if not half else hash((round(abs(float(v[a][0] + v[b][0])), 2), round(float(v[a][1] + v[b][1]), 2), seed))))
            F.append([at[a], low[a], low[b], at[b]])
            S.append(vein if on else floor)
            T.append(1.0)
        B.append((M, N, t))
    g = G(V, F, S, T)
    g.boxes = boxes if boxes is not None else boxed(g, slot, box)
    return g


_VN = {}


def vn(v, f):
    k = hashlib.md5(v.tobytes()).hexdigest()
    if k not in _VN:
        N = np.zeros_like(v)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        for i in range(3):
            np.add.at(N, f[:, i], fn)
        _VN[k] = N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    return _VN[k]


def boxed(g, slot, weight=1.0, R=None):
    """one plain block round it, along its own length"""
    P = np.array(g.v)
    c = P.mean(0)
    R = np.eye(3) if R is None else R
    q = (P - c) @ R
    lo, hi = np.quantile(q, 0.03, 0), np.quantile(q, 0.97, 0)
    return [(c + R @ ((lo + hi) / 2), R, np.maximum(hi - lo, 0.05) * 0.96, slot, weight, "Block")]


def along(g, a, b, slot, weight=1.0, ref=(1, 0, 0)):
    """the same, for a limb from a to b"""
    g.boxes = boxed(g, slot, weight, K.basis(unit(A(b) - A(a)), x=unit(A(ref) - unit(A(b) - A(a)) * float(A(ref) @ unit(A(b) - A(a))))))
    return g


# ── old metal: plates that follow a form ─────────────────────────────────────
def sheet(slot, f, nu=3, nv=3, t=0.2, edge="edge", ew=0.12, eh=0.08, rise=0.5, out=None, back=True, tone=1.0, worn=0.0, seed=1, box=0.6, facet=0.05, sides=True):
    """a plate over the surface f(u, v) (u across it, v down it, both 0..1), t thick: a border so wide (ew of its width,
    eh of its length) that stands `rise` of its thickness higher. out(point): which way is out (else: away from its own
    middle's inside). worn: how far its rim is eaten away (of ew)"""
    rng = random.Random(seed)
    us = [0.0, ew] + [ew + (1 - 2 * ew) * i / nu for i in range(1, nu)] + [1 - ew, 1.0]
    vs = [0.0, eh] + [eh + (1 - 2 * eh) * i / nv for i in range(1, nv)] + [1 - eh, 1.0]
    nU, nV = len(us), len(vs)

    def n_at(u, v):
        e = 0.02
        a = A(f(min(1, u + e), v)) - A(f(max(0, u - e), v))
        b = A(f(u, min(1, v + e))) - A(f(u, max(0, v - e)))
        n = unit(np.cross(a, b))
        o = out(A(f(u, v))) if out is not None else None
        return -n if o is not None and n @ o < 0 else n

    V, F, S, T = [], [], [], []
    at, low = {}, {}
    flip = None
    for j, v in enumerate(vs):
        for i, u in enumerate(us):
            bu, bv = i in (0, 1, nU - 2, nU - 1), j in (0, 1, nV - 2, nV - 1)
            uu, vv = u, v
            if worn and (i in (0, nU - 1) or j in (0, nV - 1)):
                uu = min(1, max(0, u + (rng.uniform(0, 1) ** 3) * worn * ew * (1 if i == 0 else -1 if i == nU - 1 else 0)))
                vv = min(1, max(0, v + (rng.uniform(0, 1) ** 3) * worn * eh * (1 if j == 0 else -1 if j == nV - 1 else 0)))
            p, n = A(f(uu, vv)), n_at(u, v)
            at[i, j] = len(V)
            V.append(p + n * (t * (1 + rise) if bu or bv else t))
            if i in (0, nU - 1) or j in (0, nV - 1):
                low[i, j] = len(V)
                V.append(p)
    q0 = [V[at[0, 0]], V[at[1, 0]], V[at[1, 1]], V[at[0, 1]]]
    fn = np.cross(q0[1] - q0[0], q0[3] - q0[0])
    flip = float(fn @ n_at(0.5 * ew, 0.5 * eh)) < 0

    def put(q, s, tn):
        F.append(q[::-1] if flip else q)
        S.append(s)
        T.append(tn)

    for j in range(nV - 1):
        for i in range(nU - 1):
            b = i in (0, nU - 2) or j in (0, nV - 2)
            put([at[i, j], at[i + 1, j], at[i + 1, j + 1], at[i, j + 1]], edge if b else slot, tone * (1 + (rng.uniform(-facet, facet) if not b else 0)))
    if sides:
        for i in range(nU - 1):
            put([low[i, 0], low[i + 1, 0], at[i + 1, 0], at[i, 0]], edge, 0.8)
            put([at[i, nV - 1], at[i + 1, nV - 1], low[i + 1, nV - 1], low[i, nV - 1]], edge, 0.8)
        for j in range(nV - 1):
            put([at[0, j], at[0, j + 1], low[0, j + 1], low[0, j]], edge, 0.8)
            put([low[nU - 1, j], low[nU - 1, j + 1], at[nU - 1, j + 1], at[nU - 1, j]], edge, 0.8)
    if back:
        k = {}
        for j, v in enumerate((0.0, 0.5, 1.0)):
            for i, u in enumerate((0.0, 0.5, 1.0)):
                k[i, j] = len(V)
                V.append(A(f(u, v)))
        for j in range(2):
            for i in range(2):
                put([k[i, j + 1], k[i + 1, j + 1], k[i + 1, j], k[i, j]], "deep", 1.0)
    g = G(V, F, S, T)
    g.boxes = []
    if box:
        m = n_at(0.5, 0.5)
        y = unit(A(f(0.5, 1)) - A(f(0.5, 0)))
        y = unit(y - m * float(y @ m))
        g.boxes = boxed(g, slot, box, K.basis(y, z=m))
    return g


def etch(slot, f, path, w, t=0.2, out=None, lift=0.03, tone=1.0):
    """a line cut (or set) into such a plate: path [(u, v)], w wide (studs): flat strips, two triangles each"""
    V, F = [], []
    for a, b in zip(path, path[1:]):
        p, q = A(f(*a)), A(f(*b))
        d = unit(q - p)
        e = 0.03
        u, v = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        n = unit(np.cross(A(f(min(1, u + e), v)) - A(f(max(0, u - e), v)), A(f(u, min(1, v + e))) - A(f(u, max(0, v - e)))))
        if out is not None and n @ out((p + q) / 2) < 0:
            n = -n
        s = np.cross(n, d) * w / 2
        h = n * (t + lift)
        d = d * w * 0.4
        i = len(V)
        V += [p - d - s + h, q + d - s + h, q + d + s + h, p - d + s + h]
        f0 = [i, i + 1, i + 2, i + 3]
        F.append(f0 if np.cross(V[i + 1] - V[i], V[i + 3] - V[i]) @ n > 0 else f0[::-1])
    g = G(V, F, [slot] * len(F), [tone] * len(F))
    g.boxes = []
    return g


def wrap(a, b, ra, rb, a0, a1, ref=(0, 0, -1), deep=1.0, bow=0.0, ridge=0.0, hem=None, top=None, flare=0.0, sharp=1.0):
    """f(u, v) for a plate round a limb from a to b: so far from its middle at each end, over the degrees a0..a1 from
    `ref`; bow: it swells in the middle; ridge: it comes to an edge along its own middle; hem(u), top(u): how far its
    lower and upper edge go past the end (studs); deep: how far toward ref against sideways"""
    a, b = A(a), A(b)
    d = unit(b - a)
    L = float(np.linalg.norm(b - a))
    fr = unit(A(ref) - d * float(A(ref) @ d))
    s = np.cross(d, fr)
    if s @ A((1, 0, 0)) < 0:
        s = -s

    def f(u, v):
        an = math.radians(a0 + (a1 - a0) * u)
        y = -(top(u) if top else 0) * (1 - v) + (L + (hem(u) if hem else 0)) * v
        r = ra + (rb - ra) * v + bow * math.sin(math.pi * min(1, max(0, v))) + flare * v * v + ridge * max(0.0, 1 - abs(2 * u - 1)) ** sharp
        return a + d * y + fr * math.cos(an) * r * deep + s * math.sin(an) * r

    def out(p):
        w = p - a
        return unit(w - d * float(w @ d))

    return f, out

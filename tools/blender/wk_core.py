"""
WEAPON KIT, THE TOOLS (BitLeveling): what tools/blender/weapons_kit.py models with.

DESIGN SPACE (studs): the grip's middle is 0; +Y runs from the grip to the tip; X is the thin way
(the flat sides face +X and -X); -Z is the edge (the front), +Z the spine. The game turns that into
the hand (Hunter/WeaponKit). Everything is flat shaded facets: each face carries a TONE (a painted
light and dark, worked out from the way it faces), each GROUP of faces is one colour and one
MeshPart: "steel", "edge" (the thin worn edges), "trim", "grip", "glow"...

    d = Design("rift_fang")
    d.add("steel", relief(outline, ridges, ...))     geometry is a Geo: verts, faces, tones
"""

import math
import random

import bpy  # noqa: F401  (mathutils comes with it)
import numpy as np

LIGHT = np.array([0.62, 0.42, 0.66])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


class Geo:
    def __init__(self, v=None, f=None, t=None):
        self.v = [list(map(float, p)) for p in (v if v is not None else [])]
        self.f = [list(x) for x in (f if f is not None else [])]
        self.t = list(t) if t is not None else [None] * len(self.f)

    def __add__(self, o):
        n = len(self.v)
        return Geo(self.v + o.v, self.f + [[i + n for i in q] for q in o.f], self.t + o.t)

    def copy(self):
        return Geo(self.v, self.f, self.t)

    def move(self, x=0, y=0, z=0):
        return Geo([[p[0] + x, p[1] + y, p[2] + z] for p in self.v], self.f, self.t)

    def scale(self, x=1, y=None, z=None):
        y = x if y is None else y
        z = x if z is None else z
        f = self.f
        if x * y * z < 0:
            f = [q[::-1] for q in f]
        return Geo([[p[0] * x, p[1] * y, p[2] * z] for p in self.v], f, self.t)

    def rot(self, axis, deg, at=(0, 0, 0)):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        m = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis]
        m = np.array(m)
        at = np.array(at)
        return Geo(((np.array(self.v) - at) @ m.T + at).tolist(), self.f, self.t)

    def tone(self, k):
        """every face this tone (0..1), or its own times k with ('x', k)"""
        if isinstance(k, tuple):
            return Geo(self.v, self.f, [None if t is None else t * k[1] for t in self.t])
        return Geo(self.v, self.f, [k] * len(self.f))

    def paint(self, fn):
        """fn(centre, normal, tone) -> tone or (r, g, b) multipliers"""
        v = np.array(self.v)
        out = []
        for q, t in zip(self.f, self.t):
            p = v[q]
            n = normal(p)
            out.append(fn(p.mean(0), n, t))
        return Geo(self.v, self.f, out)

    def bounds(self):
        v = np.array(self.v)
        return v.min(0), v.max(0)


def join(gs):
    out = Geo()
    for g in gs:
        n = len(out.v)
        out.v += g.v
        out.f += [[i + n for i in q] for q in g.f]
        out.t += g.t
    return out


def normal(p):
    n = np.zeros(3)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        n += np.cross(a, b)
    l = np.linalg.norm(n)
    return n / l if l > 1e-12 else np.array([0.0, 1.0, 0.0])


# ── outlines ─────────────────────────────────────────────────────────────────
class Trace:
    """picture pixels -> design space (y, z). `grip` the pixel at the grip's middle, `k` pixels a
    stud, `y` and `z` the picture directions of +Y (the tip) and -Z (the edge)."""

    def __init__(self, grip, k, y=(-1, 0), edge=(0, 1)):
        self.g, self.k, self.y, self.e = grip, k, y, edge

    def __call__(self, *px):
        out = []
        for p in px:
            dx, dy = (p[0] - self.g[0]) / self.k, (p[1] - self.g[1]) / self.k
            out.append((dx * self.y[0] + dy * self.y[1], -(dx * self.e[0] + dy * self.e[1])))
        return out if len(out) > 1 else out[0]


def smooth(pts, n=3, closed=False):
    """a Catmull-Rom run through the points"""
    P = [np.array(p, float) for p in pts]
    if len(P) < 3:
        return [tuple(p) for p in P]
    Q = ([P[-1]] + P + [P[0], P[1]]) if closed else ([2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3)))
    if not closed:
        out.append(tuple(P[-1]))
    return out


def area2(p):
    return sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) / 2


def inside(poly, q):
    c = False
    for i in range(len(poly)):
        a, b = poly[i], poly[i - 1]
        if (a[1] > q[1]) != (b[1] > q[1]) and q[0] < (b[0] - a[0]) * (q[1] - a[1]) / (b[1] - a[1]) + a[0]:
            c = not c
    return c


def inset(poly, d):
    """the polygon moved in by d (mitred, the mitre held short at sharp points)"""
    P = [np.array(p, float) for p in poly]
    s = 1 if area2(poly) > 0 else -1
    n = len(P)
    out = []
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]
        u, w = b - a, c - b
        u /= max(1e-9, np.linalg.norm(u))
        w /= max(1e-9, np.linalg.norm(w))
        nu, nw = s * np.array([-u[1], u[0]]), s * np.array([-w[1], w[0]])
        m = nu + nw
        l = np.linalg.norm(m)
        m = m / l if l > 1e-6 else nu
        k = 1 / max(0.38, float(m @ nu))
        out.append(tuple(b + m * d * k))
    return out


def _cdt(points, edges):
    from mathutils import Vector
    from mathutils.geometry import delaunay_2d_cdt

    v, e, f, ov, oe, of = delaunay_2d_cdt([Vector((p[0], p[1])) for p in points], edges, [], 1, 1e-5)
    return [(p.x, p.y) for p in v], [list(t) for t in f], ov


def sheet(outline, inner=(), edges=(), holes=(), rim=0.0, hole_rim=None, h=None):
    """a faceted relief over an outline. inner: [(y, z, height)]; edges: pairs of indices into
    outline + holes + inner that must be ridge lines; h(y, z) gives heights instead. -> the 3D points
    (height on X) and triangles, plus where each outline and hole ring runs."""
    pts = [tuple(p) for p in outline]
    hs = [rim if not callable(rim) else rim(*p) for p in outline]
    cons = [(i, (i + 1) % len(outline)) for i in range(len(outline))]
    rings = [list(range(len(outline)))]
    for hole in holes:
        s = len(pts)
        pts += [tuple(p) for p in hole]
        hs += [rim if hole_rim is None else hole_rim] * len(hole)
        cons += [(s + i, s + (i + 1) % len(hole)) for i in range(len(hole))]
        rings.append(list(range(s, s + len(hole))))
    s = len(pts)
    for p in inner:
        pts.append((p[0], p[1]))
        hs.append(p[2])
    for a, b in edges:
        # (an edge names an inner point by its number, an outline point by a letter pair ("o", i))
        ia = a[1] if isinstance(a, tuple) else s + a
        ib = b[1] if isinstance(b, tuple) else s + b
        cons.append((ia, ib))
    v, f, ov = _cdt(pts, cons)
    height = []
    for i, src in enumerate(ov):
        height.append(hs[src[0]] if src else None)
    known = [(v[i], height[i]) for i in range(len(v)) if height[i] is not None]
    for i in range(len(v)):
        if height[i] is None:
            d = [(math.hypot(v[i][0] - p[0], v[i][1] - p[1]) + 1e-6, k) for p, k in known]
            d.sort()
            w = [1 / x[0] ** 2 for x in d[:3]]
            height[i] = sum(a * x[1] for a, x in zip(w, d[:3])) / sum(w)
    keep = []
    for t in f:
        c = (sum(v[i][0] for i in t) / 3, sum(v[i][1] for i in t) / 3)
        if inside(outline, c) and not any(inside(hh, c) for hh in holes):
            keep.append(t)
    back = {}
    for i, src in enumerate(ov):
        for k in src:
            back[k] = i
    return v, height, keep, [[back[i] for i in r if i in back] for r in rings]


def relief(outline, inner=(), edges=(), holes=(), rim=0.03, hole_rim=None, two=True, base=0.0, tone=None, cap=False):
    """the sheet on both sides (two) or standing on X = base, with its side walls"""
    v, h, f, rings = sheet(outline, inner, edges, holes, rim, hole_rim)
    V, F = [], []
    n = len(v)
    for (y, z), x in zip(v, h):
        V.append([x, y, z])
    for (y, z), x in zip(v, h):
        V.append([-x if two else base, y, z])
    for t in f:
        a, b, c = t
        # (x = height: the front faces +X: y cross z is +x)
        yz = (v[b][0] - v[a][0]) * (v[c][1] - v[a][1]) - (v[c][0] - v[a][0]) * (v[b][1] - v[a][1])
        q = [a, b, c] if yz > 0 else [a, c, b]
        F.append(q)
        if two or cap:
            F.append([q[0] + n, q[2] + n, q[1] + n])
    for k, r in enumerate(rings):
        ccw = area2([v[i] for i in r]) > 0
        if k > 0:
            ccw = not ccw
        for i in range(len(r)):
            a, b = r[i], r[(i + 1) % len(r)]
            q = [a, a + n, b + n, b]
            F.append(q if ccw else q[::-1])
    return Geo(V, F, [tone] * len(F))


def plate(outline, bevel=0.03, t=0.05, rim=0.02, holes=(), two=True, base=0.0, crown=None, hole_bevel=None, cap=False):
    """a slab with a bevelled rim: rim (half) thick at its edge, t in the middle"""
    inn = inset(outline, bevel)
    inner = [(p[0], p[1], t) for p in inn]
    n = len(inn)
    edges = [(i, (i + 1) % n) for i in range(n)]
    for hole in holes:
        s = len(inner)
        ring = inset(hole, -(hole_bevel or bevel))
        inner += [(p[0], p[1], t) for p in ring]
        edges += [(s + i, s + (i + 1) % len(ring)) for i in range(len(ring))]
    if crown:
        s = len(inner)
        inner += [tuple(p) for p in crown[0]]
        edges += [(a + s if not isinstance(a, tuple) else a[1], b + s if not isinstance(b, tuple) else b[1]) for a, b in crown[1]]
    return relief(outline, inner, edges, holes, rim=rim, two=two, base=base, cap=cap)


def on_face(g, x, two=True):
    """a one-sided relief (its base at 0) set on the flat at X = x, and its mirror on the other side"""
    a = g.move(x=x)
    return a + a.scale(-1, 1, 1) if two else a


def ribs(lines, w=0.012, lift=0.008, two=True):
    """thin raised lines (an edge catching the light, a crack): lines of [(x, y, z), ...]"""
    out = Geo()
    for ln in lines:
        P = [np.array(p, float) for p in ln]
        for a, b in zip(P[:-1], P[1:]):
            d = b - a
            l = np.linalg.norm(d)
            if l < 1e-6:
                continue
            side = np.array([0.0, -d[2], d[1]])
            m = np.linalg.norm(side)
            side = side / m * w / 2 if m > 1e-9 else np.array([0, 0, w / 2])
            up = np.array([lift, 0, 0])
            dn = np.array([-lift * 0.7, 0, 0])
            v = [a - side + dn, b - side + dn, b + up, a + up, a + side + dn, b + side + dn]
            g = Geo(v, [[0, 1, 2, 3], [3, 2, 5, 4]])
            if normal(np.array([v[i] for i in g.f[0]]))[0] < 0:
                g.f = [q[::-1] for q in g.f]
            out = out + g
    return out + out.scale(-1, 1, 1) if two else out


def worn(g, w=0.016, lift=0.004, angle=28, least=0.09, most=400, tone=1.0, jitter=0.0, seed=3):
    """the thin bright line of wear along every sharp outer edge of a shape: ridges laid on it"""
    v = np.array(g.v)
    key, first = {}, {}
    ids = []
    for p in v:
        k = tuple(np.round(p, 4))
        ids.append(first.setdefault(k, len(first)))
    pos = {}
    for i, p in enumerate(v):
        pos.setdefault(ids[i], p)
    ns = [normal(v[q]) for q in g.f]
    cs = [v[q].mean(0) for q in g.f]
    for fi, q in enumerate(g.f):
        for i in range(len(q)):
            a, b = ids[q[i]], ids[q[(i + 1) % len(q)]]
            if a != b:
                key.setdefault((min(a, b), max(a, b)), []).append(fi)
    todo = []
    for (a, b), fs in key.items():
        if len(fs) != 2:
            continue
        n0, n1 = ns[fs[0]], ns[fs[1]]
        dot = float(np.clip(n0 @ n1, -1, 1))
        L = float(np.linalg.norm(pos[a] - pos[b]))
        if math.degrees(math.acos(dot)) < angle or L < least:
            continue
        m = (pos[a] + pos[b]) / 2
        if float((cs[fs[0]] - m) @ n1) > 1e-5:  # (an inner corner: no wear in it)
            continue
        todo.append((L, a, b, n0 + n1))
    todo.sort(key=lambda t: -t[0])
    out = Geo()
    for L, a, b, n in todo[:most]:
        l = np.linalg.norm(n)
        if l < 1e-6:
            continue
        n = n / l
        A, B = pos[a], pos[b]
        side = np.cross(B - A, n)
        side = side / max(1e-9, np.linalg.norm(side)) * w / 2
        dn = -n * w * 0.32
        pts = [A - side + dn, B - side + dn, B + n * lift, A + n * lift, A + side + dn, B + side + dn]
        q = Geo(pts, [[0, 1, 2, 3], [3, 2, 5, 4]], [tone, tone])
        if normal(np.array(pts)[[0, 1, 2, 3]]) @ n < 0:
            q.f = [x[::-1] for x in q.f]
        out = out + q
    return out


# ── solids ───────────────────────────────────────────────────────────────────
def loft(rings, cap0=True, cap1=True, tones=None):
    """rings of the same count of points, joined; tones: one for each strip round"""
    n = len(rings[0])
    V = [p for r in rings for p in r]
    F, T = [], []
    for k in range(len(rings) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n
            F.append([a, b, b + n, a + n])
            T.append(tones[i] if tones else None)
    if cap0:
        F.append(list(range(n))[::-1])
        T.append(None)
    if cap1:
        s = (len(rings) - 1) * n
        F.append([s + i for i in range(n)])
        T.append(None)
    g = Geo(V, F, T)
    return outward(g)


def outward(g):
    """faces turned out (a closed shape: its volume is positive)"""
    v = np.array(g.v)
    c = v.mean(0)
    vol = 0.0
    for q in g.f:
        p = v[q] - c
        for i in range(1, len(q) - 1):
            vol += float(np.dot(p[0], np.cross(p[i], p[i + 1])))
    return g if vol >= 0 else Geo(g.v, [q[::-1] for q in g.f], g.t)


def ring_pts(rx, rz, y, n=8, turn=0.0, sq=0.0):
    out = []
    for i in range(n):
        a = 2 * math.pi * (i + turn) / n
        c, s = math.cos(a), math.sin(a)
        if sq:
            m = max(abs(c), abs(s))
            k = 1 + sq * (1 / m - 1)
            c, s = c * k, s * k
        out.append([rx * c, y, rz * s])
    return out


def lathe(profile, n=8, turn=0.5, sz=1.0, sq=0.0):
    """profile: [(y, r)] turned round Y with n flat sides; sz squashes Z"""
    return loft([ring_pts(max(r, 1e-4), max(r, 1e-4) * sz, y, n, turn, sq) for y, r in profile])


def box(sx, sy, sz, ch=0.0, top=None):
    """a block with its edges cut (ch); top: the +Y end scaled (a taper)"""
    k = top or (1, 1)
    if ch <= 0:
        r = lambda y, a, b: [[-sx / 2 * a, y, -sz / 2 * b], [-sx / 2 * a, y, sz / 2 * b], [sx / 2 * a, y, sz / 2 * b], [sx / 2 * a, y, -sz / 2 * b]]
        return loft([r(-sy / 2, 1, 1), r(sy / 2, *k)])

    def r(y, hx, hz, c):
        return [[-hx + c, y, -hz], [-hx, y, -hz + c], [-hx, y, hz - c], [-hx + c, y, hz], [hx - c, y, hz], [hx, y, hz - c], [hx, y, -hz + c], [hx - c, y, -hz]]

    hx, hz, c = sx / 2, sz / 2, min(ch, sx * 0.35, sz * 0.35, sy * 0.35)
    e = 1e-3
    return loft([r(-sy / 2, hx - c, hz - c, e), r(-sy / 2 + c, hx, hz, c), r(sy / 2 - c, hx * k[0], hz * k[1], c), r(sy / 2, (hx - c) * k[0], (hz - c) * k[1], e)])


def gem(w, h, d=None, n=4, low=0.5, waist=0.0, turn=0.0):
    """a cut crystal: a point at each end; low: where its waist is, 0..1 from the bottom"""
    d = w if d is None else d
    e = 1e-3
    y = -h / 2 + h * low
    rs = [ring_pts(e, e, -h / 2, n, turn)]
    if waist:
        rs += [ring_pts(w / 2, d / 2, y - waist / 2, n, turn), ring_pts(w / 2, d / 2, y + waist / 2, n, turn)]
    else:
        rs += [ring_pts(w / 2, d / 2, y, n, turn)]
    return loft(rs + [ring_pts(e, e, h / 2, n, turn)])


def star(points, r0, r1, t, turn=0.0, up=None):
    """a star (points long, each r1 out, r0 between), its middle t (half) thick, coming to an edge
    round the rim. In the Y-Z plane, a point up +Y; up: the +Y and -Y points this long"""
    pts = []
    for i in range(points * 2):
        a = math.pi * i / points + math.radians(turn)
        r = r1 if i % 2 == 0 else r0
        if up and i % 2 == 0 and abs(math.sin(a)) < 0.1:
            r = up
        pts.append((r * math.cos(a), r * math.sin(a)))
    v = [[t, 0, 0], [-t, 0, 0]] + [[0, p[0], p[1]] for p in pts]
    n = len(pts)
    f = []
    for i in range(n):
        a, b = 2 + i, 2 + (i + 1) % n
        f += [[0, a, b], [1, b, a]]
    return outward(Geo(v, f))


def horn(path, widths, thick, flat=0.0, n=4):
    """a curved spike along `path` (3D), widths and thicknesses at each point: a diamond across.
    The width lies in the plane of the path, the thickness out of it"""
    P = [np.array(p, float) for p in path]
    m = len(P)
    # the plane's normal
    nrm = np.zeros(3)
    for i in range(1, m - 1):
        nrm += np.cross(P[i] - P[i - 1], P[i + 1] - P[i])
    if np.linalg.norm(nrm) < 1e-6:
        nrm = np.array([1.0, 0, 0])
    nrm /= np.linalg.norm(nrm)
    th = thick if isinstance(thick, (list, tuple)) else [thick * w / max(widths) for w in widths]
    rings = []
    for i in range(m):
        d = P[min(i + 1, m - 1)] - P[max(i - 1, 0)]
        d /= max(1e-9, np.linalg.norm(d))
        s = np.cross(nrm, d)
        w, t = max(widths[i], 2e-3) / 2, max(th[i], 2e-3) / 2
        if flat:
            rings.append([P[i] + s * w, P[i] + nrm * t + s * w * flat, P[i] + nrm * t - s * w * flat, P[i] - s * w, P[i] - nrm * t - s * w * flat, P[i] - nrm * t + s * w * flat])
        else:
            rings.append([P[i] + s * w, P[i] + nrm * t, P[i] - s * w, P[i] - nrm * t])
    return loft([[list(p) for p in r] for r in rings])


def tube(path, r, n=6, closed=False, sq=(1, 1), up=None):
    """a rod along a path; r a number or one for each point"""
    P = [np.array(p, float) for p in path]
    m = len(P)
    rr = r if isinstance(r, (list, tuple)) else [r] * m
    rings = []
    last = np.array(up if up is not None else [1.0, 0.0, 0.0], float)
    for i in range(m):
        d = (P[(i + 1) % m] - P[i - 1]) if closed else (P[min(i + 1, m - 1)] - P[max(i - 1, 0)])
        d /= max(1e-9, np.linalg.norm(d))
        a = last - d * float(last @ d)
        if np.linalg.norm(a) < 1e-4:
            a = np.array([0.0, 0.0, 1.0]) - d * d[2]
        a /= np.linalg.norm(a)
        last = a
        b = np.cross(d, a)
        rings.append([list(P[i] + (a * math.cos(2 * math.pi * (k + 0.5) / n) * sq[0] + b * math.sin(2 * math.pi * (k + 0.5) / n) * sq[1]) * rr[i]) for k in range(n)])
    if closed:
        V = [p for q in rings for p in q]
        F = []
        for i in range(m):
            for k in range(n):
                j = (i + 1) % m
                F.append([i * n + k, i * n + (k + 1) % n, j * n + (k + 1) % n, j * n + k])
        return outward(Geo(V, F))
    return loft(rings)


def grip(length, r, turns=5, n=10, y0=None, sz=1.0, depth=0.12, taper=1.0, lean=0.5, cross=True):
    """a wrapped handle: bands lapped over each other, leaning, with a second wrap crossing them"""
    y0 = -length / 2 if y0 is None else y0
    band = length / turns
    rings = []
    for k in range(turns):
        for t, m in ((0.0, 1.0), (0.82, 1.0 + depth * 0.45), (0.98, 1.0 - depth * 0.55)):
            y = y0 + band * (k + t)
            u = (y - y0) / length
            f = r * m * (1 + (taper - 1) * u)
            pts = ring_pts(f, f * sz, y, n, 0.5)
            edge = min(u, 1 - u) / 0.12
            sl = lean * band * min(1, max(0, edge)) * (1 if k % 2 == 0 or not cross else -1)
            for p in pts:
                p[1] += sl * p[2] / (r * sz)
            rings.append(pts)
    f = r * (1 + (taper - 1))
    rings.append(ring_pts(f, f * sz, y0 + length, n, 0.5))
    g = loft(rings)
    # (the lapped edge is darker)
    m = len(rings[0])
    tones = []
    for i, q in enumerate(g.f):
        k = i // m
        tones.append(1.5 if k % 3 == 1 and k < len(rings) - 2 else 0.86 + 0.14 * ((k // 3 + i * 7) % 3) / 2)
    g.t = tones
    return g


def hoop(r, w, t, n=32, a0=0, a1=360, axis="y", taper=False):
    """a flat band ring: w wide along its axis, t thick (out from its middle)"""
    full = abs(a1 - a0) >= 359.9
    m = n if full else n + 1
    rings = []
    for i in range(m):
        a = math.radians(a0 + (a1 - a0) * i / n)
        k = 1.0
        if taper and not full:
            u = i / n
            k = max(0.06, min(1.0, min(u, 1 - u) * 5))
        ro, ri = r + t / 2 * k, r - t / 2 * k
        hw = w / 2 * k
        c, s = math.cos(a), math.sin(a)
        rings.append([[ro * c, hw * 0.55, ro * s], [ro * c, -hw * 0.55, ro * s], [(r) * c, -hw, (r) * s], [ri * c, -hw * 0.55, ri * s], [ri * c, hw * 0.55, ri * s], [r * c, hw, r * s]])
    if full:
        V = [p for q in rings for p in q]
        F = []
        for i in range(m):
            j = (i + 1) % m
            for k in range(6):
                F.append([i * 6 + k, i * 6 + (k + 1) % 6, j * 6 + (k + 1) % 6, j * 6 + k])
        g = outward(Geo(V, F))
    else:
        g = loft(rings)
    if axis == "x":
        g = g.rot("z", 90)
    elif axis == "z":
        g = g.rot("x", 90)
    return g


def chain(path, link=0.16, r=0.022, n=4, seg=8):
    """links along a path, each turned a quarter from the last"""
    P = [np.array(p, float) for p in path]
    L = [0.0]
    for a, b in zip(P[:-1], P[1:]):
        L.append(L[-1] + float(np.linalg.norm(b - a)))
    step = link * 0.66
    count = max(1, int(L[-1] / step))
    out = []

    def at(s):
        s = min(max(s, 0), L[-1] - 1e-6)
        for i in range(len(P) - 1):
            if L[i + 1] >= s:
                return P[i] + (P[i + 1] - P[i]) * (s - L[i]) / max(1e-9, L[i + 1] - L[i])
        return P[-1]

    ref = np.array([1.0, 0.0, 0.0])
    for k in range(count):
        s = (k + 0.5) * L[-1] / count
        c = at(s)
        d = at(s + 0.02) - at(s - 0.02)
        d /= max(1e-9, np.linalg.norm(d))
        a = ref - d * float(ref @ d)
        if np.linalg.norm(a) < 0.2:
            a = np.array([0, 0, 1.0]) - d * d[2]
        a /= np.linalg.norm(a)
        b = np.cross(d, a)
        side = a if k % 2 == 0 else b
        oth = b if k % 2 == 0 else a
        pts = []
        for i in range(seg):
            t = 2 * math.pi * (i + 0.5) / seg
            pts.append(c + d * math.cos(t) * link * 0.5 + side * math.sin(t) * link * 0.3)
        out.append(tube(pts, r, n, closed=True, up=oth))
    return join(out)


def ico(r, level=1):
    p = (1 + 5 ** 0.5) / 2
    v = [[-1, p, 0], [1, p, 0], [-1, -p, 0], [1, -p, 0], [0, -1, p], [0, 1, p], [0, -1, -p], [0, 1, -p], [p, 0, -1], [p, 0, 1], [-p, 0, -1], [-p, 0, 1]]
    f = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
    v = [np.array(x, float) / np.linalg.norm(x) for x in v]
    for _ in range(level):
        mid = {}
        nf = []

        def m(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                q = v[a] + v[b]
                v.append(q / np.linalg.norm(q))
                mid[k] = len(v) - 1
            return mid[k]

        for a, b, c in f:
            x, y, z = m(a, b), m(b, c), m(c, a)
            nf += [[a, x, z], [b, y, x], [c, z, y], [x, y, z]]
        f = nf
    return outward(Geo([list(q * r) for q in v], f))


def leaf(length, width, cup=0.3, thick=0.03, n=6, tip=1.6, curl=0.0):
    """a petal: base at 0, growing up +Y, bowed out toward +X, its middle rib raised.
    -> (the leaf, its two lips as lines for `lips`)"""
    front, left, right = [], [], []
    for i in range(n + 1):
        u = i / n
        w = width / 2 * max(0.0, math.sin(math.pi * min(1, u ** 0.8 * 0.93 + 0.07)) ** 0.8) * (1 if u < 1 else 0)
        y = length * u
        x = cup * math.sin(math.pi * u * 0.62) - curl * u ** 3
        front.append([x + thick, y, 0])
        left.append([x - w * 0.35, y, -w])
        right.append([x - w * 0.35, y, w])
    return front, left, right


# ── designs ──────────────────────────────────────────────────────────────────
class Design:
    """groups[(limb, group, pivot)] = Geo; colours[group] = (r, g, b) or a slot ("blade"...);
    materials[group]; points[name] = (limb, (x, y, z)); pivots[name] = { limb, at, move }"""

    def __init__(self, id, hold="blade", both=False):
        self.id, self.hold, self.both = id, hold, both
        self.groups = {}
        self.colours, self.mats, self.refl = {}, {}, {}
        self.points, self.pivots = {}, {}
        self.boxes = []
        self.info = {}
        self.slices = {}
        self.soft = set()  # groups painted with a gentle light (petals, pages, cloth)
        self.seed = random.Random(id)

    def col(self, group, rgb, mat="SmoothPlastic", refl=0.0, slices=None):
        self.colours[group], self.mats[group], self.refl[group] = rgb, mat, refl
        if slices is not None:
            self.slices[group] = slices
        return self

    def add(self, group, g, limb="R", pivot=None, tone=None, wear=None):
        """wear: { w = width, to = the group its worn edges go in (its own if None), ... } or a width"""
        if tone is not None:
            g = g.tone(tone)
        if wear:
            o = {"w": wear} if not isinstance(wear, dict) else dict(wear)
            if self.info.get("worn"):  # (a family's: the longest edges say it, the small ones only weigh)
                o["most"] = min(o.get("most", 400), self.info["worn"])
                o["least"] = max(o.get("least", 0.09), 0.1)
            to = o.pop("to", None)
            e = worn(g, **o)
            if to is None:
                g = g.paint(lambda c, n, t: 0.84 * (1.0 if t is None else t) if not isinstance(t, tuple) else t) + e
            elif e.f:
                self.add(to, e, limb, pivot)
        key = (limb, group, pivot)
        self.groups[key] = self.groups[key] + g if key in self.groups else g.copy()
        return self

    def point(self, name, p, limb="R"):
        self.points[name] = (limb, tuple(float(x) for x in p))
        return self

    def pivot(self, name, at, limb="R", spin=None, bob=0.0, sway=None, period=4.0, rest=None, level=None):
        """floats: turns round its axis (spin: (x, y, z) degrees a second), rises and falls (bob)"""
        self.pivots[name] = {"limb": limb, "at": at, "spin": spin, "bob": bob, "sway": sway, "period": period, "rest": rest, "level": level}
        return self

    def finish(self):
        """every face its painted tone: baked light by the way it faces, and a little grain"""
        rng = random.Random(self.id)
        for key, g in self.groups.items():
            v = np.array(g.v)
            out = []
            for q, t in zip(g.f, g.t):
                if isinstance(t, (tuple, list, np.ndarray)):
                    out.append(tuple(t))
                    continue
                n = normal(v[q])
                n = np.array([abs(n[0]), n[1], n[2]])
                lit = 0.6 + 0.4 * float(n @ LIGHT)
                if key[1] in self.soft:
                    lit = 0.80 + 0.20 * float(n @ LIGHT)
                grain = 1 + rng.uniform(-0.05, 0.05)
                if self.mats.get(key[1]) == "Neon":
                    lit = 0.62 + 0.38 * max(0.0, float(n @ LIGHT))
                    grain = 1 + rng.uniform(-0.12, 0.08)
                out.append(min(1.0, max(0.0, (1.0 if t is None else t) * lit * grain)))
            g.t = out
        return self

    def tris(self):
        return sum(len(q) - 2 for g in self.groups.values() for q in g.f)

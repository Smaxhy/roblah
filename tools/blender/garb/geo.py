"""
THE TAILOR'S GEOMETRY (BitLeveling): the shapes every modelled garment is made from.

Everything is in one limb's own space, in studs, Roblox's axes: X right, Y up, -Z the front. The
limb's box is centred on 0 (torso 2 x 2 x 1, an arm or a leg 1 x 2 x 1, the head 1.25). A right
limb's outside is +X; left limbs are mirrored in the game, so a piece is only modelled once.

A Mesh is loose polygons with a flag for each face: "e" an edge (a bevel: painted lighter, the
way hand-painted low-poly gear is) or "f" flat, and a tint. The solid shapes:
    loft(rows)                a box-ish tube through rounded-rectangle rows (torso, sleeve, boot)
    sheet(poly, S, t)         a flat outline laid on any surface S(u, v) and given a thickness and
                              a bevel: panels, plates, emblems, scrolls, coat tails
    border(poly, S, w, t)     the outline's edge as a raised trim
    line(pts, S, w, t)        a raised line on a surface: seams, piping, glowing cracks
    tube(path, r)             cords, knots, chains
    lock(path, w, h)          a lock of hair, a flame, a spike
    gem, stud, box, ring, extrude
Surfaces: Limb(rows).at(anchor): u runs round the limb from the middle of a side ("f" front, "r"
outside, "b" back, "l" inside), v is the height, both in studs; Plane; Bend; any function.
"""
import math

import numpy as np

V = lambda *a: np.array(a, float)


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


def lerp(a, b, t):
    return a + (b - a) * t


def keys(ks, x):
    """Piecewise-linear through sorted (x, value...) keys."""
    ks = sorted(ks, key=lambda k: k[0])
    if x <= ks[0][0]:
        return np.array(ks[0][1:], float)
    for a, b in zip(ks, ks[1:]):
        if x <= b[0]:
            t = (x - a[0]) / max(1e-9, b[0] - a[0])
            return np.array(a[1:], float) * (1 - t) + np.array(b[1:], float) * t
    return np.array(ks[-1][1:], float)


class Mesh:
    def __init__(self):
        self.v = []
        self.f = []  # (indices, kind, tint)

    def vert(self, p):
        self.v.append(np.asarray(p, float))
        return len(self.v) - 1

    def face(self, idx, kind="f", tint=None):
        out = []
        for i in idx:
            if not out or out[-1] != i:
                out.append(i)
        if len(out) > 2 and out[0] == out[-1]:
            out.pop()
        if len(out) >= 3:
            self.f.append((tuple(out), kind, tint))

    def add(self, m):
        k = len(self.v)
        self.v.extend(m.v)
        self.f.extend((tuple(i + k for i in idx), kind, tint) for idx, kind, tint in m.f)
        return self

    def copy(self):
        m = Mesh()
        m.v = [p.copy() for p in self.v]
        m.f = list(self.f)
        return m

    def map(self, fn):
        self.v = [np.asarray(fn(p), float) for p in self.v]
        return self

    def move(self, x=0, y=0, z=0):
        d = V(x, y, z)
        return self.map(lambda p: p + d)

    def scale(self, x=1, y=1, z=1, about=(0, 0, 0)):
        s, o = V(x, y, z), V(*about)
        self.map(lambda p: (p - o) * s + o)
        if x * y * z < 0:
            self.flip()
        return self

    def rot(self, axis, deg, about=(0, 0, 0)):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        R = {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]
        o = V(*about)
        return self.map(lambda p: R @ (p - o) + o)

    def flip(self):
        self.f = [(tuple(reversed(i)), k, t) for i, k, t in self.f]
        return self

    def mirror(self):
        return self.scale(x=-1)

    def both(self):
        """with its mirror image across X = 0"""
        return self.add(self.copy().mirror())

    def tint(self, t):
        self.f = [(i, k, t) for i, k, _ in self.f]
        return self

    def dim(self, k):
        """darken (or lighten) every face's paint by a factor"""
        out = []
        for i, kind, t in self.f:
            base = np.array([1.0, 1, 1]) if t is None else np.array(t, float) * np.ones(3)
            out.append((i, kind, tuple(base * k)))
        self.f = out
        return self

    def grad(self, fn):
        """paint by height or place: tint *= fn(face centre)"""
        out = []
        for i, kind, t in self.f:
            base = np.ones(3) if t is None else np.array(t, float) * np.ones(3)
            c = np.mean([self.v[j] for j in i], axis=0)
            out.append((i, kind, tuple(base * fn(c))))
        self.f = out
        return self


# ── rounded-rectangle rows ────────────────────────────────────────────────────
def rect_ring(hw, hd, r, seg=2, cx=0.0, cz=0.0):
    """A rounded rectangle's points, from the front's right corner round (counter-clockwise seen
    from above looking down the -Y... consistently ordered), 4 * (seg + 1) of them."""
    r = min(r, hw * 0.98, hd * 0.98)
    pts = []
    # corners in order: front-right (+x, -z), back-right (+x, +z), back-left, front-left
    for (sx, sz, a0) in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg) if seg else math.radians(a0 + 45)
            rr = r if seg else r * 1.0
            pts.append((cx + sx * (hw - r) + rr * math.cos(a), cz + sz * (hd - r) + rr * math.sin(a)))
    return pts


class Row:
    """one level of a limb-like tube: height, half width, half depth, corner radius, offsets"""

    def __init__(self, y, hw, hd, r=0.12, cx=0.0, cz=0.0, tilt=0.0, kind="f", tint=None):
        self.y, self.hw, self.hd, self.r, self.cx, self.cz, self.tilt, self.kind, self.tint = y, hw, hd, r, cx, cz, tilt, kind, tint


def loft(rows, seg=2, top=True, bottom=True, hem=None, cuff=None, warp=None):
    """Rows from the top down. top/bottom: closed ends. hem: (thickness, up) the open lower end
    turns in and goes back up inside; cuff: the same at the upper end. tilt: how far a row's front
    drops below its back. warp: a function of each point."""
    rows = list(rows)
    if hem:
        t, up = hem
        a = rows[-1]
        rows += [Row(a.y, a.hw - t, a.hd - t, max(0.01, a.r - t * 0.6), a.cx, a.cz, a.tilt, "e"), Row(a.y + up, a.hw - t, a.hd - t, max(0.01, a.r - t * 0.6), a.cx, a.cz, a.tilt, "i")]
        bottom = False
    if cuff:
        t, dn = cuff
        a = rows[0]
        rows = [Row(a.y - dn, a.hw - t, a.hd - t, max(0.01, a.r - t * 0.6), a.cx, a.cz, a.tilt, "f"), Row(a.y, a.hw - t, a.hd - t, max(0.01, a.r - t * 0.6), a.cx, a.cz, a.tilt, "i")] + rows
        rows[2] = Row(a.y, a.hw, a.hd, a.r, a.cx, a.cz, a.tilt, "e", a.tint)
        top = False
    m = Mesh()
    rings = []
    for w in rows:
        ring = []
        for x, z in rect_ring(w.hw, w.hd, w.r, seg, w.cx, w.cz):
            y = w.y + w.tilt * (z / max(1e-6, w.hd)) * 0.5
            p = V(x, y, z)
            ring.append(m.vert(warp(p) if warp else p))
        rings.append(ring)
    n = len(rings[0])
    for k in range(1, len(rings)):
        a, b = rings[k - 1], rings[k]
        kind = rows[k].kind
        for i in range(n):
            j = (i + 1) % n
            tint = rows[k].tint
            if kind == "i":
                tint = (0.45, 0.45, 0.5)
            m.face((a[i], a[j], b[j], b[i]), "f" if kind == "i" else kind, tint)
    if top:
        m.face(tuple(reversed(rings[0])), "f", rows[0].tint)
    if bottom:
        m.face(tuple(rings[-1]), "f", rows[-1].tint)
    return m


def boxy(y1, y0, hw, hd, r=0.1, b=0.05, rows=None, **kw):
    """A closed, bevelled box-ish tube from y1 down to y0. rows: (fraction down, dw, dd) between."""
    out = [Row(y1, hw - b, hd - b, max(0.02, r - b * 0.5)), Row(y1 - b, hw, hd, r, kind="e")]
    for t, dw, dd in rows or []:
        out.append(Row(lerp(y1 - b, y0 + b, t), hw + dw, hd + dd, r))
    out += [Row(y0 + b, hw, hd, r), Row(y0, hw - b, hd - b, max(0.02, r - b * 0.5), kind="e")]
    return loft(out, **kw)


# ── surfaces ──────────────────────────────────────────────────────────────────
class Limb:
    """The skin of a rounded-box limb, or of a garment over it: rows of (y, hw, hd[, r[, cz[, cx]]]).
    at(anchor) gives S(u, v): u studs round from the middle of that side, v the height."""

    def __init__(self, rows, r=0.12):
        self.rows = [(a[0], a[1], a[2], a[3] if len(a) > 3 else r, a[4] if len(a) > 4 else 0.0, a[5] if len(a) > 5 else 0.0) for a in rows]
        self.off = 0.0

    def dims(self, y):
        return keys(self.rows, y)

    def point(self, s, y, off=0.0):
        """s: studs round the limb from the front's middle toward +X"""
        hw, hd, r, cz, cx = self.dims(y)
        if cx:
            p = self._point(s, y, off, hw, hd, r, cz)
            p[0] += cx
            return p
        return self._point(s, y, off, hw, hd, r, cz)

    def _point(self, s, y, off, hw, hd, r, cz):
        r = min(r, hw * 0.98, hd * 0.98)
        a, d, q = hw - r, hd - r, r * math.pi / 2
        total = 4 * a + 4 * d + 4 * q
        s = s % total
        segs = [(a, "f0"), (q, "c0"), (2 * d, "r"), (q, "c1"), (2 * a, "b"), (q, "c2"), (2 * d, "l"), (q, "c3"), (a, "f1")]
        for ln, name in segs:
            if s <= ln + 1e-9:
                break
            s -= ln
        ang = (s / q) * math.pi / 2 if q > 1e-9 else 0.0
        R = r + off
        if name == "f0":
            return V(s, y, cz - hd - off)
        if name == "c0":
            return V(a + R * math.sin(ang), y, cz - d - R * math.cos(ang))
        if name == "r":
            return V(hw + off, y, cz - d + s)
        if name == "c1":
            return V(a + R * math.cos(ang), y, cz + d + R * math.sin(ang))
        if name == "b":
            return V(a - s, y, cz + hd + off)
        if name == "c2":
            return V(-a - R * math.sin(ang), y, cz + d + R * math.cos(ang))
        if name == "l":
            return V(-hw - off, y, cz + d - s)
        if name == "c3":
            return V(-a - R * math.cos(ang), y, cz - d - R * math.sin(ang))
        return V(-a + s, y, cz - hd - off)

    def around(self, y):
        hw, hd, r, cz, cx = self.dims(y)
        r = min(r, hw * 0.98, hd * 0.98)
        a, d, q = hw - r, hd - r, r * math.pi / 2
        return a, d, q

    def at(self, anchor="f", y0=0.0):
        k = {"f": 0, "r": 1, "b": 2, "l": 3}[anchor]

        def S(u, v, off=0.0):
            a, d, q = self.around(v)
            base = [0, a + q + d, 2 * a + 2 * q + 2 * d, 3 * a + 3 * q + 3 * d][k]
            return self.point(base + u, v + y0, off)

        S.corners = lambda v: self._corners(k, v)
        return S

    def _corners(self, k, v):
        a, d, q = self.around(v)
        half = a if k in (0, 2) else d
        other = d if k in (0, 2) else a
        out = []
        for s in (1, -1):
            for c in (half, half + q * 0.5, half + q, half + q + 2 * other, half + q * 1.5 + 2 * other, half + 2 * q + 2 * other):
                out.append(s * c)
        return sorted(out)


def plane(o, x, y):
    """S(u, v) on the plane through o with axes x and y (off along x cross y)"""
    o, x, y = V(*o), unit(V(*x)), unit(V(*y))
    n = np.cross(x, y)
    return lambda u, v, off=0.0: o + x * u + y * v + n * off


FRONT = lambda z=0.0, x=0.0, y=0.0: plane((x, y, z), (-1, 0, 0), (0, 1, 0))  # (seen from the front: u to the viewer's right)


def free(fn, eps=1e-3):
    """a surface from a function of (u, v): its normal worked out (off along du cross dv)"""

    def S(u, v, off=0.0):
        p = np.asarray(fn(u, v), float)
        if off == 0.0:
            return p
        du = np.asarray(fn(u + eps, v), float) - np.asarray(fn(u - eps, v), float)
        dv = np.asarray(fn(u, v + eps), float) - np.asarray(fn(u, v - eps), float)
        n = unit(np.cross(du, dv))
        # (always away from the limb it hangs by)
        if n[0] * (p[0] if abs(p[0]) > 0.45 else 0) + n[2] * p[2] < 0:
            n = -n
        return p + n * off

    return S


# ── 2D outlines ───────────────────────────────────────────────────────────────
def area(poly):
    s = 0.0
    for (x0, y0), (x1, y1) in zip(poly, poly[1:] + poly[:1]):
        s += x0 * y1 - x1 * y0
    return s / 2


def ccw(poly):
    poly = [tuple(map(float, p)) for p in poly]
    return poly if area(poly) > 0 else poly[::-1]


def inset(poly, d):
    """The outline moved in by d (mitred, the mitre kept short)."""
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = V(*poly[i - 1]), V(*poly[i]), V(*poly[(i + 1) % n])
        a, b = unit(p1 - p0), unit(p2 - p1)
        na, nb = V(-a[1], a[0]), V(-b[1], b[0])
        m = na + nb
        k = float(m @ m)
        if k < 1e-6:
            q = p1 + na * d
        else:
            m = m * (2.0 / k)
            ln = np.linalg.norm(m)
            if ln > 2.6:
                m = m / ln * 2.6
            q = p1 + m * d
        out.append((float(q[0]), float(q[1])))
    return out


def dense(poly, step, closed=True):
    out = []
    n = len(poly)
    for i in range(n if closed else n - 1):
        a, b = V(*poly[i]), V(*poly[(i + 1) % n])
        k = max(1, int(math.ceil(np.linalg.norm(b - a) / step)))
        for j in range(k):
            out.append(tuple(a + (b - a) * j / k))
    if not closed:
        out.append(tuple(map(float, poly[-1])))
    return out


def curve(ctrl, n=6, closed=False):
    """Catmull-Rom through the points (any dimension), n steps a span"""
    P = [np.asarray(p, float) for p in ctrl]
    out = []
    N = len(P)
    spans = N if closed else N - 1
    for i in range(spans):
        if closed:
            p0, p1, p2, p3 = P[i - 1], P[i], P[(i + 1) % N], P[(i + 2) % N]
        else:
            p1, p2 = P[i], P[i + 1]
            p0 = P[i - 1] if i > 0 else p1 * 2 - p2
            p3 = P[i + 2] if i + 2 < N else p2 * 2 - p1
        for k in range(n):
            t = k / n
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    if not closed:
        out.append(P[-1])
    return [tuple(map(float, p)) for p in out]


def spear(w, h, waist=0.0):
    """a tall four-point diamond, its sides pinched in by `waist`"""
    k = 1 - waist
    return [(0, -h), (w * 0.5 * k, -h * 0.5 * k), (w, 0), (w * 0.5 * k, h * 0.5 * k), (0, h), (-w * 0.5 * k, h * 0.5 * k), (-w, 0), (-w * 0.5 * k, -h * 0.5 * k)]


def star4(w, h, k=0.22):
    """a four-pointed star: half width, half height, how fat its middle is"""
    return [(0, -h), (w * k, -h * k), (w, 0), (w * k, h * k), (0, h), (-w * k, h * k), (-w, 0), (-w * k, -h * k)]


def at(poly, x=0.0, y=0.0, s=1.0, deg=0.0, flip=False):
    a = math.radians(deg)
    c, d = math.cos(a), math.sin(a)
    out = []
    for px, py in poly:
        if flip:
            px = -px
        px, py = px * s, py * s
        out.append((x + px * c - py * d, y + px * d + py * c))
    return out


def ribbon2(pts, w0, w1=None, taper=False):
    """a flat stroke's outline: its middle line and its half widths (a list, or first and last)"""
    n = len(pts)
    P = [V(*p) for p in pts]
    if isinstance(w0, (list, tuple)):
        ws = [float(x) for x in np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(w0)), w0)]
    else:
        ws = [lerp(w0, w0 if w1 is None else w1, i / max(1, n - 1)) for i in range(n)]
    L, R = [], []
    for i in range(n):
        a = unit(P[i] - P[i - 1]) if i > 0 else None
        b = unit(P[i + 1] - P[i]) if i < n - 1 else None
        if a is None:
            m = V(-b[1], b[0])
        elif b is None:
            m = V(-a[1], a[0])
        else:
            na, nb = V(-a[1], a[0]), V(-b[1], b[0])
            m = na + nb
            k = float(m @ m)
            m = m * (2 / k) if k > 0.4 else unit(m) * 2
        L.append(tuple(P[i] + m * ws[i]))
        R.append(tuple(P[i] - m * ws[i]))
    return ccw(R + L[::-1])


# ── sheets on surfaces ────────────────────────────────────────────────────────
def _tess(poly, cuts_u=None, cuts_v=None):
    """Triangles over an outline (concave is fine), cut along the given u and v lines so it can
    bend round a corner. -> points, triangles"""
    from mathutils import Vector
    from mathutils.geometry import delaunay_2d_cdt

    pts = [Vector(p) for p in poly]
    n = len(pts)
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    edges = []
    for u in cuts_u or []:
        if min(xs) + 1e-4 < u < max(xs) - 1e-4:
            k = len(pts)
            pts += [Vector((u, min(ys) - 0.5)), Vector((u, max(ys) + 0.5))]
            edges.append((k, k + 1))
    for v in cuts_v or []:
        if min(ys) + 1e-4 < v < max(ys) - 1e-4:
            k = len(pts)
            pts += [Vector((min(xs) - 0.5, v)), Vector((max(xs) + 0.5, v))]
            edges.append((k, k + 1))
    vs, _, fs, ov, _, _ = delaunay_2d_cdt(pts, edges, [list(range(n))], 1, 1e-6)
    P = [(v[0], v[1]) for v in vs]
    # (keep what's inside the outline)
    out = []
    for f in fs:
        c = np.mean([P[i] for i in f], axis=0)
        if _inside(poly, c):
            for k in range(1, len(f) - 1):
                tri = (f[0], f[k], f[k + 1])
                a = area([P[i] for i in tri])
                if abs(a) > 1e-8:
                    out.append(tri if a > 0 else tri[::-1])
    return P, out


def _inside(poly, p):
    x, y = p
    c = False
    n = len(poly)
    for i in range(n):
        x0, y0 = poly[i]
        x1, y1 = poly[i - 1]
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            c = not c
    return c


def sheet(poly, S, t=0.04, b=0.012, off=0.0, cu=None, cv=None, step=None, back=False, tint=None, puff=0.0, edge="e"):
    """The outline as a solid on S: from off to off + t, its rim bevelled by b. cu, cv: the lines it
    bends along (or how many to cut it into); step: how finely the outline is cut; back: draw the
    underside too (a hanging panel); puff: how far the middle stands up over the rim."""
    poly = ccw(poly)
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    if isinstance(cu, int):
        cu = [lerp(min(xs), max(xs), (i + 1) / (cu + 1)) for i in range(cu)]
    if isinstance(cv, int):
        cv = [lerp(min(ys), max(ys), (i + 1) / (cv + 1)) for i in range(cv)]
    # (the outline takes a point wherever a cut crosses it, so rim and face meet)
    poly = _crossed(poly, cu, cv)
    if step:
        poly = dense(poly, step)
    m = Mesh()
    n = len(poly)
    b = min(b, t * 0.95) if t > 0.021 else 0  # (a painted mark: no bevel to pay for)
    inner = inset(poly, b) if b > 0 else poly
    # (on a mirrored surface the outline runs the other way round: found from S itself)
    lo = [m.vert(S(u, v, off)) for u, v in poly]
    mid = [m.vert(S(u, v, off + t - b)) for u, v in poly] if b > 0 else None
    P, T = _tess(inner, cu, cv)
    if puff:
        cxy = np.mean(np.array(inner), axis=0)
        ext = max(1e-6, max(np.linalg.norm(np.array(q) - cxy) for q in inner))
        hi = [m.vert(S(u, v, off + t + puff * max(0.0, 1 - (np.linalg.norm(np.array((u, v)) - cxy) / ext) ** 2))) for u, v in P]
    else:
        hi = [m.vert(S(u, v, off + t)) for u, v in P]
    # (the rim's inner loop: find each inset point among the triangulated ones)
    look = {}
    for i, q in enumerate(P):
        look[(round(q[0], 5), round(q[1], 5))] = i
    rim = []
    for q in inner:
        i = look.get((round(q[0], 5), round(q[1], 5)))
        if i is None:
            i = min(range(len(P)), key=lambda k: (P[k][0] - q[0]) ** 2 + (P[k][1] - q[1]) ** 2)
        rim.append(hi[i])
    for a, c, d in T:
        m.face((hi[a], hi[c], hi[d]), "f", tint)
    for i in range(n):
        j = (i + 1) % n
        if mid:
            m.face((lo[i], lo[j], mid[j], mid[i]), edge, tint)
            m.face((mid[i], mid[j], rim[j], rim[i]), edge, tint)
        else:
            m.face((lo[i], lo[j], rim[j], rim[i]), edge, tint)
    if back:
        Pb, Tb = _tess(poly, cu, cv)
        bk = [m.vert(S(u, v, off)) for u, v in Pb]
        dk = tuple(np.array((0.62, 0.62, 0.68)) * (np.ones(3) if tint is None else np.array(tint)))
        for a, c, d in Tb:
            m.face((bk[a], bk[d], bk[c]), "f", dk)
    return m


def _crossed(poly, cu, cv):
    out = []
    n = len(poly)
    for i in range(n):
        a, b = V(*poly[i]), V(*poly[(i + 1) % n])
        ts = [0.0]
        for axis, cuts in ((0, cu), (1, cv)):
            for c in cuts or []:
                d = b[axis] - a[axis]
                if abs(d) > 1e-9:
                    t = (c - a[axis]) / d
                    if 1e-4 < t < 1 - 1e-4:
                        ts.append(t)
        for t in sorted(set(round(t, 6) for t in ts)):
            out.append(tuple(a + (b - a) * t))
    return out


def border(poly, S, w=0.05, t=0.03, b=0.01, off=0.0, cu=None, cv=None, step=None, tint=None, open_=None, back=False):
    """A raised trim just inside an outline. open_: the outline's edges (by index) left without."""
    poly = ccw(poly)
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    if isinstance(cu, int):
        cu = [lerp(min(xs), max(xs), (i + 1) / (cu + 1)) for i in range(cu)]
    if isinstance(cv, int):
        cv = [lerp(min(ys), max(ys), (i + 1) / (cv + 1)) for i in range(cv)]
    base = poly
    skip = set(open_ or [])
    # (which original edge each piece of the finer outline came from)
    fine, src = [], []
    n = len(base)
    for i in range(n):
        seg = _crossed([base[i], base[(i + 1) % n]], cu, cv)
        # (_crossed closes a loop: keep the first half)
        cut = [p for p in seg]
        last = cut.index(tuple(map(float, base[(i + 1) % n]))) if tuple(map(float, base[(i + 1) % n])) in cut else len(cut)
        cut = cut[:last]
        if step:
            cut = dense(cut + [base[(i + 1) % n]], step, closed=False)[:-1]
        fine += cut
        src += [i] * len(cut)
    n = len(fine)
    inn = _inset_open(fine, src, skip, w)
    m = Mesh()

    def band(off0, off1, A, B):
        a0 = [m.vert(S(u, v, off0)) for u, v in A]
        a1 = [m.vert(S(u, v, off1 - b)) for u, v in A]
        ai = [m.vert(S(u, v, off1)) for u, v in _mix(A, B, min(0.45, b / max(w, 1e-6)))]
        bi = [m.vert(S(u, v, off1)) for u, v in _mix(A, B, 1 - min(0.45, b / max(w, 1e-6)))]
        b1 = [m.vert(S(u, v, off1 - b)) for u, v in B]
        b0 = [m.vert(S(u, v, off0)) for u, v in B]
        for i in range(n):
            if src[i] in skip:
                continue
            j = (i + 1) % n
            for p, q, k in ((a0, a1, "e"), (a1, ai, "e"), (ai, bi, "f"), (bi, b1, "e"), (b1, b0, "e")):
                m.face((p[i], p[j], q[j], q[i]), k, tint)
            if back:
                m.face((a0[j], a0[i], b0[i], b0[j]), "f", tint)
            for e, q in ((i, (i - 1) % n), (j, j)):
                if src[q] in skip:
                    loop = (a0[e], a1[e], ai[e], bi[e], b1[e], b0[e])
                    m.face(loop if e == i else loop[::-1], "e", tint)

    band(off, off + t, fine, inn)
    return m


def _mix(A, B, t):
    return [(lerp(a[0], b[0], t), lerp(a[1], b[1], t)) for a, b in zip(A, B)]


def _inset_open(poly, src, skip, w):
    n = len(poly)
    out = []
    for i in range(n):
        p0, p1, p2 = V(*poly[i - 1]), V(*poly[i]), V(*poly[(i + 1) % n])
        a, b = unit(p1 - p0), unit(p2 - p1)
        na, nb = V(-a[1], a[0]), V(-b[1], b[0])
        da, db = (0.0 if src[i - 1] in skip else w), (0.0 if src[i] in skip else w)
        det = a[0] * b[1] - a[1] * b[0]
        if abs(det) < 1e-3:
            q = p1 + (na if da else nb) * max(da, db)
        else:
            # (where the two moved edges cross)
            q0, q1 = p1 + na * da, p1 + nb * db
            t = ((q1 - q0)[0] * b[1] - (q1 - q0)[1] * b[0]) / det
            q = q0 + a * t
            d = q - p1
            ln = np.linalg.norm(d)
            if ln > 2.8 * w:
                q = p1 + d / ln * 2.8 * w
        out.append((float(q[0]), float(q[1])))
    return out


def line(pts, S, w=0.03, t=0.02, b=0.008, off=0.0, step=0.22, taper=None, tint=None, closed=False, ends=True, cu=None):
    """A raised line along a surface: its path (u, v), its half width (taper: a list of them)."""
    P = dense(pts, step, closed=closed) if step else [tuple(map(float, p)) for p in pts]
    if cu is None and hasattr(S, "corners"):
        cu = S.corners(P[len(P) // 2][1])
    if cu:
        Q = _crossed(P, cu, None)
        if not closed:
            # (drop what the closing edge added)
            k = max(i for i, q in enumerate(Q) if abs(q[0] - P[-1][0]) < 1e-6 and abs(q[1] - P[-1][1]) < 1e-6)
            Q = Q[: k + 1]
        P = Q
    n = len(P)
    fine = w <= 0.021 and t <= 0.022  # (a seam: a plain ridge, two faces across)
    ws = [w] * n if taper is None else [w * float(x) for x in np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(taper)), taper)]
    m = Mesh()
    rows = []
    for i in range(n):
        p = V(*P[i])
        a = unit(p - V(*P[i - 1])) if (i > 0 or closed) else None
        c = unit(V(*P[(i + 1) % n]) - p) if (i < n - 1 or closed) else None
        if a is None:
            d = V(-c[1], c[0])
        elif c is None:
            d = V(-a[1], a[0])
        else:
            na, nb = V(-a[1], a[0]), V(-c[1], c[0])
            d = na + nb
            k = float(d @ d)
            d = d * (2 / k) if k > 0.5 else unit(d) * 1.6
        h = max(ws[i], 1e-4)
        bb = min(b, h * 0.6)
        row = []
        for s, o in ((-h * 1.15, 0.0), (0.0, t), (h * 1.15, 0.0)) if fine else ((-h, 0.0), (-h, t - b), (-(h - bb), t), (h - bb, t), (h, t - b), (h, 0.0)):
            q = p + d * s
            row.append(m.vert(S(float(q[0]), float(q[1]), off + o)))
        rows.append(row)
    kinds = ["e", "e", "f", "e", "e"]
    for i in range(n if closed else n - 1):
        r0, r1 = rows[i], rows[(i + 1) % n]
        for k in range(len(r0) - 1):
            m.face((r0[k], r1[k], r1[k + 1], r0[k + 1]), "e" if fine else kinds[k], tint)
    if not closed and ends:
        m.face(tuple(rows[0]), "e", tint)
        m.face(tuple(reversed(rows[-1])), "e", tint)
    return m


# ── free solids ───────────────────────────────────────────────────────────────
def _frames(path):
    P = [np.asarray(p, float) for p in path]
    T = []
    for i in range(len(P)):
        a = P[i] - P[i - 1] if i > 0 else P[1] - P[0]
        b = P[i + 1] - P[i] if i < len(P) - 1 else a
        T.append(unit(unit(a) + unit(b)))
    return P, T


def tube(path, r=0.03, n=6, closed=False, caps=True, tint=None, radii=None, flat=1.0, up=None, kind=None):
    """A round cord along a 3D path. flat: squash it along `up`."""
    P = [np.asarray(p, float) for p in path]
    N = len(P)
    if closed:
        T = [unit(P[(i + 1) % N] - P[i - 1]) for i in range(N)]
    else:
        P, T = _frames(P)
    ref = V(*up) if up is not None else (V(0, 1, 0) if abs(T[0][1]) < 0.9 else V(1, 0, 0))
    m = Mesh()
    rings = []
    s = unit(np.cross(T[0], ref))
    for i in range(N):
        if up is not None:
            s = unit(np.cross(T[i], ref))
        else:
            s = unit(s - T[i] * (s @ T[i]))
        w = np.cross(s, T[i])
        rr = r if radii is None else r * float(np.interp(i / max(1, N - 1), np.linspace(0, 1, len(radii)), radii))
        rings.append([m.vert(P[i] + (s * math.cos(a) + w * flat * math.sin(a)) * rr) for a in (2 * math.pi * k / n for k in range(n))])
    for i in range(N if closed else N - 1):
        a, b = rings[i], rings[(i + 1) % N]
        for k in range(n):
            j = (k + 1) % n
            m.face((a[j], a[k], b[k], b[j]), kind or ("e" if k % 2 == 0 else "f"), tint)
    if not closed and caps:
        m.face(tuple(rings[0]), "f", tint)
        m.face(tuple(reversed(rings[-1])), "f", tint)
    return m


def lock(path, w, h, out=None, sides=None, root=0.7, peak=0.35, point=1.0, tip=0.0, ridge=0.35, tint=None, twist=0.0, tipfade=0.0, steps=None, thin=False):
    """A chunky pointed lock: swept along the path, its cross-section a ridged lens (wide, its flat
    side in). out: which way is outward (a vector, or a function of the point). It starts `root` of
    its width, is widest at `peak`, and runs to a point."""
    P, T = _frames(path if steps is None else curve(path, steps))
    N = len(P)
    m = Mesh()
    rings = []
    d = np.cumsum([0] + [np.linalg.norm(P[i] - P[i - 1]) for i in range(1, N)])
    total = max(1e-9, d[-1])
    for i in range(N):
        t = d[i] / total
        if t < peak:
            k = root + (1 - root) * math.sin(t / peak * math.pi / 2)
        else:
            x = (t - peak) / (1 - peak)
            k = tip + (1 - tip) * (1 - x ** (1 + point)) if point >= 0 else 1 - x
        o = out(P[i]) if callable(out) else (V(0, 0, 1) if out is None else V(*out))
        s = unit(np.cross(T[i], o))
        o = np.cross(s, T[i])
        if twist:
            a = math.radians(twist * t)
            s, o = s * math.cos(a) + o * math.sin(a), o * math.cos(a) - s * math.sin(a)
        hw, hh = w * 0.5 * max(k, 0.02), h * max(k, 0.03)
        shape = [(-1, 0.0), (-0.62, 0.62), (0.0, 1.0), (0.62, 0.62), (1, 0.0), (0.0, -0.32)]
        if thin:
            shape = shape[:5]
        rings.append([m.vert(P[i] + s * x * hw + o * y * hh) for x, y in shape])
    n = len(shape)
    # (a tip run to nothing is one point: no sliver of a cap)
    apex = m.vert(P[-1]) if N > 1 and k < 0.05 else None
    for i in range(N - 1):
        a, b = rings[i], rings[i + 1]
        t = (d[i] + d[i + 1]) / 2 / total
        for k in range(n):
            j = (k + 1) % n
            tn = tint
            if apex is not None and i == N - 2:
                m.face((a[j], a[k], apex), ("e" if k in (1, 2) else "f"), tn)
                continue
            m.face((a[j], a[k], b[k], b[j]), ("e" if k in (1, 2) else "f"), tn)
    m.face(tuple(rings[0]), "f", tint)
    if apex is None:
        m.face(tuple(reversed(rings[-1])), "f", tint)
    return m


def gem(c, w, h, d, n=4, tint=None, turn=45.0):
    """a cut stone: a bipyramid with its girdle, facing -Z"""
    m = Mesh()
    c = V(*c)
    rim = [m.vert(c + V(w * math.cos(math.radians(turn + 360 * k / n)), h * math.sin(math.radians(turn + 360 * k / n)), 0)) for k in range(n)]
    top = [m.vert(c + V(0.5 * w * math.cos(math.radians(turn + 360 * k / n)), 0.5 * h * math.sin(math.radians(turn + 360 * k / n)), -d)) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        m.face((rim[j], rim[k], top[k], top[j]), "e", tint)
    m.face(tuple(top[::-1]), "f", tint)
    m.face(tuple(rim), "f", tint)
    return m


def box(cx, cy, cz, sx, sy, sz, b=0.02, tint=None):
    """a bevelled block (sizes are whole sizes)"""
    b = min(b, sx * 0.45, sy * 0.45, sz * 0.45)
    hw, hd = sx / 2, sz / 2
    y1, y0 = cy + sy / 2, cy - sy / 2
    m = loft([Row(y1, hw - b, hd - b, b * 0.5, cx, cz), Row(y1 - b, hw, hd, b, cx, cz, kind="e"), Row(y0 + b, hw, hd, b, cx, cz), Row(y0, hw - b, hd - b, b * 0.5, cx, cz, kind="e")], seg=1)
    # (the four upright corners are edges too)
    return m if tint is None else m.tint(tint)


def ring_path(rx, rz, y=0.0, n=16, cz=0.0, sq=2.0):
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        out.append((rx * math.copysign(abs(c) ** (2 / sq), c), y, cz + rz * math.copysign(abs(s) ** (2 / sq), s)))
    return out


def grid(fn, nu, nv, t=0.05, tint=None, wrap=False, back_tint=(0.55, 0.55, 0.6), rim="e", kind=None):
    """A cloth surface fn(u, v) with u, v in 0..1 (v down), given a thickness (its inside dark):
    hoods, capes, mantles. Outward is du cross dv... flipped if t < 0."""
    m = Mesh()
    P = [[np.asarray(fn(i / nu, j / nv), float) for i in range(nu + (0 if wrap else 1))] for j in range(nv + 1)]
    cols = len(P[0])

    def nrm(i, j):
        a = P[j][(i + 1) % cols] if wrap else P[j][min(i + 1, cols - 1)]
        b = P[j][(i - 1) % cols] if wrap else P[j][max(i - 1, 0)]
        c, d = P[min(j + 1, nv)][i], P[max(j - 1, 0)][i]
        return unit(np.cross(a - b, c - d))

    s = 1 if t > 0 else -1
    O = [[m.vert(P[j][i]) for i in range(cols)] for j in range(nv + 1)]
    I = [[m.vert(P[j][i] - nrm(i, j) * t) for i in range(cols)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            k = (i + 1) % cols if wrap else i + 1
            q = (O[j][i], O[j][k], O[j + 1][k], O[j + 1][i])
            r = (I[j][i], I[j + 1][i], I[j + 1][k], I[j][k])
            kd = kind((i + 0.5) / nu, (j + 0.5) / nv) if kind else "f"
            m.face(q if s > 0 else q[::-1], kd, tint)
            m.face(r if s > 0 else r[::-1], "f", back_tint if tint is None else tuple(np.array(back_tint) * np.array(tint)))

    def edge(o0, o1, i0, i1):
        q = (o1, o0, i0, i1)
        m.face(q if s > 0 else q[::-1], rim, tint)

    for i in range(nu):
        k = (i + 1) % cols if wrap else i + 1
        edge(O[0][i], O[0][k], I[0][i], I[0][k])
        edge(O[nv][k], O[nv][i], I[nv][k], I[nv][i])
    if not wrap:
        for j in range(nv):
            edge(O[j + 1][0], O[j][0], I[j + 1][0], I[j][0])
            edge(O[j][nu], O[j + 1][nu], I[j][nu], I[j + 1][nu])
    return m

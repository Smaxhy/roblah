"""
SIGNED DISTANCE SHAPES FOR THE MESH KIT (numpy only; tools/blender/kit.py turns them into meshes).

An organic shape (a clawed hand, a muscled arm, a beast's head, a paw) is easiest to sculpt as a
smooth blend of simple solids: spheres, ellipsoids, tapered capsules ("round cones"), rounded
boxes, tori, with soft unions and carved-out hollows. Each shape here is an object with
  d(P)      the signed distance of the points P (an N x 3 array) to its surface (< 0 inside)
  bounds()  a box (lo, hi) the solid lies in
and mesh(shape, res) samples it on a grid and draws its surface with surface nets (one vertex per
cell the surface crosses, snapped onto the surface, quads between them): a closed, smooth,
evenly-meshed skin. kit.py decimates it to the role's triangle budget.

Coordinates are Roblox's, as everywhere in the kit: X right, Y up, -Z forward.
"""

import math
import numpy as np


def _v(a):
    return np.asarray(a, dtype=np.float64)


def rot(x=0.0, y=0.0, z=0.0):
    """A rotation matrix (degrees about X, then Y, then Z, applied in that order to the solid)."""
    ax, ay, az = math.radians(x), math.radians(y), math.radians(z)
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return rz @ ry @ rx


class Shape:
    def d(self, P):
        raise NotImplementedError

    def bounds(self):
        raise NotImplementedError

    # operators: a | b union, a - b carve, a & b intersect
    def __or__(self, other):
        return Union([self, other])

    def __sub__(self, other):
        return Carve(self, other)

    def __and__(self, other):
        return Intersect(self, other)


class Sphere(Shape):
    def __init__(self, c, r):
        self.c, self.r = _v(c), float(r)

    def d(self, P):
        return np.linalg.norm(P - self.c, axis=1) - self.r

    def bounds(self):
        return self.c - self.r, self.c + self.r


class Ellipsoid(Shape):
    """Radii r = (rx, ry, rz) about c, turned by R (a 3x3 matrix) if given."""

    def __init__(self, c, r, R=None):
        self.c, self.r = _v(c), _v(r)
        self.R = None if R is None else _v(R)

    def d(self, P):
        Q = P - self.c
        if self.R is not None:
            Q = Q @ self.R  # (into the solid's own axes: R's transpose applied to each row)
        k0 = np.linalg.norm(Q / self.r, axis=1)
        k1 = np.linalg.norm(Q / (self.r * self.r), axis=1)
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)

    def bounds(self):
        e = np.max(self.r) if self.R is not None else self.r
        return self.c - e, self.c + e


class Cone(Shape):
    """A tapered capsule from a (radius ra) to b (radius rb): a limb, a finger, a claw, a horn
    (rb near 0 is a point)."""

    def __init__(self, a, b, ra, rb=None):
        self.a, self.b = _v(a), _v(b)
        self.ra, self.rb = float(ra), float(ra if rb is None else rb)

    def d(self, P):
        # (Inigo Quilez's round cone)
        a, b, r1, r2 = self.a, self.b, self.ra, self.rb
        ba = b - a
        l2 = float(ba @ ba)
        if l2 < 1e-12:
            return np.linalg.norm(P - a, axis=1) - max(r1, r2)
        rr = r1 - r2
        a2 = l2 - rr * rr
        il2 = 1.0 / l2
        pa = P - a
        y = pa @ ba
        z = y - l2
        xv = pa * l2 - np.outer(y, ba)
        x2 = np.einsum("ij,ij->i", xv, xv)
        y2 = y * y * l2
        z2 = z * z * l2
        k = math.copysign(1.0, rr) * rr * rr * x2
        out = np.empty(len(P))
        m1 = np.sign(z) * a2 * z2 > k
        m2 = (~m1) & (np.sign(y) * a2 * y2 < k)
        m3 = ~(m1 | m2)
        out[m1] = np.sqrt(x2[m1] + z2[m1]) * il2 - r2
        out[m2] = np.sqrt(x2[m2] + y2[m2]) * il2 - r1
        if a2 > 0:
            out[m3] = (np.sqrt(np.maximum(x2[m3] * a2 * il2, 0)) + y[m3] * rr) * il2 - r1
        else:
            out[m3] = np.minimum(np.sqrt(x2[m3] + z2[m3]) * il2 - r2, np.sqrt(x2[m3] + y2[m3]) * il2 - r1)
        return out

    def bounds(self):
        r = max(self.ra, self.rb)
        return np.minimum(self.a, self.b) - r, np.maximum(self.a, self.b) + r


def Capsule(a, b, r):
    return Cone(a, b, r, r)


class Box(Shape):
    """A box of half extents h about c, its edges rounded by r, turned by R."""

    def __init__(self, c, h, r=0.0, R=None):
        self.c, self.h, self.r = _v(c), _v(h), float(r)
        self.R = None if R is None else _v(R)

    def d(self, P):
        Q = P - self.c
        if self.R is not None:
            Q = Q @ self.R
        q = np.abs(Q) - (self.h - self.r)
        return np.linalg.norm(np.maximum(q, 0.0), axis=1) + np.minimum(np.max(q, axis=1), 0.0) - self.r

    def bounds(self):
        e = np.linalg.norm(self.h) if self.R is not None else self.h
        return self.c - e, self.c + e


class Cylinder(Shape):
    """An upright cylinder (radius r, half height h) about c, its rims rounded by e; turned by R."""

    def __init__(self, c, r, h, e=0.0, R=None):
        self.c, self.r, self.h, self.e = _v(c), float(r), float(h), float(e)
        self.R = None if R is None else _v(R)

    def d(self, P):
        Q = P - self.c
        if self.R is not None:
            Q = Q @ self.R
        dx = np.sqrt(Q[:, 0] ** 2 + Q[:, 2] ** 2) - (self.r - self.e)
        dy = np.abs(Q[:, 1]) - (self.h - self.e)
        out = np.minimum(np.maximum(dx, dy), 0.0) + np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2)
        return out - self.e

    def bounds(self):
        e = max(self.r, self.h) * (1.5 if self.R is not None else 1.0)
        if self.R is not None:
            return self.c - e, self.c + e
        return self.c - np.array([self.r, self.h, self.r]), self.c + np.array([self.r, self.h, self.r])


class Torus(Shape):
    """A ring of radius R (tube radius r) about c, its hole along `axis`."""

    def __init__(self, c, R, r, axis="y", Rm=None):
        self.c, self.R, self.r, self.axis = _v(c), float(R), float(r), axis
        self.Rm = None if Rm is None else _v(Rm)

    def d(self, P):
        Q = P - self.c
        if self.Rm is not None:
            Q = Q @ self.Rm
        i = "xyz".index(self.axis)
        a, b = [k for k in range(3) if k != i]
        q = np.sqrt(Q[:, a] ** 2 + Q[:, b] ** 2) - self.R
        return np.sqrt(q * q + Q[:, i] ** 2) - self.r

    def bounds(self):
        e = self.R + self.r
        return self.c - e, self.c + e


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


class Union(Shape):
    """Solids blended together; k is how soft the joins are (0: a hard seam)."""

    def __init__(self, items, k=0.0):
        self.items, self.k = list(items), float(k)

    def d(self, P):
        out = self.items[0].d(P)
        for it in self.items[1:]:
            out = smin(out, it.d(P), self.k)
        return out

    def bounds(self):
        los, his = zip(*(it.bounds() for it in self.items))
        return np.min(los, axis=0) - self.k, np.max(his, axis=0) + self.k


def Blend(items, k):
    return Union(items, k)


class Carve(Shape):
    """`a` with `b` cut out of it (k: a soft edge to the cut)."""

    def __init__(self, a, b, k=0.0):
        self.a, self.b, self.k = a, b, float(k)

    def d(self, P):
        return smax(self.a.d(P), -self.b.d(P), self.k)

    def bounds(self):
        return self.a.bounds()


class Intersect(Shape):
    def __init__(self, a, b, k=0.0):
        self.a, self.b, self.k = a, b, float(k)

    def d(self, P):
        return smax(self.a.d(P), self.b.d(P), self.k)

    def bounds(self):
        la, ha = self.a.bounds()
        lb, hb = self.b.bounds()
        return np.maximum(la, lb), np.minimum(ha, hb)


class HalfSpace(Shape):
    """Everything on the far side of a plane through c with outward normal n (for flat cuts)."""

    def __init__(self, c, n, extent=10.0):
        self.c, self.n = _v(c), _v(n) / np.linalg.norm(n)
        self.extent = extent

    def d(self, P):
        return (P - self.c) @ self.n

    def bounds(self):
        return self.c - self.extent, self.c + self.extent


class Warp(Shape):
    """A shape whose space is bent before it's measured: fn(P) -> P' (the inverse of the bend
    you want). The distance is then only roughly a distance: keep bends gentle."""

    def __init__(self, inner, fn, pad=0.2, scale=1.0):
        self.inner, self.fn, self.pad, self.scale = inner, fn, pad, scale

    def d(self, P):
        return self.inner.d(self.fn(P)) * self.scale

    def bounds(self):
        lo, hi = self.inner.bounds()
        return lo - self.pad, hi + self.pad


class Displace(Shape):
    """A surface roughened or ribbed by fn(P) -> an offset along the normal (outward)."""

    def __init__(self, inner, fn, amp=0.05):
        self.inner, self.fn, self.amp = inner, fn, amp

    def d(self, P):
        return self.inner.d(P) - self.fn(P)

    def bounds(self):
        lo, hi = self.inner.bounds()
        return lo - self.amp, hi + self.amp


class Mirror(Shape):
    """The shape and its mirror image across x = 0 (build one side, get both)."""

    def __init__(self, inner, axis=0):
        self.inner, self.axis = inner, axis

    def d(self, P):
        Q = P.copy()
        Q[:, self.axis] = np.abs(Q[:, self.axis])
        return self.inner.d(Q)

    def bounds(self):
        lo, hi = self.inner.bounds()
        e = max(abs(lo[self.axis]), abs(hi[self.axis]))
        lo, hi = lo.copy(), hi.copy()
        lo[self.axis], hi[self.axis] = -e, e
        return lo, hi


def noise3(P, freq=6.0, seed=0.0):
    """A smooth deterministic value made of sines (rocks, bark, scales)."""
    x, y, z = P[:, 0] * freq, P[:, 1] * freq, P[:, 2] * freq
    return (np.sin(x * 1.7 + seed) * np.cos(y * 1.3 + seed * 0.7) + 0.6 * np.sin(z * 1.9 + x * 0.8 + seed * 1.3)
            + 0.35 * np.sin((x + y + z) * 2.3 + seed * 2.1) + 0.25 * np.sin(y * 3.1 - z * 2.2 + seed)) / 2.2


# ── the skin: surface nets ──────────────────────────────────────────────────────
_CORNERS = [(0, 0, 0), (1, 0, 0), (0, 1, 0), (1, 1, 0), (0, 0, 1), (1, 0, 1), (0, 1, 1), (1, 1, 1)]
_EDGES = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]


def mesh(shape, res=64, bounds=None, snap=2):
    """The surface of `shape` as (verts, quads): `res` cells along the longest side of its box."""
    lo, hi = bounds if bounds is not None else shape.bounds()
    lo, hi = _v(lo), _v(hi)
    step = float(np.max(hi - lo)) / res
    lo = lo - 2 * step
    hi = hi + 2 * step
    n = np.maximum(np.ceil((hi - lo) / step).astype(int) + 1, 3)
    xs = lo[0] + np.arange(n[0]) * step
    ys = lo[1] + np.arange(n[1]) * step
    zs = lo[2] + np.arange(n[2]) * step
    G = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), axis=-1).reshape(-1, 3)
    D = shape.d(G).reshape(n[0], n[1], n[2])
    # (the border is always outside: the skin is closed)
    for a in range(3):
        for end in (0, -1):
            sl = [slice(None)] * 3
            sl[a] = end
            D[tuple(sl)] = np.maximum(D[tuple(sl)], step)
    cx, cy, cz = n[0] - 1, n[1] - 1, n[2] - 1
    corner = [D[i:i + cx, j:j + cy, k:k + cz] for (i, j, k) in _CORNERS]
    inside = [c < 0 for c in corner]
    anyin = np.zeros((cx, cy, cz), bool)
    allin = np.ones((cx, cy, cz), bool)
    for m in inside:
        anyin |= m
        allin &= m
    active = anyin & ~allin
    acc = np.zeros((cx, cy, cz, 3))
    cnt = np.zeros((cx, cy, cz))
    for (e0, e1) in _EDGES:
        d0, d1 = corner[e0], corner[e1]
        m = (d0 < 0) != (d1 < 0)
        t = np.where(m, d0 / np.where(m, d0 - d1, 1.0), 0.0)
        p0, p1 = _v(_CORNERS[e0]), _v(_CORNERS[e1])
        for a in range(3):
            acc[..., a] += np.where(m, p0[a] + t * (p1[a] - p0[a]), 0.0)
        cnt += m
    idx = -np.ones((cx, cy, cz), dtype=np.int64)
    act = np.argwhere(active)
    idx[active] = np.arange(len(act))
    local = acc[active] / np.maximum(cnt[active], 1)[:, None]
    verts = lo + (act + local) * step
    # snap each vertex onto the surface (a Newton step or two along the gradient)
    h = step * 0.5
    for _ in range(snap):
        d0 = shape.d(verts)
        g = np.zeros_like(verts)
        for a in range(3):
            e = np.zeros(3)
            e[a] = h
            g[:, a] = (shape.d(verts + e) - shape.d(verts - e)) / (2 * h)
        gn = np.einsum("ij,ij->i", g, g)
        move = (d0 / np.maximum(gn, 1e-9))[:, None] * g
        # (never further than a cell: a shape that isn't a true distance can't throw a vertex away)
        ml = np.linalg.norm(move, axis=1)
        k = np.minimum(1.0, step * 0.9 / np.maximum(ml, 1e-12))
        verts = verts - move * k[:, None]
    faces = []
    # a quad for every grid edge the surface crosses, joining the four cells round it
    for axis in range(3):
        o1, o2 = [a for a in range(3) if a != axis]
        sl0 = [slice(None)] * 3
        sl1 = [slice(None)] * 3
        sl0[axis] = slice(0, n[axis] - 1)
        sl1[axis] = slice(1, n[axis])
        a0 = D[tuple(sl0)] < 0
        a1 = D[tuple(sl1)] < 0
        cross = a0 != a1
        e = np.argwhere(cross)
        # (only edges with cells on all four sides)
        e = e[(e[:, o1] > 0) & (e[:, o2] > 0) & (e[:, o1] < n[o1] - 1) & (e[:, o2] < n[o2] - 1)]
        if len(e) == 0:
            continue
        flip = a0[tuple(e.T)]

        def cell(du, dv):
            c = e.copy()
            c[:, o1] -= du
            c[:, o2] -= dv
            c = np.minimum(c, np.array([cx - 1, cy - 1, cz - 1]))
            return idx[tuple(c.T)]

        q = np.stack([cell(1, 1), cell(0, 1), cell(0, 0), cell(1, 0)], axis=1)
        ok = np.all(q >= 0, axis=1)
        q, flip = q[ok], flip[ok]
        if axis == 1:
            flip = ~flip
        q[flip] = q[flip][:, ::-1]
        faces.append(q)
    faces = np.concatenate(faces) if faces else np.zeros((0, 4), np.int64)
    return verts, faces

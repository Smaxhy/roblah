"""
MONSTER KIT, THE TOOLS (BitLeveling): what tools/blender/mk_*.py model the monsters, bosses and
mounts with, on top of the weapons' tools (wk_core).

DESIGN SPACE: studs at the kind's size 1 (the game multiplies by it); +Y up, the ground at 0, the
monster faces -Z, its right hand is +X. A body is a Mon: a tree of joints (the names client/MonsterAnim
turns), each with pieces of geometry. A piece is a G: faces, each with a SLOT (a colour of the kind's:
"skin", "cloth", "metal"...) and a TONE (the painted light and dark). Everything of a joint that isn't
glowing or clear is one mesh, so a monster is about a dozen MeshParts, and two kinds that share a body
share its mesh in other colours.

    m = Mon("goblin", kinds["goblin"], slots={...})
    m.joint("Torso", None, (0, 1.6, 0))
    m.add("Torso", limb("skin", path, radii))
Every solid also carries plain BLOCKS (centre, turn, size): the best of them are the body where a
place may not build meshes.
"""

import math
import random

import numpy as np

import wk_core as W

UP = np.array([0.0, 1.0, 0.0])
LIGHT = np.array([0.40, 0.76, -0.51])
LIGHT = LIGHT / np.linalg.norm(LIGHT)


def A(p):
    return np.array(p, float)


def unit(v):
    v = A(v)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else A((0, 1, 0))


def rotm(axis, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    if isinstance(axis, str):
        return A({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])
    x, y, z = unit(axis)
    C = 1 - c
    return A([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def euler(x=0, y=0, z=0):
    return rotm("y", y) @ rotm("x", x) @ rotm("z", z)


def basis(y, z=None, x=None):
    """a turn whose +Y goes along y, and whose -Z (its front) leans to z, or +X to x"""
    y = unit(y)
    if x is not None:
        x = A(x) - y * float(A(x) @ y)
        x = unit(x)
        return np.stack([x, y, np.cross(x, y)], 1)
    f = A((0, 0, -1)) if z is None else A(z)
    f = f - y * float(f @ y)
    if np.linalg.norm(f) < 1e-3:
        f = A((0, 1, 0)) - y * y[1]
        if np.linalg.norm(f) < 1e-3:
            f = A((1, 0, 0))
    b = -unit(f)
    return np.stack([np.cross(y, b), y, b], 1)


class G:
    def __init__(self, v=(), f=(), s=(), t=(), boxes=()):
        self.v = [A(p) for p in v]
        self.f = [list(q) for q in f]
        self.s = list(s)
        self.t = list(t)
        self.boxes = list(boxes)  # (centre, turn 3x3, size, slot, weight, shape)

    def __add__(self, o):
        n = len(self.v)
        return G(self.v + o.v, self.f + [[i + n for i in q] for q in o.f], self.s + o.s, self.t + o.t, self.boxes + o.boxes)

    def move(self, x=0, y=0, z=0):
        d = A((x, y, z)) if not isinstance(x, (tuple, list, np.ndarray)) else A(x)
        return G([p + d for p in self.v], self.f, self.s, self.t, [(c + d, R, z, s, w, h) for c, R, z, s, w, h in self.boxes])

    def turn(self, R, at=(0, 0, 0)):
        at = A(at)
        return G([R @ (p - at) + at for p in self.v], self.f, self.s, self.t, [(R @ (c - at) + at, R @ B, z, s, w, h) for c, B, z, s, w, h in self.boxes])

    def rot(self, axis, deg, at=(0, 0, 0)):
        return self.turn(rotm(axis, deg), at)

    def place(self, at, R=None):
        g = self if R is None else self.turn(R)
        return g.move(A(at))

    def scale(self, x=1, y=None, z=None, at=(0, 0, 0)):
        k = A((x, x if y is None else y, x if z is None else z))
        at = A(at)
        f = self.f
        if k[0] * k[1] * k[2] < 0:
            f = [q[:1] + q[:0:-1] for q in f]  # (from the same corner: a mirrored quad is cut the same way)
        bx = []
        for c, R, z_, s, w, h in self.boxes:
            sz = A([np.linalg.norm(R[:, i] * k) for i in range(3)]) * z_
            R2 = np.stack([unit(R[:, i] * k) for i in range(3)], 1)
            if np.linalg.det(R2) < 0:
                R2[:, 0] = -R2[:, 0]
            bx.append(((c - at) * k + at, R2, sz, s, w, h))
        return G([(p - at) * k + at for p in self.v], f, self.s, self.t, bx)

    def mirror(self):
        g = self.scale(-1, 1, 1)
        return g

    def slot(self, s):
        """all one slot, or fn(centre, normal, slot) -> slot"""
        if callable(s):
            out = []
            for q, o in zip(self.f, self.s):
                p = np.array([self.v[i] for i in q])
                out.append(s(p.mean(0), W.normal(p), o))
            return G(self.v, self.f, out, self.t, self.boxes)
        return G(self.v, self.f, [s] * len(self.f), self.t, [(c, R, z, s, w, h) for c, R, z, _, w, h in self.boxes])

    def tone(self, k):
        """times k, or fn(centre, normal, tone) -> tone"""
        if callable(k):
            out = []
            for q, o in zip(self.f, self.t):
                p = np.array([self.v[i] for i in q])
                out.append(k(p.mean(0), W.normal(p), o))
            return G(self.v, self.f, self.s, out, self.boxes)
        return G(self.v, self.f, self.s, [t * k for t in self.t], self.boxes)

    def warp(self, fn):
        g = G([A(fn(p)) for p in self.v], self.f, self.s, self.t, [(A(fn(c)), R, z, s, w, h) for c, R, z, s, w, h in self.boxes])
        return g

    def plain(self, w=0):
        """no blocks (or their weight times w)"""
        return G(self.v, self.f, self.s, self.t, [] if not w else [(c, R, z, s, k * w, h) for c, R, z, s, k, h in self.boxes])

    def bounds(self):
        v = np.array(self.v)
        return v.min(0), v.max(0)

    def tris(self):
        return sum(len(q) - 2 for q in self.f)


def from_w(slot, g, box=True, weight=1.0):
    """a wk_core Geo as a G: its faces' numbers are tones"""
    t = [1.0 if x is None or isinstance(x, tuple) else float(x) for x in g.t]
    out = G(g.v, g.f, [slot] * len(g.f), t)
    if box and g.v:
        lo, hi = out.bounds()
        out.boxes = [((lo + hi) / 2, np.eye(3), np.maximum(hi - lo, 0.03), slot, weight, "Block")]
    return out


def join(gs):
    v, f, s, t, b = [], [], [], [], []
    for g in gs:
        n = len(v)
        v += g.v
        f += [[i + n for i in q] for q in g.f]
        s += g.s
        t += g.t
        b += g.boxes
    return G(v, f, s, t, b)


def both(g):
    return g + g.mirror()


# ── solids ───────────────────────────────────────────────────────────────────
def _loft(slot, rings, cap0=True, cap1=True, tone=1.0):
    n = len(rings[0])
    V = [p for r in rings for p in r]
    F = []
    for k in range(len(rings) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n
            F.append([a, b, b + n, a + n])
    if cap0:
        F.append(list(range(n))[::-1])
    if cap1:
        s = (len(rings) - 1) * n
        F.append([s + i for i in range(n)])
    v = np.array(V)
    c = v.mean(0)
    vol = sum(float(np.dot(v[q[0]] - c, np.cross(v[q[i]] - c, v[q[i + 1]] - c))) for q in F for i in range(1, len(q) - 1))
    if vol < 0:
        F = [q[::-1] for q in F]
    return G(V, F, [slot] * len(F), [tone] * len(F))


def _section(n, sq, turn=0.5):
    out = []
    for i in range(n):
        a = 2 * math.pi * (i + turn) / n
        c, s = math.cos(a), math.sin(a)
        if sq:
            m = max(abs(c), abs(s))
            k = 1 + sq * (1 / m - 1)
            c, s = c * k, s * k
        out.append((c, s))
    return out


def limb(slot, path, r, n=8, sq=0.25, ref=(1, 0, 0), cap=(0.45, 0.45), tone=1.0, turn=0.5, box=1.0, mid=0):
    """flesh along a path: r is a radius, or one for each point, each a number or (across, deep):
    across lies along `ref` (the sides), deep the other way. Its ends are rounded off by cap (times
    the radius; 0 is a flat cut). mid: extra smoothed points between."""
    P = [A(p) for p in path]
    rr = list(r) if isinstance(r, (list, tuple)) and len(r) == len(P) and not (len(P) == 2 and not isinstance(r[0], (tuple, list)) and False) else [r] * len(P)
    rr = [(x, x) if not isinstance(x, (tuple, list)) else tuple(x) for x in rr]
    if mid:
        P2 = W.smooth(P, mid + 1)
        R2 = W.smooth([A(x) for x in rr], mid + 1)
        P, rr = [A(p) for p in P2], [(max(0.01, x[0]), max(0.01, x[1])) for x in R2]
    m = len(P)
    sec = _section(n, sq, turn)
    last = A(ref)
    rings, frames = [], []
    for i in range(m):
        d = unit(P[min(i + 1, m - 1)] - P[max(i - 1, 0)])
        a = last - d * float(last @ d)
        if np.linalg.norm(a) < 0.12:
            a = A((0, 0, 1)) - d * d[2]
            if np.linalg.norm(a) < 0.12:
                a = A((0, 1, 0)) - d * d[1]
        a = unit(a)
        last = a if i else a
        b = np.cross(d, a)
        frames.append((d, a, b))
        rings.append([P[i] + a * c * rr[i][0] + b * s * rr[i][1] for c, s in sec])
    out = []
    if cap[0]:
        d, a, b = frames[0]
        q = min(rr[0])
        out.append([P[0] - d * q * cap[0] + a * c * rr[0][0] * 0.55 + b * s * rr[0][1] * 0.55 for c, s in sec])
    out += rings
    if cap[1]:
        d, a, b = frames[-1]
        q = min(rr[-1])
        out.append([P[-1] + d * q * cap[1] + a * c * rr[-1][0] * 0.55 + b * s * rr[-1][1] * 0.55 for c, s in sec])
    g = _loft(slot, out, tone=tone)
    if box:
        d = P[-1] - P[0]
        L = float(np.linalg.norm(d))
        w = max(x[0] for x in rr) * 0.88 + sum(x[0] for x in rr) / m * 0.88
        dp = max(x[1] for x in rr) * 0.88 + sum(x[1] for x in rr) / m * 0.88
        if L > 1e-3:
            a = frames[m // 2][1]
            R = basis(d, x=a)
            c = sum(P, A((0, 0, 0))) / m * 0.4 + (P[0] + P[-1]) / 2 * 0.6
            g.boxes = [(c, R, A((w, L + (rr[0][0] + rr[-1][0]) * 0.3, dp)), slot, box, "Block")]
    return g


def blob(slot, c, r, seg=(5, 8), k=2.4, jag=0.0, seed=1, R=None, tone=1.0, box=1.0, flat=None):
    """a faceted egg: r = (x, y, z) radii; k: 2 is round, 6 a soft block; jag: its corners pushed
    about (a rock). flat: cut below this y (of its own radius, -1..1)"""
    r = (r, r, r) if not isinstance(r, (tuple, list, np.ndarray)) else r
    rng = random.Random(seed)
    lat, lon = seg
    V, F = [], []

    def pt(x, y, z):
        q = (abs(x) ** k + abs(y) ** k + abs(z) ** k) ** (1 / k)
        x, y, z = x / q, y / q, z / q
        if flat is not None and y < flat:
            y = flat
        j = 1 + rng.uniform(-jag, jag) if jag else 1
        return A((x * r[0] * j, y * r[1] * j, z * r[2] * j))

    V.append(pt(0, 1, 0))
    for i in range(1, lat):
        a = math.pi * i / lat
        for j in range(lon):
            b = 2 * math.pi * (j + 0.5 * (i % 2 if jag else 1)) / lon
            V.append(pt(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)))
    V.append(pt(0, -1, 0))
    for j in range(lon):
        F.append([0, 1 + (j + 1) % lon, 1 + j])
    for i in range(lat - 2):
        for j in range(lon):
            p, q = 1 + i * lon + j, 1 + i * lon + (j + 1) % lon
            if jag:
                F += [[p, q, q + lon], [p, q + lon, p + lon]] if (i + j) % 2 else [[p, q, p + lon], [q, q + lon, p + lon]]
            else:
                F.append([p, q, q + lon, p + lon])
    e = len(V) - 1
    s = 1 + (lat - 2) * lon
    for j in range(lon):
        F.append([e, s + j, s + (j + 1) % lon])
    g = G(V, F, [slot] * len(F), [tone] * len(F))
    v = np.array(V)
    vol = sum(float(np.dot(v[q[0]], np.cross(v[q[i]], v[q[i + 1]]))) for q in F for i in range(1, len(q) - 1))
    if vol < 0:
        g.f = [q[::-1] for q in g.f]
    if box:
        f = 1.62 if k < 3 else 1.8
        y0 = -r[1] * (0.81 if flat is None else -flat)
        y1 = r[1] * f / 2
        g.boxes = [(A((0, (y0 + y1) / 2, 0)), np.eye(3), A((r[0] * f, y1 - y0, r[2] * f)), slot, box, "Block")]
    if R is not None:
        g = g.turn(R)
    return g.move(A(c))


def rock(slot, c, r, seed=1, k=3.2, jag=0.12, seg=(4, 6), R=None, tone=1.0, box=1.0):
    return blob(slot, c, r, seg, k, jag, seed, R, tone, box)


def hull(slot, pts, tone=1.0, box=1.0):
    """the convex solid round some points (small counts: a head's planes, a cut stone)"""
    P = [A(p) for p in pts]
    n = len(P)
    c = sum(P) / n
    F = []
    seen = set()
    for i in range(n):
        for j in range(i + 1, n):
            for k in range(j + 1, n):
                nn = np.cross(P[j] - P[i], P[k] - P[i])
                l = np.linalg.norm(nn)
                if l < 1e-7:
                    continue
                nn /= l
                d = [float((p - P[i]) @ nn) for p in P]
                if max(d) > 1e-6 and min(d) < -1e-6:
                    continue
                if max(d) > 1e-6:
                    nn = -nn
                on = [q for q in range(n) if abs(d[q]) < 1e-6]
                key = tuple(on)
                if key in seen:
                    continue
                seen.add(key)
                m = sum(P[q] for q in on) / len(on)
                x = unit(P[on[0]] - m)
                y = np.cross(nn, x)
                on.sort(key=lambda q: math.atan2(float((P[q] - m) @ y), float((P[q] - m) @ x)))
                F.append(on)
    g = G(P, F, [slot] * len(F), [tone] * len(F))
    if box:
        lo, hi = g.bounds()
        g.boxes = [((lo + hi) / 2, np.eye(3), (hi - lo) * 0.9, slot, box, "Block")]
    return g


def block(slot, c, size, ch=0.08, R=None, top=None, tone=1.0, box=1.0):
    """a cut block; top: its +Y end times this"""
    top = (top, top) if isinstance(top, (int, float)) else top
    g = from_w(slot, W.box(size[0], size[1], size[2], min(ch, min(size) * 0.3), top), box, box)
    g = g.tone(tone)
    if R is not None:
        g = g.turn(R)
    return g.move(A(c))


def spike(slot, base, tip, r, n=4, bend=None, seg=1, flat=1.0, ref=(1, 0, 0), tone=1.0, box=0.35, tip_r=0.02):
    """a thorn, a tooth, a horn: bend pushes its middle out"""
    b, t = A(base), A(tip)
    m = (b + t) / 2 + (A(bend) if bend is not None else 0)
    seg = max(seg, 3 if bend is not None else 1)
    P, R = [], []
    for i in range(seg + 1):
        u = i / seg
        P.append((1 - u) ** 2 * b + 2 * u * (1 - u) * m + u * u * t)
        q = r * (1 - u ** 1.25) + tip_r * r * u
        R.append((q, q * flat))
    g = limb(slot, P, R, n=n, sq=0, ref=ref, cap=(0, 0), tone=tone, turn=0 if n == 4 else 0.5, box=box)
    return g


def horn(slot, pts, r0, r1=0.02, n=6, rings=0, mid=2, flat=1.0, tone=1.0, box=0.5, tip=None, sq=0):
    """a horn along points, ringed (rings: how deep its growth lines are). tip: a slot for its last third"""
    P = [A(p) for p in W.smooth([A(p) for p in pts], mid + 1)]
    m = len(P)
    R = []
    for i in range(m):
        u = i / (m - 1)
        q = r0 * (1 - u) ** 0.85 + r1
        if rings and i % 2:
            q *= 1 - rings
        R.append((q, q * flat))
    g = limb(slot, P, R, n=n, sq=sq, cap=(0, 0), tone=tone, box=box)
    if tip:
        cut = max(1, int(m * 0.66))
        g.s = [tip if i // n >= cut - 1 else s for i, s in enumerate(g.s)]
    return g


def tuft(slot, base, d, length, w, droop=0.25, thick=0.35, tone=1.0, up=(0, 1, 0)):
    """a lock of fur, a feather's shape: from base along d, drooping"""
    b, d = A(base), unit(d)
    side = np.cross(d, A(up))
    if np.linalg.norm(side) < 0.1:
        side = np.cross(d, A((0, 0, 1)))
    side = unit(side)
    nrm = np.cross(side, d)
    m = b + d * length * 0.42 + nrm * length * 0.10
    e = b + d * length - A((0, 1, 0)) * length * droop
    w2 = w / 2
    V = [b - side * w2 * 0.8, b + nrm * w * thick, b + side * w2 * 0.8, m - side * w2, m + nrm * w * thick * 0.9, m + side * w2, e]
    F = [[0, 1, 4, 3], [1, 2, 5, 4], [3, 4, 6], [4, 5, 6], [2, 0, 3, 5], [5, 3, 6]]
    g = G(V, F, [slot] * 6, [tone * 1.05, tone * 1.05, tone * 1.1, tone * 1.1, tone * 0.7, tone * 0.7])
    # (turned out)
    v = np.array(V)
    c = v.mean(0)
    vol = sum(float(np.dot(v[q[0]] - c, np.cross(v[q[i]] - c, v[q[i + 1]] - c))) for q in F for i in range(1, len(q) - 1))
    if vol < 0:
        g.f = [q[::-1] for q in g.f]
    return g


def ruff(slot, c, rx, ry, d, n, length, w, spread=0.6, axis=(0, 0, -1), a0=0, a1=360, droop=0.2, seed=1, tone=1.0, rows=1, vary=0.25):
    """fur round a neck: tufts on an oval (rx across, ry up) about c, leaning along d"""
    rng = random.Random(seed)
    ax = unit(axis)
    x = A((1, 0, 0))
    y = unit(np.cross(x, ax)) * (-1 if np.cross(x, ax)[1] < 0 else 1)
    out = []
    for q in range(rows):
        for i in range(n):
            a = math.radians(a0 + (a1 - a0) * (i + 0.5 * (q % 2)) / (n if abs(a1 - a0) >= 359 else max(1, n - 1)))
            o = x * math.cos(a) * rx + y * math.sin(a) * ry
            k = 1 + rng.uniform(-vary, vary)
            dr = unit(d) * (1 - spread) + unit(o) * spread
            out.append(tuft(slot, A(c) + o * (1 - 0.1 * q) + unit(d) * q * length * 0.45, dr, length * k, w * (1 + rng.uniform(-0.15, 0.15)), droop, tone=tone * (1 - 0.08 * (i % 2)), up=unit(o)))
    return join(out)


def band(slot, c, rx, rz, h, t=0.05, n=8, sq=0.25, R=None, tone=1.0, taper=1.0, box=0.7):
    """a belt, a cuff: round an upright limb rx across and rz deep"""
    sec = _section(n, sq)
    rings = []
    for y, k in ((-h / 2, -0.02), (-h / 2 + h * 0.12, t), (h / 2 - h * 0.12, t), (h / 2, -0.02)):
        u = 1 + (taper - 1) * (y / h + 0.5)
        rings.append([A(((rx * u + k) * a, y, (rz * u + k) * b)) for a, b in sec])
    g = _loft(slot, rings, tone=tone)
    if box:
        g.boxes = [(A((0, 0, 0)), np.eye(3), A(((rx + t) * 1.85, h, (rz + t) * 1.85)), slot, box, "Block")]
    if R is not None:
        g = g.turn(R)
    return g.move(A(c))


def lathe(slot, profile, n=8, sq=0.0, R=None, at=(0, 0, 0), sz=1.0, tone=1.0, box=1.0, turn=0.5, cap=(True, True)):
    """[(y, r)...] turned round Y"""
    sec = _section(n, sq, turn)
    g = _loft(slot, [[A((max(r, 1e-3) * a, y, max(r, 1e-3) * sz * b)) for a, b in sec] for y, r in profile], cap[0], cap[1], tone)
    if box:
        ys = [p[0] for p in profile]
        w = (max(p[1] for p in profile) + sum(p[1] for p in profile) / len(profile)) * 0.9
        g.boxes = [(A((0, (min(ys) + max(ys)) / 2, 0)), np.eye(3), A((w, max(ys) - min(ys), w * sz)), slot, box, "Block")]
    if R is not None:
        g = g.turn(R)
    return g.move(A(at))


def ring(slot, c, r, t, n=12, axis=(0, 1, 0), w=None, tone=1.0, box=0.0, arc=(0, 360), m=5):
    """a hoop: r round `axis`, t thick (w wide along the axis)"""
    R = basis(axis)
    w = w or t
    full = abs(arc[1] - arc[0]) >= 359
    pts = []
    k = n if full else n + 1
    rings = []
    for i in range(k):
        a = math.radians(arc[0] + (arc[1] - arc[0]) * i / n)
        o = A((math.cos(a), 0, math.sin(a)))
        rings.append([o * (r + t * math.cos(2 * math.pi * (j + 0.5) / m)) + UP * w * math.sin(2 * math.pi * (j + 0.5) / m) for j in range(m)])
    if full:
        V = [p for q in rings for p in q]
        F = [[i * m + j, i * m + (j + 1) % m, ((i + 1) % k) * m + (j + 1) % m, ((i + 1) % k) * m + j] for i in range(k) for j in range(m)]
        g = G(V, F, [slot] * len(F), [tone] * len(F))
        if W.normal(np.array([V[i] for i in F[0]])) @ (sum(V[i] for i in F[0]) / 4 - A((r * math.cos(math.pi / n), 0, r * math.sin(math.pi / n)))) < 0:
            g.f = [q[::-1] for q in g.f]
    else:
        g = _loft(slot, rings, tone=tone)
    g = g.turn(R).move(A(c))
    if box:
        g.boxes = []
        for i in range(8 if full else 5):
            a = math.radians(arc[0] + (arc[1] - arc[0]) * (i + 0.5) / (8 if full else 5))
            o = R @ A((math.cos(a), 0, math.sin(a)))
            td = R @ A((-math.sin(a), 0, math.cos(a)))
            L = 2 * r * math.sin(math.radians(abs(arc[1] - arc[0])) / (16 if full else 10)) * 1.1
            g.boxes.append((A(c) + o * r, basis(td, x=o), A((t * 1.7, L, w * 1.7)), slot, box, "Block"))
    return g


def plate(slot, outline, at=(0, 0, 0), u=(1, 0, 0), v=(0, 1, 0), t=0.05, bevel=0.05, rim=None, bend=0.0, edge=None, edge_w=0.06, crown=0.0, tone=1.0, box=1.0, holes=(), back=True):
    """a flat piece drawn in 2D (u to its right, v up), t thick either side of the middle, bevelled.
    bend: how far (degrees a stud of width) it curls away behind itself. edge: a slot for a raised
    border edge_w wide. crown: the middle pushed out"""
    o = [tuple(p) for p in outline]
    if W.area2(o) < 0:
        o = o[::-1]
    # (wk's plane is y, z with X out: y = p, z = q gives an out along +X when anticlockwise)
    gs = []
    if edge and not holes:
        # (a raised border round a panel sunk in it, and a plain back)
        n = len(o)
        a, b = W.inset(o, edge_w * 0.40), W.inset(o, edge_w)
        rows = [[(-t * 0.9, *p) for p in o], [(t * 0.35, *p) for p in o], [(t * 1.3, *p) for p in a], [(t * 0.65, *p) for p in b]]
        V = [A(p) for r_ in rows for p in r_]
        Fc = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(3) for i in range(n)]
        gs.append(G(V, Fc + [[3 * n + i for i in range(n)]] + ([list(range(n))[::-1]] if back else []), [edge] * (3 * n) + [slot] * (1 + bool(back)), [1.0] * (2 * n) + [0.82] * n + [1.0] * (1 + bool(back))))
    elif edge:
        inn = W.inset(o, edge_w)
        gs.append(from_w(edge, W.plate(o, min(bevel, edge_w * 0.45), t * 1.25, rim if rim is not None else t * 0.5, holes=[inn]), False))
        gs.append(from_w(slot, W.plate(W.inset(o, edge_w * 0.8), bevel, t, t * 0.3, holes=holes), False))
    else:
        gs.append(from_w(slot, W.plate(o, bevel, t, rim if rim is not None else t * 0.35, holes=holes), False))
    g = join(gs).tone(tone)
    if crown:
        xs = [p[0] for p in o]
        ys = [p[1] for p in o]
        cx, cy, wx, wy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
        g = g.warp(lambda p: (p[0] + crown * max(0, 1 - ((p[1] - cx) / wx) ** 2) * max(0.3, 1 - 0.7 * ((p[2] - cy) / wy) ** 2), p[1], p[2]))
    if bend:
        k = math.radians(bend)

        def curl(p):
            a = p[1] * k
            rr = 1 / k + p[0]
            return (rr * math.cos(a) - 1 / k, rr * math.sin(a), p[2])

        g = g.warp(curl)
    U, Vv = unit(u), unit(v)
    N = np.cross(U, Vv)
    M = np.stack([N, U, Vv], 1)
    g.boxes = []
    g = g.turn(M).move(A(at))
    if box:
        xs = [p[0] for p in o]
        ys = [p[1] for p in o]
        lo, hi = g.bounds()
        fill = abs(W.area2(o)) / max(1e-6, (max(xs) - min(xs)) * (max(ys) - min(ys)))
        k = max(0.55, min(1, fill ** 0.5))
        c = A(at) + U * (min(xs) + max(xs)) / 2 + Vv * (min(ys) + max(ys)) / 2 + N * (crown * 0.5)
        g.boxes = [(c, np.stack([U, Vv, np.cross(U, Vv)], 1), A(((max(xs) - min(xs)) * k, (max(ys) - min(ys)) * k, 2 * t + crown * 0.5)), slot, box, "Block")]
    return g


def cloth(slot, top, length, flare=0.15, rag=0.25, out=(0, 0, -1), n=None, trim=None, trim_h=0.12, seed=1, tone=1.0, thick=0.04, rows=2, box=0.8, sway=0.0):
    """a hanging panel: top is a line of points; it falls `length`, leaning out by flare a stud, its
    hem ragged (rag: a share of the length); trim: a slot for its hem"""
    rng = random.Random(seed)
    T = [A(p) for p in top]
    if n:
        T = [A(p) for p in resample(T, n)]
    m = len(T)
    c = sum(T) / m
    mid = T[m // 2]
    outs = []
    for i, p in enumerate(T):
        td = unit(T[min(i + 1, m - 1)] - T[max(i - 1, 0)])
        o = np.cross(td, UP)
        if o @ A(out) < 0:
            o = -o
        outs.append(unit(o))
    cut = [1 - rag * (0.5 + 0.5 * (-1) ** i) * rng.uniform(0.6, 1.0) if rag else 1.0 for i in range(m)]
    V, F, S, TT = [], [], [], []
    lv = [0.0]
    for r in range(1, rows + 1):
        lv.append(r / rows)
    if trim:
        lv.insert(-1, max(lv[-2] + 0.05, 1 - trim_h / max(0.01, length)))
    for u in lv:
        for i in range(m):
            L = length * cut[i] * u
            V.append(T[i] - UP * L + outs[i] * (flare * L + sway * math.sin(i * 2.1 + u * 2) * u) + outs[i] * thick / 2)
    nf = len(V)
    V += [p - outs[k % m] * thick for k, p in enumerate(V)]
    R = len(lv)
    for r in range(R - 1):
        for i in range(m - 1):
            a, b, d, e = r * m + i, r * m + i + 1, (r + 1) * m + i + 1, (r + 1) * m + i
            s = trim if trim and r == R - 2 else slot
            tn = tone * (1.0 if i % 2 else 0.88)
            F += [[a, b, d, e], [a + nf, e + nf, d + nf, b + nf]]
            S += [s, s]
            TT += [tn, tn * 0.7]
    e = (R - 1) * m
    for i in range(m - 1):
        F.append([e + i, e + i + 1, e + i + 1 + nf, e + i + nf])
        S.append(trim or slot)
        TT.append(tone * 0.8)
    for i in (0, m - 1):
        for r in range(R - 1):
            F.append([r * m + i, (r + 1) * m + i, (r + 1) * m + i + nf, r * m + i + nf])
            S.append(slot)
            TT.append(tone * 0.8)
    # (the front faces out)
    if W.normal(np.array([V[i] for i in F[0]])) @ outs[0] < 0:
        F = [q[::-1] for q in F]
    # (the sides' own turn doesn't matter: closed enough; both ways drawn)
    F += [q[::-1] for q in F[-(2 * (R - 1)) :]]
    S += S[-(2 * (R - 1)) :]
    TT += TT[-(2 * (R - 1)) :]
    g = G(V, F, S, TT)
    if box:
        w = float(np.linalg.norm(T[-1] - T[0]))
        o = unit(outs[m // 2])
        d = unit(-UP + o * flare)
        g.boxes = [((T[0] + T[-1]) / 2 * 0.5 + mid * 0.5 + d * length * 0.42, basis(-d, x=unit(T[-1] - T[0])), A((w * 0.92, length * 0.86, 0.09)), slot, box, "Block")]
    return g


def resample(P, n):
    L = [0.0]
    for a, b in zip(P[:-1], P[1:]):
        L.append(L[-1] + float(np.linalg.norm(b - a)))
    out = []
    for i in range(n):
        s = L[-1] * i / (n - 1)
        for k in range(len(P) - 1):
            if L[k + 1] >= s - 1e-9:
                out.append(P[k] + (P[k + 1] - P[k]) * (s - L[k]) / max(1e-9, L[k + 1] - L[k]))
                break
    return out


def teeth(slot, line, d, length, w, n=None, tone=1.0, alt=0.35, seed=1):
    """a row of teeth along a line, pointing d"""
    P = resample([A(p) for p in line], n or len(line))
    out = []
    for i, p in enumerate(P):
        L = length * (1 - alt * (i % 2))
        out.append(spike(slot, p, p + unit(d) * L, w, n=3, tone=tone, box=0))
    return join(out)


def gem(slot, c, w, h, d=None, n=4, low=0.4, R=None, waist=0.0, tone=1.0, box=0.6):
    g = from_w(slot, W.gem(w, h, d, n, low, waist), False).tone(tone)
    if box:
        g.boxes = [(A((0, 0, 0)), np.eye(3), A((w * 0.62, h * 0.72, (d or w) * 0.62)), slot, box, "Block")]
    if R is not None:
        g = g.turn(R)
    return g.move(A(c))


def crystals(slot, at, d, n, length, w, spread=0.5, seed=1, tip=None, k=6):
    """a cluster of cut crystals growing along d"""
    rng = random.Random(seed)
    out = []
    d = unit(d)
    s = unit(np.cross(d, A((0.3, 0.2, 1))))
    t = np.cross(d, s)
    for i in range(n):
        a = 2 * math.pi * i / max(1, n - 1) + rng.uniform(-0.4, 0.4)
        q = 0 if i == 0 else spread * rng.uniform(0.6, 1.1)
        dd = unit(d + (s * math.cos(a) + t * math.sin(a)) * q)
        L = length * (1 if i == 0 else rng.uniform(0.45, 0.78))
        ww = w * (1 if i == 0 else rng.uniform(0.6, 0.85))
        b = A(at) + (s * math.cos(a) + t * math.sin(a)) * (0 if i == 0 else w * 0.75)
        g = gem(slot, (0, L * 0.4, 0), ww, L, n=k, low=0.62, box=0.8 if i < 2 else 0.4)
        if tip:
            g = g.slot(lambda c, nn, o, L=L: tip if c[1] > L * 0.52 else o)
        out.append(g.place(b, basis(dd)))
    return join(out)


def eye(c, w, h, slant=0.0, slot="eye", d=(0, 0, -1), socket="dark", pupil=None, side=1, depth=None):
    """a glowing eye cut like a gem, in a dark socket. slant: degrees its outer end is raised"""
    dp = depth or min(w, h) * 0.7
    R = basis((0, 1, 0), z=d)
    g = G()
    if socket:
        g = g + blob(socket, (0, 0, 0.02), (w * 0.72, h * 0.78, dp * 0.5), seg=(4, 6), box=0)
    o = from_w(slot, W.gem(w * 0.8, h * 0.7, dp, 6, 0.5, h * 0.16), False)
    g = g + o.move(0, 0, -dp * 0.36)
    if pupil:
        g = g + blob(pupil, (0, 0, -dp * 0.82), (w * 0.10, h * 0.26, dp * 0.12), seg=(4, 4), box=0)
    g = g.rot("z", slant * side).turn(R).move(A(c))
    g.boxes = [(A(c) + unit(d) * dp * 0.4, R @ rotm("z", slant * side), A((w * 0.75, h * 0.6, dp * 0.6)), slot, 0.02, "Block")]
    return g


def eyes(c, w, h, slant=0, slot="eye", d=(0, 0, -1), socket="dark", pupil=None, out=0.25):
    """both: c is the right one's; out: how far it looks to its side"""
    c = A(c)
    dd = unit(A(d) + A((out, 0, 0)))
    r = eye(c, w, h, slant, slot, dd, socket, pupil, 1)
    return r + r.mirror()


def wear(g, slot, w=0.03, angle=35, least=0.18, most=40, lift=0.006, tone=1.15):
    """the bright worn edges of a hard shape, in `slot`"""
    e = W.worn(W.Geo(g.v, g.f), w=w, lift=lift, angle=angle, least=least, most=most)
    return g + from_w(slot, e, False).tone(tone)


def lerp(a, b, k):
    return A(a) + (A(b) - A(a)) * k


# ── a monster ────────────────────────────────────────────────────────────────
CULL = True


class Mon:
    """joints, in order (a parent before its child); parts[(joint, group)] = [G...]"""

    def __init__(self, id, root=(1, 2, 1), rootY=2.0, slots=None, k=1.0):
        self.id = id
        self.root, self.rootY = tuple(root), rootY
        self.joints = {}
        self.order = []
        self.pieces = []  # (joint, G, rank, phase, gear)
        self.slots = dict(slots or {})
        self.glow = {"eye", "glow", "flame", "flame2", "rune"}
        self.clear = {}  # slot -> transparency
        self.points = {}
        self.info = {}
        self.solid = set()  # (slots drawn as Metal)
        self.F = {}

    def joint(self, name, parent=None, at=(0, 0, 0), part=None):
        if name not in self.joints:
            self.order.append(name)
        self.joints[name] = {"parent": parent, "at": A(at), "part": part or name}
        return self

    def add(self, joint, g, rank=0, phase=0, gear=False, until=0):
        """rank: only from this Gate rank up (a boss's); phase=2: only once it is badly hurt;
        until=2: only before that (what breaks off then)"""
        phase = phase or (8 + until if until else 0)
        assert joint in self.joints, joint
        if g.f:
            self.pieces.append((joint, g, rank, phase, gear))
        return self

    def pair(self, joint, g, **o):
        """g on joint + "R", its mirror on joint + "L" (joint may hold a "*" where the side goes)"""
        r, l = (joint.replace("*", "R"), joint.replace("*", "L")) if "*" in joint else (joint + "R", joint + "L")
        self.add(r, g, **o)
        self.add(l, g.mirror(), **o)
        return self

    def jpair(self, joint, parent, at, part=None):
        joint = joint[:-1] if joint.endswith("*") else joint
        r, l = (joint.replace("*", "R"), joint.replace("*", "L")) if "*" in joint else (joint + "R", joint + "L")
        pr = parent.replace("*", "R") if parent else parent
        pl = parent.replace("*", "L") if parent else parent
        self.joint(r, pr, at)
        self.joint(l, pl, (-at[0], at[1], at[2]))
        return self

    def point(self, name, joint, p):
        self.points[name] = (joint, A(p))
        return self

    def tris(self):
        return sum(g.tris() for _, g, *_ in self.pieces)

    def bounds(self, rank=9, phase=0):
        lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for _, g, r, p, _ in self.pieces:
            if r <= rank and p in ((0, phase) if phase else (0, 10, 11)):
                a, b = g.bounds()
                lo, hi = np.minimum(lo, a), np.maximum(hi, b)
        return lo, hi

    def ground(self, y=0.0):
        """stood so that its lowest point is at y"""
        lo, _ = self.bounds()
        d = y - lo[1]
        self.shift(d)
        return self

    def shift(self, d):
        self.pieces = [(j, g.move(0, d, 0), r, p, e) for j, g, r, p, e in self.pieces]
        for j in self.joints.values():
            j["at"] = j["at"] + A((0, d, 0))
        self.points = {k: (j, p + A((0, d, 0))) for k, (j, p) in self.points.items()}
        self.rootY += d
        return self

    def scaled(self, k):
        self.pieces = [(j, g.scale(k), r, p, e) for j, g, r, p, e in self.pieces]
        for j in self.joints.values():
            j["at"] = j["at"] * k
        self.points = {n: (j, p * k) for n, (j, p) in self.points.items()}
        return self

    def finish(self):
        """each face its painted tone: light from above and in front, darker toward the ground and
        under things, a little grain so facets read by hand"""
        self.ground()
        B_ = [g.bounds() for _, g, _, _, e in self.pieces if not e] or [self.bounds()]
        lo, hi = np.min([b[0] for b in B_], 0), np.max([b[1] for b in B_], 0)
        lo, hi = np.round(lo, 1), np.round(hi, 0)
        H = max(0.1, hi[1] - lo[1])
        out = []
        for j, g, r, p, e in self.pieces:
            V = np.array(g.v)
            T = []
            for q, t, s in zip(g.f, g.t, g.s):
                P = V[q]
                n = W.normal(P)
                n = A((abs(n[0]) if n[0] else 0.0, n[1], n[2]))
                c = P.mean(0)
                key = (int(round(abs(c[0]) * 50)), int(round(c[1] * 50)), int(round(c[2] * 50)))
                grain = ((hash(key) >> 3) % 7) / 3 - 1
                if s in self.glow or s in self.clear:
                    T.append(float(np.clip(t * (0.86 + 0.14 * n[1] + 0.05 * grain), 0.3, 1.25)))
                    continue
                lit = 0.80 + 0.26 * float(n @ LIGHT) + 0.05 * max(0.0, n[1])
                y = (c[1] - lo[1]) / H
                lit *= 0.88 + 0.16 * min(1, y * 1.4)
                T.append(float(np.clip(t * lit * (1 + 0.045 * grain), 0.3, 1.3)))
            out.append((j, G(g.v, g.f, g.s, T, g.boxes), r, p, e))
        self.pieces = out
        if CULL:
            self.cull()
        return self

    def cull(self):
        """the faces nobody can see, gone: what lies inside another piece of the same joint. The body
        first by itself (so kinds that share it still do), then what its gear hides, if that is much"""
        import mk_paint as Q

        by = {}
        for i, (j, g, r, p, e) in enumerate(self.pieces):
            by.setdefault(j, []).append(i)

        def keep(g, ok):
            ix = [i for i, x in enumerate(ok) if x]
            return G(g.v, [g.f[i] for i in ix], [g.s[i] for i in ix], [g.t[i] for i in ix], g.boxes)

        P = [list(q) for q in self.pieces]
        solid = lambda q: q[2] == 0 and q[3] == 0  # noqa: E731
        opaque = lambda g: keep(g, [s not in self.clear for s in g.s])  # noqa: E731
        for j, ix in by.items():
            flesh = [i for i in ix if not P[i][4]]
            occ = [opaque(P[i][1]) for i in flesh if solid(P[i])]
            allocc = occ + [opaque(P[i][1]) for i in ix if P[i][4] and solid(P[i])]
            occ, allocc = [o for o in occ if o.f], [o for o in allocc if o.f]
            if occ:
                for i in flesh:
                    P[i][1] = keep(P[i][1], Q.seen(P[i][1], occ))
            if len(allocc) > len(occ):
                k = [(i, Q.seen(P[i][1], allocc)) for i in ix if P[i][1].f]
                a = sum(len(o) for i, o in k if not P[i][4])
                b = sum(int(o.sum()) for i, o in k if not P[i][4])
                for i, o in k:
                    if P[i][4] or b < 0.72 * a:
                        P[i][1] = keep(P[i][1], o)
        self.pieces = [tuple(q) for q in P]
        return self


def shade(rgb, t):
    """the colour of a slot at a tone, as Hunter/MonsterKit works it out"""
    r, g, b = (x / 255 for x in rgb)
    if t <= 1:
        k = 1 - t
        c = (r * (1 - 1.08 * k), g * (1 - 1.04 * k), b * (1 - 0.90 * k))
    else:
        k = min(1, (t - 1) * 1.15)
        c = (r + (1 - r) * k, g + (0.98 - g) * k, b + (0.92 - b) * k)
    return tuple(max(0.0, min(1.0, x)) for x in c)


def hexc(x):
    x = x.lstrip("#")
    return tuple(int(x[i:i + 2], 16) for i in (0, 2, 4))


def mul(c, k):
    return tuple(max(0, min(255, x * k)) for x in c)


def mix(a, b, k):
    return tuple(x + (y - x) * k for x, y in zip(a, b))

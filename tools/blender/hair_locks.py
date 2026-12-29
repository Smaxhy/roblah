"""
THE SCULPTED HAIR, IN CHUNKY LOCKS (BitLeveling). Every cut is a few dozen big pointed locks with a
ridge down the middle, laid over one another over a thin dark cap, painted darker at the root and
lighter along the ridge (garb/piece.py's paint), so one dye colour still reads as hair.

    tools/blender/run.sh hair_locks.py            every cut into out/hair.pickle (then garb/make.py
                                                  --pack packs them with the clothes)
    tools/blender/run.sh hair_locks.py bob braid  just those whose names start so

Each place of a cut carries its shade, how much of a dyed tip it is and whether its lock is one of the
dyed streaks (Looks.HAIR_TINTS). The first cuts are here, the rest in hair_cuts.py.

The head: 1.25 a side, its middle at 0, X right, Y up, -Z the face. Round it, phi: 270 the front, 0
its right (+X), 90 the back, 180 its left; th: degrees down from the crown. (hair.py has the head's
shape, the hairlines and the caps.) kit.py takes its hair from here too.
"""
import json
import math
import os
import re
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "garb"))
sys.modules.setdefault("hair_locks", sys.modules[__name__])
import hair as old  # noqa: E402
from geo import Mesh, V, curve, lock, tube, unit  # noqa: E402

scalp, head_n, surf = old.scalp, old.normal, old.surf
STYLES = {}
lerp = lambda a, b, t: a + (b - a) * t


def style(name):
    def deco(fn):
        STYLES["hair_" + name] = fn
        return fn

    return deco


def _even(P, n=None):
    """the path in even steps: enough for its length, no more"""
    P = np.array(P, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    n = n or int(min(10, max(4, round(d[-1] / 0.17) + 2)))
    # (closer together toward the point, where it narrows)
    ts = d[-1] * np.linspace(0, 1, n) ** 0.92
    return [tuple(np.interp(t, d, P[:, k]) for k in range(3)) for t in ts]


# WHERE A BROW SHOWS (tests/hair_fit_check: a face's mood is in its brows). The hair of these cuts lay
# over both: over one of them, or both, it is lifted this much, whatever it's made of; the rest of the
# cut stays where it was. { cut: (side: 1 the head's +X, -1 its -X, 0 both; how far up) }
CLEAR = {
    "bantu": (0, 0.07), "bowl": (0, 0.09), "braid_loops": (0, 0.07), "curly_bob": (0, 0.11), "curly_short": (0, 0.13), "front_braids": (0, 0.13),
    "layered_bob": (0, 0.09), "long_braids": (0, 0.05), "low_twins_front": (0, 0.13), "pigtails": (0, 0.13), "pony_side": (-1, 0.19),
    "pony_simple": (0, 0.07), "rope_braid": (0, 0.11), "side_braid": (1, 0.15), "side_bun": (1, 0.11), "tousled": (0, 0.09), "very_long": (0, 0.07),
    "atomic": (0, 0.07), "curly_pony": (0, 0.09), "drills": (0, 0.07), "flip_bob": (0, 0.07), "folded_tail": (0, 0.09), "half_pony_long": (0, 0.09),
    "hime": (0, 0.07), "hime_tail": (0, 0.05), "jellyfish": (0, 0.07), "locs_short": (0, 0.09), "manga": (0, 0.15), "mash": (0, 0.11),
    "messy": (1, 0.05), "pal": (0, 0.11), "pigtails_short": (0, 0.07), "pony_action": (0, 0.11), "ponytail_high": (0, 0.07), "spiky": (0, 0.07),
    "steps": (0, 0.07), "wild_mane": (0, 0.09),
}
CLEAR = {"hair_" + k: v for k, v in CLEAR.items()}
_role = None  # (the cut being made)


def ease(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def cleared(p, side, up):
    """a place of the hair, lifted off the brow: all of it from the lashes to the brow, less toward the
    hairline and the temple, none behind, above, or down past the chin (a long lock stays as long)"""
    x, y, z = p
    X = abs(x) if side == 0 else x * side
    k = ease((-0.28 - z) / 0.22) * ease((0.62 - X) / 0.16) * ease((0.62 - y) / 0.36) * ease((y + 0.60) / 0.45)
    if side != 0:
        k *= ease((X + 0.10) / 0.16)
    return V(x, y + up * k, z)


class Hair:
    def __init__(self, seed=1):
        self.clear = CLEAR.get(_role)
        self.m = Mesh()
        self.rng = np.random.RandomState(seed)
        self.count = 0

    def off(self, p):
        return cleared(p, *self.clear) if self.clear else p

    def cap(self, line="std", top=0.05, edge=0.025, k=0.84):
        c = old.Cut()
        c.cap(old.LINES[line] if isinstance(line, str) else line, top=top, edge=edge)
        m = Mesh()
        for v in c.v:
            m.vert(v)
        for f in c.f:
            m.face(tuple(f), "f", (k, 0, 0))
        self.m.add(m)

    def strand(self, pts, w, h, root=0.75, peak=0.4, point=0.9, tip=0.0, out=None, steps=3, light=1.0, twist=0.0, k0=0.70, n=None, dye=(0.5, 0.95), streak=None):
        """one lock through points in the head's space. dye: where along it dyed tips begin and are
        full; streak: it's one of the locks dyed when the hair has streaks (about one in five)"""
        P = [tuple(self.off(p)) for p in _even(curve([tuple(p) for p in pts], 5), n)]
        o = out or (lambda p: unit(V(p[0], max(p[1] - 0.05, -0.15) * 0.9, p[2])))
        m = lock(P, w, h, out=o, root=root, peak=peak, point=point, tip=tip, twist=twist)
        N = len(P)
        f = []
        self.count += 1
        s = float(self.count % 5 == 2 if streak is None else streak)

        def paint(i):
            t = min(1.0, (i // 6) / (N - 1))
            k = light * (k0 + (1.02 - k0) * min(1.0, t / 0.5))
            d = min(1.0, max(0.0, (t - dye[0]) / max(1e-6, dye[1] - dye[0])))
            return (k, k * d, k * s)

        for idx, kind, _ in m.f:
            f.append((idx, kind, [paint(i) for i in idx]))
        m.f = f
        self.m.add(m)
        return m

    def over(self, phi, th0, th1, w=0.4, h=0.12, off=(0.04, 0.10), dphi=0.0, flick=0.25, up=0.0, side=0.0, tail=0.22, j=0.0, **kw):
        """a lock lying over the scalp from th0 to th1 and off it: off how far out it stands at each
        end, flick how much its tip turns out (1) rather than on down (0), up lifts it, side swings
        it round, tail how long the tip is"""
        r = self.rng
        phi += r.uniform(-j, j) * 14
        th1 += r.uniform(-j, j) * 12
        tail *= 1 + r.uniform(-j, j) * 0.6
        flick += r.uniform(-j, j) * 0.25
        pts = []
        for t in (0.0, 0.3, 0.65, 1.0):
            pts.append(scalp(phi + dphi * t ** 1.3, th0 + (th1 - th0) * t, off[0] + (off[1] - off[0]) * t + 0.05 * math.sin(math.pi * t)))
        q, p = V(*pts[-1]), V(*pts[-2])
        n = unit(head_n(surf(q)))
        d = unit(q - p)
        s = unit(np.cross(V(0, 1, 0), n))
        t1 = unit(d * (1 - flick * 0.6) + n * flick * 0.7 + V(0, up * 0.5, 0) + s * side * 0.5)
        t2 = unit(d * (1 - flick) + n * flick + V(0, up, 0) + s * side)
        a = q + t1 * tail * 0.5
        pts += [a, a + t2 * tail * 0.6]
        return self.strand(pts, w, h, **kw)

    def comb(self, phi, th, T, w=0.32, h=0.10, off=0.08, root=0.5, start=0.35, **kw):
        """a lock drawn over the scalp from the hairline to a tie at T"""
        d0, d1 = old.dirn(phi, th), unit(V(*T))
        a = math.acos(max(-1, min(1, float(d0 @ d1))))
        pts = []
        for t in (0.0, 0.18, 0.4, 0.62, 0.82):
            d = d0 if a < 1e-3 else (d0 * math.sin((1 - t) * a) + d1 * math.sin(t * a)) / math.sin(a)
            if d[2] < -0.10 and d[1] < 0.42 and t > 0.05:  # (never across the face: over the brow, then back)
                d = V(d[0], max(d[1], min(0.42, max(d0[1], 0.26) + 0.6 * t)), d[2])
            s = surf(unit(d))
            pts.append(s + head_n(s) * (off * (start + (1 - start) * min(1, t / 0.3))))
        pts.append(V(*T))
        return self.strand(pts, w, h, root=root, peak=0.35, point=0.9, tip=0.35, k0=0.82, **kw)

    def parting(self, T, s, w=0.34, n=6, x0=0.02):
        """locks from the middle parting, over the crown and down the back, to a tie at one side"""
        T = V(*T)
        for i in range(n):
            a = math.radians(lerp(-38, 100, i / (n - 1)))
            d = unit(V(s * 0.05, math.cos(a), math.sin(a)))
            p = surf(d)
            m = surf(unit(unit(p) + unit(T) * 0.9))
            self.strand([p + head_n(p) * 0.05, p * 0.55 + m * 0.45 + head_n(m) * 0.10, m + head_n(m) * 0.10, T], w, 0.10, root=0.6, peak=0.4, tip=0.3, k0=0.82)

    def nape(self, n=7, a=18, b=162, th0=80, th1=106, w=0.30, tail=0.16, flick=0.25, j=0.4):
        self.ring(around(a, b, n), th0, th1, w=w, h=0.09, off=(0.04, 0.06), tail=tail, flick=flick, j=j)

    def ring(self, phis, th0, th1, **kw):
        for i, p in enumerate(phis):
            f = lambda x: x[i % len(x)] if isinstance(x, list) else (x(p) if callable(x) else x)
            self.over(p, f(th0), f(th1), **{k: f(v) for k, v in kw.items()})

    def fringe(self, xs, y=0.16, top=0.50, w=0.26, h=0.09, z=-0.70, lean=0.0, dip=0.0, curl=0.0, root_x=None, **kw):
        """pointed locks over the forehead: xs where their tips are, y how low; root_x: they all
        leave from there (a parting)"""
        for i, x in enumerate(xs):
            f = lambda v: v[i % len(v)] if isinstance(v, list) else v
            yy = f(y) - f(dip) * (1 - min(1, abs(x) / 0.4))
            rx = (root_x + (x - root_x) * 0.35) if root_x is not None else x * 0.62 + f(lean)
            zt = -math.sqrt(max(0.01, 0.685 ** 2 - min(0.60, abs(x)) ** 2))
            zr = -math.sqrt(max(0.01, 0.62 ** 2 - min(0.55, abs(rx)) ** 2))
            pts = [(rx * 0.8, 0.70, zr * 0.45), (rx, 0.68, zr * 0.85), (rx + (x - rx) * 0.55, 0.50, zt * 1.06), (x, (0.42 + yy) / 2, zt * 1.07), (x + f(curl), yy, zt * 1.0)]
            self.strand(pts, f(w), f(h), root=0.7, peak=0.5, **kw)

    def sides(self, y=-0.25, w=0.24, h=0.10, phi=312, x=None, curl=0.0, flick=0.05, top=30, layers=1, **kw):
        """the locks before the ears, both sides"""
        for s in (1, -1):
            for k in range(layers):
                p = phi + k * 14
                p = p if s > 0 else 540 - p
                a = scalp(p, top, 0.06)
                b = scalp(p, 62, 0.09)
                c = scalp(p, 88, 0.085)
                e = V(c[0] * 1.02 + s * flick, (c[1] + y) / 2, c[2] * 1.0 + curl)
                f = V(c[0] * 0.98 + s * flick * 1.6, y - 0.06 * k, c[2] * 0.92 + curl * 1.6)
                self.strand([a, b, c, e, f], w, h, peak=0.55, **kw)

    def fall(self, phis, y, w=0.42, h=0.12, off=0.10, top=24, flare=0.10, wave=0.0, j=0.0, back=0.0, **kw):
        """long hair: locks over the scalp that hang on down to y"""
        for i, p in enumerate(phis):
            g = lambda v: v[i % len(v)] if isinstance(v, list) else v
            yy = g(y) + self.rng.uniform(-j, j) * 0.3
            a, b, c = scalp(p, top, 0.05), scalp(p, 58, off), scalp(p, 92, off)
            n = unit(V(c[0], 0, c[2]))
            pts = [a, b, c]
            N = max(2, int(math.ceil((c[1] - yy) / 0.42)))
            for k in range(1, N + 1):
                t = k / N
                q = V(c[0], c[1] + (yy - c[1]) * t, c[2]) + n * (flare * t + (wave * math.sin(t * 7.5 + p * 0.05) if wave else 0)) + V(0, 0, back * t)
                pts.append(q)
            self.strand(pts, g(w), g(h), root=0.7, peak=0.6, point=1.6, **kw)

    def bun(self, c, r, n=7, sq=0.92, turn=0.0):
        """a coiled bun: locks wound round a ball"""
        c = V(*c)
        ax = unit(c * V(1, 0.9, 0.4))
        e1 = unit(np.cross(ax, V(0, 0, 1)))
        e2 = np.cross(ax, e1)
        for i in range(n):
            a0 = 2 * math.pi * i / n + turn
            pts = []
            for k in range(6):
                t = k / 5
                b = math.radians(12 + 142 * t)
                a = a0 + 1.5 * t
                pts.append(c + (ax * math.cos(b) * sq + (e1 * math.cos(a) + e2 * math.sin(a)) * math.sin(b)) * r)
            self.strand(pts, r * 1.05, r * 0.24, root=0.35, peak=0.45, point=1.2, tip=0.2, out=lambda p: unit(p - c), k0=0.8, n=4)
        core = tube([c - ax * r * 0.8, c - ax * r * 0.45, c, c + ax * r * 0.5, c + ax * r * 0.82], r * 0.93, 8, radii=[0.45, 0.85, 1, 0.8, 0.35])
        self.m.add(core.tint((0.62, 0.62, 0.62)))

    def tail(self, root, ctrl, w=0.34, h=0.16, n=7, spread=0.13, wave=0.0):
        """a gathered tail: locks round a middle line"""
        P = [V(*root)] + [V(*c) for c in ctrl]
        for i in range(n):
            a = 2 * math.pi * i / n
            pts = []
            for k, p in enumerate(P):
                t = k / (len(P) - 1)
                s = spread * (0.45 + 1.1 * math.sin(math.pi * min(1, t * 0.75 + 0.12)))
                if t == 1:
                    s = spread * 0.55
                pts.append(p + V(math.cos(a) * s, (0.04 if t == 1 else 0) * math.sin(a * 2), math.sin(a) * s))
            pts[-1] = pts[-1] + V(0, self.rng.uniform(-0.12, 0.10), 0)
            mid = P
            self.strand(pts, w, h, root=0.6, peak=0.4, point=1.3, out=lambda p, c=mid: unit(p - min(c, key=lambda q: np.linalg.norm(q - p)) + V(0, 0, 1e-3)), k0=0.72, n=7, dye=(0.45, 0.8))

    def band(self, c, r, axis=(0, 1, 0), w=0.05, k=0.42):
        c, ax = V(*c), unit(V(*axis))
        e1 = unit(np.cross(ax, V(0.3, 0.2, 1)))
        e2 = np.cross(ax, e1)
        self.m.add(tube([c + (e1 * math.cos(t) + e2 * math.sin(t)) * r for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)], w, 5, closed=True).tint((k, k, k)))

    def braid(self, P, w=0.30, h=0.17, n=9):
        """a plait down a path: fat lobes crossing left and right"""
        Q = [V(*p) for p in curve(P, 12)]
        d = np.cumsum([0] + [np.linalg.norm(b - a) for a, b in zip(Q, Q[1:])])
        at = lambda t: V(*[np.interp(t * d[-1], d, [q[k] for q in Q]) for k in range(3)])
        lobe = lambda t: (0.0, 1e-3) if t > 0.68 else (5.0, 6.0)  # (a plait's dyed end: whole lobes)
        for i in range(n * 2):
            t = i / (n * 2)
            s = 1 if i % 2 else -1
            k = 1 - 0.45 * t
            c0, c1, c2 = at(max(0, t - 0.02)), at(min(1, t + 0.055)), at(min(1, t + 0.13))
            ax = unit(c2 - c0)
            o = unit(np.cross(ax, V(1, 0, 0)))
            if o[2] < 0:
                o = -o
            pts = [c0 + V(s * w * 0.42 * k, 0, 0) - o * h * 0.2 * k, c1 + V(s * w * 0.40 * k, 0, 0) + o * h * 0.62 * k, c2 - V(s * w * 0.12 * k, 0, 0) + o * h * 0.50 * k]
            self.strand(pts, w * 0.86 * k, h * 0.72 * k, root=0.75, peak=0.45, point=1.5, tip=0.35, out=lambda p, o=o: o, k0=0.78, n=4, steps=2, dye=lobe(t), streak=i % 6 < 2)
            # its inner face
            pts = [p - o * h * 1.0 * k for p in pts]
            self.strand(pts, w * 0.8 * k, h * 0.5 * k, root=0.75, peak=0.45, point=1.5, tip=0.35, out=lambda p, o=o: -o, k0=0.7, n=3, steps=2, dye=lobe(t), streak=i % 6 < 2)
        self.m.add(tube([at(t) for t in np.linspace(0, 0.97, 8)], w * 0.42, 6, radii=[1, 0.6]).tint((0.5, 0.5, 0.5)))


def around(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)]


BACK = lambda n, a=-32, b=212: around(a, b, n)  # (from one temple round the back to the other)


# ── the cuts ──────────────────────────────────────────────────────────────────
@style("messy")
def _():
    """tousled and full: tufts thrown out all round, a heavy pointed fringe"""
    h = Hair(3)
    h.cap("std", 0.08, 0.03)
    h.ring(BACK(8, -28, 208), 46, 94, w=0.44, h=0.13, off=(0.05, 0.10), tail=0.24, flick=0.5, side=[0.25, -0.3, 0.2], j=0.6)
    h.ring(BACK(8, -40, 220), 22, 70, w=0.50, h=0.16, off=(0.08, 0.14), tail=0.28, flick=0.75, up=0.05, side=[0.35, -0.2, -0.4, 0.3], j=0.8)
    h.ring([285, 340, 35, 90, 145, 200, 250], 3, 48, w=0.52, h=0.16, off=(0.11, 0.18), tail=0.32, flick=0.6, up=0.10, side=[0.5, -0.4, 0.4], j=0.7)
    h.nape()
    h.fringe([-0.48, -0.26, -0.03, 0.20, 0.44], y=[0.09, 0.18, 0.13, 0.225, 0.10], w=[0.34, 0.38, 0.32], h=0.13, curl=[-0.05, 0.05, -0.04], root_x=0.08)
    h.sides(-0.22, 0.24, 0.10, phi=318, flick=0.08)
    h.sides(-0.05, 0.24, 0.10, phi=334, flick=0.12)
    return h


@style("spiky")
def _():
    """hero spikes: great wedges swept up and back off the brow, shorter ones at the sides"""
    h = Hair(5)
    h.cap("std", 0.08, 0.03)
    h.ring(BACK(9), 50, 92, w=0.36, h=0.12, off=(0.05, 0.09), tail=0.20, flick=0.35, j=0.4)
    h.nape()

    def spike(x, y, z, d, ln, w):
        r = V(x, y, z)
        d = unit(V(*d))
        bend = V(0, 0.10, 0.10)
        h.strand([r - d * 0.12, r + d * ln * 0.3, r + d * ln * 0.68 + bend * ln * 0.5, r + d * ln + bend * ln], w, w * 0.42, root=0.95, peak=0.22, point=0.75, out=lambda p, r=r: unit(V(r[0] * 0.8, 0.5, r[2] * 1.2 + 0.25) + V(0, 0, 1e-3)), k0=0.62)

    for s in (1, -1):
        # the crown's two rows, then the sides'
        spike(s * 0.17, 0.60, -0.42, (s * 0.26, 1.0, -0.12), 0.62, 0.40)
        spike(s * 0.42, 0.54, -0.28, (s * 0.72, 0.95, 0.02), 0.56, 0.40)
        spike(s * 0.20, 0.62, -0.05, (s * 0.24, 1.0, 0.30), 0.78, 0.44)
        spike(s * 0.46, 0.50, 0.10, (s * 0.80, 0.78, 0.36), 0.62, 0.42)
        spike(s * 0.22, 0.56, 0.32, (s * 0.24, 0.80, 0.80), 0.68, 0.42)
        spike(s * 0.58, 0.30, -0.10, (s * 1.0, 0.38, 0.18), 0.40, 0.34)
        spike(s * 0.52, 0.26, 0.34, (s * 0.85, 0.28, 0.72), 0.44, 0.36)
        spike(s * 0.18, 0.32, 0.58, (s * 0.24, 0.30, 1.0), 0.42, 0.38)
    spike(0.0, 0.62, -0.26, (0.05, 1.0, 0.10), 0.80, 0.42)
    spike(0.0, 0.60, 0.16, (-0.05, 0.95, 0.50), 0.80, 0.44)
    h.fringe([-0.42, -0.20, 0.03, 0.26, 0.45], y=[0.12, 0.20, 0.14, 0.21, 0.10], w=0.32, h=0.12, curl=[0.07, 0.05])
    h.sides(-0.20, 0.26, 0.11, phi=320, flick=0.06)
    return h


@style("bob")
def _():
    """a full chin-length bob, its ends in points, a straight heavy fringe"""
    h = Hair(7)
    h.cap("std", 0.08, 0.03)
    h.ring(BACK(8, -20, 200), 34, 112, w=0.44, h=0.12, off=(0.06, 0.12), tail=0.20, flick=[0.10, 0.35], side=[0.1, -0.1], j=0.25)
    h.ring(BACK(9, -34, 214), 10, 98, w=0.44, h=0.13, off=(0.08, 0.19), tail=0.30, flick=[0.40, 0.15, 0.55], j=0.3)
    h.ring([300, 350, 90, 190, 240], 2, 62, w=0.46, h=0.11, off=(0.11, 0.20), tail=0.16, flick=0.1, j=0.2)
    h.fringe([-0.46, -0.27, -0.09, 0.09, 0.27, 0.46], y=[0.09, 0.19, 0.13, 0.205, 0.17, 0.09], w=0.28, h=0.10, curl=[0.02, -0.02, 0.03])
    h.sides(-0.44, 0.30, 0.12, phi=316, flick=0.05)
    h.sides(-0.36, 0.32, 0.12, phi=334, flick=0.13)
    return h


@style("side_swept")
def _():
    """swept over from a side parting, layered and full behind"""
    h = Hair(9)
    h.cap("std", 0.08, 0.03)
    h.ring(BACK(8, -26, 206), 42, 88, w=0.42, h=0.12, off=(0.05, 0.08), tail=0.14, flick=0.4, side=-0.2, j=0.4)
    h.ring(BACK(9, -34, 214), 18, 68, w=0.46, h=0.14, off=(0.08, 0.14), tail=0.20, flick=0.55, side=[-0.35, -0.1], j=0.4)
    h.ring([340, 40, 100, 160, 210], 3, 50, w=0.44, h=0.13, off=(0.11, 0.18), tail=0.28, flick=0.4, up=0.0, side=-0.4, j=0.4)
    h.nape(7, th0=78, th1=99, tail=0.09)
    # the sweep: from a parting on its right, over the brow to its left
    for i, (x1, y1, w) in enumerate(((-0.62, 0.02, 0.30), (-0.50, 0.10, 0.32), (-0.34, 0.16, 0.32), (-0.12, 0.24, 0.30))):
        x0 = 0.30 - 0.05 * i
        zt = -math.sqrt(max(0.02, 0.70 ** 2 - x1 ** 2))
        h.strand([(x0, 0.72, -0.10 - 0.05 * i), (x0 * 0.7 + x1 * 0.05, 0.86 - 0.03 * i, -0.46), ((x0 + x1) / 2 - 0.02, 0.66 - 0.05 * i, -0.72), (x1 * 0.82, (0.50 + y1) / 2 + 0.02, zt * 1.10), (x1, y1, zt * 1.0)], w, 0.13, peak=0.5)
    for i, (x1, y1) in enumerate(((0.42, 0.24), (0.58, 0.10))):
        zt = -math.sqrt(max(0.02, 0.70 ** 2 - x1 ** 2))
        h.strand([(0.30, 0.72, -0.10), (0.40, 0.74, -0.44), (x1 * 0.95, 0.50, zt * 1.08), (x1, y1, zt)], 0.26, 0.11, peak=0.5)
    h.sides(-0.06, 0.22, 0.09, phi=324, flick=0.02)
    return h


@style("braid")
def _():
    """drawn back to a high tie, parted locks before the face, one great plait to the belt"""
    h = Hair(11)
    h.cap("pulled", 0.06, 0.03, k=0.84)
    T = V(0, 0.62, 0.40)
    for i, p in enumerate(around(-62, 242, 13)):
        th = 74 if 230 < p % 360 < 310 else (92 if p < -20 or p > 200 else 100)
        h.comb(p, th * 0.94, T, 0.36)
    # the parted front: from the middle parting, separate pointed locks falling apart to each side,
    # close to the head, the brow bare between them
    at = lambda a, r, y: (r * math.sin(math.radians(a)), y, -r * math.cos(math.radians(a)))
    for s in (-1, 1):
        for a, y, w, r in ((86, -0.55, 0.19, 0.735), (68, -0.38, 0.20, 0.775), (51, -0.18, 0.20, 0.735), (36, -0.02, 0.19, 0.775), (21, 0.17, 0.17, 0.735)):
            h.strand([(s * 0.03, 0.665, -0.02 - 0.004 * (90 - a)), at(s * (4 + a * 0.22), 0.52, 0.675), at(s * a * 0.55, 0.69, 0.56), at(s * a * 0.90, r, (0.52 + y) / 2 + 0.03), at(s * (a + 9), r + 0.025, y)], w, 0.13, root=0.7, peak=0.5, point=0.8)
    h.bun((0, 0.72, 0.46), 0.26, 6)
    h.band((0, 0.60, 0.52), 0.21, (0, 0.6, 0.8), 0.05)
    h.braid([(0, 0.64, 0.62), (0, 0.42, 0.86), (0, -0.2, 0.93), (0, -1.0, 0.86), (0, -1.9, 0.82)], 0.52, 0.27, 8)
    h.band((0, -1.90, 0.82), 0.11, (0, 1, 0), 0.05)
    h.tail((0, -1.88, 0.82), [(0, -2.1, 0.83), (0, -2.45, 0.80)], 0.16, 0.08, 5, 0.06)
    return h


@style("twin_buns")
def _():
    """parted down the middle to two great buns, long wisps framing the face"""
    h = Hair(13)
    h.cap("pulled", 0.05, 0.03, k=0.84)
    for s in (1, -1):
        B = V(s * 0.50, 0.66, 0.06)
        for p in (274, 292, 312, 334, 356, 18, 42, 66, 88):
            q = p if s > 0 else 540 - p
            th = 62 if p in (274, 292) else (80 if p == 312 else 97)
            h.comb(q, th, B, 0.34)
        h.parting(B, s)
        h.bun(B + V(s * 0.12, 0.16, 0.02), 0.31, 7)
        h.band(B + V(s * 0.01, 0.0, 0.0), 0.20, (s * 0.7, 0.7, 0), 0.045)
        # the front: a swept lock to the temple and a long curling wisp
        for x1, y1, w, c in ((0.36, 0.22, 0.30, 0.02), (0.56, 0.02, 0.28, 0.04)):
            zt = -math.sqrt(max(0.05, 0.70 ** 2 - x1 ** 2))
            h.strand([(s * 0.03, 0.70, -0.20), (s * 0.05, 0.75, -0.50), (s * x1 * 0.55, 0.58, -0.68), (s * x1, (0.44 + y1) / 2, zt * 1.07), (s * (x1 + c), y1, zt)], w, 0.11, peak=0.5)
        h.strand([(s * 0.40, 0.55, -0.48), (s * 0.56, 0.30, -0.50), (s * 0.63, 0.02, -0.42), (s * 0.60, -0.22, -0.46), (s * 0.66, -0.42, -0.40), (s * 0.62, -0.60, -0.40)], 0.19, 0.09, peak=0.45)
    return h


def _pulled(h, T, th_side=94, n=15, front=70, w=0.36):
    for p in around(-88, 268, n):
        f = 226 < p % 360 < 314
        h.comb(p, (front if f else th_side) * 0.94, T, w)


@style("ponytail_high")
def _():
    h = Hair(15)
    h.cap("pulled", 0.05, 0.03, k=0.84)
    _pulled(h, (0, 0.66, 0.36))
    h.band((0, 0.78, 0.48), 0.17, (0, 0.8, 0.6), 0.055)
    h.tail((0, 0.78, 0.46), [(0, 1.0, 0.72), (0, 0.72, 1.02), (0, 0.10, 1.10), (0, -0.60, 0.98), (0, -1.0, 0.92)], 0.34, 0.15, 8, 0.17)
    h.fringe([-0.44, -0.26, 0.0, 0.26, 0.44], y=[0.06, 0.15, 0.20, 0.15, 0.06], w=0.26, h=0.10, root_x=0.0)
    h.sides(-0.34, 0.20, 0.09, phi=316)
    return h


@style("ponytail_low")
def _():
    h = Hair(17)
    h.cap("std", 0.06, 0.03, k=0.84)
    _pulled(h, (0, -0.18, 0.66), th_side=82, front=62, n=21, w=0.40)
    h.band((0, -0.22, 0.72), 0.13, (0, 0.7, -0.7), 0.05)
    h.tail((0, -0.20, 0.70), [(0, -0.42, 0.84), (0, -0.85, 0.84), (0, -1.3, 0.80), (0, -1.6, 0.76)], 0.28, 0.13, 7, 0.12)
    for s in (-1, 1):
        for x1, y1 in ((0.36, 0.24), (0.55, -0.02)):
            zt = -math.sqrt(max(0.05, 0.70 ** 2 - x1 ** 2))
            h.strand([(s * 0.05, 0.70, -0.22), (s * 0.08, 0.77, -0.50), (s * x1 * 0.6, 0.58, -0.68), (s * x1, 0.28, zt * 1.07), (s * (x1 + 0.03), y1, zt)], 0.28, 0.12, peak=0.5)
    h.sides(-0.40, 0.20, 0.09, phi=318)
    return h


@style("twintails")
def _():
    h = Hair(19)
    h.cap("pulled", 0.05, 0.03, k=0.84)
    for s in (1, -1):
        T = V(s * 0.58, 0.46, 0.14)
        for p in (274, 292, 312, 334, 356, 18, 42, 66, 88):
            q = p if s > 0 else 540 - p
            th = 62 if p in (274, 292) else (80 if p == 312 else 97)
            h.comb(q, th, T, 0.34)
        h.parting(T, s)
        h.band(T + V(s * 0.08, 0.04, 0.02), 0.14, (s, 0.3, 0), 0.055)
        h.tail(tuple(T + V(s * 0.06, 0.03, 0.02)), [(s * 0.92, 0.50, 0.22), (s * 1.06, 0.0, 0.28), (s * 1.04, -0.7, 0.26), (s * 0.94, -1.2, 0.22)], 0.30, 0.14, 7, 0.15)
    h.fringe([-0.46, -0.28, -0.09, 0.09, 0.28, 0.46], y=[0.08, 0.19, 0.13, 0.205, 0.17, 0.08], w=0.26, h=0.10)
    h.sides(-0.36, 0.20, 0.09, phi=316)
    return h


@style("wolf")
def _():
    h = Hair(21)
    h.cap("low", 0.08, 0.03)
    h.fall([30, 58, 90, 122, 150], [-0.62, -0.80, -0.72], w=0.34, h=0.11, off=0.09, flare=0.10, j=0.3)
    h.ring(BACK(9, -34, 214), 26, 88, w=0.36, h=0.13, off=(0.08, 0.15), tail=0.30, flick=0.6, side=[0.3, -0.3], j=0.6)
    h.ring([300, 350, 40, 90, 140, 190, 240], 3, 52, w=0.42, h=0.14, off=(0.11, 0.18), tail=0.32, flick=0.45, up=0.0, side=[0.3, -0.3], j=0.6)
    h.nape(6)
    h.fringe([-0.50, -0.32, -0.13, 0.06, 0.26, 0.46], y=[0.0, 0.15, 0.11, 0.215, 0.18, 0.05], w=0.28, h=0.11, root_x=0.05)
    h.sides(-0.44, 0.24, 0.10, phi=320, flick=0.10)
    return h


@style("shaggy")
def _():
    h = Hair(23)
    h.cap("low", 0.08, 0.03)
    h.ring(BACK(9, -30, 210), 40, 112, w=0.34, h=0.11, off=(0.06, 0.12), tail=0.32, flick=0.35, side=[0.3, -0.25], j=0.7)
    h.ring(BACK(9, -38, 218), 14, 78, w=0.38, h=0.13, off=(0.09, 0.18), tail=0.34, flick=0.55, side=[-0.3, 0.3, 0.1], j=0.7)
    h.ring([290, 0, 70, 130, 200, 250], 3, 50, w=0.44, h=0.13, off=(0.12, 0.19), tail=0.30, flick=0.4, up=0.0, side=[0.5, -0.4], j=0.6)
    h.fringe([-0.50, -0.34, -0.17, 0.0, 0.17, 0.34, 0.50], y=[0.02, 0.12, 0.10, 0.15, 0.20, 0.19, 0.03], w=0.26, h=0.11, curl=[0.04, -0.05])
    h.sides(-0.46, 0.26, 0.11, phi=318, flick=0.10)
    h.sides(-0.40, 0.26, 0.11, phi=336, flick=0.14)
    return h


@style("curtain")
def _():
    h = Hair(25)
    h.cap("std", 0.08, 0.03)
    h.ring(BACK(8, -24, 204), 34, 102, w=0.38, h=0.12, off=(0.06, 0.11), tail=0.22, flick=0.25, j=0.35)
    h.ring(BACK(8, -34, 214), 6, 76, w=0.44, h=0.13, off=(0.09, 0.17), tail=0.24, flick=0.3, j=0.35)
    h.nape()
    for s in (-1, 1):
        for x1, y1, w in ((0.30, 0.20, 0.30), (0.50, 0.06, 0.32), (0.64, -0.12, 0.30), (0.70, -0.34, 0.26)):
            zt = -math.sqrt(max(0.05, 0.72 ** 2 - min(0.66, x1) ** 2))
            h.strand([(s * 0.03, 0.70, -0.12), (s * 0.06, 0.84, -0.48), (s * x1 * 0.62, 0.66, -0.70), (s * x1 * 1.0, (0.42 + y1) / 2, zt * 1.10), (s * (x1 + 0.05), y1, zt * 0.98)], w, 0.13, peak=0.5)
    return h


@style("pixie")
def _():
    h = Hair(27)
    h.cap("fade", 0.07, 0.028)
    h.ring(BACK(8, -28, 208), 46, 92, w=0.30, h=0.09, off=(0.04, 0.06), tail=0.14, flick=0.25, side=-0.2, j=0.4)
    h.ring(BACK(8, -36, 216), 16, 66, w=0.36, h=0.11, off=(0.07, 0.12), tail=0.20, flick=0.4, side=-0.3, j=0.4)
    h.ring([330, 40, 110, 180], 3, 46, w=0.44, h=0.12, off=(0.10, 0.15), tail=0.24, flick=0.35, up=0.0, side=-0.4, j=0.4)
    h.nape(7, th1=102)
    h.fringe([-0.54, -0.40, -0.24, -0.06, 0.14, 0.34, 0.50], y=[0.02, 0.10, 0.16, 0.20, 0.22, 0.20, 0.12], w=0.25, h=0.10, root_x=0.34)
    h.sides(-0.14, 0.18, 0.08, phi=322, flick=0.02)
    return h


@style("undercut")
def _():
    h = Hair(29)
    h.cap("fade", 0.02, 0.012, k=0.60)
    h.cap("top", 0.09, 0.05)
    for i, x in enumerate((-0.34, -0.17, 0.0, 0.17, 0.34)):
        for z0, ln, up in ((-0.42, 0.62, 0.30), (-0.06, 0.56, 0.24), (0.24, 0.40, 0.14)):
            y0 = 0.60 - 0.10 * abs(x)
            h.strand([(x, y0, z0), (x * 1.05 + 0.03, y0 + up * 0.8, z0 + ln * 0.18), (x * 1.1 + 0.08, y0 + up, z0 + ln * 0.55), (x * 1.12 + 0.14, y0 + up * 0.55, z0 + ln)], 0.27, 0.13, peak=0.4, out=lambda p: V(0, 1, -0.2))
    h.fringe([-0.40, -0.22, -0.02, 0.18], y=[0.12, 0.20, 0.24, 0.26], w=0.26, h=0.11, root_x=0.3)
    return h


@style("pompadour")
def _():
    h = Hair(31)
    h.cap("fade", 0.03, 0.02, k=0.72)
    h.cap("top", 0.10, 0.05)
    h.ring(BACK(9, -30, 210), 40, 86, w=0.30, h=0.09, off=(0.05, 0.05), tail=0.12, flick=0.1, j=0.2)
    for i, x in enumerate((-0.42, -0.25, -0.08, 0.09, 0.26, 0.42)):
        k = 1 - abs(x) * 0.7
        h.strand([(x * 0.92, 0.42, -0.58), (x, 0.60 + 0.12 * k, -0.76), (x, 0.80 + 0.22 * k, -0.62), (x * 0.95, 0.84 + 0.20 * k, -0.24), (x * 0.85, 0.72 + 0.10 * k, 0.20), (x * 0.8, 0.52, 0.52)], 0.28, 0.14, root=0.7, peak=0.35, point=1.4)
    return h


@style("slick")
def _():
    """combed straight back off the brow, full on top, to points at the nape"""
    h = Hair(33)
    h.cap("std", 0.07, 0.03, k=0.7)
    for i, x in enumerate(np.linspace(-0.52, 0.52, 9)):
        k = 1 - abs(x) * 0.9
        zt = -math.sqrt(max(0.05, 0.62 ** 2 - x ** 2))
        ln = -0.34 + 0.06 * (i % 2)
        h.strand([(x * 0.94, 0.33, zt * 0.98), (x, 0.56, zt * 1.02), (x, 0.70 + 0.10 * k, zt * 0.62), (x * 1.02, 0.72 + 0.09 * k, 0.05), (x * 0.98, 0.56 + 0.05 * k, 0.52), (x * 0.92, 0.16, 0.71), (x * 0.86, ln, 0.70), (x * 0.86, ln - 0.14, 0.74)], 0.27, 0.12, root=0.5, peak=0.35, point=1.5, n=9)
    for s in (1, -1):
        for th, end, y in ((56, 56, 0.10), (70, 66, -0.06), (84, 76, -0.20), (95, 86, -0.32)):
            pts = []
            for t in (0.0, 0.3, 0.6, 1.0):
                q = lerp(-26 if th > 60 else -34, end, t)
                pts.append(scalp(q if s > 0 else 180 - q, lerp(th, th + 14, t), 0.07 + 0.02 * math.sin(math.pi * t)))
            h.strand(pts + [pts[-1] + V(-s * 0.10, -0.12, 0.04)], 0.27, 0.10, root=0.4, peak=0.35, point=1.2)
    return h


@style("long_straight")
def _():
    h = Hair(35)
    h.cap("low", 0.08, 0.03)
    h.fall(around(4, 176, 7), [-1.55, -1.75, -1.62], w=0.46, h=0.13, off=0.10, flare=0.06, j=0.3)
    h.fall(around(-8, 188, 7), [-1.15, -1.35], w=0.42, h=0.13, off=0.16, top=8, flare=0.10, j=0.3)
    h.fringe([-0.46, -0.27, -0.09, 0.09, 0.27, 0.46], y=[0.07, 0.19, 0.13, 0.205, 0.17, 0.08], w=0.28, h=0.10)
    h.sides(-0.95, 0.24, 0.11, phi=318, flick=0.04)
    h.sides(-0.75, 0.26, 0.11, phi=336, flick=0.08)
    return h


@style("long_wavy")
def _():
    h = Hair(37)
    h.cap("low", 0.08, 0.03)
    h.fall(around(0, 180, 7), [-1.45, -1.70, -1.55], w=0.46, h=0.15, off=0.12, flare=0.14, wave=0.07, j=0.3)
    h.fall(around(-14, 194, 7), [-1.0, -1.25], w=0.42, h=0.15, off=0.18, top=8, flare=0.18, wave=0.08, j=0.3)
    for s in (-1, 1):
        for x1, y1 in ((0.34, 0.16), (0.54, -0.04), (0.68, -0.40)):
            zt = -math.sqrt(max(0.05, 0.72 ** 2 - x1 ** 2))
            h.strand([(s * -0.02, 0.70, -0.12), (s * 0.04, 0.82, -0.48), (s * x1 * 0.62, 0.62, -0.70), (s * x1, (0.4 + y1) / 2, zt * 1.10), (s * (x1 + 0.05), y1, zt * 0.96)], 0.30, 0.13, peak=0.5)
        h.strand([(s * 0.58, 0.30, -0.44), (s * 0.72, 0.0, -0.36), (s * 0.66, -0.4, -0.40), (s * 0.76, -0.75, -0.34), (s * 0.68, -1.05, -0.36)], 0.24, 0.11, peak=0.45)
    return h


@style("hime")
def _():
    h = Hair(39)
    h.cap("low", 0.08, 0.03)
    h.fall(around(0, 180, 8), [-1.7, -1.74], w=0.44, h=0.12, off=0.11, flare=0.04, tip=0.5)
    h.fall(around(-6, 186, 7), [-1.45, -1.5], w=0.44, h=0.12, off=0.16, top=8, flare=0.05, tip=0.5)
    h.fringe([-0.47, -0.31, -0.155, 0.0, 0.155, 0.31, 0.47], y=[0.15, 0.25, 0.255, 0.25, 0.255, 0.25, 0.15], w=0.24, h=0.10, tip=0.55, point=2.0)
    h.sides(-0.42, 0.28, 0.12, phi=318, flick=0.02, tip=0.6, point=2.2)
    return h


@style("mohawk")
def _():
    h = Hair(41)
    h.cap("fade", 0.012, 0.010, k=0.60)
    for i, (z, y, a) in enumerate(((-0.50, 0.50, -28), (-0.30, 0.62, -14), (-0.08, 0.66, -2), (0.14, 0.64, 12), (0.35, 0.54, 30), (0.52, 0.32, 52), (0.60, 0.04, 78))):
        ln = 0.62 - 0.05 * abs(i - 2)
        d = V(0, math.cos(math.radians(a)), math.sin(math.radians(a)))
        for x in (-0.09, 0.09):
            h.strand([(x, y, z), V(x * 1.4, y, z) + d * ln * 0.5, V(x * 0.4, y, z + 0.05) + d * ln], 0.30, 0.12, root=0.8, peak=0.3, out=lambda p, s=x: V(math.copysign(1, s), 0, 0))
    return h


@style("topknot")
def _():
    """drawn up to a knot, the sides shaved close"""
    h = Hair(43)
    h.cap("fade", 0.014, 0.010, k=0.60)
    h.cap("top", 0.05, 0.012, k=0.7)
    T = V(0, 0.80, 0.14)
    for i, p in enumerate(around(0, 337.5, 16)):
        th = 60 + 5 * (i % 2)
        h.comb(p, th, T, 0.27, 0.09, off=0.075, root=0.25, start=0.0)
    h.band((0, 0.80, 0.15), 0.14, (0, 1, 0.2), 0.05)
    h.bun((0, 1.0, 0.18), 0.25, 7)
    h.strand([(0.05, 1.18, 0.20), (0.16, 1.32, 0.30), (0.30, 1.30, 0.44)], 0.16, 0.07, peak=0.3)
    return h


def _under_hat(long):
    """what shows under a hat: an even fringe, the sides, the nape, all close to the head (the hat's
    rim is at y 0.24 to 0.36, 0.73 out); long: the hair falls on down the back"""

    def fn():
        h = Hair(47)
        h.cap("std", 0.012, 0.018, k=0.66)
        at = lambda a, r, y: (r * math.sin(math.radians(a)), y, -r * math.cos(math.radians(a)))  # (0: the face)
        for a in range(-39, 40, 13):
            h.strand([at(a * 0.92, 0.650, 0.38), at(a * 0.96, 0.690, 0.31), at(a, 0.715, 0.22), at(a, 0.705, 0.125)], 0.21, 0.10, root=0.9, peak=0.35, point=2.2, tip=0.72, k0=0.8, n=4)
        for s in (-1, 1):
            for a, y, w in ((54, -0.26, 0.28), (72, -0.12, 0.30), (90, -0.18, 0.32)):
                h.strand([at(s * a, 0.650, 0.38), at(s * a, 0.705, 0.26), at(s * a, 0.750, (0.2 + y) / 2), at(s * (a - 2), 0.725, y)], w, 0.11, root=0.85, peak=0.4, point=1.7, tip=0.4, k0=0.78, n=5)
        n = 9
        for i in range(n):
            a = 104 + 152 * i / (n - 1)
            if long:
                y = -1.30 - 0.16 * math.cos(math.radians((a - 180) * 1.1)) - 0.06 * (i % 2)
                h.strand([at(a, 0.650, 0.38), at(a, 0.71, 0.24), at(a, 0.765, -0.15), at(a, 0.82, -0.65), at(a, 0.85, y)], 0.36, 0.11, root=0.8, peak=0.55, point=1.8, tip=0.3, k0=0.74)
            else:
                h.strand([at(a, 0.650, 0.38), at(a, 0.71, 0.24), at(a, 0.750, -0.02), at(a, 0.720, -0.33 - 0.05 * (i % 2))], 0.34, 0.12, root=0.85, peak=0.45, point=1.6, tip=0.3, k0=0.76, n=5)
        return h

    return fn


STYLES["hair_hat"] = _under_hat(False)
STYLES["hair_hat_long"] = _under_hat(True)


def _painted(name, k=0.95):
    """(a cut of tufts and curls that keeps its older shape, painted like the rest)"""

    def fn():
        c = old.STYLES[name]()
        h = Hair(1)
        for v in c.v:
            h.m.vert(v)
        for f in c.f:
            h.m.face(tuple(f), "f", (k, k, k))
        return h

    return fn


for _name in ("hair_buzz", "hair_afro", "hair_locs"):
    STYLES[_name] = _painted(_name)


# ── the shapes of tight curls, twists and rows ────────────────────────────────
def _paint(m, k0, k1, at, dye=None, streak=0.0):
    """a mesh painted from k0 to k1 by at(p) 0..1, dyed (as tips) by dye(p) 0..1"""
    f = []
    for idx, kind, _ in m.f:
        t = []
        for i in idx:
            a = min(1.0, max(0.0, at(m.v[i])))
            k = k0 + (k1 - k0) * a
            t.append((k, k * (min(1.0, max(0.0, dye(m.v[i]))) if dye else 0.0), k * streak))
        f.append((idx, kind, t))
    m.f = f
    return m


def curl(self, c, r, sq=0.8, n=None, turn=None, nu=7):
    """a curl: a fat little coil lying on the hair round it (a ball a little pressed, off its middle)"""
    c = self.off(V(*c))
    n = unit(c * V(1, 1, 1)) if n is None else unit(V(*n))
    a = np.cross(n, V(0.3, 1, 0.2))
    a = unit(a)
    b = np.cross(n, a)
    ph = self.rng.uniform(0, 6.28) if turn is None else turn
    m = Mesh()
    rows = []
    for th, rr, up in ((0, 0.0, 1.0), (1, 0.62, 0.80), (2, 1.0, 0.12), (3, 0.72, -0.62)):
        ring = []
        for k in range(1 if rr == 0 else nu):
            t = 2 * math.pi * k / nu + ph + th * 0.45
            w = rr * (1 + 0.10 * math.cos(3 * t + ph))
            ring.append(m.vert(c + (a * math.cos(t) + b * math.sin(t)) * r * w + n * r * sq * up))
        rows.append(ring)
    for k in range(nu):
        j = (k + 1) % nu
        m.face((rows[0][0], rows[1][k], rows[1][j]), "e")
        m.face((rows[1][k], rows[2][k], rows[2][j], rows[1][j]), "f")
        m.face((rows[2][k], rows[3][k], rows[3][j], rows[2][j]), "f")
    self.count += 1
    self.m.add(_paint(m, 0.62, 1.04, lambda p: 0.5 + 0.55 * float((p - c) @ n) / r, dye=(lambda p: self.tipped(p)) if self.tipped else None, streak=float(self.count % 5 == 2)))


def curls(self, th0, th1, r, off, rows, gap=1.65, skip=None, jr=0.18, sq=0.8):
    """curls all over the scalp between two heights, as thick as a lock of `off`"""
    for i in range(rows):
        th = lerp(th0, th1, i / max(1, rows - 1))
        rad = max(0.02, math.sin(math.radians(min(th, 178 - th)))) * (0.66 + off)
        n = max(1, int(round(2 * math.pi * rad / (r * gap))))
        for k in range(n):
            phi = 360.0 * (k + 0.5 * (i % 2)) / n + self.rng.uniform(-5, 5)
            if skip and skip(phi % 360, th):
                continue
            p = scalp(phi, th + self.rng.uniform(-3, 3), off)
            self.curl(p, r * (1 + self.rng.uniform(-jr, jr)), sq, head_n(surf(unit(p))))


def puff(self, c, r, k=0.42, sq=0.8):
    """a ball of tight curls"""
    c = V(*c)
    g = math.pi * (3 - math.sqrt(5))
    n = int(7.5 / k ** 2 * 0.55)
    core = Mesh()
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        q = math.sqrt(1 - y * y)
        d = V(q * math.cos(g * i), y, q * math.sin(g * i))
        self.curl(c + d * r * (1 - k * 0.45), r * k * (1 + self.rng.uniform(-0.12, 0.12)), sq, d)


def loc(self, pts, r=0.075, knots=None, tip=0.6, n=5, dye=(0.6, 0.75), bead=None):
    """a rope of hair: a loc, a twist, a thin plait (its lobes) down through points"""
    P = [self.off(V(*p)) for p in curve([tuple(p) for p in pts], 5)]
    d = np.cumsum([0] + [np.linalg.norm(b - a) for a, b in zip(P, P[1:])])
    knots = max(4, round(knots * 0.75)) if knots else max(4, int(d[-1] / (r * 3.0)))
    N = knots * 2 + 1
    Q = [V(*[np.interp(t * d[-1], d, [q[k] for q in P]) for k in range(3)]) for t in np.linspace(0, 1, N)]
    radii = [(1.0 if i % 2 else 0.74) * (1 - (1 - tip) * (i / (N - 1)) ** 2) for i in range(N)]
    m = tube(Q, r, n, radii=radii)
    self.count += 1
    at = lambda i: min(1.0, (i // n) / (N - 1))
    s = float(self.count % 5 == 2)
    f = []
    for idx, kind, _ in m.f:
        t = []
        for i in idx:
            u = at(i)
            k = (0.72 + 0.3 * min(1, u / 0.4)) * (1.0 if (i // n) % 2 else 0.80)
            t.append((k, k * float(u > dye[0] - 1e-6), k * s))
        f.append((idx, kind, t))
    m.f = f
    self.m.add(m)


def row(self, phis, ths, r=0.07, off=0.035, end=None, **kw):
    """a cornrow: a loc along the scalp through (phi, th) pairs, then on down through `end`"""
    pts = [scalp(p, t, off) for p, t in zip(phis, ths)]
    self.loc([tuple(p) for p in pts] + list(end or []), r, **kw)


def ringlet(self, pts, r=0.12, turns=4, w=0.62, taper=0.7, n=5):
    """a corkscrew curl hanging through points"""
    P = [self.off(V(*p)) for p in curve([tuple(p) for p in pts], 6)]
    d = np.cumsum([0] + [np.linalg.norm(b - a) for a, b in zip(P, P[1:])])
    N = int(turns * 7)
    Q = []
    for i in range(N + 1):
        t = i / N
        c = V(*[np.interp(t * d[-1], d, [q[k] for q in P]) for k in range(3)])
        a = 2 * math.pi * turns * t
        k = r * (1 - w * 0.5) * (1 - (1 - taper) * t) * min(1, t * 6 + 0.25)
        Q.append(c + V(math.cos(a) * k, 0, math.sin(a) * k))
    m = tube(Q, r * w, n, radii=[0.7, 1, 1, 0.9, 0.55])
    self.count += 1
    y0, y1 = Q[0][1], Q[-1][1]
    self.m.add(_paint(m, 0.74, 1.03, lambda p: 0.35 + float(np.linalg.norm(p - min(P, key=lambda q: np.linalg.norm(q - p)))) / (r * 2), dye=lambda p: ((y0 - p[1]) / (y0 - y1 + 1e-6) - 0.55) / 0.2, streak=float(self.count % 5 == 2)))


for _f in (curl, curls, puff, loc, row, ringlet):
    setattr(Hair, _f.__name__, _f)
Hair.tipped = None

import hair_cuts  # noqa: E402,F401  (the rest of the cuts: they add themselves to STYLES)


# ── into the clothes' pack ────────────────────────────────────────────────────
CACHE = os.path.join(HERE, "out", "hair.pickle")


def shape(role):
    """a cut, modelled: its locks, before they're shaded"""
    global _role
    _role = role
    try:
        return STYLES[role]()
    finally:
        _role = None


def model(role):
    """-> a cut's places (n x 3, in the head's space), its paint (u8 x 3: how light; how much of a dyed
    tip it is; whether it's one of the dyed streaks), its triangles, and how far out it stands over the
    ears. No normals: Hunter/Garb works them out from the shape (creases stay sharp)."""
    import piece as pc

    h = shape(role)
    p = pc.Piece(role, "head", role, None, None, True)
    for i, (idx, kind, tint) in enumerate(h.m.f):
        if not isinstance(tint, list):  # (a cap, a tie: never dyed)
            h.m.f[i] = (idx, kind, (float(np.mean(tint)) if isinstance(tint, (tuple, list, np.ndarray)) and tint[1] else float(tint[0]) if isinstance(tint, (tuple, np.ndarray)) else 1.0 if tint is None else float(tint), 0.0, 0.0))
    p.add(h.m, "main", 0.92, 1.03)
    P, N, C, T = pc.finish(p, pc.bvh_of([p], "head"))["main"]
    C = C.astype(float)
    lit = np.maximum(C[:, 0], 1)
    tip = np.where(C[:, 1] <= 6, 0, C[:, 1] / lit)
    stk = np.where(C[:, 2] <= 6, 0, C[:, 2] / lit)
    # one of each place (its paint the mean of what met there), on a grid of 4096
    lo, hi = P.min(0), P.max(0)
    size, mid = np.maximum(hi - lo, 1e-3), (hi + lo) / 2
    q = np.clip(np.round(((P - mid) / size + 0.5) * 4095), 0, 4095).astype(np.int64)
    k, inv = np.unique(q[:, 0] * (1 << 24) + q[:, 1] * (1 << 12) + q[:, 2], return_inverse=True)
    inv = inv.reshape(-1)
    n = np.bincount(inv).astype(float)
    mean = lambda x: np.bincount(inv, x) / n
    g = np.column_stack([k >> 24, (k >> 12) & 4095, k & 4095])
    paint = np.column_stack([np.round(mean(lit) / 4) * 4, np.round(np.clip(mean(tip), 0, 1) * 15) * 17, np.round(np.clip(mean(stk), 0, 1)) * 255]).clip(0, 255).astype(np.uint8)
    F = inv[T]
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    # (over the ears: how far out it stands there, for what hangs from them)
    near = (np.abs(P[:, 1]) < 0.22) & (np.abs(P[:, 2]) < 0.24)
    ear = float(np.percentile(np.abs(P[near, 0]), 90)) if near.sum() > 6 else 0.62
    return {"g": g, "paint": paint, "tri": F, "mid": mid, "size": size, "ear": max(0.62, ear), "long": bool(lo[1] < -0.95)}


def places(e):
    return (e["g"] / 4095.0 - 0.5) * e["size"] + e["mid"]


def _one(role):
    e = model(role)
    print("%-26s %5d triangles %5d places  %.2f x %.2f x %.2f  ear %.2f%s" % (role, len(e["tri"]), len(e["g"]), *e["size"], e["ear"], "  long" if e["long"] else ""), flush=True)
    return role, e


def make(want=None):
    """the cuts (all, or those whose names start so) into out/hair.pickle, which garb/make.py packs"""
    import pickle
    import multiprocessing as mp

    out = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    todo = [r for r in STYLES if not want or r not in out or any(r[5:].startswith(w) for w in want)]
    with mp.get_context("fork").Pool(3) as pool:
        out.update(dict(pool.imap_unordered(_one, todo, chunksize=2)))
    out = {r: out[r] for r in STYLES}
    pickle.dump(out, open(CACHE, "wb"))
    print("%d cuts, %d triangles in all" % (len(out), sum(len(e["tri"]) for e in out.values())))
    return out


if __name__ == "__main__":
    sys.modules["hair_locks"] = sys.modules["__main__"]
    make([a for a in sys.argv[1:] if not a.startswith("-")])

"""
FIT SOLIDS (BitLeveling). Any mesh as a short list of Roblox's own shapes: blocks, balls (drawn out long
too), rods, wedges and corner wedges. It is what stands there where a place may not build meshes, while a
mesh is still coming, and far off. Nothing is made by hand: every lump of the mesh (a skull, a claw, one
plate of a coat) gets the shape that fills it best, and is cut in two where one shape is too poor.

IN PYTHON
    import fit_solids as FS
    L = FS.fit(v, t, paint, palette, most=60)
        v        (n, 3) corners in studs
        t        (m, 3) triangles, counted from 0, all turned the same way
        paint    a palette number for every triangle (left out: 0)
        palette  [FS.ink((r, g, b), look="", clear=0.0, keep=False), ...]
                 look   "" | "glow" | "clear" | "metal" | "wood" | "stone" | "cloth"
                 keep   eyes, teeth, a blade's edge: never dropped, however few are taken
        group    a number (0-255) for every triangle: what it hangs on (a joint, a section)
        tone     a brightness (1 = as painted) for every triangle; with it a solid keeps its paint's number
        most     no more solids than this; the list is in order, what counts most first
        views    [(direction, weight)] it is looked at from (left out: from all round)
        hard     0 for a body, 0.3 for a blade or a building: how much rather blocks and wedges than balls
    FS.write(path, {name: L, ...}, palette=None)     a Luau module for shared/Hunter/Solids
    FS.encode(L, palette=None) -> bytes              one list, to put in a pack of your own
    FS.draw(L, palette) -> [(corners, faces, colours, _, material)]     for mk_paint (pictures)

FROM A SHELL
    python fit_solids.py in.json out.luau [most]
        in.json  { name: { "v": [[x,y,z],..], "t": [[a,b,c],..], "paint": [..], "palette": [[r,g,b,look,clear,keep],..], "group": [..], "most": n, "hard": 0.3 }, .. }
    lune run tools/blender/fit_dump.luau WeaponPack in.json     writes such a file from a pack's meshes
"""
import ctypes
import json
import os
import struct
import subprocess
import sys
import tempfile

import numpy as np

SHAPES = ("Block", "Ball", "Cylinder", "Wedge", "CornerWedge")
LOOKS = ("", "glow", "clear", "metal", "wood", "stone", "cloth")
G = 34  # (cells across a lump, to tell its inside)


_C = None
_D, _F, _I = ctypes.POINTER(ctypes.c_double), ctypes.POINTER(ctypes.c_float), ctypes.POINTER(ctypes.c_int)


def lib():
    """fit_solids.c, built on first use beside the temporary files"""
    global _C
    if _C is None:
        src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fit_solids.c")
        so = os.path.join(tempfile.gettempdir(), "fit_solids_%d.so" % int(os.path.getmtime(src)))
        if not os.path.exists(so):
            t = "%s.%d" % (so, os.getpid())
            subprocess.check_call(["cc", "-O2", "-shared", "-fPIC", "-o", t, src, "-lm"])
            os.replace(t, so)
        _C = ctypes.CDLL(so)
    return _C


def ink(rgb, look="", clear=0.0, keep=False):
    return (tuple(int(x) for x in rgb), look, float(clear), bool(keep))


# ── the shapes, tried on points round a box of half size 1 ───────────────────
_r = np.random.default_rng(11)
_q = (np.arange(72)[:, None] * np.array([0.8191725134, 0.6710436067, 0.5497004779]) + 0.37) % 1.0 * 1.16
U = np.concatenate([_q * s for s in np.array(np.meshgrid((1, -1), (1, -1), (1, -1))).reshape(3, -1).T])
E3 = np.eye(3)


def cross(a, b):
    """(np.cross takes five times as long over a handful)"""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    if a.ndim == b.ndim == 1:
        (x, y, z), (u, v, w) = a.tolist(), b.tolist()
        return np.array([y * w - z * v, z * u - x * w, x * v - y * u])
    x, y, z, u, v, w = a[..., 0], a[..., 1], a[..., 2], b[..., 0], b[..., 1], b[..., 2]
    return np.stack([y * w - z * v, z * u - x * w, x * v - y * u], -1)


def _unit_shapes():
    """(name, mask over U, turn, size over the box's size, prior): every shape that doesn't depend on proportions"""
    out = []
    for k in (0.9, 1.0):
        out.append(("Block", (np.abs(U) <= k).all(1), E3, np.full(3, k), 1.0))
    for k in (1.0, 1.08, 1.15):
        out.append(("Ball", (U**2).sum(1) <= k * k, E3, np.full(3, k), 1.0))
    box = (np.abs(U) <= 1).all(1)
    for a in range(3):
        b, d = (a + 1) % 3, (a + 2) % 3
        for sb in (1, -1):
            for sd in (1, -1):
                # Roblox's wedge: low at the front (-Z), its full height at the back (+Z)
                y, z = E3[b] * sb, E3[d] * sd
                T = np.stack([cross(y, z), y, z], 1)
                out.append(("Wedge", box & (U[:, b] * sb <= U[:, d] * sd), T, np.abs(T).T @ np.ones(3), 0.98))
    for a in range(3):
        for sa in (1, -1):
            y = E3[a] * sa
            for q in range(4):
                x = [E3[(a + 1) % 3], E3[(a + 2) % 3], -E3[(a + 1) % 3], -E3[(a + 2) % 3]][q]
                z = cross(x, y)
                # Roblox's corner wedge: a square foot, its tip over the corner (+X, -Z)
                X, Y, Z = U @ x, U @ y, U @ z
                out.append(("CornerWedge", box & (X >= Y) & (Z <= -Y), np.stack([x, y, z], 1), np.ones(3), 0.93))
    return out


UNIT = _unit_shapes()
U = np.ascontiguousarray(U, np.float64)
MASKS = np.ascontiguousarray([u[1] for u in UNIT], np.uint8)
PRIOR = np.array([u[4] for u in UNIT])
KINDS = [(min(i), max(i) + 1) for i in ([k for k, u in enumerate(UNIT) if u[0] == n] for n in ("Block", "Ball", "Wedge", "CornerWedge"))]


TURN = [np.stack([E3[a], E3[(a + 1) % 3], E3[(a + 2) % 3]], 1) for a in range(3)]


def unit(v):
    n = float(np.linalg.norm(v))
    return np.asarray(v, float) / n if n > 1e-12 else np.array([0.0, 1.0, 0.0])


def turned(a, b):
    """the smallest turn that takes direction a to b"""
    a, b = unit(a), unit(b)
    v, c = cross(a, b), float(a @ b)
    if c < -0.999999:
        p = unit(cross(a, (1, 0, 0) if abs(a[0]) < 0.9 else (0, 1, 0)))
        return 2 * np.outer(p, p) - E3
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return E3 + K + K @ K / (1 + c)


def axes(S, w):
    """the three ways these points are spread, the longest first (as rows)"""
    q = S - (S * w[:, None]).sum(0) / w.sum()
    a = np.linalg.eigh((q * w[:, None]).T @ q)[1].T[::-1].copy()
    if np.linalg.det(a) < 0:
        a[2] = -a[2]
    return a


# ── a lump ───────────────────────────────────────────────────────────────────
class Lump:
    """one connected piece of the mesh: its corners, edges, points strewn over its skin, and its inside"""

    def __init__(self, P, T, tid):
        self.P, self.T, self.tid = P, T, tid
        a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
        n = cross(b - a, c - a)
        self.area = np.linalg.norm(n, axis=1) / 2
        self.n = n / np.maximum(2 * self.area[:, None], 1e-12)
        self.all = float(self.area.sum())
        # (points over the skin, each worth as much of it)
        k = np.maximum(1, np.minimum(24, np.ceil(self.area / max(self.all, 1e-12) * 420))).astype(int)
        own = np.repeat(np.arange(len(T)), k)
        i = np.concatenate([np.arange(x) for x in k])
        r1, r2 = (i * 0.7548776662 + 0.31) % 1.0, (i * 0.5698402910 + 0.17) % 1.0
        f = r1 + r2 > 1
        r1, r2 = np.where(f, 1 - r1, r1), np.where(f, 1 - r2, r2)
        self.S = a[own] + (b - a)[own] * r1[:, None] + (c - a)[own] * r2[:, None]
        self.sown, self.sw = own, (self.area / k)[own]
        E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
        E = np.unique(np.sort(E, 1), axis=0)
        self.E = P[E]  # (k, 2, 3)
        self._grid()

    def _caps(self):
        """triangles over its holes (a sleeve without ends), so that it has an inside"""
        T = self.T
        E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
        have = set(map(tuple, E.tolist()))
        go = {}
        for a, b in E.tolist():
            if (b, a) not in have:
                go.setdefault(b, []).append(a)
        out = []
        while go:
            a = next(iter(go))
            loop, x = [], a
            while x in go:
                loop.append(x)
                y = go[x].pop()
                if not go[x]:
                    del go[x]
                x = y
                if x == a or len(loop) > 4000:
                    break
            if len(loop) > 2:
                out.append(loop)
        return out

    def _grid(self):
        P, T = self.P, self.T
        ax = axes(self.S, self.sw)
        q = P @ ax.T
        lo, hi = q.min(0), q.max(0)
        d = np.maximum(hi - lo, 1e-6)
        self.ax, self.lo, self.cell = ax, lo, d / G
        g = (q - lo) / d * G
        tri = [g[t] for t in T]
        for loop in self._caps():
            m = g[loop].mean(0)
            tri += [np.array([g[a], g[b], m]) for a, b in zip(loop, loop[1:] + loop[:1])]
        diff = np.zeros((G, G, G + 1), np.float32)
        tri = np.ascontiguousarray(np.array(tri).reshape(-1, 9), np.float64)
        lib().through(len(tri), tri.ctypes.data_as(_D), G, diff.ctypes.data_as(_F))
        hit = np.abs(diff).sum(2) > 0
        bad = hit & (np.abs(diff.sum(2)) > 0.5)
        self.solid = np.abs(np.cumsum(diff, 2)[:, :, :G]) > 0.5
        self.leak = float(bad.sum() / max(1, hit.sum()))
        if self.leak > 0.06:
            # (turned this way and that: a cell is inside if there is something on both sides of it, each way)
            occ = np.cumsum(np.abs(diff), 2)
            self.solid = (occ[:, :, :G] > 0) & (occ[:, :, :G] < occ[:, :, G:])
        self.solid = np.ascontiguousarray(self.solid, np.uint8)
        self.ax, self.lo, self.cell = (np.ascontiguousarray(x, np.float64) for x in (self.ax, self.lo, self.cell))
        self.volume = float(self.solid.sum() * np.prod(self.cell))
        # (a sheet, rolled or draped: its inside is nothing to fill)
        self.open = self.solid.sum() < 12 or self.volume < 0.02 * self.all / 2 * float(np.sort(d)[1])


class Cell:
    """a lump, or one side of it after cuts: its best shape"""

    def __init__(self, lump, cuts=(), hint=None):
        self.lump, self.cuts = lump, cuts
        on = np.ones(len(lump.S), bool)
        E = lump.E
        for n, d in cuts:  # (what lies on the side where n . p <= d)
            on &= lump.S @ n <= d
            h = E @ n - d
            E = E[(h <= 0).any(1)]
            h = E @ n - d
            x = (h > 0).any(1)
            if x.any():
                F = E[x].copy()
                hh = h[x]
                s = hh[:, 0] / (hh[:, 0] - hh[:, 1])
                cut = F[:, 0] + (F[:, 1] - F[:, 0]) * s[:, None]
                out0 = hh[:, 0] > 0
                F[out0, 0] = cut[out0]
                F[~out0, 1] = cut[~out0]
                E = np.concatenate([E[~x], F])
        self.on = on
        self.pts = E.reshape(-1, 3)
        self.area = float(lump.sw[on].sum())
        self.best, self.tries = None, []
        if len(self.pts) < 3 or self.area <= 0:
            return
        self.fit(hint)
        if self.best is not None:  # (a sliver nothing fits: as if it were empty)
            self.E = (1 - min(1, self.best[0])) * self.area

    def few(self, n=11):
        """the likeliest shapes, some of every kind"""
        out, had = [], {}
        for q in sorted(self.tries, key=lambda q: -q[0]):
            had[q[1]] = had.get(q[1], 0) + 1
            if had[q[1]] <= {"Block": 2, "Ball": 2, "Cylinder": 2, "Wedge": 3, "CornerWedge": 4}[q[1]] and q[0] > 0.4 * self.best[0]:
                out.append(q)
        return out[:n]

    def frames(self, hint):
        L, out = self.lump, []
        S, w = L.S[self.on], L.sw[self.on]
        ax = axes(S, w)
        out.append(ax.T)
        # the widest flat side, and the tightest box standing on it; and the tightest about its longest axis
        tri = np.unique(L.sown[self.on])
        ways = [ax[0]]
        if len(tri):
            N, A = L.n[tri], L.area[tri]
            best, bw = None, 0
            for i in np.argsort(-A)[:6]:
                k = float(A[np.abs(N @ N[i]) > 0.995].sum())
                if k > bw * 1.02:
                    best, bw = N[i], k
            if best is not None and bw > 0.2 * A.sum():  # (only what is flat somewhere)
                ways.insert(0, best)
        E = self.pts.reshape(-1, 2, 3)
        d = E[:, 1] - E[:, 0]
        ln = np.linalg.norm(d, axis=1)
        d = d[np.argsort(-ln)[:16]]
        for n in ways:
            n = unit(n)
            u0 = unit(cross(n, (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0)))
            v0 = cross(n, u0)
            x, y = self.pts @ u0, self.pts @ v0
            du, dv = d @ u0, d @ v0
            A = np.append(np.arctan2(dv, du)[du * du + dv * dv > 0.09 * (d * d).sum(1)], 0.0) % (np.pi / 2)
            cs, sn = np.cos(A)[:, None], np.sin(A)[:, None]
            a, b = x * cs + y * sn, -x * sn + y * cs
            s = np.ptp(a, 1) * np.ptp(b, 1)
            k = int(np.argmin(s))
            u = u0 * np.cos(A[k]) + v0 * np.sin(A[k])
            out.append(np.stack([u, cross(n, u), n], 1))
        if hint is not None:
            out.append(hint)
        keep = []
        for R in out:
            if not any((np.abs(np.abs(R.T @ Q).max(0) - 1) < 1e-4).all() for Q in keep):
                keep.append(R)
        return keep

    def fit(self, hint):
        L = self.lump
        if L.open:
            return self.sheet(hint)
        FR = self.frames(hint)
        R = np.array(FR)
        q = np.einsum("pi,fik->fpk", self.pts, R)
        lo, hi = q.min(1), q.max(1)
        cuts = np.array([(*n, d) for n, d in self.cuts], np.float64).reshape(-1, 4)
        nm = len(UNIT)
        S, n = np.empty((len(FR), nm + 15)), np.empty(len(FR), np.int32)
        R, lo, hi, cuts = (np.ascontiguousarray(x, np.float64) for x in (R, lo, hi, cuts))
        U8 = ctypes.POINTER(ctypes.c_ubyte)
        side = (L.solid.ctypes.data_as(U8), G, L.ax.ctypes.data_as(_D), L.lo.ctypes.data_as(_D), L.cell.ctypes.data_as(_D), len(cuts), cuts.ctypes.data_as(_D))
        lib().tries(len(U), U.ctypes.data_as(_D), len(FR), R.ctypes.data_as(_D), lo.ctypes.data_as(_D), hi.ctypes.data_as(_D), *side, nm, MASKS.ctypes.data_as(U8), S.ctypes.data_as(_D), n.ctypes.data_as(_I))
        half = np.maximum((hi - lo) / 2, 1e-4)
        mid = np.einsum("fik,fk->fi", R, (hi + lo) / 2)
        if n.max() < 6:
            return self.take(0.4, "Block", mid[0], R[0], 2 * half[0])
        S[:, :nm] *= PRIOR
        S[:, nm : nm + 9] *= 1.01
        for (a, b), most in [*zip(KINDS, (2, 2, 3, 3)), ((nm, nm + 9), 2)]:
            x = S[:, a:b].ravel()
            for i in np.argsort(-x)[:most]:
                if x[i] <= 0:
                    break
                f, k = divmod(int(i), b - a)
                if a == nm:
                    k, r = divmod(k, 3)
                    d = np.sqrt(half[f][(k + 1) % 3] * half[f][(k + 2) % 3]) * (0.94, 1.0, 1.06)[r]
                    self.take(x[i], "Cylinder", mid[f], R[f] @ TURN[k], 2 * np.array([half[f][k], d, d]))
                else:
                    name, _, T, z, _ = UNIT[a + k]
                    self.take(x[i], name, mid[f], R[f] @ T, 2 * half[f] * z if name in ("Block", "Ball") else 2 * np.abs(T).T @ half[f])
        # a claw, a thorn, a tooth: a corner wedge leaned so that its tip is over its foot's middle
        if S[:, nm + 9 :].any():
            lib().fills.restype = ctypes.c_double
            for f, i in np.argwhere(S[:, nm + 9 :] > 0)[:6]:
                a, e = divmod(int(i), 2)
                way = R[f][:, a] * (-1 if e else 1)
                h = 2 * half[f][a]
                w = min(np.sqrt(half[f][(a + 1) % 3] * half[f][(a + 2) % 3]) * 1.7, h * 0.6)
                y = np.sqrt(h * h - w * w / 2)
                Q = np.ascontiguousarray(turned((w / 2, y, -w / 2), way))
                at = np.ascontiguousarray(mid[f] - way * half[f][a] + Q[:, 1] * y / 2)
                h2 = np.array([w / 2, y / 2, w / 2])
                x = lib().fills(len(U), U.ctypes.data_as(_D), R[f : f + 1].ctypes.data_as(_D), lo[f : f + 1].ctypes.data_as(_D), hi[f : f + 1].ctypes.data_as(_D), *side, 4, at.ctypes.data_as(_D), Q.ctypes.data_as(_D), h2.ctypes.data_as(_D))
                self.take(x * 1.3, "CornerWedge", at, Q, 2 * h2)

    def sheet(self, hint):
        """cloth, a wing, paper: a thin plate, or half of one cut across its corners"""
        L = self.lump
        S = L.S[self.on]
        for R in self.frames(None):
            q = self.pts @ R
            o = np.argsort(-np.ptp(q, 0))
            R = R[:, o]
            if np.linalg.det(R) < 0:
                R[:, 2] = -R[:, 2]
            q = self.pts @ R
            lo, hi = q.min(0), q.max(0)
            half = np.maximum((hi - lo) / 2, 1e-4)
            c = R @ ((lo + hi) / 2)
            n = 14
            g = np.clip(((S @ R - lo) / np.maximum(hi - lo, 1e-6))[:, :2] * n, 0, n - 1e-6).astype(int)
            occ = np.zeros((n, n), bool)
            occ[g[:, 0], g[:, 1]] = True
            # (the skin's points are few: what lies between two of them counts)
            pad = np.pad(occ, 1)
            near = sum(np.roll(np.roll(pad, i, 0), j, 1).astype(int) for i in (-1, 0, 1) for j in (-1, 0, 1))[1:-1, 1:-1]
            occ = occ | (near >= 4)
            x = (np.arange(n) + 0.5) / n * 2 - 1
            X, Y = np.meshgrid(x, x, indexing="ij")
            flat = max(0.25, 1 - 0.8 * half[2] / max(half[1], 1e-6))
            m = occ.sum()
            thick = max(2 * half[2] * 0.6, 0.06 * half[1], 0.02)
            if half[1] > 0.7 * half[0]:
                r = (half[0] * half[1]) ** 0.5
                t = (X * half[0]) ** 2 + (Y * half[1]) ** 2 <= r * r
                self.take((occ & t).sum() / max(1, (occ | t).sum()) * flat * 1.02, "Cylinder", c, R @ np.stack([E3[2], E3[0], E3[1]], 1), np.array([thick, 2 * r, 2 * r]))
            self.take(m / occ.size * flat, "Block", c, R, np.array([2 * half[0], 2 * half[1], thick]))
            for sx in (1, -1):
                for sy in (1, -1):
                    t = Y * sy <= X * sx
                    y, z = E3[1] * sy, E3[0] * sx
                    self.take((occ & t).sum() / max(1, (occ | t).sum()) * flat, "Wedge", c, R @ np.stack([cross(y, z), y, z], 1), np.array([thick, 2 * half[1], 2 * half[0]]))

    def take(self, s, shape, c, R, z):
        q = (float(s), shape, np.asarray(c, float), np.asarray(R, float), np.maximum(np.asarray(z, float), 1e-4))
        self.tries.append(q)
        if self.best is None or s > self.best[0]:
            self.best = q

    def splits(self, most=3):
        """the likeliest cuts in two: [(what is still wrong then, one side, the other)]"""
        if self.best is None:
            return []
        R = self.frames(None)[0] if self.best[1] == "CornerWedge" else self.best[3]
        q = self.pts @ R
        lo, hi = q.min(0), q.max(0)
        d = hi - lo
        o = np.argsort(-d)
        tries = [(o[0], f) for f in (0.2, 0.35, 0.5, 0.65, 0.8)] + [(o[1], f) for f in (0.33, 0.5, 0.67)]
        if d[o[2]] > 0.4 * d[o[0]]:
            tries += [(o[2], 0.5)]
        out = []
        for a, f in tries:
            n = R[:, a]
            at = lo[a] + d[a] * f
            A = Cell(self.lump, self.cuts + ((n, at),), R)
            B = Cell(self.lump, self.cuts + ((-n, -at),), R)
            if A.best is not None and B.best is not None:
                out.append((A.E + B.E, A, B))
        out.sort(key=lambda x: x[0])
        return out[:most]


# ── the whole mesh ───────────────────────────────────────────────────────────
ROUND = [((x, y, z), 1.0) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if abs(x) + abs(y) + abs(z) in (1, 3)]


class Eyes:
    """the sides it is looked at from"""

    def __init__(self, views):
        self.w = np.ascontiguousarray([w for _, w in views], np.float64)
        self.w /= self.w.sum()
        M = []
        for way, _ in views:
            f = -unit(np.asarray(way, float))
            r = unit(cross(f, (0, 1, 0) if abs(f[1]) < 0.95 else (1, 0, 0)))
            M.append([r, cross(r, f), f])
        self.M = np.array(M)

    def mesh(self, P, n, mid, k, N):
        """(which triangle is at each pixel of each picture, -1: none; its skin's way there)"""
        V = len(self.M)
        who = np.full((V, N, N), -1, np.int32)
        for v, M in enumerate(self.M):
            q = (P - mid) @ M.T * k
            q[..., :2] += N / 2
            t = np.ascontiguousarray(q.reshape(-1, 9), np.float64)
            depth = np.full((N, N), np.inf)
            w = np.full((N, N), -1, np.int32)
            lib().zbuf(len(t), t.ctypes.data_as(_D), N, depth.ctypes.data_as(_D), w.ctypes.data_as(_I))
            who[v] = w
        nv = np.einsum("vij,tj->vti", self.M, n)
        nv *= np.where(nv[..., 2:] > 0, -1.0, 1.0)
        nrm = np.zeros((V, N, N, 3), np.float32)
        for v in range(V):
            on = who[v] >= 0
            nrm[v][on] = nv[v][who[v][on]]
        return who, nrm

    def aim(self, L, mid, k, N):
        """solids [(_, shape, middle, turn, size)] as fit_solids.c wants them: (pictures, solids, 16)"""
        V, n = len(self.M), len(L)
        out = np.empty((V, n, 16))
        out[:, :, 0] = [SHAPES.index(q[1]) for q in L]
        p = np.einsum("vij,nj->vni", self.M, np.array([q[2] for q in L]) - mid) * k
        p[..., :2] += N / 2
        out[:, :, 1:4] = p
        out[:, :, 4:7] = np.array([q[4] for q in L]) / 2 * k
        out[:, :, 7:] = np.einsum("vij,njl->vnli", self.M, np.array([q[3] for q in L])).reshape(V, n, 9)
        return np.ascontiguousarray(out)


def tents(cell, soft=False):
    """what grows wider toward one end (a robe, a roof, a spire), as several solids at once: a core with slopes
    leaned on it, or four corner wedges to one point: [[solid, ...], ...]. soft: only what comes to a point (a
    body is never pleated: a slime isn't a tent, but one drawn up to a tip is no drum with a ball on it either)"""
    L, out = cell.lump, []
    S = L.S[cell.on]
    if len(S) < 30:
        return out
    R = cell.frames(None)[0]
    q = S @ R
    p = cell.pts @ R
    lo, hi = p.min(0), p.max(0)
    d = hi - lo
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3
        u = (q[:, a] - lo[a]) / max(d[a], 1e-9)
        A, B = q[u < 0.25], q[u > 0.75]
        if len(A) < 6 or len(B) < 6 or d[a] < 0.3 * min(d[b], d[c]):
            continue
        ends = []
        for X in (A, B):
            ends.append([np.quantile(X[:, i], (0.03, 0.97)) for i in (b, c)])
        w = [[x[1] - x[0] for x in e] for e in ends]
        flip = w[1][0] * w[1][1] > w[0][0] * w[0][1]
        wide, thin = (ends[1], ends[0]) if flip else (ends[0], ends[1])
        # (on to its very ends)
        wide, thin = [w_ + (w_ - t_) * 0.16 for w_, t_ in zip(wide, thin)], [t_ + (t_ - w_) * 0.16 for w_, t_ in zip(wide, thin)]
        W, N = [x[1] - x[0] for x in wide], [max(0.0, x[1] - x[0]) for x in thin]
        if W[0] * W[1] < 1.3 * max(1e-9, N[0] * N[1]) or min(W) < 0.15 * max(W):
            continue
        if soft:
            if max(n / w for n, w in zip(N, W)) < 0.32 and d[a] > 0.45 * max(W):
                # (a drop: two spires in each other, an eighth of a turn apart: a cone of eight sides)
                set_ = []
                tb, tc = [(t[0] + t[1]) / 2 for t in thin]
                r, up = 0.4 * (W[0] + W[1]) / 2, E3[a] * (-1 if flip else 1)
                for turn in (0.0, np.pi / 4):
                    B, C = E3[b] * np.cos(turn) + E3[c] * np.sin(turn), E3[c] * np.cos(turn) - E3[b] * np.sin(turn)
                    for sx in (1, -1):
                        for sy in (1, -1):
                            T = np.stack([-B * sx, up, C * sy], 1)
                            if np.linalg.det(T) < 0:
                                T = np.stack([-C * sy, up, B * sx], 1)
                            set_.append((1.0, "CornerWedge", R @ (E3[a] * (lo[a] + hi[a]) / 2 + E3[b] * tb + E3[c] * tc + (B * sx + C * sy) * r / 2), R @ T, np.array([r, d[a], r])))
                out.append(set_)
            continue
        up = E3[a] * (-1 if flip else 1)  # (toward the thin end)
        mid = (lo[a] + hi[a]) / 2
        at = lambda x, y: R @ (E3[a] * mid + E3[b] * x + E3[c] * y)  # noqa: E731,B023
        if min(W) > 0.45 * max(W):
            # (all round: a core, and a wedge for every side of it, like the pleats of a skirt)
            cw, cn = [np.array([sum(x) / 2 for x in e]) for e in (wide, thin)]
            hw, hn = np.array(W) / 2, np.maximum(np.array(N) / 2, 0.05 * np.array(W))
            for sides in (6, 8):
                z = np.array([d[a], 2 * hn[0], 2 * hn[1]])
                cm = (cw + cn) / 2
                T = np.stack([E3[a], E3[b], E3[c]], 1)
                if min(hn) > 0.62 * max(hn):
                    set_ = [(1.0, "Cylinder", at(*cn), R @ T, z)]
                else:
                    set_ = [(1.0, "Block", at(*cn), R @ T, z * (1, 0.8, 0.8))]
                turn = np.pi / sides if sides == 8 else 0.0
                grow = 1 / np.cos(np.pi / sides) ** 0.5
                for i in range(sides):
                    A1, A2 = turn + 2 * np.pi * i / sides, turn + 2 * np.pi * (i + 1) / sides
                    c1, c2 = np.array([np.cos(A1), np.sin(A1)]), np.array([np.cos(A2), np.sin(A2)])
                    p1, p2 = cw + hw * c1 * grow, cw + hw * c2 * grow
                    q1, q2 = cn + hn * c1 * grow, cn + hn * c2 * grow
                    t_ = (p2 - p1) / np.linalg.norm(p2 - p1)
                    o = np.array([t_[1], -t_[0]])
                    if o @ ((p1 + p2) / 2 - cw) < 0:
                        o = -o
                    far_, near_ = o @ (p1 + p2) / 2, o @ (q1 + q2) / 2
                    if far_ - near_ < 0.02 * max(W):
                        continue
                    m = o * (far_ + near_) / 2 + t_ * (t_ @ (p1 + p2) / 2)
                    back = -(E3[b] * o[0] + E3[c] * o[1])  # (toward the core, where it is full height)
                    T = np.stack([cross(up, back), up, back], 1)
                    set_.append((1.0, "Wedge", at(*m), R @ T, np.array([np.linalg.norm(p2 - p1), d[a], far_ - near_])))
                if len(set_) > 4:
                    out.append(set_)
        if N[0] < 0.25 * W[0] and N[1] < 0.25 * W[1]:
            tip = [(t[0] + t[1]) / 2 for t in thin]
            set_ = []
            for sx in (1, -1):
                for sy in (1, -1):
                    # (its tip over its corner at the middle: +X and -Z point inward)
                    x, y = wide[0][0 if sx < 0 else 1], wide[1][0 if sy < 0 else 1]
                    X, Z = -E3[b] * sx, E3[c] * sy
                    T = np.stack([X, up, Z], 1)
                    h = [abs(x - tip[0]), d[a], abs(y - tip[1])]
                    if np.linalg.det(T) < 0:
                        T = np.stack([-E3[c] * sy, up, E3[b] * sx], 1)
                        h = [h[2], h[1], h[0]]
                    set_.append((1.0, "CornerWedge", at((x + tip[0]) / 2, (y + tip[1]) / 2), R @ T, np.maximum(h, 1e-3)))
            out.append(set_)
            continue
        core = [(max(x[0], y[0]), min(x[1], y[1])) for x, y in zip(wide, thin)]
        if min(k[1] - k[0] for k in core) <= 0:
            continue
        z = np.empty(3)
        z[a], z[b], z[c] = d[a], core[0][1] - core[0][0], core[1][1] - core[1][0]
        set_ = [(1.0, "Block", at(sum(core[0]) / 2, sum(core[1]) / 2), R, z)]
        for i, (ax, o) in enumerate(((b, c), (c, b))):
            j = 1 - i
            across = [(wide[j][k] + core[j][k]) / 2 for k in (0, 1)]
            for side in (0, 1):
                grow = (core[i][0] - wide[i][0]) if side == 0 else (wide[i][1] - core[i][1])
                if grow < 0.1 * W[i]:
                    continue
                m = (core[i][side] + wide[i][side]) / 2
                back = E3[ax] * (1 if side == 0 else -1)  # (toward the core, where it is full height)
                xy = (m, sum(across) / 2) if i == 0 else (sum(across) / 2, m)
                T = np.stack([cross(up, back), up, back], 1)
                set_.append((1.0, "Wedge", at(*xy), R @ T, np.array([across[1] - across[0], d[a], grow])))
        if len(set_) > 1:
            out.append(set_)
    return out


def rings(cell):
    """a hoop, a halo, a wheel's rim: rods all the way round (or most of it), else []"""
    L = cell.lump
    S, w = L.S[cell.on], L.sw[cell.on]
    if len(S) < 60:
        return []
    ax = axes(S, w)
    q = (S - S.mean(0)) @ ax.T
    # (the circle it is nearest to, in its own plane)
    A = np.stack([q[:, 0], q[:, 1], np.ones(len(q))], 1)
    x, *_ = np.linalg.lstsq(A, (q[:, :2] ** 2).sum(1), rcond=None)
    c = x[:2] / 2
    d = q[:, :2] - c
    r = np.linalg.norm(d, axis=1)
    a, b = np.quantile(r, (0.03, 0.97))
    lo, hi = np.quantile(q[:, 2], (0.03, 0.97))
    at = np.clip(((np.arctan2(d[:, 1], d[:, 0]) + np.pi) / (2 * np.pi) * 24).astype(int), 0, 23)
    full = np.bincount(at, minlength=24) > 0
    if full.sum() < 15:
        return []
    if a < 0.62 * b:
        # (spikes, spokes or beads on it make it no less of a ring: its own edges are where most of it has them)
        ins = np.array([np.quantile(r[at == k], 0.06) for k in range(24) if full[k]])
        outs = np.array([np.quantile(r[at == k], 0.94) for k in range(24) if full[k]])
        a, b = float(np.median(ins)), float(np.quantile(outs, 0.3))
        on = (r > a * 0.98) & (r < b * 1.02)
        if a < 0.62 * b or on.sum() < 40:
            return []
        lo, hi = np.quantile(q[on, 2], (0.05, 0.95))
    R = (a + b) / 2
    if hi - lo > 0.6 * R or R <= 0:
        return []
    out = []
    thick, deep = max(b - a, 0.02), max(hi - lo, 0.02)
    mid = S.mean(0) + (*c, (lo + hi) / 2) @ ax
    for n in (8, 10, 12):
        set_ = []
        for i in range(n):
            t = 2 * np.pi * (i + 0.5) / n - np.pi
            if not full[int((t + np.pi) / (2 * np.pi) * 24) % 24]:
                continue
            out_ = ax[0] * np.cos(t) + ax[1] * np.sin(t)
            along = -ax[0] * np.sin(t) + ax[1] * np.cos(t)
            z = np.array([2 * (R + thick * 0.35) * np.tan(np.pi / n), thick, deep])
            T = np.stack([along, out_, cross(along, out_)], 1)
            shape = "Cylinder" if 0.6 < thick / deep < 1.65 else "Block"
            if shape == "Cylinder":
                z[1:] = (thick * deep) ** 0.5
            set_.append((1.0, shape, mid + out_ * R * np.cos(np.pi / n) ** 0.5, T, z))
        if len(set_) > 4:
            out.append(set_)
    return out


def tubes(cell):
    """what is long and bent (a ram's horn, a tail, a tentacle, the rod of a lure): rods one after another along
    its middle: [[solid, ...], ...]"""
    import heapq

    L = cell.lump
    P, T = L.P, L.T
    if len(P) < 9 or len(P) > 1500 or len(L.S) < 60:
        return []
    go = [{} for _ in P]
    for a, b in np.unique(np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1), axis=0).tolist():
        go[a][b] = go[b][a] = float(np.linalg.norm(P[a] - P[b]))

    def walk(i):
        far = np.full(len(P), np.inf)
        far[i], heap = 0.0, [(0.0, i)]
        while heap:
            d, k = heapq.heappop(heap)
            if d > far[k]:
                continue
            for j, w in go[k].items():
                if d + w < far[j] - 1e-12:
                    far[j] = d + w
                    heapq.heappush(heap, (d + w, j))
        return far

    far = walk(int(np.argmax(((P - L.S.mean(0)) ** 2).sum(1))))
    if not np.isfinite(far).all():
        return []
    far = walk(int(np.argmax(far)))
    # (how far along each point of its skin is)
    A, B, C = (P[T[:, k]][L.sown] for k in range(3))
    u, v, w = B - A, C - A, L.S - A
    uu, uv, vv, wu, wv = (np.einsum("ij,ij->i", x, y) for x, y in ((u, u), (u, v), (v, v), (w, u), (w, v)))
    den = np.maximum(uu * vv - uv * uv, 1e-18)
    s, t = (vv * wu - uv * wv) / den, (uu * wv - uv * wu) / den
    F = far[T][L.sown]
    at = np.clip(F[:, 0] * (1 - s - t) + F[:, 1] * s + F[:, 2] * t, 0, far.max()) / far.max()
    K = 14
    k = np.minimum((at * K).astype(int), K - 1)
    W = np.bincount(k, L.sw, K)
    if (W <= 0).any():
        return []
    mid = np.stack([np.bincount(k, L.sw * L.S[:, i], K) / W for i in range(3)], 1)
    way = np.gradient(mid, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]
    d = L.S - mid[k]
    r = np.linalg.norm(d - np.einsum("ij,ij->i", d, way[k])[:, None] * way[k], axis=1)
    R = np.bincount(k, L.sw * r, K) / W
    step = np.linalg.norm(np.diff(mid, axis=0), axis=1)
    long = float(step.sum())
    thick = float(np.median(R))
    # (one thing, never two arms side by side: every slice of it is no wider than it is thick)
    if long < 5 * thick or np.quantile(r / np.maximum(R[k], 1e-9), 0.97) > 2.1 or R.max() > 0.3 * long:
        return []
    line = mid[-1] - mid[0]
    chord = float(np.linalg.norm(line))
    off = mid - mid[0]
    bent = float(np.linalg.norm(off - (off @ line)[:, None] * line / max(chord * chord, 1e-12), axis=1).max())
    if chord > 0.96 * long and bent < 0.09 * long:
        return []
    # (its ends are where it ends, not the middle of the last slice)
    ends = [mid[0] - way[0] * min(step[0] * 0.5, R[0] + step[0] * 0.3), mid[-1] + way[-1] * min(step[-1] * 0.5, R[-1] + step[-1] * 0.3)]
    line = np.concatenate([ends[:1], mid, ends[1:]])
    rad = np.concatenate([R[:1], R, R[-1:]])
    run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    out = []
    for n in (3, 4, 5, 6, 8):
        x = np.linspace(0, run[-1], n + 1)
        p = np.stack([np.interp(x, run, line[:, i]) for i in range(3)], 1)
        set_ = []
        for i in range(n):
            a, b = p[i], p[i + 1]
            d = b - a
            z = float(np.linalg.norm(d))
            if z < 1e-6:
                continue
            e = d / z
            w = 2.12 * float(np.interp((x[i] + x[i + 1]) / 2, run, rad))
            y = cross(e, (0, 1, 0) if abs(e[1]) < 0.9 else (1, 0, 0))
            y /= np.linalg.norm(y)
            set_.append((1.0, "Cylinder", (a + b) / 2, np.stack([e, y, cross(e, y)], 1), np.array([z + 0.42 * w, w, w])))
        if len(set_) == n:
            out.append(set_)
    return out


def spread(on, n, far):
    """how many steps (far at most) each empty pixel is from a full one"""
    d = np.where(on, 0, far).astype(np.float32)
    x = on
    for i in range(1, n + 1):
        y = x.copy()
        y[:, 1:] |= x[:, :-1]
        y[:, :-1] |= x[:, 1:]
        y[:, :, 1:] |= x[:, :, :-1]
        y[:, :, :-1] |= x[:, :, 1:]
        d[y & ~x] = i
        x = y
    return d


class Portrait:
    """one lump by itself, looked at close by: how like it are some solids?"""

    N = 40

    def __init__(self, lump, eyes):
        self.eyes = eyes
        lo, hi = lump.P.min(0), lump.P.max(0)
        self.mid, far = (lo + hi) / 2, float(np.linalg.norm(hi - lo)) * 1.12
        self.k = self.N / max(far, 1e-9)
        who, nrm = eyes.mesh(lump.P[lump.T], lump.n, self.mid, self.k, self.N)
        on = who >= 0
        # (sticking out far is worse than a little; and a thin thing missed, the tip of an ear, worse than an edge)
        deep = spread(~on, 6, 7)
        wide = deep.copy()
        for _ in range(4):
            y = wide.copy()
            for ax in (1, 2):
                y = np.maximum(y, np.maximum(np.roll(wide, 1, ax), np.roll(wide, -1, ax)))
            wide = y
        out = spread(on, 4, 5)
        self.on = np.ascontiguousarray(np.where(on, np.clip(1.9 - 0.22 * wide, 0.7, 1.7), -(0.35 + 0.3 * out)), np.float32)
        self.nrm = np.ascontiguousarray(nrm, np.float32)
        self.depth, self.way = np.empty(self.N**2), np.empty(3 * self.N**2, np.float32)
        lib().unlike.restype = ctypes.c_double

    def unlike(self, L):
        s = self.eyes.aim(L, self.mid, self.k, self.N)
        return lib().unlike(
            len(self.on), self.N, self.on.ctypes.data_as(_F), self.nrm.ctypes.data_as(_F), self.eyes.w.ctypes.data_as(_D),
            len(L), s.ctypes.data_as(_D), self.depth.ctypes.data_as(_D), self.way.ctypes.data_as(_F),
        )


HARD = {"stone": 0.1, "metal": 0.22, "cloth": 0.22}


def taste(q, hard):
    """a balloon is seldom what a plate, a limb or a rock looks like, however well it fills it"""
    a, b, c = np.sort(q[4])
    if q[1] != "Ball":
        # (nor is a drum or a box what a body looks like, but for what is one: a band, a barrel)
        drum = q[1] == "Block" and a > 0.4 * c or q[1] == "Cylinder" and 0.15 < q[4][0] / q[4][1] < 1.1
        if hard:
            return 1.0
        return (1.2 if q[0] > 0.9 else 1.6) if drum else 1.25 if q[1] == "Block" and b > 0.75 * c and a > 0.15 * c else 1.0
    return (1.3 if a < 0.42 * b else 1.0) * (1.06 if c > 1.7 * b else 1.0) * (1 + hard)


class Likeness:
    """a lump as solids, by its looks: one, and where that shows most, cut in two again and again"""

    def __init__(self, lump, eyes, share, count, hard=0):
        self.lump, self.share, self.count, self.hard = lump, share, count, hard
        root = Cell(lump)
        self.L, self.wrong, self.pic, self.shut = [], 1.0, None, set()
        if root.best is None:
            return
        if share < 0.0005:
            q = max(root.few(), key=lambda q: q[0] / taste(q, hard))
            self.L, self.wrong = [(root, q)], 1 - q[0]
            return
        self.pic = Portrait(lump, eyes)
        few = root.few()
        if not hard and not lump.open:
            # (a dome, a shell: a ball that goes on a little below its rim)
            for q in [q for q in few if q[1] == "Ball"][:1]:
                a = int(np.argmax(np.abs(q[3][1])))
                h, up = q[4][a], q[3][:, a] * np.sign(q[3][1, a])
                for f in (0.08, 0.15, 0.22):
                    z = q[4] * 1.05
                    z[a] = h * (1 + 2 * f)
                    few.append((max(q[0], 0.8), "Ball", q[2] - up * h * f, q[3], z))
        self.wrong, _, q = min((self.of([q]), i, q) for i, q in enumerate(few))
        self.L = [(root, q)]
        self.tents = None

    def of(self, L):
        return self.pic.unlike(L) * sum(taste(q, self.hard) for q in L) / len(L)

    def cut(self):
        """(what the best cut is worth to the whole picture for each solid more, what it leaves wrong, the solids then)"""
        if self.pic is None or self.wrong < 0.13 or len(self.L) > 11:
            return None
        got = None
        # (what one shape fills well is left whole: a leg in slices looks like a pile of balls; an ear, a fin
        # or a plate of armour may be cut)
        def may(q):
            z = np.sort(q[4])
            firm = self.hard or z[0] < 0.4 * z[1]
            return q[0] < (0.7 if firm else 0.58) or self.wrong > (0.3 if firm else 0.5)

        for c, _ in sorted((x for x in self.L if id(x[0]) not in self.shut and not isinstance(x[0], Whole) and may(x[1])), key=lambda x: -x[0].E)[:2]:
            rest = [q for x, q in self.L if x is not c]
            mine = None
            for _, A, B in c.splits():
                fa, fb = A.few(6), B.few(6)
                a = min((self.of(rest + [q, B.best]), i) for i, q in enumerate(fa))
                b = min((self.of(rest + [fa[a[1]], q]), i) for i, q in enumerate(fb))
                if mine is None or b[0] < mine[0]:
                    mine = (b[0], c, (A, fa[a[1]]), (B, fb[b[1]]))
            if mine is None or mine[0] > 0.97 * self.wrong and dict((id(x), q) for x, q in self.L)[id(c)][0] > 0.45:
                self.shut.add(id(c))
            if mine and (got is None or mine[0] < got[0]):
                got = mine
        best = None
        if got and got[0] < 0.8 * self.wrong:
            best = ((self.wrong - got[0]) * self.share, got[0], [x for x in self.L if x[0] is not got[1]] + [got[2], got[3]])
        elif self.wrong > 0.3:
            # (a ring, a hook, a bow: no two shapes are like it, but four or six are)
            c, q = max(self.L, key=lambda x: x[0].E if not isinstance(x[0], Whole) else 0)
            two = c.splits()[:1] if q[0] < 0.45 and c.lump.S is not None else []
            if two and two[0][0] < (0.93 if q[0] > 0.25 else 0.985) * c.E:
                L = [x for x in self.L if x[0] is not c]
                for x in two[0][1:]:
                    f = x.few(6)
                    L.append((x, min(((self.of([z for _, z in L] + [y]), i) for i, y in enumerate(f)))[1]))
                    L[-1] = (x, f[L[-1][1]])
                w = self.of([z for _, z in L])
                best = (max(self.wrong - w, 0.12 * self.wrong) * self.share, w, L)
        if self.tents is None:
            self.root = self.L[0][0]
            self.tents = [(self.of(t), t) for t in tents(self.root, self.hard < 0.1)] if len(self.L) == 1 else []
            self.hoops = [(self.of(t), t) for t in rings(self.root)] if len(self.L) == 1 else []
            self.bows = [(self.of(t), t) for t in tubes(self.root)] if len(self.L) == 1 and not self.hoops else []
        for wrong, t in self.tents:
            more = len(t) - len(self.L)
            worth = (self.wrong - wrong) * self.share / max(1, more)
            # (one straight slope looks more like cloth or a roof than drums and balls on each other do)
            if wrong < 0.8 * self.wrong and (best is None or 0.65 * wrong < best[1]) and worth > 0.0009:
                best = (worth, 0.65 * wrong, [((Whole if self.hard >= 0.1 else Hoop)(self.root), q) for q in t])
        # (a hoop is a hoop, whatever else might cover as much)
        for wrong, t in self.hoops:
            worth = (self.wrong - wrong) * self.share / max(1, len(t) - len(self.L))
            if wrong < 0.75 * self.wrong and worth > 0.0004 and (best is None or best[1] > 0.02 * wrong):
                best = (max(worth, 0.0012), 0.01 * wrong, [(Hoop(self.root), q) for q in t])
        for wrong, t in self.bows:
            worth = (self.wrong - wrong) * self.share / max(1, len(t) - len(self.L))
            # (one rod more has to show. A horn that curls is what makes it a ram: it comes before one more tuft of wool)
            much = 0.7 * wrong + (0.018 if self.share > 0.05 else 0.03 if self.share > 0.02 else 0.045) * len(t)
            if wrong < 0.8 * self.wrong and worth > 0.0004 and (best is None or best[1] > much):
                best = (max(4.5 * worth, 0.0012), much, [(Hoop(self.root), q) for q in t])
        return best


class Whole:
    """a cell that is not to be cut: one solid of several laid at once"""

    def __init__(self, cell):
        self.lump, self.on, self.E = cell.lump, cell.on, 0.0

    def splits(self):
        return []


def likest(LS, most, least=0.00025):
    """cuts lumps (Likeness) where it shows most, as long as a cut is worth more than the smallest solid there is room for"""
    import heapq

    worth = []
    for x in LS:
        worth += [x.share * (1 - x.wrong)] * (x.count * len(x.L))
    heap = [(-x.share * x.wrong, i, None) for i, x in enumerate(LS) if x.pic]
    heapq.heapify(heap)
    for _ in range(most * 3):
        if not heap:
            break
        g, i, new = heapq.heappop(heap)
        worth.sort(reverse=True)
        bar = max(least, worth[most - 1] if len(worth) >= most else 0)
        if -g < bar:
            break
        x = LS[i]
        if new is None:
            new = x.cut()
            if new:
                heapq.heappush(heap, (-new[0], i, new))
            continue
        more = len(new[2]) - len(x.L)
        x.wrong, x.L = new[1], new[2]
        worth += [new[0]] * x.count * max(1, more)
        heapq.heappush(heap, (-x.share * x.wrong, i, None))


def lumps(P, T, group):
    """triangles that share corners (and hang on the same thing), as lists of triangle numbers"""
    n = len(P)
    up = list(range(n))

    def find(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i

    for a, b, c in T.tolist():
        a, b, c = find(a), find(b), find(c)
        up[b] = a
        up[find(c)] = a
    out = {}
    for k, a in enumerate(T[:, 0].tolist()):
        out.setdefault((find(a), int(group[k])), []).append(k)
    return [np.array(x) for x in out.values()]


def shaded(rgb, t):
    """a brightness on a colour, as Solids.shade does it (0-255)"""
    c, t = np.asarray(rgb, float) / 255, np.asarray(t, float)[..., None]
    k = 1 - t
    dark = c * (1 - k * np.array([1.08, 1.04, 0.90]))
    j = np.minimum(1, (t - 1) * 1.15)
    return np.clip(np.where(t <= 1, dark, c + (np.array([1, 0.98, 0.92]) - c) * j), 0, 1) * 255


class Hoop(Whole):
    """... that are there together or not at all"""


def fit(v, t, paint=None, palette=None, group=None, tone=None, most=60, views=None, keep=None, mirror=True, detail=1.0, hard=None):
    """see the top of this file. keep: a yes or no for every triangle, beside the palette's. mirror: lumps that
    are each other's mirror image across X are fitted once, and packed once. detail: over 1, more solids go into
    what is big and crooked and fewer into what is small. hard: 0 is a body (balls are welcome), 0.3 is a blade or a building (blocks and wedges
    first); left out: by the palette's looks"""
    v, t = np.asarray(v, float).reshape(-1, 3), np.asarray(t, int).reshape(-1, 3)
    if not len(t):
        return []
    palette = palette or [ink((163, 162, 165))]
    paint = np.zeros(len(t), int) if paint is None else np.asarray(paint, int)
    group = np.zeros(len(t), int) if group is None else np.asarray(group, int)
    far = float(np.linalg.norm(v.max(0) - v.min(0)))
    # corners that lie on each other are one
    key = np.round(v / max(far * 2e-4, 1e-6)).astype(np.int64)
    _, first, to = np.unique(key, axis=0, return_index=True, return_inverse=True)
    P, T = v[first], to.reshape(-1)[t]
    ok = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])
    if not ok.any():
        return []
    T, paint, group = T[ok], paint[ok], group[ok]
    tone_ = None if tone is None else np.asarray(tone, float)[ok]
    flag = np.array([palette[p][3] for p in paint], bool)
    if keep is not None:
        flag |= np.asarray(keep, bool)[ok]
    rgb = np.array([p[0] for p in palette], float)
    glows = np.array([p[1] == "glow" for p in palette])
    clears = np.array([p[2] > 0.05 or p[1] == "clear" for p in palette])
    col = shaded(rgb[paint], np.ones(len(T)) if tone_ is None else tone_)
    n = cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
    eyes = Eyes(views or ROUND)
    N = 150
    used = P[np.unique(T)]
    mid = (used.min(0) + used.max(0)) / 2
    k_ = N / (float(np.linalg.norm(used.max(0) - used.min(0))) * 1.04)
    # the pictures: what is solid, and what is seen through, each by itself
    pics, vis = [], np.zeros(len(T))
    full = None
    for part in (~clears[paint], clears[paint]):
        ix = np.nonzero(part)[0]
        if not len(ix):
            continue
        who, nrm = eyes.mesh(P[T[ix]], n[ix], mid, k_, N)
        who = np.where(who >= 0, ix[np.maximum(who, 0)], -1)
        on = who >= 0
        want = np.zeros((*who.shape, 3), np.float32)
        want[on] = col[who[on]]
        weight = np.ones(who.shape, np.float32)
        weight[on] = np.where(flag[who[on]], 4.0, np.where(glows[paint[who[on]]], 2.2, 1.0))
        pics.append(dict(ix=set(ix.tolist()), who=who, on=np.ascontiguousarray(on, np.uint8), want=np.ascontiguousarray(want), nrm=np.ascontiguousarray(nrm), weight=np.ascontiguousarray(weight)))
        for w, x in zip(eyes.w, who):
            np.add.at(vis, x[x >= 0], w)
        full = on if full is None else full | on
    all_ = max(1.0, float((full.reshape(len(eyes.w), -1).sum(1) * eyes.w).sum()))
    vis /= all_
    if vis.sum() <= 0:
        vis = np.linalg.norm(cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1)
        vis /= vis.sum()  # (thinner than a pixel from every side)
    # one lump for each colour it has much of
    like = np.arange(len(palette))
    for i in range(len(palette)):
        for j in range(i):
            if palette[i][1:] == palette[j][1:] and np.linalg.norm(rgb[i] - rgb[j]) < 40:
                like[i] = like[j]
                break
    LS = []
    ar = np.linalg.norm(cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) / 2
    for ks in lumps(P, T, group):
        g = like[paint[ks]]
        us = np.unique(g)
        if len(us) > 1:
            a = {u: float(ar[ks[g == u]].sum()) for u in us}
            big = [u for u in us if a[u] > 0.08 * sum(a.values()) and vis[ks[g == u]].sum() > 0.0004 or flag[ks[g == u]].any()]
            top = max(a, key=a.get)
            if len(big) > 1:
                rest = np.ones(len(ks), bool)
                for u in big:
                    if u != top:
                        own = ks[g == u]
                        LS += [own[x] for x in lumps(P, T[own], group[own])]
                        rest &= g != u
                LS.append(ks[rest])
                continue
        LS.append(ks)
    # pairs that mirror each other: fitted once
    twin, sig = {}, {}
    if mirror:
        for i, ks in enumerate(LS):
            q = P[np.unique(T[ks])]
            s = lambda q: (int(paint[ks[0]]), len(ks), len(q), *np.round(q.mean(0) / far * 400).astype(int), *np.round(q.std(0) / far * 400).astype(int))  # noqa: E731,B023
            a, b = s(q), s(q * (-1, 1, 1))
            j = sig.get(b)
            if j is not None and j not in twin.values() and a != b:
                twin[i] = j
                continue
            sig[a] = i
    of = {b: a for a, b in twin.items()}
    out, LK, KS = [], [], []
    for i, ks in enumerate(LS):
        if i in twin:
            continue
        two = i in of
        share = float(vis[ks].sum() + (vis[LS[of[i]]].sum() if two else 0)) / (2 if two else 1)
        if share <= 0 and not flag[ks].any():
            continue
        tv = np.unique(T[ks])
        back = np.full(len(P), -1)
        back[tv] = np.arange(len(tv))
        LK.append(Likeness(Lump(P[tv], back[T[ks]], ks), eyes, share, 2 if two else 1, HARD.get(palette[paint[ks[0]]][1], 0) if hard is None else hard))
        KS.append(i)
    likest(LK, int(most * detail))
    for i, X in zip(KS, LK):
        ks, L, two = LS[i], X.lump, i in of
        w = vis[ks] + 1e-9 * L.area
        nv = (L.n * w[:, None]).sum(0)
        for c, (s, shape, at, R, z) in X.L:
            tri = L.tid[L.sown[c.on]]
            hoop = i + 1 if isinstance(c, Hoop) else 0
            w = L.sw[c.on] * (0.15 * vis.max() + vis[tri] / np.maximum(L.area[L.sown[c.on]], 1e-9))
            a = np.bincount(paint[tri], w, len(palette))
            top = int(np.argmax(a))
            if tone_ is None:
                # (paints much like it are one with it)
                near = np.array([palette[k][1] == palette[top][1] and np.linalg.norm(rgb[k] - rgb[top]) < 60 for k in range(len(palette))])
                colour = tuple(np.round((rgb * (a * near)[:, None]).sum(0) / (a * near).sum()).astype(int).tolist())
                tn = 1.0
            else:
                colour = palette[top][0]
                tn = float(np.average(tone_[tri], weights=w))
            out.append(dict(shape=shape, c=at, R=R, z=np.maximum(z, 0.02), paint=top, rgb=colour, look=palette[top][1], clear=palette[top][2], tone=tn, group=int(group[ks[0]]), keep=bool(np.average(flag[tri], weights=L.sw[c.on]) > 0.5), fit=s, twin=int(group[LS[of[i]][0]]) if two else None, hoop=hoop, out=unit(nv) if np.linalg.norm(nv) > 1e-12 else None, pic=0 if ks[0] in pics[0]["ix"] else 1))
    out = ordered(out, pics, eyes, mid, k_, N, all_, most)
    return cut(out, max(most, min(most + 16, sum(1 if q["twin"] is None else 2 for q in out))))


def holds(q, p):
    """is a point inside a solid?"""
    x = np.abs((p - q["c"]) @ q["R"]) / (np.asarray(q["z"]) / 2)
    return float(x @ x) < 1 if q["shape"] == "Ball" else bool((x < 1).all())


def ordered(L, pics, eyes, mid, k, N, all_, most):
    """in the order they make the whole picture better, one after another; what makes it no better stays away"""
    import heapq

    V = len(eyes.w)
    lib().better.restype = ctypes.c_double
    done = []
    for pi, pic in enumerate(pics):
        now = np.ascontiguousarray(np.where(pic["on"] > 0, pic["weight"], 0.0), np.float32)
        depth = np.full(now.shape, 1e17)
        U8 = ctypes.POINTER(ctypes.c_ubyte)

        def better(q, put=0, pic=pic, now=now, depth=depth):
            g = 0.0
            for p in [q] if q["twin"] is None else [q, mirrored(q)]:
                s = eyes.aim([(0, p["shape"], p["c"], p["R"], p["z"])], mid, k, N)
                c = np.ascontiguousarray(shaded(np.array(p["rgb"], float), np.array(p["tone"])), np.float64)
                g += lib().better(V, N, pic["on"].ctypes.data_as(U8), pic["want"].ctypes.data_as(_F), pic["nrm"].ctypes.data_as(_F), pic["weight"].ctypes.data_as(_F), eyes.w.ctypes.data_as(_D), s.ctypes.data_as(_D), c.ctypes.data_as(_D), now.ctypes.data_as(_F), depth.ctypes.data_as(_D), put)
            return g / all_ / (1 if q["twin"] is None else 2)

        # (what is there together or not at all, a hoop or a horn that curls, is weighed together)
        units = [[i] for i, q in enumerate(L) if q["pic"] == pi and not q["hoop"]]
        for h in sorted({q["hoop"] for q in L if q["pic"] == pi and q["hoop"]}):
            units.append([i for i, q in enumerate(L) if q["pic"] == pi and q["hoop"] == h])

        def value(U):
            return sum(better(L[i]) for i in U) / len(U) * (2.2 if len(U) > 1 else 1)

        heap = [(-value(U), u, 0) for u, U in enumerate(units)]
        heapq.heapify(heap)
        own = {units[u][0]: -g for g, u, _ in heap}
        turn = 0
        n = 0
        # (whatever else there is no room for: its eyes)
        two = lambda q: 1 if q["twin"] is None else 2  # noqa: E731
        room = min(most // 6, sum(two(q) for i, q in enumerate(L) if q["pic"] == pi and q["keep"] and own.get(i, 0) > 0))
        while heap and (n < most or room > 0):
            g, i, at = heapq.heappop(heap)
            U = units[i]
            if len(U) > 1:
                need = sum(two(L[x]) for x in U)
                # (it may take more than there is room for: half a hoop is none)
                if n + need > most - room + 12 or -g < 0.00026:
                    continue
                if at != turn:
                    heapq.heappush(heap, (-value(U), i, turn))
                    continue
                for e, x in enumerate(U):
                    better(L[x], 1)
                    L[x]["worth"] = -g * (1 - 1e-4 * e)
                    done.append(L[x])
                turn += 1
                n += need
                continue
            u, i = i, U[0]
            q = L[i]
            if n + two(q) > (most + room if q["keep"] else most - room):
                continue
            if at != turn:
                g2 = better(q)
                # (something small that has sunk into the shape under it: out of its skin again)
                far = float(N / k)
                r = float(np.sort(q["z"])[1])
                if q["out"] is not None and own[i] > 0 and g2 < 0.7 * own[i] and r < 0.16 * far:
                    c0, best = q["c"], (g2, q["c"])
                    for f in (0.15, 0.3, 0.5, 0.75, 1.0):
                        q["c"] = c0 + q["out"] * (min(r * f, 0.035 * far) if not q["keep"] else 0.13 * far * f)
                        x = better(q) * (1 - 0.1 * f)
                        if x > best[0] * 1.05 + 1e-7:
                            best = (x, q["c"])
                    g2, q["c"] = best
                heapq.heappush(heap, (-g2, u, turn))
                continue
            if -g < 0.00012 and not (q["keep"] and own[i] > 0):
                if -g <= 0 or not q["keep"]:
                    break
            better(q, 1)
            q["worth"] = -g
            turn += 1
            n += two(q)
            if q["keep"]:
                room = max(0, room - two(q))
            done.append(q)
    # (what is there together or not at all: a hoop with a gap in it is a hook)
    for h in sorted({q["hoop"] for q in done if q["hoop"]}):
        mine = [q for q in done if q["hoop"] == h]
        rest = [q for q in L if q["hoop"] == h and not any(q is x for x in mine)]
        if len(mine) < 0.4 * (len(mine) + len(rest)):
            done = [q for q in done if q["hoop"] != h]
        elif rest:
            least = min(q["worth"] for q in mine)
            done += [dict(q, worth=least * 0.98) for q in rest]
    # (an eye that went in before the head round it did: on its skin)
    far = N / k
    for q in done:
        if not q["keep"] or q["out"] is None:
            continue
        others = [z for x in done if not x["keep"] for z in ([x] if x["twin"] is None else [x, mirrored(x)]) if np.prod(z["z"]) > 2 * np.prod(q["z"])]
        for _ in range(12):
            p = q["c"] + q["out"] * float(np.abs(q["out"] @ q["R"]) @ q["z"]) * 0.2
            if not any(holds(z, p) for z in others):
                break
            q["c"] = q["c"] + q["out"] * 0.012 * far
        # (and one that hangs in the air beside a slimmer head: back to its skin)
        deep = float(np.abs(q["out"] @ q["R"]) @ q["z"]) * 0.4
        if others and not any(holds(z, q["c"] - q["out"] * deep) for z in others):
            for i in range(1, 15):
                p = q["c"] - q["out"] * 0.01 * far * i
                if any(holds(z, p - q["out"] * deep) for z in others):
                    q["c"] = p
                    break
    if not done and L:
        # (thinner than a pixel from every side: still there)
        L = sorted(L, key=lambda q: -float(np.sort(q["z"])[1:].prod()) * q["fit"])[: max(1, most // 3)]
        done = [dict(q, worth=1e-6 / (i + 1)) for i, q in enumerate(L)]
    done.sort(key=lambda q: -q["worth"])
    # (never more than a quarter of them is there to be kept at all cost)
    room = max(2, most // 4)
    for q in done:
        if q["keep"]:
            j = 1 if q["twin"] is None else 2
            q["keep"] = room >= j
            room -= j
    return done


def cut(L, most):
    """no more than `most` solids: the kept ones and what counts most (a pair counts as two)"""
    n = sum((1 if q["twin"] is None else 2) for q in L if q["keep"])
    out = []
    for q in L:
        k = 1 if q["twin"] is None else 2
        if q["keep"]:
            out.append(q)
        elif n + k <= most:
            out.append(q)
            n += k
    return out


def mirrored(q):
    """the other one of a pair"""
    F = np.diag([-1.0, 1, 1])
    p = dict(q)
    p["c"] = q["c"] * (-1, 1, 1)
    if q["shape"] == "CornerWedge":
        # (its mirror image is itself turned a quarter: X and Z change places)
        S = np.array([[0, 0, -1.0], [0, 1, 0], [-1, 0, 0]])
        p["R"] = F @ q["R"] @ S
        p["z"] = q["z"][[2, 1, 0]]
    else:
        p["R"] = F @ q["R"] @ F
    p["group"], p["twin"] = q["twin"], None
    return p


def flat(L):
    """every solid by itself, pairs side by side"""
    out = []
    for q in L:
        out.append(q)
        if q["twin"] is not None:
            out.append(mirrored(q))
    return out


# ── the packed list ──────────────────────────────────────────────────────────
def quat(R):
    """x, y, z, w of a turn"""
    m = np.asarray(R, float)
    q = np.empty(4)
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1.0) * 2
        q[3] = 0.25 * s
        q[0], q[1], q[2] = (m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s
    else:
        i = int(np.argmax(np.diag(m)))
        j, k = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(max(1e-12, 1.0 + m[i, i] - m[j, j] - m[k, k])) * 2
        q[i] = 0.25 * s
        q[3] = (m[k, j] - m[j, k]) / s
        q[j], q[k] = (m[j, i] + m[i, j]) / s, (m[k, i] + m[i, k]) / s
    return q / np.linalg.norm(q)


def pack_turn(R):
    q = quat(R)
    i = int(np.argmax(np.abs(q)))
    if q[i] < 0:
        q = -q
    r = i << 30
    for n, k in enumerate(k for k in range(4) if k != i):
        r |= int(np.clip(round(q[k] / 0.70710678 * 511) + 512, 1, 1023)) << (20 - 10 * n)
    return r


def encode(L, palette=None):
    """One list as bytes (little-endian; shared/Hunter/Solids reads it):
    u8 version 1, u8 flags (1: colours inside, 2: tones), u16 rows (a row with a twin is two solids),
    f32 the size of a step in studs, then with flag 1: u8 colours, for each r, g, b, look, clear*255;
    then for every row, one kind of number after another: u8 shape + 8 keep + 16 twin, u8 paint, (flag 2)
    u8 tone*126, u8 group, u8 the twin's group (rows with a twin only), i16 x, i16 y, i16 z of its middle,
    u16 x, y, z of its size (all in steps), u32 its turn: the greatest of x y z w's number << 30, the
    other three as (value / 0.7071 * 511 + 512) << 20, 10, 0.
    palette given: rows name its numbers and the colours stay with whoever calls."""
    n = len(L)
    far = max([1e-6] + [float(np.abs(q["c"]).max()) for q in L] + [float(q["z"].max()) for q in L])
    step = far / 4095.0
    own = palette is None
    inks, pn = [], []
    for q in L:
        if own:
            c = (tuple(int(x) for x in q["rgb"]), q["look"], round(q["clear"] * 255))
            k = next((i for i, x in enumerate(inks) if x[1:] == c[1:] and max(abs(a - b) for a, b in zip(x[0], c[0])) <= 5), None)
            if k is None:
                k = len(inks)
                inks.append(c)
            pn.append(k)
        else:
            pn.append(q["paint"])
    tones = any(abs(q["tone"] - 1) > 0.004 for q in L)
    b = bytearray(struct.pack("<BBHf", 1, (1 if own else 0) | (2 if tones else 0), n, step))
    if own:
        b.append(len(inks))
        for c, look, clear in inks:
            b += bytes([*c, LOOKS.index(look), clear])
    b += bytes(SHAPES.index(q["shape"]) | (8 if q["keep"] else 0) | (16 if q["twin"] is not None else 0) for q in L)
    b += bytes(pn)
    if tones:
        b += bytes(int(np.clip(round(q["tone"] * 126), 0, 255)) for q in L)
    b += bytes(int(q["group"]) for q in L)
    b += bytes(int(q["twin"]) for q in L if q["twin"] is not None)
    for a in range(3):
        b += struct.pack("<%dh" % n, *(int(round(q["c"][a] / step)) for q in L))
    for a in range(3):
        b += struct.pack("<%dH" % n, *(max(1, int(round(q["z"][a] / step))) for q in L))
    b += struct.pack("<%dI" % n, *(pack_turn(q["R"]) for q in L))
    return bytes(b)


def write(path, lists, palette=None, note=""):
    """a module of lists: { name = { packed length, length, "text" }, ... }"""
    import pack_kit as pk

    rows = []
    for name in sorted(lists):
        raw = encode(lists[name], palette)
        z = pk.deflate(raw)
        rows.append("\t[%s] = { %d, %d, %s }," % (json.dumps(name), len(z), len(raw), pk.lua_str(pk.text85(z))))
    s = "-- MADE BY tools/blender/fit_solids.py, never by hand: meshes as Roblox's own shapes (Hunter/Solids)." + (" " + note if note else "") + "\nreturn {\n" + "\n".join(rows) + "\n}\n"
    open(path, "w").write(s)
    return len(s)


def draw(L, palette=None, FLIP=(1, 1, 1)):
    """for mk_paint: [(corners, faces, colour of each face, base, material)]"""
    import mk_core as K

    out = []
    for q in flat(L):
        x, y, z = np.asarray(q["z"]) / 2
        if q["shape"] == "Ball":
            g = K.blob("x", (0, 0, 0), (x, y, z), seg=(8, 14), k=2)
        elif q["shape"] == "Cylinder":
            g = K.lathe("x", [(-x, y), (x, y)], n=14).rot("z", -90)
        elif q["shape"] == "Wedge":
            g = K.hull("x", [(-x, -y, -z), (x, -y, -z), (-x, -y, z), (x, -y, z), (-x, y, z), (x, y, z)])
        elif q["shape"] == "CornerWedge":
            g = K.hull("x", [(-x, -y, -z), (x, -y, -z), (-x, -y, z), (x, -y, z), (x, y, -z)])
        else:
            g = K.block("x", (0, 0, 0), q["z"], 0.0)
        col = K.shade(q["rgb"], q["tone"])
        out.append(((np.array(g.v) @ np.asarray(q["R"]).T + q["c"]) * np.array(FLIP, float), g.f, [col] * len(g.f), (255, 255, 255), "Neon" if q["look"] == "glow" else "SmoothPlastic"))
    return out


def _one(x):
    name, m, most = x
    pal = [ink(p[:3], *(p[3:4] or [""]), *(p[4:5] or [0.0]), *(p[5:6] or [False])) for p in m.get("palette") or [[163, 162, 165]]]
    return name, fit(m["v"], m["t"], m.get("paint"), pal, m.get("group"), m.get("tone"), most=int(m.get("most", most)), hard=m.get("hard"))


def main(src, dst, most=60):
    import multiprocessing as mp

    M = json.load(open(src))
    out = {}
    with mp.get_context("fork").Pool(int(os.environ.get("MK_JOBS", "3"))) as pool:
        for name, L in pool.imap_unordered(_one, [(k, m, most) for k, m in M.items()], 4):
            out[name] = L
    n = write(dst, out)
    print("%d meshes, %d solids, %d KB" % (len(out), sum(len(flat(L)) for L in out.values()), n // 1024))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 60)

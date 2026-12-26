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
    FS.write(path, {name: L, ...}, palette=None)     a Luau module for shared/Hunter/Solids
    FS.encode(L, palette=None) -> bytes              one list, to put in a pack of your own
    FS.draw(L, palette) -> [(corners, faces, colours, _, material)]     for mk_paint (pictures)

FROM A SHELL
    python fit_solids.py in.json out.luau [most]
        in.json  { name: { "v": [[x,y,z],..], "t": [[a,b,c],..], "paint": [..], "palette": [[r,g,b,look,clear,keep],..], "group": [..], "most": n }, .. }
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
                T = np.stack([np.cross(y, z), y, z], 1)
                out.append(("Wedge", box & (U[:, b] * sb <= U[:, d] * sd), T, np.abs(T).T @ np.ones(3), 0.98))
    for a in range(3):
        for sa in (1, -1):
            y = E3[a] * sa
            for q in range(4):
                x = [E3[(a + 1) % 3], E3[(a + 2) % 3], -E3[(a + 1) % 3], -E3[(a + 2) % 3]][q]
                z = np.cross(x, y)
                # Roblox's corner wedge: a square foot, its tip over the corner (+X, -Z)
                X, Y, Z = U @ x, U @ y, U @ z
                out.append(("CornerWedge", box & (X >= Y) & (Z <= -Y), np.stack([x, y, z], 1), np.ones(3), 0.93))
    return out


UNIT = _unit_shapes()
MASKS = np.array([u[1] for u in UNIT], np.float32)
PRIOR = np.array([u[4] for u in UNIT])
RAD = np.stack([np.hypot(U[:, (a + 1) % 3], U[:, (a + 2) % 3]) for a in range(3)])


def unit(v):
    n = float(np.linalg.norm(v))
    return np.asarray(v, float) / n if n > 1e-12 else np.array([0.0, 1.0, 0.0])


def turned(a, b):
    """the smallest turn that takes direction a to b"""
    a, b = unit(a), unit(b)
    v, c = np.cross(a, b), float(a @ b)
    if c < -0.999999:
        p = unit(np.cross(a, (1, 0, 0) if abs(a[0]) < 0.9 else (0, 1, 0)))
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
        n = np.cross(b - a, c - a)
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
        self.volume = float(self.solid.sum() * np.prod(self.cell))
        # (a sheet, rolled or draped: its inside is nothing to fill)
        self.open = self.solid.sum() < 12 or self.volume < 0.02 * self.all / 2 * float(np.sort(d)[1])

    def inside(self, W):
        i = np.floor((W @ self.ax.T - self.lo) / self.cell).astype(int)
        ok = ((i >= 0) & (i < G)).all(1)
        out = np.zeros(len(W), bool)
        out[ok] = self.solid[i[ok, 0], i[ok, 1], i[ok, 2]]
        return out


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
        self.best = None
        if len(self.pts) < 3 or self.area <= 0:
            return
        self.fit(hint)
        self.E = (1 - min(1, self.best[0])) * self.area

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
            u0 = unit(np.cross(n, (0, 1, 0) if abs(n[1]) < 0.9 else (1, 0, 0)))
            v0 = np.cross(n, u0)
            x, y = self.pts @ u0, self.pts @ v0
            A = [np.arctan2(float(q @ v0), float(q @ u0)) for q in d if np.linalg.norm(q - n * (q @ n)) > 0.3 * np.linalg.norm(q)]
            A = np.array(A + [0.0]) % (np.pi / 2)
            cs, sn = np.cos(A)[:, None], np.sin(A)[:, None]
            a, b = x * cs + y * sn, -x * sn + y * cs
            s = np.ptp(a, 1) * np.ptp(b, 1)
            k = int(np.argmin(s))
            u = u0 * np.cos(A[k]) + v0 * np.sin(A[k])
            out.append(np.stack([u, np.cross(n, u), n], 1))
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
        for R in self.frames(hint):
            q = self.pts @ R
            lo, hi = q.min(0), q.max(0)
            half = np.maximum((hi - lo) / 2, 1e-4)
            c = R @ ((lo + hi) / 2)
            W = (U * half) @ R.T + c
            ins = L.inside(W)
            mine = ins.copy()
            for n, d in self.cuts:
                mine &= W @ n <= d
            m = float(mine.sum())
            if m < 6:
                if self.best is None:
                    self.best = (0.4, "Block", c, R, 2 * half)
                continue
            free = ins & ~mine  # (the other side of a cut: another shape's, filling it does no harm)
            m1, f1 = mine.astype(np.float32), (~free).astype(np.float32)
            both = MASKS @ m1
            s = both / (MASKS @ f1 + m - both) * PRIOR
            k = int(np.argmax(s))
            self.take(s[k], UNIT[k][0], c, R @ UNIT[k][2], 2 * half * UNIT[k][3] if UNIT[k][0] in ("Block", "Ball") else 2 * np.abs(UNIT[k][2]).T @ half)
            for a in range(3):
                b, d = half[(a + 1) % 3], half[(a + 2) % 3]
                if min(b, d) < 0.62 * max(b, d):
                    continue
                X = U * half
                r2 = X[:, (a + 1) % 3] ** 2 + X[:, (a + 2) % 3] ** 2
                on = np.abs(U[:, a]) <= 1
                for f in (0.94, 1.0, 1.06):
                    r = np.sqrt(b * d) * f
                    k = (on & (r2 <= r * r)).astype(np.float32)
                    x = float(k @ m1)
                    T = np.stack([E3[a], E3[(a + 1) % 3], E3[(a + 2) % 3]], 1)
                    self.take(x / (float(k @ f1) + m - x) * 1.01, "Cylinder", c, R @ T, 2 * np.array([half[a], r, r]))
                # a claw, a thorn, a tooth: a corner wedge leaned so that its tip is over its foot's middle
                for sa in (1, -1):
                    end = mine & (U[:, a] * sa > 0.45)
                    foot = mine & (U[:, a] * sa < -0.45)
                    if foot.sum() < 4 or end.sum() > 0.42 * foot.sum() or half[a] < 1.1 * max(b, d):
                        continue
                    h = 2 * half[a]
                    w = min(np.sqrt(b * d) * 1.7, h * 0.6)
                    y = np.sqrt(h * h - w * w / 2)
                    e = np.array([w / 2, y, -w / 2])
                    Q = turned(e, R @ E3[a] * sa)
                    at = c - R @ E3[a] * sa * half[a] + Q @ np.array([0, y / 2, 0])
                    X = (W - at) @ Q / np.array([w / 2, y / 2, w / 2])
                    k = ((np.abs(X) <= 1).all(1) & (X[:, 0] >= X[:, 1]) & (X[:, 2] <= -X[:, 1])).astype(np.float32)
                    x = float(k @ m1)
                    self.take(x / (float(k @ f1) + m - x) * 1.3, "CornerWedge", at, Q, np.array([w, y, w]))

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
            thick = max(2 * half[2] * 0.6, 0.03 * half[0], 0.02)
            self.take(m / occ.size * flat, "Block", c, R, np.array([2 * half[0], 2 * half[1], thick]))
            for sx in (1, -1):
                for sy in (1, -1):
                    t = Y * sy <= X * sx
                    y, z = E3[1] * sy, E3[0] * sx
                    self.take((occ & t).sum() / max(1, (occ | t).sum()) * flat, "Wedge", c, R @ np.stack([np.cross(y, z), y, z], 1), np.array([thick, 2 * half[1], 2 * half[0]]))

    def take(self, s, shape, c, R, z):
        if self.best is None or s > self.best[0]:
            self.best = (float(s), shape, np.asarray(c, float), np.asarray(R, float), np.asarray(z, float))

    def split(self):
        """(how much better, the two halves) of the best cut, or None"""
        if self.best is None:
            return None
        R = self.best[3]
        if self.best[1] == "CornerWedge":
            R = self.frames(None)[0]
        q = self.pts @ R
        lo, hi = q.min(0), q.max(0)
        d = hi - lo
        o = np.argsort(-d)
        tries = [(o[0], f) for f in (0.2, 0.35, 0.5, 0.65, 0.8)] + [(o[1], f) for f in (0.33, 0.5, 0.67)]
        if d[o[2]] > 0.4 * d[o[0]]:
            tries += [(o[2], 0.5)]
        best = None
        for a, f in tries:
            n = R[:, a]
            at = lo[a] + d[a] * f
            A = Cell(self.lump, self.cuts + ((n, at),), R)
            B = Cell(self.lump, self.cuts + ((-n, -at),), R)
            if A.best is None or B.best is None:
                continue
            e = A.E + B.E
            if best is None or e < best[0]:
                best = (e, A, B)
        if best is None or best[0] > 0.82 * self.E:
            return None
        return self.E - best[0], best[1], best[2]


# ── the whole mesh ───────────────────────────────────────────────────────────
ROUND = [((x, y, z), 1.0) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if abs(x) + abs(y) + abs(z) in (1, 3)]


def seen(P, views, N=150):
    """how much of each triangle is to be seen, all views together (1: a whole picture)"""
    lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0)
    mid, far = (lo + hi) / 2, max(1e-9, float(np.linalg.norm(hi - lo)))
    out = np.zeros(len(P))
    for way, w in views:
        f = -unit(np.asarray(way, float))
        r = unit(np.cross(f, (0, 1, 0) if abs(f[1]) < 0.95 else (1, 0, 0)))
        u = np.cross(r, f)
        q = (P - mid) @ np.stack([r, u, f], 1)
        x, y, z = q[..., 0] / far * N + N / 2, q[..., 1] / far * N + N / 2, q[..., 2]
        depth, who = np.full((N, N), np.inf), np.full((N, N), -1, np.int32)
        t = np.ascontiguousarray(np.stack([x, y, z], -1).reshape(-1, 9), np.float64)
        lib().zbuf(len(t), t.ctypes.data_as(_D), N, depth.ctypes.data_as(_D), who.ctypes.data_as(_I))
        ids, c = np.unique(who[who >= 0], return_counts=True)
        out[ids] += c * w / max(1, int((who >= 0).sum()))
    return out / max(1e-9, sum(w for _, w in views))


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


def fit(v, t, paint=None, palette=None, group=None, tone=None, most=60, views=None, keep=None, mirror=True, detail=1.0):
    """see the top of this file. keep: a yes or no for every triangle, beside the palette's. mirror: lumps that
    are each other's mirror image across X are fitted once, and packed once"""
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
    T, paint, group = T[ok], paint[ok], group[ok]
    tone_ = None if tone is None else np.asarray(tone, float)[ok]
    flag = np.array([palette[p][3] for p in paint], bool)
    if keep is not None:
        flag |= np.asarray(keep, bool)[ok]
    if not len(T):
        return []
    vis = seen(P[T], views or ROUND)
    LS = lumps(P, T, group)
    # pairs that mirror each other: fitted once
    twin, sig = {}, {}
    if mirror:
        for i, ks in enumerate(LS):
            q = P[np.unique(T[ks])]
            s = lambda q: (len(ks), len(q), *np.round(q.mean(0) / far * 400).astype(int), *np.round(q.std(0) / far * 400).astype(int))  # noqa: E731,B023
            a, b = s(q), s(q * (-1, 1, 1))
            j = sig.get(b)
            if j is not None and j not in twin.values() and a != b:
                twin[i] = j
                continue
            sig[a] = i
    # every lump one shape
    cells, one = [], {}
    for i, ks in enumerate(LS):
        if i in twin:
            continue
        tv = np.unique(T[ks])
        back = np.full(len(P), -1)
        back[tv] = np.arange(len(tv))
        L = Lump(P[tv], back[T[ks]], ks)
        c = Cell(L)
        if c.best is None:
            continue
        L.vis = vis[ks] / np.maximum(L.area, 1e-12)
        L.share = 1.0
        if i in twin.values():
            j = next(a for a, b in twin.items() if b == i)
            L.twin = int(group[LS[j][0]])
            L.vis = (L.vis + (vis[LS[j]].sum() / max(L.all, 1e-12))) / 2
        else:
            L.twin = None
        L.group = int(group[ks[0]])
        cells.append(c)
    see = lambda c: float((c.lump.sw * c.lump.vis[c.lump.sown])[c.on].sum())  # noqa: E731
    count = lambda c: 1 if c.lump.twin is None else 2  # noqa: E731
    for c in cells:
        c.see = see(c)
    # cut in two where that shows most, as long as it is worth more than the least shape that still has room
    todo = sorted((c for c in cells if c.see > 0.004), key=lambda c: -(c.see * (1 - c.best[0])))
    n = sum(count(c) for c in cells)
    guard = 0
    while todo and guard < most * 2:
        guard += 1
        c = todo.pop(0)
        order = sorted((x.see for x in cells), reverse=True)
        k = 0
        for x in sorted(cells, key=lambda x: -x.see):
            k += count(x)
            if k >= most:
                break
        least = x.see if k >= most else 0.0
        if c.see * (1 - c.best[0]) < max(0.0016 / detail, least * 0.9):
            break
        if c.best[0] > 0.6:
            continue
        s = c.split()
        if s is None:
            continue
        gain = s[0] / c.area * c.see
        if gain < max(0.0011 / detail, least * 0.8):
            continue
        cells.remove(c)
        for h in s[1:]:
            h.see = see(h)
            cells.append(h)
            if h.see > 0.004:
                todo.append(h)
        todo.sort(key=lambda c: -(c.see * (1 - c.best[0])))
        n += count(c)
    # what colour each is, and in what order they count
    out = []
    rgb = np.array([p[0] for p in palette], float)
    for c in cells:
        L = c.lump
        on = c.on
        tri = L.tid[L.sown[on]]
        w = L.sw[on] * (0.15 + L.vis[L.sown[on]] / max(1e-12, L.vis.max()))
        a = np.bincount(paint[tri], w, len(palette))
        top = int(np.argmax(a))
        if tone_ is None:
            # (paints much like it are one with it)
            like = np.array([palette[k][1] == palette[top][1] and np.linalg.norm(rgb[k] - rgb[top]) < 60 for k in range(len(palette))])
            a2 = a * like
            colour = tuple(np.round((rgb * a2[:, None]).sum(0) / a2.sum()).astype(int).tolist())
            tn = 1.0
        else:
            colour = palette[top][0]
            tn = float(np.average(tone_[tri], weights=w))
        s, shape, at, R, z = c.best
        q = dict(shape=shape, c=at, R=R, z=np.maximum(z, 0.02), paint=top, rgb=colour, look=palette[top][1], clear=palette[top][2], tone=tn, group=L.group, keep=bool(np.average(flag[tri], weights=L.sw[on]) > 0.5), see=c.see, fit=s, twin=None)
        q["worth"] = q["see"] ** 0.85 * (3.0 if q["keep"] else 1.4 if q["look"] == "glow" else 1.0)
        if L.twin is not None:
            q["twin"] = L.twin
        out.append(q)
    out.sort(key=lambda q: -q["worth"])
    # (never more than a quarter of them is there to be kept at all cost)
    room = max(2, most // 4)
    for q in out:
        if q["keep"]:
            k = 1 if q["twin"] is None else 2
            q["keep"] = room >= k
            room -= k
    return cut(out, most)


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
    return name, fit(m["v"], m["t"], m.get("paint"), pal, m.get("group"), m.get("tone"), most=int(m.get("most", most)))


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

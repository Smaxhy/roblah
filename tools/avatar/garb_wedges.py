"""
THE CLOTHES' SHAPES FOR WHEN NO MESH MAY BE BUILT (BitLeveling): writes src/shared/Hunter/GarbWedgePack.
Every piece of the wardrobe (Hunter/GarbPack) as Roblox's own blocks, wedges, balls and rods. Three ways are
tried at many sizes: blocks round its limb with the rest folded or in plates (tools/avatar/garb_cut.luau),
tools/blender/fit_solids.py as it is, and that again with the shells filled up (the limb is in them). Each is
drawn beside the real one from all round, and the pack keeps what comes nearest to it for its number of parts:
one to look at closely, one from further off, one from across the street. Run it after tools/blender/garb/make.py;
it takes some minutes.

    python tools/avatar/garb_wedges.py [all | patterns with commas between] [the pack's folder]
    python tools/avatar/garb_wedges.py more                       the second pack's (GarbPack/More), in files of their own
    python tools/avatar/garb_wedges.py late                       the late book's (GarbPack/Late: garb/make.py --late)
    python tools/avatar/garb_wedges.py carnival                   the carnival's (GarbPack/Carnival), the same way
    python tools/avatar/garb_wedges.py names,... sheet.png      only draws them: real, near, low, far
    python tools/avatar/garb_wedges.py missing                    only what has no shape yet, in both packs: beads, rivets,
                                                                  laces, cords, lit lines (fine: a part for each bit)
"""
import ctypes
import glob
import json
import multiprocessing as mp
import os
import pickle
import re
import struct
import subprocess
import sys
import tempfile

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "blender"))
import fit_solids as FS  # noqa: E402
import pack_kit as pk  # noqa: E402

LIMB = {"arm": (0.5, 1, 0.5), "leg": (0.5, 1, 0.5), "torso": (1, 1, 0.5), "head": (0.6, 0.625, 0.6)}
D = {c: i for i, c in enumerate(pk.ALPHABET)}


def untext(t):
    out = bytearray()
    for i in range(0, len(t), 5):
        u = 0
        for c in t[i : i + 5]:
            u = u * 85 + D[c]
        out += struct.pack("<I", u & 0xFFFFFFFF)
    return bytes(out)


# ── shapes as triangles ───────────────────────────────────────────────────────
def fan(P, F):
    return np.array([[P[a], P[b], P[c]] for f in F for a, b, c in [(f[0], f[i], f[i + 1]) for i in range(1, len(f) - 1)]], float)


BLOCK = fan([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
WEDGE = fan([(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)], [(0, 1, 3, 2), (2, 3, 5, 4), (0, 4, 5, 1), (0, 2, 4), (1, 5, 3)])
CORNER = fan([(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, -1)], [(0, 1, 3, 2), (0, 4, 1), (1, 4, 3), (3, 4, 2), (2, 4, 0)])


def _round():
    n, m = 14, 8
    P = lambda i, j: (np.sin(np.pi * j / m) * np.cos(2 * np.pi * i / n), np.cos(np.pi * j / m), np.sin(np.pi * j / m) * np.sin(2 * np.pi * i / n))  # noqa: E731
    ball = [q for i in range(n) for j in range(m) for q in ([P(i, j), P(i, j + 1), P(i + 1, j + 1)], [P(i, j), P(i + 1, j + 1), P(i + 1, j)])]
    C = lambda i, x: (x, np.cos(2 * np.pi * i / n), np.sin(2 * np.pi * i / n))  # noqa: E731
    rod = [q for i in range(n) for q in ([C(i, -1), C(i + 1, -1), C(i + 1, 1)], [C(i, -1), C(i + 1, 1), C(i, 1)], [(-1, 0, 0), C(i, -1), C(i + 1, -1)], [(1, 0, 0), C(i, 1), C(i + 1, 1)])]
    return np.array(ball, float), np.array(rod, float)


BALL, ROD = _round()
UNIT = {"Block": BLOCK, "Wedge": WEDGE, "CornerWedge": CORNER, "Ball": BALL, "Cylinder": ROD}


def _head():
    """Roblox's head: a drum with round edges"""
    n, m = 20, 10
    c = lambda a: np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.45  # noqa: E731
    P = [[(0.625 * abs(c(b)) * np.cos(a), 0.625 * np.sign(np.sin(b)) * abs(np.sin(b)) ** 0.45, 0.625 * abs(c(b)) * np.sin(a)) for a in np.linspace(0, 2 * np.pi, n + 1)] for b in np.linspace(-np.pi / 2, np.pi / 2, m + 1)]
    return np.array([q for j in range(m) for i in range(n) for q in ([P[j][i], P[j + 1][i], P[j + 1][i + 1]], [P[j][i], P[j + 1][i + 1], P[j][i + 1]])], float)


BODY = {k: BLOCK * np.array(h) * 0.97 for k, h in LIMB.items() if k != "head"}
BODY["head"] = _head()


def of_solids(L):
    T, tone = [], []
    for q in L:
        t = (UNIT[q["shape"]] * np.asarray(q["z"]) / 2) @ np.asarray(q["R"]).T + q["c"]
        T.append(t)
        tone += [q["tone"]] * len(t)
    return (np.concatenate(T), np.array(tone)) if T else (np.zeros((0, 3, 3)), np.zeros(0))


def of_text(text, at, size):
    """garb_cut.luau's pack8: a few triangles, and plates -> triangles, tones"""
    b = untext(text)
    nv, nt, n_p = b[0], b[1], b[2]
    al = nv + n_p * 3
    p = np.frombuffer(b, "<u2", al * 3, 3).reshape(3, al).T / 65535.0 - 0.5
    p = p * 1.125 * size + at
    o = 3 + al * 6
    sh = np.frombuffer(b, np.uint8, nv + n_p, o) / 255.0
    o += nv + n_p
    tri = np.frombuffer(b, np.uint8, nt * 3, o).reshape(-1, 3)
    o += nt * 3
    thick = np.frombuffer(b, np.uint8, n_p, o) / 200.0
    T, tone = [p[tri]], list(sh[tri].mean(1))
    for i in range(n_p):
        a, x, y = p[nv + i * 3 : nv + i * 3 + 3]
        x, y, m = x - a, y - a, (x + y) / 2
        k = np.cross(x, y)
        k = k / max(1e-9, np.linalg.norm(k)) * thick[i]
        if k @ m < 0:
            k = -k
        c = m - k / 2
        T.append(BLOCK @ np.stack([x / 2, y / 2, k / 2]) + c)
        tone += [sh[nv + i]] * len(BLOCK)
    return np.concatenate(T), np.array(tone)


# ── pictures ──────────────────────────────────────────────────────────────────
SUN = [(np.array(v, float) / np.linalg.norm(v), k) for v, k in (((-0.5, 0.8, -0.6), 0.62), ((0.8, 0.3, 0.5), 0.28))]
VIEWS = [((0, 0.15, 1), 3), ((0, 0.15, -1), 3), ((1, 0.1, 0), 2), ((0.8, 0.35, 0.75), 2), ((-0.8, 0.35, 0.75), 2), ((0.8, 0.35, -0.75), 2), ((-0.8, 0.35, -0.75), 2), ((0.2, 1, 0.3), 1)]
_D, _I = ctypes.POINTER(ctypes.c_double), ctypes.POINTER(ctypes.c_int)


def picture(T, tone, limb, way, mid, far, N):
    """-> what is drawn there (0 nothing, 1 the limb, 2 the piece), how bright"""
    body = BODY[limb]
    al = np.concatenate([body, T])
    f = -FS.unit(np.asarray(way, float))
    r = FS.unit(np.cross(f, (0, 1, 0) if abs(f[1]) < 0.95 else (1, 0, 0)))
    u = np.cross(r, f)
    q = (al - mid) @ np.stack([r, u, f], 1)
    q[..., 0] = q[..., 0] / far * N + N / 2
    q[..., 1] = N / 2 - q[..., 1] / far * N
    depth, who = np.full((N, N), np.inf), np.full((N, N), -1, np.int32)
    t = np.ascontiguousarray(q.reshape(-1, 9), np.float64)
    FS.lib().zbuf(len(t), t.ctypes.data_as(_D), N, depth.ctypes.data_as(_D), who.ctypes.data_as(_I))
    n = np.cross(al[:, 1] - al[:, 0], al[:, 2] - al[:, 0])
    n /= np.maximum(1e-12, np.linalg.norm(n, axis=1))[:, None]
    n = np.where((n @ f)[:, None] > 0, -n, n)
    lit = 0.32 + sum(k * np.maximum(0, n @ s) for s, k in SUN)
    lit[: len(body)] *= 0.6
    lit[len(body) :] *= 0.35 + 0.65 * tone
    k = np.where(who < 0, 0, np.where(who < len(body), 1, 2))
    return k, np.where(who < 0, 0, lit[who])


def soft(a):
    """each pixel with its eight neighbours: an edge a pixel off is nearly right"""
    p = np.zeros((a.shape[0] + 2, a.shape[1] + 2), np.float32)
    p[1:-1, 1:-1] = a
    p = p[:-2] + p[1:-1] + p[2:]
    return (p[:, :-2] + p[:, 1:-1] + p[:, 2:]) / 9


def look(T, tone, limb, mid, far, N=72, views=VIEWS):
    """its pictures from all round: how much each counts, where the air is, where the piece, how bright"""
    out = []
    for v, w in views:
        k, l = picture(T, tone, limb, v, mid, far, N)
        on = k == 2
        out.append((w, k == 0, soft(on), soft(l * on), int(on.sum())))
    return out


def apart(a, b):
    """how unlike two sets of pictures are: 0 the same, 1 nothing of it there"""
    e, w = 0.0, 0.0
    for (k, aa, ona, la, na), (_, ab, onb, lb, _) in zip(a, b):
        # (its outline against the air counts more than its edge on its own limb)
        e += k * float((np.abs(ona - onb) * np.where(aa != ab, 1.0, 0.6) + np.abs(la - lb) * 0.8).sum())
        w += k * max(12, na)
    return e / w


# ── one shape ─────────────────────────────────────────────────────────────────
STEPS = (1, 2, 3, 4, 6, 8, 11, 15, 20, 28, 38, 48, 64)
# what a part more has to make better (square studs of the picture): to look at closely, further off, far
EACH = (0.0025, 0.005, 0.01, 0.02, 0.045)
# (hanging cloth is folds, all flat: a ball at a robe's hem is an egg)
CLOTH = re.compile(r"^(?!.*fur)(w_(robe|skirt|tails|cape|coat|tabard|mantle|sleeve|sash|vest|apron|hood|poncho|kimono|dress|pleat)|.*_(cloak|cape|coat|skirt|robe|tabard|banner|scarf|tails|sash)\w*\.)")
# plate and what's cut from metal or stone: rather blocks and wedges than balls
HARD = re.compile(r"^(a_|s_|sg_|g_|gw_|b_pad_(plate|spike|crystal)|b_thigh_plate|b_band_plate|b_rig_(guard|core)|lord_\w+\.(metal|gem|trim|plate|second)|.*\.(metal|gem|gold|armor|iron|steel)$)")

FUR = re.compile(r"fur(?!nace)|feather")


def hardness(name):
    """how much rather blocks and wedges than balls (tools/blender/fit_solids.py)"""
    return 1.2 if CLOTH.match(name) else 0.3 if HARD.match(name) else 0


SHEET = [False]


def hull(P):
    """the convex solid round some points, as triangles turned outward"""
    P = np.unique(np.round(P, 4), axis=0)
    if len(P) < 4:
        return None
    a = int(np.argmin(P[:, 0]))
    b = int(np.argmax(np.linalg.norm(P - P[a], axis=1)))
    d = np.linalg.norm(np.cross(P - P[a], P[b] - P[a]), axis=1)
    c = int(np.argmax(d))
    n = np.cross(P[b] - P[a], P[c] - P[a])
    h = (P - P[a]) @ n
    e = int(np.argmax(np.abs(h)))
    if d[c] < 1e-4 or abs(h[e]) < 1e-7:
        return None
    if h[e] > 0:
        b, c = c, b
    F = [(a, b, c), (a, c, e), (c, b, e), (b, a, e)]
    N = lambda f: np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])  # noqa: E731
    W = [(f, FS.unit(N(f))) for f in F]
    for _ in range(len(P)):
        best, far = None, 1e-4
        ns = np.array([w[1] for w in W])
        os_ = np.array([w[1] @ P[w[0][0]] for w in W])
        h = (P @ ns.T - os_).max(1)
        best = int(np.argmax(h))
        far = h[best]
        if far <= 2e-3:
            break
        p = P[best]
        gone = [w for w in W if w[1] @ (p - P[w[0][0]]) > 1e-6]
        W = [w for w in W if w[1] @ (p - P[w[0][0]]) <= 1e-6]
        E = {(f[i], f[(i + 1) % 3]) for f, _ in gone for i in range(3)}
        for x, y in E:
            if (y, x) not in E:
                f = (x, y, best)
                n = N(f)
                if np.linalg.norm(n) > 1e-10:
                    W.append((f, FS.unit(n)))
    return P, np.array([w[0] for w in W])


def filled(v, t, tone, h):
    """a shell round its limb (a pauldron, a boot, a breastplate) filled up: the limb is in it anyway"""
    _, first, to = np.unique(np.round(v / 1e-3).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    P, T = v[first], to.reshape(-1)[t]
    V, F, K, n, did = [], [], [], 0, False
    for ks in FS.lumps(P, T, np.zeros(len(T), int)):
        q = P[np.unique(T[ks])]
        a = np.linalg.norm(np.cross(P[T[ks, 1]] - P[T[ks, 0]], P[T[ks, 2]] - P[T[ks, 0]]), axis=1)
        H = hull(q) if (np.abs((q.min(0) + q.max(0)) / 2) < h + 0.1).all() and (np.abs(q) > h - 0.02).any() else None
        if H is not None:
            did = True
            V.append(H[0])
            F.append(H[1] + n)
            K.append(np.full(len(H[1]), float((tone[ks] * a).sum() / max(1e-9, a.sum()))))
        else:
            V.append(P)
            F.append(T[ks] + n)
            K.append(tone[ks])
        n += len(V[-1])
    return (np.concatenate(V), np.concatenate(F), np.concatenate(K)) if did else None


def polish(L, real, tone, limb, mid, far, only=None, views=None, rounds=5):
    """a few solids (only: the rows to move) moved and sized until their picture is as near to the real one's
    as they get"""
    N, views = 44, views or [VIEWS[i] for i in (0, 1, 2, 3, 6)]
    want = look(real, tone, limb, mid, far, N, views)
    L = [dict(q, c=np.array(q["c"], float), z=np.array(q["z"], float)) for q in L]
    move = L if only is None else [L[i] for i in only]
    still = of_solids(FS.flat([q for q in L if not any(q is x for x in move)]))

    def off():
        T, tn = of_solids(FS.flat(move))
        return apart(want, look(np.concatenate([still[0], T]), np.concatenate([still[1], tn]), limb, mid, far, N, views))

    e, step = off(), far * 0.05
    for _ in range(rounds):
        better = False
        for q in move:
            for key, k in (("c", 1), ("z", 1.6)):
                for a in range(3):
                    for d in (step * k, -step * k):
                        old = q[key].copy()
                        q[key][a] += d
                        if q["shape"] == "Cylinder" and key == "z" and a:
                            q["z"][3 - a] = q["z"][a]
                        x = off() if q["z"].min() > 0.02 else 9
                        if x < e - 1e-4:
                            e, better = x, True
                            break
                        q[key] = old
        if not better:
            step /= 2
    return L


HAIR = [((0, 0.1, -1), 4), ((0.75, 0.2, -0.8), 3), ((-0.75, 0.2, -0.8), 3), ((1, 0.1, 0), 2), ((-1, 0.1, 0), 2), ((0, 0.2, 1), 2), ((0.7, 0.4, 0.7), 1), ((-0.7, 0.4, 0.7), 1)]


def fitted(v, t, tone, limb, most, hard, views=None, cell=None):
    """tools/blender/fit_solids.py's list, its limb standing in the picture: what is in it is not looked at
    (cell: a number a triangle; what has another number is never one solid with it)"""
    body = BODY[limb]
    n = len(v)
    cell = [0] * len(t) if cell is None else [int(c) for c in cell]
    me = max(cell) + 1
    L = [q for q in FS.fit(
        np.concatenate([v, body.reshape(-1, 3)]), np.concatenate([t, np.arange(len(body) * 3).reshape(-1, 3) + n]),
        [0] * len(t) + [1] * len(body), [FS.ink((255, 255, 255)), FS.ink((70, 120, 60))], cell + [me] * len(body),
        np.concatenate([tone, np.ones(len(body))]), most=most + 2, hard=hard, views=views) if q["group"] != me]
    for q in L:
        q["group"] = 0
    return L


def diced(v, t):
    """an edge that runs round a hem or a plate, a ring, a chain: cut across, each piece is straight -> cells"""
    c = v[t].mean(1)
    lo, hi = v.min(0), v.max(0)
    d = np.maximum(hi - lo, 1e-6)
    o = np.argsort(-d)
    a, b = o[0], o[1]
    p = (c - lo) / d
    grid = lambda n, k: np.minimum((p[:, a] * n).astype(int), n - 1) * 8 + np.minimum((p[:, b] * k).astype(int), k - 1)  # noqa: E731
    # (round its middle)
    ang = np.arctan2((p[:, a] - 0.5) * d[a], (p[:, b] - 0.5) * d[b]) / (2 * np.pi) + 0.5
    ring = lambda n: np.minimum((ang * n).astype(int), n - 1)  # noqa: E731
    yield grid(3, 3)
    yield ring(8)
    yield grid(5, 4)
    yield ring(12)


def steps(L, most):
    """the list's beginnings, longer and longer: (how many solids, the rows)"""
    had, k, n = 0, 0, 0
    for a in STEPS:
        while k < len(L) and n + (1 if L[k]["twin"] is None else 2) <= min(a, most):
            n += 1 if L[k]["twin"] is None else 2
            k += 1
        if n > had:
            had = n
            yield n, L[:k]


def solid(shape, c, z, tone):
    return dict(shape=shape, c=np.array(c, float), R=np.eye(3), z=np.array(z, float), paint=0, tone=tone, group=0, keep=False, twin=None)


UP = np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1]], float)  # (a rod standing)


def scalp(locks, tone1, nape, real, tone, limb, mid, far, N=44):
    """a round cap over the crown (and nape: one lower round the back) under these locks: as low as it goes
    before it hangs over the brow or down the neck, and as high and wide as they stand off the head"""
    views = [HAIR[i] for i in (0, 1, 3, 5, 7)]
    want = look(real, tone, limb, mid, far, N, views)
    some = of_solids(FS.flat(locks[: max(8, len(locks) // 3)]))  # (it has to be right with few of them, too)

    def make(p):
        low, z, wide, high, neck, zn = p
        rod = lambda lo, hi, d, z: dict(solid("Cylinder", (0, (lo + hi) / 2, z), (hi - lo, d, d), tone1), R=UP)  # noqa: E731
        l = [rod(low, 0.42, 1.31, z), solid("Ball", (0, 0.42, z + wide), (1.33 + 2 * wide, 0.5 + 2 * high, 1.33 + 2 * wide), tone1)]
        return l + ([rod(neck, max(0.3, neck + 0.1), 1.29, zn)] if nape else [])

    def off(p):
        T, tn = of_solids(FS.flat(make(p)))
        return apart(want, look(np.concatenate([T, some[0]]), np.concatenate([tn, some[1]]), limb, mid, far, N, views))

    # (never out to where the locks are: they lie on it, it doesn't swallow them)
    P = real.reshape(-1, 3)
    side = np.abs(P[(P[:, 1] > 0.1) & (P[:, 1] < 0.6), 0])
    top = P[(np.abs(P[:, 0]) < 0.4) & (np.abs(P[:, 2]) < 0.4) & (P[:, 1] > 0.4), 1]
    wide = float(np.clip((np.quantile(side, 0.8) if len(side) else 0) - 0.665 - 0.07, 0, 0.3))
    high = float(np.clip((np.quantile(top, 0.7) if len(top) else 0) - 0.67 - 0.06, 0, 0.4))
    lo, hi, k = (-0.1, -0.02, 0, 0, -0.62, 0.04), (0.36, 0.08, wide, high, 0.2, 0.16), (1, 0.4, 0.7, 1, 1, 0.4)
    p = [0.26, 0.02, 0, min(high, 0.02), -0.3, 0.1]
    e = off(p)
    for step in (0.12, 0.06, 0.03):
        for _ in range(3):
            better = False
            for a in range(6 if nape else 4):
                for d in (step, -step):
                    q = list(p)
                    q[a] = float(np.clip(p[a] + d * k[a], lo[a], hi[a]))
                    x = off(q) if q != p else 9
                    if x < e - 1e-4:
                        p, e, better = q, x, True
                        break
            if not better:
                break
    return make(p) + locks


def plate(lo, hi, c, shade):
    """a pauldron as plate is made: a block with its upper edges cut slanting, out and to both sides, and their
    two corners -> 7 solids (the arm's outside is +x)"""
    (x0, y0, z0), (x1, y1, z1) = lo, hi
    m, xm, zm = y1 - c / 2, (x0 + x1 - c) / 2, (z0 + z1) / 2
    turn = lambda q, x, z: dict(q, R=np.array([[x[0], 0, z[0]], [0, 1, 0], [x[1], 0, z[1]]], float))  # noqa: E731
    return [
        solid("Block", ((x0 + x1) / 2, (y0 + y1 - c) / 2, zm), (x1 - x0, y1 - c - y0, z1 - z0), shade),
        solid("Block", (xm, m, zm), (x1 - c - x0, c, z1 - z0 - 2 * c), shade),
        # (a Wedge runs down to its -z, a CornerWedge is full at +x, -z)
        turn(solid("Wedge", (x1 - c / 2, m, zm), (z1 - z0 - 2 * c, c, c), shade), (0, 1), (-1, 0)),
        solid("Wedge", (xm, m, z0 + c / 2), (x1 - c - x0, c, c), shade),
        turn(solid("Wedge", (xm, m, z1 - c / 2), (x1 - c - x0, c, c), shade), (-1, 0), (0, -1)),
        turn(solid("CornerWedge", (x1 - c / 2, m, z0 + c / 2), (c, c, c), shade), (-1, 0), (0, -1)),
        turn(solid("CornerWedge", (x1 - c / 2, m, z1 - c / 2), (c, c, c), shade), (0, -1), (1, 0)),
    ]


def panels(v, t, tone, h, cols, rows):
    """hanging cloth as slanted boards side by side, each on the outside of its own fold: a cape's across the
    back, a robe's round the legs"""
    T = v[t]
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    a = np.linalg.norm(n, axis=1) / 2
    n /= 2 * a[:, None] + 1e-12
    c = T.mean(1)
    lo, hi = v.min(0), v.max(0)
    sheet = lo[2] > h[2] * 0.45 or hi[2] < -h[2] * 0.45  # (all of it on one side of the limb)
    if sheet:
        way = np.array([0, 0, 1.0 if lo[2] > 0 else -1.0])
        out = np.repeat(way[None], len(c), 0)
        u = c[:, 0]
        span = (lo[0], hi[0])
    else:
        mid = np.array([(lo[0] + hi[0]) / 2, 0, (lo[2] + hi[2]) / 2])
        out = (c - mid) * (1 / max(hi[0] - lo[0], 0.1), 0, 1 / max(hi[2] - lo[2], 0.1))
        out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-9
        u = np.arctan2(out[:, 0], -out[:, 2])
        span = (-np.pi, np.pi)
    face = (n * out).sum(1) > 0.15
    if face.sum() < 4:
        return None
    L = []
    ku = np.clip(((u - span[0]) / (span[1] - span[0]) * cols).astype(int), 0, cols - 1)
    ky = np.clip(((c[:, 1] - lo[1]) / max(hi[1] - lo[1], 1e-6) * rows).astype(int), 0, rows - 1)
    whole = a[face].sum()
    for k in range(cols * rows):
        on = face & (ku == k % cols) & (ky == k // cols)
        if a[on].sum() < whole * 0.012:
            continue
        w = a[on]
        P, W = T[on].reshape(-1, 3), np.repeat(w, 3)
        z = (n[on] * w[:, None]).sum(0)
        z /= np.linalg.norm(z) + 1e-9
        g = (P * W[:, None]).sum(0) / W.sum()
        e, E = np.linalg.eigh(((P - g) * W[:, None]).T @ (P - g))
        q = E[:, 0] * np.sign(E[:, 0] @ z or 1)
        if q @ z > 0.6:
            z = q
        y = np.array([0, 1.0, 0]) - z * z[1]
        if np.linalg.norm(y) < 0.2:
            continue
        y /= np.linalg.norm(y)
        x = np.cross(y, z)
        s = (P - g) @ np.stack([x, y, z], 1)
        o = np.argsort(s[:, 0])
        cw = np.cumsum(W[o]) / W.sum()
        x0, x1 = s[o[np.searchsorted(cw, 0.01)], 0], s[o[min(len(o) - 1, np.searchsorted(cw, 0.99))], 0]
        y0, y1 = s[:, 1].min(), s[:, 1].max()
        d = np.quantile(s[:, 2], 0.7)
        size = np.array([x1 - x0 + 0.03, y1 - y0 + (0.03 if rows > 1 else 0), 0.06])
        if size[0] < 0.04 or size[1] < 0.04:
            continue
        at = g + x * (x0 + x1) / 2 + y * (y0 + y1) / 2 + z * (d - 0.03)
        # (round a corner a board would stand out past both its neighbours: narrower, until it doesn't)
        for _ in range(12):
            ends = np.array([at + x * i * size[0] / 2 + y * j * size[1] / 2 for i in (-1, 1) for j in (-1, 1)])
            if ((ends < lo - 0.05) | (ends > hi + 0.05)).any(0)[[0, 2]].any():
                size[0] *= 0.93
        L.append(dict(solid("Block", at, size, float((tone[on] * w).sum() / w.sum())), R=np.stack([x, y, z], 1)))
    L.sort(key=lambda q: -q["z"][0] * q["z"][1])
    return L or None


THIN = 0.035  # (no side of a small part is thinner: it would flicker, and sink into the cloth under it)


def bit(P, w, tone, last=False):
    """one part round some points of a surface (w: how much of it each stands for), turned as they lie: a ball or
    a rod where nothing of it reaches the corners a block would have, however few sides it was drawn with
    -> the part, how badly it stands for them (0: well). last: it stays, so where it is a wire, a wire it is"""
    g = (P * w[:, None]).sum(0) / w.sum()
    _, E = np.linalg.eigh(((P - g) * w[:, None]).T @ (P - g) + np.eye(3) * 1e-9)
    X = np.stack([E[:, 2], E[:, 1], np.cross(E[:, 2], E[:, 1])], 1)  # (the longest way first)
    q = (P - g) @ X
    lo, hi = q.min(0), q.max(0)
    c, z = g + X @ ((lo + hi) / 2), np.maximum(hi - lo, 1e-4)
    k = 2 * (q - (lo + hi) / 2) / z
    flat = z[2] < 0.55 * z[1]
    shape = "Block"
    if flat and z[0] < 1.25 * z[1] and np.hypot(k[:, 0], k[:, 1]).max() < 1.2:
        shape, X, z = "Cylinder", np.stack([X[:, 2], X[:, 0], X[:, 1]], 1), z[[2, 0, 1]]  # (a coin)
    elif not flat and np.linalg.norm(k, axis=1).max() < 1.36:
        shape = "Ball"
    elif not flat and np.hypot(k[:, 1], k[:, 2]).max() < 1.25:
        shape = "Cylinder"
    # (a hoop, a web, a bent wire: little of the part's own surface is there)
    a, b, d = z
    whole = {"Block": 2 * (a * b + b * d + a * d), "Ball": np.pi * ((a * b) ** 1.6 / 3 + (b * d) ** 1.6 / 3 + (a * d) ** 1.6 / 3) ** (1 / 1.6), "Cylinder": np.pi * (b * a + b * b / 2)}[shape]
    bare = max(0.0, 1 - w.sum() / max(1e-9, whole))
    if flat and np.hypot(k[:, 0], k[:, 1]).min() > 0.55:
        bare = 1.0  # (nothing in the middle: a ring)
    if last and bare > 0.45 and z.max() > 0.08:
        i = int(np.argmax(z))
        thick = np.clip(w.sum() / (4 * z[i]), THIN, None)
        z = np.array([z[j] if j == i else min(z[j], thick) for j in range(3)])
        if shape == "Cylinder" and i:
            shape = "Block"
    z = np.maximum(z, THIN)
    if shape == "Cylinder":
        z[1] = z[2] = (z[1] + z[2]) / 2
    return dict(solid(shape, c, z, tone), R=X), 0.0 if bare < 0.3 else bare * float(np.prod(np.sort(z)[1:]))


def fine(v, t, tone, most, one_of=False):
    """what is too small or too thin for one shape round all of it: a part for each loose bit (a bead, a rivet,
    a leaf), those side by side together when there are too many (one_of: or the biggest of them for them all), a
    long one that bends in lengths"""
    _, first, to = np.unique(np.round(v / 1e-3).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    P, T = v[first], to.reshape(-1)[t]
    A, B, C = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    a = np.linalg.norm(np.cross(B - A, C - A), axis=1) / 2 + 1e-9
    mid = (A + B + C) / 3
    G = [np.array(k) for k in FS.lumps(P, T, np.zeros(len(T), int))]
    if len(G) > most:
        # (too many: neighbours together, those nearest to one of the first few, spread as far as they go)
        w = np.array([a[k].sum() for k in G])
        c = np.array([(mid[k] * a[k, None]).sum(0) / a[k].sum() for k in G])
        at = [int(np.argmax(w))]
        d = np.linalg.norm(c - c[at[0]], axis=1)
        while len(at) < most and d.max() > 0.02:
            at.append(int(np.argmax(d)))
            d = np.minimum(d, np.linalg.norm(c - c[at[-1]], axis=1))
        K = c[at]
        for _ in range(8):
            to_ = np.linalg.norm(c[:, None] - K[None], axis=2).argmin(1)
            K = np.array([(c[to_ == i] * w[to_ == i, None]).sum(0) / w[to_ == i].sum() if (to_ == i).any() else K[i] for i in range(len(K))])
        by = [np.flatnonzero(to_ == i) for i in range(len(K)) if (to_ == i).any()]
        G = [G[j[int(np.argmax(w[j]))]] if one_of else np.concatenate([G[k] for k in j]) for j in by]

    def part(k, last=False):
        pts = np.concatenate([A[k], B[k], C[k], mid[k]])
        return bit(pts, np.tile(a[k] / 4, 4), float((tone[k] * a[k]).sum() / a[k].sum()), last)

    L = [(k, *part(k)) for k in G]
    for _ in range(200):
        # (the one its shape says least of: cut across its longest way, while there are parts left)
        i = max(range(len(L)), key=lambda i: L[i][2])
        k, q, off = L[i]
        if len(L) >= most or off < 0.0012 or len(k) < 4:
            break
        x = (mid[k] - q["c"]) @ q["R"][:, int(np.argmax(q["z"]))]
        cut = float(np.median(x)) if min((x < 0).sum(), (x >= 0).sum()) < len(k) * 0.2 else 0.0
        one_, two = k[x < cut], k[x >= cut]
        if not len(one_) or not len(two):
            L[i] = (k, q, 1e-6)
            continue
        L[i : i + 1] = [(one_, *part(one_)), (two, *part(two))]
    L = [part(k, True)[0] if off else q for k, q, off in L]
    L.sort(key=lambda q: -float(np.prod(np.sort(q["z"])[1:])))
    return L


def one(x):
    name, m = x
    v, t, tone = np.array(m["v"]), np.array(m["t"]), np.array(m["tone"])
    limb, boxes = m["limb"], m.get("boxes") or []
    h = np.array(LIMB[limb])
    real = v[t]
    a = np.linalg.norm(np.cross(real[:, 1] - real[:, 0], real[:, 2] - real[:, 0]), axis=1)
    area, shade = float(a.sum() / 2), float((tone * a).sum() / max(1e-9, a.sum()))
    lo, hi = v.min(0), v.max(0)
    at, size = (lo + hi) / 2, np.maximum(hi - lo, 1e-3)
    far = float(np.linalg.norm(size)) * 1.08
    hair = name.startswith("hair_")
    if hair:
        far *= 0.85
    views = HAIR if hair else VIEWS
    want = look(real, tone, limb, at, far, views=views)
    vis = sum(w[0] * w[4] for w in want) / sum(w[0] for w in want) * (far / 72) ** 2
    ways = []

    def add(kind, n, T, tn, pay):
        ways.append(dict(kind=kind, n=n, err=apart(want, look(T, np.asarray(tn), limb, at, far, views=views)), T=T, tone=np.asarray(tn), pay=pay))

    def small():
        """the ways for what no other says anything of -> the pack's"""
        had, got = 99, []
        for most in (36, 20, 12, 6, 3):
            best = None
            for one_of in (False, True):
                L = fine(v, t, tone, min(most, max(3, int(vis * 300))), one_of)
                if len(L) >= had:
                    continue
                if len(L) <= 6:
                    L = polish(L, real, tone, limb, at, far, rounds=3)
                T, tn = of_solids(FS.flat(L))
                add("small", len(L), T, tn, L)
                best = min(best or ways[-1], ways[-1], key=lambda w: w["err"])
            if best:
                had = best["n"]
                got.append(best)
        if (np.abs(at[[0, 2]]) < 0.1).all() and (size[[0, 2]] > 2 * h[[0, 2]]).all() and limb != "head":
            # (all the way round its limb: a block it is, with the limb in it)
            L = [solid("Block", at, size * (0.96, 1, 0.96), shade)]
            T, tn = of_solids(L)
            add("small", 1, T, tn, L)
            if not got or ways[-1]["err"] < min(w["err"] for w in got) + 0.05:
                got = [ways[-1]]
        # (few of many bits are no picture of it: rather none, but for the best there is)
        got = [w for i, w in enumerate(got) if i == 0 or w["err"] < 0.85]
        # (thin things a pixel off count as wrong twice; it's still far better than to leave them out, and the more
        # of them the better: Hunter/GarbWedges goes by these numbers)
        for i, w in enumerate(got):
            w["true"], w["err"] = w["err"], min(w["err"], 0.80 + 0.05 * i)
        # (more parts only where they show more)
        return [w for i, w in enumerate(got) if all(w["err"] < q["err"] - 0.004 * (w["n"] - q["n"]) for q in got[i + 1 :])]

    if hair:
        # one or two solids a lock, and under them the scalp, so that no skin shows between them
        L = fitted(v, t, tone, limb, 62, 0, HAIR)
        caps = [q for q in L if np.sort(q["z"])[1] > 0.8 and q["twin"] is None and abs(q["c"][0]) < 0.2]
        dark = min([q["tone"] for q in caps] or [shade * 0.85])
        locks = [q for q in L if not any(q is x for x in caps)]
        L = min(((L, 0), (scalp(locks, dark, False, real, tone, limb, at, far), 0.015), (scalp(locks, dark, True, real, tone, limb, at, far), 0.02)),
                key=lambda x: apart(want, look(*of_solids(FS.flat(x[0])), limb, at, far, views=views)) - x[1])[0]  # fmt: skip
        for n, l in steps(L, 90):
            T, tn = of_solids(FS.flat(l))
            add("solids", n, T, tn, l)
        keep = []
        for each in (0.0006, 0.004, 0.03):
            w = min(ways, key=lambda w: w["err"] * vis + each * w["n"])
            if not keep or w["n"] < keep[-1]["n"]:
                keep.append(w)
        out = dict(name=name, area=area, vis=vis, mid=shade, boxes=[], keep=keep, all=[(w["kind"], w["n"], w["err"]) for w in ways])
        if SHEET[0]:
            out["real"] = (real, tone, limb, at, far)
        else:
            for w in keep:
                del w["T"], w["tone"]
        return out
    if os.environ.get("MK_FINE"):
        ways, keep = [], small()
        out = dict(name=name, area=area, vis=vis, mid=shade, boxes=[], keep=keep, all=[(w["kind"], w["n"], w["err"]) for w in keep])
        if SHEET[0]:
            out["real"] = (real, tone, limb, at, far)
        else:
            for w in keep:
                del w["T"], w["tone"]
        return out
    B = [np.array(boxes[i : i + 6]).reshape(2, 3) / 100.0 for i in range(0, len(boxes), 6)]
    T0, t0 = [BLOCK * (q[1] - q[0]) / 2 + (q[0] + q[1]) / 2 for q in B], [shade] * (12 * len(B))
    if B:
        add("blocks", len(B), np.concatenate(T0), t0, None)
    for n, text, whole in m["cut"] if vis > 0.05 else ():
        T, tn = of_text(text, at, size)
        if B and not whole:
            add("blocks+", len(B) + n, np.concatenate([*T0, T]), t0 + list(tn), text)
        else:
            add("cut", n, T, tn, text)
    most = int(np.clip(vis * 100, 3, 64))  # (a buckle: a part or two, whatever its shape)
    tight = B and ways[0]["err"] < 0.08  # (a shirt, trousers: as good as it gets)
    if os.environ.get("MK_QUICK"):
        # (only what garb_cut.luau made, and one solid: for a first look at a new piece)
        for n, l in steps(fitted(v, t, tone, limb, 3, hardness(name)), 3):
            T, tn = of_solids(FS.flat(l))
            add("solids", n, T, tn, l)
        tight = True
    drape = CLOTH.match(name) and "scarf" not in name and vis > 1 and not (B and ways[0]["err"] < 0.13)  # (a robe, a cape: its folds, or boards that hang)
    for kind in () if tight or drape else ("solids", "filled"):
        if kind == "filled" and (vis < 0.2 or min((w["err"] for w in ways if w["kind"] == "solids"), default=1) < 0.15):
            break
        g = (v, t, tone) if kind == "solids" else filled(v, t, tone, h)
        if g is None:
            continue
        for n, l in steps(fitted(g[0], g[1], g[2], limb, most, hardness(name), VIEWS), most):
            T, tn = of_solids(FS.flat(l))
            add(kind, n, T, tn, l)
    if vis > 0.25 and not tight and not drape and min((w["err"] for w in ways if w["n"] < 13), default=1) > 0.3:
        for turn, cell in enumerate(diced(v, t)):
            if turn > 1 and vis < 0.6:
                break
            for n, l in steps(fitted(v, t, tone, limb, min(most, 28), hardness(name), VIEWS, cell), min(most, 28)):
                T, tn = of_solids(FS.flat(l))
                add("diced", n, T, tn, l)
            if ways[-1]["err"] < 0.17 or vis < 0.3 and ways[-1]["err"] < 0.3:
                break
    if vis > 0.4 and not tight and not FUR.search(name) and (drape or min((w["err"] for w in ways if w["n"] < 13), default=1) > 0.13):
        for cols, rows in ((3, 1), (4, 1), (6, 1), (8, 1), (11, 1), (14, 1), (6, 2), (8, 2), (11, 2), (14, 2), (18, 1)):
            L = panels(v, t, tone, h, cols, rows)
            if L:
                T, tn = of_solids(L)
                add("panels", len(L), T, tn, L)
    if limb == "arm" and not name.startswith("w_") and not os.environ.get("MK_QUICK") and vis > 0.6 and hi[1] > 0.85 and lo[1] > -0.5 and size[0] > 0.9 and size[2] > 1:
        # a pauldron: two balls round the shoulder and the cap over them, moved until they fit it
        c, z = at, size
        L = [solid("Ball", c - (0, z[1] * 0.05, 0), z * (1, 0.8, 1), shade), solid("Ball", c - (0, z[1] * 0.25, 0), z * (1, 0.6, 1), shade), solid("Block", (c[0], hi[1] - 0.08, c[2]), (z[0] * 0.8, 0.15, z[2] * 0.8), shade)]
        L = polish(L, real, tone, limb, at, far)
        T, tn = of_solids(L)
        soft = FUR.search(name) or name.endswith(".white")
        if not soft:
            # (tufts of fur are no dome)
            add("dome", 3, T, tn, L)
        # (or a barrel from front to back on a block: flat in front, as plate is)
        rod = dict(solid("Cylinder", (c[0], hi[1] - z[0] / 2, c[2]), (z[2], z[0], z[0]), shade), R=np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float))
        L = polish([rod, solid("Block", c - (0, z[1] * 0.2, 0), z * (0.96, 0.6, 0.96), shade)], real, tone, limb, at, far)
        T, tn = of_solids(L)
        add("barrel", 2, T, tn, L)
        # (or as plate is made, with its cap over the shoulder: that is what armour looks like, if it's near it at all)
        some, best = VIEWS[::2], (9, None)
        seen = look(real, tone, limb, at, far, 44, some)
        for down in (0.05, 0.12):
            for thin in (0.02, 0.07):
                for c in (0.18, 0.28, 0.38):
                    for x0 in (-0.25, -0.05, 0.15):
                        a, b = np.array([max(lo[0], x0), lo[1] + thin, lo[2] + thin]), hi - (thin, down, thin)
                        y0, x1 = b[1] - 0.03, b[0] - c * 0.7
                        cap = solid("Block", ((lo[0] + x1) / 2, (y0 + hi[1]) / 2, at[2]), (x1 - lo[0], hi[1] - y0, b[2] - a[2] - 1.6 * c), shade)
                        L = [*plate(a, b, c, shade), cap]
                        T, tn = of_solids(L)
                        e = apart(seen, look(T, tn, limb, at, far, 44, some))
                        if e < best[0]:
                            best = (e, L)
        if best[0] < 0.45 and not soft:
            T, tn = of_solids(best[1])
            add("plate", 8, T, tn, best[1])
            ways[-1]["err"] = min(ways[-1]["err"], min(w["err"] for w in ways if w["n"] < 40) - 0.02)
    if FUR.search(name):
        # (a block says nothing of fur: only from afar)
        for w in ways:
            w["err"] += 0.12 * w["kind"].startswith(("blocks", "barrel"))
    # the best for each distance, the most parts first
    keep = []
    for each in EACH:
        w = min((w for w in ways if w["err"] < 0.93), key=lambda w: w["err"] * vis + each * w["n"], default=None)
        if w is not None and w not in keep and (not keep or w["n"] < keep[-1]["n"]):
            keep.append(w)
    keep = keep or small()
    for i, w in enumerate(keep):
        if w["kind"] in ("solids", "filled") and w["n"] <= 6 and w["err"] > 0.12 and vis > 0.25:
            L = polish(w["pay"], real, tone, limb, at, far, rounds=4)
            T, tn = of_solids(FS.flat(L))
            e = apart(want, look(T, tn, limb, at, far))
            if e < w["err"]:
                keep[i] = dict(w, pay=L, err=e, T=T, tone=tn)
    out = dict(name=name, area=area, vis=vis, mid=shade, boxes=boxes, keep=keep, all=[(w["kind"], w["n"], w["err"]) for w in ways])
    if SHEET[0]:
        out["real"] = (real, tone, limb, at, far)
    else:
        for w in keep:
            del w["T"], w["tone"]
    return out


def text_of(r):
    """one row of the pack"""
    t = []
    for w in r["keep"]:
        k = w["kind"]
        if k == "blocks":
            t.append("{ %d, %.2f, 1 }" % (w["n"], w["err"]))
        elif k in ("cut", "blocks+"):
            t.append("{ %d, %.2f, %d, %s }" % (w["n"], w["err"], 1 if k == "blocks+" else 0, pk.lua_str(w["pay"])))
        else:
            t.append("{ %d, %.2f, 2, %s }" % (w["n"], max(0, w["err"]), pk.lua_str(pk.text85(FS.encode(w["pay"], [FS.ink((255, 255, 255))])))))
    boxes = "{ %s }" % ", ".join(map(str, r["boxes"])) if r["boxes"] and any(w["kind"][0] == "b" for w in r["keep"]) else "false"
    return '\t["%s"] = { %.2f, %.2f, %s, %s },' % (r["name"], r["vis"], r["mid"], boxes, ", ".join(t))


HEAD = """--[=[
	THE CLOTHES IN FEW PARTS (generated by tools/avatar/garb_wedges.py: don't edit by hand). Each piece's
	slot: how much of the picture it is (square studs), its colour's own middle shade, what goes round its
	limb as Blocks (hundredths of a stud on the limb: low corner, high corner, ...) or false, then the ways
	to make it, the finest first: { parts, how unlike the real one it is (0: the same, 1: nothing of it), 0 a
	few triangles and plates | 1 those Blocks, and some beside them | 2 a list of solids (Hunter/Solids), text }.
	Hunter/GarbWedges dresses people in them where no mesh may be built and while one is still being made.
	In modules of about 200 kB, like the other packs (W01, W02, ...): here only which one a piece is in.
]=]
return {
%s
}
"""


def shard(x):
    what, k, n, keep = x
    path = os.path.join(tempfile.gettempdir(), "garb_cut_%d_%d.json" % (os.getpid(), k))
    subprocess.check_call(["lune", "run", "tools/avatar/garb_cut", "--", what, path, str(k), str(n), *([keep] if keep else [])], cwd=os.path.join(HERE, "..", ".."), stdout=subprocess.DEVNULL)
    M = json.load(open(path))
    os.remove(path)
    out = []
    for m in M.items():
        out.append(one(m))
        if keep:
            had = os.path.join(keep, m[0] + ".pickle")
            pickle.dump(out[-1], open(had + ".new", "wb"))
            os.replace(had + ".new", had)
    return out


# (the packs beside the first: the page each starts at, their index: More.luau's pieces are garb/make.py --more's,
# Carnival.luau's tools/blender/carnival_items.py's)
BOOKS = {"": 1, "More": 51, "Late": 71, "Carnival": 81, "Sky": 91}


def book(f):
    n = int(os.path.basename(f)[1:3])
    return "Sky" if n >= BOOKS["Sky"] else "Carnival" if n >= BOOKS["Carnival"] else "Late" if n >= BOOKS["Late"] else "More" if n >= BOOKS["More"] else ""


def rows_in(path, more=""):
    """the pack's rows there are: name -> its line"""
    rows = {}
    for f in sorted(glob.glob(os.path.join(path, "W*.luau"))):
        if book(f) != more:
            continue
        for l in open(f):
            m = re.match(r'^\t\["([^"]+)"\] = ', l)
            if m:
                rows[m.group(1)] = l.rstrip("\n")
    return rows


def beside(path, name):
    """the pieces of a pack beside the first"""
    f = os.path.join(path, "..", "GarbPack", name + ".luau")
    return set(re.findall(r'^\t\t(\w+) = \{ limb', open(f).read(), re.M)) if os.path.exists(f) else set()


def write(rows, path, more=""):
    """the pack: modules of about 200 kB, as the others' (pack_kit)"""
    os.makedirs(path, exist_ok=True)
    first = BOOKS[more]
    for f in glob.glob(os.path.join(path, "W*.luau")):
        if book(f) == more:
            os.remove(f)
    books, n = [[]], 0
    for k in sorted(rows):
        if n + len(rows[k]) > pk.MODULE_BYTES - 500:
            books.append([])
            n = 0
        books[-1].append(rows[k])
        n += len(rows[k]) + 1
    for i, b in enumerate(books):
        open(os.path.join(path, "W%02d.luau" % (i + first)), "w").write("-- The clothes in few parts, continued (GarbWedgePack; generated by tools/avatar/garb_wedges.py)\nreturn {\n" + "\n".join(b) + "\n}\n")
    open(os.path.join(path, (more or "init") + ".luau"), "w").write(HEAD % "\n".join('\t["%s"] = %d,' % (k, w + first) for w, b in enumerate(books) for k in (re.match(r'^\t\["([^"]+)"', l).group(1) for l in b)))
    return sum(len(r) for r in rows.values()), len(books)


FACE = re.compile(r"^(f[a-z]_|body_|hair_)")  # (the face is Hunter/R6Rig's plain one, a bare limb its own block)


def missing(path, more):
    """every colour of every garment that has no shape in the pack"""
    have, out = rows_in(path, more), []
    for l in open(os.path.join(path, "..", "GarbPack", (more or "init") + ".luau")):
        m = re.match(r'^\t\t(\w+) = \{ limb', l)
        if m and not FACE.match(m.group(1)):
            out += [k for k in ("%s.%s" % (m.group(1), c) for c in re.findall(r'\{ "(\w+)", "', l)) if k not in have]
    return out


def main(what="all", path="src/shared/Hunter/GarbWedgePack"):
    if what == "missing":
        os.environ["MK_FINE"] = "1"
        for more in BOOKS:
            names = missing(path, more)
            print("%d without a shape in the %s pack" % (len(names), more or "first"), flush=True)
            if names:
                bake(",".join("^%s$" % k.replace(".", "%.") for k in names), path, more)
        return
    bake(what, path)


def bake(what, path, more=""):
    SHEET[0] = path.endswith(".png")
    extra = {} if SHEET[0] else {k: b for b in BOOKS if b for k in beside(path, b)}
    head, _, only = what.partition(":")
    if head in ("more", "late", "carnival", "sky"):  # (more:pattern,...: only those of them)
        more = head.capitalize()
        ask = [re.compile(q) for q in only.split(",")] if only else None
        what = ",".join("^%s%%." % k for k in sorted(extra) if extra[k] == more and (not ask or any(q.search(k) for q in ask)))
    names = what.split(",") if SHEET[0] else []
    if SHEET[0]:
        what = ",".join("^%s$" % re.escape(k).replace("\\", "%") for k in names)
    many = 40 if what == "all" else 9 if len(what) > 2000 else 3
    keep = os.environ.get("MK_KEEP")  # (a folder: each piece done so far, so that a bake that was stopped goes on)
    if SHEET[0]:
        keep = None
    res = []
    if keep:
        os.makedirs(keep, exist_ok=True)
        ask = [re.compile(q.replace("%", "\\")) for q in what.split(",")]
        for f in glob.glob(os.path.join(keep, "*.pickle")):
            if what == "all" or any(q.search(os.path.basename(f)[:-7]) for q in ask):
                res.append(pickle.load(open(f, "rb")))
    with mp.get_context("fork").Pool(int(os.environ.get("MK_JOBS", "3")), os.setsid) as pool:
        for l in pool.imap_unordered(shard, [(what, k, many, keep) for k in range(many)]):
            res += l
            print("%d done" % len(res), flush=True)
    res = [r for r in res if r["keep"]]
    res.sort(key=lambda r: r["name"])
    tell = lambda w: "%s %d %.2f" % (w["kind"], w["n"], w["err"])  # noqa: E731
    if SHEET[0] or what != "all":
        for r in res:
            print("%-30s %5.2f  %s" % (r["name"], r["vis"], "   ".join(tell(w) for w in r["keep"])))
    if SHEET[0]:
        return sheet(res, tell, path)
    rows = {} if what == "all" else rows_in(path, more)
    rows.update((r["name"], text_of(r)) for r in res)
    rows = {k: v for k, v in rows.items() if extra.get(k.split(".")[0], "") == more}
    size, books = write(rows, path, more)
    n = {}
    for r in res:
        k = "hair" if r["name"].startswith("hair_") else r["keep"][0]["kind"]
        n[k] = n.get(k, 0) + 1
    c = [r for r in res if not r["name"].startswith("hair_")] or res
    a = sum(r["vis"] for r in c)
    print("GarbWedgePack: %d shapes, %.0f kB in %d modules; near: %s; %.1f parts a shape near, %.1f at the last; unlike the real one by %.2f near, %.2f at the last" % (
        len(rows), size / 1000, books, ", ".join("%s %d" % x for x in sorted(n.items())), sum(r["keep"][0]["n"] for r in c) / len(c), sum(r["keep"][-1]["n"] for r in c) / len(c),
        sum(r["keep"][0]["err"] * r["vis"] for r in c) / a, sum(r["keep"][-1]["err"] * r["vis"] for r in c) / a))


def sheet(res, tell, path):
    from PIL import Image, ImageDraw

    N = 200
    im = Image.new("RGB", (N * 8, N * len(res)), (214, 216, 226))
    dr = ImageDraw.Draw(im)
    for j, r in enumerate(res):
        real, tone, limb, mid, far = r["real"]
        cells = [dict(T=real, tone=tone), *(r["keep"] if len(r["keep"]) < 4 else [r["keep"][0], r["keep"][len(r["keep"]) // 2], r["keep"][-1]]), None, None, None][:4]
        for i in range(8):
            w = cells[i % 4]
            if not w:
                continue
            k, l = picture(w["T"], w["tone"], limb, (0.8, 0.35, -0.75) if i < 4 else (-0.3, 0.3, 1), mid, far, N)
            rgb = np.zeros((N, N, 3))
            rgb[k == 0] = (214, 216, 226)
            rgb[k == 1] = np.stack([l[k == 1] * 120] * 3, 1)
            rgb[k == 2] = np.stack([l[k == 2] * c for c in ((200, 130, 84) if r["name"].startswith("hair_") else (90, 150, 230))], 1)
            im.paste(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), (i * N, j * N))
            dr.text((i * N + 4, j * N + 3), r["name"] if i % 4 == 0 else tell(w), fill=(20, 20, 30))
    im.save(path)


if __name__ == "__main__":
    main(*sys.argv[1:])

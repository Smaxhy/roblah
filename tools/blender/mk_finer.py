"""
MONSTERS AS ROBLOX'S OWN SHAPES, FINER (BitLeveling): goes over the packs tools/blender/mk_solids.py made
(src/shared/Hunter/*Solid*), without Blender, and makes each list again out of two things: the shapes it had, and the
best plain shape for every single piece of the real mesh (an eye, a tooth, a plate, a horn, a belt, a strap of hair).
What is taken is what makes the pictures of it right: from both front sides, the sides and behind, and its head once
more from near by, in its real colors. So a face has its eyes, its jaw and its beard, and an arm is an arm and no egg.
    lune run tools/blender/dump_meshes -- FILE ids...       (what it reads: the meshes, as the game does)
    python3 tools/blender/mk_finer.py all|ids [-j 3] [-t DIR]      makes them and writes them into their packs
Needs numpy, lune and cc. What only shows at a rank or in a second half stays as it was.
"""
import ctypes
import json
import os
import re
import struct
import subprocess
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
HUNTER = os.path.join(ROOT, "src", "shared", "Hunter")
PACKS = ("MonsterSolidPack", "CarnivalSolids", "LavaSolids", "SteppeSolids", "GotAwaySolids", "SkySolids", "SystemSolids")
SHAPES = ("Block", "Ball", "Cylinder", "Wedge", "CornerWedge")
ALPHABET = "".join(chr(c) for c in range(35, 91)) + "".join(chr(c) for c in range(94, 123))
DIGIT = {c: i for i, c in enumerate(ALPHABET)}
MOST = {"kind": 74, "boss": 110}
GROW = 34  # no more than this many on top of what it had
E3 = np.eye(3)


def lib(tmp):
    so = os.path.join(tmp, "mk_finer.so")
    src = os.path.join(HERE, "mk_finer.c")
    if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(src):
        subprocess.check_call(["cc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so, src, "-lm"])
    return ctypes.CDLL(so)


# ── the packed lists ─────────────────────────────────────────────────────────
def untext(s, n):
    out = bytearray()
    for i in range(0, len(s), 5):
        u = 0
        for ch in s[i : i + 5]:
            u = u * 85 + DIGIT[ch]
        out += struct.pack("<I", u & 0xFFFFFFFF)
    return bytes(out[:n])


ROW = re.compile(r'^\t(\w+) = \{ (\d+), (\d+), "(.*)", (\d+), "(.*?)", "(.*?)" \},$')


def turn(n):
    k = 0.70710678 / 511
    a, b, c = ((n >> s & 1023) - 512 for s in (20, 10, 0))
    a, b, c = a * k, b * k, c * k
    d = max(0.0, 1 - a * a - b * b - c * c) ** 0.5
    x, y, z, w = [(d, a, b, c), (a, d, b, c), (a, b, d, c), (a, b, c, d)][n >> 30]
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def unpack(raw):
    ver, flags, n, step = struct.unpack_from("<BBHf", raw)
    assert ver == 1 and not flags & 1
    o = 8
    u8 = lambda m: np.frombuffer(raw, "u1", m, o)  # noqa: E731
    kinds = u8(n); o += n
    paint = u8(n); o += n
    tone = np.full(n, 1.0)
    if flags & 2:
        tone = u8(n) / 126; o += n
    group = u8(n); o += n
    tw = int((kinds & 16 > 0).sum())
    twins = list(u8(tw)); o += tw
    mid = np.frombuffer(raw, "<i2", 3 * n, o).reshape(3, n).T * step; o += 6 * n
    size = np.frombuffer(raw, "<u2", 3 * n, o).reshape(3, n).T * step; o += 6 * n
    turns = np.frombuffer(raw, "<u4", n, o)
    L = []
    for i in range(n):
        q = {"shape": int(kinds[i] & 7), "paint": int(paint[i]), "tone": float(tone[i]), "group": int(group[i]), "c": mid[i], "z": size[i], "R": turn(int(turns[i])), "keep": bool(kinds[i] & 8)}
        L.append(q)
        if kinds[i] & 16:
            L.append(mirrored(q, int(twins.pop(0))))
    return L


M = np.array([-1.0, 1, 1])


def mirrored(q, group):
    R, p = q["R"], dict(q, group=group, c=q["c"] * M)
    if q["shape"] == 4:
        p["R"] = np.stack([-R[:, 2] * M, R[:, 1] * M, -R[:, 0] * M], 1)
        p["z"] = q["z"][[2, 1, 0]]
    else:
        p["R"] = np.stack([-R[:, 0] * M, R[:, 1] * M, R[:, 2] * M], 1)
    return p


def encode(L):
    """tools/blender/fit_solids.py's encode, pairs and all"""
    import fit_solids as FS

    rows, used = [], set()
    for i, q in enumerate(L):
        if i in used:
            continue
        twin = None
        for k in range(i + 1, len(L)):
            o = L[k]
            if k in used or o["shape"] != q["shape"] or o["paint"] != q["paint"] or abs(o["tone"] - q["tone"]) > 0.04:
                continue
            m = mirrored(q, o["group"])
            if np.abs(m["c"] - o["c"]).max() > 0.04 or np.abs(m["z"] - o["z"]).max() > 0.06 or np.abs(m["R"] - o["R"]).max() > 0.06:
                continue
            # (first is a number of shapes: a pair may not pull one over that line)
            if (i < L[0]["first"]) != (k < L[0]["first"]):
                continue
            twin = o["group"]
            used.add(k)
            break
        rows.append(dict(q, shape=SHAPES[q["shape"]], twin=twin))
    return FS.encode(rows, [0])


# ── shapes as triangles ──────────────────────────────────────────────────────
def _prim(sh):
    if sh in (0, 3, 4):
        V = {0: [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], 3: [(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)], 4: [(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, -1)]}[sh]
        F = {0: [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (3, 2, 6, 7), (0, 3, 7, 4), (1, 2, 6, 5)], 3: [(0, 1, 3, 2), (2, 3, 5, 4), (0, 1, 5, 4), (0, 2, 4), (1, 3, 5)], 4: [(0, 1, 3, 2), (0, 1, 4), (1, 3, 4), (3, 2, 4), (2, 0, 4)]}[sh]
    elif sh == 1:
        n, m = 10, 6
        V = [(np.sin(np.pi * i / m) * np.cos(2 * np.pi * j / n), np.cos(np.pi * i / m), np.sin(np.pi * i / m) * np.sin(2 * np.pi * j / n)) for i in range(m + 1) for j in range(n)]
        F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(m) for j in range(n)]
    else:
        n = 12
        V = [(e, np.cos(2 * np.pi * j / n), np.sin(2 * np.pi * j / n)) for e in (-1, 1) for j in range(n)]
        F = [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))]
    V = np.array(V, float)
    return V[np.array([(f[0], f[k], f[k + 1]) for f in F for k in range(1, len(f) - 1)])] / 2


PRIM = [_prim(s) for s in range(5)]


def tris(q):
    return (PRIM[q["shape"]] * q["z"]) @ q["R"].T + q["c"]


def shaded(rgb, t):
    c, t = np.asarray(rgb, float), np.asarray(t, float)[..., None]
    k = 1 - t
    return np.clip(np.where(t <= 1, c * (1 - k * np.array([1.08, 1.04, 0.90])), c + (np.array([1, 0.98, 0.92]) - c) * np.minimum(1, (t - 1) * 1.15)), 0, 1)


def eye(yaw, pitch):
    """right, up, toward the eye; a monster looks along -Z"""
    c, s = np.cos(yaw), np.sin(yaw)
    f = np.array([s, 0, c])
    return np.stack([np.array([-c, 0, s]), np.array([f[0] * np.sin(pitch), np.cos(pitch), f[2] * np.sin(pitch)]), -f * np.cos(pitch) + np.array([0, np.sin(pitch), 0])], 1)


def seen(T, C, glow, cam, mid, k, S):
    """triangles as one eye sees them: in dots, lit"""
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    n = np.where((n @ cam[:, 2])[:, None] < 0, -n, n)
    light = np.array([0.25, 0.85, -0.45])
    light = light / np.linalg.norm(light)
    sh = np.where(glow, 1.3, 0.62 + 0.24 * n @ light + 0.2 * np.abs(n @ cam[:, 2]))
    v = (T - mid) @ cam * k
    v[..., :2] += S / 2
    return v.reshape(-1, 9).astype(np.float32), np.clip(C * sh[:, None], 0, 1).astype(np.float32)


# ── the pieces of a mesh ─────────────────────────────────────────────────────
def pieces(T, key):
    """numbers of the pieces: what hangs together and is one color on one joint"""
    V = np.round(T.reshape(-1, 3), 2)
    V = np.concatenate([V, np.repeat(key, 3)[:, None]], 1)
    u, inv = np.unique(V, axis=0, return_inverse=True)
    inv = inv.reshape(-1, 3)
    p = np.arange(len(u))
    while True:
        m = p[inv].min(1)
        q = p.copy()
        for k in range(3):
            np.minimum.at(q, inv[:, k], m)
        q = q[q]
        if (q == p).all():
            return p[inv[:, 0]]
        p = q


def frames(T):
    """ways a box could lie around it, the tightest two"""
    n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    a = np.linalg.norm(n, axis=1)
    n = n / (a[:, None] + 1e-12)
    P = T.reshape(-1, 3)
    out = [E3]
    w = np.repeat(a, 3) + 1e-9
    m = (P * w[:, None]).sum(0) / w.sum()
    _, vec = np.linalg.eigh(((P - m) * w[:, None]).T @ (P - m))
    out.append(vec)
    # its biggest flat faces
    left = a.copy()
    tops = []
    for _ in range(4):
        k = int(np.argmax(left))
        if left[k] <= 0:
            break
        on = np.abs(n @ n[k]) > 0.97
        tops.append((left[on].sum(), n[k]))
        left[on] = 0
    for _, x in sorted(tops, key=lambda t: -t[0])[:3]:
        best = None
        for _, y in tops:
            y = y - x * (x @ y)
            l = np.linalg.norm(y)
            if l > 0.5:
                best = y / l
                break
        for y in ([best] if best is not None else []) + [E3[int(np.argmin(np.abs(x)))], vec[:, 2], vec[:, 0]]:
            y = y - x * (x @ y)
            l = np.linalg.norm(y)
            if l > 0.3:
                y = y / l
                out.append(np.stack([x, y, np.cross(x, y)], 1))
    rated = []
    for R in out:
        if np.linalg.det(R) < 0:
            R = R * np.array([1, 1, -1])
        q = P @ R
        lo, hi = q.min(0), q.max(0)
        z = np.maximum(hi - lo, 0.04)
        rated.append((float(np.prod(z + 0.02)), R, R @ ((lo + hi) / 2), z))
    rated.sort(key=lambda r: r[0])
    return [rated[0]] + [r for r in rated[1:] if np.abs(np.abs(r[1].T @ rated[0][1]) - np.round(np.abs(r[1].T @ rated[0][1]))).max() > 0.05][:1]


def x3(a, b):
    return np.array([a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]])


def _leans():
    """how a wedge and a corner wedge can lie in a box"""
    out = []
    for a in range(3):
        b, d = (a + 1) % 3, (a + 2) % 3
        for sb in (1, -1):
            for sd in (1, -1):
                out.append((3, np.stack([x3(E3[b] * sb, E3[d] * sd), E3[b] * sb, E3[d] * sd], 1)))
        for sa in (1, -1):
            for x in (E3[b], E3[d], -E3[b], -E3[d]):
                out.append((4, np.stack([x, E3[a] * sa, x3(x, E3[a] * sa)], 1)))
    return [(sh, w, np.abs(w).T) for sh, w in out]


LEANS = _leans()


def tries(T):
    """plain shapes that could be this piece"""
    out = []
    for _, R, c, z in frames(T):
        add = lambda sh, R_, z_: out.append({"shape": sh, "R": R_, "c": c, "z": np.maximum(z_, 0.05)})  # noqa: E731
        add(0, R, z)
        k = int(np.argmax(z))
        slim = np.full(3, 0.84)
        slim[k] = 1.0
        add(0, R, z * slim)
        add(0, R, z * 0.9)
        if z.min() > 0.22 * z.max():
            add(1, R, z * 1.04)
        for a in range(3):
            b, d = (a + 1) % 3, (a + 2) % 3
            if min(z[b], z[d]) > 0.75 * max(z[b], z[d]):
                w = (z[b] + z[d]) / 2
                add(2, np.stack([R[:, a], R[:, b], R[:, d]], 1), np.array([z[a], w, w]))
        for sh, w, m in LEANS:
            add(sh, R @ w, m @ z)
    return out


F32 = ctypes.POINTER(ctypes.c_float)
I32 = ctypes.POINTER(ctypes.c_int)
fp = lambda a: a.ctypes.data_as(F32)  # noqa: E731
ip = lambda a: a.ctypes.data_as(I32)  # noqa: E731
CUBE = [eye(0.5, 0.2), eye(-0.9, 0.35), eye(2.2, -0.3)]


def likest(C, T, rgb, glow, n=2):
    """the n plain shapes that look most like this piece alone"""
    S = 20
    cand = tries(T)
    P = T.reshape(-1, 3)
    mid = (P.min(0) + P.max(0)) / 2
    k = (S - 4) / (np.linalg.norm(P.max(0) - P.min(0)) + 1e-6)
    X = [tris(q) for q in cand]
    frm = np.cumsum([0] + [len(x) for x in X]).astype(np.int32)
    X = np.concatenate(X)
    t, c, ct, cc = [], [], [], []
    for cam in CUBE:
        a, b = seen(T, rgb, glow, cam, mid, k, S)
        t.append(a); c.append(b)
        a, b = seen(X, np.broadcast_to(rgb.mean(0), (len(X), 3)), np.full(len(X), glow[0]), cam, mid, k, S)
        ct.append(a); cc.append(b)
    out = np.empty(len(cand), np.float32)
    t, c, ct, cc = (np.ascontiguousarray(np.concatenate(x)) for x in (t, c, ct, cc))
    C.alone(S, 3, len(T), fp(t), fp(c), len(cand), ip(frm), fp(ct), fp(cc), fp(out))
    # (a ball costs a weak device thirty blocks, a rod eight)
    out += np.array([(0, 0.12, 0.03, 0, 0.01)[q["shape"]] for q in cand], np.float32)
    o = np.argsort(out, kind="stable")
    return [cand[i] for i in o[:n]]


def parted(T, n):
    """a long piece in n parts, end to end: one that tapers or bends is no single box"""
    P = T.reshape(-1, 3)
    _, v = np.linalg.eigh(np.cov(P.T))
    x = P @ v[:, 2]
    lo, hi = x.min(), x.max()
    out = []
    for i in range(n):
        a, b = lo + (hi - lo) * i / n, lo + (hi - lo) * (i + 1) / n
        got = []
        for t in T:
            poly = list(t)
            for side, at in ((1, a), (-1, b)):
                new = []
                for j in range(len(poly)):
                    p, q = poly[j], poly[(j + 1) % len(poly)]
                    dp, dq = side * (p @ v[:, 2] - at), side * (q @ v[:, 2] - at)
                    if dp >= 0:
                        new.append(p)
                    if dp * dq < 0:
                        new.append(p + (q - p) * dp / (dp - dq))
                poly = new
                if not poly:
                    break
            got += [(poly[0], poly[j], poly[j + 1]) for j in range(1, len(poly) - 1)]
        if got:
            out.append(np.array(got))
    return out


def finer(C, head, body, row):
    """the new list of one design: rows (with paint by number), how many come first, its inks, its joints"""
    nt = head["nt"]
    T = np.ndarray((nt, 3, 3), "<f4", body, 0, (39, 12, 4)).astype(float)
    rest = np.ndarray((nt, 3), "u1", body, 36, (39, 1))
    joint, col, tone = rest[:, 0].astype(int), rest[:, 1].astype(int) - 1, rest[:, 2] / 126
    slots = np.array(head["colours"], float)
    rgb = shaded(slots[col, :3] / 255, tone)
    glow, clear = slots[col, 3] > 0, slots[col, 4] > 0
    old, first, inks, names = row
    inks, names = list(inks), list(names)
    own = [n.split(":") for n in names]
    always = [q for q in old if len(own[q["group"]]) > 1]
    base = [q for q in old if len(own[q["group"]]) == 1]
    shown = [q for q in always if int(own[q["group"]][1]) == 0 and int(own[q["group"]][2]) >= 8]
    area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2
    lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0)
    size = hi - lo

    def paint(c, mark):
        w = "%02x%02x%02x%s" % (*(int(x) for x in c[:3]), mark)
        if w not in inks:
            inks.append(w)
        return inks.index(w)

    def group(j):
        n = head["joints"][j - 1]
        if n not in names:
            names.append(n)
        return names.index(n)

    cand = list(base)
    comp = pieces(T, joint * 1000 + col)
    ids, ar = np.unique(comp, return_inverse=True)
    ar = np.bincount(ar, area)
    top = [names[q["group"]].split(":")[0] for q in base]
    heads = {i + 1 for i, n in enumerate(head["joints"]) if n.startswith("Head")}
    total = ar.sum()
    for i, a in sorted(zip(ids, ar), key=lambda x: -x[1])[:170]:
        on = comp == i
        j = int(joint[on][0])
        if a < total * (0.00012 if j in heads else 0.0005):
            continue
        t = T[on]
        k = int(col[on][0])
        g = {"paint": paint(slots[k], "*" if slots[k, 3] else "~" if slots[k, 4] else ""), "group": group(j), "keep": False}
        tn = float(np.clip((tone[on] * area[on]).sum() / max(1e-9, area[on].sum()), 0, 2))
        sets = [(t, rgb[on], tn, 2)]
        P = t.reshape(-1, 3)
        e = np.sort(np.ptp(P, 0))
        if len(t) >= 12 and a > total * 0.008:
            for n in (2, 3):
                sets += [(x, np.broadcast_to(shaded(slots[k, :3] / 255, tn), (len(x), 3)), tn, 1) for x in parted(t, n) if len(x) > 2]
        for x, c, tn_, n in sets:
            cand += [dict(q, tone=tn_, **g) for q in likest(C, x, c, np.full(len(x), slots[k, 3] > 0), n)]
    # the pictures
    S = 84
    views = []
    mid = (lo + hi) / 2
    whole = (S - 4) / max(size[1] * 1.02, np.hypot(size[0], size[2]) * 0.9, 1e-6)
    for yaw, w in ((0.42, 1.0), (-0.42, 1.0), (1.45, 0.55), (-1.45, 0.55), (3.5, 0.45)):
        views.append((eye(yaw, 0.16), mid, whole, w))
    hd = np.isin(joint, list(heads))
    if hd.any() and area[hd].sum() < 0.6 * total:
        P = T[hd].reshape(-1, 3)
        # (its face, not the ends of its horns)
        q = np.concatenate([np.average(P, 0, np.repeat(area[hd], 3))[None] - P.std(0) * 1.9, np.average(P, 0, np.repeat(area[hd], 3))[None] + P.std(0) * 1.9])
        l, h = np.maximum(P.min(0), q[0]), np.minimum(P.max(0), q[1])
        near = (S - 2) / max(1e-6, (h - l).max() * 1.1)
        for yaw, w in ((0.35, 0.45), (-0.35, 0.45)):
            views.append((eye(yaw, 0.1), (l + h) / 2, near, w * max(1, 1)))
    fixed = shown
    cand = fixed + cand
    X = [tris(q) for q in cand]
    frm = np.cumsum([0] + [len(x) for x in X]).astype(np.int32)
    cx = np.concatenate([np.broadcast_to(shaded(np.array([int(inks[q["paint"]][i : i + 2], 16) for i in (0, 2, 4)]) / 255, q["tone"]), (len(x), 3)) for q, x in zip(cand, X)])
    gx = np.concatenate([np.full(len(x), inks[q["paint"]].endswith("*")) for q, x in zip(cand, X)])
    X = np.concatenate(X)
    t, c, ct, cc = [], [], [], []
    for cam, m, k, _ in views:
        a, b = seen(T, rgb, glow, cam, m, k, S)
        t.append(a); c.append(b)
        a, b = seen(X, cx, gx, cam, m, k, S)
        ct.append(a); cc.append(b)
    t, c, ct, cc = (np.ascontiguousarray(np.concatenate(x)) for x in (t, c, ct, cc))
    w = np.array([v[3] for v in views], np.float32)
    depth = np.array([(0.035 if i < 5 else 0.014) * size.max() * v[2] for i, v in enumerate(views)], np.float32)
    cost = np.array([(1, 0.66, 0.9, 1, 1)[q["shape"]] for q in cand], np.float32)
    most = max(len(base), min(MOST["kind" if head["kind"] else "boss"] - len(always), len(base) + GROW))
    picks, gains = np.zeros(len(cand) + 1, np.int32), np.zeros(len(cand) + 1, np.float32)
    n = C.pick(S, len(views), fp(w), nt, fp(t), fp(c), len(cand), ip(frm), fp(ct), fp(cc), fp(cost), len(fixed), most, ctypes.c_float(1.6), fp(depth), ip(picks), fp(gains))
    got = [int(p) for p in picks[:n]]
    # every limb there is, and among the first
    have = {cand[p]["group"] for p in got}
    for j in np.unique(joint):
        a = area[joint == j].sum()
        g = names.index(head["joints"][j - 1]) if head["joints"][j - 1] in names else -1
        if g >= 0 and g not in have and a > 0.0011 * size @ size:
            most_ = [p for p in range(len(fixed), len(cand)) if cand[p]["group"] == g]
            if most_:
                got.insert(min(len(got), first - 1), max(most_, key=lambda p: np.prod(np.sort(cand[p]["z"])[1:])))
                have.add(g)
    L = [cand[p] for p in got]
    # (what only shows now and then stands where it stood: among the first if it was)
    early = [q for q in always if any(q is o for o in old[:first])]
    L = L[: max(1, first - len(early))] + early + L[max(1, first - len(early)) :] + [q for q in always if not any(q is o for o in early)]
    L = [dict(q) for q in L]
    apart(L, inks)
    return L, min(first, len(L)), inks, names


def apart(L, inks):
    """two flat faces in one place flicker: the later of the two gives way by a hair"""
    flat = [q for q in L if q["shape"] in (0, 3, 4)]
    for i, q in enumerate(flat):
        for o in flat[:i]:
            if q["paint"] == o["paint"] and abs(q["tone"] - o["tone"]) < 0.03:
                continue
            if np.abs(q["c"] - o["c"]).max() > (q["z"].max() + o["z"].max()) * 0.87:
                continue
            for a in range(3):
                x = q["R"][:, a]
                d = np.abs(x @ o["R"])
                b = int(np.argmax(d))
                if d[b] < 0.9995:
                    continue
                side = x @ (q["c"] - o["c"])
                for s in (1, -1):
                    gap = (side * s + q["z"][a] / 2) - o["z"][b] / 2
                    if abs(gap) < 0.025:
                        q["c"] = q["c"] + x * s * (0.03 if gap >= 0 else -0.03) * 0.5
                        q["z"] = q["z"].copy()
                        q["z"][a] = max(0.05, q["z"][a] + (0.03 if gap >= 0 else -0.03))


def rows_of(pack):
    d = os.path.join(HUNTER, pack)
    out = {}
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else ():
        if re.match(r"S\d+\.luau$", f):
            for k, line in enumerate(open(os.path.join(d, f)).read().split("\n")):
                m = ROW.match(line)
                if m:
                    out[m[1]] = (os.path.join(d, f), line)
    return out


def read(line):
    m = ROW.match(line)
    raw = zlib.decompress(untext(m[4], int(m[2])), -15)
    return unpack(raw), int(m[5]), m[6].split(), m[7].split()


def write(i, L, first, inks, names):
    for q in L:
        q["first"] = first
    used = sorted({q["paint"] for q in L}), sorted({q["group"] for q in L})
    L = [dict(q, paint=used[0].index(q["paint"]), group=used[1].index(q["group"])) for q in L]
    # (pairs stand together in the list: whoever reads it counts them so)
    raw = encode(L)
    import pack_kit as pk

    z = pk.deflate(raw)
    return '\t%s = { %d, %d, %s, %d, "%s", "%s" },' % (i, len(z), len(raw), pk.lua_str(pk.text85(z)), first, " ".join(inks[k] for k in used[0]), " ".join(names[k] for k in used[1]))


def work(ids, tmp, n):
    sys.path.insert(0, HERE)
    C = lib(tmp)
    have = {k: v for p in PACKS for k, v in rows_of(p).items()}
    out = open(os.path.join(tmp, "finer_%d.txt" % n), "a")
    f = os.path.join(tmp, "finer_%d.bin" % n)
    for k in range(0, len(ids), 24):
        part = [i for i in ids[k : k + 24] if i in have]
        subprocess.check_call(["lune", "run", "tools/blender/dump_meshes", "--", f, *part], cwd=ROOT)
        b = open(f, "rb").read()
        o = 0
        while o < len(b):
            m = struct.unpack_from("<I", b, o)[0]
            head = json.loads(b[o + 4 : o + 4 + m])
            o += 4 + m
            body = b[o : o + 39 * head["nt"]]
            o += len(body)
            was = read(have[head["id"]][1])
            new = finer(C, head, body, was)
            out.write(write(head["id"], *new) + "\n")
            out.flush()
            print("%-24s %3d -> %3d, first %d" % (head["id"], len(was[0]), len(new[0]), new[1]), flush=True)


def put(tmp):
    """what was made, into the packs"""
    new = {}
    for f in sorted(os.listdir(tmp)):
        if re.match(r"finer_\d+\.txt$", f):
            for line in open(os.path.join(tmp, f)).read().split("\n"):
                m = ROW.match(line)
                if m:
                    new[m[1]] = line
    for p in PACKS:
        files = {}
        for i, (f, line) in rows_of(p).items():
            if i in new:
                files.setdefault(f, {})[line] = new[i]
        for f, by in files.items():
            s = open(f).read().split("\n")
            open(f, "w").write("\n".join(by.get(x, x) for x in s))
    print(len(new), "designs written")


if __name__ == "__main__":
    a = sys.argv[1:]
    opt = lambda k, d: a[a.index(k) + 1] if k in a else d  # noqa: E731
    tmp = os.path.abspath(opt("-t", os.path.join(HERE, "out")))
    os.makedirs(tmp, exist_ok=True)
    if a[0] == "put":
        put(tmp)
    elif a[0] == "work":
        work(a[a.index("--") + 1 :], tmp, int(a[1]))
    else:
        ids = [x for x in a[0].split(",") if x]
        if ids == ["all"]:
            ids = sorted({i for p in PACKS for i in rows_of(p)})
        jobs = int(opt("-j", "3"))
        lib(tmp)
        ps = [subprocess.Popen([sys.executable, __file__, "work", str(n), "-t", tmp, "--", *ids[n::jobs]], env=dict(os.environ, OMP_NUM_THREADS="1", OPENBLAS_NUM_THREADS="1")) for n in range(jobs)]
        bad = [p.wait() for p in ps]
        if any(bad):
            sys.exit("a part of it failed")
        put(tmp)

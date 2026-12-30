"""
THE BIG CARVED THINGS OF THE HOLLOW STEPPE (BitLeveling): the dead giant's skull, the stone horses of the Standing Herd.
Each is a body of soft-joined pieces (a distance field), skinned, thinned out and painted here, and written as text into
src/shared/Hunter/SteppeCarved.luau; Hunter/SteppeLook.carved(name) reads it.

    <venv>/bin/python tools/blender/mk_steppe_land.py [names]            all of them, or only these
    <venv>/bin/python tools/blender/mk_steppe_land.py view out.png name  a look at one

In studs; each stands on 0 and looks along -Z. The corners' colors are the paint: the part they are on is white.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "src/shared/Hunter/SteppeCarved.luau")


# ── the field ──
def P(*v):
    return np.array(v, dtype=np.float32)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def ell(p, c, r):
    q = p - P(*c)
    k0 = np.linalg.norm(q / P(*r), axis=-1)
    k1 = np.linalg.norm(q / (P(*r) ** 2), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def cap(p, a, b, ra, rb, flat=None):
    """a bone from a to b, ra thick at a, rb at b. flat: (x, y, z) squeezed so much"""
    if flat is not None:
        f = P(*flat)
        m = min(flat)
        return cap(p / f, np.array(a) / f, np.array(b) / f, ra, rb) * m
    a, b = P(*a), P(*b)
    d = b - a
    t = np.clip(((p - a) @ d) / max(1e-6, float(d @ d)), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * d), axis=-1) - (ra + (rb - ra) * t)


def chain(p, pts, k=3.0):
    """a row of bones: [((x, y, z), r), ...]"""
    out = None
    for (a, ra), (b, rb) in zip(pts, pts[1:]):
        d = cap(p, a, b, ra, rb)
        out = d if out is None else smin(out, d, k)
    return out


def both(f):
    """the same on the other side of x = 0"""
    def g(p):
        q = p.copy()
        q[..., 0] = np.abs(q[..., 0])
        return f(q)
    return g


def noise(p, s, seed=0):
    q = p / s
    return (np.sin(q[..., 0] * 1.7 + seed) * np.cos(q[..., 1] * 1.9 - seed * 0.7) + np.sin(q[..., 2] * 2.1 + q[..., 0] * 0.8 + seed * 1.3) * 0.7 + np.sin(q[..., 1] * 3.1 + q[..., 2] * 1.3) * 0.4) / 2.1


# ── the skull ──
def skull():
    def half(p):
        d = ell(p, (0, 98, 30), (54, 45, 56))
        d = smin(d, cap(p, (0, 82, -14), (0, 60, -112), 37, 21, (1, 0.86, 1)), 26)
        d = smin(d, chain(p, [((10, 120, -34), 9), ((36, 122, -24), 12), ((60, 108, 2), 10), ((62, 96, 24), 7)], 6), 9)       # the brow
        d = smin(d, chain(p, [((34, 66, -66), 9), ((58, 68, -30), 9), ((69, 72, 4), 8.5), ((66, 80, 40), 9), ((44, 92, 66), 10)], 6), 8)  # the cheek bone
        d = smin(d, chain(p, [((0, 100, -60), 6), ((0, 126, -26), 7), ((0, 146, 18), 8), ((0, 140, 60), 8), ((0, 116, 86), 7)], 6), 14)   # a ridge down the middle
        d = smin(d, chain(p, [((22, 47, -116), 8), ((30, 46, -72), 8), ((40, 46, -36), 9)], 5), 8)
        d = smax(d, -ell(p, (59, 97, -8), (21, 17, 20)), 5)        # the eye
        d = smax(d, -ell(p, (46, 94, -6), (22, 14, 15)), 5)
        d = smax(d, -ell(p, (58, 92, 40), (15, 15, 17)), 6)        # behind it
        d = smax(d, -cap(p, (8, 76, -108), (9, 66, -134), 8, 9), 4)  # the nose
        d = smax(d, -ell(p, (0, 28, -36), (27, 30, 96)), 8)        # under it, where the road runs
        d = smax(d, -ell(p, (0, 82, 96), (21, 19, 30)), 6)         # where the neck was
        # its horns, rings in them
        pts = [((38, 128, 36), 15), ((66, 150, 48), 12.5), ((94, 156, 78), 9.5), ((108, 142, 114), 6), ((102, 118, 142), 1.6)]
        h = chain(p, pts, 6)
        h = h + 0.9 * np.sin(np.linalg.norm(p - P(30, 120, 30), axis=-1) * 0.62)
        d = smin(d, h, 7)
        # its tusks and its cheeks stand on the ground
        d = smin(d, chain(p, [((24, 52, -108), 11), ((36, 30, -138), 10), ((44, 12, -170), 7.6), ((41, 3, -202), 5), ((30, 8, -230), 1.2)], 5), 5)
        d = smin(d, chain(p, [((62, 74, 22), 12), ((69, 44, 14), 8.5), ((63, 14, 4), 8), ((54, -14, -6), 12)], 6), 9)
        # its teeth
        for i in range(8):
            z = -38 - i * 10.2
            x = 39 - i * 1.5 if i < 4 else 34.5 - (i - 3) * 2.6
            t = 17 if i in (2, 6) else 11 + (i % 2) * 2.5
            d = smin(d, cap(p, (x, 42, z), (x * 0.97, 38 - t, z + 2), 5, 1.2), 2.2)
        d = d + noise(p, 9, 2) * 0.9 + noise(p, 3.2, 5) * 0.35
        return d

    def paint(p, n, ao):
        bone, dark, moss, hole = P(236, 227, 206), P(150, 138, 120), P(128, 156, 108), P(30, 34, 58)
        c = np.repeat(bone[None], len(p), 0)
        k = np.clip(0.5 + 0.5 * noise(p, 16, 3), 0, 1)[:, None]
        c = c + (dark - c) * k * 0.28
        # horns and tusks: dark at the root
        ax = np.abs(p[:, 0])
        horn = ((p[:, 1] > 128) & (ax > 44)) | ((p[:, 1] < 60) & (p[:, 2] < -118))
        c[horn] = c[horn] * 0.86 + P(120, 104, 92) * 0.14
        up = np.clip((n[:, 1] - 0.45) / 0.4, 0, 1) * np.clip((noise(p, 13, 8) + 0.35) / 0.5, 0, 1) * (p[:, 1] > 70) * (p[:, 2] > -84)
        c = c + (moss - c) * (up * 0.8)[:, None]
        c = c + (hole - c) * ((1 - ao) ** 1.25)[:, None]
        # (dark where it is hollow)
        q = p.copy()
        q[:, 0] = np.abs(q[:, 0])
        for at, r, w in (((57, 96, -7), (22, 18, 21), 0.95), ((45, 93, -6), (24, 16, 17), 0.95), ((58, 92, 40), (15, 15, 17), 0.75), ((8, 71, -122), (11, 13, 19), 0.9), ((0, 82, 100), (22, 20, 30), 0.8)):
            k = np.clip(1 - ell(q, at, r) / 2.6, 0, 1) * w
            c = c + (hole - c) * k[:, None]
        # (a crack over its crown and down its nose)
        crack = np.abs(p[:, 0] - 11 - 7 * np.sin(p[:, 2] * 0.10) - 3 * np.sin(p[:, 1] * 0.23)) < 2.4
        c[crack & (n[:, 1] > 0.2) & (p[:, 1] > 66)] *= 0.62
        return c
    return dict(field=both(half), box=((-118, -28, -240), (118, 178, 154)), step=2.6, faces=5600, paint=paint)


# ── a stone horse ──
def horse(pose):
    """pose: 'stand', 'graze', 'rear', 'run'"""
    def turn(v, a, at):
        c, s = math.cos(a), math.sin(a)
        y, z = v[1] - at[1], v[2] - at[2]
        return (v[0], at[1] + y * c - z * s, at[2] + y * s + z * c)
    hip = (0, 8.6, 4.4)
    lift = {"stand": 0, "graze": 0, "rear": 0.74, "run": 0.06}[pose]

    def B(v):  # (the whole body leans back about its hips when it rears)
        return turn(v, lift, hip)

    def field(p):
        q = p.copy()
        q[..., 0] = np.abs(q[..., 0])
        d = chain(q, [(B((0, 9.2, 4.6)), 2.55), (B((0, 8.9, 0.6)), 2.35), (B((0, 9.2, -3.4)), 2.6)], 2.2)
        d = smin(d, ell(q, B((1.0, 9.6, 4.9)), (1.7, 2.3, 2.2)), 1.2)
        d = smin(d, ell(q, B((1.0, 8.8, -3.9)), (1.55, 2.4, 1.9)), 1.2)
        nk = {"stand": [(0, 10.6, -4.6), (0, 13.4, -6.6), (0, 15.6, -7.6)], "graze": [(0, 9.8, -5.2), (0, 7.4, -8.0), (0, 4.2, -9.4)], "rear": [(0, 10.6, -4.8), (0, 13.6, -6.4), (0, 15.9, -6.8)], "run": [(0, 10.2, -4.9), (0, 12.2, -7.6), (0, 13.6, -9.4)]}[pose]
        nk = [B(v) for v in nk]
        d = smin(d, chain(q, [(nk[0], 2.1), (nk[1], 1.5), (nk[2], 1.15)], 1.5), 1.2)
        hd = {"stand": (0, -2.0, -3.3), "graze": (0, -3.0, -1.4), "rear": (0, 0.2, -3.7), "run": (0, -1.2, -3.7)}[pose]
        h0, h1 = P(*nk[2]), P(*nk[2]) + P(*hd)
        d = smin(d, cap(q, h0, h1, 1.3, 0.78), 0.7)
        d = smin(d, ell(q, tuple(h0 * 0.62 + h1 * 0.38 + P(0.35, -0.35, 0)), (0.85, 1.15, 1.2)), 0.6)
        up = P(*nk[2]) - P(*nk[1])
        up = up / np.linalg.norm(up)
        d = smin(d, cap(q, tuple(h0 + P(0.5, 0, 0) + up * 0.7), tuple(h0 + P(0.72, 0, 0) + up * 2.0), 0.42, 0.1), 0.3)
        # the mane and the tail, one piece of stone each
        nm = np.cross(P(1, 0, 0), up)
        for a, b in ((nk[0], nk[1]), (nk[1], nk[2])):
            a_, b_ = P(*a) - nm * 1.5, P(*b) - nm * 1.15
            d = smin(d, cap(q, tuple(a_), tuple(b_), 0.95, 0.8, None), 0.5)
        t0 = B((0, 10.6, 6.6))
        sway = {"stand": 0.6, "graze": 0.4, "rear": 0.4, "run": 3.2}[pose]
        d = smin(d, chain(q, [(t0, 0.7), ((0, t0[1] - 1.6, t0[2] + 1.6 + sway * 0.4), 1.05), ((0, max(1.4, t0[1] - 6.4 + sway), t0[2] + 1.6 + sway), 0.45)], 0.8), 0.6)
        # legs
        legs = {
            "stand": ([(1.35, 7.4, -4.2), (1.4, 4.0, -4.4), (1.4, 0.6, -4.2)], [(1.4, 8.2, 5.2), (1.45, 4.4, 5.9), (1.45, 0.6, 5.3)]),
            "graze": ([(1.35, 7.4, -4.2), (1.5, 4.0, -4.9), (1.6, 0.6, -5.4)], [(1.4, 8.2, 5.2), (1.45, 4.4, 5.9), (1.45, 0.6, 5.3)]),
            "rear": ([B((1.35, 7.4, -4.4)), B((1.5, 6.0, -7.2)), B((1.5, 3.4, -6.4))], [(1.5, 8.0, 5.0), (1.8, 4.2, 6.2), (1.8, 0.6, 5.0)]),
            "run": ([(1.35, 7.6, -4.6), (1.4, 5.4, -7.4), (1.4, 2.6, -9.2)], [(1.4, 8.2, 5.4), (1.45, 5.2, 7.6), (1.45, 2.0, 9.0)]),
        }[pose]
        for g in legs:
            d = smin(d, chain(q, [(g[0], 1.35), (g[1], 0.72), (g[2], 0.62)], 0.8), 0.9)
            a = P(*g[2])
            d = smin(d, cap(q, tuple(a), tuple(a + P(0, -0.65, -0.12)), 0.7, 0.98), 0.3)
        # the ground it stands in: it has been there so long
        d = smin(d, ell(p, (0, -0.7, 0.4), (3.6, 1.5, 8.2)), 1.0)
        if pose == "run":
            d = smin(d, cap(p, (0, 0, 1.5), (0, 7.0, 0.8), 2.2, 1.3), 1.4)
        elif pose == "rear":
            d = smin(d, cap(p, (0, 0, 6.6), (0, 5.0, 7.0), 1.6, 1.0), 1.4)
        return d + noise(p, 0.9, 3) * 0.12 + noise(p, 2.6, 1) * 0.14

    def paint(p, n, ao):
        stone, pale, moss, dark = P(150, 156, 166), P(196, 200, 206), P(126, 150, 116), P(44, 50, 70)
        k = np.clip(0.5 + 0.6 * noise(p, 2.2, 4), 0, 1)[:, None]
        c = stone + (pale - stone) * k * 0.5
        up = np.clip((n[:, 1] - 0.35) / 0.5, 0, 1) * np.clip((noise(p, 2.4, 9) + 0.4) / 0.5, 0, 1)
        c = c + (moss - c) * (up * 0.7)[:, None]
        foot = np.clip(1 - p[:, 1] / 2.2, 0, 1)[:, None]
        c = c + (P(104, 124, 104) - c) * foot * 0.7
        return c + (dark - c) * ((1 - ao) ** 1.3)[:, None]
    return dict(field=field, box=((-5.2, -2.4, -15.5), (5.2, 27, 14.5)), step=0.34, faces=1150, paint=paint)


SHAPES = {"skull": skull, "horse1": lambda: horse("stand"), "horse2": lambda: horse("graze"), "horse3": lambda: horse("rear"), "horse4": lambda: horse("run")}


# ── its skin (surface nets) ──
def skin(s):
    lo, hi = P(*s["box"][0]), P(*s["box"][1])
    st = s["step"]
    n = np.ceil((hi - lo) / st).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i], dtype=np.float32) * st for i in range(3)], indexing="ij"), -1)
    F = np.empty(n, dtype=np.float32)
    for i in range(n[0]):
        F[i] = s["field"](g[i])
    In = F < 0
    c = np.zeros(n - 1, dtype=int)
    for a in (0, 1):
        for b in (0, 1):
            for d in (0, 1):
                c += In[a:n[0] - 1 + a, b:n[1] - 1 + b, d:n[2] - 1 + d]
    cells = np.argwhere((c > 0) & (c < 8))
    idx = -np.ones(n - 1, dtype=int)
    idx[tuple(cells.T)] = np.arange(len(cells))
    acc, cnt = np.zeros((len(cells), 3)), np.zeros(len(cells))
    E = []
    for a in range(8):
        for ax in range(3):
            if not (a >> ax) & 1:
                E.append((a, a | (1 << ax)))
    for a, b in E:
        oa, ob = np.array([(a >> i) & 1 for i in range(3)]), np.array([(b >> i) & 1 for i in range(3)])
        fa, fb = F[tuple((cells + oa).T)], F[tuple((cells + ob).T)]
        m = (fa < 0) != (fb < 0)
        t = fa[m] / (fa[m] - fb[m])
        acc[m] += (cells[m] + oa) + (ob - oa) * t[:, None]
        cnt[m] += 1
    v = lo + acc / cnt[:, None] * st
    faces = []
    for ax in range(3):
        o = [0, 0, 0]
        o[ax] = 1
        A_, B_ = In[:n[0] - o[0], :n[1] - o[1], :n[2] - o[2]], In[o[0]:, o[1]:, o[2]:]
        for flip, m in ((False, A_ & ~B_), (True, ~A_ & B_)):
            e = np.argwhere(m)
            u, w = [i for i in range(3) if i != ax]
            e = e[(e[:, u] > 0) & (e[:, w] > 0) & (e[:, u] < n[u] - 1) & (e[:, w] < n[w] - 1)]
            q = []
            for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                k = e.copy()
                k[:, u] += du
                k[:, w] += dw
                q.append(idx[tuple(k.T)])
            q = np.stack(q, 1)
            if flip != (ax == 1):
                q = q[:, ::-1]
            faces.append(q)
    return v, np.concatenate(faces)


def grade(s, p, e):
    out = np.zeros_like(p)
    for i in range(3):
        d = np.zeros(3, dtype=np.float32)
        d[i] = e
        out[:, i] = s["field"](p + d) - s["field"](p - d)
    return out / np.maximum(1e-6, np.linalg.norm(out, axis=1))[:, None]


def make(name):
    import bpy
    s = SHAPES[name]()
    v, f = skin(s)
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, q)) for q in v], [], [tuple(map(int, q)) for q in f])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, s["faces"] / (2 * len(f)))
    m.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    e = o.evaluated_get(dg).to_mesh()
    e.calc_loop_triangles()
    V = np.array([tuple(q.co) for q in e.vertices], dtype=np.float32)
    T = np.array([tuple(q.vertices) for q in e.loop_triangles], dtype=int)
    N = grade(s, V, s["step"] * 0.7)
    # (which way round: out)
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    wrong = np.einsum("ij,ij->i", np.cross(b - a, c - a), N[T[:, 0]] + N[T[:, 1]] + N[T[:, 2]]) < 0
    T[wrong] = T[wrong][:, ::-1]
    # how open each place is
    ao = np.ones(len(V))
    size = float(np.max(P(*s["box"][1]) - P(*s["box"][0])))
    for h, w in ((0.012, 0.5), (0.03, 0.8), (0.07, 0.9)):
        d = s["field"](V + N * size * h) / (size * h)
        ao *= 1 - w * np.clip(1 - d, 0, 1) * 0.62
    C = np.clip(s["paint"](V, N, np.clip(ao, 0, 1)), 0, 255)
    bpy.data.objects.remove(o)
    print(name, len(V), "corners", len(T), "faces")
    return V, T, N, C


# ── written down: two signs a number, base 90 ──
SIGNS = "".join(chr(c) for c in range(35, 126) if chr(c) not in "\\")[:90]


def text(nums):
    return "".join(SIGNS[n // 90] + SIGNS[n % 90] for n in nums)


def write(names):
    import re
    old = {}
    if os.path.exists(OUT):
        t = open(OUT).read()
        for m in re.finditer(r"^Carved\.(\w+) = (\{.*\})$", t, re.M):
            old[m.group(1)] = m.group(2)
    for name in names:
        V, T, N, C = make(name)
        lo, hi = V.min(0), V.max(0)
        q = np.round((V - lo) / (hi - lo) * 4095).astype(int)
        # (a palette: colors that are nearly one are one)
        pal, which, seen = [], [], {}
        for c in (np.round(C / 10) * 10).astype(int).clip(0, 255):
            k = tuple(c)
            if k not in seen:
                seen[k] = len(pal)
                pal.append(k)
            which.append(seen[k])
        nn = np.round((N + 1) / 2 * 80).astype(int)
        nrm = [int(a) * 81 + int(b) for a, b in zip(nn[:, 0], nn[:, 2])]
        old[name] = '{ lo = { %s }, hi = { %s }, pal = "%s", pos = "%s", col = "%s", nrm = "%s", up = "%s", tri = "%s" }' % (
            ", ".join("%.2f" % x for x in lo), ", ".join("%.2f" % x for x in hi), text([x for c in pal for x in c]), text(q.reshape(-1).tolist()), text(which), text(nrm), "".join("1" if y >= 0 else "0" for y in N[:, 1]), text(T.reshape(-1).tolist()))
    head = '''--[[
	THE BIG CARVED THINGS OF THE HOLLOW STEPPE, as text (BitLeveling, shared). Made by tools/blender/mk_steppe_land.py:
	change them there. Hunter/SteppeLook.carved(name) reads one. Two signs are a number (base 90).
]]
local Carved = {} :: { [string]: any }
'''
    with open(OUT, "w") as f:
        f.write(head)
        for name in SHAPES:
            if name in old:
                # ("]]" and ">" together would end the place file's script block: tests/project_check)
                f.write("Carved.%s = %s\n" % (name, old[name].replace("]]" + ">", "]\\093>")))
        f.write("return Carved\n")
    print(OUT, os.path.getsize(OUT) // 1024, "KB")


def view(out, name):
    import bpy
    V, T, N, C = make(name)
    me = bpy.data.meshes.new("v")
    me.from_pydata([(q[0], -q[2], q[1]) for q in V.astype(float)], [], [tuple(map(int, q)) for q in T])
    at = me.color_attributes.new("C", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(C):
        at.data[i].color = (*((c / 255.0) ** 2.2), 1)
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("v", me)
    sc = bpy.context.scene
    for q in list(sc.objects):
        bpy.data.objects.remove(q)
    sc.collection.objects.link(o)
    mt = bpy.data.materials.new("m")
    mt.use_nodes = True
    nt = mt.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    a = nt.nodes.new("ShaderNodeVertexColor")
    a.layer_name = "C"
    nt.links.new(a.outputs[0], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.9
    me.materials.append(mt)
    size = max(o.dimensions)
    mid = [float(x) for x in ((V.min(0) + V.max(0)) / 2)]
    import mathutils
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy, sun.rotation_euler = 4, (0.8, 0.2, 0.7)
    sc.collection.objects.link(sun)
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.35, 0.5, 0.75, 1)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.clip_end = 5000
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.render.resolution_x, sc.render.resolution_y = 640, 480
    c = mathutils.Vector((mid[0], -mid[2], mid[1]))
    for i, (yaw, el) in enumerate(((35, 8), (90, 6), (180, -12), (0, 4))):
        y, e_ = math.radians(yaw), math.radians(el)
        d = mathutils.Vector((math.sin(y) * math.cos(e_), math.cos(y) * math.cos(e_), math.sin(e_)))
        cam.location = c + d * size * 1.75
        cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = out.replace(".png", "_%d.png" % i)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "view":
        view(a[1], a[2])
    else:
        write(a or list(SHAPES))

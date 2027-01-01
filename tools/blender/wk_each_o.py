"""
WEAPON KIT, THE SECOND PACK, PART NINE (BitLeveling): what THE SYSTEM leaves behind (Hunter/Measure/Arms, act = 6),
S-grade. Black stone that broke and still hangs where it was, steel too old to have a maker, and the pale light it
was all built round. Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
import numpy as np

from wk_each import *  # noqa: F401,F403
from wk_each_i import turned

TAU = 2 * math.pi


def under(d):
    d.col("blade", (50, 50, 62)).col("edge", (156, 162, 182), "Metal", 0.1).col("trim", (118, 122, 140), "Metal", 0.1).col("cap", (160, 166, 184), "Metal", 0.1)
    d.col("old", (30, 30, 38)).col("ink", (20, 20, 27)).col("glow", (226, 232, 255)).col("grip", (46, 40, 58), "Fabric").col("violet", (94, 62, 150))


def ccw(o):
    return o if area2(o) > 0 else o[::-1]


def sector(cz, r0, r1, a0, a1, n=4, bite=0.0, sy=1):
    """a piece of a flat ring seen along X: its middle at z = cz, a = 0 straight ahead (-Z), a > 0 up; bite: how far its
    upper end is broken off at a slant"""
    at = lambda r, a: (sy * r * math.sin(math.radians(a)), cz - r * math.cos(math.radians(a)))
    out = [at(r1, a0 + (a1 - a0) * i / n) for i in range(n + 1)]
    inn = [at(r0, a0 + (a1 - bite - a0) * i / n) for i in range(n + 1)][::-1]
    mid = [at(r0 * 0.5 + r1 * 0.5, a1 - bite * 1.3), at(r0 * 0.75 + r1 * 0.25, a1 - bite * 0.4)] if bite else []
    return ccw(out + mid + inn)


def marks(d, y0, y1, z, x, seed, w=0.035, g="glow", limb="R", pivot=None, gap=0.13):
    """a line of writing nobody has read, running up both flats: strokes of three lengths, some of them crossed"""
    rng = random.Random(seed)
    y = y0
    while y < y1:
        k = rng.random()
        h = (0.1, 0.2, 0.3)[int(k * 3)]
        L = [[(y, z - h / 2), (y, z + h / 2)]]
        if k > 0.6:  # (a hook on one end)
            L.append([(y, z - h / 2), (y - 0.06, z - h / 2)])
        if k < 0.25:
            L.append([(y, z + h / 2), (y + 0.07, z + h / 2)])
        LN(d, *L, x=x, w=w, g=g, pivot=pivot, limb=limb)
        y += gap * (0.8 + 0.5 * rng.random())


def crust(r, groups, th=0.09, seed=1, lift=(0.0, 0.16), keep=None, detail=2, squash=(1, 1, 1)):
    """a shell of stone that has come apart: a ball's faces in `groups` plates, each pushed out a little way of its own.
    -> [(Geo, direction, how far)]"""
    b = ico(1.0, detail)
    V = np.array(b.v)
    V /= np.linalg.norm(V, axis=1)[:, None]
    rng = np.random.default_rng(seed)
    D = rng.normal(size=(groups, 3))
    for _ in range(60):  # (spread out evenly)
        D /= np.linalg.norm(D, axis=1)[:, None]
        d_ = D[:, None] - D[None]
        q = (d_ ** 2).sum(-1) + np.eye(groups)
        D = D + 0.05 * (d_ / q[..., None] ** 1.5).sum(1)
    D /= np.linalg.norm(D, axis=1)[:, None]
    C_ = np.array([V[f].mean(0) for f in b.f])
    own = np.argmax(C_ @ D.T + 0.05 * rng.normal(size=(len(C_), groups)), axis=1)
    out = []
    for k in range(groups):
        if keep and k not in keep:
            continue
        fs = [f for f, o in zip(b.f, own) if o == k]
        if not fs:
            continue
        ids = sorted({i for f in fs for i in f})
        at = {i: n for n, i in enumerate(ids)}
        jig = 1 + 0.05 * rng.normal(size=len(ids))
        P = [list(V[i] * r * j) for i, j in zip(ids, jig)] + [list(V[i] * (r - th) * 0.97) for i in ids]
        n = len(ids)
        F_ = [[at[i] for i in f] for f in fs] + [[at[i] + n for i in f][::-1] for f in fs]
        ed = {}
        for f in fs:
            for a, c in zip(f, list(f[1:]) + [f[0]]):
                ed[(a, c)] = True
        for a, c in ed:
            if (c, a) not in ed:
                F_.append([at[c], at[a], at[a] + n, at[c] + n])
        far = float(rng.uniform(*lift))
        g = Geo(P, F_).move(*(D[k] * far)).scale(*squash)
        out.append((g, D[k], far))
    return out


@w("bn_last_rule", "greatsword", 5)
def _(d):  # a headsman's blade, square at its end and broken in three: the pieces hang in a line where they always were, a light in every gap
    under(d)
    HI(d, 0.74, 0.096, pom=False)
    LA(d, "cap", [(-1.02, 0.05), (-0.98, 0.14), (-0.84, 0.17), (-0.76, 0.1)], 6)
    GE(d, (0.12, 0.3, 0.12), (0, -1.16, 0), 6)
    # (the guard: what is left of a ring, its broken ends toward the edge)
    PL(d, "trim", ccw([(0.98 + 0.66 * math.cos(math.radians(a)), 0.66 * math.sin(math.radians(a))) for a in range(106, 255, 16)] + [(0.98 + 0.46 * math.cos(math.radians(a)), 0.46 * math.sin(math.radians(a))) for a in range(246, 113, -16)]), 0.03, 0.12, 0.03)
    BX(d, "trim", (0.3, 0.2, 0.62), (0, 0.78, 0), 0.05)
    for s in (1, -1):
        SP(d, "trim", [(0.8, s * 0.3), (0.72, s * 0.62), (0.9, s * 0.86)], 0.17, 0.15)
        GM(d, 0.79, s * 0.2, 0.05, 0.16, 1.2, set_=False)
    # (the first piece: rooted, its end torn)
    A_ = ccw([(0.9, -0.34), (2.14, -0.47), (1.98, -0.2), (2.2, 0.02), (2.02, 0.2), (2.26, 0.42), (0.9, 0.34)])
    BL(d, A_, 0.085, 0.13)
    marks(d, 1.08, 1.92, 0.02, 0.09, 3)
    # (the second: a little out of true)
    p = FL(d, "Shards", (0, 2.8, 0.0), bob=0.035, sway=(1.2, 0, 1.6), period=3.4)
    B_ = ccw([(2.3, -0.48), (3.36, -0.54), (3.5, -0.3), (3.3, -0.06), (3.48, 0.2), (3.3, 0.44), (2.42, 0.45), (2.2, 0.24), (2.4, 0.04), (2.16, -0.18)])
    BL(d, [(y + 0.05, z - 0.03) for y, z in B_], 0.088, 0.13, pivot=p)
    marks(d, 2.56, 3.24, 0.0, 0.092, 8, pivot=p)
    # (the third: square at its end, a notch where it met the block)
    q = FL(d, "Weight", (0, 4.2, 0.02), bob=0.05, sway=(1.6, 0, -2.2), period=4.3)
    C__ = ccw([(3.52, -0.56), (4.8, -0.64), (4.92, -0.5), (4.92, 0.36), (4.84, 0.5), (3.52, 0.46), (3.72, 0.2), (3.52, -0.06), (3.74, -0.3)])
    BL(d, [(y + 0.1, z + 0.035) for y, z in C__], 0.085, 0.14, pivot=q)
    marks(d, 3.98, 4.7, 0.04, 0.09, 14, pivot=q)
    # (the light in the gaps, and crumbs of it that never fell)
    for i, (y, z0, z1) in enumerate(((2.2, -0.3, 0.3), (3.5, -0.34, 0.3))):
        c = FL(d, ("Core", "Halo")[i], (0, y, 0), bob=0.02, period=2.6 + i)
        d.add("glow", tube([(0, y - 0.05, z0), (0, y + 0.1, z0 * 0.4), (0, y - 0.03, 0.0), (0, y + 0.11, z1 * 0.5), (0, y + 0.02, z1)], [0.01, 0.035, 0.045, 0.035, 0.01], 5), pivot=c)
        for k, (dy, z, r) in enumerate(((0.02, -0.66, 0.07), (0.16, 0.62, 0.055), (-0.14, 0.7, 0.04))):
            d.add("blade", ico(r, 0).rot("x", 40 * k + 20 * i).move(0.03 * (k - 1), y + dy, z), pivot=c)
    points(d, 1.4, 4.9)


@w("bn_shut_door", "towershield", 5)
def _(d):  # one leaf of the doors down there: an arch cut in half, bands of old iron, half of its great seal, and a crack that is lit
    under(d)
    F.arming(d, 5, "baton")
    H, W_ = 1.86, 1.02
    top = [(0.62 + 1.24 * math.cos(math.radians(a)), W_ - 2 * W_ * math.sin(math.radians(a))) for a in range(0, 91, 13)]
    o = ccw([(-H, W_), (-H, -W_ + 0.34), (-H + 0.2, -W_ + 0.16), (-H + 0.34, -W_)] + top[::-1])
    SH(d, o, 0.15, 0.07, 0.07, g="blade", curve=0.02)
    # (a frame of steel down its outer side and over the arch, a stone lip inside it)
    rim = [(y, z) for y, z in top[::-1]]
    d.add("trim", ribs([[(0.15, y - 0.06, z + 0.06 if z < W_ - 0.1 else z - 0.02) for y, z in rim]], 0.13, 0.07, two=False), "L", wear=0.012)
    d.add("trim", ribs([[(0.15, 0.62, -W_ + 0.07), (0.15, -H + 0.4, -W_ + 0.07)]], 0.13, 0.07, two=False), "L", wear=0.012)
    # (where the two leaves met: a tongue of steel, teeth in it)
    BX(d, "trim", (0.2, 2 * H - 0.1, 0.14), (0.1, 0.0, W_ - 0.05), 0.03, limb="L")
    for i in range(7):
        BX(d, "cap", (0.24, 0.16, 0.16), (0.11, -1.56 + 0.52 * i, W_ + 0.03), 0.03, limb="L")
    # (sunk fields, one over another, and what is written in them)
    for y0, y1, z0 in ((-1.62, -0.84, -0.74), (0.72, 1.34, -0.3)):
        q = ccw([(y0, z0), (y1, z0 + (0.34 if y1 > 1 else 0)), (y1, 0.8), (y0, 0.8)])
        SF(d, "old", q, 0.145, 0.02, 0.01, 0.015)
        rng = random.Random(y0)
        for k in range(4):
            y = y0 + 0.13 + (y1 - y0 - 0.26) * k / 3
            z = z0 + 0.42 if y1 > 1 else z0 + 0.12
            while z < 0.7:
                L = rng.choice((0.06, 0.12, 0.2))
                LL(d, [(y, z), (y, min(0.72, z + L))], x=0.168, w=0.032, g="trim")
                if rng.random() > 0.6:
                    LL(d, [(y - 0.045, z + L * 0.5), (y + 0.045, z + L * 0.5)], x=0.168, w=0.024, g="trim")
                z += L + 0.075
    # (three iron bands with their rivets)
    for y in (-0.7, 0.6, -1.74):
        BX(d, "trim", (0.1, 0.13, 1.86), (0.17, y, 0.02), 0.025, limb="L")
        for k in range(5):
            d.add("cap", ico(0.05, 1).move(0.235, y, -0.8 + 0.4 * k), "L")
    # (half of the seal: rings in rings, cut by the edge)
    half = lambda r0, r1, a0=90, a1=270, n=12: ccw([(r1 * math.sin(math.radians(a - 180)), W_ - 0.13 + r1 * math.cos(math.radians(a))) for a in [a0 + (a1 - a0) * i / n for i in range(n + 1)]] + [(r0 * math.sin(math.radians(a - 180)), W_ - 0.13 + r0 * math.cos(math.radians(a))) for a in [a1 - (a1 - a0) * i / n for i in range(n + 1)]])
    SF(d, "trim", half(0.82, 1.0), 0.15, 0.09, 0.03, 0.02)
    SF(d, "old", half(0.52, 0.76), 0.15, 0.06, 0.02, 0.02)
    SF(d, "cap", half(0.28, 0.44, 90, 222, 9), 0.15, 0.12, 0.03, 0.02)
    SF(d, "glow", half(0.0, 0.16), 0.17, 0.08, 0.03, 0.02) if False else d.add("glow", ico(0.17, 1).scale(0.7, 1, 1).move(0.2, 0, W_ - 0.3), "L")
    for a in (118, 150, 182, 214, 246):
        t = math.radians(a)
        d.add("glow", box(0.03, 0.05, 0.15, 0.01).rot("x", -(a - 180)).move(0.215, 0.64 * math.sin(t - math.pi), W_ - 0.13 + 0.64 * math.cos(t)), "L")
    # (the crack, from the arch to the seal, lit from behind)
    LL(d, [(1.5, -0.24), (1.3, -0.46), (1.02, -0.4), (0.84, -0.62), (0.62, -0.5), (0.46, -0.58), (0.3, -0.34)], x=0.165, w=0.045, g="glow", lift=0.02)
    LL(d, [(1.02, -0.4), (0.94, -0.18), (0.8, -0.1)], x=0.165, w=0.028, g="glow", lift=0.018)
    LL(d, [(-1.3, -0.96), (-1.12, -0.7), (-1.2, -0.5), (-0.98, -0.34)], x=0.17, w=0.03, g="glow", lift=0.018)
    # (and the corner that came off, still there)
    p = FL(d, "Shards", (0, -H + 0.1, -W_ + 0.1), limb="L", bob=0.05, period=3.1)
    d.add("blade", box(0.2, 0.2, 0.22, 0.05).rot("x", 38).move(0.03, -H - 0.0, -W_ + 0.06), "L", p)
    d.add("blade", ico(0.09, 0).move(0.05, -H - 0.18, -W_ + 0.3), "L", p)
    BEND(d)
    d.point("ShieldFace", (0.4, 0, 0), "L")


@w("bn_no_face", "daggers", 5)
def _(d):  # a mask with nobody behind it, split down the middle: half of it on either hand, one white slit each, and a long tooth out of its chin
    under(d)
    HI(d, 0.46, 0.076, pom=False)
    LA(d, "cap", [(-0.64, 0.02), (-0.58, 0.1), (-0.5, 0.11), (-0.46, 0.07)], 6)
    # (half a face, its brow at the hand and its chin toward the tip; the cut side is the back)
    b = 0.5
    o = ccw([(b, 0.2), (b - 0.06, -0.06), (b + 0.02, -0.3), (b + 0.2, -0.46), (b + 0.46, -0.5), (b + 0.74, -0.42), (b + 0.98, -0.24), (b + 1.14, -0.02), (b + 1.06, 0.1), (b + 0.92, 0.04), (b + 0.78, 0.17), (b + 0.6, 0.08), (b + 0.42, 0.2), (b + 0.24, 0.12)])
    slit = ccw([(b + 0.4, -0.4), (b + 0.27, -0.22), (b + 0.3, 0.02), (b + 0.43, -0.06), (b + 0.49, -0.24)])
    PL(d, "trim", o, 0.1, 0.15, 0.05, holes=[slit])
    PL(d, "blade", ccw([(b + 0.08, -0.1), (b + 0.16, -0.3), (b + 0.24, -0.4), (b + 0.19, -0.2), (b + 0.2, 0.02)]), 0.03, 0.18, 0.15)
    PL(d, "blade", ccw([(b + 0.57, -0.44), (b + 0.76, -0.34), (b + 0.98, -0.16), (b + 0.84, -0.1), (b + 0.66, -0.2), (b + 0.57, -0.3)]), 0.03, 0.18, 0.15)
    PL(d, "glow", slit, 0.02, 0.125, 0.11, wear=False)
    LN(d, [(b + 0.52, -0.02), (b + 0.72, -0.06), (b + 0.9, -0.02)], x=0.15, w=0.03, g="ink")
    # (a horn back from its brow)
    SP(d, "trim", [(b + 0.1, -0.34), (b - 0.02, -0.6), (b + 0.14, -0.86)], 0.15, 0.11)
    # (the tooth)
    t = ccw([(b + 0.86, -0.2), (b + 1.16, -0.25), (b + 1.56, -0.2), (b + 1.98, -0.04), (b + 2.36, 0.22), (b + 1.9, 0.14), (b + 1.46, 0.08), (b + 1.1, 0.1), (b + 0.9, 0.08)])
    BL(d, t, 0.062, 0.1)
    LN(d, [(b + 1.16, -0.05), (b + 1.56, -0.04), (b + 2.0, 0.08)], x=0.052, w=0.03)
    # (what broke off along the cut, and hasn't gone)
    p = FL(d, "Shards", (0, b + 0.6, 0.3), bob=0.04, period=2.7)
    for y, z, r in ((b + 0.16, 0.34, 0.075), (b + 0.5, 0.33, 0.055), (b + 0.86, 0.28, 0.07), (b + 1.14, 0.24, 0.04)):
        d.add("trim", ico(r, 0).scale(0.6, 1.2, 1).rot("x", y * 90).move(0, y, z), pivot=p)
    d.add("glow", tube([(0, b + 0.06, 0.27), (0, b + 0.4, 0.29), (0, b + 0.8, 0.24), (0, b + 1.1, 0.17)], [0.006, 0.02, 0.02, 0.006], 4))
    points(d, b + 1.0, b + 2.3)


@w("bn_broken_orbit", "longbow", 5)
def _(d):  # a third of a ring as heavy as a bridge, still in its blocks and still trying to turn; a smaller one goes round the hand
    under(d)
    H, zs = 2.62, 0.62
    BOW(d, H - 0.02, zs, L=2.1)
    R, cz = 3.82, 3.4
    # (arms from the grip into the ring)
    BOTH(d, "trim", FP(ccw([(0.28, -0.1), (0.3, 0.1), (0.52, -0.1), (0.66, -0.3), (0.5, -0.36), (0.36, -0.24)]), 0.1, 0.03, 0.04))
    cuts = ((6.6, 14.6, 0), (15.4, 23.4, 0), (24.4, 31.6, 0), (33.2, 42.6, 5.0))
    for i, (a0, a1, bite) in enumerate(cuts):
        o = sector(cz, R - 0.15, R + 0.19, a0, a1, 4, bite)
        g = FP(o, 0.13 if i % 2 == 0 else 0.11, 0.045, 0.06)
        BOTH(d, "blade", g)
        # (a steel rail along its outer side)
        BOTH(d, "trim", FP(sector(cz, R + 0.15, R + 0.27, a0 + 0.5, a1 - 0.5, 4), 0.08, 0.02, 0.05))
        # (a mark cut in every block, lit)
        m = (a0 + a1) / 2
        at = lambda r, a: (0, r * math.sin(math.radians(a)), cz - r * math.cos(math.radians(a)))
        for k, (da, L) in enumerate(((-1.5, 0.2), (0.0, (0.11, 0.2, 0.06, 0.15)[i]), (1.5, (0.2, 0.07, 0.15, 0.11)[i]))):
            BOTH(d, "glow", box(0.285 if i % 2 == 0 else 0.245, 0.032, L, 0.008).rot("x", m + da).move(*at(R + 0.02 - (0.1 - L / 2) * (1 if k != 1 else -1), m + da)), wear=None)
    # (the light between the blocks)
    for a in (15.0, 23.9, 32.4):
        BOTH(d, "glow", tube([at(R - 0.14, a), at(R + 0.18, a)], 0.035, 5), wear=None)
    # (a block that came off the end of each, hanging on)
    for s in (1, -1):
        p = FL(d, "Shards" if s > 0 else "Weight", (0, s * (H + 0.1), 0.66), bob=0.05, period=2.9 + 0.4 * s)
        d.add("blade", FP(ccw([(s * (H + 0.02), 0.5), (s * (H + 0.2), 0.52), (s * (H + 0.3), 0.74), (s * (H + 0.12), 0.84), (s * (H + 0.02), 0.72)]), 0.1, 0.03, 0.05), pivot=p)
        d.add("blade", ico(0.06, 0).move(0, s * (H + 0.42), 0.9), pivot=p)
    # (the small one)
    h = FL(d, "Halo", (0, 0, -0.1), spin=(16, 0, 0), period=5)
    for a0, a1 in ((10, 118), (132, 226), (250, 330)):
        d.add("trim", FP(sector(-0.1, 0.6, 0.7, a0, a1, 9), 0.04, 0.02, 0.02), pivot=h)
    for a in (64, 180, 290):
        t = math.radians(a)
        d.add("glow", ico(0.045, 0).move(0, 0.65 * math.sin(t), -0.1 - 0.65 * math.cos(t)), pivot=h)


@w("bn_bare_core", "orb", 5)
def _(d):  # a piece of the light in its chest: nine plates of stone round it that keep trying to close, and a violet heart that won't let them
    under(d)
    p = FL(d, "Core", (0, 0, 0), bob=0.03, spin=(0, 14, 0), period=3.0)
    d.add("glow", ico(0.4, 2), pivot=p)
    for i in range(5):  # (it leaks: points out of it)
        a = math.radians(72 * i + 11)
        y = (0.5, -0.35, 0.1, -0.1, 0.35)[i]
        v = np.array([math.cos(a), y, math.sin(a)])
        v = v / np.linalg.norm(v)
        d.add("glow", tube([tuple(v * 0.3), tuple(v * 0.62)], [0.06, 0.004], 5), pivot=p)
    d.add("violet", hoop(0.46, 0.05, 0.03, 22).rot("x", 24), pivot=p)
    d.add("violet", hoop(0.46, 0.05, 0.03, 22).rot("z", 70), pivot=p)
    # (the plates: two halves that turn against each other)
    bits = crust(0.6, 13, 0.09, 7, (0.06, 0.2), keep=(0, 1, 2, 4, 5, 7, 8, 9, 11), squash=(1, 1.06, 1))
    a = FL(d, "Shards", (0, 0, 0), spin=(0, -7, 0), bob=0.02, period=4.1)
    b = FL(d, "Weight", (0, 0, 0), spin=(0, 9, 0), bob=0.03, period=5.3)
    for i, (g, v, far) in enumerate(bits):
        d.add("blade", g, pivot=a if i % 2 == 0 else b, wear=0.016)
        # (a steel clamp on every other one)
        if i % 3 == 0:
            c = v * (0.66 + far)
            d.add("trim", ico(0.1, 1).scale(1, 1, 1).move(*c), pivot=a if i % 2 == 0 else b)
            d.add("glow", ico(0.05, 1).move(*(v * (0.74 + far))), pivot=a if i % 2 == 0 else b)
    # (its ring, broken twice)
    h = FL(d, "Halo", (0, 0, 0), spin=(0, -18, 0), period=5)
    for a0, a1 in ((0, 148), (176, 292), (310, 342)):
        g = Geo()
        n = max(3, int((a1 - a0) / 12))
        for i in range(n):
            t = a0 + (a1 - a0) * (i + 0.5) / n
            L = 0.98 * math.radians((a1 - a0) / n) * 1.02
            g += box(0.11, 0.12, L, 0.03).move(0.98, 0, 0).rot("y", t)
        d.add("trim", g.rot("z", 17), pivot=h, wear=0.012)
    points(d, -0.9, 0.95)


@w("bn_undo", "bell", 5)
def _(d):  # a bell that broke and is always a moment from being whole: its lip hangs in six pieces just off where they belong, its tongue a white wedge
    under(d)
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, 5, -0.36, 0.36, 0.084)
    LA(d, "cap", [(-0.62, 0.02), (-0.56, 0.1), (-0.46, 0.13), (-0.38, 0.09)], 6)
    y = 0.36
    LA(d, "trim", [(y, 0.1), (y + 0.05, 0.2), (y + 0.13, 0.2), (y + 0.18, 0.11)], 8)
    # (the crown and the shoulder, whole; their edge torn)
    P = [(y + 0.16, 0.1), (y + 0.24, 0.3), (y + 0.42, 0.43), (y + 0.66, 0.49), (y + 0.78, 0.515)]
    jag = (0.0, 0.1, -0.05, 0.07, 0.13, -0.02, 0.05, -0.07, 0.11, 0.02)
    d.add("blade", turned(P, 0, 360, 20, 0.07, jag), wear=0.014)
    for yy, r in ((y + 0.4, 0.45), (y + 0.48, 0.47)):
        d.add("trim", hoop(r, 0.035, 0.04, 20).move(y=yy))
    for i in range(10):
        a = 36 * i
        d.add("glow", box(0.02, 0.1 if i % 3 else 0.17, 0.03).move(0.5, y + 0.6, 0).rot("y", a))
    # (the lip: six pieces, each out by a little of its own)
    L = [(y + 0.9, 0.56), (y + 1.06, 0.64), (y + 1.2, 0.76), (y + 1.27, 0.8)]
    out = (0.05, 0.12, 0.03, 0.16, 0.08, 0.11)
    for i in range(6):
        a0, a1 = 60 * i + 4, 60 * i + 56 - (10 if i % 2 else 0)
        m = math.radians((a0 + a1) / 2)
        q = FL(d, ("Shards", "Weight", "Tassel")[i % 3], (0, y + 1.05, 0), bob=0.03 + 0.012 * (i % 3), period=2.6 + 0.5 * (i % 3))
        k = out[i]
        g = turned(L, a0, a1, 5, 0.07).move(k * math.cos(m), 0.03 * (i % 3), k * math.sin(m))
        d.add("blade", g, pivot=q, wear=0.014)
        d.add("trim", turned([(y + 1.22, 0.79), (y + 1.3, 0.83)], a0 + 2, a1 - 2, 5, 0.05, None, 1.0, 1.0).move(k * math.cos(m), 0.03 * (i % 3), k * math.sin(m)), pivot=q)
    # (the light that holds them)
    h = FL(d, "Halo", (0, y + 0.86, 0), spin=(0, 20, 0), period=5)
    d.add("glow", hoop(0.53, 0.03, 0.022, 26, 20, 200).move(y=y + 0.87) + hoop(0.53, 0.03, 0.022, 26, 228, 330).move(y=y + 0.87), pivot=h)
    # (the tongue)
    p = FL(d, "Core", (0, y + 0.3, 0), sway=(9, 0, 9), period=2.0)
    d.add("trim", tube([(0, y + 0.26, 0), (0, y + 0.86, 0)], 0.03, 5), pivot=p)
    d.add("glow", lathe([(y + 0.8, 0.02), (y + 0.98, 0.15), (y + 1.12, 0.12), (y + 1.52, 0.0)], 6), pivot=p)

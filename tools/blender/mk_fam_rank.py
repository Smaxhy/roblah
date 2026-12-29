"""
MONSTER KIT, A BOSS GROWS WITH ITS GATE (BitLeveling). A story boss is met at six Gate ranks in one body.
Here each rank puts something on it that shows from sixty studs away, and keeps what the ranks below gave:
  D (2) spikes where it strikes with      C (3) a crest or shoulder pieces      B (4) what it is grows out of its back
  A (5) a mantle or a second pair of horns                                      S (6) a crown, and its weapon's own head
The joints are the same at every rank. (Hunter/MonsterKit shows a piece from its rank up.)
"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, mk, np
from mk_fam_boss3 import bell, lefthand
from mk_fam_boss2 import rose
import mk_fam_boss3  # noqa: F401

D, C, B, A_, S = 2, 3, 4, 5, 6


class at_rank:
    """what is added to m inside belongs to this rank and those above"""

    def __init__(self, m, r):
        self.m, self.r = m, r

    def __enter__(self):
        self.n = len(self.m.pieces)

    def __exit__(self, *_):
        P = self.m.pieces
        for i in range(self.n, len(P)):
            j, g, r, p, e = P[i]
            P[i] = (j, g, self.r, p, e)


def grows(id):
    """the boss as it was, and fn(m) after it"""
    was = mk.DESIGNS[id]

    def put(fn):
        def whole(k):
            m = was(k)
            fn(m)
            return m

        whole.__module__ = __name__
        mk.DESIGNS[id] = whole
        return fn

    return put


def segs(m):
    return [j for j in m.order if j.startswith("Seg")]


def out(m, j, slot, n, L, w, kind="crystal", want=BACK, seed=9, apart=0.45, **o):
    erupt(m, j, slot, n, L, w, kind, want, seed, phase=0, apart=apart, **o)


def spikes(m, joints, slot, L=0.5, r=0.12, n=3, want=OUTW, seed=3):
    for j in joints:
        if j in m.joints:
            for p, d in skin(m, j, n, want, seed, 0.3):
                m.add(j, spike(slot, p - d * 0.08, p + d * L + A((0, 0.25 * L, 0)), r, n=5, box=0.15), gear=True)


def arc(slot, c, R, a0, a1, w, n=11, t=0.05):
    """a crescent, thickest at its middle, seen from the front"""
    a = [a0 + (a1 - a0) * i / (n - 1) for i in range(n)]
    return limb(slot, [A(c) + A((sn(q) * R, cs(q) * R, 0)) for q in a], [(t, t + w * sn(180 * i / (n - 1))) for i in range(n)], n=4, sq=0, box=0.3)


def mask(p, k=1.0, z=0.0, y=0.0, x=0.0):
    g = plate("mask", [(0, 0.95), (0.62, 0.6), (0.70, -0.1), (0.34, -0.95), (-0.34, -0.95), (-0.70, -0.1), (-0.62, 0.6)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.07, 0.05, crown=0.14, box=0.6)
    g = g + blob("dark", (0, -0.42, -0.16), (0.24, 0.26, 0.05), seg=(4, 7), box=0) + both(limb("dark", [(0.14, 0.22, -0.16), (0.46, 0.32, -0.11)], 0.06, n=4, box=0))
    return g.scale(k).turn(euler(z=z)).turn(euler(y=y, x=x)).move(p)


# ── the story's own ──────────────────────────────────────────────────────────
@grows("ws_break")
def _(m):
    Q_ = segs(m)
    with at_rank(m, D):
        spikes(m, ("MandR", "MandL"), "rim", 0.55, 0.13, 2)
        onhead(m, both(spike("metal", (0.85, -0.1, -0.7), (1.75, 0.1, -1.3), 0.2, n=5)))
    with at_rank(m, C):  # (broken plates of its shell stand up off the first four rings)
        for i, j in enumerate(Q_[1:5]):
            lo, hi = box(m, j)
            z, k = (lo[2] + hi[2]) / 2, 1.2 - 0.12 * i
            m.add(j, both(plate("metal", [(0, 0), (0.62, 0.1), (0.95, 1.1), (0.55, 2.1), (0.42, 1.4), (0.05, 1.5)], (hi[0] * 0.55, hi[1] - 0.25, z), unit(A((0.75, 0.25, 0.55))) * k, unit(A((0.5, 1, 0.1))) * k, 0.09, 0.07, edge="rim", edge_w=0.09, box=0.5)), gear=True)
    with at_rank(m, B):
        for i, j in enumerate(Q_[5:9]):
            lo, hi = box(m, j)
            m.add(j, both(gem("rim", (hi[0] * 0.6, hi[1] + 0.35, (lo[2] + hi[2]) / 2), 0.32, 1.7, n=5, low=0.3, R=euler(z=-34, x=20), box=0.3)), gear=True)
    with at_rank(m, A_):
        horns(m, [(0.55, 0.75, 0.2), (1.55, 1.35, 0.5), (2.5, 2.5, 0.2), (2.55, 3.7, -0.9), (2.0, 4.1, -2.0)], 0.36, "metal", rings=0.12)
        onhead(m, both(join([ring("chain", (1.45 + 0.05 * i, 1.0 - 0.36 * i, 0.3), 0.2, 0.065, n=7, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0.1) for i in range(5)])))
    with at_rank(m, S):
        crown_(m, "rim", None, 9, 2.5, 0.85, style="ice", w=0.3, lean=0.6, k=1.0)
        j = Q_[-1]
        lo, hi = box(m, j)
        e = A((0, 1.0, hi[2] - 0.5))
        m.add(j, join([plate("metal", [(0, 0), (0.55, 0.7), (0.35, 2.0), (0, 2.9), (-0.25, 1.5), (-0.4, 0.5)], e, (0, 0, 1), (sn(a), cs(a), 0.55), 0.08, 0.06, edge="rim", edge_w=0.09, box=0.5) for a in (-76, -36, 0, 36, 76)]) + blob("rim", e, 0.42, seg=(5, 8), box=0.3), gear=True)


@grows("ws_breaker")
def _(m):
    Q_ = segs(m)

    def yoke(j, half, up, k):
        lo, hi = box(m, j)
        z, y = (lo[2] + hi[2]) / 2, hi[1] + up
        g = limb("wood", [(-half, y + 0.25, z), (0, y, z), (half, y + 0.25, z)], [0.12, 0.2, 0.12], n=6, box=0.4) + both(limb("bronze", [(0.55, hi[1] - 0.6, z), (0.3, y, z)], 0.13, n=5, box=0.2) + ring("trim", (half - 0.25, y + 0.2, z), 0.22, 0.06, n=8, axis=(1, 0, 0), box=0))
        g = g + both(bell(k, "bronze").move((half - 0.25, y - 0.95 * k - 0.1, z)) + blob("glow", (half - 0.25, y - 1.0 * k - 0.1, z), 0.2 * k, seg=(4, 6), box=0))
        m.add(j, g, gear=True)

    with at_rank(m, D):
        onhead(m, both(horn("bone", [(0.55, -0.35, -0.95), (1.05, -0.55, -1.5), (1.25, -0.1, -2.1)], 0.2, 0.03, n=6, mid=1)))
    with at_rank(m, C):
        yoke(Q_[1], 2.5, 0.7, 1.0)
    with at_rank(m, B):
        yoke(Q_[5], 2.2, 0.6, 0.85)
    with at_rank(m, A_):
        onhead(m, both(horn("bone", [(0.75, -0.2, -0.6), (1.9, -0.6, -1.3), (2.6, 0.5, -2.2), (2.3, 1.9, -2.6)], 0.34, 0.03, n=7, mid=2, rings=0.1) + ring("trim", (1.55, -0.45, -1.05), 0.36, 0.08, n=9, axis=(1, -0.3, -0.6), box=0.1)))
        neckruff(m, ("band_", "cloth", "cloth2"), 9, 1.8, 0.8, r=1.2, back=1.6, a0=72)
    with at_rank(m, S):
        crown_(m, "trim", "glow", 10, 1.5, 1.05, w=0.24, lean=0.45, k=1.15)
        j = Q_[3]
        lo, hi = box(m, j)
        z = (lo[2] + hi[2]) / 2
        P = [(-1.5, hi[1] - 1.2, z), (-1.75, 3.2, z), (-1.05, 4.9, z), (0, 5.5, z), (1.05, 4.9, z), (1.75, 3.2, z), (1.5, hi[1] - 1.2, z)]
        m.add(j, limb("trim", P, 0.17, n=6, mid=1, box=0.5) + bell(1.9, "bronze").move((0, 3.15, z)) + blob("glow", (0, 3.05, z), 0.42, seg=(5, 8), box=0.1) + join([spike("trim", (sn(a) * 1.55, 3.7 + cs(a) * 1.75, z), (sn(a) * 2.4, 3.9 + cs(a) * 2.7, z), 0.16, n=4, box=0.1) for a in (-60, -30, 0, 30, 60)]), gear=True)


@grows("ws_echo")
def _(m):
    t = trunk(m)
    s = A(m.F["sh"])
    with at_rank(m, D):
        for q, e in (("ArmR", 1), ("ArmL", -1)):
            p = A((e * 1.32, 2.55, -0.55))
            m.add(q, mask(p, 0.34, z=-e * 10, y=-e * 25), gear=True)
    with at_rank(m, C):  # (a face on each shoulder, horned)
        for q, e in (("ArmR", 1), ("ArmL", -1)):
            p = s * A((e, 1, 1)) + A((e * 0.42, 0.42, -0.25))
            m.add(q, mask(p, 0.78, z=-e * 16, y=-e * 42) + join([horn("horn", [p + A((e * 0.1, 0.4, 0.2)), p + A((e * (0.55 + 0.25 * i), 1.0 - 0.2 * i, 0.3)), p + A((e * (0.75 + 0.4 * i), 1.75 - 0.45 * i, 0.05))], 0.15, 0.02, n=5, mid=1, box=0.3) for i in range(2)]), gear=True)
    with at_rank(m, B):
        out(m, t, "trim", 7, 1.5, 0.3, "crystal", BACK, 11)
    with at_rank(m, A_):  # (more voices than one can carry: they stand behind it on staves)
        o = A((0, 3.0, 0.9))
        for i in range(7):
            a = -84 + 28 * i
            L = 3.0 + 0.35 * (i % 2)
            e = o + A((sn(a) * L, cs(a) * L * 0.95 + 0.2, 0.25))
            m.add(t, limb("horn", [o, lerp(o, e, 0.55) + A((0, 0.15, 0.25)), e], [0.10, 0.08, 0.06], n=5, mid=1, box=0.15) + mask(e + A((0, 0.1, -0.12)), 0.60, z=-a * 0.8), gear=True)
    with at_rank(m, S):
        crown_(m, "trim", None, 9, 1.9, 0.75, w=0.17, lean=0.4)
        c, r, J = hr_(m)
        m.add(J, mask(c + A((0, 2.35, 0.1)), 0.95) + both(horn("horn", [c + A((0.4, 2.8, 0.15)), c + A((1.25, 3.1, 0.2)), c + A((1.55, 4.0, 0.0))], 0.2, 0.02, n=6, mid=1, box=0.4)) + ring("trim", c + A((0, 2.35, 0.2)), 1.15, 0.07, n=18, axis=(0, 0, 1), box=0.2), gear=True)


@grows("ws_herald")
def _(m):
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "trim", 0.55, 0.13, 2)
    with at_rank(m, C):

        def fn(r):
            g = G()
            for i in range(3):
                b = A((0.1 + 0.3 * i, 0.62 - 0.1 * i, 0.12 * (i - 1)))
                g = g + horn("metal", [b, b + A((0.35 + 0.15 * i, 0.75, 0.05)), b + A((0.45 + 0.42 * i, 1.75 - 0.3 * i, -0.1))], 0.22, 0.02, n=6, mid=1, rings=0.1, tip="trim", box=0.3)
            return g

        shoulders(m, fn)
    with at_rank(m, B):
        neckruff(m, ("cloth", "cloth2"), 9, 1.5, 0.75, back=1.6, r=1.05, a0=82)
    with at_rank(m, A_):  # (four banners now)
        for s in (1, -1):
            back(m, X.banner(6.2, 1.7, 3.4, "cloth2" if s > 0 else "cloth", "wood", "trim", "glow", "trim").turn(euler(z=-s * 34)).move(s * 0.95, -0.6, 0.35), 0.6, 0.1)
    with at_rank(m, S):
        crown_(m, "trim", "glow", 9, 2.4, 0.62, w=0.2, lean=0.5, k=1.08)
        disc(m, "trim", 2.0, 0.6, 0.9, 14, 0.9, 0.08)
        g = plate("metal", [(0.3, 2.3), (0.42, 3.3), (0, 4.9), (-0.42, 3.3), (-0.3, 2.3)], (0, 0, 0), (0, 0, 1), (0, 1, 0), 0.07, 0.05, edge="trim", edge_w=0.09, box=0.6)
        for e in (1, -1):
            g = g + plate("trim", [(e * 0.15, 0.45), (e * 0.62, 0.8), (e * 0.95, 1.7), (e * 0.55, 1.4), (e * 0.42, 2.3), (e * 0.2, 1.3)], (0, 0, 0), (0, 0, 1), (0, 1, 0), 0.06, 0.05, box=0.3)
        hold(m, g + gem("glow", (0, 0.75, 0), 0.32, 0.8, n=5, box=0), 30)


@grows("ws_tide")
def _(m):
    lo, hi = box(m, "Body")
    b = A(m.joints["Torso"]["at"])

    def scallop(R):
        """a sea shell, open to the sky"""
        P = [(0.18 * R, 0)] + [(sn(a) * R * (1.0 if i % 2 == 0 else 0.9), cs(a) * R * (1.0 if i % 2 == 0 else 0.9)) for i, a in enumerate(range(100, -101, -20))] + [(-0.18 * R, 0)]
        return plate("pearl", P[::-1], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.07, 0.06, crown=0.25 * R, box=1.0) + join([limb("silver", [(0, 0.05, -0.12), (sn(a) * R * 0.5, cs(a) * R * 0.5, -0.26 * R), (sn(a) * R * 0.98, cs(a) * R * 0.98, -0.1)], [0.05, 0.08, 0.05], n=4, box=0) for a in (-80, -40, 0, 40, 80)])

    with at_rank(m, D):
        for i in range(8):
            j = "Tent%db" % (i + 1)
            if j in m.joints and i % 2 == 0:
                spikes(m, (j,), "pearl", 0.5, 0.12, 2, UPW, i)
    with at_rank(m, C):
        for e in (1, -1):
            m.add("Body", scallop(1.45).turn(euler(z=-e * 50, y=-e * 20)).move((e * 1.05, hi[1] - 1.0, 0.2)), gear=True)
    with at_rank(m, B):
        out(m, "Body", "pearl", 8, 1.5, 0.34, "horn", UPW, 5)
    with at_rank(m, A_):  # (the wave she came in on stands behind her)
        o = b + A((0, 0.5, 0.75))
        g = G()
        for i in range(9):
            a = -88 + 22 * i
            L = 4.1 - 0.28 * abs(i - 4)
            d = unit(A((sn(a), cs(a), 0.12)))
            u = unit(A((cs(a), -sn(a), 0)))
            g = g + plate("gown2" if i % 2 else "gown", [(-0.12, 0), (0.12, 0), (0.62, L * 0.72), (0.28, L), (0, L * 0.88), (-0.28, L), (-0.62, L * 0.72)], o, u, d, 0.05, 0.05, box=0.7) + limb("silver", [o + A((0, 0, -0.1)), o + d * L * 0.9 + A((0, 0, -0.1))], [0.08, 0.03], n=4, box=0)
        m.add("Torso", g, gear=True)
    with at_rank(m, S):
        crown_(m, "pearl", None, 10, 2.4, 0.75, style="coral", w=0.26, lean=0.5, k=1.2)
        h = b + A((1.1, 1.0, -0.78))
        g = limb("silver", [(0, -2.6, 0), (0, 2.6, 0)], 0.085, n=6, box=0.6) + ring("pearl", (0, 2.5, 0), 0.2, 0.09, n=8, box=0.1) + spike("silver", (0, 2.5, 0), (0, 4.7, 0), 0.2, n=4, box=0.3)
        for e in (1, -1):
            g = g + horn("silver", [(0, 2.55, 0), (e * 0.75, 2.75, 0), (e * 0.85, 3.4, 0), (e * 0.6, 4.2, 0)], 0.15, 0.02, n=5, mid=1, box=0.3)
        m.add("ArmR", (g + gem("glow", (0, 2.75, 0), 0.24, 0.5, n=5, box=0)).turn(euler(x=-12)).move(h), gear=True)


@grows("ws_stone")
def _(m):
    s = A(m.F["sh"])
    t = trunk(m)
    lo, hi = box(m, t)
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "gold", 0.5, 0.18, 2)
    with at_rank(m, C):  # (a keep on each shoulder)
        c = s + A((0.35, 0.95, 0))
        g = block("stone", c, (1.55, 1.0, 1.6), 0.12, box=1.0) + block("gold", c + A((0, 0.42, 0)), (1.72, 0.2, 1.76), 0.05, box=0.2)
        for x in (-1, 0, 1):
            for z in (-1, 1):
                g = g + block("stone2", c + A((x * 0.62, 0.78, z * 0.62)), (0.40, 0.55, 0.40), 0.05, box=0.15)
        g = g + block("glow", c + A((0.80, -0.08, 0)), (0.06, 0.5, 0.28), 0.02, box=0)
        m.pair("Arm", g, gear=True)
    with at_rank(m, B):
        out(m, t, "gold", 6, 1.3, 0.4, "crystal", BACK, 13)
    with at_rank(m, A_):  # (and his city at his back)
        g = G()
        for i, (x, H) in enumerate(((-2.0, 6.2), (-1.05, 7.3), (0, 8.2), (1.05, 7.3), (2.0, 6.2))):
            z, w = hi[2] + 0.30, 0.86 - 0.06 * (i % 2)
            y0 = 2.9
            g = g + block("stone2" if i % 2 else "stone", (x, (y0 + H) / 2, z), (w, H - y0, w), 0.08, box=0.8) + block("gold", (x, H, z), (w * 1.22, 0.18, w * 1.22), 0.04, box=0) + lathe("gold", [(0, w * 0.72), (1.25, 0.02)], n=4, at=(x, H + 0.05, z), box=0.4) + block("glow", (x, H - 0.75, z - w * 0.5), (0.2, 0.55, 0.06), 0.02, box=0)
        m.add(t, g + block("stone", (0, 4.6, hi[2] + 0.1), (4.6, 1.1, 0.5), 0.08, box=0.6), gear=True)
    with at_rank(m, S):
        crown_(m, "gold", "glow", 10, 2.3, 0.9, style="gothic", w=0.34, lean=0.32, k=1.45)
        g = block("gold", (0, 2.5, 0), (1.62, 1.62, 0.7), 0.08, box=0.5) + spike("gold", (0, 3.1, 0), (0, 4.6, 0), 0.42, n=4, box=0.4)
        for e in (1, -1):
            g = g + lathe("stone", [(0, 0.95), (0.5, 0.85), (1.5, 0.04)], n=4, R=rotm("x", 90 * e), at=(0, 2.5, e * 1.2), box=0.6)
            for x in (1, -1):
                g = g + spike("gold", (x * 0.65, 2.5, e * 0.9), (x * 1.5, 2.7, e * 1.3), 0.2, n=4, box=0.1)
        hold(m, g, 28)


@grows("ws_thorn")
def _(m):
    t = trunk(m)
    lo, hi = box(m, t)
    s = A(m.joints["ArmR"]["at"])
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "thorn", 0.75, 0.13, 4)
    with at_rank(m, C):
        g = rose("rosec", s + A((0.55, 0.75, -0.25)), 0.62, (0.6, 0.8, -0.5))
        for i in range(4):
            a = -10 + 30 * i
            b = s + A((0.35, 0.55, 0.1 * i - 0.1))
            g = g + horn("thorn", [b, b + A((sn(a) * 0.9 + 0.2, cs(a) * 0.9, 0.15)), b + A((sn(a + 22) * 2.1, cs(a + 22) * 2.1, -0.05))], 0.19, 0.02, n=5, mid=1, box=0.3)
        m.pair("Arm", g, gear=True)
    with at_rank(m, B):
        out(m, t, "bark", 7, 2.0, 0.32, "horn", BACK, 15)
    with at_rank(m, A_):  # (a hedge grows up behind her)
        o = A((0, lo[1] + (hi[1] - lo[1]) * 0.62, 0.95))
        g = G()
        for i in range(7):
            a = -75 + 25 * i
            L = 6.2 - 0.45 * abs(i - 3)
            P = [o, o + A((sn(a) * L * 0.38, cs(a) * L * 0.30, 0.45)), o + A((sn(a) * L * 0.78, cs(a) * L * 0.68, 0.35)), o + A((sn(a) * L * 0.86, cs(a) * L, -0.15))]
            g = g + limb("bark", P, [0.24, 0.19, 0.13, 0.03], n=5, mid=1, box=0.3)
            for u in range(1, 3):
                q = lerp(P[u], P[u + 1], 0.35)
                g = g + join([spike("thorn", q, q + A((e * 0.6 * cs(a), 0.35 + 0.3 * abs(sn(a)), -0.1)), 0.10, n=4, box=0.05) for e in (1, -1)])
            g = g + tuft("leaf", P[2], (sn(a + 60), cs(a + 60), 0), 1.0, 0.5, 0.2, thick=0.14)
        m.add(t, g, gear=True)
    with at_rank(m, S):
        disc(m, "thorn", 3.3, 2.4, 1.9, 14, 2.2, 0.12, style="petal", raysl="rosec")
        c, r, J = hr_(m)
        m.add(J, rose("rosec2", c + A((0, 1.55 * r, -0.15)), 1.15 * r, (0, 0.8, -0.8)), gear=True)


# ── the isle, and those of far away ──────────────────────────────────────────
@grows("ws_isle_knight")
def _(m):
    s = A(m.F["sh"])
    t = trunk(m)
    lo, hi = box(m, t)
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "trim", 0.42, 0.08, 2)
    with at_rank(m, C):
        g = G()
        for i in range(4):
            a = 8 + 26 * i
            g = g + gem("glassw2" if i % 2 else "trim", s + A((0.15 + sn(a) * 0.95, 0.2 + cs(a) * 0.95, 0.02 * i)), 0.25, 2.3 - 0.25 * i, 0.15, n=4, low=0.3, R=rotm("z", -a), box=0.25)
        m.pair("Arm", g, gear=True)
    with at_rank(m, B):
        out(m, "Seg2", "trim", 4, 0.9, 0.2, "crystal", BACK, 7, apart=0.25)
        out(m, "Seg3", "trim", 4, 0.8, 0.18, "crystal", BACK, 8, apart=0.25)
    with at_rank(m, A_):  # (a third pair of wings, the greatest)
        at = A(m.joints["WingR"]["at"])
        for d, L, w in (((0.62, 1.5, 0.3), 5.0, 0.80), ((1, -0.75, 0.4), 3.4, 0.55)):
            d = unit(A(d))
            v = unit(np.cross(d, A((0, 0, 1))))
            m.pair("Wing", plate("glassw", [(0, -w * 0.2), (L * 0.4, -w * 0.85), (L * 0.85, -w), (L, -w * 0.1), (L * 0.8, w * 0.8), (L * 0.35, w * 0.6), (0, w * 0.2)], at, d, v, 0.025, 0.02, edge="trim", edge_w=0.08, box=0.8) + limb("trim", [at, at + d * L * 0.95], [0.08, 0.02], n=4, box=0), gear=True)
    with at_rank(m, S):
        crown_(m, "trim", None, 9, 3.6, 0.8, style="ice", w=0.28, lean=0.62, k=1.05)
        g = G()
        for i in range(4):
            a = 90 * i + 45
            g = g + plate("trim", [(0.15, 0.7), (0.85, 0.95), (0.95, 1.7), (0.35, 2.6), (0.12, 3.2)], (0, 0, 0), (cs(a), 0, sn(a)), (0, 1, 0), 0.04, 0.04, box=0.3)
        hold(m, g + gem("glassw2", (0, 3.9, 0), 0.24, 2.6, n=6, low=0.4, box=0.5) + gem("glow", (0, 0.65, 0), 0.34, 0.5, n=6, box=0), 30)


@grows("ws_isle_queen")
def _(m):
    lo, hi = box(m, "Body")
    a0, a1 = box(m, "Abdomen")
    with at_rank(m, D):
        spikes(m, ("LegR1", "LegL1", "LegR2", "LegL2"), "silver", 0.45, 0.08, 1)
    with at_rank(m, C):
        for i in range(3):
            p = A((0.22, hi[1] - 0.25, lo[2] + 0.45 + 0.42 * i))
            m.add("Body", both(plate("silver", [(0, 0), (0.42, 0.05), (0.62, 0.9), (0.42, 2.0 - 0.2 * i), (0.16, 1.0)], p, unit(A((0.35, 0, 0.9))), unit(A((0.42, 1, 0.2))), 0.04, 0.04, edge="trim", box=0.4)), gear=True)
    with at_rank(m, B):
        for i in range(4):
            z = a0[2] + 0.6 + 0.85 * i
            m.add("Abdomen", both(plate("v2", [(0, -0.35), (1.0, -0.1), (1.55, 0.55), (0.9, 0.5), (0.1, 0.4)], (a1[0] * 0.75, (a0[1] + a1[1]) / 2 + 0.15, z), unit(A((1, 0.35, 0.2))), (0, 0.15, 1), 0.04, 0.03, edge="trim", box=0.4)), gear=True)
    with at_rank(m, A_):  # (a sting as long as a lance, and a mantle of glass)
        e = A((0, (a0[1] + a1[1]) / 2, a1[2] - 0.2))
        g = horn("silver", [e, e + A((0, -0.1, 0.9)), e + A((0, 0.35, 1.9)), e + A((0, 1.2, 2.7))], 0.34, 0.02, n=6, mid=1, rings=0.1, box=0.4)
        g = g + join([gem("glow", e + A((sn(a) * 0.45, cs(a) * 0.45, 0.35)), 0.16, 1.1, n=5, low=0.3, R=basis(unit(A((sn(a), cs(a), 1.1)))), box=0.1) for a in range(0, 360, 60)])
        m.add("Abdomen", g, gear=True)
        for i in range(5):  # (and her tail stands up like a peacock's)
            a = -56 + 28 * i
            d, u = unit(A((sn(a), cs(a), 0.28))), unit(A((cs(a), -sn(a), 0)))
            L = 4.4 - 0.45 * abs(i - 2)
            m.add("Abdomen", plate("glassw", [(-0.1, 0), (0.1, 0), (0.72, L * 0.66), (0.4, L * 0.9), (0, L), (-0.4, L * 0.9), (-0.72, L * 0.66)], e + A((0, 0.2, -0.5)), u, d, 0.04, 0.03, edge="silver", edge_w=0.09, box=0.7) + blob("egg", e + A((0, 0.2, -0.5)) + d * L * 0.76, (0.3, 0.34, 0.12), seg=(4, 8), box=0.05), gear=True)
    with at_rank(m, S):
        crown_(m, "silver", None, 11, 3.6, 0.6, w=0.17, lean=0.7, k=1.1)
        disc(m, "silver", 2.6, 1.4, 0.9, 16, 1.3, 0.09, style="shard", raysl="glow")


@grows("ws_far_sand")
def _(m):
    t = trunk(m)
    lo, hi = box(m, t)
    z0 = (lo[2] + hi[2]) / 2 + 0.2
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "gold", 0.5, 0.13, 2)
    with at_rank(m, C):
        horns(m, [(0.5, 0.55, 0.1), (1.35, 1.0, 0.45), (2.05, 2.0, 0.2), (1.95, 3.2, -0.7)], 0.30, "gold", rings=0.12)
    with at_rank(m, B):
        out(m, t, "salt", 6, 1.6, 0.4, "crystal", OUTW, 5)
    with at_rank(m, A_):  # (two suns carried on poles, their cloths behind)
        for e in (1, -1):
            b, p = A((e * 0.95, hi[1] - 0.3, z0 + 0.9)), A((e * 2.5, hi[1] + 4.2, z0 + 1.5))
            g = limb("gold", [b, p], [0.12, 0.08], n=6, box=0.3) + lathe("amber", [(-0.06, 0.62), (0.06, 0.62)], n=12, R=rotm("x", 90), at=p, box=0.3) + ring("gold", p, 0.72, 0.10, n=14, axis=(0, 0, 1), box=0.2)
            g = g + join([spike("gold", p + A((sn(a), cs(a), 0)) * 0.75, p + A((sn(a), cs(a), 0)) * 1.4, 0.15, n=4, box=0.05) for a in range(0, 360, 45)])
            q = lerp(b, p, 0.72)
            g = g + plate("cloth", [(0, 0.5), (1.5, 0.35), (1.25, -0.6), (1.7, -1.5), (0.2, -1.2)], q, unit(A((e * 0.75, 0.1, 0.65))), (0, 1, 0), 0.04, 0.03, edge="gold", box=0.6)
            m.add(t, g, gear=True)
    with at_rank(m, S):
        crown_(m, "gold", "amber", 9, 2.0, 0.75, style="gothic", w=0.3, lean=0.5, k=1.05)
        o = A((0, hi[1] + 2.0, z0 + 0.95))
        g = ring("gold", o, 1.75, 0.16, n=24, axis=(0, 0, 1), box=0.5) + join([gem("gold" if i % 2 else "amber", o + A((sn(20 * i), cs(20 * i), 0)) * (2.35 if i % 2 else 2.15), 0.24, 1.35 if i % 2 else 0.8, 0.1, n=4, R=rotm("z", -20 * i), box=0.1) for i in range(18)])
        m.add(t, g + join([limb("gold", [o + A((sn(a), cs(a), 0)) * 0.6, o + A((sn(a), cs(a), 0)) * 1.7], 0.07, n=4, box=0) for a in range(0, 360, 60)]) + ring("gold", o, 0.62, 0.09, n=14, axis=(0, 0, 1), box=0), gear=True)
        e = A((1.27, 1.65, -4.0))
        m.pair("Fore", horn("gold", [e + A((0.35, 0.1, 0.2)), e + A((0.95, 0.35, -0.9)), e + A((0.35, 0.2, -2.3))], 0.30, 0.02, n=6, mid=2, box=0.5) + spike("gold", e + A((0.6, 0.3, 0.1)), e + A((1.5, 0.9, 0.3)), 0.2, n=5, box=0.1), gear=True)


@grows("ws_far_silent")
def _(m):
    s = A(m.F["sh"])
    t = trunk(m)
    c, r, J = hr_(m)
    with at_rank(m, D):
        spikes(m, ("ArmR", "ArmL"), "metal", 0.45, 0.09, 2)
    with at_rank(m, C):  # (a half moon on each shoulder, its horns up)
        m.pair("Arm", arc("metal", s + A((0.55, 0.95, 0)), 0.85, 50, 310, 0.26, n=11, t=0.05) + gem("glow", s + A((0.55, 0.95, 0)), 0.20, 0.5, n=5, box=0.1), gear=True)
    with at_rank(m, B):
        out(m, t, "snow", 7, 1.5, 0.28, "crystal", BACK, 12)
    with at_rank(m, A_):  # (the night stands behind it: a greater moon, bells without tongues hung from it)
        p = c + A((0, 0.55, 0.95))
        g = arc("metal", p, 3.0, -128, 128, 0.62, n=17, t=0.05)
        for i in range(7):
            a = -96 + 32 * i
            q = p + A((sn(a) * 3.05, cs(a) * 3.05, 0))
            g = g + limb("stitch", [q, q - A((0, 0.55, 0))], 0.03, n=3, box=0) + lathe("metal", [(0, 0.30), (0.12, 0.24), (0.45, 0.14), (0.52, 0.03)], n=7, at=q - A((0, 1.05, 0)), box=0.1)
        m.add(t, g, gear=True)
    with at_rank(m, S):
        crown_(m, "snow", None, 9, 2.8, 0.75, style="ice", w=0.2, lean=0.4, k=1.05)
        q, J2 = lefthand(m)
        o = q - A((0, 1.05, 0))
        g = ring("metal", o, 1.05, 0.08, n=16, axis=(0, 0, 1), box=0.3) + join([gem("moon" if i % 2 else "metal", o + A((sn(45 * i), cs(45 * i), 0)) * 1.4, 0.16, 0.95, 0.08, n=4, R=rotm("z", -45 * i), box=0.1) for i in range(8)])
        m.add(J2, g, gear=True)


@grows("ws_far_ash")
def _(m):
    t = trunk(m)
    s = A(m.joints["ArmR"]["at"])
    with at_rank(m, D):
        spikes(m, ("ForeR", "ForeL"), "basalt2", 0.55, 0.2, 3)
    with at_rank(m, C):
        g = rock("basalt", s + A((0.55, 0.65, 0)), (0.95, 0.6, 0.85), 3, 2, 0.16, seg=(4, 8), box=0.8)
        for i in range(3):
            a = 5 + 30 * i
            g = g + gem("basalt2", s + A((0.55 + sn(a) * 0.9, 0.75 + cs(a) * 0.9, 0.15 * (i - 1))), 0.36, 1.8 - 0.25 * i, n=5, low=0.3, R=rotm("z", -a), box=0.3)
        m.pair("Arm", g + limb("lava", [s + A((0.05, 0.9, -0.75)), s + A((0.55, 0.65, -0.88)), s + A((1.1, 0.75, -0.7))], [0.05, 0.13, 0.04], n=4, box=0), gear=True)
    with at_rank(m, B):
        out(m, t, "basalt2", 6, 1.6, 0.5, "crystal", BACK, 14)
    with at_rank(m, A_):  # (the hill has chimneys)
        for x, H, w in ((0, 3.6, 0.85), (1.25, 2.7, 0.66), (-1.25, 2.7, 0.66)):
            b = A((x, 3.6, 0.75))
            d = unit(A((x * 0.22, 1, 0.22)))
            g = lathe("basalt", [(-0.4, w), (H * 0.35, w * 0.72), (H * 0.8, w * 0.42), (H, w * 0.52)], n=7, R=basis(d), at=b, box=0.8) + lathe("lava", [(0, w * 0.42), (0.05, w * 0.36)], n=7, R=basis(d), at=b + d * H, box=0)
            g = g + join([limb("lava", [b + d * H + A((sn(a) * w * 0.5, 0, -cs(a) * w * 0.5)), b + d * H * 0.6 + A((sn(a + 12) * w * 0.62, 0, -cs(a + 12) * w * 0.62))], [0.11, 0.03], n=4, box=0) for a in (-40, 25, 150)])
            m.add(t, g + X.fire(b + d * H, 1.1, 0.34, 3, slot="lava", core="glow", seed=int(x * 3) + 5), gear=True)
    with at_rank(m, S):
        c, r, J = hr_(m)
        g = G()
        for i in range(9):
            a = 40 * i
            L = 2.3 if i == 0 else 1.75 if i % 2 == 0 else 1.2
            g = g + gem("basalt2" if i % 2 else "lava", c + A((sn(a) * 0.72, 0.55 + L * 0.42, -cs(a) * 0.68)), 0.21, L, n=5, low=0.35, R=basis(unit(A((sn(a) * 0.45, 1, -cs(a) * 0.45)))), box=0.2)
        m.add(J, g, gear=True)
        e = A((1.7, 0.75, -0.35))
        m.pair("Fore", rock("basalt", e, (0.95, 0.85, 0.95), 5, 2, 0.16, seg=(5, 8), box=0.8) + join([gem("basalt2", e + A((x * 0.5, 0.0, -0.85)), 0.26, 1.2, n=5, low=0.3, R=euler(x=-80), box=0.2) for x in (-1, 0, 1)]) + limb("lava", [e + A((-0.7, 0.45, -0.7)), e + A((0, 0.25, -0.98)), e + A((0.7, 0.5, -0.65))], [0.05, 0.15, 0.05], n=4, box=0), gear=True)


@grows("ws_far_flood")
def _(m):
    Q_ = segs(m)
    with at_rank(m, D):
        spikes(m, ("MandR", "MandL"), "bone", 0.55, 0.12, 2)
    with at_rank(m, C):  # (a frill it spreads)
        g = G()
        for i in range(5):  # (none lower than its chin: its head lies near the floor)
            a = 20 + 19 * i
            d = unit(A((sn(a), cs(a), 0.28)))
            v = unit(A((cs(a), -sn(a), 0)))
            L = 2.35 - 0.18 * abs(i - 2)
            g = g + plate("fin", [(0, -0.18), (L * 0.6, -0.42), (L, -0.05), (L * 0.75, 0.42), (0, 0.18)], d * 0.75 + A((0, 0, 0.35)), d, v, 0.05, 0.04, edge="fin2", box=0.4) + limb("fin2", [d * 0.7 + A((0, 0, 0.27)), d * (0.75 + L * 0.95) + A((0, 0, 0.3))], [0.08, 0.02], n=4, box=0)
        onhead(m, both(g))
    with at_rank(m, B):
        for j in Q_[5:9]:
            lo, hi = box(m, j)
            z = (lo[2] + hi[2]) / 2
            m.add(j, both(limb("coral", [(hi[0] * 0.5, hi[1] - 0.4, z), (hi[0] * 0.95, hi[1] + 0.35, z), (hi[0] * 0.8, hi[1] + 1.2, z + 0.2)], [0.18, 0.13, 0.03], n=5, mid=1, box=0.3)), gear=True)
    with at_rank(m, A_):  # (coral antlers, as old as a reef)
        P = [A(p) for p in ((0.45, 0.8, 0.15), (1.2, 1.9, 0.6), (2.1, 3.0, 0.5), (2.35, 4.4, -0.1))]
        g = limb("coral", P, [0.30, 0.25, 0.18, 0.04], n=6, mid=1, box=0.5)
        for u, d, L in ((1, (-0.15, 1, -0.5), 1.5), (1, (1, 0.35, -0.2), 1.2), (2, (1, 0.6, 0.1), 1.3), (2, (-0.45, 1, -0.2), 1.3)):
            q = P[u]
            g = g + limb("coral", [q, q + unit(A(d)) * L * 0.6 + A((0, 0.08, 0)), q + unit(A(d)) * L + A((0, 0.3, 0))], [0.17, 0.12, 0.03], n=5, mid=1, box=0.1)
        onhead(m, both(g))
    with at_rank(m, S):
        crown_(m, "lamp", None, 9, 1.8, 0.8, style="ice", w=0.2, lean=0.7, k=0.95)
        onhead(m, both(join([blob("lamp", p, 0.33, seg=(4, 7), box=0.1) for p in ((2.35, 4.5, -0.1), (3.2, 3.55, 0.6), (2.35, 2.5, 0.4))])))
        j = Q_[-1]
        lo, hi = box(m, j)
        e = A((0, 1.0, hi[2] - 0.6))
        g = join([plate("fin", [(0, -0.2), (1.2, 0.3), (2.5, 1.9), (1.5, 1.5), (0.7, 1.5), (0, 0.9)], e, unit(A((sn(a), cs(a), 0))), (0, 0, 1), 0.06, 0.05, edge="fin2", edge_w=0.1, box=0.7) for a in (75, -75, 0)])
        m.add(j, g, gear=True)


@grows("ws_far_frost")
def _(m):
    lo, hi = box(m, "Body")
    with at_rank(m, D):
        onhead(m, both(spike("rune", (0.42, -0.35, -1.25), (0.5, -1.35, -1.55), 0.14, n=5)))
    with at_rank(m, C):  # (blades of ice at the shoulder)
        for i, (z, L, a) in enumerate(((-1.35, 2.5, 30), (-0.85, 2.0, 48), (-0.35, 1.5, 62))):
            d = unit(A((sn(a), cs(a), 0.25)))
            m.add("Body", both(gem("ice" if i % 2 == 0 else "rune", A((0.42, hi[1] - 0.45, z)) + d * L * 0.42, 0.34, L, 0.2, n=5, low=0.3, R=basis(d), box=0.4)), gear=True)
    with at_rank(m, B):
        out(m, "Body", "ice", 7, 1.5, 0.3, "crystal", BACK, 9)
    with at_rank(m, A_):  # (and antlers of it)
        P = [A(p) for p in ((0.4, 0.75, 0.2), (1.1, 1.7, 0.9), (2.0, 2.9, 0.9), (2.1, 4.5, 0.2))]
        g = horn("ice", P, 0.26, 0.03, n=6, mid=1, box=0.5, tip="rune")
        for u, d, L in ((1, (0.1, 1, -0.75), 1.6), (2, (1, 0.7, 0), 1.3), (2, (-0.25, 1, -0.7), 1.5)):
            g = g + spike("rune", P[u], P[u] + unit(A(d)) * L, 0.17, n=5, box=0.15)
        onhead(m, both(g))
    with at_rank(m, S):
        c, r, J = hr_(m)
        crown_(m, "rune", None, 7, 1.5, 0.75, style="ice", w=0.18, lean=0.35, k=0.8)
        p = c + A((0, 0.5, 0.75))
        m.add(J, join([gem("rune" if i % 2 else "ice", p + A((sn(a), cs(a), 0)) * (2.15 if i % 2 else 2.4), 0.24, 1.7 if i % 2 == 0 else 1.0, 0.13, n=5, R=rotm("z", -a), box=0.2) for i, a in enumerate(range(-120, 121, 24))]), gear=True)
        l2, h2 = box(m, "Tail2")
        e = A((0, (l2[1] + h2[1]) / 2, h2[2] - 0.3))
        ds = [unit(A((sn(a), cs(a) * 0.5 + 0.2, 1.2))) for a in (0, 70, -70)]
        m.add("Tail2", join([gem("ice" if i else "rune", e + d * 0.8, 0.26, 1.5 if i else 2.0, 0.14, n=5, low=0.3, R=basis(d), box=0.3) for i, d in enumerate(ds)]), gear=True)


# ── five that are met at four or five ranks, from the lowest of them up ─────────────────────
import mk_fam_boss1  # noqa: E402,F401
import mk_fam_boss7  # noqa: E402,F401
import mk_fam_minotaurs  # noqa: E402,F401
from mk_fam_boss8 import anchor  # noqa: E402


def feathers(slots, n, L, w, a0, step, z=0.0):
    """half a pair of spread wings, flat to the front, from its root at the middle of the world"""
    g = G()
    for i in range(n):
        a = a0 + step * i
        d, u = A((sn(a), cs(a), 0)), A((cs(a), -sn(a), 0))
        q = L * (1 - 0.09 * i)
        g = g + plate(slots[i % len(slots)], [(-0.4 * w, 0.12 * L), (0.4 * w, 0.12 * L), (w / 2, 0.82 * q), (0, q), (-w / 2, 0.82 * q)], (0, 0, z + 0.025 * i), u, d, 0.03, 0.03, box=0.5 if i % 2 == 0 else 0.2)
    return g


@grows("tb_tomb")
def _(m):  # met at D, C, B, A and S
    F = m.F
    with at_rank(m, C):  # (the seal of the vault: a scarab on its chest, wings out to the arms)
        g = both(feathers(("gold", "lapis"), 4, 1.45, 0.34, 58, 17)) + blob("lapis", (0, 0.05, -0.10), (0.30, 0.42, 0.18), seg=(5, 8), box=0.4) + blob("gold", (0, 0.46, -0.10), (0.18, 0.15, 0.14), seg=(4, 7), box=0) + ring("gold", (0, 0.84, -0.08), 0.24, 0.06, n=10, axis=(0, 0, 1), box=0.3)
        m.add("Torso", g.move((0, 3.30, -0.78)), gear=True)
    with at_rank(m, B):  # (its own coffin, the lid in two, open behind it)
        for s in (1, -1):
            half = [(0, -1.75), (0.66, -1.62), (0.92, 0.55), (0.74, 1.20), (0.52, 1.38), (0.56, 1.95), (0.30, 2.42), (0, 2.5)]
            g = plate("gold", [(s * x, y) for x, y in (half if s > 0 else half[::-1])], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="lapis", edge_w=0.12, box=1.0)
            for i in range(4):
                g = g + block("lapis" if i % 2 else "red", (s * 0.38, -1.25 + 0.5 * i, -0.11), (0.60, 0.16, 0.06), 0.02, box=0.2 if i % 2 else 0)
            m.add("Torso", g.turn(euler(y=s * 34, z=-s * 20)).move((s * 0.85, 3.75, 0.95)), gear=True)
    with at_rank(m, A_):  # (two of its dogs, one on each shoulder)
        s_ = A(F["sh"])
        c = s_ + A((0.28, 0.72, -0.10))
        g = limb("dark", [c + A((0, -0.35, 0.25)), c + A((0, 0.05, 0.05)), c + A((0, 0.12, -0.35))], [0.26, 0.30, 0.22], n=7, sq=0.2, box=1.0)
        g = g + limb("dark", [c + A((0, 0.08, -0.30)), c + A((0, -0.06, -0.98))], [0.17, 0.08], n=6, sq=0.3, box=0.8) + limb("gold", [c + A((0, -0.26, 0.20)), c + A((0, -0.14, -0.12))], 0.31, n=7, box=0.2)
        for e in (1, -1):
            b = c + A((e * 0.15, 0.26, 0.02))
            g = g + spike("dark", b, b + A((e * 0.12, 0.95, 0.10)), 0.15, n=4, flat=0.6, box=0.5) + spike("gold", b + A((0, 0.06, -0.07)), b + A((e * 0.10, 0.72, 0.0)), 0.08, n=3, flat=0.5, box=0) + blob("glow", c + A((e * 0.17, 0.12, -0.44)), 0.07, seg=(3, 5), box=0)
        m.pair("Arm", g, gear=True)
    with at_rank(m, S):  # (the sun that is below, risen behind it)
        c = A((0, 4.55, 1.45))
        g = ring("gold", c, 2.55, 0.13, n=20, axis=(0, 0, 1), box=0.8) + ring("sun", c, 2.05, 0.06, n=20, axis=(0, 0, 1), box=0.3)
        for i in range(16):
            a = 22.5 * i
            d = A((sn(a), cs(a), 0))
            L = 1.45 if i % 2 == 0 else 0.85
            g = g + spike("gold" if i % 2 == 0 else "sun", c + d * 2.5, c + d * (2.5 + L), 0.24, n=4, flat=0.5, box=0.4)
        m.add("Torso", g, gear=True)
        c, r, J = hr_(m)
        g = horn("gold", [c + A((0.16, 0.55, -0.80)), c + A((0.24, 0.95, -1.25)), c + A((0.26, 1.45, -1.15)), c + A((0.24, 1.70, -1.40))], 0.12, 0.08, n=5, mid=1, box=0.3) + blob("lapis", c + A((0.25, 1.38, -1.12)), (0.20, 0.26, 0.07), seg=(4, 6), box=0.3)
        m.add(J, both(g), gear=True)


@grows("tb_drowned")
def _(m):  # met at C, B, A and S
    with at_rank(m, B):  # (her anchors, let go)
        for s in (1, -1):
            p = A((s * 1.72, 6.35, 0.30))
            g = limb("wood2", [p + A((-s * 0.95, 0.02, 0)), p + A((s * 0.12, 0.12, 0))], 0.12, n=5, box=0.5) + join([ring("iron", p - A((0, 0.08 + 0.24 * i, 0)), 0.15, 0.05, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), m=4, box=0.2 if i == 1 else 0) for i in range(4)])
            m.add("Body", g + anchor(2.2, "iron", 0.85).turn(euler(y=s * 24) @ euler(z=180)).move(p - A((0, 1.32, 0))), gear=True)
    with at_rank(m, A_):  # (two more masts, from two more ships)
        for s in (1, -1):
            a, b = A((s * 0.75, 6.6, 0.75)), A((s * 2.75, 10.1, 1.15))
            d = unit(b - a)
            u = unit(A((d[1], -d[0], 0)))
            g = limb("wood2", [a, lerp(a, b, 0.5), b], [0.15, 0.13, 0.08], n=6, box=1.0)
            for q, w in ((0.92, 0.95), (0.42, 1.25)):
                y = lerp(a, b, q)
                g = g + limb("wood", [y - u * w, y + u * w], 0.07, n=5, box=0.4)
            hi_, lo_ = lerp(a, b, 0.90), lerp(a, b, 0.44)
            L = float(np.linalg.norm(hi_ - lo_))
            g = g + plate("sail", [(-1.05, 0.05), (-0.62, 0.42), (-0.30, 0.12), (0.12, 0.55), (0.55, 0.10), (1.12, 0.22), (0.86, L), (-0.86, L)], lo_ + A((0, 0, -0.1)), u, d, 0.03, 0.02, bend=8, box=0.8)
            m.add("Body", g, gear=True)
    with at_rank(m, S):  # (the wheel, as large as the ship was: it steers the flood)
        c = A((0, 5.35, 1.75))
        g = ring("wood", c, 2.55, 0.20, n=18, axis=(0, 0, 1), box=0.9) + ring("trim", c, 2.18, 0.07, n=18, axis=(0, 0, 1), box=0.2) + lathe("trim", [(-0.2, 0.42), (0.2, 0.42)], n=10, R=rotm("x", -90), at=c, box=0.6)
        for i in range(8):
            a = 45 * i + 22.5
            d = A((sn(a), cs(a), 0))
            g = g + limb("wood", [c + d * 0.3, c + d * 2.5], 0.11, n=5, box=0.6) + limb("wood2", [c + d * 2.6, c + d * 3.05, c + d * 3.45], [0.10, 0.17, 0.10], n=6, box=0.6)
        m.add("Body", g, gear=True)
        for s in (1, -1):
            m.add("Body", X.lantern(A((s * 1.15, 7.35, -1.05)), 1.35), gear=True)


@grows("tb_coral")
def _(m):  # met at E, D, C and B
    F = m.F
    s_ = A(F["sh"])
    with at_rank(m, D):  # (a conch on each shoulder)
        P = [s_ + A(p) for p in ((-0.10, 0.05, 0.02), (0.30, 0.42, 0.02), (0.78, 0.86, 0.05), (1.28, 1.42, 0.10))]
        g = horn("shellw", P, 0.46, 0.03, n=8, rings=0.18, mid=2, box=0.9) + ring("coral", P[0] + A((0.05, 0.04, 0)), 0.42, 0.09, n=9, axis=(0.4, 0.5, 0), box=0.1)
        for i in range(4):
            q = lerp(P[0], P[3], 0.12 + 0.2 * i)
            g = g + spike("coral", q + A((0, 0.1, 0)), q + A((-0.10, 0.62 - 0.10 * i, -0.05)), 0.11, n=4, box=0.2)
        m.pair("Arm", g, gear=True)
    with at_rank(m, C):  # (the reef grows up through her crown)
        c, r, J = hr_(m)

        def branch(p, d, L, w, k):
            e = p + unit(d) * L
            g = limb("coral", [p, lerp(p, e, 0.5) + A((0.04, 0, 0)), e], [w, w * 0.8, w * 0.6], n=5, box=0.6)
            if k == 0:
                return g + blob("pearl", e, w * 1.3, seg=(3, 6), box=0)
            for t in (-32, 26):
                a = math.radians(t)
                g = g + branch(e, A((d[0] * math.cos(a) - d[1] * math.sin(a), d[0] * math.sin(a) + d[1] * math.cos(a), d[2] + 0.12)), L * 0.72, w * 0.72, k - 1)
            return g

        m.add(J, both(branch(c + A((0.22, 0.30, 0.05)), A((0.62, 1.0, 0.10)), 0.85, 0.12, 2)), gear=True)
    with at_rank(m, B):  # (an urchin's spines, the length of a man, behind the fan)
        o = A((0, 5.15, 0.80))
        g = G()
        for i in range(15):
            a = -105 + 15 * i
            d = unit(A((sn(a), cs(a), 0.16)))
            g = g + spike("fin" if i % 2 else "cloth2", o + d * 1.2, o + d * (4.7 if i % 2 else 3.9), 0.13, n=4, box=0.6) + (blob("pearl", o + d * 3.45, 0.17, seg=(3, 6), box=0) if i % 2 == 0 else G())
        m.add("Torso", g, gear=True)
        g = limb("pearl", [(0, -2.4, 0), (0, 2.2, 0)], 0.075, n=6, box=0.6)
        for x in (-0.42, 0, 0.42):
            g = g + horn("coral", [(x * 0.4, 2.0, 0), (x, 2.45, 0), (x * 1.05, 3.35 + (0.4 if x == 0 else 0), 0)], 0.13, 0.02, n=5, mid=1, box=0.4)
        m.add("ForeR", g.turn(euler(x=-10, z=-4)).move(A(F["hand"]) + A((0.12, -0.35, -0.35))), gear=True)


@grows("tb_thornmaze")
def _(m):  # met at E, D, C and B
    with at_rank(m, D):  # (brambles that have grown round it)
        for c, R_, ax in (((0, 5.05, 0.05), 2.05, (0.28, 1, 0.10)), ((0, 3.55, 0.0), 1.95, (-0.22, 1, -0.16))):
            c, ax = A(c), unit(A(ax))
            u = unit(np.cross(ax, A((0, 0, 1))))
            v = np.cross(ax, u)
            g = ring("bark", c, R_, 0.12, n=14, axis=ax, m=4, box=0.5)
            for i in range(12):
                a = 30 * i
                d = u * sn(a) + v * cs(a)
                g = g + spike("thorn", c + d * R_, c + d * (R_ + (0.62 if i % 2 else 0.42)) + A((0, 0.18, 0)), 0.11, n=4, box=0.15)
            m.add("Torso", g, gear=True)
    with at_rank(m, C):  # (and a fork of thorn in place of each hand)
        w = A(m.F["wr"])
        g = blob("bark", w + A((0, -0.15, -0.05)), (0.36, 0.34, 0.36), seg=(4, 7), jag=0.1, box=0.6)
        for x, L in ((-0.34, 2.0), (0.04, 2.5), (0.42, 2.0)):
            b = w + A((x * 0.5, -0.30, -0.12))
            g = g + horn("thorn", [b, b + A((x * 0.9, -0.38 * L, -0.30 * L)), b + A((x * 1.1, -0.52 * L, -0.80 * L)), b + A((x * 0.9, -0.42 * L, -1.15 * L))], 0.17, 0.02, n=5, mid=1, box=0.5)
        m.pair("Fore", g, gear=True)
    with at_rank(m, B):  # (the gate of the maze itself, over its head)
        P = [A((-0.75, 2.4, 0.85)), A((-2.1, 2.45, 1.30))] + [A((sn(a) * 3.15, 4.9 + cs(a) * 4.35, 1.45)) for a in (-105, -75, -45, -15, 15, 45, 75, 105)] + [A((2.1, 2.45, 1.30)), A((0.75, 2.4, 0.85))]
        g = limb("bark", P, [0.20, 0.30, 0.30, 0.27, 0.24, 0.21, 0.21, 0.24, 0.27, 0.30, 0.30, 0.20], n=6, sq=0, box=1.0)
        for i in range(17):
            a = -104 + 13 * i
            p = A((sn(a) * 3.15, 4.9 + cs(a) * 4.35, 1.40))
            d = A((sn(a), cs(a), -0.25))
            if i % 4 == 2:
                g = g + rose("rosec", p + d * 0.30, 0.52, A((sn(a) * 0.3, cs(a) * 0.3, -1)))
            else:
                g = g + tuft("leaf" if i % 2 else "leaf2", p, d + A((0.35 * (-1) ** i, 0, 0)), 0.95, 0.62, 0.1, thick=0.3)
        m.add("Torso", g, gear=True)


@grows("tb_colosseum")
def _(m):  # met at C, B, A and S
    F = m.F
    with at_rank(m, B):  # (the spears the ring sent him, kept)
        o = A((0, 3.55, 1.05))
        for a in (-52, -27, 0, 27, 52):
            d = unit(A((sn(a), cs(a), 0.10)))
            e = o + d * (4.6 - 0.3 * abs(a) / 52)
            m.add("Chest", limb("wood", [o - d * 0.5, e], 0.07, n=5, box=0.8) + gem("steel", e + d * 0.32, 0.17, 0.85, 0.08, n=4, R=rotm("z", -a), box=0.6), gear=True)
    with at_rank(m, A_):  # (a gladiator's comb, and iron on the other shoulder as well)
        c, r, J = hr_(m)
        for i in range(7):
            u = i / 6
            a = -42 + 150 * u
            p = c + A((0, cs(a) * r * 0.95, sn(a) * r * 1.0 + 0.05))
            m.add(J, tuft("cloth", p, A((0, cs(a) + 0.25, sn(a) + 0.35)), 1.55 - 0.7 * abs(u - 0.4), 0.52, 0.05, thick=0.35, up=(1, 0, 0)), gear=True)
        s_ = A(F["sh"]) * A((-1, 1, 1))
        for q in range(2):
            k_ = 0.98 - 0.18 * q
            c = s_ + A((-0.10 - 0.12 * q, 0.28 - 0.36 * q, 0))
            m.add("ArmL", blob("metal", c, (0.84 * k_, 0.46 * k_, 0.90 * k_), seg=(4, 9), k=2.5, flat=-0.25, R=euler(z=24 + 8 * q), box=0.7 - 0.3 * q), gear=True)
        for i in range(2):
            b = s_ + A((-0.10 - 0.36 * i, 0.66 - 0.18 * i, 0))
            m.add("ArmL", horn("horn", [b, b + A((-0.22, 0.45, 0)), b + A((-0.30 - 0.2 * i, 1.05 - 0.15 * i, -0.12))], 0.17, n=5, mid=1), gear=True)
    with at_rank(m, S):  # (crowned by the crowd: the sun behind him, a lion's skin round his neck)
        disc(m, "trim", 2.45, 0.95, 1.75, 14, 1.7, 0.16)
        neckruff(m, ("leaf", "hair"), 10, 1.9, 0.95, back=1.3, r=1.35, lean=0.95, a0=48)

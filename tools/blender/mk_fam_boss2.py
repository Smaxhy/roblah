"""the bosses of the Gates, by place (tb_*), second half"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_kin2 import cog  # noqa: F401
from mk_fam_kin3 import paper  # noqa: F401
from mk_fam_golems import on


def armj(m):
    return "Fore" if "ForeR" in m.joints else "Arm"


def book(s="cloth2", pg="paper", k=1.0, open_=70):
    g = G()
    for q in (1, -1):
        h = block(s, (q * 0.32, 0, 0), (0.62, 0.86, 0.07), 0.01, box=0.5) + block(pg, (q * 0.30, 0, -0.08), (0.54, 0.76, 0.12), 0.01, box=0) + join([block("dark", (q * 0.30, 0.22 - 0.13 * i, -0.145), (0.40 - 0.08 * (i % 2), 0.03, 0.01), 0, box=0) for i in range(4)])
        g = g + h.turn(rotm("y", q * (90 - open_)))
    return g.scale(k)


def shed(m, joint, *slots):
    """what is painted in these colours, off this joint"""
    out = []
    for j, g, *rest in m.pieces:
        if j == joint and any(x in slots for x in g.s):
            idx = [i for i, x in enumerate(g.s) if x not in slots]
            n = G([g.v[v] for i in idx for v in g.f[i]], [], [], [])
            at = 0
            for i in idx:
                n.f.append(list(range(at, at + len(g.f[i]))))
                at += len(g.f[i])
            n.s, n.t = [g.s[i] for i in idx], [g.t[i] for i in idx]
            n.boxes = [b for b in g.boxes if b[3] not in slots]
            g = n
        out.append((j, g, *rest))
    m.pieces = out


def rose(slot, c, r, d=(0, 0, -1), core="flame"):
    g = G()
    R = basis(unit(A(d)))
    for q, (n, rr, up) in enumerate(((6, 1.0, 0.25), (5, 0.72, 0.6), (3, 0.42, 1.0))):
        for i in range(n):
            a = 360 / n * i + 25 * q
            v = R @ A((sn(a), up, cs(a)))
            g = g + tuft(slot, A(c) + R @ A((0, 0.06 * q * r, 0)), v, r * rr, r * 0.62 * (rr + 0.25), 0.05, up=R @ UP, thick=0.25, tone=1.0 + 0.08 * q)
    return g


@design("tb_ice")
def _(k):
    m = body(k, ice=(130, 206, 255), rune=(232, 246, 255), glow=(150, 236, 255), fur=(226, 236, 248), bone=(236, 240, 246))
    drop(m)
    m.solid.discard("ice")
    # an icefall over the shoulders, a frozen beard to the belt, a club that is one icicle
    c, r, J = hr_(m)
    for i in range(11):
        u = -1 + 0.2 * i
        L = 2.7 - 1.5 * abs(u)
        p = c + A((u * 0.72 * r, -0.50 * r + 0.15 * u * u * r, -0.80 * r + 0.45 * u * u * r))
        m.add(J, spike("ice" if i % 2 else "rune", p, p + A((u * 0.25, -L * r, -0.10)), 0.17 * r, n=5, box=0.25), gear=True)
    crown_(m, "ice", None, 9, 1.35, 0.55, style="ice", w=0.24, lean=0.4)
    shoulders(m, cluster("ice", 6, 2.1, 0.5, (0.55, 1, 0.15), "rune"))
    g = limb("rune", [(0, -0.9, 0), (0, 0.6, 0), (0, 2.1, 0), (0, 3.7, 0)], [0.17, 0.30, 0.62, 0.05], n=6, mid=0, box=1.2)
    for i in range(7):
        a = 51 * i
        g = g + gem("ice", (sn(a) * 0.5, 1.1 + 0.22 * i, cs(a) * 0.5), 0.26, 0.95, n=5, R=euler(z=-sn(a) * 65, x=cs(a) * 65), box=0.15)
    hold(m, g, 38)
    for u in (0.9, 0.62, 0.34):
        for s in (1, -1):
            m.add(trunk(m), crystals("ice", W.rear(m, u, s * 0.4, -0.05), (s * 0.35, 0.6, 1), 3, 1.3, 0.3, 0.5, int(u * 10) + s, tip="rune", k=5), gear=True, until=2)
    rage(m, "glow", back="crystal", L=2.5, n=9, w=0.5)
    shoulders(m, cluster("glow", 4, 2.6, 0.45, (0.8, 1, 0)), phase=2)
    return m


@design("tb_jungle")
def _(k):
    m = body(k, spot=(72, 44, 32), f1=(38, 150, 110), f2=(226, 76, 60), f3=(250, 200, 80), trim=(240, 196, 84), jade=(90, 220, 160), glow=(255, 226, 110), leaf=(80, 150, 70))
    P = skin(m, "Body", 16, lambda p, d: 0.5 + abs(d[0]) * 0.4 + d[1] * 0.3, 4, 0.42, gear=False)
    for i, (p, d) in enumerate(P):  # (rosettes)
        R = basis(d)
        for q in range(4):
            a = 90 * q + 30 * i
            v = R @ A((sn(a), 0, cs(a)))
            m.add("Body", limb("spot", [p + v * 0.13 + d * 0.015, p + R @ A((sn(a + 45), 0, cs(a + 45))) * 0.15 + d * 0.02], 0.05, n=4, sq=0, box=0), gear=True)
    c, r, J = hr_(m)
    n = 13
    for i in range(n):  # a fan of feathers a man could lie on
        a = -84 + 168 * i / (n - 1)
        L = (2.9 - 0.9 * abs(sn(a))) * r
        s = ("f1", "f2", "f3")[i % 3]
        b = c + A((sn(a) * 0.65 * r, (0.35 + 0.45 * cs(a)) * r, 0.25 * r))
        d = A((sn(a), cs(a), 0.28))
        m.add(J, limb(s, [b, b + d * L * 0.5, b + d * L], [(0.10 * r, 0.05), (0.26 * r, 0.05), (0.07 * r, 0.03)], n=4, sq=0, mid=1, ref=unit(np.cross(d, A((0, 0, 1)))), box=0.35) + blob("jade", b + d * L * 0.86, (0.13 * r, 0.13 * r, 0.06), seg=(3, 6), box=0), gear=True)
    onhead(m, band("trim", (0, 0.42, 0.05), 0.98, 1.0, 0.26, 0.06, n=10, sq=0.1, box=0.3) + gem("jade", (0, 0.50, -1.02), 0.34, 0.5, 0.16, n=6, box=0.1))
    n0 = A(m.joints["Head"]["at"])
    lo, hi = box(m, "Body")
    for i in range(9):
        a = -100 + 25 * i
        p = A((0, (n0[1] + hi[1]) / 2 - 0.25, lo[2] + 0.22)) + A((sn(a) * (hi[0] - lo[0]) * 0.52, -cs(a) * (hi[1] - lo[1]) * 0.42, 0))
        m.add("Body", plate("trim" if i % 2 else "jade", [(-0.18, 0.1), (0.18, 0.1), (0.13, -0.42), (0, -0.55), (-0.13, -0.42)], p, (cs(a), sn(a), 0), (-sn(a) * 0.6, cs(a) * 0.6, 0.7), 0.05, 0.03, box=0.1), gear=True)
    for i in range(8):  # (the cape: rows of leaves down its back)
        for q in (1, -1):
            p = A((q * 0.32, hi[1] - 0.02, lo[2] + 0.5 + (hi[2] - lo[2] - 0.7) * i / 7))
            m.add("Body", tuft(("f1", "f3", "leaf", "f2")[i % 4], p, (q * 0.9, -0.25, 0.65), 0.95, 0.42, 0.35, thick=0.12), gear=True)
    erupt(m, "Body", ("f2", "f3"), 12, 1.5, 0.34, "tuft", UPW, 7, apart=0.3)
    rage(m, "glow", back=None)
    for i, (p, d) in enumerate(P[:9]):
        m.add("Body", blob("glow", p + d * 0.02, 0.10, seg=(3, 6), box=0), phase=2, gear=True)
    return m


@design("tb_lair")
def _(k):
    m = body(k, cloth=(110, 26, 40), cloth2=(66, 20, 34), trim=(255, 184, 92), horn=(60, 44, 50), glow=(255, 214, 110), scale=(168, 48, 52))
    drop(m)
    horns(m, [(0.55, 0.6, 0.1), (1.05, 1.15, 0.45), (1.25, 1.9, 1.05), (1.05, 2.7, 1.25), (0.6, 3.3, 0.9)], 0.30, rings=6)
    horns(m, [(0.85, 0.15, 0.2), (1.45, 0.25, 0.65), (1.85, 0.85, 0.95)], 0.18, rings=3)
    W.cape(m, "cloth", None, 1.3, 0.55, "flame")
    # a collar of flame-shaped leaves round the head, tall behind
    F = m.F
    for i in range(9):
        a = 180 + (-100 + 25 * i)
        b = W.ribs_at(m, 0.98)[0] + A((sn(a) * F["tw"] * 0.48, 0.02, -cs(a) * F["td"] * 0.55))
        m.add(trunk(m), tuft("cloth2" if i % 2 else "cloth", b, (sn(a) * 0.55, 1, -cs(a) * 0.5), 1.25 + 0.5 * abs(cs(a)), 0.62, -0.1, up=(sn(a), 0, -cs(a)), thick=0.14), gear=True)
    g = limb("horn", [(0, -1.9, 0), (0, 0.6, 0), (0, 2.2, 0)], [0.07, 0.10, 0.12], n=6)
    for i in range(5):
        a = 72 * i
        g = g + horn("trim", [(sn(a) * 0.10, 2.0, cs(a) * 0.10), (sn(a) * 0.55, 2.35, cs(a) * 0.55), (sn(a) * 0.50, 3.0, cs(a) * 0.50), (sn(a) * 0.12, 3.35, cs(a) * 0.12)], 0.10, 0.02, n=5, mid=1, box=0.15)
    g = g + X.fire((0, 2.35, 0), 1.35, 0.42, 4)
    hold(m, g, 10)
    q = A(m.F["hand"]) * A((-1, 1, 1))
    m.add(armj(m) + "L", X.fire(q + A((0, 0.1, -0.25)), 1.0, 0.38, 4), gear=True)
    for i, (p, d) in enumerate(skin(m, trunk(m), 6, FRONT, 5, 0.35)):
        m.add(trunk(m), tuft("scale", p, d + A((0, 0.6, 0)), 0.4, 0.36, 0, thick=0.4), gear=True)
    rage(m, "flame", back="fire", L=2.0, n=8, w=0.42)
    wings_(m, [("flame" if i % 2 else "flame2", (cs(a), sn(a), 0.35), L, 0.34, (0.03 * i, -0.1 * i, 0.03 * i)) for i, (a, L) in enumerate(((70, 3.0), (50, 3.7), (28, 3.4), (6, 2.8), (-16, 2.0)))], phase=2)
    return m


@design("tb_lavatube")
def _(k):
    m = body(k, basalt=(62, 52, 54), basalt2=(94, 76, 72), lava=(255, 112, 36), glow=(255, 214, 110), bone=(236, 214, 180))
    m.glow |= {"lava"}
    c, r, J = hr_(m)
    # half golem, half wyrm: a long skull, jaws that burn, a tail that drags its own river
    s = lambda v: c + A(v) * r  # noqa: E731
    bare(m, J)
    m.add(J, hull("basalt", [s((x * q, y, z)) for q in (1, -1) for x, y, z in ((0.95, 0.75, 0.6), (1.0, -0.1, 0.5), (0.75, 0.55, -1.1), (0.72, -0.15, -1.2), (0.42, 0.25, -2.7), (0.38, -0.18, -2.75), (0.5, 0.95, -0.2))], box=1.5))
    for q in (1, -1):
        m.add(J, horn("basalt2", [s((q * 0.6, 0.75, 0.3)), s((q * 1.1, 1.35, 0.9)), s((q * 1.05, 1.6, 1.9))], 0.32 * r, 0.03, n=6, mid=1, rings=2, box=0.5) + teeth("bone", [s((q * 0.40, -0.12, -2.65)), s((q * 0.70, -0.10, -1.1))], (0, -1, 0), 0.42 * r, 0.10 * r, 6) + limb("lava", [s((q * 0.75, 0.42, -0.9)), s((q * 0.62, 0.42, -1.6)), s((q * 0.42, 0.22, -2.4))], [0.10 * r, 0.07 * r, 0.03 * r], n=4, sq=0, box=0) + eye(s((q * 0.74, 0.50, -1.05)), 0.40 * r, 0.24 * r, 20, d=(q * 0.6, 0.1, -1), socket=None, side=q))
        m.add(J, limb("glow", [s((q * 0.22, 0.32, -2.55)), s((q * 0.22, 0.45, -2.72))], 0.08 * r, n=5, box=0))
    j = s((0, -0.35, 0.1))
    m.joint("Jaw", J, j)
    m.add("Jaw", hull("basalt", [s((x * q, y, z)) for q in (1, -1) for x, y, z in ((0.75, -0.35, 0.3), (0.62, -0.75, 0.2), (0.55, -0.40, -2.0), (0.28, -0.42, -2.5), (0.30, -0.78, -1.9))], box=0.9) + limb("lava", [s((0, -0.36, 0.2)), s((0, -0.36, -1.9))], [(0.42 * r, 0.05 * r), (0.22 * r, 0.05 * r)], n=4, box=0))
    for q in (1, -1):
        m.add("Jaw", teeth("bone", [s((q * 0.30, -0.40, -2.4)), s((q * 0.55, -0.36, -0.9))], (0, 1, 0), 0.36 * r, 0.09 * r, 5))
    t = trunk(m)
    lo, hi = box(m, t)
    p0 = A((0, lo[1] + 0.35, hi[2] - 0.15))
    m.joint("Tail", t, p0)
    P = [p0, p0 + A((0.1, -0.35, 1.2)), p0 + A((-0.15, -0.75, 2.4))]
    m.add("Tail", limb("basalt", P[:2], [0.62, 0.50], n=7, sq=0.1) + join([gem("lava", lerp(P[0], P[1], u) + A((0, 0.5, 0)), 0.26, 0.9, n=5, box=0.2) for u in (0.25, 0.75)]))
    m.joint("Tail2", "Tail", P[1])
    m.add("Tail2", limb("basalt", [P[1], P[2], P[2] + A((0.1, -0.1, 1.4))], [0.50, 0.36, 0.05], n=7, mid=1) + join([gem("lava", lerp(P[1], P[2], u) + A((0, 0.42, 0)), 0.22, 0.75, n=5, box=0.2) for u in (0.2, 0.8)]))
    for i in range(5):
        u = i / 4
        p = A((0, hi[1] - 0.15 - (hi[1] - lo[1]) * 0.6 * u, hi[2] - 0.1))
        m.add(t, gem("basalt2" if i % 2 else "lava", p + A((0, 0.35, 0.45)), 0.38, 1.7 - 0.2 * i, n=5, low=0.35, R=euler(x=48), box=0.4), gear=True)
    grow(m, "Head", 1.15)
    rage(m, "lava", back="fire", L=2.2, n=8, w=0.5, eyes_=False)
    m.add("Jaw", X.fire(s((0, -0.4, -1.8)), 1.8, 0.5, 4, lean=(0, 0, -1.2)), phase=2, gear=True)
    return m


@design("tb_library")
def _(k):
    m = body(k, paper=(244, 228, 192), ash=(86, 78, 80), trim=(226, 150, 74), glow=(255, 170, 80), cloth=(66, 52, 54), cloth2=(44, 36, 42), ember=(255, 130, 50))
    m.glow |= {"ember"}
    drop(m)
    # a shelf for a back, books for a mantle, a quill the length of a spear
    for i in range(4):
        w = 2.3 - 0.12 * i
        y = -0.95 + 0.72 * i
        g = block("cloth2", (0, y, 0.42), (w, 0.10, 0.62), 0.01, box=0.5)
        for q in range(9):
            h_ = 0.42 + 0.14 * ((q * 7 + i * 3) % 3) / 2
            g = g + block(("cloth", "trim", "ash", "paper", "cloth")[(q * 3 + i) % 5], (-w / 2 + 0.16 + q * (w - 0.3) / 8, y + 0.05 + h_ / 2, 0.42), (0.19, h_, 0.44), 0.01, R=rotm("z", 8 * ((q + i) % 3 - 1)), box=0.08)
        back(m, g, 0.62, 0.0, until=2 if i == 3 else 0)
    back(m, block("cloth2", (-1.12, 0.1, 0.42), (0.10, 3.0, 0.62), 0.01) + block("cloth2", (1.12, 0.1, 0.42), (0.10, 3.0, 0.62), 0.01), 0.62, 0.0)
    back(m, X.fire((-0.6, 1.0, 0.45), 2.0, 0.5, 4) + X.fire((0.6, 0.9, 0.45), 2.4, 0.55, 4), 0.62, 0.0, phase=2)
    specs(m, "trim", None)
    g = limb("paper", [(0, -1.7, 0), (0.02, 0.4, 0), (0, 2.6, 0.2)], [0.03, 0.05, 0.03], n=5)
    for i in range(9):
        for s in (1, -1):
            y = 0.35 + 0.26 * i
            g = g + tuft("paper" if i < 7 else "ember", (0, y, 0.02 * i), (s * 1.0, 0.9, 0.1), 0.72 - 0.045 * i, 0.24, 0.1, up=(0, 0, -1), thick=0.1)
    hold(m, g + spike("dark", (0, -1.65, 0), (0, -2.15, 0), 0.06, n=4, box=0.1), 12)

    def page(p, i, a):
        R = euler(y=-a + 20 * i, z=15 * (i % 3 - 1), x=-10)
        return (block("paper", (0, 0, 0), (0.75, 1.0, 0.04), 0.0, box=0.6) + join([block("dark", (0, 0.32 - 0.16 * q, -0.03), (0.5 - 0.12 * (q % 2), 0.04, 0.02), 0, box=0) for q in range(5)]) + tuft("ember", (0.25, -0.42, 0), (0.6, -0.5, 0), 0.32, 0.22, 0, thick=0.2)).turn(R).move(p)

    orbit(m, 6, 2.4, page, tilt=0.3)
    q = A(m.F["hand"]) * A((-1, 1, 1))
    m.add(armj(m) + "L", book("cloth", "paper", 1.15).turn(euler(x=-50)).move(q + A((0, 0.25, -0.45))), gear=True)
    rage(m, "ember", back=None)
    return m


@design("tb_lichtower")
def _(k):
    m = body(k, cloth=(66, 44, 116), cloth2=(44, 30, 84), trim=(255, 206, 100), glow=(150, 226, 255), paper=(240, 230, 206), star=(255, 226, 130), red=(150, 50, 60), grn=(50, 110, 90))
    m.glow |= {"star"}
    drop(m)
    bare(m, "Head")
    # a hat with a brim like a table and a point that falls over twice, stars all up it
    g = lathe("cloth", [(0.40, 2.25), (0.50, 2.15), (0.62, 1.12)], n=14) + band("trim", (0, 0.78, 0), 1.10, 1.10, 0.26, 0.05, n=12, sq=0, box=0)
    P = [(0, 0.55, 0), (0.05, 1.7, 0.1), (0.45, 2.7, 0.35), (1.25, 3.1, 0.6), (1.75, 2.55, 0.8)]
    g = g + limb("cloth", P, [1.08, 0.78, 0.50, 0.26, 0.04], n=9, sq=0, mid=1, box=1.2) + blob("star", P[-1], 0.20, seg=(4, 6), box=0.1)
    for i, (x, y, z) in enumerate(((0.45, 1.2, -0.85), (-0.4, 1.75, -0.62), (0.35, 2.25, -0.42), (-0.75, 1.15, -0.62))):
        for e in range(5):
            g = g + tuft("star", (x, y, z), (sn(72 * e), cs(72 * e), -0.2), 0.24, 0.13, 0, up=(0, 0, -1), thick=0.2)
    onhead(m, g)
    beard(m, "bone2" if "bone2" in m.slots else "bone", 2.0, 7, 0.26, lean=-0.05)
    neckruff(m, ("cloth2", "cloth"), 11, 0.9, 0.55, back=1.6)
    hold(m, limb("wood" if "wood" in m.slots else "cloth2", [(0, -2.0, 0), (0.06, 0.2, 0), (0, 2.2, 0)], 0.07, n=6) + ring("trim", (0, 2.75, 0), 0.52, 0.07, n=14, axis=(0, 0, 1), box=0.3, arc=(30, 330)) + blob("glow", (0, 2.75, 0), 0.32, seg=(5, 8), box=0.4), 8)
    q = A(m.F["hand"]) * A((-1, 1, 1))
    m.add(armj(m) + "L", blob("glow", q + A((0, 0.55, -0.2)), 0.42, seg=(6, 9), box=0.4) + ring("trim", q + A((0, 0.55, -0.2)), 0.55, 0.035, n=14, axis=(0.3, 1, 0.2), box=0), gear=True)
    S = ("red", "grn", "cloth2", "red", "trim", "grn")
    orbit(m, 6, 2.6, lambda p, i, a: book(S[i], "paper", 0.95, 60 + 20 * (i % 2)).turn(euler(y=-a, x=-20)).move(p), tilt=0.35)
    back(m, join([block(S[i], (0.05 * (i % 2), -0.7 + 0.27 * i, 0.30), (1.0 - 0.05 * i, 0.25, 0.75), 0.02, R=rotm("y", 9 * (i % 3 - 1)), box=0.4) + block("paper", (0.05 * (i % 2), -0.7 + 0.27 * i, 0.33), (0.94 - 0.05 * i, 0.17, 0.75), 0.0, R=rotm("y", 9 * (i % 3 - 1)), box=0) for i in range(6)]), 0.55, 0.0)
    rage(m, "glow", back=None)
    disc(m, "glow", 2.6, 0.2, 0.9, 6, 0.9, 0.06, style="shard", spin=True, phase=2)
    m.add("Whirl1", ring("star", m.joints["Whirl1"]["at"], 2.1 * hr_(m)[1], 0.05, n=6, axis=(0, 0, 1), box=0), phase=2, gear=True)
    return m


@design("tb_manor")
def _(k):
    m = body(k, cloth=(96, 62, 98), cloth2=(64, 42, 72), lace=(244, 236, 246), trim=(230, 206, 150), glow=(255, 226, 170), candle=(250, 242, 220), hair=(230, 222, 236), glass_=(214, 206, 230))
    drop(m)
    bare(m, "Head")
    c, r, J = hr_(m)
    t = trunk(m)
    # a ball gown wider than a doorway, a ruff like a plate, hair built up like a cake
    F = m.F
    lo, hi = box(m, t)
    y1 = lo[1] + (hi[1] - lo[1]) * 0.52
    n = 14
    for q, (ya, yb, ra, rb, s) in enumerate(((y1, y1 - 0.95, 0.62, 1.55, "cloth"), (y1 - 0.75, y1 - 1.95, 1.30, 2.05, "cloth2"), (y1 - 1.65, 0.22, 1.80, 2.35, "cloth"))):
        T = [A((sn(360 / n * i) * ra, ya, -cs(360 / n * i) * ra)) for i in range(n + 1)]
        m.add(t, lathe(s, [(yb, rb), ((ya + yb) / 2, (ra + rb) / 2 * 1.06), (ya, ra)], n=n, sq=0.0, box=1.0) + ring("lace", (0, yb + 0.03, 0), rb * 0.99, 0.11, n=n, box=0), gear=True)
        for i in range(n):
            a = 360 / n * (i + 0.5)
            m.add(t, tuft("lace", (sn(a) * rb, yb + 0.05, -cs(a) * rb), (sn(a) * 0.3, -1, -cs(a) * 0.3), 0.36, 0.52, 0, up=(sn(a), 0, -cs(a)), thick=0.1), gear=True)
    nk = c - A((0, 1.05 * r, 0))
    m.add(J, lathe("lace", [(-0.05, 1.5 * r), (0.10, 1.62 * r), (0.12, 0.6 * r)], n=18, at=nk, R=euler(x=12), box=0.5) + join([tuft("lace", nk + A((sn(20 * i) * 1.5 * r, 0.05, -cs(20 * i) * 1.5 * r)), (sn(20 * i), 0.25, -cs(20 * i)), 0.42 * r, 0.44 * r, 0, thick=0.3) for i in range(18)]), gear=True)
    g = G()
    for q, (y, rr) in enumerate(((0.55, 1.05), (1.15, 0.92), (1.75, 0.74), (2.3, 0.50))):
        g = g + blob("hair", (0, y, 0.12), (rr, 0.42, rr), seg=(4, 10), k=2.2, jag=0.08, seed=q, box=0.6)
    for s in (1, -1):
        for q in range(3):
            g = g + limb("hair", [(s * 0.95, 0.4 - 0.55 * q, 0.1), (s * 1.12, 0.12 - 0.55 * q, 0.05), (s * 0.98, -0.12 - 0.55 * q, 0.1)], [0.16, 0.22, 0.14], n=6, box=0.1)
    onhead(m, g + band("trim", (0, 0.86, 0.12), 1.0, 1.0, 0.10, 0.03, n=12, sq=0, box=0) + gem("glow", (0, 1.0, -0.95), 0.2, 0.36, n=6, box=0) + join([lathe("candle", [(0, 0.10), (0.42, 0.08)], n=6, at=(x, 1.5 + 0.35 * (x == 0), -0.55), box=0) + tuft("glow", (x, 1.95 + 0.35 * (x == 0), -0.55), (0, 1, 0), 0.40, 0.16, 0, thick=1) for x in (-0.55, 0, 0.55)]))
    m.clear["veil"] = 0.45
    m.slots["veil"] = (236, 228, 246)
    onhead(m, cloth("veil", [A((x, 0.55, -1.12 + 0.3 * x * x)) for x in (-0.95, -0.5, 0, 0.5, 0.95)], 1.7, 0.12, 0.1, out=(0, 0, -1), rows=2, box=0), until=2)
    onhead(m, limb("dark", [(-0.55, -0.35, -1.0), (0, -0.75, -1.05), (0.55, -0.35, -1.0)], [(0.05, 0.05), (0.30, 0.10), (0.05, 0.05)], n=6, box=0) + teeth("lace", [(-0.42, -0.42, -1.08), (0, -0.52, -1.14), (0.42, -0.42, -1.08)], (0, -1, 0), 0.32, 0.08, 6), phase=2)

    def candle_(p, i, a):
        return lathe("trim", [(-0.55, 0.30), (-0.45, 0.10), (-0.05, 0.09), (0, 0.24)], n=8, at=p, box=0.3) + lathe("candle", [(0, 0.15), (0.65, 0.13)], n=7, at=p, box=0.4) + tuft("glow", p + A((0, 0.68, 0)), (0, 1, 0), 0.62, 0.26, 0, thick=1)

    orbit(m, 5, 2.9, candle_, tilt=0.12)
    erupt(m, t, "glow", 9, 1.6, 0.4, "fire", lambda p, d: 1.2 - abs(p[1] - y1 + 1.4) * 0.6 + abs(d[0]) * 0.3, 3)
    rage(m, "glow", back=None, arms=False)
    return m


@design("tb_market")
def _(k):
    m = body(k, cloth=(190, 96, 50), cloth2=(120, 58, 70), rug1=(170, 52, 58), rug2=(48, 96, 130), rug3=(222, 176, 92), wood=(140, 100, 64), trim=(240, 192, 90), lampp=(255, 214, 130), lampr=(255, 130, 100), pot=(196, 116, 76), straw=(222, 192, 124), glow=(255, 226, 120), metal=(150, 146, 150))
    m.glow |= {"lampp", "lampr"}
    drop(m)
    bare(m, "Head", "ArmR", "ArmL")
    # the shop walks with him: a pole of rolled rugs, pots, a birdcage, a striped awning over it all
    g = G()
    for i, s in enumerate(("rug1", "rug2", "rug3", "rug1", "rug2")):
        y = -0.7 + 0.42 * i
        g = g + limb(s, [(-1.25 + 0.1 * i, y, 0.45), (1.25 - 0.1 * i, y + 0.05, 0.45)], 0.24, n=7, sq=0, box=0.6) + both(blob("trim", (1.26 - 0.1 * i, y + 0.02, 0.45), (0.05, 0.13, 0.13), seg=(3, 5), box=0))
    for s in (1, -1):
        g = g + limb("wood", [(s * 0.95, -1.0, 0.45), (s * 1.05, 3.3, 0.35)], 0.07, n=5, box=0.2)
    back(m, g, 0.6, 0.0)
    a_ = G()
    for i in range(8):
        a_ = a_ + plate("rug1" if i % 2 else "straw", [(-0.22, 0), (0.22, 0), (0.22, 2.0), (-0.22, 2.0)], (-1.54 + 0.44 * i, 3.1, 0.95), (1, 0, 0), (0, 0.32, -1), 0.04, 0.02, box=0.4) + tuft("rug1" if i % 2 else "straw", (-1.54 + 0.44 * i, 3.72, -0.95), (0, -1, -0.1), 0.42, 0.44, 0, up=(0, 0, -1), thick=0.1)
    back(m, a_, 0.6, 0.0, until=2)
    back(m, X.fire((-0.7, 3.0, 0.3), 1.8, 0.45, 4) + X.fire((0.6, 3.0, 0.3), 2.2, 0.5, 4), 0.6, 0.0, phase=2)
    t = trunk(m)
    b0 = W.rear(m, 0.6, 0, 0.0)
    for i, (x, y, z, s) in enumerate(((-1.45, 2.3, -0.4, "lampp"), (1.45, 2.4, -0.4, "lampr"), (-1.5, 1.2, 0.3, "lampr"), (1.5, 1.3, 0.3, "lampp"))):
        J = "Sway%d" % (i + 1)
        p = b0 + A((x, y, z))
        m.joint(J, t, p)
        q = p - A((0, 0.62, 0))
        m.add(J, limb("wood", [p, q], 0.02, n=3, box=0) + lathe(s, [(-0.32, 0.12), (-0.2, 0.30), (0.2, 0.30), (0.32, 0.12)], n=7, at=q - A((0, 0.25, 0)), box=0.4) + band("wood", q + A((0, 0.08, 0)), 0.14, 0.14, 0.06, 0.02, n=8, sq=0, box=0), gear=True)
    back(m, lathe("pot", [(-0.35, 0.22), (0, 0.42), (0.28, 0.20), (0.40, 0.28)], n=9, at=(-1.35, -0.55, 0.5), box=0.3), 0.6, 0.0)
    onhead(m, lathe("straw", [(0.38, 2.5), (0.48, 2.42), (0.62, 1.0), (1.15, 0.72), (1.25, 0.3)], n=14, box=1.2) + band("rug1", (0, 0.74, 0), 0.98, 0.98, 0.22, 0.05, n=12, sq=0, box=0) + tuft("rug2", (0.7, 0.9, 0.3), (0.8, 1, 0.8), 1.3, 0.34, 0.3))
    # scales in one hand
    q = A(m.F["hand"]) * A((-1, 1, 1))
    g = limb("trim", [q + A((0, 0.55, -0.2)), q - A((0, 0.1, 0.2))], 0.04, n=5, box=0) + limb("trim", [q + A((-0.75, 0.42, -0.2)), q + A((0, 0.58, -0.2)), q + A((0.75, 0.50, -0.2))], 0.045, n=5, box=0.2)
    for s, y in ((-0.75, 0.42), (0.75, 0.50)):
        p = q + A((s, y, -0.2))
        for i in range(3):
            g = g + limb("trim", [p, p + A((sn(120 * i) * 0.26, -0.62, cs(120 * i) * 0.26))], 0.012, n=3, box=0)
        g = g + lathe("trim", [(0, 0.10), (0.08, 0.30)], n=9, at=p - A((0, 0.70, 0)), box=0.3) + join([blob("trim", p + A((0.09 * (i - 1), -0.55 + 0.05 * (i % 2), 0.05 * (i % 2))), 0.09, seg=(3, 6), box=0) for i in range(3)])
    m.add(armj(m) + "L", g, gear=True)
    hold(m, X.dagger(1.6, "metal", 0.32, "trim"), 30)
    rage(m, "flame", back=None)
    return m


@design("tb_mine")
def _(k):
    m = body(k, stone=(126, 108, 82), mud=(96, 80, 62), wood=(140, 104, 68), metal=(130, 126, 126), trim=(250, 196, 70), lamp=(255, 226, 150), ore=(110, 220, 255), glow=(255, 206, 130), rust=(166, 96, 62))
    m.glow |= {"lamp", "ore"}
    t = trunk(m)
    lo, hi = box(m, t)
    W_ = hi[0] - lo[0]
    # a mine cart run into its chest, wheels and all; pit props through the shoulders; a helmet
    p = A((0, lo[1] + (hi[1] - lo[1]) * 0.55, lo[2] - 0.05))
    g = plate("rust", [(-0.85, 0.55), (0.85, 0.55), (0.60, -0.55), (-0.60, -0.55)], (0, 0, -0.55), (1, 0, 0), (0, 1, 0), 0.10, 0.04, edge="metal", box=1.0)
    for s in (1, -1):
        g = g + plate("rust", [(-0.5, 0.55), (0.6, 0.55), (0.6, -0.55), (-0.5, -0.45)], (s * 0.75, 0, 0), (0, 0, 1), (s * 0.2, 1, 0), 0.10, 0.04, edge="metal", box=0.4)
        g = g + lathe("metal", [(-0.09, 0.34), (0.09, 0.34)], n=12, R=rotm("z", 90), at=(s * 0.55, -0.78, -0.35), box=0.3) + lathe("trim", [(-0.12, 0.12), (0.12, 0.12)], n=8, R=rotm("z", 90), at=(s * 0.55, -0.78, -0.35), box=0)
    m.add(t, g.turn(euler(z=11, x=-8)).move(p), gear=True)
    m.add(t, join([rock("stone" if i % 3 else "ore", p + A((-0.55 + 0.28 * (i % 5), 0.55 + 0.22 * (i // 5), -0.35 + 0.15 * (i % 3))), 0.25, i, 3, 0.15, box=0.15) for i in range(9)]), gear=True)
    for s in (1, -1):
        b = A((s * W_ * 0.30, hi[1] - 0.4, 0.2))
        m.add(t, limb("wood", [b, b + A((s * 0.9, 2.1, 0.45))], 0.19, n=5, sq=0.8, box=0.6) + limb("wood", [b + A((-s * 0.2, 0.2, 0.3)), b + A((s * 0.1, 1.6, 0.9))], 0.14, n=5, sq=0.8, box=0.3) + band("metal", b + A((s * 0.7, 1.65, 0.36)), 0.22, 0.22, 0.14, 0.03, n=6, R=euler(z=-23), box=0), gear=True)
        J = "Sway%d" % (1 if s > 0 else 2)
        lantern_on(m, t, b + A((s * 0.9, 2.05, 0.45)), 1.35, 0.3, "metal", "lamp", name=J)
    onhead(m, lathe("trim", [(0.35, 1.45), (0.42, 1.40), (0.48, 1.12), (0.95, 0.92), (1.18, 0.35)], n=11, box=1.0) + limb("trim", [(0, 0.55, -1.15), (0, 1.25, -0.2), (0, 0.6, 1.1)], [(0.16, 0.08)] * 3, n=4, mid=1, box=0) + lathe("metal", [(0, 0.30), (0.18, 0.36)], n=9, R=rotm("x", -90), at=(0, 0.72, -1.05), box=0.2) + blob("lamp", (0, 0.72, -1.25), 0.28, seg=(4, 8), box=0.3))
    fh = A(m.F.get("hand", A(m.joints["ForeR"]["at"]) - A((0, 1.0, 0))))
    m.add("ForeR", (X.pick(3.0, 1.9, "metal", "wood")).turn(euler(x=-62)).move(fh), gear=True)
    erupt(m, t, "ore", 9, 1.9, 0.5, "crystal", BACK, 3)
    for q in "RL":
        erupt(m, "Arm" + q, "ore", 3, 1.1, 0.34, "crystal", OUTW, 5, apart=0.35)
    rage(m, "ore", back=None)
    return m


@design("tb_mirror")
def _(k):
    m = body(k, silver=(206, 212, 230), silver2=(150, 156, 186), glassm=(226, 240, 255), cloth=(126, 128, 160), cloth2=(84, 86, 122), trim=(236, 240, 252), glow=(236, 240, 255), hair=(238, 240, 250), crack=(190, 120, 255))
    m.glow |= {"glassm", "crack"}
    drop(m)
    bare(m, "Head")
    F = m.F
    # a gown made of long mirrors, one great cracked one behind her like a door she came out of
    for i in range(13):
        a = 360 / 13 * i
        p = F["hip"] + A((sn(a) * F["tw"] * 0.42, 0.18, -cs(a) * F["td"] * 0.5))
        L = F["hip"][1] * 1.02
        d = A((sn(a) * 0.52, -1, -cs(a) * 0.52))
        u = A((cs(a), 0, sn(a)))
        w = 0.25
        m.add(trunk(m), plate("glassm" if i % 3 == 0 else "silver", [(-w * 0.6, 0), (w * 0.6, 0), (w * 1.35, L * 0.80), (0, L * 1.06), (-w * 1.35, L * 0.80)], p, u, unit(d), 0.03, 0.03, edge="silver2", box=0.4), gear=True)
    back_ = lambda s: plate(s, [(-1.0, -1.7), (1.0, -1.7), (1.25, 0.6), (0.85, 1.9), (0, 2.45), (-0.85, 1.9), (-1.25, 0.6)], (0, 0.6, 0.25), (1, 0, 0), (0, 1, 0), 0.06, 0.05, edge="silver2" if s == "glassm" else None, edge_w=0.18, box=1.2)  # noqa: E731
    back(m, back_("glassm"), 0.62, 0.05, until=2)
    fr = join([limb("silver2", [A(p) + A((0, 0.6, 0.25)), A(q) + A((0, 0.6, 0.25))], 0.13, n=5, box=0.2) for p, q in zip([(-1.0, -1.7, 0), (-1.25, 0.6, 0), (-0.85, 1.9, 0), (0, 2.45, 0), (0.85, 1.9, 0), (1.25, 0.6, 0)], [(-1.25, 0.6, 0), (-0.85, 1.9, 0), (0, 2.45, 0), (0.85, 1.9, 0), (1.25, 0.6, 0), (1.0, -1.7, 0)])])
    back(m, fr, 0.62, 0.05)
    sh = G()
    for i in range(11):  # (hurt: it has burst; the pieces hang in the air about her)
        a = 33 * i
        q = 1.0 + 0.55 * (i % 3)
        sh = sh + plate("glassm" if i % 2 else "crack", [(-0.22, -0.35), (0.25, -0.2), (0.1, 0.55), (-0.15, 0.3)], (sn(a) * 1.25 * q, 0.9 + cs(a) * 1.35 * q, 0.25 + 0.1 * (i % 2)), (cs(40 * i), sn(40 * i), 0.2), (-sn(40 * i), cs(40 * i), 0.1), 0.03, 0.02, box=0.1)
    back(m, sh, 0.62, 0.05, phase=2)
    crown_(m, "trim", "crack", 9, 1.05, 0.55, w=0.11, lean=0.35)
    W.collar(m, "silver", n=13, L=1.15, w=0.42, spread=0.45, k=1.0, u=1.0)
    c, r, J = hr_(m)
    for s in (1, -1):
        onhead(m, limb("hair", [(s * 0.6, 0.55, 0.35), (s * 1.15, -0.2, 0.5), (s * 1.0, -1.6, 0.45), (s * 1.25, -2.9, 0.35)], [0.40, 0.36, 0.26, 0.05], n=6, mid=1, box=0.4))
    onhead(m, blob("hair", (0, 0.35, 0.22), (1.08, 0.86, 1.02), seg=(5, 10), flat=-0.2, box=0.5) + plate("silver", [(-0.55, 0.45), (0.55, 0.45), (0.5, -0.1), (0.15, -0.65), (-0.15, -0.65), (-0.5, -0.1)], (0, -0.05, -1.04), (1, 0, 0), (0, 1, 0), 0.05, 0.04, box=0) + eyes((0.24, 0.05, -1.10), 0.24, 0.12, 14, slot="crack", socket=None))

    def mir(p, i, a):
        R = euler(y=-a)
        o = [(sn(30 * q) * 0.38, cs(30 * q) * 0.58) for q in range(12)]
        return (plate("glassm", o, (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.03, 0.03, edge="silver2", edge_w=0.08, box=0.7) + gem("trim", (0, 0.72, 0), 0.14, 0.26, n=4, box=0)).turn(R).move(p)

    orbit(m, 5, 2.5, mir, tilt=0.2)
    rage(m, "crack", back=None)
    return m


@design("tb_mushroom")
def _(k):
    m = body(k, cap=(166, 82, 186), cap2=(214, 140, 226), stem=(240, 226, 210), spot=(250, 240, 220), glow=(214, 255, 160), gill=(250, 190, 210))
    c, r, J = hr_(m)
    drop(m)
    bare(m, J)
    # one cap wide enough to shelter the room, frills under it, a skirt of her young
    n = 16
    g = lathe("cap", [(0.55, 3.1), (0.80, 3.15), (1.35, 2.55), (1.95, 1.45), (2.2, 0.45)], n=n, box=1.6) + lathe("gill", [(0.42, 0.9), (0.60, 2.95)], n=n, box=0) + join([limb("stem", [(sn(22.5 * i) * 0.9, 0.46, cs(22.5 * i) * 0.9), (sn(22.5 * i) * 2.9, 0.56, cs(22.5 * i) * 2.9)], [(0.05, 0.10), (0.04, 0.05)], n=4, box=0) for i in range(n)])
    for i in range(9):
        a = 40 * i
        q = 1.0 if i % 2 else 2.0
        y = 1.72 if q < 1.5 else 1.38
        g = g + blob("cap2" if i % 3 else "spot", (sn(a) * q * 1.12, y + 0.1, -cs(a) * q * 1.12), (0.36, 0.16, 0.36), seg=(3, 7), box=0)
    onhead(m, g)
    for i in range(10):
        a = 36 * i
        onhead(m, limb("stem", [(sn(a) * 0.95, 0.5, -cs(a) * 0.95), (sn(a) * 1.05, -0.4, -cs(a) * 1.05), (sn(a) * 0.9, -1.3 - 0.4 * (i % 2), -cs(a) * 0.9)], [(0.26, 0.05), (0.22, 0.05), (0.03, 0.02)], n=4, sq=0, ref=(cs(a), 0, sn(a)), box=0.1))
    t = trunk(m)
    lo, hi = box(m, t)
    for i in range(12):
        a = 30 * i
        k_ = 0.75 + 0.35 * (i % 3)
        p = A((sn(a) * (hi[0] - lo[0]) * 0.55, lo[1] + 0.15, -cs(a) * (hi[2] - lo[2]) * 0.55))
        d = unit(A((sn(a) * 0.8, 0.7, -cs(a) * 0.8)))
        m.add(t, lathe("stem", [(0, 0.14 * k_), (0.62 * k_, 0.11 * k_)], n=6, R=basis(d), at=p, box=0.1) + lathe("cap2" if i % 2 else "cap", [(0.52 * k_, 0.42 * k_), (0.62 * k_, 0.43 * k_), (0.88 * k_, 0.24 * k_), (0.96 * k_, 0.04)], n=9, R=basis(d), at=p, box=0.3), gear=True)
    orbit(m, 5, 2.8, lambda p, i, a: blob("glow", p, 0.22 + 0.06 * (i % 2), seg=(4, 6), box=0.3) + join([limb("stem", [p + A((sn(120 * q) * 0.12, -0.1, cs(120 * q) * 0.12)), p + A((sn(120 * q) * 0.25, -0.7, cs(120 * q) * 0.25))], 0.02, n=3, box=0) for q in range(3)]))
    erupt(m, t, "glow", 8, 1.3, 0.4, "shroom", OUTW, 4)
    for i in range(8):
        a = 45 * i + 20
        onhead(m, blob("glow", (sn(a) * 2.35, 1.25, -cs(a) * 2.35), (0.55, 0.42, 0.55), seg=(4, 7), box=0.2) + lathe("glow", [(0, 0.12), (1.5, 0.02)], n=4, at=(sn(a) * 2.35, 1.5, -cs(a) * 2.35), box=0), phase=2)
    rage(m, "glow", back=None)
    return m


@design("tb_nest")
def _(k):
    m = body(k, crystal=(150, 236, 190), crystal2=(214, 255, 226), silk=(236, 240, 250), trim=(150, 130, 210), glow=(214, 255, 150), cocoon=(222, 222, 236))
    m.glow |= {"crystal2"}
    t = "Body"
    lo, hi = box(m, t)
    # a web hangs in the air above her like a wheel; what she caught hangs in it
    p = A((0, hi[1] + 0.95, (lo[2] + hi[2]) / 2 + 0.5))
    m.joint("Whirl1", t, p)
    g = G()
    N = 9
    for i in range(N):
        a = 360 / N * i
        g = g + limb("silk", [p, p + A((sn(a) * 2.5, cs(a) * 2.5, 0))], [0.05, 0.03], n=3, box=0)
        for q in (0.75, 1.35, 1.95, 2.45):
            b = 360 / N * (i + 1)
            m0 = A((sn((a + b) / 2), cs((a + b) / 2), 0)) * q * 0.86
            g = g + limb("silk", [p + A((sn(a), cs(a), 0)) * q, p + m0, p + A((sn(b), cs(b), 0)) * q], 0.032, n=3, box=0)
    m.add("Whirl1", g, gear=True)
    m.point("web", "Whirl1", p)
    for i, a in enumerate((60, 150, 250, 330)):
        q = p + A((sn(a) * 1.5, cs(a) * 1.5, 0))
        m.add("Whirl1", blob("cocoon", q, (0.26, 0.42, 0.26), seg=(5, 7), box=0.4) + join([ring("silk", q + A((0, 0.15 * (e - 1), 0)), 0.26, 0.03, n=7, axis=(0.2, 1, 0.2 * e)) for e in range(3)]), gear=True)
    erupt(m, "Abdomen", ("crystal", "crystal2"), 11, 1.35, 0.36, "crystal", UPW, 3, phase=0, apart=0.35)
    c = A(m.joints["Head"]["at"]) if "Head" in m.joints else None
    J = headj(m)
    for i, (p2, d) in enumerate(skin(m, J, 9, FRONT, 6, 0.16, gear=False)):
        m.add(J, blob("eye", p2 + d * 0.03, 0.085, seg=(4, 6), box=0), gear=True)
    for j in m.order:
        if j.startswith("Leg") and j[-1] in "1234":
            at = A(m.joints[j]["at"])
            P = skin(m, j, 2, UPW, 3, 0.5)
            for p2, d in P:
                m.add(j, gem("crystal", p2 + d * 0.22, 0.16, 0.62, n=5, low=0.35, R=basis(d), box=0.15), gear=True)
    erupt(m, "Abdomen", "glow", 10, 2.3, 0.45, "crystal", UPW, 8, apart=0.35)
    cracks(m, "Abdomen", "glow", 6, 1.2, 0.10, OUTW, 4)
    rage(m, "glow", back=None, arms=False)
    return m


@design("tb_obsidian")
def _(k):
    m = body(k, obs=(48, 40, 62), obs2=(98, 78, 130), glow=(206, 130, 255), metal=(70, 60, 84), trim=(150, 100, 200), hair=(34, 28, 38), chain=(120, 112, 134))
    drop(m)
    grow(m, "Head", 1.12)
    # the horns are a gate: up, out and round until they almost close; the maze is cut in his chest
    horns(m, [(0.7, 0.45, 0.05), (1.7, 0.75, 0.0), (2.5, 1.65, -0.05), (2.3, 2.75, -0.1), (1.2, 3.25, -0.1), (0.35, 3.05, -0.1)], 0.42, "obs", rings=0, n=5, until=2)
    c, r, J = hr_(m)
    m.add(J, horn("obs", [c + A(p) * r for p in ((0.7, 0.45, 0.05), (1.7, 0.75, 0.0), (2.5, 1.65, -0.05), (2.3, 2.75, -0.1), (1.2, 3.25, -0.1), (0.35, 3.05, -0.1))], 0.42 * r, 0.02, n=5, mid=1, box=0.7) + limb("obs", [c + A(p) * r for p in ((-0.7, 0.45, 0.05), (-1.7, 0.75, 0.0), (-2.35, 1.35, -0.05))], [0.42 * r, 0.36 * r, 0.27 * r], n=5, mid=1, box=0.5) + gem("glow", c + A((-2.45, 1.55, -0.05)) * r, 0.42 * r, 0.75 * r, n=5, box=0.1), phase=2, gear=True)
    q = W.front(m, 0.68, 0, 0.09)
    s = m.F["tw"] * 0.34
    m.add(trunk(m), plate("obs", [(sn(45 * i + 22) * s * 1.35, cs(45 * i + 22) * s * 1.35) for i in range(8)], q, (1, 0, 0), (0, 1, 0), 0.10, 0.05, box=0.5), gear=True)
    for w in (1.0, 0.68, 0.36):
        P = [(-w, -w), (-w, w), (w, w), (w, -w), (-w * 0.35, -w)] if w != 0.68 else [(w * 0.35, w), (-w, w), (-w, -w), (w, -w), (w, w * 0.45)]
        m.add(trunk(m), limb("glow", [q + A((x * s, y * s, -0.10)) for x, y in P], 0.045, n=4, sq=0, box=0), gear=True)
    shoulders(m, lambda r_: crystals("obs", (0.15 * r_, 0.25 * r_, 0), (0.55, 1, 0.1), 5, 1.8 * r_ / 0.7, 0.5, 0.45, 3, tip=None, k=4) + gem("obs2", (0.2 * r_, 0.65 * r_, -0.35), 0.35, 1.2, n=4, R=euler(z=-25, x=-15), box=0.2))
    for i in range(5):
        u = 0.92 - 0.17 * i
        for s2 in (1, -1):
            p = W.rear(m, u, s2 * 0.35, -0.05)
            m.add(trunk(m), gem("obs" if i % 2 else "obs2", p + A((s2 * 0.12, 0.35, 0.5)), 0.36, 1.7 - 0.15 * i, n=4, low=0.3, R=euler(x=42, z=-s2 * 14), box=0.4), gear=True)
    g = X.axe(3.2, 1.9, 2.1, "obs", True, "wood" if "wood" in m.slots else "metal", 0.11, True, "obs2", None, "glow", 1.2, 1.0)
    hold(m, g, 34)
    for s2 in (1, -1):
        w_ = A(m.F["wr"]) * A((s2, 1, 1))
        J2 = armj(m) + ("R" if s2 > 0 else "L")
        m.add(J2, band("metal", w_, 0.42, 0.42, 0.34, 0.07, n=8, box=0.2) + join([ring("chain", w_ + A((s2 * 0.3, -0.25 - 0.26 * i, 0.1)), 0.15, 0.045, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0) for i in range(4)]), gear=True)
    rage(m, "glow", back="crystal", L=2.6, n=8, w=0.5)
    return m


@design("tb_quarry")
def _(k):
    m = body(k, stone=(160, 150, 130), metal=(120, 118, 122), trim=(250, 194, 50), wood=(140, 104, 66), leather=(120, 80, 52), glow=(255, 214, 110), stripe=(56, 52, 50), lamp=(255, 236, 170))
    m.glow |= {"lamp"}
    drop(m)
    broad(m, 1.22, 1.05)
    grow(m, "Arm*", 1.15)
    t = trunk(m)
    onhead(m, lathe("trim", [(0.30, 1.75), (0.40, 1.68), (0.50, 1.30), (1.05, 1.08), (1.42, 0.45)], n=11, box=1.2) + limb("trim", [(0, 0.6, -1.3), (0, 1.5, -0.2), (0, 0.65, 1.25)], [(0.20, 0.10)] * 3, n=4, mid=1, box=0) + lathe("metal", [(0, 0.34), (0.2, 0.40)], n=9, R=rotm("x", -90), at=(0, 0.85, -1.15), box=0.2) + blob("lamp", (0, 0.85, -1.36), 0.30, seg=(4, 8), box=0.3), until=2)
    onhead(m, crystals("glow", (0, 0.6, 0), (0, 1, 0), 7, 1.5, 0.35, 0.6, 3), phase=2)
    # a drill rig strapped to one arm, a pick as long as a tree in the other hand, hazard stripes
    hold(m, X.pick(3.8, 2.7, "metal", "wood"), 26)
    fl = A(m.joints["ForeL"]["at"])
    lo, hi = box(m, "ForeL")
    c = A(((lo[0] + hi[0]) / 2, lo[1] + 0.15, (lo[2] + hi[2]) / 2 - 0.2))
    m.add("ForeL", lathe("metal", [(0.7, 0.72), (0.1, 0.78), (0.0, 0.66), (-0.7, 0.44), (-1.5, 0.05)], n=8, at=c, box=1.2) + join([limb("stripe", [c + A((sn(a + 60 * q) * (0.70 - 0.38 * q), 0.05 - 0.62 * q, cs(a + 60 * q) * (0.70 - 0.38 * q))) for q in (0, 0.5, 1, 1.5)], [0.08, 0.08, 0.07, 0.03], n=4, box=0) for a in (0, 120, 240)]) + band("trim", c + A((0, 0.55, 0)), 0.76, 0.76, 0.28, 0.07, n=10, sq=0, box=0.2), gear=True)
    m.F["hazard"] = 1
    lo, hi = box(m, t)
    y = lo[1] + 0.35
    n = 14
    for i in range(n):
        a = 360 / n * i
        p = A((sn(a) * (hi[0] - lo[0]) * 0.40, y, -cs(a) * (hi[2] - lo[2]) * 0.46))
        m.add(t, block("trim" if i % 2 else "stripe", p, (0.42, 0.36, 0.14), 0.02, R=rotm("y", -a), box=0.1), gear=True)
    for s in (1, -1):
        m.add(t, X.hammer(1.4, 0.7, 0.4, 0.4, "metal", "wood").turn(euler(z=180 + 8 * s, x=-6)).move((s * (hi[0] - lo[0]) * 0.36, y - 0.1, lo[2] + 0.15)), gear=True)
    shoulders(m, lambda r_: rock("stone", (0.2 * r_, 0.35 * r_, 0), (1.05 * r_, 0.8 * r_, 1.05 * r_), 4, 3, 0.12) + band("trim", (0.2 * r_, 0.2 * r_, 0), 1.08 * r_, 1.08 * r_, 0.26 * r_, 0.05, n=9, R=euler(z=-18), box=0) + band("stripe", (0.2 * r_, 0.2 * r_, 0), 1.10 * r_, 1.10 * r_, 0.08 * r_, 0.05, n=9, R=euler(z=-18), box=0))
    rage(m, "glow", back="crystal", L=2.3, n=8, w=0.5)
    return m


@design("tb_ridge")
def _(k):
    m = body(k, f1=(56, 58, 84), f2=(96, 104, 142), f3=(200, 226, 255), trim=(200, 214, 240), glow=(200, 240, 255), bolt=(255, 244, 170), cloud=(120, 128, 160))
    m.glow |= {"bolt", "glow"}
    drop(m)
    c, r, J = hr_(m)
    # a crow in a storm: a beak like a pick, a crest of lightning, wings twice as deep as hers
    m.add(J, limb("f1", [c + A((0, 0.05, -0.55)) * r, c + A((0, -0.15, -1.6)) * r, c + A((0, -0.75, -2.5)) * r], [(0.55 * r, 0.42 * r), (0.32 * r, 0.30 * r), (0.03, 0.03)], n=6, mid=1, box=0.8), gear=True)
    onhead(m, blob("f1", (0, 0.22, 0.05), (1.05, 0.95, 1.1), seg=(5, 9), box=0.6) + eyes((0.55, 0.28, -0.85), 0.42, 0.18, 22, slot="glow", socket=None))
    for i in range(7):
        a = -60 + 20 * i
        b = A((sn(a) * 0.45, 0.9, 0.35))
        z = A((sn(a) * 0.55, cs(a) * 0.62, 0.42))
        s = 1 if i % 2 else -1
        L = 1.0 - 0.12 * abs(i - 3)
        P = [b, b + z * L + A((0.22 * s, 0, 0)), b + z * L * 1.35 - A((0.18 * s, 0, 0)), b + z * L * 2.7]
        onhead(m, limb("bolt" if i % 2 else "glow", P, [0.13, 0.12, 0.10, 0.02], n=4, sq=0, mid=0, box=0.15))
    grow(m, "Wing*", 1.25)
    for s, n0 in (("R", 1),):
        P = skin(m, "WingR", 7, lambda p, d: p[0] * 0.3 + 0.2, 3, 0.7)
        for p, d in P:
            m.pair("Wing", tuft("f3", p, (0.7, -0.6, 0.3), 1.0, 0.28, 0.1, thick=0.15), gear=True)
    t = trunk(m)
    m.add(t, ruff("f2", A((0, 0, 0)) + (W.ribs_at(m, 0.95)[0] if "spine" in m.F else mid(m, t) + A((0, 0.6, 0))), m.F.get("tw", 1.2) * 0.50, m.F.get("td", 0.8) * 0.6, (0, -0.2, 0), 13, 0.95, 0.40, 0.7, axis=(0, 1, 0), rows=2, seed=3), gear=True)
    P0 = (W.front(m, 0.6, 0, 0.15) if "spine" in m.F else mid(m, t) - A((0, 0, 0.6)))
    m.add(t, X.lantern(P0 - A((0, 0.3, 0.05)), 1.3, frame="trim", glow="bolt"), gear=True)
    erupt(m, t, "bolt", 8, 1.7, 0.24, lambda p, d, l_, s: limb(s, [p, p + d * l_ * 0.4 + A((0.2, 0, 0)), p + d * l_ * 0.55 - A((0.15, 0, 0)), p + d * l_], [0.12, 0.11, 0.09, 0.02], n=4, sq=0, box=0.1), UPW, 3)
    P = skin(m, "WingR", 6, lambda p, d: p[0] * 0.3 + 0.1, 9, 0.9)
    for p, d in P:
        m.pair("Wing", limb("bolt", [p, p + A((0.45, -0.25, 0)), p + A((0.35, -0.55, 0.05)), p + A((0.9, -1.2, 0.1))], [0.09, 0.08, 0.07, 0.02], n=4, sq=0, box=0.1), phase=2, gear=True)
    rage(m, "bolt", back=None)
    return m


@design("tb_rift")
def _(k):
    m = body(k, void=(18, 10, 26), v1=(70, 36, 110), glow=(190, 90, 255), rim=(230, 170, 255), trim=(150, 80, 210), cloth=(38, 24, 56), cloth2=(26, 16, 40), star=(250, 240, 255))
    m.glow |= {"rim", "star"}
    drop(m)
    bare(m)
    # there is a hole where the middle of him should be, and you can see the other side through it
    q = W.front(m, 0.60, 0, 0.12)
    R_ = m.F["tw"] * 0.40
    t = trunk(m)
    m.joint("Whirl1", t, q)
    g = lathe("void", [(0, R_ * 1.02), (0.05, R_ * 0.9)], n=16, R=rotm("x", -90), at=q, box=0.4) + ring("rim", q - A((0, 0, 0.05)), R_, 0.09, n=18, axis=(0, 0, 1), box=0.2)
    for i in range(3):
        P = [q + A((sn(120 * i + 50 * u) * R_ * (0.95 - 0.27 * u), cs(120 * i + 50 * u) * R_ * (0.95 - 0.27 * u), -0.09)) for u in (0, 1, 2, 3)]
        g = g + limb("glow", P, [0.10, 0.08, 0.05, 0.01], n=4, sq=0, box=0)
    m.add("Whirl1", g + join([blob("star", q + A((sn(71 * i) * R_ * 0.6 * ((i % 3 + 1) / 3), cs(71 * i) * R_ * 0.6 * ((i % 3 + 1) / 3), -0.10)), 0.03, seg=(3, 4), box=0) for i in range(7)]), gear=True)
    m.pieces = [x for x in m.pieces if not x[0].startswith("Wing")]
    F_ = [("void" if i % 2 else "v1", (cs(a), sn(a), 0.3), L, 0.30, (0.05 * i, -0.11 * i, 0.04 * i)) for i, (a, L) in enumerate(((84, 3.6), (64, 4.2), (42, 3.6), (18, 4.0), (-6, 3.0), (-30, 3.4), (-54, 2.2)))]
    wings_(m, F_)
    at = A(m.joints["WingR"]["at"])
    for i, (s, d, L, w, al) in enumerate(F_):
        d = unit(A(d))
        m.pair("Wing", limb("rim", [at + A(al) + d * L * 0.35, at + A(al) + d * L * 0.98], [0.035, 0.02], n=3, box=0), gear=True)
    c, r, J = hr_(m)
    for i in range(9):  # (a crown that doesn't touch him)
        a = 40 * i
        L = 0.95 if i % 3 == 0 else 0.55
        onhead(m, gem("void" if i % 2 else "v1", (sn(a) * 1.15, 1.25 + L * 0.4, -cs(a) * 1.15), 0.17, L * 1.5, n=4, box=0.1) + gem("rim", (sn(a) * 1.15, 1.18 - L * 0.3, -cs(a) * 1.15), 0.10, 0.2, n=4, box=0))
    grow(m, "Arm*", 1.12)
    fh = A(m.F["hand"])
    for i in range(4):
        p = fh + A((0.12 * (i - 1.5), -0.1, -0.12))
        m.pair(armj(m), horn("v1", [p, p + A((0.06 * (i - 1.5), -0.55, -0.25)), p + A((0.05 * (i - 1.5), -1.25, -0.10))], 0.075, 0.01, n=5, mid=1, box=0.1), gear=True)
    m.add(t, cloth("cloth", [m.F["hip"] + A((x * m.F["tw"] * 0.46, 0.1, -0.35 + 0.28 * x * x)) for x in (-1, -0.5, 0, 0.5, 1)], 2.0, 0.25, 0.8, out=(0, 0, -1), rows=2) + cloth("cloth2", [m.F["hip"] + A((x * m.F["tw"] * 0.5, 0.1, 0.35 - 0.28 * x * x)) for x in (-1, -0.5, 0, 0.5, 1)], 2.2, 0.3, 0.8, out=(0, 0, 1), rows=2, seed=5), gear=True)
    orbit(m, 5, 2.7, lambda p, i, a: blob("void", p, 0.34, seg=(5, 7), box=0.4) + ring("rim", p, 0.44, 0.035, n=12, axis=(0.3 * (i - 2), 1, 0.3), box=0), tilt=0.25)
    erupt(m, t, ("void", "glow"), 9, 2.2, 0.5, "crystal", BACK, 4)
    m.add("Whirl1", ring("glow", q - A((0, 0, 0.1)), R_ * 1.35, 0.12, n=18, axis=(0, 0, 1), box=0) + join([spike("rim", q + A((sn(30 * i), cs(30 * i), 0)) * R_ * 1.3, q + A((sn(30 * i + 14), cs(30 * i + 14), 0)) * R_ * (2.2 if i % 2 else 1.75) - A((0, 0, 0.2)), 0.10, n=4, box=0) for i in range(12)]), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("tb_roost")
def _(k):
    m = body(k, twig=(140, 104, 68), twig2=(176, 140, 96), egg=(246, 234, 206), f1=(240, 200, 130), f2=(196, 110, 66), chick=(250, 206, 120), glow=(255, 204, 90), spot=(180, 130, 90))
    t = trunk(m)
    lo, hi = box(m, t)
    p = A((0, hi[1] + 0.12, (lo[2] + hi[2]) / 2 + 0.25))
    # she wears the nest: a ring of branches on her back, three eggs, one that has hatched
    g = G()
    for i in range(26):
        a = 360 / 13 * i
        R_ = 1.05 + 0.10 * (i % 3)
        b = p + A((sn(a) * R_, 0.12 * (i // 13) + 0.05 * (i % 2), -cs(a) * R_))
        d = A((cs(a), 0.18 * ((i % 3) - 1), sn(a)))
        g = g + limb("twig" if i % 2 else "twig2", [b - d * 0.55, b + d * 0.62], [0.09, 0.05], n=4, box=0.15)
    m.add(t, g + lathe("twig", [(-0.25, 0.7), (0.05, 1.0)], n=10, at=p, box=0.6), gear=True)
    for i, (x, z) in enumerate(((0.42, 0.25), (-0.45, 0.15), (0.0, -0.42))):
        q = p + A((x, 0.42, z))
        if i < 2:
            m.add(t, blob("egg", q, (0.36, 0.50, 0.36), seg=(6, 8), k=2, box=0.4) + join([blob("spot", q + A((sn(90 * e + 20) * 0.31, 0.12 * (e % 2), -cs(90 * e + 20) * 0.31)), 0.07, seg=(3, 5), box=0) for e in range(4)]), gear=True, until=2)
        m.add(t, blob("chick", q + A((0, 0.15, 0)), (0.30, 0.34, 0.30), seg=(5, 7), box=0.3) + spike("twig2", q + A((0, 0.28, -0.24)), q + A((0, 0.22, -0.58)), 0.11, n=4, box=0) + eyes(q + A((0.12, 0.34, -0.25)), 0.10, 0.12, 0, slot="dark", socket=None) + tuft("f1", q + A((0, 0.45, 0)), (0, 1, 0.4), 0.3, 0.2, 0), gear=True, **({} if i == 2 else {"phase": 2}))
    c, r, J = hr_(m)
    for i in range(9):
        a = -80 + 20 * i
        s = ("f1", "f2")[i % 2]
        b = c + A((sn(a) * 0.55 * r, (0.45 + 0.3 * cs(a)) * r, 0.35 * r))
        d = unit(A((sn(a) * 0.8, cs(a), 1.15)))
        L = (2.6 - 0.55 * abs(sn(a))) * r
        m.add(J, limb(s, [b, b + d * L * 0.55, b + d * L + A((0, -0.15, 0.1))], [(0.10 * r, 0.05), (0.26 * r, 0.05), (0.05, 0.02)], n=4, sq=0, mid=1, box=0.2), gear=True)
    n0 = A(m.joints["Neck"]["at"]) if "Neck" in m.joints else A(m.joints["Head"]["at"])
    m.add(t, ruff("f1", n0 + A((0, 0, 0.12)), 0.62, 0.62, (0, 0, -0.4), 13, 0.95, 0.42, 0.9, rows=2, seed=2), gear=True)
    for q in range(5):
        b = A(m.joints["WingR"]["at"]) + A((0.5 + 0.75 * q, 0.12, 0.35))
        m.pair("Wing", tuft("f2" if q % 2 else "f1", b, (0.35, -0.12, 1), 1.25, 0.42, 0.1, thick=0.12), gear=True)
    erupt(m, t, ("f2", "glow"), 10, 1.5, 0.4, "tuft", BACK, 5)
    rage(m, "glow", back=None, arms=False)
    return m


@design("tb_roots")
def _(k):
    m = body(k, stone=(146, 140, 128), stone2=(112, 106, 98), amber=(255, 176, 60), glow=(255, 206, 100), root=(110, 82, 58), moss=(116, 146, 72))
    m.glow |= {"amber"}
    c, r, J = hr_(m)
    # an old stone mask has grown into the trunk, bigger than the face it hid; roots for a beard, amber in the back
    m.add(J, plate("stone", [(-1.15, 1.35), (1.15, 1.35), (1.35, 0.3), (0.95, -1.05), (0.35, -1.65), (-0.35, -1.65), (-0.95, -1.05), (-1.35, 0.3)], c + A((0, 0.1 * r, -1.15 * r)), (1, 0, 0), (0, 1, 0), 0.20 * r, 0.10, crown=0.12, box=1.2).scale(r, at=c + A((0, 0.1 * r, -1.15 * r))), gear=True, until=2)
    f = lambda x, y, z=-1.42: c + A((x * r, (y + 0.1) * r, z * r))  # noqa: E731
    face = G()
    for s in (1, -1):
        face = face + limb("stone2", [f(s * 0.15, 0.62), f(s * 0.62, 0.72), f(s * 1.02, 0.42)], [0.13 * r, 0.15 * r, 0.07 * r], n=5, box=0) + block("dark", f(s * 0.52, 0.28), (0.50 * r, 0.26 * r, 0.12 * r), 0.03, R=rotm("z", s * 10), box=0) + blob("glow", f(s * 0.52, 0.28, -1.46), (0.13 * r, 0.10 * r, 0.05 * r), seg=(3, 6), box=0) + ring("stone2", f(s * 0.62, -0.42), 0.20 * r, 0.05 * r, n=8, axis=(0, 0, 1))
    face = face + block("stone2", f(0, 0.0), (0.28 * r, 0.75 * r, 0.24 * r), 0.05, top=0.6, box=0) + block("dark", f(0, -0.85), (0.85 * r, 0.20 * r, 0.12 * r), 0.03, box=0) + join([block("stone", f(-0.3 + 0.2 * i, -0.85, -1.47), (0.13 * r, 0.16 * r, 0.06 * r), 0.01, box=0) for i in range(4)])
    m.add(J, face, gear=True, until=2)
    half = plate("stone", [(-1.15, 1.35), (0.1, 1.35), (-0.15, 0.7), (0.15, 0.2), (-0.2, -0.4), (0.0, -1.0), (-0.35, -1.65), (-0.95, -1.05), (-1.35, 0.3)], c + A((0, 0.1 * r, -1.15 * r)), (1, 0, 0), (0, 1, 0), 0.20 * r, 0.08, box=0.5).scale(r, at=c + A((0, 0.1 * r, -1.15 * r)))
    m.add(J, half + block("dark", f(-0.55, 0.28), (0.45 * r, 0.24 * r, 0.12 * r), 0.03, box=0) + X.fire(f(0.55, -0.1, -1.0), 1.9 * r, 0.55 * r, 4) + blob("glow", f(0.5, 0.25, -1.05), 0.36 * r, seg=(4, 7), box=0), phase=2, gear=True)
    for i in range(9):
        u = -1 + 0.25 * i
        b = c + A((u * 0.85 * r, -1.0 * r, -0.85 * r + 0.3 * u * u * r))
        L = (2.7 - 1.0 * abs(u)) * r
        m.add(J, limb("root", [b, b + A((u * 0.2 + 0.15 * (i % 2), -L * 0.5, -0.25)), b + A((u * 0.35 - 0.12, -L, 0.05))], [0.16 * r, 0.11 * r, 0.03 * r], n=5, mid=1, box=0.15), gear=True)
    t = trunk(m)
    erupt(m, t, "amber", 7, 1.7, 0.5, "crystal", BACK, 3, phase=0, apart=0.6)

    def st(p, i, a):
        return rock("stone" if i % 2 else "stone2", p, (0.52, 0.66, 0.40), i + 3, 3.4, 0.10, box=0.8) + limb("amber", [p + A((-0.12, 0.25, -0.42)), p + A((0.14, 0.02, -0.45)), p + A((-0.06, -0.25, -0.42))], 0.05, n=4, sq=0, box=0)

    orbit(m, 5, 3.3, st, tilt=0.15)
    erupt(m, t, "amber", 8, 2.6, 0.6, "crystal", OUTW, 8, apart=0.6)
    rage(m, "amber", back=None)
    return m


@design("tb_ruin")
def _(k):
    m = body(k, coral=(244, 132, 116), coral2=(255, 186, 160), pearl=(250, 244, 240), conch=(250, 214, 186), conch2=(236, 160, 140), trim=(240, 206, 130), cloth=(60, 150, 160), glow=(170, 255, 250), water=(130, 220, 240))
    drop(m)
    crown_(m, "coral", None, 8, 1.5, 0.45, style="coral", w=0.26, lean=0.45)
    # a triton shell as long as her arm, blown like a horn; pearls to the waist; a shawl of water
    g = G()
    P = [(0, -0.6, 0), (0.05, 0.2, 0), (0.15, 0.95, -0.05), (0.2, 1.9, -0.3), (0.1, 2.7, -0.75)]
    g = limb("conch", P, [0.08, 0.20, 0.36, 0.60, 0.88], n=9, sq=0, mid=1, box=1.4)
    for i in range(6):
        u = 0.35 + 0.45 * i
        j = min(3, int(u / 0.7))
        q = lerp(A(P[j]), A(P[j + 1]), (u / 0.7) - j) if u / 0.7 < 4 else A(P[-1])
        rr = 0.18 + 0.12 * i
        g = g + ring("conch2", q, rr, 0.07, n=10, axis=(0.1, 1, -0.3)) + spike("conch", q + A((rr, 0, 0)), q + A((rr + 0.32, 0.12, 0)), 0.09, n=4, box=0) + spike("conch", q - A((rr, 0, 0)), q - A((rr + 0.32, -0.12, 0)), 0.09, n=4, box=0)
    g = g + lathe("conch2", [(0, 0.86), (0.03, 0.4)], n=10, R=basis(unit(A((-0.1, 0.8, -0.45)))), at=A(P[-1]), box=0)
    hold(m, g, 20)
    W.beads(m, "pearl", n=13, drop=0.6)
    W.beads(m, "pearl", n=11, drop=0.34)
    t = trunk(m)
    c, r, J = hr_(m)
    for s in (1, -1):
        for i in range(3):
            onhead(m, limb("coral2" if i == 1 else "cloth", [(s * 0.75, 0.3 - 0.35 * i, 0.3), (s * (1.5 + 0.1 * i), 0.3 - 0.5 * i, 0.55), (s * (2.1 - 0.2 * i), 0.55 - 0.75 * i, 0.9)], [(0.10, 0.30), (0.06, 0.42), (0.02, 0.05)], n=4, sq=0, mid=1, box=0.2))
    m.clear["water"] = 0.35
    q = W.ribs_at(m, 0.8)[0] if "spine" in m.F else mid(m, t)
    m.joint("Whirl1", t, q)
    m.add("Whirl1", limb("water", [q + A((sn(24 * i) * (1.15 + 0.03 * i), -0.75 + 0.11 * i, -cs(24 * i) * (1.15 + 0.03 * i))) for i in range(16)], [(0.03 + 0.20 * sn(12 * i), 0.05 + 0.05 * sn(12 * i)) for i in range(16)], n=5, sq=0, box=0.15), gear=True)
    orbit(m, 5, 2.4, lambda p, i, a: blob("water", p, 0.30 + 0.07 * (i % 3), seg=(5, 7), box=0.3) + blob("pearl", p + A((0.08, 0.1, -0.12)), 0.09, seg=(3, 5), box=0), tilt=0.3, k0=1)
    erupt(m, t, ("glow", "coral"), 9, 1.7, 0.4, "horn", BACK, 4)
    m.add("Whirl1", limb("glow", [q + A((sn(24 * i + 180) * (1.5 + 0.06 * i), -1.1 + 0.20 * i, -cs(24 * i + 180) * (1.5 + 0.06 * i))) for i in range(18)], [(0.03 + 0.22 * sn(10.5 * i), 0.05 + 0.06 * sn(10.5 * i)) for i in range(18)], n=5, sq=0, box=0.15), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("tb_saltflat")
def _(k):
    m = body(k, salt=(250, 246, 238), salt2=(236, 206, 206), frill=(206, 150, 120), glow=(255, 250, 214), dark2=(150, 116, 92))
    c, r, J = hr_(m)
    # the frill opens like a sail behind the skull; salt in slabs down the spine
    n = 11
    for i in range(n):
        a = -100 + 200 * i / (n - 1)
        a1 = -100 + 200 * (i + 1) / (n - 1)
        o = c + A((0, 0.15 * r, 0.75 * r))
        L = (2.7 + 0.35 * (i % 2)) * r
        d = A((sn(a), cs(a), 0.45))
        m.add(J, limb("dark2", [o, o + d * L * 0.5, o + d * L * 1.06], [0.13 * r, 0.09 * r, 0.02], n=5, box=0.2), gear=True)
        if i < n - 1:
            d1 = A((sn(a1), cs(a1), 0.45))
            m.add(J, hull("frill" if i % 2 else "salt2", [o + d * 0.5 * r, o + d1 * 0.5 * r, o + d * L * 0.95, o + d1 * L * 0.95, o + (d + d1) * 0.5 * L * 0.86, o + (d + d1) * 0.5 * L * 0.5 + A((0, 0, 0.10))], box=0.5), gear=True)
    t = trunk(m)
    lo, hi = box(m, t)
    for i in range(7):
        z = lo[2] + 0.25 + (hi[2] - lo[2] - 0.4) * i / 6
        for s in (1, -1):
            m.add(t, block("salt" if (i + s) % 3 else "salt2", (s * 0.22, hi[1] + 0.12, z), (0.34, 0.70 + 0.25 * ((i * 3 + s) % 3), 0.34), 0.03, R=euler(x=18, z=-s * 22), box=0.4), gear=True)
    for q in [j for j in m.order if j.startswith("Tail")][:3]:
        l2, h2 = box(m, q)
        m.add(q, block("salt", (0, h2[1] + 0.05, (l2[2] + h2[2]) / 2), (0.30, 0.55, 0.30), 0.03, R=euler(x=25), box=0.2), gear=True)
    m.add(t, crystals("salt", (hi[0] - 0.15, hi[1] - 0.25, lo[2] + 0.45), (0.9, 0.7, -0.1), 6, 1.5, 0.42, 0.5, 3, tip="salt2", k=4), gear=True)
    for s in (1, -1):
        m.add(J, blob("glow", c + A((s * 0.80 * r, 0.32 * r, -0.55 * r)), 0.30 * r, seg=(4, 7), box=0.1) + ring("salt", c + A((s * 0.84 * r, 0.32 * r, -0.55 * r)), 0.34 * r, 0.06 * r, n=8, axis=(1, 0, -0.5)), gear=True)
    o = c + A((0, 0.15 * r, 0.75 * r))
    for i in range(n):
        a = -100 + 200 * i / (n - 1)
        d = A((sn(a), cs(a), 0.45))
        m.add(J, blob("glow", o + d * 2.0 * r + A((0, 0, -0.12)), (0.26 * r, 0.26 * r, 0.08), seg=(4, 7), box=0) + limb("glow", [o + d * 0.9 * r - A((0, 0, 0.10)), o + d * 1.7 * r - A((0, 0, 0.10))], [0.03, 0.07], n=4, box=0), phase=2, gear=True)
    erupt(m, t, "glow", 9, 1.5, 0.4, "crystal", UPW, 6)
    rage(m, "glow", back=None, arms=False)
    return m


@design("tb_sanctum")
def _(k):
    m = body(k, moon=(230, 242, 255), leaf=(126, 178, 106), leaf2=(190, 214, 150), trim=(214, 206, 160), glow=(226, 246, 255), cloth=(168, 182, 190), cloth2=(110, 140, 120), wood=(130, 108, 80), petal=(255, 220, 236))
    m.glow |= {"moon"}
    drop(m)
    bare(m, "Head")
    c, r, J = hr_(m)
    disc(m, "moon", 1.75, 0.35, 0.85, 0, 0, 0.12, core=None)
    p = c + A((0, 0.35 * r, 0.85 * r))
    m.add(J, limb("moon", [p + A((sn(-150 + 30 * i) * 1.55 * r, cs(-150 + 30 * i) * 1.55 * r - 0.1 * r, 0)) for i in range(11)], [(0.05, 0.03 + 0.34 * r * sn(18 * i)) for i in range(11)], n=4, sq=0, box=0), gear=True)
    # a mask that is one leaf; four wings of leaves; a stag's rack of thin branches
    onhead(m, plate("leaf2", [(0, 1.1), (0.62, 0.55), (0.66, -0.1), (0.30, -0.75), (0, -1.35), (-0.30, -0.75), (-0.66, -0.1), (-0.62, 0.55)], (0, 0, -1.08), (1, 0, 0), (0, 1, 0.05), 0.05, 0.05, crown=0.10, box=0.4) + limb("trim", [(0, 1.05, -1.12), (0, -1.2, -1.12)], 0.035, n=4, box=0) + join([limb("trim", [(0, 0.5 - 0.45 * i, -1.13), (s * 0.45, 0.72 - 0.45 * i, -1.12)], 0.022, n=3, box=0) for i in range(3) for s in (1, -1)]) + eyes((0.30, 0.12, -1.14), 0.30, 0.15, 12, slot="glow", socket=None))
    horns(m, [(0.4, 0.75, 0.1), (0.95, 1.5, 0.2), (1.0, 2.4, 0.3), (1.5, 3.2, 0.25)], 0.09, "wood", n=5)
    horns(m, [(0.95, 1.5, 0.2), (1.6, 1.9, -0.1), (1.9, 2.5, -0.2)], 0.06, "wood", n=5)
    onhead(m, both(join([tuft("leaf" if i % 2 else "petal", q, (0.4 * (i % 3 - 1), 1, 0.2), 0.42, 0.3, 0.1, thick=0.15) for i, q in enumerate(((1.0, 2.4, 0.3), (1.5, 3.2, 0.25), (1.9, 2.5, -0.2), (0.95, 1.6, 0.2)))])))
    t = trunk(m)
    for a0, L0 in ((58, 3.1), (-12, 2.6)):
        F_ = [("leaf" if i % 2 else "leaf2", (cs(a0 + 22 - 15 * i), sn(a0 + 22 - 15 * i), 0.3), L0 * (1 - 0.13 * abs(i - 1)), 0.32, (0.06 * i, -0.07 * i - (0 if a0 > 0 else 0.5), 0.03 * i)) for i in range(4)]
        wings_(m, F_)
    hold(m, limb("wood", [(0, -1.8, 0), (0.08, 0.3, 0), (0, 2.1, 0)], 0.07, n=6) + limb("moon", [(sn(-140 + 28 * i) * 0.55, 2.7 + cs(-140 + 28 * i) * 0.55, 0) for i in range(11)], [(0.04, 0.02 + 0.13 * sn(18 * i)) for i in range(11)], n=4, sq=0, box=0.3) + X.lantern((0, 2.62, 0), 0.7, frame="trim", glow="glow"), 8)
    orbit(m, 5, 2.3, lambda q, i, a: tuft("leaf2" if i % 2 else "leaf", q, (cs(a), 0.35, sn(a)), 0.85, 0.42, 0.2, thick=0.15) + tuft("petal", q, (-cs(a), 0.5, sn(a)), 0.35, 0.26, 0.1), tilt=0.4)
    erupt(m, t, ("petal", "moon"), 10, 1.5, 0.4, "tuft", BACK, 3)
    disc_ = [p + A((sn(30 * i), cs(30 * i), 0)) * 1.8 * r for i in range(12)]
    m.add(J, join([gem("moon", q + unit(q - p) * 0.55, 0.20, 1.2, 0.1, n=4, R=rotm("z", -30 * i), box=0.1) for i, q in enumerate(disc_)]), phase=2, gear=True)
    rage(m, "moon", back=None)
    return m


@design("tb_skyisle")
def _(k):
    m = body(k, cloud=(226, 234, 248), cloud2=(190, 204, 232), gold=(250, 208, 90), f1=(150, 166, 206), f2=(236, 240, 250), glow=(255, 240, 160), bolt=(255, 236, 130))
    m.glow |= {"bolt"}
    grow(m, "Wing*", 1.22)
    c, r, J = hr_(m)
    # golden horns under a storm it carries itself; rings on every toe
    ramhorns(m, "gold", 1.25, 0.20, 1.0, 0.7)
    for i in range(7):
        a = -72 + 24 * i
        b = c + A((sn(a) * 0.45 * r, 0.8 * r, 0.3 * r))
        m.add(J, tuft("f2" if i % 2 else "gold", b, (sn(a) * 0.7, 1, 0.9), (1.9 - 0.12 * abs(i - 3)) * r, 0.42 * r, 0.1, thick=0.15), gear=True)
    t = trunk(m)
    lo, hi = box(m, t)

    def puff(p, i, a, k_=1.0):
        g = G()
        for e in range(5):
            g = g + blob("cloud" if e % 2 else "cloud2", p + A((0.34 * (e - 2) * k_, 0.13 * (e % 2) * k_, 0.10 * ((e * 2) % 3 - 1) * k_)), ((0.36 - 0.04 * abs(e - 2)) * k_, 0.28 * k_, 0.32 * k_), seg=(4, 7), jag=0.06, seed=e, box=0.25)
        return g

    orbit(m, 5, 3.6, lambda p, i, a: puff(p, i, a, 1.15), tilt=0.12)
    for i in range(5):
        a = 72 * i + 18
        p = mid(m, t) + A((sn(a) * 3.6, 0.12 * 3.6 * sn(a * 2 + 40) - 0.35, -cs(a) * 3.6))
        m.add("Orb%d" % (i + 1), limb("bolt", [p, p + A((0.2, -0.4, 0)), p + A((-0.05, -0.55, 0)), p + A((0.15, -1.25, 0))], [0.10, 0.10, 0.08, 0.02], n=4, sq=0, box=0.1), phase=2, gear=True)
    for s in (1, -1):
        m.add(t, puff(A((s * 0.55, hi[1] + 0.05, (lo[2] + hi[2]) / 2 - 0.1)), 0, 0, 1.0), gear=True)
    P = skin(m, "WingR", 8, lambda p, d: p[0] * 0.25 + 0.2, 4, 0.75)
    for i, (p, d) in enumerate(P):
        m.pair("Wing", tuft("gold" if i % 2 else "f2", p, (0.55, -0.25, 0.9), 1.15, 0.34, 0.1, thick=0.12), gear=True)
        m.pair("Wing", limb("bolt", [p, p + A((0.4, -0.2, 0.15)), p + A((0.25, -0.5, 0.25)), p + A((0.75, -1.15, 0.5))], [0.09, 0.08, 0.07, 0.02], n=4, sq=0, box=0.1), phase=2, gear=True)
    for j in m.order:
        if j.startswith(("Shin", "Leg")) and j[-1] in "RL1":
            l2, h2 = box(m, j)
            q = (l2 + h2) / 2
            m.add(j, ring("gold", (q[0], l2[1] + (h2[1] - l2[1]) * 0.45, q[2]), max(0.16, (h2[0] - l2[0]) * 0.40), 0.06, n=9, box=0), gear=True)
    erupt(m, t, "bolt", 7, 1.8, 0.4, "crystal", UPW, 5)
    rage(m, "bolt", back=None, arms=False)
    return m


@design("tb_slime")
def _(k):
    m = body(k, gold=(255, 214, 92), jelly=(140, 110, 244), jelly2=(190, 160, 255), glow=(236, 206, 255), ruby=(255, 90, 140), cloth=(170, 40, 90), fur=(248, 244, 250))
    m.glow |= {"ruby"}
    lo, hi = box(m, "Body")
    y = hi[1]
    R_ = (hi[0] - lo[0]) * 0.5
    # a king: a crown too big, sunk askew, a robe of its own jelly, a sceptre stuck inside it
    m.pieces = [p for p in m.pieces if not (p[4] and p[0] == "Body")]
    if "Head" in m.joints:
        m.pieces = [p for p in m.pieces if not (p[4] and p[0] == "Head")]
    c = A((0.05, y - 0.02, 0))
    g = band("gold", (0, 0.05, 0), 0.92, 0.92, 0.42, 0.09, n=14, sq=0, box=0.9)
    for i in range(7):
        a = 360 / 7 * i
        q = A((sn(a) * 0.95, 0.25, -cs(a) * 0.95))
        g = g + spike("gold", q, q + A((sn(a) * 0.35, 1.15, -cs(a) * 0.35)), 0.24, n=4, box=0.2) + blob("ruby", q + A((sn(a) * 0.37, 1.22, -cs(a) * 0.37)), 0.15, seg=(4, 6), box=0) + gem("ruby" if i % 2 else "glow", A((sn(a) * 1.02, 0.05, -cs(a) * 1.02)), 0.20, 0.28, 0.12, n=5, box=0)
    m.add("Body", g.turn(euler(z=-9, x=5)).move(c), gear=True)
    n = 13
    for i in range(n):  # (ermine round the bottom of it)
        a = 200 / (n - 1) * i + 80
        m.add("Body", blob("fur", (sn(a) * R_ * 1.02, 0.42 + 0.05 * (i % 2), -cs(a) * R_ * 1.02), (0.34, 0.30, 0.34), seg=(4, 7), jag=0.06, seed=i, box=0.2) + blob("dark", (sn(a) * R_ * 1.22, 0.40, -cs(a) * R_ * 1.22), (0.06, 0.10, 0.06), seg=(3, 5), box=0), gear=True)
        if i < n - 1:
            b = a + 100 / (n - 1)
            m.add("Body", limb("cloth", [(sn(b) * R_ * 0.72, lo[1] + (y - lo[1]) * 0.80, -cs(b) * R_ * 0.72), (sn(b) * R_ * 1.05, lo[1] + (y - lo[1]) * 0.45, -cs(b) * R_ * 1.05), (sn(b) * R_ * 1.08, 0.40, -cs(b) * R_ * 1.08)], [(0.20, 0.05), (0.34, 0.06), (0.36, 0.05)], n=4, sq=0.3, ref=(cs(b), 0, sn(b)), box=0.2), gear=True)
    m.add("Body", (limb("gold", [(0, -1.0, 0), (0, 1.3, 0)], 0.07, n=6) + gem("ruby", (0, 1.62, 0), 0.34, 0.62, n=6) + ring("gold", (0, 1.6, 0), 0.42, 0.05, n=10, axis=(0, 0, 1), box=0)).turn(euler(z=-38, x=8)).move((R_ * 0.85, lo[1] + (y - lo[1]) * 0.72, -0.2)), gear=True)
    m.clear["jelly2"] = 0.3
    for s in (1, -1):  # (arms it has thought of)
        P = [A((s * R_ * 0.85, lo[1] + (y - lo[1]) * 0.42, -0.35)), A((s * R_ * 1.55, lo[1] + (y - lo[1]) * 0.62, -0.75)), A((s * R_ * 1.75, lo[1] + (y - lo[1]) * 0.30, -1.35))]
        m.joint("ArmR" if s > 0 else "ArmL", "Body", P[0])
        m.add("ArmR" if s > 0 else "ArmL", limb("jelly2", P, [0.34, 0.30, 0.40], n=8, sq=0, mid=1, cap=(0.4, 0.8), box=0.9))
    orbit(m, 6, R_ * 1.9, lambda p, i, a: blob("jelly2", p, 0.24 + 0.09 * (i % 3), seg=(5, 7), box=0.4) + blob("glow", p + A((0, 0.02, 0)), 0.09, seg=(3, 5), box=0), tilt=0.25)
    # (hurt: it boils: great bubbles heave out of it, its heart burns through)
    for i in range(9):
        a = 40 * i + 15
        q = A((sn(a) * R_ * 0.86, lo[1] + (y - lo[1]) * (0.35 + 0.13 * (i % 4)), -cs(a) * R_ * 0.86))
        m.add("Body", blob("ruby", q, 0.30 + 0.12 * (i % 3), seg=(5, 7), box=0.3), phase=2, gear=True)
    erupt(m, "Body", "ruby", 7, 1.5, 0.36, "arm", UPW, 3)
    return m


@design("tb_starfall")
def _(k):
    m = body(k, star=(255, 236, 170), night=(56, 56, 104), night2=(96, 92, 160), glow=(255, 244, 190), rock=(74, 70, 110), blue=(150, 190, 255))
    m.glow |= {"star", "blue"}
    drop(m)
    t = trunk(m)
    lo, hi = box(m, t)
    c = A((0, lo[1] + (hi[1] - lo[1]) * 0.62, lo[2] - 0.12))
    # it fell, and it is still lit: a five-pointed star sunk in its chest, one behind its head
    R_ = (hi[0] - lo[0]) * 0.42
    o = [(sn(36 * i) * R_ * (1.0 if i % 2 == 0 else 0.42), cs(36 * i) * R_ * (1.0 if i % 2 == 0 else 0.42)) for i in range(10)]
    m.joint("Pulse1", t, c)
    m.add("Pulse1", plate("star", o, c, (1, 0, 0), (0, 1, 0), 0.22, 0.08, crown=0.18, box=0.8), gear=True)
    m.add(t, ring("night2", c + A((0, 0, 0.08)), R_ * 1.12, 0.14, n=15, axis=(0, 0, 1), box=0.2), gear=True)
    h, r, J = hr_(m)
    p = h + A((0, 0.45 * r, 1.05 * r))
    m.joint("Whirl1", J, p)
    g = G()
    for i in range(16):
        a = 22.5 * i
        L = (3.4 if i % 4 == 0 else 2.4 if i % 2 == 0 else 1.7) * r
        g = g + spike("star" if i % 2 == 0 else "blue", p + A((sn(a), cs(a), 0)) * 0.9 * r, p + A((sn(a), cs(a), 0)) * L, 0.17 * r, n=4, flat=0.5, box=0.12)
    m.add("Whirl1", g + ring("star", p, 1.0 * r, 0.10 * r, n=16, axis=(0, 0, 1), box=0.2), gear=True)
    for i, (q, d) in enumerate(skin(m, t, 16, lambda p_, d_: 0.7, 6, 0.55, gear=False)):  # (a night sky on its hide)
        m.add(t, gem("star" if i % 3 else "blue", q + d * 0.02, 0.13 + 0.05 * (i % 3), 0.18 + 0.06 * (i % 3), 0.05, n=4, R=basis(np.cross(d, A((0.1, 0.2, 1)) if abs(d[2]) < 0.9 else A((1, 0, 0))), d), box=0), gear=True)

    def met(q, i, a):
        v = unit(A((cs(a), 0.25, sn(a))))
        return rock("rock", q, (0.42, 0.38, 0.42), i + 2, 3, 0.2, box=0.7) + limb("star", [q - v * 0.2, q - v * 0.85, q - v * 1.6], [0.30, 0.20, 0.02], n=5, box=0.2)

    orbit(m, 5, 3.6, met, tilt=0.2)
    shoulders(m, cluster("night2", 5, 1.7, 0.5, (0.6, 1, 0.1), "star"))
    erupt(m, t, ("star", "blue"), 9, 2.6, 0.55, "crystal", BACK, 4)
    m.add("Pulse1", join([spike("star", c, c + A((sn(36 * i + 18), cs(36 * i + 18), -0.35)) * R_ * (2.0 if i % 2 else 1.5), 0.14, n=4, box=0) for i in range(10)]), phase=2, gear=True)
    rage(m, "star", back=None)
    return m


@design("tb_stormpeak")
def _(k):
    m = body(k, bolt=(190, 230, 255), bolt2=(250, 250, 255), horn=(180, 196, 226), glow=(214, 244, 255), dark2=(30, 38, 66))
    m.glow |= {"bolt", "bolt2"}
    zig = lambda p, d, L, w, s="bolt", x=(1, 0, 0): limb(s, [p, A(p) + A(d) * L * 0.34 + A(x) * L * 0.13, A(p) + A(d) * L * 0.44 - A(x) * L * 0.11, A(p) + A(d) * L], [w, w * 0.95, w * 0.8, 0.02], n=4, sq=0, box=0.2)  # noqa: E731
    horns(m, [(0.5, 0.6, 0.3), (0.95, 1.25, 1.1), (0.75, 1.55, 2.3), (1.15, 2.1, 3.2)], 0.26, rings=4)
    horns(m, [(0.8, 0.2, 0.3), (1.5, 0.25, 0.9), (1.75, 0.65, 1.7)], 0.17, rings=2)
    c, r, J = hr_(m)
    t = trunk(m)
    lo, hi = box(m, t)
    # its spine is a row of rods, and the storm stands on them
    for i in range(7):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.35) * i / 6
        m.add(t, zig((0, hi[1] - 0.12, z), unit(A((0.18 * (1 if i % 2 else -1), 1, 0.25))), 1.5 - 0.16 * abs(i - 2.5), 0.17, "bolt" if i % 2 else "bolt2", (0, 0, 1)), gear=True)
    for j in [q for q in m.order if q.startswith(("Tail", "Neck"))]:
        l2, h2 = box(m, j)
        for u in (0.3, 0.75):
            m.add(j, zig((0, h2[1] - 0.08, l2[2] + (h2[2] - l2[2]) * u), (0, 0.9, 0.35), 0.75, 0.11, "bolt", (0, 0, 1)), gear=True)
    at = A(m.joints["WingR"]["at"])
    for q, (p, d) in enumerate(skin(m, "WingR", 6, lambda p, d: p[0] * 0.2 + 0.3 * abs(d[1]), 5, 1.0)):
        m.pair("Wing", limb("bolt", [p, p + A((0.35, 0.04, 0.3)), p + A((0.25, 0.04, 0.55)), p + A((0.8, 0.02, 1.05))], [0.06, 0.06, 0.05, 0.01], n=4, sq=0, box=0), gear=True)
    grow(m, "Wing*", 1.15)
    orbit(m, 6, 3.4, lambda p, i, a: gem("bolt2" if i % 2 else "bolt", p, 0.16, 0.9, n=4, R=euler(z=30 * i), box=0.2) + gem("bolt", p, 0.14, 0.8, n=4, R=euler(z=30 * i + 90), box=0.1), tilt=0.2)
    m.add(J, join([zig(c + A((sn(a) * 0.6, 0.6, 0.4)) * r, unit(A((sn(a), 1, 0.4))), 2.4 * r, 0.16 * r, "bolt2", (cs(a), 0, 0)) for a in (-50, -18, 18, 50)]), phase=2, gear=True)
    erupt(m, t, "bolt2", 8, 2.6, 0.3, lambda p, d, L, s: zig(p, d, L, 0.20, s), UPW, 6)
    for q in range(4):
        p = at + A((0.8 + 0.95 * q, 0.1, 0.1))
        m.pair("Wing", zig(p, unit(A((0.3, 1, 0.1))), 1.6, 0.13, "bolt2", (0, 0, 1)), phase=2, gear=True)
    rage(m, "bolt", back=None, arms=False)
    return m


@design("tb_subway")
def _(k):
    m = body(k, steel=(150, 156, 170), red=(206, 66, 48), red2=(150, 44, 40), glassm=(255, 236, 170), metal=(110, 114, 126), dark2=(44, 46, 56), glow=(255, 232, 160), rust=(150, 92, 64), sign=(250, 200, 80), bone=(236, 226, 200))
    m.glow |= {"glassm"}
    c, r, J = hr_(m)
    # a train that learned to crawl: a cab for a head, a carriage on every ring of its body
    m.pieces = [p for p in m.pieces if not (p[0] == J or p[0].startswith(("Mand", "Ant")))]
    lo = 0.25
    f = lambda x, y, z: A((x, lo + y, c[2] + z))  # noqa: E731
    m.add(J, block("red", f(0, 0.95, 0.15), (1.75, 1.75, 1.35), 0.14, box=1.5) + block("steel", f(0, 0.55, -0.55), (1.60, 0.62, 0.22), 0.06, box=0.4) + block("dark2", f(0, 1.30, -0.56), (1.42, 0.62, 0.12), 0.05, box=0.3) + block("sign", f(0, 1.80, -0.50), (0.95, 0.26, 0.22), 0.03, box=0.2))
    for s in (1, -1):
        m.add(J, block("glassm", f(s * 0.36, 1.32, -0.63), (0.56, 0.40, 0.05), 0.03, R=rotm("z", s * 10), box=0.2) + lathe("metal", [(0, 0.26), (0.12, 0.28)], n=9, R=rotm("x", -90), at=f(s * 0.52, 0.58, -0.64), box=0.1) + blob("glassm", f(s * 0.52, 0.58, -0.76), (0.21, 0.21, 0.10), seg=(4, 8), box=0.2) + block("sign", f(s * 0.88, 0.85, 0.15), (0.05, 0.16, 1.25), 0, box=0))
    if "Jaw" not in m.joints:
        m.joint("Jaw", J, f(0, 0.28, -0.1))
    g = G()
    for i in range(7):  # the plough is its teeth
        u = -1 + i / 3
        g = g + spike("steel" if i % 2 else "metal", f(u * 0.72, 0.28, -0.55), f(u * 0.95, -0.12, -1.35 + 0.35 * abs(u)), 0.17, n=4, box=0.15)
    m.add("Jaw", g + block("metal", f(0, 0.24, -0.35), (1.6, 0.24, 0.55), 0.05, box=0.5))
    m.add(J, teeth("bone", [f(-0.72, 0.32, -0.66), f(0.72, 0.32, -0.66)], (0, -1, -0.2), 0.34, 0.09, 9))
    for i in range(1, 13):
        S_ = "Seg%d" % i
        if S_ in m.joints:
            l2, h2 = box(m, S_)
            q = (l2 + h2) / 2
            L = (h2[2] - l2[2]) * 0.86
            k_ = max(0.6, 1 - 0.035 * i)
            g = block("red" if i % 2 else "red2", (0, h2[1] + 0.22 * k_, q[2]), (1.35 * k_, 0.95 * k_, L), 0.08, box=1.0) + block("steel", (0, h2[1] + 0.74 * k_, q[2]), (1.20 * k_, 0.12, L * 0.96), 0.03, box=0.2) + block("sign", (0, h2[1] - 0.05, q[2]), (1.38 * k_, 0.10, L * 0.98), 0.0, box=0)
            m.add(S_, g, gear=True)
            for s in (1, -1):
                m.add(S_, block("glassm" if (i + s) % 3 else "dark2", (s * 0.68 * k_, h2[1] + 0.32 * k_, q[2]), (0.05, 0.36 * k_, L * 0.62), 0.02, box=0.1), gear=True)
            if i % 3 == 2:
                m.add(S_, X.fire((0, h2[1] + 0.7 * k_, q[2]), 1.7, 0.42, 3, seed=i), phase=2, gear=True)
            erupt(m, S_, "flame", 2, 0.7, 0.24, "crystal", OUTW, i)
    m.add(J, limb("dark2", [f(0.45, 1.75, 0.45), f(0.45, 2.45, 0.45)], 0.16, n=7, box=0.3) + X.fire(f(0.45, 2.4, 0.45), 1.9, 0.42, 4) + X.fire(f(-0.4, 1.7, 0.5), 1.5, 0.4, 3), phase=2, gear=True)
    for s in (1, -1):
        m.add(J, blob("flame", f(s * 0.36, 1.32, -0.66), (0.30, 0.22, 0.05), seg=(4, 7), box=0), phase=2, gear=True)
    return m


@design("tb_thornmaze")
def _(k):
    m = body(k, bark=(92, 74, 60), rosec=(196, 36, 74), rosec2=(240, 96, 130), leaf=(74, 110, 60), thorn=(236, 210, 190), glow=(255, 150, 180), trim=(230, 190, 120), cloth=(130, 26, 60))
    c, r, J = hr_(m)
    bare(m, J)
    shed(m, J, "leaf", "leaf2")
    # a queen, not a tree: narrow waist, a skirt of briar to the ground, a rose bigger than her head for a crown
    crown_(m, "bark", None, 11, 1.7, 0.45, w=0.15, lean=0.55, style="point")
    onhead(m, rose("rosec", (0, 1.15, 0.25), 2.0, (0, 1, 0.35)))
    for i in range(6):
        a = 60 * i
        onhead(m, tuft("leaf", (sn(a) * 0.9, 0.95, 0.2 - cs(a) * 0.9), (sn(a), 0.15, -cs(a)), 1.7, 0.75, 0.3, thick=0.12))
    for i in range(6):
        a = 60 * i + 30
        onhead(m, rose("rosec" if i % 2 else "rosec2", (sn(a) * 1.0, 0.75, -cs(a) * 1.0), 0.48, (sn(a), 0.5, -cs(a))))
    t = trunk(m)
    lo, hi = box(m, t)
    n = 15
    y0 = lo[1] + (hi[1] - lo[1]) * 0.42
    for i in range(n):
        a = 360 / n * i
        w = (hi[0] - lo[0]) * 0.30
        P = [A((sn(a) * w, y0, -cs(a) * w)), A((sn(a + 8) * (w + 0.75), y0 * 0.62, -cs(a + 8) * (w + 0.75))), A((sn(a + 20) * (w + 1.25), y0 * 0.28, -cs(a + 20) * (w + 1.25))), A((sn(a + 10) * (w + 1.7), 0.12, -cs(a + 10) * (w + 1.7)))]
        g = limb("bark" if i % 2 else "leaf", P, [0.22, 0.20, 0.15, 0.04], n=5, box=0.3)
        for u in range(3):
            q = lerp(P[u], P[u + 1], 0.5)
            g = g + spike("thorn", q, q + A((sn(a + 60 * u - 60) * 0.42, 0.20, -cs(a + 60 * u - 60) * 0.42)), 0.09, n=4, box=0)
        m.add(t, g, gear=True)
        if i % 3 == 0:
            m.add(t, rose("rosec", P[2], 0.46, (sn(a), 0.35, -cs(a))), gear=True)
        elif i % 3 == 1:
            m.add(t, tuft("leaf", P[1], (sn(a), 0.3, -cs(a)), 0.75, 0.42, 0.3, thick=0.12), gear=True)
    mantle(m, "cloth", trim="trim", w=1.25, rag=0.5)
    for s in (1, -1):
        for i in range(4):
            b = A((s * (hi[0] - lo[0]) * (0.24 + 0.08 * i), hi[1] - 0.25 - 0.08 * i, 0.25))
            m.add(t, horn("bark", [b, b + A((s * 0.55, 0.9 - 0.12 * i, 0.35)), b + A((s * 0.35, 1.9 - 0.3 * i, 0.55))], 0.15, 0.02, n=5, mid=1, box=0.2), gear=True)
    onhead(m, rose("glow", (0, 1.35, 0.25), 1.5, (0, 1, 0.1)), phase=2)
    for i in range(8):
        a = 45 * i
        P = [mid(m, t) + A((sn(a) * 0.5, 0.2, 0.4)), mid(m, t) + A((sn(a) * 2.2, 1.6 * cs(a) + 1.0, 0.9)), mid(m, t) + A((sn(a + 15) * 3.3, 2.6 * cs(a) + 1.6, 0.2))]
        m.add(t, limb("glow", P, [0.20, 0.15, 0.03], n=5, mid=2, box=0.3) + spike("thorn", P[1], P[1] + A((0.3, 0.35, 0)), 0.10, n=4, box=0), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("tb_throne")
def _(k):
    m = body(k, cloth=(96, 30, 62), cloth2=(58, 22, 46), trim=(250, 196, 110), metal=(96, 80, 104), metal2=(66, 54, 78), glow=(255, 150, 100), stone=(120, 108, 124), key=(250, 206, 120))
    drop(m)
    bare(m, "Head")
    legs(m, 1.08)
    # the throne is on his back: two carved posts, a pointed back, chains to his wrists; keys as long as swords
    g = plate("metal2", [(-1.05, -1.2), (1.05, -1.2), (1.15, 1.6), (0.75, 2.3), (0, 3.15), (-0.75, 2.3), (-1.15, 1.6)], (0, 0, 0.30), (1, 0, 0), (0, 1, 0), 0.16, 0.08, edge="trim", edge_w=0.12, box=1.4) + plate("cloth", [(-0.7, -0.8), (0.7, -0.8), (0.75, 1.4), (0, 2.3), (-0.75, 1.4)], (0, 0, 0.16), (1, 0, 0), (0, 1, 0), 0.05, 0.04, box=0)
    for s in (1, -1):
        g = g + lathe("metal", [(-1.5, 0.16), (-1.2, 0.22), (2.2, 0.17), (2.4, 0.26), (2.55, 0.26)], n=7, at=(s * 1.2, 0, 0.32), box=0.7) + spike("trim", (s * 1.2, 2.5, 0.32), (s * 1.2, 3.5, 0.32), 0.18, n=6, box=0.2)
    back(m, g + gem("glow", (0, 2.45, 0.18), 0.34, 0.6, 0.2, n=6, box=0.1), 0.62, 0.0)
    helm = blob("metal", (0, 0.1, 0), (1.0, 1.08, 1.05), seg=(6, 10), k=2.8, box=1.0) + block("dark", (0, 0.12, -0.98), (1.2, 0.18, 0.2), 0.02, box=0) + eyes((0.32, 0.12, -1.04), 0.34, 0.14, 12, slot="glow", socket=None) + limb("trim", [(0, 1.1, -0.2), (0, 0.4, -1.04), (0, -0.85, -0.95)], [(0.09, 0.05)] * 3, n=4, box=0)
    onhead(m, helm)
    crown_(m, "trim", "glow", 8, 0.85, 0.55, style="gothic", w=0.2, lean=0.12)
    horns(m, [(0.8, 0.5, 0.0), (1.5, 0.85, 0.05), (1.8, 1.65, -0.05), (1.45, 2.45, -0.25)], 0.24, "metal2", rings=3)
    W.cape(m, "cloth", None, 1.3, 0.1, "trim")
    shoulders(m, pauldron("metal", "trim", 3, 1.25, 1, "trim"))
    W.gorget(m, "metal", "trim", h=0.4)
    kg = limb("key", [(0, -0.4, 0), (0, 3.0, 0)], 0.10, n=6, box=0.8) + ring("key", (0, -0.95, 0), 0.48, 0.11, n=12, axis=(0, 0, 1), box=0.4) + block("key", (0.36, 2.75, 0), (0.62, 0.22, 0.14), 0.03, box=0.3) + block("key", (0.46, 2.25, 0), (0.80, 0.26, 0.14), 0.03, box=0.3) + block("key", (0.70, 2.5, 0), (0.18, 0.62, 0.14), 0.02, box=0.1) + band("cloth", (0, 0.1, 0), 0.13, 0.13, 0.5, 0.03, n=6, box=0)
    hold(m, kg, 36)
    for s in (1, -1):
        w_ = A(m.F["wr"]) * A((s, 1, 1))
        m.add(armj(m) + ("R" if s > 0 else "L"), join([ring("metal", w_ + A((s * 0.12, -0.18 - 0.27 * i, 0.22)), 0.16, 0.05, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0) for i in range(5)]), gear=True)
    h, (w, d) = W.ribs_at(m, 0.02)
    m.add(trunk(m), ring("key", h + A((w + 0.1, -0.15, -0.1)), 0.26, 0.04, n=9, axis=(1, 0, 0.3)) + join([limb("key", [h + A((w + 0.12, -0.35, -0.25 + 0.14 * i)), h + A((w + 0.18, -0.95 - 0.12 * (i % 2), -0.32 + 0.2 * i))], 0.04, n=4, box=0) for i in range(4)]), gear=True)
    rage(m, "flame", back=None)
    back(m, join([X.fire((s * 1.2, 2.6, 0.32), 1.9, 0.42, 4) for s in (1, -1)]) + X.fire((0, 2.9, 0.3), 2.3, 0.5, 4) + X.cracks([[(-0.8, 1.9, 0.08), (-0.2, 1.1, 0.08), (-0.6, 0.6, 0.08), (-0.1, -0.4, 0.08)], [(0.6, 2.0, 0.08), (0.3, 1.0, 0.08), (0.75, 0.2, 0.08)]], 0.09), 0.62, 0.0, phase=2)
    return m


@design("tb_tomb")
def _(k):
    m = body(k, wrapc=(224, 206, 164), wrap2=(190, 168, 126), gold=(246, 196, 76), lapis=(44, 92, 170), glow=(255, 226, 130), red=(200, 70, 56), skinm=(112, 92, 72), sun=(255, 210, 90))
    m.glow |= {"sun"}
    drop(m)
    bare(m)
    pal(m, bone=(150, 124, 92))
    W.wrap(m, "wrapc", "wrap2")
    c, r, J = hr_(m)
    # the striped headcloth, a sun held between horns, a collar as wide as his shoulders, crook in hand
    g = blob("gold", (0, 0.30, 0.08), (1.10, 0.92, 1.12), seg=(5, 10), k=2.7, flat=-0.25, box=0.8)
    for s in (1, -1):
        g = g + plate("gold", [(0, 0), (0.55, 0.05), (0.85, -1.55), (0.15, -1.75)], (s * 0.62, 0.45, -0.35), (s, 0, 0.25), (0, 1, 0), 0.12, 0.04, box=0.5) + join([plate("lapis", [(0.02 + 0.03 * i, 0), (0.60 + 0.06 * i, 0.02), (0.61 + 0.06 * i, -0.12), (0.03 + 0.03 * i, -0.14)], (s * 0.62, 0.20 - 0.30 * i, -0.42), (s, 0, 0.25), (0, 1, 0), 0.05, 0.01, box=0) for i in range(5)])
    g = g + horn("gold", [(0, 0.75, -0.95), (0, 1.25, -1.15), (0, 1.55, -0.9)], 0.13, 0.05, n=5, mid=1, box=0.1) + limb("gold", [(0, -0.75, -0.95), (0, -1.65, -1.05)], [0.13, 0.10], n=6, box=0.2)
    onhead(m, g)
    onhead(m, blob("skinm", (0, -0.12, -0.12), (0.84, 0.86, 0.90), seg=(5, 9), box=0) + eyes((0.32, 0.05, -0.98), 0.34, 0.15, 6, slot="glow", socket="dark"))
    p = c + A((0, 2.35 * r, 0.1 * r))
    m.joint("Whirl1", J, p)
    m.add("Whirl1", lathe("sun", [(-0.08, 1.02 * r), (0.08, 1.02 * r)], n=18, R=rotm("x", 90), at=p, box=0.6) + ring("gold", p, 1.08 * r, 0.10 * r, n=18, axis=(0, 0, 1)) + join([spike("gold", p + A((sn(30 * i), cs(30 * i), 0)) * 1.12 * r, p + A((sn(30 * i), cs(30 * i), 0)) * (1.75 if i % 2 else 1.45) * r, 0.13 * r, n=4, flat=0.5, box=0) for i in range(12)]), gear=True)
    horns(m, [(0.35, 1.05, 0.0), (1.15, 1.45, 0.05), (1.45, 2.35, 0.1), (1.15, 3.3, 0.1)], 0.17, "gold")
    F = m.F
    b = W.ribs_at(m, 0.97)[0]
    for q, (s, r0, r1) in enumerate((("gold", 0.62, 0.40), ("lapis", 0.86, 0.60), ("red", 1.05, 0.84), ("gold", 1.22, 1.03))):
        m.add(trunk(m), band(s, b - A((0, 0.05 + 0.11 * q, 0)), F["tw"] * (0.30 + 0.13 * q), F["td"] * (0.42 + 0.14 * q), 0.13, 0.13, n=16, sq=0.1, box=0.3), gear=True)
    g = limb("gold", [(0, -1.8, 0), (0, 1.9, 0), (0.05, 2.45, 0), (0.45, 2.8, 0), (0.85, 2.5, 0), (0.8, 2.05, 0)], [0.09, 0.09, 0.09, 0.09, 0.08, 0.05], n=6, box=0.8) + join([band("lapis", (0, -1.3 + 0.55 * i, 0), 0.10, 0.10, 0.2, 0.02, n=6, sq=0, box=0) for i in range(6)])
    hold(m, g, 10)
    W.tassets(m, "gold", n=5, L=1.35, w=0.42, edge="lapis")
    for i in range(5):  # (loose ends of the wrapping)
        s = 1 if i % 2 else -1
        q = W.rear(m, 0.85 - 0.16 * i, s * 0.6, 0.0)
        m.add(trunk(m), limb("wrapc", [q, q + A((s * 0.35, -0.35, 0.55)), q + A((s * 0.25, -0.95, 1.05)), q + A((s * 0.55, -1.5, 1.2))], [(0.13, 0.03)] * 3 + [(0.05, 0.02)], n=4, sq=0, ref=(1, 0, 0), box=0.1), gear=True)
    m.add("Whirl1", join([X.fire(p + A((sn(45 * i) * 1.1 * r, cs(45 * i) * 1.1 * r, 0)), 1.1 * r, 0.32 * r, 2, seed=i) for i in range(8)]) + ring("sun", p, 1.5 * r, 0.10 * r, n=18, axis=(0, 0, 1)), phase=2, gear=True)
    rage(m, "sun", back="fire", L=1.6, n=7, w=0.36)
    return m


@design("tb_toybox")
def _(k):
    m = body(k, stone=(206, 176, 120), mud=(206, 176, 120), tin=(196, 200, 214), red=(206, 58, 56), blue=(60, 92, 176), trim=(248, 206, 90), white=(248, 242, 230), glow=(255, 246, 160), wood=(176, 122, 74), stitch=(96, 62, 44), cheek=(240, 130, 120))
    c, r, J = hr_(m)
    t = trunk(m)
    m.pieces = [p for p in m.pieces if not p[4]]
    lo, hi = box(m, t)
    # a toy soldier the size of a house: shako, buttons, drum-tin body, and the key that turns in its back
    m.pieces = [p for p in m.pieces if p[0] not in (t, J)]
    H_ = hi[1] - lo[1]
    R_ = (hi[0] - lo[0]) * 0.40
    m.add(t, lathe("red", [(lo[1] + 0.05, R_ * 0.92), (lo[1] + H_ * 0.45, R_ * 1.02), (hi[1] - 0.05, R_ * 0.94)], n=14, box=1.8) + band("trim", (0, lo[1] + 0.18, 0), R_ * 0.98, R_ * 0.98, 0.32, 0.08, n=14, sq=0, box=0.2) + band("trim", (0, hi[1] - 0.22, 0), R_ * 0.98, R_ * 0.98, 0.30, 0.08, n=14, sq=0, box=0) + band("blue", (0, lo[1] + H_ * 0.47, 0), R_ * 1.03, R_ * 1.03, 0.26, 0.05, n=14, sq=0, box=0))
    for s in (1, -1):
        m.add(t, limb("white", [(s * R_ * 0.72, hi[1] - 0.25, -R_ * 0.66), (0, lo[1] + H_ * 0.5, -R_ * 1.06), (-s * R_ * 0.70, lo[1] + 0.35, -R_ * 0.68)], (0.17, 0.06), n=4, sq=0.3, box=0), gear=True)
        for i in range(4):
            y = lo[1] + H_ * (0.25 + 0.17 * i)
            m.add(t, blob("trim", (s * R_ * 0.30, y, -R_ * 1.02), (0.13, 0.13, 0.07), seg=(3, 7), box=0), gear=True)
    h = A((0, hi[1] + r * 0.85, -0.02))
    q = 1.35 * r
    m.add(J, blob("white", h, (q, q * 0.95, q), seg=(6, 10), k=2.3, box=1.3) + lathe("blue", [(0.55 * q, q * 1.02), (0.75 * q, q * 0.98), (2.05 * q, q * 1.12), (2.15 * q, q * 1.0)], n=12, at=h, box=1.2) + band("trim", h + A((0, 0.72 * q, 0)), q * 1.03, q * 1.03, 0.22 * q, 0.05, n=12, sq=0, box=0) + lathe("dark", [(0.52 * q, q * 1.0), (0.56 * q, q * 1.45)], n=12, sq=0, at=h + A((0, 0, -0.25 * q)), box=0.2) + gem("trim", h + A((0, 1.35 * q, -1.12 * q)), 0.42 * q, 0.65 * q, 0.14, n=6, box=0.1) + tuft("red", h + A((0, 2.05 * q, -0.5 * q)), (0, 1, 0), 1.25 * q, 0.55 * q, 0, thick=1))
    for s in (1, -1):
        e = h + A((s * 0.40 * q, 0.10 * q, -0.93 * q))
        m.add(J, lathe("dark", [(0, 0.24 * q), (0.08, 0.24 * q)], n=10, R=rotm("x", -90), at=e, box=0.1) + lathe("trim", [(0.06, 0.18 * q), (0.12, 0.16 * q)], n=10, R=rotm("x", -90), at=e, box=0) + join([blob("glow", e + A((sn(90 * u + 45) * 0.075 * q, cs(90 * u + 45) * 0.075 * q, -0.14)), 0.035 * q, seg=(3, 5), box=0) for u in range(4)]) + blob("cheek", h + A((s * 0.62 * q, -0.28 * q, -0.76 * q)), (0.17 * q, 0.13 * q, 0.05 * q), seg=(3, 7), box=0) + limb("dark", [h + A((s * 0.05 * q, -0.35 * q, -0.97 * q)), h + A((s * 0.28 * q, -0.42 * q, -0.93 * q)), h + A((s * 0.42 * q, -0.28 * q, -0.90 * q))], [0.05 * q, 0.06 * q, 0.02], n=4, box=0))
    j = h + A((0, -0.55 * q, -0.1 * q))
    if "Jaw" not in m.joints:
        m.joint("Jaw", J, j)
    m.add("Jaw", block("white", h + A((0, -0.72 * q, -0.55 * q)), (0.62 * q, 0.34 * q, 0.62 * q), 0.05, box=0.3) + teeth("tin", [h + A((-0.26 * q, -0.55 * q, -0.88 * q)), h + A((0.26 * q, -0.55 * q, -0.88 * q))], (0, 1, 0), 0.14 * q, 0.07 * q, 4))
    p = A((0, lo[1] + H_ * 0.6, hi[2] if hi[2] > R_ else R_ * 0.95))
    m.joint("Whirl1", t, p)
    m.add("Whirl1", limb("tin", [p - A((0, 0, 0.2)), p + A((0, 0, 0.9))], 0.14, n=7, box=0.3) + ring("tin", p + A((0.62, 0, 1.15)), 0.52, 0.16, n=12, axis=(0, 0, 1), box=0.6) + ring("tin", p + A((-0.62, 0, 1.15)), 0.52, 0.16, n=12, axis=(0, 0, 1), box=0.6) + block("tin", p + A((0, 0, 1.1)), (0.5, 0.4, 0.3), 0.05, box=0.2), gear=True)
    shoulders(m, lambda r_: lathe("trim", [(0.15 * r_, 1.15 * r_), (0.45 * r_, 0.95 * r_), (0.62 * r_, 0.3 * r_)], n=11, at=(0.1, 0.1, 0), R=euler(z=-12), box=0.6) + join([limb("trim", [(0.1 + sn(30 * i) * 1.05 * r_, 0.2 * r_, cs(30 * i) * 1.05 * r_), (0.1 + sn(30 * i) * 1.15 * r_, -0.35 * r_, cs(30 * i) * 1.15 * r_)], 0.07 * r_, n=4, box=0) for i in range(12)]))
    # (hurt: seams split, springs and stuffing stand out, the plume is gone)
    for i, (x, y, a) in enumerate(((0.5, 0.75, 30), (-0.6, 0.55, -40), (0.2, 0.3, 10), (-0.2, 0.9, -15))):
        b = A((x * R_, lo[1] + H_ * y, -R_ * 0.95))
        P = [b + A((sn(70 * u) * 0.22 + sn(a) * 0.12 * u, cs(70 * u) * 0.22 + 0.05 * u, -0.10 * u)) for u in range(16)]
        m.add(t, limb("glow", P, 0.05, n=4, sq=0, box=0.05), phase=2, gear=True)
    erupt(m, t, "white", 9, 0.9, 0.5, "tuft", lambda p_, d_: 0.6, 4)
    cracks(m, t, "glow", 6, 1.5, 0.11, FRONT, 5)
    m.add(J, limb("glow", [h + A((0.3 * q, 1.9 * q, -0.9 * q)), h + A((0.05 * q, 1.2 * q, -1.12 * q)), h + A((0.35 * q, 0.6 * q, -1.05 * q)), h + A((0.1 * q, -0.1 * q, -1.02 * q))], [0.09 * q, 0.08 * q, 0.07 * q, 0.03], n=4, sq=0, box=0), phase=2, gear=True)
    return m


@design("tb_warcamp")
def _(k):
    m = body(k, metal=(104, 104, 112), metal2=(70, 68, 78), cloth=(156, 36, 36), cloth2=(96, 26, 32), trim=(214, 158, 84), bone=(236, 224, 196), wood=(112, 80, 54), glow=(255, 130, 70), fur=(80, 62, 52), edge=(200, 204, 214))
    drop(m)
    broad(m, 1.15)
    bare(m, "Head")
    # iron from the neck to the knees, a jaw of iron too; a banner that says who is coming; a door for a cleaver
    onhead(m, blob("metal", (0, 0.36, 0.05), (1.08, 0.86, 1.10), seg=(5, 10), k=2.7, flat=-0.15, box=1.0) + limb("metal2", [(0, 1.22, 0.9), (0, 1.35, -0.1), (0, 0.55, -1.12), (0, -0.1, -1.16)], [(0.12, 0.10)] * 4, n=4, mid=1, box=0) + block("metal", (0, -0.62, -0.55), (1.5, 0.55, 1.2), 0.08, box=0.6) + join([spike("metal2", (-0.55 + 0.22 * i, -0.40, -1.12), (-0.55 + 0.22 * i, 0.05, -1.22), 0.10, n=4, box=0) for i in range(6)]))
    horns(m, [(0.9, 0.55, 0.0), (1.75, 0.45, -0.1), (2.35, 1.05, -0.35), (2.45, 1.95, -0.75)], 0.32, "bone", rings=4, until=2)
    c, r, J = hr_(m)
    m.add(J, horn("bone", [c + A(p) * r for p in ((0.9, 0.55, 0.0), (1.75, 0.45, -0.1), (2.35, 1.05, -0.35), (2.45, 1.95, -0.75))], 0.32 * r, 0.02, n=6, mid=1, rings=4, box=0.5) + limb("bone", [c + A((-0.9, 0.55, 0)) * r, c + A((-1.5, 0.48, -0.05)) * r], [0.32 * r, 0.27 * r], n=6, box=0.2) + spike("bone", c + A((-1.45, 0.48, -0.05)) * r, c + A((-1.8, 0.62, -0.12)) * r, 0.24 * r, n=5, box=0), phase=2, gear=True)
    shoulders(m, pauldron("metal", "trim", 3, 1.4, 3, "bone"))
    W.breast(m, "metal", "trim")
    W.tassets(m, "metal", n=7, L=1.0, w=0.5, edge="trim")
    W.collar(m, "fur", n=15, L=0.8, w=0.5, rows=2, spread=0.8, k=1.3)
    g = limb("wood", [(0, -1.2, 0), (0, 0.8, 0)], 0.11, n=6) + plate("metal", [(-0.35, 0.7), (0.55, 0.7), (0.95, 1.6), (0.95, 3.3), (0.35, 3.7), (-0.35, 3.2)], (0, 0, 0), (0, 0, -1), (0, 1, 0), 0.10, 0.07, edge="edge", edge_w=0.12, box=1.6) + join([lathe("dark", [(-0.13, 0.13), (0.13, 0.13)], n=8, R=rotm("z", 90), at=(0, 1.5 + 0.7 * i, 0.12), box=0) for i in range(3)]) + limb("cloth", [(0, 0.55, 0), (0.3, 0.1, 0.35), (0.25, -0.65, 0.55)], [(0.12, 0.03), (0.16, 0.03), (0.04, 0.02)], n=4, sq=0, box=0)
    hold(m, g, 40)
    back(m, X.banner(4.4, 1.6, 2.1, "cloth", "wood", "bone", "bone", "trim").move(0.55, -0.4, 0.2), 0.6, 0.05)
    back(m, X.banner(3.6, 1.1, 1.5, "cloth2", "wood", "bone", None, "trim").turn(euler(z=16)).move(-0.65, -0.4, 0.25) if True else G(), 0.6, 0.05)
    W.trophies(m, 3)
    rage(m, "flame", back="fire", L=1.7, n=7, w=0.4)
    shoulders(m, lambda r_: X.fire((0.2 * r_, 0.6 * r_, 0), 1.9 * r_, 0.5 * r_, 4), phase=2)
    return m

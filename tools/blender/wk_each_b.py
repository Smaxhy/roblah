"""WEAPON KIT, THE B WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403
from wk_each_a import open_book, pk
from weapons_kit import petal


def flake(r, w_=0.03, t=0.03, k=0.55):
    """a snowflake lying in the Y-Z plane"""
    g = Geo()
    for i in range(6):
        a = box(t, r, w_).move(y=r / 2)
        for s in (1, -1):
            a += box(t * 0.9, r * 0.4, w_ * 0.85).move(y=r * 0.2).rot("x", 52 * s).move(y=r * k)
        g += a.rot("x", 60 * i)
    return g


# ── blades ────────────────────────────────────────────────────────────────────
@w("frostbite_saber", "sword", 4)
def _(d):  # frost creeping up a sabre: the edge clean, the back grown over in crystals
    HI(d, pom="drop")
    PL(d, "trim", ST(C((0.6, -0.1), (0.5, -0.42), (0.1, -0.5), (-0.4, -0.22)), [0.05, 0.08, 0.08, 0.05]), 0.02, 0.05, 0.02)
    BX(d, "trim", (0.18, 0.12, 0.5), (0, 0.58, 0.0), 0.03)
    BL(d, [(0.64, -0.12), (1.6, -0.2), (2.6, -0.12), (3.4, 0.24), (2.9, 0.18), (2.0, 0.08), (0.64, 0.1)], 0.055, 0.07)
    for i, (y, z, h, a) in enumerate(((0.95, 0.08, 0.3, 40), (1.2, 0.09, 0.42, 28), (1.5, 0.08, 0.32, 46), (1.8, 0.1, 0.46, 30), (2.1, 0.12, 0.28, 50), (2.36, 0.15, 0.34, 34))):
        d.add("trim" if i % 2 else "blade", gem(0.09, h, 0.13, 4, low=0.25).move(y=h * 0.3).rot("x", a).move(0, y, z), wear=0.011)
    LN(d, C((0.8, -0.03), (1.7, -0.08), (2.6, 0.0)), x=0.056, w=0.03)
    d.info["oneEdge"] = True
    points(d, 0.9, 3.4, -0.1, 0.24)


@w("frostbound_pair", "twinswords", 4)
def _(d):  # two halves of one sheet of ice: broken straight across, the break still fits
    HI(d, r=0.078, pom="block")
    GD(d, [(0.48, 0), (0.46, 0.34), (0.58, 0.42), (0.64, 0.2), (0.66, 0)])
    BL(d, [(0.62, -0.17), (1.3, -0.2), (2.6, -0.2), (3.05, -0.12), (2.88, -0.02), (2.95, 0.06), (2.55, 0.12), (2.62, 0.2), (2.0, 0.17), (1.92, 0.1), (1.4, 0.14), (0.62, 0.13)], 0.06, 0.07)
    LN(d, [(0.8, -0.04), (1.3, 0.0), (1.6, -0.08), (2.2, -0.02), (2.7, -0.1)], [(1.6, -0.08), (1.85, 0.06)], x=0.06, w=0.024)
    points(d, 0.9, 3.05)


@w("moonlit_katana", "katana", 4)
def _(d):  # the hamon is a row of clouds, the guard a moon behind reeds
    HI(d, 0.56, 0.08, pom="moon")
    d.add("trim", FP(NG(16, 0.32), 0.045, 0.03, 0.03, [NG(12, 0.13, 0.06, 0.14), NG(12, 0.09, -0.08, -0.17)]).rot("z", 90).move(y=0.6), wear={"w": 0.011})
    n = 10
    B = [(0.66 + 3.1 * i / n, 0.04 + 0.4 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.12) for y, z in B[:-1]] + [(3.86, 0.46)] + [(y, z + 0.1) for y, z in B[:-1]][::-1], 0.048, 0.06)
    hm = []
    for i in range(1, n):
        y, z = B[i]
        hm += [(y, z - 0.07), (y + 0.1, z - 0.01), (y + 0.2, z - 0.05)]
    LN(d, hm, x=0.047, w=0.024)
    p = FL(d, "RingPivot", (0, 1.4, 0.1), spin=(0, 40, 0), bob=0.05, period=3.4)
    RG(d, 0.3, 0.045, 0.018, 0, 230, 1.4, taper=True, pivot=p)
    points(d, 0.9, 3.86, -0.08, 0.46)


@w("jr_houseguard_katana", "katana", 4)
def _(d):  # an heirloom: broad old blade, a square new guard, ribbons of five generations' colours
    HI(d, 0.58, 0.085, pom="ring")
    BX(d, "trim", (0.4, 0.07, 0.56), (0, 0.6, 0), 0.03)
    BX(d, "cap", (0.14, 0.24, 0.3), (0, 0.76, 0.0), 0.02)
    n = 9
    B = [(0.8 + 2.9 * i / n, 0.02 + 0.3 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.15) for y, z in B[:-1]] + [(3.62, 0.16), (3.8, 0.42)] + [(y, z + 0.12) for y, z in B[:-1]][::-1], 0.055, 0.075)
    PL(d, "dark", ST([(y, z + 0.05) for y, z in B[1:7]], 0.028), 0.008, 0.058, 0.05, wear=False)
    d.pivot("Tassel", (0, -0.6, 0), sway=(11, 0, 7), period=2.4)
    for i, (c, L) in enumerate((((176, 50, 60), 0.7), ((60, 96, 170), 0.6), ((220, 180, 90), 0.5), ((240, 240, 236), 0.42))):
        d.col("rib%d" % i, c)
        d.add("rib%d" % i, FP(ST(C((-0.62, 0.02 * i), (-0.62 - L * 0.5, 0.1 + 0.1 * i), (-0.62 - L, 0.04 + 0.13 * i)), [0.035, 0.04, 0.03]), 0.012, 0.01, 0.008).move(x=0.02 * i - 0.03), pivot="Tassel")
    LN(d, [(1.0, 0.0), (1.0, 0.09), (1.12, 0.05), (1.12, -0.05)], x=0.06, w=0.02, g="trim")
    points(d, 1.0, 3.8, -0.1, 0.4)


@w("emberwake_odachi", "odachi", 4)
def _(d):  # the blade trailing sparks: a comb of burning streaks off its back
    G = 0.95
    HI(d, G, 0.1, pom="crown")
    d.add("trim", FP([(0.3, 0.0), (0.1, 0.12), (0.0, 0.36), (-0.12, 0.1), (-0.3, 0.0), (-0.12, -0.1), (0.0, -0.36), (0.1, -0.12)], 0.05, 0.03, 0.03).rot("z", 90).move(y=1.0), wear=0.012)
    n = 9
    B = [(1.06 + 4.1 * i / n, 0.02 + 0.62 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.13) for y, z in B[:-1]] + [(5.3, 0.7)] + [(y, z + 0.1) for y, z in B[:-1]][::-1], 0.055, 0.065)
    for i in range(2, 9):
        y, z = B[i]
        L = 0.3 + 0.07 * i
        PL(d, "glow", ST(C((y + 0.1, z + 0.08), (y - 0.1, z + 0.17), (y - 0.1 - L, z + 0.1 + 0.05 * (i % 2))), [0.0, 0.05, 0.045, 0.02, 0.0]), 0.01, 0.022, 0.012, wear=False)
    LN(d, [(y, z - 0.01) for y, z in B[1:-1]], x=0.055, w=0.024)
    tassel(d, -G - 0.06, -0.12, 0.5, 5)
    d.info["hand"] = 0.4
    points(d, 1.6, 5.3, -0.1, 0.7)


@w("ogre_greatsword", "greatsword", 4)
def _(d):  # ogre's work: a girder with teeth hammered into it, wrapped in rag and rivets
    G = 0.8
    HI(d, G, 0.115, pom="block")
    BX(d, "trim", (0.34, 0.22, 1.0), (0, 0.9, 0.04), 0.05)
    BL(d, [(1.0, -0.34), (1.5, -0.36), (1.62, -0.52), (1.9, -0.36), (2.3, -0.4), (2.42, -0.58), (2.7, -0.4), (3.1, -0.42), (3.24, -0.62), (3.5, -0.44), (4.3, -0.5), (4.36, 0.1), (4.1, 0.34), (2.8, 0.36), (2.7, 0.24), (2.5, 0.36), (1.0, 0.32)], 0.13, 0.09, 0.03)
    for y, z in ((1.2, 0.0), (1.2, 0.22), (2.0, 0.1), (2.9, -0.1), (3.7, 0.16), (3.9, -0.3)):
        d.add("trim", ico(0.07, 0).move(0.13, y, z) + ico(0.07, 0).move(-0.13, y, z))
    for y in (1.5, 1.62, 1.74):
        BX(d, "grip", (0.3, 0.1, 0.8), (0, y, -0.02), 0.03, rot=(("x", 6),))
    LN(d, [(2.2, 0.2), (2.6, 0.06), (2.8, 0.16), (3.4, -0.02)], [(2.6, 0.06), (2.7, -0.18)], x=0.13, w=0.036)
    points(d, 1.5, 4.36, -0.4, -0.3)
    d.point("OffGrip", (0, -0.55, 0))


@w("naga_needle", "rapier", 4)
def _(d):  # a spine: vertebrae shrinking to a needle, little ribs for a guard
    HI(d, r=0.072, pom="drop")
    y = 0.6
    d.add("blade", lathe([(0.5, 0.07), (3.86, 0.004)], 5), wear=None)
    for i in range(13):
        k = 1 - i / 15
        LA(d, "blade" if i % 2 == 0 else "trim", [(y - 0.07 * k, 0.05 * k), (y, 0.115 * k), (y + 0.07 * k, 0.05 * k)], 6, wear=False)
        SP(d, "blade", [(y, 0.08 * k), (y + 0.08, 0.2 * k), (y + 0.2, 0.22 * k)], 0.09 * k, 0.06 * k, wear=False)
        y += 0.22 * (0.65 + 0.35 * k)
    for s in (1, -1):
        for i, L in enumerate((0.5, 0.4, 0.28)):
            TB(d, "trim", C((0.62 - 0.03 * i, 0.06 * s), (0.6 - 0.16 * i, L * s), (0.2 - 0.12 * i, L * 0.9 * s)), [0.04, 0.036, 0.03, 0.022, 0.008], 4)
    GM(d, 0.62, 0, 0.07, 0.11, 1.0)
    points(d, 1.0, 3.86)


@w("glass_thorn_rapier", "rapier", 4)
def _(d):  # a rose's cane in green glass, thorned all the way up, leaves for a guard
    HI(d, r=0.07, pom="ball")
    P = C((0.5, 0.0), (1.2, 0.05), (2.0, -0.04), (2.9, 0.03), (3.8, 0.0), n=2)
    TB(d, "blade", P, [0.085 - 0.0095 * i for i in range(len(P))], 5)
    for i in range(9):
        y = 0.95 + 0.27 * i
        z = float(np.interp(y, [a for a, b in P], [b for a, b in P]))
        k = 1 - i * 0.07
        d.add("trim", HN([(0.04 * k, y), (0.13 * k, y + 0.05), (0.2 * k, y - 0.06 * k)], 0.12 * k, 0.07 * k).rot("y", 137 * i).move(z=z))
    for a in (0, 120, 240):
        lf, _ = petal([(0.05, 0.56), (0.2, 0.62), (0.4, 0.56), (0.56, 0.38)], [0.05, 0.2, 0.18, 0.005], cup=0.2, thick=0.014)
        d.add("blade", lf.rot("y", a + 90), wear=wearing(4))
        TB(d, "trim", [(0.06 * math.cos(math.radians(a)), 0.5, 0.06 * math.sin(math.radians(a))), (0.3 * math.cos(math.radians(a + 30)), 0.3, 0.3 * math.sin(math.radians(a + 30))), (0.24 * math.cos(math.radians(a + 60)), -0.1, 0.24 * math.sin(math.radians(a + 60))), (0.1 * math.cos(math.radians(a + 80)), -0.4, 0.1 * math.sin(math.radians(a + 80)))], [0.026, 0.026, 0.022, 0.012], 4)
    d.add("glow", ico(0.1, 1).move(y=0.62))
    points(d, 1.0, 3.8)


@w("ember_karambits", "karambit", 4)
def _(d):  # a tongue of flame, curling
    HI(d, 0.5, 0.076, pom=False)
    RG(d, 0.15, 0.07, 0.06, y=-0.66, axis="x", n=8)
    BX(d, "trim", (0.16, 0.12, 0.3), (0, 0.54, 0), 0.03)
    BL(d, [(0.58, 0.16), (0.9, 0.26), (1.1, 0.42), (1.12, 0.2), (1.36, 0.22), (1.6, 0.36), (1.52, 0.04), (1.62, -0.2), (1.44, -0.62), (1.38, -0.3), (1.2, -0.12), (0.9, -0.08), (0.58, -0.12)], 0.05, 0.06)
    PL(d, "glow", [(1.62, -0.2), (1.45, -0.63), (1.38, -0.3), (1.2, -0.12), (0.9, -0.08), (0.92, -0.03), (1.24, -0.06), (1.44, -0.24)], 0.01, 0.03, 0.016, wear=False)
    LN(d, C((0.66, 0.02), (1.0, 0.1), (1.3, 0.06), (1.46, -0.08)), x=0.05, w=0.032)
    d.info["oneEdge"] = True
    points(d, 0.8, 1.5, -0.1, -0.6)


@w("shade_kunai", "kunai", 4)
def _(d):  # a bat folded shut: ragged wings down both sides of the point
    HI(d, r=0.07, pom=False)
    RG(d, 0.14, 0.05, 0.05, y=-0.66, axis="x", n=6)
    BL(d, S((0.52, 0.08), (0.62, 0.34), (0.56, 0.5), (0.86, 0.42), (0.84, 0.3), (1.06, 0.34), (1.02, 0.2), (1.24, 0.22), (1.3, 0.12), (1.9, 0.0)), 0.045, 0.05)
    LN(d, [(0.62, 0.1), (0.7, 0.36)], [(0.7, 0.08), (0.94, 0.26)], [(0.62, -0.1), (0.7, -0.36)], [(0.7, -0.08), (0.94, -0.26)], x=0.045, w=0.022, g="trim")
    for s in (1, -1):
        LN(d, [(1.2, 0.03 * s), (1.32, 0.09 * s), (1.4, 0.02 * s)], x=0.046, w=0.03)
        SP(d, "blade", [(1.3, 0.08 * s), (1.46, 0.14 * s), (1.6, 0.12 * s)], 0.1, 0.05, wear=False)
    p = FL(d, "Shards", (0, 0.6, 0), sway=(0, 0, 6), bob=0.05, period=2.4)
    for y, z in ((0.36, 0.5), (0.24, -0.46), (0.44, -0.66)):
        d.add("glow", FP([(0.0, 0.0), (0.05, 0.07), (0.02, 0.12), (-0.02, 0.05), (0.02, -0.05), (0.05, -0.12), (0.06, -0.06)][:3] + [(-0.03, 0.03)], 0.01, 0.01, 0.006).move(y=y, z=z), pivot=p)
    points(d, 0.8, 1.9)


@w("rimehook_sickles", "sickles", 4)
def _(d):  # a hook hung with icicles, longest in the middle
    HI(d, r=0.076, pom="ring")
    LA(d, "trim", [(0.48, 0.1), (0.54, 0.15), (0.62, 0.1)], 6)
    H_ = C((0.56, 0.02), (1.0, 0.14), (1.46, 0.02), (1.66, -0.4), (1.5, -0.86), (1.16, -1.1), n=2)
    BL(d, ST(H_, [0.08, 0.11, 0.13, 0.14, 0.14, 0.12, 0.08, 0.0]), 0.05, 0.06)
    for y, z, h in ((1.4, -0.16, 0.3), (1.5, -0.34, 0.46), (1.46, -0.54, 0.56), (1.36, -0.74, 0.36), (1.22, -0.92, 0.22)):
        d.add("trim", gem(0.09, h, 0.1, 5, low=0.86).move(0, y - h * 0.42, z), wear=0.01)
    LN(d, H_[1:-2], x=0.05, w=0.028)
    d.info["oneEdge"] = True
    points(d, 0.9, 1.16, -0.1, -1.1)


@w("chain_blade", "chainblade", 4)
def _(d):  # honest work: a dagger head, a run of plain steel links, a handle
    HI(d, r=0.08, pom="ring")
    BX(d, "trim", (0.18, 0.16, 0.42), (0, 0.58, 0), 0.04)
    y = 0.64
    for i in range(5):
        q = FP([(0.0, -0.08), (0.1, -0.14), (0.3, -0.1), (0.36, 0.0), (0.3, 0.1), (0.1, 0.14), (0.0, 0.08)], 0.06, 0.03, 0.015, [[(0.08, -0.05), (0.24, -0.04), (0.24, 0.04), (0.08, 0.05)]])
        d.add("blade", q.move(y=y, z=0.07 * (1 if i % 2 else -1)), wear=wearing(4))
        y += 0.32
        d.add("trim", ico(0.05, 0).move(0.03, y - 0.02, 0.0) + ico(0.05, 0).move(-0.03, y - 0.02, 0.0))
    BL(d, S((y - 0.06, 0.08), (y + 0.02, 0.26), (y + 0.16, 0.18), (y + 0.8, 0.0)), 0.06, 0.08)
    LN(d, [(y + 0.1, 0), (y + 0.5, 0)], w=0.034)
    points(d, 1.0, y + 0.8)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("lightning_pike", "spear", 4)
def _(d):  # a rod wound with wire, a point like a struck spark
    top = PO(d, 1.75, 2.9)
    for i in range(5):
        LA(d, "trim", [(1.9 + 0.2 * i - 0.05, 0.1), (1.9 + 0.2 * i, 0.15), (1.9 + 0.2 * i + 0.05, 0.1)], 8, wear=False)
    TB(d, "glow", [(0.13 * math.cos(u * 25), 1.86 + 0.9 * u, 0.13 * math.sin(u * 25)) for u in [i / 24 for i in range(25)]], 0.018, 3)
    BL(d, [(top - 0.04, 0.08), (top + 0.1, 0.26), (top + 0.2, 0.1), (top + 0.52, 0.2), (top + 0.5, 0.08), (top + 1.35, 0.0), (top + 0.66, -0.1), (top + 0.7, -0.24), (top + 0.34, -0.12), (top + 0.26, -0.3), (top - 0.04, -0.08)], 0.06, 0.06)
    LN(d, [(top + 0.05, 0.0), (top + 0.4, 0.03), (top + 0.5, -0.04), (top + 1.0, 0.0)], w=0.03)
    points(d, top + 0.2, top + 1.35)


@w("naga_fork", "trident", 4)
def _(d):  # three heads of one serpent, necks crossed
    top = PO(d, 1.75, 2.55)
    LA(d, "trim", [(top - 0.3, 0.09), (top - 0.16, 0.18), (top, 0.13), (top + 0.1, 0.16)], 8)
    for s, h, z in ((0, 1.35, 0.0), (1, 0.95, 0.52), (-1, 0.95, 0.52)):
        P = C((top, 0.0), (top + 0.24, (0.2 if s else 0.07) * (-s if s else 1)), (top + 0.55, 0.28 * s - (0.06 if not s else 0)), (top + h, z * s), n=2)
        d.add("blade", tube([(0.05 * s, a, b) for a, b in P], [0.09, 0.085, 0.08, 0.075, 0.07, 0.07, 0.08], 6), wear=None)
        e = P[-1]
        hd = FP([(-0.06, 0.08), (-0.06, -0.08), (0.1, -0.15), (0.24, -0.1), (0.5, -0.03), (0.28, 0.0), (0.5, 0.03), (0.24, 0.1), (0.1, 0.15)], 0.08, 0.04, 0.02)
        d.add("trim", hd.rot("x", 14 * s).move(0.05 * s, e[0], e[1]), wear=0.011)
        d.add("glow", (ico(0.032, 0).move(0.075, 0.12, 0.07) + ico(0.032, 0).move(0.075, 0.12, -0.07) + ico(0.032, 0).move(-0.075, 0.12, 0.07) + ico(0.032, 0).move(-0.075, 0.12, -0.07)).rot("x", 14 * s).move(0.05 * s, e[0], e[1]))
    points(d, top + 0.3, top + 1.85)


@w("frostmoon_glaive", "glaive", 4)
def _(d):  # a thin old moon set on its back, snow in its lap
    top = PO(d, 1.75, 2.7)
    LA(d, "trim", [(top - 0.1, 0.09), (top, 0.16), (top + 0.14, 0.12)], 6)
    c = (top + 0.62, -0.28)
    BL(d, ST([(c[0] + 0.86 * math.cos(math.radians(a)), c[1] - 0.72 * math.sin(math.radians(a))) for a in range(-38, 222, 20)], [0, 0.06, 0.1, 0.14, 0.17, 0.19, 0.2, 0.2, 0.18, 0.15, 0.11, 0.07, 0.03, 0]), 0.055, 0.08)
    SP(d, "trim", [(top + 0.1, 0.06), (top + 0.5, 0.2), (top + 1.0, 0.12)], 0.2, 0.1)
    d.add("trim", flake(0.3, 0.035).move(0, c[0] + 0.02, c[1] - 0.05))
    d.add("glow", FP(NG(6, 0.08), 0.045, 0.02, 0.02).move(0, c[0] + 0.02, c[1] - 0.05))
    TB(d, "trim", [(top + 0.16, 0.0), (c[0] - 0.26, c[1] - 0.05)], 0.04, 5)
    points(d, top + 0.3, top + 1.4, -0.9, -0.2)


@w("jr_bannerfall_glaive", "glaive", 4)
def _(d):  # the banner still on it, torn; a plain hard blade welded where the finial was
    top = PO(d, 1.75, 2.9)
    BX(d, "trim", (0.2, 0.22, 0.24), (0, top + 0.02, 0), 0.04)
    BL(d, [(top + 0.1, 0.12), (top + 0.1, -0.16), (top + 0.5, -0.3), (top + 1.1, -0.28), (top + 1.6, 0.04), (top + 1.2, 0.08), (top + 0.9, 0.18), (top + 0.6, 0.1)], 0.06, 0.08)
    LN(d, [(top + 0.2, -0.02), (top + 1.2, -0.06)], w=0.03)
    TB(d, "trim", [(top - 0.14, -0.7), (top - 0.14, 0.12)], 0.04, 6)
    d.add("trim", ico(0.075, 0).move(0, top - 0.14, -0.74))
    p = FL(d, "Tassel", (0, top - 0.16, -0.3), sway=(5, 0, 3), period=2.8)
    d.col("flag", (170, 40, 44))
    PL(d, "flag", [(top - 0.16, -0.66), (top - 0.16, -0.06), (top - 0.9, -0.08), (top - 1.3, -0.14), (top - 1.1, -0.26), (top - 1.5, -0.34), (top - 1.16, -0.42), (top - 1.34, -0.54), (top - 0.8, -0.64)], 0.01, 0.014, 0.012, wear=False, pivot=p)
    PL(d, "trim", [(top - 0.4, -0.36), (top - 0.56, -0.2), (top - 0.86, -0.36), (top - 0.56, -0.52)], 0.015, 0.024, 0.018, wear=False, pivot=p)
    IN(d, NG(6, 0.08, top - 0.6, -0.36), 0.025, "glow", 0.006, pivot=p)
    points(d, top + 0.3, top + 1.6, -0.2, 0)


@w("reaper_crescent", "scythe", 4)
def _(d):  # a full half-moon of a blade on a crooked ash pole
    top = 2.7
    TB(d, "wood", C((-1.85, 0.0), (-0.9, 0.05), (0.0, 0.0), (1.2, 0.0), (2.0, 0.08), (top + 0.2, -0.02)), [0.075] + [0.085] * 9 + [0.07], 7)
    d.add("grip", grip(1.2, 0.098, 7, 8, y0=-0.55, cross=False))
    LA(d, "cap", [(-2.2, 0.004), (-1.95, 0.1), (-1.8, 0.1)], 6)
    d.point("OffGrip", (0, 1.4, 0))
    y = top
    o = crescent_blade(y - 0.85, -0.34, 1.12, 0.34, 72, 236, 13)
    BL(d, [(a, b * 1.0) for a, b in ST([(y - 0.74 + 0.96 * math.cos(math.radians(a)), -0.42 + 1.12 * math.sin(math.radians(a))) for a in range(34, -132, -15)], [0.04, 0.12, 0.17, 0.2, 0.21, 0.21, 0.2, 0.18, 0.15, 0.11, 0.06, 0.0])], 0.055, 0.09)
    LN(d, [(y - 0.74 + 1.0 * math.cos(math.radians(a)), -0.42 + 1.16 * math.sin(math.radians(a))) for a in range(0, -112, -14)], x=0.055, w=0.03)
    for yy in (0.1, -0.12):
        LA(d, "trim", [(y + yy - 0.05, 0.1), (y + yy, 0.14), (y + yy + 0.05, 0.1)], 6)
    p = FL(d, "Tassel", (0, y - 0.2, 0.12), sway=(12, 0, 8), period=2.2)
    for z, L in ((0.14, 0.7), (0.2, 0.5)):
        PL(d, "dark", ST(C((y - 0.2, z), (y - 0.2 - L * 0.5, z + 0.12), (y - 0.2 - L, z + 0.04)), [0.04, 0.06, 0.05, 0.02, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, y, y - 1.3, -0.4, -1.3)


@w("thunder_lance", "lance", 4)
def _(d):  # a piston: a ribbed drum over the hand, a cone in three steps, coils between
    G = 0.52
    put_grip(d, 4, -G, G, 0.1)
    LA(d, "wood", [(-1.35, 0.08), (-1.2, 0.17), (-0.6, 0.14), (-0.52, 0.09)], 8)
    LA(d, "trim", [(0.3, 0.44), (0.36, 0.5), (0.5, 0.5), (0.56, 0.42), (0.6, 0.48), (0.72, 0.48), (0.78, 0.3)], 8)
    LA(d, "blade", [(0.76, 0.3), (0.86, 0.34), (1.9, 0.24), (1.94, 0.16)], 6)
    LA(d, "blade", [(2.12, 0.16), (2.18, 0.24), (3.0, 0.16), (3.04, 0.1)], 6)
    LA(d, "blade", [(3.2, 0.1), (3.26, 0.17), (4.7, 0.004)], 6)
    d.add("dark", lathe([(1.8, 0.13), (2.2, 0.13)], 8) + lathe([(2.95, 0.09), (3.3, 0.09)], 8))
    for y0, r in ((1.96, 0.17), (3.06, 0.125)):
        for k in range(3):
            d.add("glow", hoop(r, 0.035, 0.035, 10).move(y=y0 + 0.055 * k))
    for a in (0, 90, 180, 270):
        d.add("trim", FP([(0.5, 0.44), (0.62, 0.72), (1.05, 0.8), (0.8, 0.6), (0.74, 0.42)], 0.05, 0.02, 0.02).rot("y", a + 45), wear=0.011)
    points(d, 1.0, 4.7)


@w("thunderbolt_javelins", "javelin", 4)
def _(d):  # the bolt itself, shaft and all
    d.add("grip", grip(1.0, 0.078, 5, 8, y0=-0.5))
    BL(d, ST([(0.46, 0.0), (1.1, 0.03), (1.2, -0.09), (1.9, 0.1), (2.0, -0.06), (3.3, 0.02)], [0.07, 0.08, 0.1, 0.11, 0.12, 0.0]), 0.055, 0.05)
    BL(d, ST([(-0.46, 0.0), (-0.9, -0.05), (-0.98, 0.07), (-1.9, 0.0)], [0.06, 0.07, 0.07, 0.0]), 0.045, 0.04)
    LN(d, [(0.6, 0.0), (1.12, 0.02), (1.22, -0.08), (1.92, 0.08), (2.02, -0.05), (2.7, -0.01)], x=0.055, w=0.03)
    for s in (1, -1):
        PL(d, "trim", [(a, b * s) for a, b in [(2.0, 0.08), (2.2, 0.32), (1.9, 0.44), (2.02, 0.24), (1.7, 0.1)]][::s], 0.02, 0.04, 0.012)
    for y in (0.54, -0.54):
        LA(d, "trim", [(y - 0.06, 0.08), (y, 0.12), (y + 0.06, 0.08)], 6)
    points(d, 1.6, 3.3)


# ── staffs ────────────────────────────────────────────────────────────────────
@w("frostfire_staff", "staff", 4)
def _(d):  # one horn of ice, one of flame, and what they fight over between them
    top = PO(d, 1.85, 2.4, off=0.85)
    collar(d, 4, top, 0.1)
    I_ = C((top, 0.04), (top + 0.3, 0.46), (top + 0.8, 0.5), (top + 1.25, 0.2), n=2)
    BL(d, ST(I_, [0.1, 0.13, 0.13, 0.12, 0.09, 0.05, 0.0]), 0.09, 0.05, 0.03, g="trim")
    for i in (1, 3, 4):
        p = I_[i]
        d.add("trim", gem(0.09, 0.32, 0.1, 4, low=0.2).move(y=0.1).rot("x", 60 - 12 * i).move(0, p[0], p[1] + 0.05), wear=0.01)
    PL(d, "glow", ST(C((top, -0.04), (top + 0.24, -0.4), (top + 0.66, -0.36), (top + 0.86, -0.6), (top + 1.3, -0.3)), [0.1, 0.14, 0.15, 0.13, 0.1, 0.08, 0.05, 0.03, 0.0]), 0.04, 0.08, 0.02, wear=False)
    PL(d, "glow", ST(C((top + 0.2, -0.44), (top + 0.4, -0.7), (top + 0.7, -0.66)), [0.07, 0.07, 0.05, 0.0]), 0.03, 0.05, 0.015, wear=False)
    p = FL(d, "Star", (0, top + 0.68, 0.06), spin=(0, 30, 0), bob=0.04, period=2.8)
    g = gem(0.24, 0.46, 0.24, 6).move(0, top + 0.68, 0.06)
    d.add("glow", g.paint(lambda c, n, t: (0.7, 1.2, 1.0) if n[2] > 0 else (1.0, 0.85, 0.9)), pivot=p)
    d.point("Core", (0, top + 0.68, 0.06)).point("Tip", (0, top + 1.3, 0))


@w("greenheart_rod", "rod", 4)
def _(d):  # a root, a bud, one leaf
    d.col("leaf", (112, 176, 100))
    d.soft.add("leaf")
    top = 2.1
    TB(d, "wood", C((-1.8, 0.02), (-0.8, 0.0), (0.0, 0.0), (0.9, 0.02), (1.6, -0.04), (top, 0.0)), [0.06, 0.075] + [0.085] * 8 + [0.09], 6)
    d.add("grip", grip(1.2, 0.098, 6, 8, y0=-0.55))
    d.point("OffGrip", (0, 0.85, 0))
    for k in range(3):
        a = 2.1 * k
        P = [((0.09 + 0.26 * math.sin(math.pi * u * 0.9)) * math.cos(a + u * 2.4), top - 0.1 + 0.95 * u, (0.09 + 0.26 * math.sin(math.pi * u * 0.9)) * math.sin(a + u * 2.4)) for u in [i / 7 for i in range(8)]]
        d.add("blade", tube(P, [0.085, 0.08, 0.07, 0.062, 0.055, 0.045, 0.035, 0.02], 5), wear=None)
    d.add("leaf", FP(ST(C((top + 0.5, 0.2), (top + 0.7, 0.46), (top + 0.72, 0.78)), [0.02, 0.12, 0.15, 0.1, 0.0]), 0.02, 0.04, 0.008))
    LN(d, [(top + 0.52, 0.22), (top + 0.72, 0.7)], x=0.021, w=0.016, g="trim")
    d.add("leaf", FP(ST(C((1.3, -0.06), (1.44, -0.26), (1.4, -0.46)), [0.02, 0.08, 0.09, 0.0]), 0.018, 0.03, 0.008))
    p = FL(d, "Star", (0, top + 0.4, 0), bob=0.03, spin=(0, 20, 0), period=3)
    d.add("glow", lathe([(-0.18, 0.05), (-0.06, 0.15), (0.08, 0.14), (0.3, 0.003)], 6).move(y=top + 0.36), pivot=p)
    LA(d, "trim", [(-2.0, 0.004), (-1.84, 0.07), (-1.7, 0.09)], 6)
    d.point("Core", (0, top + 0.4, 0)).point("Tip", (0, top + 0.95, 0))


@w("verdant_crescent", "crescent", 4)
def _(d):  # a bough bent to a moon and still growing: leaves on the outside, one fruit within
    d.col("leaf", (96, 178, 110))
    d.soft.add("leaf")
    top = PO(d, 1.85, 2.3, off=0.85, t=3)
    c = top + 0.66
    M_ = [(c + 0.6 * math.cos(math.radians(a)), 0.58 * math.sin(math.radians(a))) for a in range(200, 510, 22)]
    TB(d, "blade", [(0.03 * math.sin(i), *p) for i, p in enumerate(M_)], [0.09, 0.1, 0.1, 0.1, 0.095, 0.09, 0.085, 0.08, 0.07, 0.06, 0.05, 0.04, 0.03, 0.02, 0.01][:len(M_)], 6)
    TB(d, "blade", [(top - 0.1, 0.0), (top + 0.06, 0.04), (M_[0][0], M_[0][1])], [0.09, 0.09, 0.09], 6)
    for i in range(1, len(M_) - 1):
        a = math.atan2(M_[i][1], M_[i][0] - c)
        for k, da in ((0, 26), (1, -26)):
            if (i + k) % 2 == 0 or i % 3 == 0:
                q = FP(S((0.02, 0.0), (0.1, 0.07), (0.17, 0.06), (0.3, 0.0)), 0.016, 0.03, 0.006)
                d.add("leaf" if k == 0 else "trim", q.rot("x", math.degrees(a) + da).move(0.02 * (1 - 2 * k), *M_[i]))
    p = FL(d, "Star", (0, c, 0.02), bob=0.03, sway=(0, 0, 8), period=2.6)
    d.add("glow", ico(0.17, 1).scale(1, 1.15, 1).move(y=c), pivot=p)
    d.add("trim", tube([(0, c + 0.18, 0), (0.02, c + 0.36, 0.04), (0, c + 0.54, 0.1)], 0.014, 3), pivot=p)
    d.point("Core", (0, c, 0)).point("Tip", (0, c + 0.6, 0))


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("ironbark_axe", "axe", 4)
def _(d):  # the haft is the thing: a thick forked bough, the head wedged in its fork
    HI(d, 0.52, 0.09, pom="ball")
    TB(d, "wood", [(0.48, 0.0), (0.9, 0.03), (1.24, 0.0)], [0.095, 0.11, 0.12], 7)
    for s in (1, -1):
        TB(d, "wood", [(1.2, 0.0), (1.5, 0.14 * s), (1.9, 0.1 * s), (2.12, 0.16 * s)], [0.11, 0.09, 0.075, 0.03], 6)
    y = 1.6
    BL(d, Q([(0.2, 0.42), (0.26, -0.2), (0.52, -0.62), (0.3, -0.86), (-0.1, -0.92), (-0.44, -0.74), (-0.28, -0.4), (-0.2, -0.2), (-0.24, 0.42)], y), 0.085, 0.11)
    for k in range(3):
        BX(d, "grip", (0.26, 0.07, 0.42), (0, y - 0.24 + 0.24 * k, 0.0), 0.02, rot=(("x", 14 - 14 * k),))
    LN(d, [(y + 0.12, -0.3), (y + 0.02, -0.5), (y + 0.08, -0.74)], x=0.085, w=0.03)
    d.col("leaf", (110, 150, 84))
    d.add("leaf", FP(S((0, 0), (0.1, 0.07), (0.26, 0)), 0.014, 0.02, 0.006).rot("x", 70).move(0.03, 1.96, 0.14))
    points(d, y - 0.3, y + 0.4, -0.8, -0.86)


@w("berserker_axes", "axes", 4)
def _(d):  # one great barbed bit each, notched from use, a rag knotted at the throat
    HA(d, 1.6, 0.082)
    y = 1.24
    BL(d, Q([(0.24, 0.12), (0.3, -0.16), (0.7, -0.34), (0.56, -0.52), (0.42, -0.5), (0.36, -0.66), (0.14, -0.62), (0.06, -0.74), (-0.18, -0.66), (-0.4, -0.72), (-0.66, -0.36), (-0.36, -0.3), (-0.2, -0.14), (-0.2, 0.12)], y), 0.07, 0.09)
    SP(d, "blade", [(y + 0.02, 0.08), (y + 0.1, 0.3), (y - 0.04, 0.54)], 0.26, 0.14)
    LN(d, [(y + 0.34, -0.3), (y + 0.02, -0.36), (y - 0.36, -0.42)], x=0.07, w=0.04)
    p = FL(d, "Tassel", (0, 0.86, 0), sway=(12, 0, 8), period=2)
    for k in range(2):
        LA(d, "trim", [(0.86 + 0.1 * k - 0.05, 0.09), (0.86 + 0.1 * k, 0.125), (0.86 + 0.1 * k + 0.05, 0.09)], 7)
    for z, L in ((0.12, 0.5), (0.18, 0.36)):
        PL(d, "trim", ST(C((0.9, z), (0.7, z + 0.16), (0.84 - L, z + 0.14)), [0.04, 0.06, 0.05, 0.03, 0.0]), 0.01, 0.014, 0.01, wear=False, pivot=p)
    points(d, y - 0.4, y + 0.4, -0.6, -0.6)


@w("rimecleft", "greataxe", 4)
def _(d):  # a cleft in a glacier: the one great bit split top from bottom
    y1 = 2.5
    shaft(d, 4, -1.15, y1, 0.105, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.4
    BL(d, Q([(0.08, -0.1), (0.16, -0.5), (0.06, -0.86), (0.3, -1.1), (0.66, -0.98), (0.96, -0.6), (0.7, -0.4), (0.4, -0.1)], y), 0.1, 0.12)
    BL(d, Q([(-0.06, -0.1), (0.02, -0.46), (-0.1, -0.8), (0.06, -1.06), (-0.3, -1.12), (-0.7, -0.9), (-0.86, -0.52), (-0.5, -0.36), (-0.36, -0.1)], y), 0.1, 0.12)
    BL(d, Q([(0.3, 0.1), (0.52, 0.5), (0.2, 0.42), (0.1, 0.72), (-0.1, 0.4), (-0.4, 0.5), (-0.3, 0.1)], y), 0.09, 0.1)
    PL(d, "glow", ST([(y + 0.01, -0.12), (y + 0.09, -0.5), (y - 0.02, -0.84), (y + 0.14, -1.0)], [0.05, 0.05, 0.05, 0.0]), 0.01, 0.03, 0.02, wear=False)
    BX(d, "trim", (0.26, 0.86, 0.26), (0, y, 0), 0.05)
    for yy in (0.3, -0.3):
        BX(d, "trim", (0.3, 0.12, 0.32), (0, y + yy, 0), 0.03)
    points(d, y - 0.6, y + 0.8, -1.0, -0.9)


@w("quarry_breaker", "warhammer", 4)
def _(d):  # a sledge with half its head gone to raw ore
    y1 = 2.3
    shaft(d, 4, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.1
    LA(d, "blade", [(0.0, 0.27), (0.44, 0.27), (0.5, 0.34), (0.66, 0.34), (0.7, 0.28)], 8, at=(0, y, 0.0), rot=(("x", -90),))
    for x, yy, z, h, a, b in ((0, 0.0, 0.3, 0.7, 90, 0), (0.12, 0.16, 0.26, 0.5, 64, 12), (-0.12, 0.12, 0.28, 0.54, 70, -14), (0.1, -0.16, 0.26, 0.46, 116, 10), (-0.08, -0.18, 0.24, 0.4, 126, -10)):
        d.add("trim", gem(0.24, h, 0.24, 6, low=0.3).move(y=h * 0.25).rot("x", a).rot("y", b).move(x, y + yy, z), wear=0.012)
    d.add("blade", ico(0.3, 1).scale(1, 1, 0.8).move(y=y, z=0.2), wear=wearing(4))
    for a in (30, 150, 270):
        d.add("glow", ico(0.06, 0).move(0.26 * math.cos(math.radians(a)), y + 0.26 * math.sin(math.radians(a)), 0.34))
    LN(d, [(y + 0.16, -0.1), (y, -0.26), (y + 0.06, -0.4)], x=0.26, w=0.03, g="dark")
    BX(d, "trim", (0.6, 0.62, 0.16), (0, y, -0.04), 0.06)
    d.point("StrikeFace", (0, y, -0.72)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.6, -0.72)


@w("bellringer_mace", "mace", 4)
def _(d):  # the bell itself, mouth up, its clapper out
    HA(d, 1.3, 0.08)
    y = 1.24
    LA(d, "trim", [(y - 0.08, 0.09), (y, 0.18), (y + 0.08, 0.16)], 8)
    LA(d, "blade", [(y + 0.06, 0.16), (y + 0.14, 0.3), (y + 0.5, 0.33), (y + 0.7, 0.4), (y + 0.86, 0.54), (y + 0.92, 0.52), (y + 0.88, 0.42), (y + 0.7, 0.3)], 12)
    d.add("trim", hoop(0.34, 0.07, 0.04, 14).move(y=y + 0.3) + hoop(0.4, 0.05, 0.04, 14).move(y=y + 0.68))
    for a in range(0, 360, 60):
        d.add("trim", FP(S((0.36, 0.0), (0.46, 0.06), (0.6, 0.0)), 0.03, 0.02, 0.01).move(x=0.33, y=y).rot("y", a), wear=0.01)
    d.add("dark", lathe([(y + 0.6, 0.04), (y + 0.9, 0.035)], 6))
    d.add("glow", ico(0.13, 1).move(y=y + 1.0))
    LN(d, [(y + 0.86, 0.5), (y + 0.6, 0.38), (y + 0.66, 0.3)], x=0.24, w=0.02, g="dark")
    d.point("StrikeFace", (0, y + 0.8, -0.5))
    points(d, y, y + 1.1, -0.3, 0)


@w("hollowbell_flail", "flail", 4)
def _(d):  # a cage-bell with nothing in it but dark
    put_grip(d, 4, -0.52, 0.52, 0.085)
    PM(d, "ring", -0.52)
    LA(d, "wood", [(0.49, 0.08), (0.94, 0.075)], 8)
    PL(d, "trim", ST(C((0.86, 0.0), (1.1, 0.1), (1.2, -0.08), (1.06, -0.2)), [0.07, 0.06, 0.05, 0.03, 0.0]), 0.02, 0.06, 0.03)
    p = FL(d, "Ball", (0, 1.06, -0.1), sway=(9, 0, 7), period=2.6, level=(0, 0.3, -0.95))
    d.add("trim", chain([(0, 1.06, -0.12), (0, 1.02, -0.34), (0, 0.96, -0.56)], 0.17, 0.024, 3, 6), pivot=p)
    bell = lathe([(-0.02, 0.06), (0.04, 0.12)], 10)
    g = lathe([(0.0, 0.1), (0.05, 0.24), (0.12, 0.28)], 10) + lathe([(0.5, 0.36), (0.6, 0.44), (0.64, 0.42)], 10)
    for k in range(6):
        g += tube([(0.27, 0.1, 0), (0.33, 0.3, 0), (0.37, 0.52, 0)], 0.032, 4).rot("y", 60 * k)
    turn = lambda q: q.rot("x", -102).move(0, 0.95, -0.56)
    d.add("blade", turn(g), pivot=p, wear=wearing(4))
    d.add("dark", turn(ico(0.24, 1).move(y=0.34)), pivot=p)
    d.add("glow", turn(FP(ST(A(0.34, 0, 0.13, -60, 240, 8), [0, 0.02, 0.03, 0.04, 0.04, 0.03, 0.02, 0.01, 0]), 0.03, 0.01, 0.015).move(x=0.22) + FP(ST(A(0.34, 0, 0.13, -60, 240, 8), [0, 0.02, 0.03, 0.04, 0.04, 0.03, 0.02, 0.01, 0]), 0.03, 0.01, 0.015).move(x=-0.22)), pivot=p)
    for k in range(5):
        d.add("trim", turn(HN([(0.4, 0.58), (0.52, 0.62), (0.54, 0.78)], 0.1, 0.07).rot("y", 72 * k)), pivot=p)
    points(d, 0.8, 0.9, 0, -1.3)


@w("magma_war_club", "warclub", 4)
def _(d):  # a cooled lava bomb on a stake: a teardrop of rock cracked over fire
    HI(d, 0.52, 0.1, pom="claw")
    d.add("glow", lathe([(0.6, 0.12), (1.5, 0.3), (2.1, 0.34), (2.5, 0.1)], 8))
    rng = random.Random(12)
    for i in range(5):
        for k in range(5):
            y0, r = 0.62 + 0.4 * i, float(np.interp(0.62 + 0.4 * i, [0.5, 1.5, 2.1, 2.7], [0.13, 0.31, 0.37, 0.12]))
            a = 72 * k + 36 * (i % 2) + rng.uniform(-8, 8)
            h, w_ = 0.36 + rng.uniform(-0.04, 0.03), r * 1.1
            q = FP([(-h / 2, -w_ * 0.42), (0.0, -w_ * 0.56), (h / 2, -w_ * 0.36), (h * 0.5, w_ * 0.38), (0.02, w_ * 0.55), (-h / 2, w_ * 0.4)], 0.07, 0.04, 0.03)
            d.add("blade", q.move(x=r, y=y0 + 0.16).rot("y", a), wear=wearing(4) if i in (1, 3) else None)
    LA(d, "trim", [(0.46, 0.13), (0.54, 0.18), (0.62, 0.14)], 6)
    d.add("blade", gem(0.3, 0.4, 0.3, 5).move(y=2.56), wear=wearing(4))
    points(d, 1.2, 2.7)


@w("rimespike_pick", "warpick", 4)
def _(d):  # a steel socket with one great icicle through it, dripping short ones
    HA(d, 1.85, 0.08)
    y = 1.6
    d.add("blade", horn([(0, y + 0.02, 0.5), (0, y + 0.08, 0.1), (0, y + 0.02, -0.5), (0, y - 0.26, -1.16)], [0.16, 0.32, 0.24, 0.004], [0.16, 0.3, 0.22, 0.004]), wear=wearing(4))
    for z, h in ((-0.2, 0.34), (-0.42, 0.44), (-0.64, 0.28), (0.26, 0.26)):
        d.add("blade", gem(0.09, h, 0.09, 5, low=0.85).move(0, y - 0.1 - h * 0.42 - 0.14 * max(0, -z - 0.3), z), wear=0.01)
    for s in (0.16, -0.12):
        BX(d, "trim", (0.4, 0.42, 0.1), (0, y + 0.05, s), 0.06)
    BX(d, "trim", (0.2, 0.5, 0.2), (0, y, 0), 0.04)
    LN(d, [(0.15, y + 0.12, 0.0), (0.12, y + 0.06, -0.4), (0.06, y - 0.1, -0.8)], w=0.03, lift=0.014)
    GM(d, y + 0.05, 0.02, 0.07, 0.2, 1.0, set_=False)
    points(d, y, y - 0.26, -0.4, -1.14)


# ── lashes, fists, shields ────────────────────────────────────────────────────
@w("thornlash", "whip", 4)
def _(d):  # a green vine, thorns and a few leaves, a bud where the cracker should be
    HI(d, r=0.085, pom="drop")
    d.col("leaf", (96, 150, 80))
    LA(d, "trim", [(0.48, 0.09), (0.56, 0.14), (0.66, 0.08)], 6)
    p = FL(d, "Coil", (0, 0.7, 0), sway=(8, 0, 6), period=2.8, level=(0, 0, -1))
    pts = [(0, 0.66, 0), (0.02, 0.84, -0.1)]
    N = 26
    for i in range(N + 1):
        a = math.radians(60 + 360 * i / 11)
        q = 0.44 + 0.05 * math.sin(i * 1.3)
        pts.append((0.1 * (i / 11 - 1.1) + 0.02 * math.sin(i * 2.0), 0.76 + q * math.cos(a) * 0.72, -0.8 + q * math.sin(a) * 1.15))
    pts += [(0.14, 0.5, -1.3), (0.1, 0.66, -1.6), (0.04, 0.92, -1.72)]
    n = len(pts)
    d.add("blade", tube(pts, [0.06 - 0.03 * i / n for i in range(n)], 5), pivot=p)
    for i in range(3, n - 1, 2):
        q = np.array(pts[i])
        v = np.array([0.4 * (1 if i % 4 == 1 else -1), math.sin(i * 2.4), math.cos(i * 2.4)])
        v /= np.linalg.norm(v)
        d.add("trim", horn([tuple(q), tuple(q + v * 0.07), tuple(q + v * 0.15 + np.array([0, 0.02, 0.03]))], [0.06, 0.04, 0.003], [0.05, 0.03, 0.003]), pivot=p)
        if i % 6 == 3:
            d.add("leaf", FP(S((0, 0), (0.1, 0.075), (0.26, 0)), 0.014, 0.02, 0.006).rot("x", 50 * i).move(*q), pivot=p)
    e = pts[-1]
    d.add("glow", lathe([(-0.08, 0.03), (0.02, 0.09), (0.1, 0.07), (0.24, 0.003)], 6).move(e[0], e[1] + 0.04, e[2]), pivot=p)
    points(d, 0.6, 0.9, 0, e[2])


@w("kusarigama", "kusarigama", 4)
def _(d):  # the plain old tool, done well: a straight-backed farmer's sickle, a ball with spikes
    HI(d, r=0.078, pom="ring")
    d.add("wood", lathe([(0.48, 0.07), (0.98, 0.066)], 7))
    BX(d, "trim", (0.18, 0.2, 0.22), (0, 0.98, 0), 0.03)
    BL(d, [(0.9, -0.06), (1.12, -0.06), (1.16, -0.7), (0.98, -1.16), (0.84, -1.28), (0.9, -0.9), (0.86, -0.4)], 0.045, 0.06)
    LN(d, [(1.04, -0.12), (1.04, -0.7)], x=0.045, w=0.022)
    p = FL(d, "Weight", (0, 0, 0), "L", sway=(8, 0, 6), period=2.4, level=(0, -1, 0))
    for k in range(3):
        r = 0.3 + 0.05 * k
        d.add("trim", chain([((k - 1) * 0.1, -0.1 - r + r * math.cos(a), r * 0.8 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]], 0.17, 0.02, 3, 6), "L", p)
    d.add("trim", chain([(0.05, -0.1, 0.1), (0.06, -0.98, 0.14)], 0.17, 0.022, 3, 6), "L", p)
    c = np.array([0.06, -1.14, 0.14])
    d.add("blade", ico(0.16, 1).move(*c), "L", p, wear=wearing(4))
    for v in ico(1, 0).v:
        v = np.array(v) / np.linalg.norm(v)
        d.add("trim", horn([tuple(c + v * 0.13), tuple(c + v * 0.18 + np.array([1e-3, 0, 1e-3])), tuple(c + v * 0.26)], [0.08, 0.06, 0.003], [0.07, 0.05, 0.003]), "L", p)
    d.add("glow", hoop(0.165, 0.035, 0.02, 10).move(*c), "L", p)
    d.info["oneEdge"] = True
    points(d, 0.9, 0.84, -0.2, -1.26)


@w("bear_claws", "claws", 4)
def _(d):  # a paw: fur at the wrist, five short thick claws, a steel plate across it
    q = 0.6
    d.add("grip", shell(-0.16, 0.6, q - 0.03, q - 0.02))
    rng = random.Random(3)
    for row, (y, r) in enumerate(((0.66, q + 0.05), (0.46, q + 0.03))):
        for i in range(10):
            a = 36 * i + 18 * (row % 2)
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            k = 1 / max(abs(c), abs(s)) * 0.94
            L = 0.26 + rng.uniform(-0.04, 0.06)
            d.add("blade", FP([(0.1, -0.13), (0.1, 0.13), (-L * 0.5, 0.1), (-L, 0.02), (-L * 0.6, -0.1)], 0.05, 0.02, 0.012).rot("z", 8).move(x=r * min(k, 1.25), y=y).rot("y", a), wear=None)
    d.add("trim", shell(0.0, 0.2, q + 0.02, q + 0.03), wear=0.013)
    for i in range(5):
        z = (i - 2) * 0.24
        L = (0.5, 0.62, 0.68, 0.62, 0.5)[i]
        d.add("dark", ico(0.13, 1).move(q - 0.04, -0.06, z))
        d.add("trim", horn([(q - 0.02, -0.06, z), (q + 0.16, -0.24, z), (q + 0.08, -0.1 - L, z)], [0.17, 0.15, 0.004], [0.15, 0.12, 0.004]), wear=0.011)
    BK(d, "trim", [(0.36, -0.3), (0.42, 0.0), (0.36, 0.3), (0.14, 0.24), (0.14, -0.24)], q + 0.05, 0.06, 0.03, 0.03)
    BK(d, "glow", NG(6, 0.09, 0.26, 0), q + 0.1, 0.03, 0.02, 0.012, wear=False)
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.4, 0)).point("Tip", (q, -0.76, 0)).point("EdgeTip", (q, -0.7, 0.4)).point("EdgeBase", (q, -0.7, -0.4))


@w("glacier_rune_gauntlet", "runegauntlet", 4)
def _(d):  # a mitten of ice blocks, a snowflake on each face
    q = KN(d, big=0.03)
    d.add("blade", shell(0.62, 1.04, q, q + 0.05, 0.1), wear=wearing(4))
    for k, (a, r) in enumerate(((0, 0.36), (90, 0.26), (180, 0.26), (270, 0.26))):
        d.add("trim" if k == 0 else "glow", flake(r, 0.05 if k == 0 else 0.035, 0.05).move(x=q + 0.05, y=0.36 if k == 0 else 0.42).rot("y", a), wear=None)
    BK(d, "glow", NG(6, 0.1, 0.36, 0), q + 0.06, 0.05, 0.02, 0.03, wear=False)
    for i in range(12):
        a = 30 * i
        c, s = abs(math.cos(math.radians(a))), abs(math.sin(math.radians(a)))
        h = 0.36 + 0.14 * ((i * 5) % 3)
        d.add("blade", gem(0.12, h, 0.12, 4, low=0.2).move((q + 0.03) / max(c, s) * 0.96, 1.06 + h * 0.2, 0).rot("y", a), wear=wearing(4) if i % 3 == 0 else None)


@w("sparkguard_tonfas", "tonfa", 4)
def _(d):  # a pair of insulated prongs: two rails with sparks between them
    y1 = 1.95
    for z in (-0.11, 0.11):
        LA(d, "trim", [(-0.95, 0.05), (-0.9, 0.075), (y1 - 0.1, 0.065), (y1, 0.03)], 6, at=(0, 0, z))
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", lathe([(0.93, 0.08), (0.97, 0.12), (1.08, 0.12), (1.12, 0.06)], 6).rot("z", 90))
    for y in (-0.7, -0.2, 0.3, 0.8, 1.3):
        BX(d, "blade", (0.17, 0.16, 0.42), (0, y, 0), 0.03)
    for y in (-0.45, 0.05, 0.55, 1.05, 1.6):
        d.add("glow", tube([(0, y - 0.05, -0.08), (0.02, y + 0.04, -0.02), (-0.02, y - 0.03, 0.03), (0, y + 0.05, 0.08)], 0.018, 3))
    for z in (-0.11, 0.11):
        SP(d, "blade", [(y1 - 0.1, z), (y1 + 0.2, z * 2.2), (y1 + 0.56, z * 0.9)], 0.15, 0.09)
        d.add("glow", ico(0.045, 0).move(0, -1.0, z))
    BL(d, [(-0.7, -0.18), (-0.5, -0.34), (0.9, -0.36), (1.4, -0.18)], 0.035, 0.04)
    d.info["mirror"], d.info["oneEdge"], d.info["carry"], d.info["flat"] = True, True, "hips", "z"
    points(d, -0.4, y1 + 0.5, -0.3, 0)
    d.point("KnuckleR", (0, y1, 0))


@w("bearhide_round", "shield", 4)
def _(d):  # a bear's face stretched on a round of oak: ears, brow, teeth along the bottom
    F.arming(d, 4, "sword")
    o = [(1.08 * math.cos(math.radians(a)), 1.12 * math.sin(math.radians(a))) for a in range(0, 360, 20)]
    o = [(y, z) if not (30 < a < 60 or 300 < a < 330) else (y * 1.34, z * 1.2) for (y, z), a in zip(o, range(0, 360, 20))]
    SH(d, o, 0.1, 0.08, 0.05)
    RIM(d, [(1.06 * math.cos(math.radians(a)), 1.1 * math.sin(math.radians(a))) for a in range(0, 360, 20)], 0.12, 0.08, 0.07)
    for s in (1, -1):
        SF(d, "dark", NG(6, 0.14, 1.1, 0.7 * s), 0.1, 0.05, 0.03, 0.02, wear=False)
        SF(d, "trim", [(0.42, 0.14 * s), (0.62, 0.3 * s), (0.56, 0.7 * s), (0.36, 0.56 * s)][::s], 0.1, 0.12, 0.05, 0.05)
        SF(d, "glow", [(0.2, 0.22 * s), (0.34, 0.3 * s), (0.28, 0.5 * s), (0.18, 0.4 * s)][::s], 0.1, 0.05, 0.02, 0.02)
        for k in range(3):
            d.add("trim", horn([(0.12, -0.5 + 0.04 * k, (0.12 + 0.2 * k) * s), (0.2, -0.66 + 0.05 * k, (0.13 + 0.2 * k) * s), (0.16, -0.9 + 0.1 * k, (0.12 + 0.19 * k) * s)], [0.12, 0.1, 0.004], [0.09, 0.07, 0.004]), "L", wear=0.011)
    SF(d, "blade", [(0.3, 0.0), (0.16, 0.2), (-0.36, 0.34), (-0.5, 0.0), (-0.36, -0.34), (0.16, -0.2)], 0.1, 0.2, 0.09, 0.08)
    SF(d, "dark", [(-0.02, 0.0), (-0.06, 0.15), (-0.22, 0.08), (-0.28, 0.0), (-0.22, -0.08), (-0.06, -0.15)], 0.28, 0.06, 0.03, 0.02, wear=False)
    BEND(d)


@w("mirror_buckler", "buckler", 4)
def _(d):  # one great polished lens in a pointed setting
    F.arming(d, 4, "sword")
    o = STAR(8, 0.8, 0.98)
    SH(d, o, 0.06, 0.05, 0.03, curve=0.0)
    d.col("glass", (222, 230, 246), "SmoothPlastic", 0.35)
    rings = [[[x, r * math.cos(2 * math.pi * k / 12), r * math.sin(2 * math.pi * k / 12)] for k in range(12)] for x, r in ((0.05, 0.68), (0.14, 0.62), (0.22, 0.42), (0.26, 0.16))]
    d.add("glass", outward(loft(rings)).paint(lambda c, n, t: 1.0 if n[1] + n[2] > 0.4 else 0.86 if n[1] + n[2] > -0.2 else 0.72), "L")
    d.add("trim", hoop(0.7, 0.1, 0.07, 20, axis="x").move(x=0.08), "L", wear=0.012)
    LL(d, [(0.4, -0.3), (0.1, -0.52)], [(0.46, -0.12), (0.2, -0.36)], x=0.2, w=0.05)
    for i in range(4):
        d.add("cap", ico(0.07, 0).move(0.12, 0.82, 0).rot("x", 90 * i), "L", wear=0.01)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("frostwall", "towershield", 4)
def _(d):  # hexagonal columns of ice standing shoulder to shoulder, stepped like a cliff
    F.arming(d, 4, "baton")
    cols = [(-0.8, 1.0, -1.1), (-0.48, 1.5, -1.5), (-0.16, 1.9, -1.66), (0.16, 1.66, -1.9), (0.48, 1.3, -1.6), (0.8, 1.55, -1.2)]
    for i, (z, a, b) in enumerate(cols):
        r = 0.19
        ring = lambda y, k=1.0: [[0.06 + r * k * math.cos(math.radians(60 * j + 30)) * 0.9, y, z + r * k * math.sin(math.radians(60 * j + 30))] for j in range(6)]
        d.add("blade" if i % 2 == 0 else "trim", loft([ring(b), ring(a - 0.14), ring(a + 0.06 * (i % 2), 0.45)]), "L", wear=wearing(4) if i % 2 == 0 else 0.012)
        LL(d, [(b + 0.3 + 0.2 * (i % 3), z), (a - 0.5, z)], x=0.215, w=0.026)
    d.add("trim", box(0.12, 0.2, 1.9, 0.04).move(x=0.2, y=0.6) + box(0.12, 0.2, 1.8, 0.04).move(x=0.2, y=-0.6), "L", wear=0.013)
    SF(d, "trim", NG(6, 0.36, 0.0, 0), 0.2, 0.12, 0.06, 0.06)
    d.add("glow", flake(0.26, 0.05, 0.04).move(x=0.34), "L")
    shield_back(d, 4, 1)
    d.info["_curve"] = 0.1
    BEND(d)
    d.point("ShieldFace", (0.4, 0, 0), "L")


@w("bastion_armshield", "spikeshield", 4)
def _(d):  # a gate-stone on a steel cradle, one spike as long as a forearm past the fist
    o = [(0.94, -0.6), (1.06, 0.1), (0.9, 0.62), (-0.7, 0.66), (-0.86, 0.2), (-0.76, -0.62)]
    SH(d, o, 0.2, 0.1, 0.1, curve=0.0)
    for y in (0.56, -0.44):
        d.add("trim", box(0.12, 0.2, 1.42, 0.04).move(x=0.2, y=y), "L", wear=0.013)
    d.add("trim", box(0.12, 1.7, 0.24, 0.04).move(x=0.22, y=0.0), "L", wear=0.013)
    d.add("trim", horn([(0.12, -0.6, 0), (0.14, -1.2, 0.001), (0.06, -2.1, 0)], [0.4, 0.3, 0.004], [0.26, 0.2, 0.004]), "L", wear=0.013)
    LL(d, [(0.36, -0.5), (0.14, -0.3), (0.2, -0.16)], [(-0.1, 0.5), (-0.24, 0.24)], [(0.74, 0.16), (0.8, 0.44)], x=0.2, w=0.04)
    GL(d, 0.06, 0, 0.13, 0.26, 1.0)
    fist_shell(d, 4, "R", 0.0)
    BK(d, "trim", [(0.6, -0.3), (0.6, 0.3), (0.1, 0.4), (0.1, -0.4)], 0.6, 0.12, 0.05, 0.06)
    for z in (-0.3, 0, 0.3):
        d.add("trim", box(0.2, 0.16, 0.2, 0.04).move(0.6, -0.08, z), "R", wear=0.011)
    BEND(d)
    d.point("KnuckleR", (0.4, -0.4, 0), "R")
    points(d, -0.25, -0.25, -0.45, 0.45)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("frost_crescent_boomerang", "boomerang", 4)
def _(d):  # a plain clean curve with a row of icicles streaming from its back edge
    HI(d, 0.42, 0.078, pom="moon")
    B = C((0.3, 0.02), (0.86, 0.12), (1.3, -0.06), (1.54, -0.5), (1.5, -1.0), (1.26, -1.44), n=3)
    BL(d, ST(B, [0.12, 0.14, 0.15, 0.16, 0.15, 0.13, 0.1, 0.06, 0.0]), 0.055, 0.07)
    for i, h in ((4, 0.34), (6, 0.42), (8, 0.46), (10, 0.4), (12, 0.3)):
        p, q = np.array(B[i]), np.array(B[i + 1])
        t = (q - p) / np.linalg.norm(q - p)
        n = np.array([t[1], -t[0]])
        m = p + n * 0.1
        PL(d, "trim", [tuple(m - t * 0.07), tuple(m + n * h - t * h * 0.6), tuple(m + t * 0.08)][::-1], 0.02, 0.035, 0.01)
    LN(d, B[2:-2], x=0.056, w=0.032)
    points(d, 0.7, 1.26, 0, -1.42)


@w("glacier_blowgun", "blowgun", 4)
def _(d):  # a hollow icicle: rough at the mouth, tapering the wrong way
    y0, y1 = -0.75, 2.15
    d.add("blade", lathe([(y0, 0.075), (0.6, 0.085), (1.4, 0.11), (y1 - 0.1, 0.15), (y1, 0.13)], 6), wear=wearing(4))
    d.add("dark", lathe([(y1 + 0.001, 0.07), (y1 + 0.012, 0.07)], 6))
    HI(d, 0.5, 0.1, pom=False)
    LA(d, "trim", [(y0 - 0.16, 0.13), (y0 - 0.06, 0.08), (y0 + 0.06, 0.1)], 6)
    for i in range(9):
        a, y = 137 * i, 0.9 + 0.13 * i
        h = 0.2 + 0.04 * (i % 3)
        d.add("trim" if i % 3 == 0 else "blade", gem(0.07, h, 0.08, 4, low=0.2).move(y=h * 0.3).rot("z", -38).move(0.09 + 0.006 * i, y, 0).rot("y", a))
    for a in range(0, 360, 60):
        h = 0.24 + 0.1 * ((a // 60) % 2)
        d.add("trim", gem(0.07, h, 0.09, 4, low=0.2).move(0.11, y1 + h * 0.1, 0).rot("y", a), wear=0.01)
    for y in (0.62, 0.78):
        d.add("glow", hoop(0.095 + 0.01 * y, 0.035, 0.03, 8).move(y=y))
    points(d, 0.6, y1)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("frostfeather_bow", "bow", 4)
def _(d):  # two long white plumes, tip to tip
    H, zs = 2.05, 0.6
    P = C((0.24, 0.0), (0.8, -0.06), (1.4, 0.12), (H, zs), n=2)
    LIMB(d, P, [0.09, 0.08, 0.07, 0.05], 0.1, "trim")
    d.soft.add("blade")
    up = [(y + 0.02, z - 0.03) for y, z in P]
    low = [(P[1][0] + 0.1, P[1][1] - 0.26), (P[2][0] + 0.12, P[2][1] - 0.34), (P[2][0] + 0.18, P[2][1] - 0.14), (P[3][0] + 0.1, P[3][1] - 0.36), (P[4][0] + 0.16, P[4][1] - 0.36), (P[4][0] + 0.2, P[4][1] - 0.16), (P[5][0] + 0.16, P[5][1] - 0.32), (H + 0.12, zs - 0.16)]
    BOTH(d, "blade", FP(up + low[::-1], 0.03, 0.05, 0.008))
    back = [(P[1][0], P[1][1] + 0.05), (P[2][0], P[2][1] + 0.05), (P[4][0], P[4][1] + 0.05), (P[4][0] + 0.1, P[4][1] + 0.16), (P[2][0] + 0.2, P[2][1] + 0.19), (P[1][0] + 0.1, P[1][1] + 0.14)]
    BOTH(d, "blade", FP(back, 0.025, 0.03, 0.008))
    BOTH(d, "glow", ribs([[(0.034, P[k][0], P[k][1] - 0.06), (0.03, P[k][0] + 0.12, P[k][1] - 0.24)] for k in (1, 2, 3, 4)], 0.018, 0.008))
    BOTH(d, "trim", FP([(0.2, -0.16), (0.24, 0.13), (0.46, 0.1), (0.56, -0.02), (0.46, -0.14)], 0.1, 0.03, 0.05))
    BOW(d, H, zs)


@w("sleet_string", "bow", 4)
def _(d):  # a plain dark stave, icicles hanging off it all down both limbs
    H, zs = 1.95, 0.6
    P = C((0.24, 0.0), (0.72, 0.0), (1.3, 0.16), (H, zs), n=2)
    LIMB(d, P, [0.17, 0.15, 0.13, 0.08], 0.13)
    for i in range(8):
        y = 0.5 + 0.18 * i
        z = float(np.interp(y, [a for a, b in P], [b for a, b in P]))
        h = (0.3, 0.5, 0.38, 0.58, 0.34, 0.46, 0.28, 0.36)[i]
        BOTH(d, "trim", gem(0.075, h, 0.085, 5, low=0.12).move(y=h * 0.4).rot("x", -90).move(0, y, z - 0.04), wear=i % 2 == 0)
    BOTH(d, "glow", ribs([[(0.067, y, z) for y, z in P[1:-1]]], 0.028, 0.012))
    for y in (0.36, 1.86):
        BOTH(d, "trim", lathe([(-0.05, 0.09), (0, 0.13), (0.05, 0.09)], 6).move(y=y, z=float(np.interp(y, [a for a, b in P], [b for a, b in P]))))
    BOW(d, H, zs)


@w("galestring", "longbow", 4)
def _(d):  # three thin staves bundled at the grip and blown apart toward the tips
    H, zs = 2.6, 0.62
    for k, (dz, dy) in enumerate(((0.0, 0.0), (-0.3, -0.12), (0.12, -0.42))):
        P = C((0.24, 0.0), (0.9, -0.04 + dz * 0.4), (1.7, 0.16 + dz * 0.9), (H + dy, zs + dz * 1.1), n=2)
        LIMB(d, P, [0.09, 0.08, 0.07, 0.02], 0.09, "blade" if k == 0 else "trim")
        if k == 0:
            BOTH(d, "glow", ribs([[(0.047, y, z) for y, z in P[1:-1]]], 0.022, 0.01))
    for y, z, r in ((0.6, -0.04, 0.13), (1.1, 0.0, 0.17)):
        BOTH(d, "trim", hoop(r, 0.06, 0.035, 10).move(y=y, z=z), wear=0.01)
    for s in (1, -1):
        p = FL(d, "Ribbon%d" % (1 if s > 0 else 2), (0, 1.5 * s, 0.1), sway=(10, 0, 6), period=2.2)
        PL(d, "cloth", ST([(q, z) for q, z in C((1.5 * s, 0.1), (1.62 * s, 0.4), (1.46 * s, 0.66), (1.6 * s, 0.96))], [0.03, 0.06, 0.07, 0.06, 0.05, 0.03, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    BOW(d, H, zs)


@w("emberhorn_recurve", "recurve", 4)
def _(d):  # a ram's horns for limbs, ridged, the tips still smouldering
    H, zs = 1.7, 0.62
    P = C((0.24, 0.0), (0.66, -0.2), (1.2, -0.1), (1.62, 0.3), (1.6, 0.66), (1.34, 0.72), n=3)
    LIMB(d, P, [0.24, 0.24, 0.21, 0.17, 0.13, 0.05], 0.2, flat=0.4)
    for i in range(2, len(P) - 3, 1):
        y, z = P[i]
        t = np.array(P[i + 1]) - np.array(P[i - 1])
        a = math.degrees(math.atan2(t[1], t[0]))
        BOTH(d, "dark", box(0.2 - 0.006 * i, 0.03, 0.27 - 0.011 * i, 0.012).rot("x", a).move(y=y, z=z), wear=False)
    BOTH(d, "glow", gem(0.11, 0.3, 0.11, 5).rot("x", 200).move(y=1.26, z=0.74))
    BOTH(d, "trim", FP([(0.2, -0.18), (0.24, 0.14), (0.44, 0.12), (0.5, -0.24)], 0.13, 0.03, 0.07))
    BOTH(d, "glow", stone(0.36, -0.04, 0.07, 0.07, 0.13, 0.03))
    BOW(d, H, zs)


@w("venom_repeater", "crossbow", 4)
def _(d):  # six stings: a drum of bolts over the stock, legs folded round it like a spider
    XB(d, 1.0, prod=([(0.0, 1.12), (0.4, 1.2), (0.76, 1.0), (0.98, 0.7)], [0.18, 0.16, 0.12, 0.05], 0.12))
    d.add("trim", lathe([(0.3, 0.12), (0.34, 0.2), (0.84, 0.2), (0.88, 0.12)], 6).move(z=0.24), wear=0.012)
    for k in range(6):
        a = math.radians(60 * k + 30)
        d.add("glow", lathe([(0.86, 0.03), (0.96, 0.05), (1.14, 0.003)], 5).move(0.12 * math.cos(a), 0, 0.24 + 0.12 * math.sin(a)))
    for s in (1, -1):
        for i in range(3):
            y = 0.42 + 0.18 * i
            d.add("blade", tube([(0.16 * s, y, 0.24), (0.44 * s, y + 0.04 + 0.05 * i, 0.4), (0.56 * s, y - 0.1 + 0.1 * i, 0.1)], [0.04, 0.034, 0.006], 4))
    d.add("cap", box(0.06, 0.3, 0.06, 0.015).rot("x", 40).move(0, 0.16, 0.3))
    XP(d, "trim", [(1.2, 0.04), (1.34, 0.14), (1.5, 0.1), (1.36, 0.2), (1.16, 0.18)], z=0.02, t=0.05)
    PL(d, "trim", [(-0.9, 0.12), (-1.08, 0.08), (-1.0, -0.06), (-1.12, -0.22), (-0.9, -0.2)], 0.02, 0.09, 0.05)


@w("stormline_crossbow", "crossbow", 4)
def _(d):  # its bow a pair of telegraph arms, glass insulators, the wire humming
    XB(d, 1.0, prod=([(0.0, 1.1), (0.5, 1.12), (1.0, 1.06), (1.12, 0.8)], [0.15, 0.14, 0.12, 0.08], 0.14))
    for s in (1, -1):
        for x in (0.42, 0.7, 0.98):
            d.add("trim", lathe([(0.0, 0.05), (0.06, 0.09), (0.1, 0.06), (0.16, 0.08), (0.24, 0.04)], 7).move(x * s, 1.16, 0.05), wear=None)
            d.add("glow", ico(0.05, 0).move(x * s, 1.42, 0.05))
        d.add("glow", tube([(0.42 * s, 1.42, 0.05), (0.56 * s, 1.36, 0.05), (0.7 * s, 1.42, 0.05), (0.84 * s, 1.36, 0.05), (0.98 * s, 1.42, 0.05)], 0.012, 3))
        d.add("trim", tube([(0.08 * s, 0.7, 0.05), (0.7 * s, 1.06, 0.05)], 0.03, 5))
    d.add("glow", tube([(-0.42, 1.42, 0.05), (-0.2, 1.3, 0.1), (0.0, 1.4, 0.08), (0.2, 1.3, 0.1), (0.42, 1.42, 0.05)], 0.012, 3))
    BX(d, "blade", (0.22, 0.42, 0.24), (0, 0.8, 0.02), 0.04)
    PL(d, "trim", [(-0.92, 0.14), (-1.02, 0.1), (-1.02, -0.2), (-0.92, -0.22)], 0.02, 0.1, 0.06)


@w("frostbolt_arbalest", "arbalest", 4)
def _(d):  # a sled of ice: broad runners, a prow, the bow growing in shards off its sides
    y1 = XB(d, 1.45, prod=([(0.0, 1.62), (0.5, 1.72), (0.96, 1.44), (1.24, 1.0)], [0.24, 0.2, 0.15, 0.05], 0.16))
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    for s in (1, -1):
        for x, y, h, a in ((0.3, 1.78, 0.5, 14), (0.56, 1.7, 0.62, 30), (0.82, 1.54, 0.5, 48), (1.02, 1.32, 0.38, 64)):
            d.add("blade", gem(0.13, h, 0.13, 5, low=0.25).move(y=h * 0.3).rot("z", -a * s).move(x * s, y, 0.05), wear=wearing(4) if x < 0.7 else None)
    PL(d, "trim", [(1.2, -0.1), (1.5, -0.28), (1.96, -0.2), (2.16, 0.02), (1.9, 0.0), (1.6, -0.08)], 0.03, 0.12, 0.05)
    LN(d, [(0.2, 0.0), (0.7, 0.03)], [(-1.2, -0.06), (-0.7, 0.0)], x=0.086, w=0.03)
    PL(d, "trim", [(-1.36, 0.17), (-1.5, 0.14), (-1.62, -0.02), (-1.5, -0.34), (-1.36, -0.3)], 0.025, 0.11, 0.05)
    d.add("glow", flake(0.16, 0.03, 0.03).move(x=0.1, y=-1.08, z=-0.04) + flake(0.16, 0.03, 0.03).move(x=-0.1, y=-1.08, z=-0.04))
    d.point("OffGrip", (0, 1.0, 0))


@w("squall_crossbows", "handbows", 4)
def _(d):  # little gulls: each bow a pair of wings mid-beat
    XB(d, 0.8, stock=False, prod=([(0.0, 0.9), (0.3, 1.1), (0.62, 1.0), (0.94, 0.62)], [0.16, 0.15, 0.11, 0.03], 0.1))
    for i, (x, y, L) in enumerate(((0.36, 1.06, 0.5), (0.54, 1.02, 0.46), (0.7, 0.9, 0.36))):
        XP(d, "blade" if i % 2 == 0 else "trim", ST([(y, x), (y - L * 0.5, x + 0.1), (y - L, x + 0.05)], [0.07, 0.07, 0.0]), z=0.05 - 0.02 * i, t=0.025, b=0.02, rim=0.006)
    XP(d, "trim", [(0.92, 0.0), (1.1, 0.07), (1.24, 0.03), (1.5, 0.0)], z=0.02, t=0.07, b=0.02)
    d.add("glow", ico(0.035, 0).move(0.06, 1.14, 0.06) + ico(0.035, 0).move(-0.06, 1.14, 0.06))
    PM(d, "drop", -0.52)


# ── wands and fans ────────────────────────────────────────────────────────────
@w("sunstone_scepter", "scepter", 4)
def _(d):  # a big rough amber held in four plain gold hands
    HA(d, 1.1, 0.082, pom="ball")
    y = 1.14
    LA(d, "trim", [(y - 0.12, 0.09), (y - 0.02, 0.19), (y + 0.06, 0.14)], 8)
    d.add("blade", gem(0.5, 0.86, 0.5, 7, low=0.4, waist=0.2).move(y=y + 0.44), wear=wearing(4))
    d.add("glow", gem(0.3, 0.6, 0.3, 5).move(y=y + 0.44).scale(1.0))
    for a in range(0, 360, 90):
        d.add("trim", HN([(0.1, y), (0.34, y + 0.1), (0.36, y + 0.42), (0.24, y + 0.62)], 0.13, 0.08).rot("y", a), wear=0.011)
        d.add("glow", FP(S((0, 0), (0.08, 0.05), (0.2, 0)), 0.02, 0.02, 0.01).move(x=0.23, y=y + 0.34).rot("y", a + 45))
    for s in (1, -1):
        SP(d, "trim", [(y, 0.1 * s), (y - 0.1, 0.34 * s), (y - 0.36, 0.38 * s)], 0.12, 0.08)
    d.point("Star", (0, y + 0.44, 0)).point("Core", (0, y + 0.44, 0))
    points(d, y, y + 0.92)


@w("peacock_fan", "warfan", 4)
def _(d):  # five eyed plumes over a solid lower fan
    HI(d, 0.46, 0.08, pom="drop")
    PL(d, "trim", A(0.52, 0, 0.72, -70, 70, 9) + [(0.52, 0.1), (0.52, -0.1)], 0.03, 0.05, 0.015)
    for i in range(9):
        a = -64 + 16 * i
        L = 1.5 if i % 2 == 0 else 1.2
        o = [(0.5, -0.05), (L - 0.42, -0.08), (L - 0.26, -0.18), (L - 0.06, -0.14), (L, 0.0), (L - 0.06, 0.14), (L - 0.26, 0.18), (L - 0.42, 0.08), (0.5, 0.05)]
        x = 0.016 * (1 if i % 2 else -1)
        d.add("blade", FP(o, 0.026, 0.03, 0.006).rot("x", a).move(x=x, y=0.52), wear=wearing(4))
        d.add("grip", FP(NG(8, 0.11, L - 0.2, 0), 0.034, 0.02, 0.012).rot("x", a).move(x=x, y=0.52))
        d.add("glow", FP(S((L - 0.27, 0.0), (L - 0.22, 0.055), (L - 0.12, 0.0)), 0.045, 0.02, 0.01).rot("x", a).move(x=x, y=0.52))
    LN(d, A(0.52, 0, 0.6, -64, 64, 8), A(0.52, 0, 0.4, -60, 60, 6), x=0.05, w=0.03)
    GM(d, 0.54, 0, 0.08, 0.07, 1.0)
    points(d, 0.9, 2.0, -0.9, 0)


# ── what floats ───────────────────────────────────────────────────────────────
@w("moonglass_orb", "orb", 4)
def _(d):  # a snow globe: half a ball of pale glass, drifts inside, on a dished silver foot
    LA(d, "trim", [(-0.7, 0.3), (-0.64, 0.38), (-0.56, 0.24), (-0.46, 0.18), (-0.38, 0.32), (-0.3, 0.36)], 10)
    p = FL(d, "Core", (0, 0, 0), spin=(0, 20, 0), bob=0.02, period=5)
    d.add("blade", lathe([(-0.3, 0.33), (-0.2, 0.3), (-0.14, 0.18), (-0.1, 0.04)], 10), pivot=p)
    for x, z, h in ((0.1, 0.06, 0.24), (-0.12, -0.05, 0.3), (0.02, -0.16, 0.18)):
        d.add("trim", lathe([(-0.2, 0.08), (-0.2 + h * 0.5, 0.05), (-0.2 + h * 0.5, 0.07), (-0.2 + h, 0.003)], 5).move(x, 0, z), pivot=p)
    rng = random.Random(4)
    for i in range(10):
        a, r = rng.uniform(0, 6.28), rng.uniform(0.05, 0.28)
        d.add("glow", ico(0.022, 0).move(r * math.cos(a), rng.uniform(-0.05, 0.28), r * math.sin(a)), pivot=p)
    for a in range(0, 180, 45):
        q = Geo(hoop(0.4, 0.024, 0.022, 20, -40, 220, axis="z").v, hoop(0.4, 0.024, 0.022, 20, -40, 220, axis="z").f)
        d.add("blade", q.rot("y", a), wear=None)
    d.add("blade", hoop(0.4, 0.024, 0.022, 20).scale(0.98).move(y=0.02))
    LA(d, "trim", [(0.38, 0.09), (0.44, 0.06), (0.56, 0.004)], 6)
    q = FL(d, "RingPivot", (0, 0, 0), sway=(10, 0, 8), period=5)
    d.add("trim", hoop(0.6, 0.05, 0.025, 20, 30, 150, taper=True) + hoop(0.6, 0.05, 0.025, 20, 210, 330, taper=True), pivot=q)
    d.point("Tip", (0, 0.4, 0))


@w("tide_orbs", "twinorbs", 4)
def _(d):  # a ball of sea with a wave curling up off it, spray at the crest
    p = FL(d, "Core", (0, 0, 0), spin=(0, 34, 0), bob=0.08, period=2.6)
    d.add("glow", ico(0.23, 1).paint(lambda c, n, t: 0.95 if n[1] > 0.2 else 0.66), pivot=p)
    W_ = C((-0.2, 0.12), (0.04, 0.34), (0.34, 0.34), (0.5, 0.12), (0.42, -0.08), (0.3, -0.02), n=2)
    o = ST(W_, [0.05, 0.1, 0.13, 0.14, 0.14, 0.12, 0.09, 0.06, 0.03, 0.0])
    for a in (0, 180):
        d.add("blade", FP(o, 0.09, 0.05, 0.02).rot("y", a), pivot=p, wear=wearing(4))
    for a, y, z in ((0, 0.6, 0.14), (0, 0.56, -0.12), (180, 0.62, 0.1), (180, 0.5, -0.16), (90, 0.5, 0.0)):
        d.add("trim", ico(0.034, 0).move(0, y, z).rot("y", a), pivot=p)
    RG(d, 0.36, 0.05, 0.03, y=-0.16, n=18, pivot=p)
    LA(d, "trim", [(-0.52, 0.004), (-0.42, 0.06), (-0.34, 0.16), (-0.3, 0.12)], 7)
    d.point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.26, 0))


@w("stormglass", "crystal", 4)
def _(d):  # a jar of weather, corked and wired
    LA(d, "trim", [(-0.72, 0.26), (-0.66, 0.34), (-0.56, 0.34), (-0.5, 0.28)], 8)
    p = FL(d, "Core", (0, 0, 0), spin=(0, 26, 0), bob=0.02, period=2)
    for x, y, z, r in ((0, 0.12, 0, 0.17), (0.13, 0.2, 0.06, 0.12), (-0.12, 0.18, -0.06, 0.13), (0.02, 0.24, -0.12, 0.11)):
        d.add("dark", ico(r, 0).move(x, y, z), pivot=p)
    d.add("glow", tube([(0.02, 0.04, 0.02), (0.1, -0.12, 0), (0.0, -0.18, 0.05), (0.06, -0.42, 0)], [0.03, 0.028, 0.024, 0.006], 4) + tube([(-0.08, 0.06, -0.04), (-0.16, -0.1, -0.02), (-0.08, -0.16, -0.06), (-0.14, -0.34, 0)], [0.022, 0.02, 0.016, 0.004], 4), pivot=p)
    prof = [(-0.5, 0.26), (-0.3, 0.35), (0.16, 0.36), (0.36, 0.24), (0.44, 0.16), (0.56, 0.16)]
    for a in range(0, 360, 45):
        d.add("blade", tube([(r * math.cos(math.radians(a)), y, r * math.sin(math.radians(a))) for y, r in prof], 0.018, 3))
    for y, r in ((-0.3, 0.35), (0.16, 0.36), (0.56, 0.17)):
        d.add("trim", hoop(r, 0.045, 0.035, 14).move(y=y))
    LA(d, "wood", [(0.54, 0.13), (0.72, 0.16), (0.78, 0.15)], 8)
    for s in (1, -1):
        d.add("trim", tube([(0, 0.56, 0.17 * s), (0, 0.76, 0.2 * s), (0, 0.86, 0.06 * s)], 0.018, 3))
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.7, 0)).point("RingPivot", (0, 0, 0))


@w("frozen_moment_hourglass", "hourglass", 4)
def _(d):  # stopped: the falling sand caught as one icicle, frost grown over the frame
    p = FL(d, "Core", (0, 0, 0), sway=(0, 10, 0), bob=0.03, period=6)
    for y in (0.6, -0.6):
        d.add("trim", FP(NG(6, 0.42), 0.06, 0.03, 0.03).rot("z", 90).move(y=y), pivot=p, wear=0.012)
        d.add("trim", FP(NG(6, 0.3), 0.05, 0.03, 0.03).rot("z", 90).move(y=y * 1.16), pivot=p, wear=0.011)
    d.add("blade", lathe([(-0.56, 0.24), (-0.34, 0.27), (-0.05, 0.05), (0.05, 0.05), (0.34, 0.27), (0.56, 0.24)], 6), pivot=p, wear=wearing(4))
    d.add("glow", lathe([(-0.52, 0.006), (0.0, 0.055), (0.1, 0.09)], 5).scale(1.05, 1, 1.05), pivot=p)
    for k in range(3):
        a = 120 * k + 30
        d.add("trim", box(0.07, 1.16, 0.07, 0.02).move(0.36, 0, 0).rot("y", a), pivot=p, wear=0.011)
    for i in range(10):
        a, y, h = 137 * i, (-0.6 if i % 2 else 0.6), 0.22 + 0.05 * (i % 3)
        q = gem(0.07, h, 0.08, 4, low=0.2).move(y=h * 0.3).rot("z", -50 if i % 2 else -120).move(0.38, y, 0).rot("y", a)
        d.add("blade", q, pivot=p)
    ORBIT(d, 4, 0.72, lambda i: flake(0.1, 0.018, 0.02), spin=8)
    d.point("Tip", (0, 0.7, 0))


# ── books and holy things ─────────────────────────────────────────────────────
@w("ember_grimoire", "tome", 4)
def _(d):  # half burnt: the fore-edge eaten into a coastline of coals
    W, H, D = 0.96, 1.22, 0.36
    fr = [(-H / 2, 0.03 - W / 2), (H / 2, 0.03 - W / 2), (H / 2, W * 0.22), (H * 0.36, W * 0.4), (H * 0.3, W * 0.26), (H * 0.12, W * 0.48), (0.0, W * 0.34), (-H * 0.14, W * 0.5), (-H * 0.3, W * 0.36), (-H * 0.42, W * 0.46), (-H / 2, W * 0.3)]
    x = BOOK(d, W, H, D, front=fr)
    PLx = [(y, z) for y, z in fr[2:]]
    LN(d, PLx, x=x + 0.002, w=0.05, lift=0.016)
    FX(d, "trim", STAR(3, 0.1, 0.3, 0.06, -0.08, 0), x - 0.01, 0.05, 0.02, 0.02)
    FX(d, "glow", ST(C((-0.1, -0.08), (0.0, -0.02), (0.1, -0.12), (0.24, -0.07)), [0.06, 0.07, 0.06, 0.05, 0.04, 0.02, 0.0]), x + 0.035, 0.03, 0.01, 0.015)
    for y in (H * 0.36, -H * 0.36):
        BX(d, "trim", (D + 0.13, 0.12, 0.3), (0, y, -W / 2 + 0.12), 0.03)
    for s in (1, -1):
        FX(d, "trim", [(s * 0.62, -0.5), (s * 0.62, -0.2), (s * 0.46, -0.24), (s * 0.36, -0.5)], x - 0.01, 0.03, 0.02, 0.02)
    p = FL(d, "Shards", (0, 0, 0.5), bob=0.1, sway=(0, 0, 6), period=2)
    for y, z, r in ((0.3, 0.6, 0.05), (0.55, 0.48, 0.06), (0.7, 0.62, 0.04), (0.0, 0.66, 0.04), (0.86, 0.4, 0.035)):
        GE(d, (r, r * 1.8), (0.02, y, z), 4, pivot=p)
    d.add("glow", FP(ST(C((0.5, 0.36), (0.68, 0.26), (0.92, 0.36)), [0.08, 0.08, 0.06, 0.03, 0.0]), 0.05, 0.02, 0.02))


@w("frost_tablet", "tablet", 4)
def _(d):  # a block of clear old ice, split down one corner, the writing deep inside
    d.info["view"] = "face"
    o = [(0.74, -0.46), (0.84, -0.1), (0.66, 0.12), (0.72, 0.42), (0.5, 0.52), (-0.6, 0.5), (-0.78, 0.2), (-0.7, -0.24), (-0.8, -0.44), (-0.4, -0.54)]
    BL(d, o, 0.14, 0.12, 0.05)
    IN(d, [(0.5, -0.3), (0.52, 0.26), (-0.48, 0.34), (-0.5, -0.3)], 0.14, "dark", 0.005, tone=0.9)
    for i in range(4):
        y = 0.36 - 0.24 * i
        sh = [[(y, -0.22), (y, -0.02), (y - 0.1, 0.06), (y, 0.14), (y, 0.24)], [(y + 0.06, -0.2), (y - 0.06, -0.08), (y + 0.06, 0.04), (y - 0.06, 0.18)]][i % 2]
        LN(d, sh, x=0.146, w=0.032)
    for y, z, h, a in ((-0.7, -0.3, 0.36, 160), (-0.74, 0.0, 0.5, 178), (-0.7, 0.3, 0.32, 196), (0.72, 0.36, 0.3, 30), (0.66, -0.5, 0.34, -36)):
        d.add("trim", gem(0.12, h, 0.14, 5, low=0.2).move(y=h * 0.3).rot("x", a).move(0, y, z), wear=0.011)
    p = FL(d, "Shards", (0, 0.7, 0.3), sway=(0, 0, 5), bob=0.05, period=4)
    for y, z, h in ((0.86, 0.34, 0.22), (0.98, 0.12, 0.16)):
        d.add("blade", gem(0.1, h, 0.12, 5).rot("x", 30).move(0, y, z), pivot=p, wear=wearing(4))
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.8, 0))


@w("full_moon_mirror", "mirror", 4)
def _(d):  # a full moon and its phases round the frame, clouds under
    d.info["view"] = "face"
    PL(d, "trim", NG(24, 0.6), 0.04, 0.09, 0.04, [NG(24, 0.46)])
    d.add("glow", plate(NG(24, 0.47), 0.1, 0.06, 0.03).paint(lambda c, n, t: 0.86 if math.sin(c[1] * 7 + c[2] * 5) > 0.3 else 1.0))
    for i in range(8):
        a = 45 * i
        y, z = 0.76 * math.cos(math.radians(a)), 0.76 * math.sin(math.radians(a))
        k = i if i <= 4 else 8 - i
        if k == 4:
            PL(d, "dark", NG(8, 0.11, y, z), 0.03, 0.06, 0.03, wear=False)
        elif k == 0:
            PL(d, "blade", NG(8, 0.13, y, z), 0.03, 0.07, 0.03)
        else:
            w_ = 0.06 - 0.012 * k
            PL(d, "blade", ST(A(y, z, 0.09, (-70 if i < 4 else 110), (250 if i < 4 else 430) - 100 * (k - 1) * 0.6, 8), [0, w_ * 0.6, w_, w_ * 1.1, w_ * 1.2, w_ * 1.1, w_, w_ * 0.6, 0]), 0.015, 0.05, 0.015)
    for s in (1, -1):
        for k, (y, z, r) in enumerate(((-0.8, 0.2, 0.16), (-0.74, 0.44, 0.13), (-0.88, 0.0, 0.14))):
            d.add("trim", FP(NG(8, r, y - 0.08, z * s), 0.07, 0.05, 0.03))
    HI2 = lathe([(-1.5, 0.06), (-1.4, 0.09), (-0.98, 0.07)], 8)
    d.add("grip", HI2)
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.9, 0))


@w("high_noon_disc", "sundisc", 4)
def _(d):  # a sundial at twelve: a square plate turned on its corner, the needle straight up
    d.info["view"] = "face"
    PL(d, "blade", NG(4, 0.92), 0.06, 0.06, 0.03)
    PL(d, "blade", NG(4, 0.74, 0, 0, 45), 0.05, 0.08, 0.03)
    PL(d, "trim", NG(20, 0.56), 0.04, 0.11, 0.05, [NG(20, 0.44)])
    for i in range(12):
        a = 30 * i
        L = 0.12 if i % 3 else 0.2
        LN(d, [((0.4 - L) * math.cos(math.radians(a)), (0.4 - L) * math.sin(math.radians(a))), (0.4 * math.cos(math.radians(a)), 0.4 * math.sin(math.radians(a)))], x=0.082, w=0.03, g="trim")
    for s in (1, -1):
        d.add("trim", FP([(-0.1, -0.02), (0.44, -0.02), (-0.1, 0.26)], 0.02, 0.01, 0.015).rot("y", 90 * s).move(x=0.08 * s), wear=0.01)
        d.add("glow", FP(S((-0.12, 0.05), (0.3, 0.06), (0.5, 0.0)), 0.02, 0.02, 0.01).move(x=0.09 * s))
    for a in (0, 90, 180, 270):
        d.add("glow", FP(S((0.94, 0.0), (1.04, 0.07), (1.28 if a else 1.5, 0.0)), 0.05, 0.03, 0.015).rot("x", a))
        d.add("trim", ico(0.09, 0).move(y=0.92).rot("x", a), wear=0.01)
    d.point("Core", (0.12, 0, 0)).point("Tip", (0, 1.4, 0)).point("Halo", (0, 0, 0))


@w("aurora_harp", "harp", 4)
def _(d):  # a prow of ice, its strings every colour of the lights
    d.info["view"] = "face"
    PL(d, "blade", [(-0.96, 0.1), (-0.7, -0.14), (0.0, -0.36), (0.8, -0.44), (1.16, -0.3), (0.98, -0.2), (1.02, 0.06), (0.84, -0.02), (0.8, 0.34), (0.66, 0.2), (0.6, 0.74), (0.44, 0.76), (0.56, 0.1), (0.66, -0.24), (0.1, -0.16), (-0.5, 0.04), (-0.78, 0.26)], 0.04, 0.09, 0.03, wear=wearing(4))
    PL(d, "trim", ST([(-0.9, 0.2), (-0.2, 0.56), (0.5, 0.76)], [0.12, 0.1, 0.06]), 0.03, 0.1, 0.04)
    cols = ((0.6, 1.0, 0.8), (0.7, 1.0, 1.0), (0.85, 0.85, 1.0), (1.0, 0.7, 1.0), (1.0, 0.8, 0.9), (0.7, 0.9, 1.0), (0.6, 1.0, 0.9))
    for i in range(7):
        u = i / 6
        a, b = (-0.66 + 1.04 * u, 0.32 + 0.38 * u), (float(np.interp(u, [0, 1], [-0.44, 0.56])), float(np.interp(u, [0, 0.8, 1], [0.02, -0.18, 0.1])))
        d.add("glow", tube([(0, *a), (0, *b)], 0.014, 3).tone(1.0).paint(lambda c, n, t, k=cols[i]: k))
    for y, z, h in ((1.1, -0.34, 0.44), (0.94, -0.04, 0.3), (0.76, 0.28, 0.26)):
        d.add("trim", gem(0.12, h, 0.13, 5, low=0.25).move(0, y + h * 0.25, z), wear=0.011)
    GM(d, -0.86, 0.16, 0.08, 0.1)
    d.point("Core", (0, 0.1, 0.2)).point("Tip", (0, 1.2, 0))


@w("mist_vessel", "vessel", 4)
def _(d):  # a wide shallow bowl on a stem, the mist rolling over its lip and down
    LA(d, "trim", [(-0.72, 0.26), (-0.68, 0.32), (-0.6, 0.14), (-0.42, 0.08), (-0.3, 0.12), (-0.22, 0.09)], 9)
    LA(d, "blade", [(-0.24, 0.1), (-0.14, 0.34), (0.02, 0.56), (0.1, 0.6), (0.12, 0.54), (0.02, 0.42)], 10)
    d.add("trim", hoop(0.59, 0.05, 0.04, 20).move(y=0.09))
    for a in range(0, 360, 60):
        d.add("glow", FP(S((-0.12, 0.0), (0.0, 0.06), (0.1, 0.0)), 0.02, 0.02, 0.01).rot("z", -46).move(0.44, -0.06, 0).rot("y", a))
    d.col("mist", (226, 240, 250))
    d.soft.add("mist")
    p = FL(d, "Core", (0, 0.1, 0), spin=(0, 14, 0), bob=0.04, period=4)
    for x, y, z, r in ((0, 0.16, 0, 0.26), (0.24, 0.14, 0.12, 0.2), (-0.2, 0.15, 0.16, 0.21), (-0.06, 0.13, -0.28, 0.2), (0.1, 0.3, 0.02, 0.16)):
        d.add("mist", ico(r, 1).scale(1, 0.62, 1).move(x, y, z), pivot=p)
    for a, L in ((20, 0.6), (140, 0.46), (230, 0.7), (310, 0.4)):
        d.add("mist", tube([(0.42, 0.16, 0), (0.62, 0.12, 0), (0.68, -0.1, 0.04), (0.6, -0.1 - L * 0.7, 0.1), (0.66, -0.1 - L, 0.06)], [0.09, 0.09, 0.075, 0.05, 0.005], 5).rot("y", a), pivot=p)
    d.add("glow", ico(0.07, 0).move(0.02, 0.46, 0.0) + ico(0.05, 0).move(0.2, 0.4, 0.16), pivot=p)
    d.point("Tip", (0, 0.5, 0))


@w("stormlight_lantern", "censer", 4)
def _(d):  # a glass jar on a wire handle with a live bolt in it
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(9, 0, 7), period=2.6, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.13), (0.42, 0.05)], 8)
    for s in (1, -1):
        d.add("trim", tube([(0, 0.4, 0), (0, 0.56, 0.24 * s), (0, 0.84, 0.36 * s), (0, 0.98, 0.3 * s)], 0.024, 4), pivot=p)
    y = 0.9
    LA(d, "trim", [(y, 0.2), (y + 0.04, 0.27), (y + 0.16, 0.27), (y + 0.2, 0.22)], 10, pivot=p)
    for a in range(0, 360, 60):
        d.add("blade", tube([(0.23, y + 0.18, 0), (0.33, y + 0.32, 0), (0.33, y + 0.8, 0), (0.24, y + 0.9, 0)], 0.022, 3).rot("y", a), pivot=p)
    d.add("glow", tube([(0, y + 0.2, 0), (0.12, y + 0.38, 0.05), (-0.06, y + 0.46, 0), (0.09, y + 0.66, -0.06), (0, y + 0.88, 0)], [0.05, 0.05, 0.045, 0.04, 0.02], 4) + ico(0.09, 0).move(y=y + 0.46), pivot=p)
    LA(d, "trim", [(y + 0.88, 0.25), (y + 0.92, 0.31), (y + 1.02, 0.31), (y + 1.08, 0.18), (y + 1.2, 0.06), (y + 1.3, 0.09), (y + 1.36, 0.004)], 10, pivot=p)
    d.point("Core", (0, y + 0.5, 0))
    points(d, 0.6, y + 1.3)


@w("ferry_bell", "censer", 4)
def _(d):  # a ferry's bell, green with salt, hung from a boat's rib with a lamp for its tongue
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(12, 0, 8), period=3, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.13), (0.42, 0.05)], 8)
    PL(d, "wood", ST(C((0.7, -0.6), (0.46, -0.36), (0.38, 0.0), (0.46, 0.36), (0.7, 0.6)), [0.05, 0.07, 0.08, 0.09, 0.1, 0.09, 0.08, 0.07, 0.05]), 0.02, 0.08, 0.05, wear=False)
    y = 0.5
    LA(d, "blade", [(y, 0.12), (y + 0.06, 0.26), (y + 0.34, 0.36), (y + 0.62, 0.4), (y + 0.84, 0.56), (y + 0.9, 0.54)], 10, pivot=p)
    d.add("trim", hoop(0.38, 0.08, 0.04, 14).move(y=y + 0.46) + hoop(0.55, 0.06, 0.04, 14).move(y=y + 0.84), pivot=p)
    for i, a in enumerate((15, 70, 150, 215, 300)):
        d.add("trim", ico(0.06, 0).scale(0.5, 1, 1).move(0.4, y + 0.58 + 0.05 * (i % 2), 0).rot("y", a), pivot=p)
    d.add("glow", lathe([(0, 0.05), (0.06, 0.12), (0.2, 0.12), (0.28, 0.004)], 6).move(y=y + 0.88), pivot=p)
    d.add("trim", lathe([(0.0, 0.03), (0.3, 0.03)], 5).move(y=y + 0.6), pivot=p)
    q = FL(d, "Tassel", (0, 0.6, 0.6), sway=(14, 0, 6), period=2.2, level=(0, 1, 0))
    d.add("wood", tube([(0, 0.68, 0.6), (0.02, 0.96, 0.62), (0, 1.2, 0.6)], 0.022, 4) + ico(0.06, 0).move(0, 1.24, 0.6), pivot=q)
    d.point("Core", (0, y + 0.9, 0))
    points(d, 0.6, y + 1.2)


@w("frostglass_bell", "bell", 4)
def _(d):  # facetted glass, straight-sided, an icicle for its clapper
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(12, 0, 8), period=2.4, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.15), (0.42, 0.15), (0.48, 0.05)], 6)
    y = 0.5
    LA(d, "blade", [(y, 0.08), (y + 0.16, 0.34), (y + 0.7, 0.5), (y + 0.84, 0.46)], 6, pivot=p)
    d.add("trim", hoop(0.36, 0.06, 0.04, 6).move(y=y + 0.22) + hoop(0.5, 0.07, 0.04, 6).move(y=y + 0.7), pivot=p)
    for a in range(0, 360, 60):
        d.add("trim", gem(0.1, 0.34, 0.12, 4, low=0.2).move(0.42, y + 0.9, 0).rot("y", a), pivot=p, wear=0.01)
        d.add("glow", flake(0.12, 0.02, 0.02).move(x=0.41, y=y + 0.46).rot("y", a + 30), pivot=p)
    d.add("glow", gem(0.13, 0.7, 0.13, 5, low=0.2).move(y=y + 0.94), pivot=p)
    d.point("Core", (0, y + 0.8, 0))
    points(d, 0.7, y + 1.2)


@w("mistveil_thurible", "thurible", 4)
def _(d):  # a silver ball pierced with leaves, a long veil of mist trailing out of it
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=3, level=(0, 1, 0))
    d.add("grip", grip(0.6, 0.08, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.13), (0.38, 0.05)], 8)
    for a in (0, 120, 240):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("trim", chain([(0, 0.34, 0), (0.16 * c, 0.7, 0.16 * s), (0.3 * c, 0.98, 0.3 * s)], 0.15, 0.018, 3, 6), pivot=p)
    y = 1.12
    LA(d, "blade", [(y - 0.12, 0.3), (y, 0.36), (y + 0.16, 0.3), (y + 0.3, 0.12)], 9, pivot=p)
    d.add("trim", hoop(0.35, 0.07, 0.04, 16).move(y=y - 0.12), pivot=p)
    for a in range(0, 360, 60):
        d.add("trim", FP(S((-0.36, 0.0), (-0.28, 0.08), (-0.12, 0.09), (0.0, 0.0)), 0.025, 0.02, 0.012).rot("z", 22).move(0.36, y - 0.1, 0).rot("y", a), pivot=p, wear=0.01)
    d.add("glow", ico(0.2, 1).move(y=y - 0.12), pivot=p)
    LA(d, "trim", [(y - 0.52, 0.04), (y - 0.44, 0.12), (y - 0.36, 0.1)], 8, pivot=p)
    d.col("mist", (226, 240, 250))
    q = FL(d, "RingPivot", (0, y, 0), spin=(0, 12, 0), bob=0.05, period=4)
    for a, L in ((0, 1.0), (110, 0.7), (230, 0.86)):
        d.add("mist", tube([(0.28, y - 0.1, 0), (0.5, y + 0.04, 0.05), (0.46, y + 0.3, 0.14), (0.56, y + 0.3 + L * 0.4, 0.06), (0.44, y + 0.3 + L * 0.7, 0.16)], [0.03, 0.07, 0.065, 0.045, 0.004], 5).rot("y", a), pivot=q)
    d.point("Core", (0, y, 0))
    points(d, 0.6, y + 0.7)

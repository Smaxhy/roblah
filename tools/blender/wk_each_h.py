"""
WEAPON KIT, THE SECOND PACK, PART TWO (BitLeveling): more weapons of Hunter/WeaponsGate, one drawing each
(see wk_each_g.py: same pack, same rules for the pivots Shift.. and Grow..).
"""
from wk_each import *  # noqa: F401,F403
from wk_each_a import RBG, open_book  # noqa: F401
from weapons_kit import petal


def XL(d, g, prof, n=12, at=(0, 0, 0), limb="R", pivot=None, tone=None, wear=None, sz=1.0):
    """turned about X (a dish, a drum facing out): (x, r)"""
    d.add(g, lathe(prof, n, sz=sz).rot("z", -90).move(*at), limb, pivot, tone=tone, wear=wear)


def ZL(d, g, prof, n=10, at=(0, 0, 0), limb="R", pivot=None, tone=None, wear=None):
    """turned about Z (a hammer's head): (z, r), -Z ahead"""
    d.add(g, lathe([(-z, r) for z, r in prof][::-1], n).rot("x", -90).move(*at), limb, pivot, tone=tone, wear=wear)


# ── E ─────────────────────────────────────────────────────────────────────────
@w("fair_mallet", "warhammer", 1)
def _(d):  # from the strongman's bell at the fair: striped like a sweet, a brass bell under its chin
    y1 = 2.3
    shaft(d, 1, -1.2, y1, 0.095, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.2
    d.col("cream", (250, 240, 220))
    for i in range(6):
        z0 = -0.78 + 0.26 * i
        r0, r1 = (0.36 + 0.07 * abs(z0) / 0.78), (0.36 + 0.07 * abs(z0 + 0.26) / 0.78)
        ZL(d, "blade" if i % 2 == 0 else "cream", [(z0, r0), (z0 + 0.26, r1)], 12, (0, y, 0))
    for s in (1, -1):
        ZL(d, "trim", [(0.7 * s - 0.05, 0.455), (0.7 * s + 0.05, 0.455)], 12, (0, y, 0))
        d.add("glow", FP(STAR(5, 0.1, 0.24), 0.03, 0.02, 0.02).rot("y", 90).move(0, y, -0.79 * s))
    BX(d, "trim", (0.3, 0.12, 0.3), (0, y + 0.42, 0), 0.03)
    p = FL(d, "Lamp", (0, y - 0.42, -0.2), sway=(16, 0, 10), period=1.6, level=(0, -1, 0))
    LA(d, "trim", [(y - 0.78, 0.15), (y - 0.74, 0.13), (y - 0.58, 0.1), (y - 0.5, 0.03)], 9, at=(0, 0, -0.24), pivot=p)
    TB(d, "trim", [(y - 0.36, -0.2), (y - 0.52, -0.24)], 0.018, 3, pivot=p)
    d.point("StrikeFace", (0, y, -0.8)).point("HammerCore", (0, y, 0))
    points(d, y - 0.4, y, -0.7, -0.8)


@w("flagpole_lance", "lance", 1)
def _(d):  # the school's: a pennant, a cleat, a gold ball, and a railing's spike screwed on the end
    put_grip(d, 1, -0.5, 0.5, 0.09)
    LA(d, "blade", [(-1.2, 0.1), (-1.1, 0.13), (-0.5, 0.08)], 8)
    LA(d, "blade", [(0.5, 0.11), (2.2, 0.09), (3.5, 0.07)], 8)
    LA(d, "trim", [(0.48, 0.1), (0.54, 0.24), (0.62, 0.26), (0.7, 0.12)], 10)
    LA(d, "trim", [(3.46, 0.05), (3.52, 0.14), (3.62, 0.17), (3.72, 0.14), (3.78, 0.05)], 9)
    RB(d, S((3.74, 0.05), (3.92, 0.12), (4.5, 0.0)), [(3.8, 0, 0.05), (4.3, 0, 0.03)])
    BX(d, "trim", (0.1, 0.06, 0.34), (0.1, 1.1, 0), 0.02)
    TB(d, "wood", [(0.12, 1.1, -0.1), (0.12, 2.2, -0.1), (0.09, 3.4, -0.02)], 0.014, 3)
    d.soft.add("flag")
    d.col("flag", (66, 112, 196))
    d.soft.add("glow")
    p = FL(d, "Tassel", (0, 3.0, 0.08), sway=(0, 9, 6), period=2.4)
    for g, o, x in (("flag", [(3.38, 0.08), (3.24, 0.62), (2.98, 1.1), (2.9, 1.5), (2.78, 1.0), (2.56, 0.6), (2.5, 0.08)], 0.0), ):
        PL(d, g, o[::-1], 0.012, 0.014, 0.008, wear=False, pivot=p)
    PL(d, "glow", STAR(5, 0.08, 0.19, 2.96, 0.4)[::-1], 0.008, 0.024, 0.02, wear=False, pivot=p)
    points(d, 1.4, 4.5)


@w("pot_lids", "chakram", 1)
def _(d):  # the big one and the bigger one: a dome, a rim, a black knob, one dent
    y, r = 0.5, 0.6
    XL(d, "blade", [(-0.02, r), (0.03, r + 0.02), (0.05, r - 0.06), (0.13, r * 0.7), (0.19, r * 0.36), (0.21, 0.02)], 18, (0, y, 0))
    XL(d, "trim", [(-0.05, r - 0.05), (-0.03, r - 0.02), (0.02, r - 0.02)], 18, (0, y, 0))
    XL(d, "dark", [(0.2, 0.05), (0.27, 0.05), (0.3, 0.13), (0.37, 0.13), (0.4, 0.06)], 9, (0, y, 0), tone=0.5)
    XL(d, "glow", [(0.1, 0.045), (0.16, 0.045)], 7, (0, y + 0.3, 0.12))
    d.add("trim", hoop(r * 0.78, 0.03, 0.02, 18, axis="x").move(x=0.105, y=y))
    # (and an ear on either side, to carry it to the table by: nothing else in the rack has ears)
    for a in (52, -128):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        P = []
        for i in range(7):
            t = math.radians(-90 + 30 * i)
            u, v = r - 0.03 + 0.27 * math.cos(t), 0.27 * math.sin(t)
            P.append((0.01, y + u * c - v * s, u * s + v * c))
        d.add("dark", tube(P, 0.055, 6))
    RIMGRIP(d, y - r * 0.92, 0.12)
    points(d, y - 0.55 * r, y + r, -0.7 * r)


@w("skipping_rope", "whip", 1)
def _(d):  # one handle in the hand, the other on the far end, forty turns of the playground in between
    LA(d, "wood", [(-0.56, 0.05), (-0.52, 0.12), (-0.3, 0.1), (0.0, 0.085), (0.34, 0.1), (0.5, 0.09), (0.56, 0.04)], 9)
    for y in (-0.4, 0.42):
        LA(d, "trim", [(y - 0.05, 0.115), (y + 0.05, 0.115)], 9)
    p = FL(d, "Coil", (0, 0.56, 0), sway=(10, 0, 7), period=2.2, level=(0, 0, -1))
    # (three slack loops, not a coil: ropes with handles never lie flat)
    P = [(0, 0.54, 0), (0, 0.78, -0.06)]
    for i in range(25):
        a = math.radians(60 + 43 * i)
        P.append((0.05 * math.sin(i * 1.3), 0.76 + 0.24 * math.cos(a), -0.72 + (0.6 - 0.006 * i) * math.sin(a)))
    P += [(0.06, 0.72, -1.36), (0.05, 0.42, -1.6), (0.0, 0.16, -1.66)]
    d.add("blade", tube(P, 0.04, 5), pivot=p)
    for k in (5, 12, 19):
        d.add("glow", ico(0.06, 0).move(*P[k]), pivot=p)
    LA(d, "wood", [(-0.92, 0.04), (-0.88, 0.12), (-0.66, 0.1), (-0.3, 0.085), (0.12, 0.1), (0.2, 0.04)], 9, at=(0, 0, -1.66), pivot=p)
    LA(d, "trim", [(-0.78, 0.115), (-0.68, 0.115)], 9, at=(0, 0, -1.66), pivot=p)
    points(d, 0.6, 0.9, 0, -1.6)


@w("chalk_glove", "runegauntlet", 1)
def _(d):  # a teacher's: four sticks of chalk held ready, the board rubber strapped behind the knuckles
    q = KN(d)
    for i, c in enumerate(((250, 248, 240), (255, 170, 180), (150, 210, 255), (255, 232, 130))):
        g = "chalk%d" % i
        d.col(g, c)
        z = (i - 1.5) * 0.26
        d.add(g, lathe([(-0.62 - 0.1 * (i % 2), 0.05), (-0.56 - 0.1 * (i % 2), 0.066), (0.1, 0.066)], 7).rot("z", -7).move(q + 0.05, -0.12, z))
    d.add("wood", box(0.12, 0.26, 0.96, 0.03).move(q + 0.12, 0.3, 0))
    d.col("felt", (70, 74, 88))
    d.soft.add("felt")
    for i in range(5):
        d.add("felt", box(0.14, 0.22, 0.17, 0.02).move(q + 0.23, 0.3, (i - 2) * 0.185))
    d.add("trim", shell(0.52, 0.6, q + 0.02, q + 0.02))
    d.add("glow", ribs([[(0, 0.66, -0.26), (0, 0.82, -0.1), (0, 0.66, 0.06)], [(0, 0.82, 0.14), (0, 0.66, 0.3)], [(0, 0.82, 0.3), (0, 0.66, 0.14)]], 0.04, 0.012, two=False).move(x=q + 0.0))


@w("wing_mirror", "mirror", 1)
def _(d):  # off a bus: the arm it hung by is the handle, and there are always more of them in it than behind you
    d.info["view"] = "face"
    o = C((0.72, -0.5), (0.82, 0.0), (0.66, 0.44), (0.1, 0.56), (-0.34, 0.4), (-0.42, -0.1), (-0.2, -0.5), (0.3, -0.6), n=2)
    o = smooth([(0.72, -0.5), (0.82, 0.0), (0.66, 0.44), (0.1, 0.56), (-0.34, 0.4), (-0.42, -0.1), (-0.2, -0.5), (0.3, -0.6)], 2, closed=True)[:-1]
    if area2(o) < 0:
        o = o[::-1]
    PL(d, "blade", o, 0.05, 0.13, 0.08)
    i_ = inset(o, 0.09)
    d.add("glow", plate(i_, 0.03, 0.15, 0.13), tone=0.82)
    ln = [(0.14, -0.4, 0.16)]
    d.add("dark", ribs([[(0.158, 0.62, -0.1), (0.158, 0.3, 0.06), (0.158, 0.38, 0.2), (0.158, 0.02, 0.36)], [(0.158, 0.3, 0.06), (0.158, 0.06, -0.2)]], 0.018, 0.006), tone=0.6)
    TB(d, "blade", C((-0.3, 0.1), (-0.52, 0.12), (-0.62, 0.0), (-0.7, 0.0), n=1), 0.11, 7)
    d.add("grip", lathe([(-1.32, 0.09), (-0.68, 0.085)], 8))
    LA(d, "blade", [(-1.42, 0.06), (-1.38, 0.13), (-1.3, 0.13), (-1.28, 0.08)], 8)
    p = FL(d, "Tassel", (0, -1.4, 0), sway=(12, 0, 10), period=1.8)
    for k, c in enumerate(((220, 70, 60), (250, 210, 80))):
        d.col("wire%d" % k, c)
        TB(d, "wire%d" % k, C((-1.38, 0.03 * k), (-1.6, 0.1 - 0.16 * k), (-1.8 + 0.12 * k, 0.05 - 0.1 * k)), 0.018, 3, pivot=p)
    d.point("Core", (0.14, 0.2, 0)).point("Tip", (0, 0.82, 0))


# ── D ─────────────────────────────────────────────────────────────────────────
@w("harbor_cutlass", "falchion", 2)
def _(d):  # a brass bowl over the whole hand, a blade that gets wider the further it goes from you
    HI(d, 0.5, 0.08, pom="ball")
    d.add("trim", lathe([(0.34, 0.5), (0.4, 0.47), (0.5, 0.32), (0.56, 0.06)], 12, sz=0.9).move(z=-0.06), wear=0.01)
    PL(d, "trim", ST(C((0.36, -0.5), (0.0, -0.6), (-0.4, -0.46), (-0.54, -0.1)), [0.12, 0.1, 0.07, 0.05]), 0.02, 0.05, 0.03)
    BL(d, [(0.54, 0.1), (0.54, -0.12), (1.0, -0.16), (1.7, -0.36), (2.3, -0.66), (2.52, -0.62), (2.86, 0.02), (2.44, 0.0), (2.2, 0.12), (1.4, 0.16)], 0.055, 0.1)
    LN(d, C((0.8, 0.03), (1.5, 0.04), (2.16, -0.06)), x=0.056, w=0.045, g="dark", tone=0.6)
    LN(d, [(1.86, -0.24), (1.98, -0.14)], [(2.02, -0.3), (2.14, -0.2)], x=0.056, w=0.03)
    d.soft.add("cloth")
    PL(d, "cloth", ST(C((-0.56, 0.02), (-0.8, 0.16), (-1.02, 0.1)), [0.05, 0.07, 0.06, 0.03, 0.0]), 0.01, 0.014, 0.008, wear=False)
    d.info["oneEdge"] = True
    points(d, 1.0, 2.8, -0.16, -0.3)


@w("icicle_dagger", "dagger", 2)
def _(d):  # broken off a roof in one piece, somebody's red scarf round the end of it
    d.soft.add("scarf")
    d.col("scarf", (206, 60, 62))
    HI(d, 0.46, 0.085, pom=False)
    for k in range(5):
        LA(d, "scarf", [(-0.44 + 0.18 * k, 0.1), (-0.36 + 0.18 * k, 0.125), (-0.28 + 0.18 * k, 0.1)], 7)
    rng = random.Random(5)
    R = []
    for i, (y, r) in enumerate(((0.44, 0.17), (0.62, 0.21), (0.84, 0.15), (1.02, 0.165), (1.28, 0.1), (1.46, 0.11), (1.8, 0.05), (2.06, 0.004))):
        dx, dz = 0.03 * rng.uniform(-1, 1), 0.04 * rng.uniform(-1, 1)
        R.append([[dx + r * math.cos(math.pi * k / 3 + 0.2 * i), y, dz + r * math.sin(math.pi * k / 3 + 0.2 * i)] for k in range(6)])
    d.add("blade", loft(R), wear=wearing(2))
    for z, L, a in ((-0.22, 0.52, -12), (0.24, 0.66, 14), (-0.34, 0.3, -22), (0.36, 0.34, 26)):
        d.add("blade", lathe([(0, 0.085), (L * 0.4, 0.06), (L, 0.003)], 5).rot("x", a).move(0, 0.42, z * 0.7), tone=0.9)
    LA(d, "glow", [(0.4, 0.2), (0.46, 0.25), (0.52, 0.19)], 8)
    PL(d, "scarf", ST(C((-0.4, 0.08), (-0.62, 0.24), (-0.98, 0.22), (-1.2, 0.34)), [0.06, 0.09, 0.09, 0.09, 0.09, 0.1, 0.1]), 0.01, 0.02, 0.014, wear=False)
    for k in range(4):
        TB(d, "scarf", [(-1.18, 0.24 + 0.06 * k), (-1.32, 0.26 + 0.07 * k)], 0.014, 3)
    points(d, 0.7, 2.06)


@w("chainring_stars", "shuriken", 2)
def _(d):  # the front sprocket of somebody's racing bike, and a hand's length of its chain
    y, r = 0.66, 0.62
    n = 26
    o = []
    for i in range(n):
        for u, q in ((0.0, r - 0.06), (0.3, r + 0.04), (0.55, r + 0.04), (0.85, r - 0.06)):
            a = 2 * math.pi * (i + u) / n
            o.append((y + q * math.cos(a), q * math.sin(a)))
    holes = []
    for k in range(5):
        a0 = 72 * k + 9
        holes.append([(y + q * math.cos(math.radians(a)), q * math.sin(math.radians(a))) for q, a in [(0.48, a0 + 54 * j / 5) for j in range(6)] + [(0.24, a0 + 44), (0.24, a0 + 10)]])
    PL(d, "blade", o, 0.03, 0.04, 0.02, holes)
    for k in range(5):
        a = math.radians(72 * k)
        for s in (1, -1):
            d.add("trim", ico(0.05, 0).move(0.045 * s, y + 0.4 * math.cos(a), 0.4 * math.sin(a)))
    d.add("trim", hoop(0.13, 0.12, 0.06, 10, axis="x").move(y=y), wear=0.011)
    d.add("glow", hoop(0.2, 0.1, 0.02, 14, axis="x").move(y=y))
    p = FL(d, "Tassel", (0, y - r + 0.02, 0.1), sway=(10, 0, 8), period=1.8)
    d.add("trim", chain([(0, y - r + 0.06, 0.16), (0, y - r - 0.2, 0.3), (0, y - r - 0.6, 0.32)], 0.13, 0.024, 3, 6), pivot=p)
    points(d, y - 0.4, y + r)


@w("heron_quill", "quill", 2)
def _(d):  # one long grey feather and the black crest plume that goes with it, a glass inkpot for a counterweight
    HI(d, 0.45, 0.055, pom=False)
    LA(d, "dark", [(-0.98, 0.09), (-0.94, 0.16), (-0.7, 0.17), (-0.6, 0.09), (-0.5, 0.09), (-0.48, 0.12), (-0.44, 0.12)], 8, tone=0.45)
    LA(d, "glow", [(-0.95, 0.165), (-0.76, 0.175)], 8)
    ln = C((0.44, 0.0), (1.1, 0.12), (1.9, 0.06), (2.7, -0.42), n=3)
    # (the vane in slips, each overlapping the last)
    for i in range(12):
        u = 0.2 + 0.062 * i
        k = u * (len(ln) - 1)
        a, b = ln[int(k)], ln[min(len(ln) - 1, int(k) + 1)]
        f = k - int(k)
        y, z = a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f
        L = 0.5 * math.sin(math.pi * min(1, 0.22 + 0.78 * u)) + 0.1
        for s in (1, -1):
            q = L * (1.0 if s < 0 else 0.6)
            PL(d, "blade", [(y - 0.03, z), (y + 0.14, z + 0.02 * s), (y + 0.3 + q * 0.5, z + q * 0.8 * s), (y + 0.12 + q * 0.4, z + q * 0.86 * s)][::s], 0.02, 0.018 + 0.002 * (i % 2), 0.006, tone=0.86 + 0.14 * (i % 2), wear=False)
    TB(d, "trim", ln, [0.045 - 0.004 * i for i in range(len(ln))], 5)
    SP(d, "dark", C((0.6, 0.06), (1.3, 0.5), (2.2, 0.62), (2.9, 0.4), n=1), 0.09, 0.03)
    points(d, 0.6, 2.7, 0, -0.42)


@w("kite_bow", "recurve", 2)
def _(d):  # two spars and a paper kite that wanted to go further than the string: its tail still does
    H, zs = 1.62, 0.42
    BOW(d, H, zs, r=0.08)
    LIMB(d, [(0.26, 0.0), (0.8, -0.16), (1.3, 0.04), (H + 0.12, 0.44)], [0.13, 0.11, 0.09, 0.05], 0.12, "wood", wear=False)
    for s in (1, -1):
        TB(d, "wood", [(0.52 * s, 0.1), (0.98 * s, -0.98)], [0.035, 0.028], 5)
    d.soft |= {"red", "sail"}
    d.col("sail", (250, 206, 90)).col("red", (226, 78, 74))
    for s in (1, -1):
        a, b, c_, e = (0.34 * s, -0.1), (0.98 * s, -0.96), (1.56 * s, 0.2), (0.86 * s, -0.14)
        for g, o in (("red", [a, b, e]), ("sail", [e, b, c_])):
            if area2(o) < 0:
                o = o[::-1]
            PL(d, g, o, 0.012, 0.016, 0.01, wear=False)
        TB(d, "trim", [a, b, c_], 0.016, 3)
    p = FL(d, "Tassel", (0, -0.98, -0.96), sway=(14, 6, 10), period=2.0, level=(0, -1, 0))
    T = C((-0.98, -0.96), (-1.4, -1.1), (-1.9, -0.86), (-2.3, -1.04), n=3)
    TB(d, "trim", T, 0.012, 3, pivot=p)
    for i, k in enumerate((2, 4, 6, 8)):
        y, z = T[k]
        for s in (1, -1):
            d.add("glow" if i % 2 else "red", FP([(0.0, 0.0), (0.08, 0.17 * s), (-0.08, 0.17 * s)][::-s], 0.01, 0.01, 0.006).move(0, y, z), pivot=p)


@w("three_small_slimes", "bolas", 2)
def _(d):  # they are fine. They like the spinning
    HI(d, 0.3, 0.088, pom="ring")
    for i, (a, L, r, g, c) in enumerate(((20, 1.0, 0.24, "blade", None), (140, 1.34, 0.28, "pink", (255, 150, 190)), (260, 1.62, 0.2, "sky", (120, 200, 255)))):
        if c:
            d.col(g, c)
        d.soft.add(g)
        p = FL(d, "Ball%d" % i if i else "Ball", (0, 0.28, 0), sway=(8 + 3 * i, 0, 10 - 2 * i), period=1.8 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a))
        d.add("trim", tube([(0, 0.26, 0), (x * 0.5, L * 0.6, z * 0.5), (x, L, z)], 0.022, 4), pivot=p)
        # (a drop hanging from its string: round below, a tail above)
        y = L + r * 1.1
        d.add(g, lathe([(y - 1.3 * r, 0.02), (y - 0.8 * r, 0.4 * r), (y - 0.2 * r, 0.92 * r), (y + 0.3 * r, 1.04 * r), (y + 0.7 * r, 0.8 * r), (y + 0.95 * r, 0.05)], 10).move(x, 0, z), pivot=p)
        for s in (1, -1):
            d.add("dark", ico(r * 0.17, 1).move(x + 0.42 * r * s, y + 0.12 * r, z - 0.9 * r), pivot=p, tone=0.25)
            d.add("glow", ico(r * 0.06, 0).move(x + 0.42 * r * s + 0.02, y + 0.04 * r, z - 1.05 * r), pivot=p)
        d.add("dark", tube([(x + 0.14 * r * q, y + 0.42 * r - 0.08 * r * abs(q), z - 0.98 * r) for q in (-1, 0, 1)], 0.012, 3), pivot=p, tone=0.25)
    points(d, 0.4, 1.9)


@w("suitcase_buckler", "buckler", 2)
def _(d):  # left on a Gate's platform with a label nobody could read; it has stopped everything since
    F.arming(d, 2, "sword")
    o = [(0.62, -0.86), (0.7, -0.78), (0.7, 0.78), (0.62, 0.86), (-0.62, 0.86), (-0.7, 0.78), (-0.7, -0.78), (-0.62, -0.86)]
    SH(d, o[::-1] if area2(o) < 0 else o, 0.2, 0.05, 0.16, curve=0.0)
    d.add("blade", box(0.12, 1.28, 1.6, 0.05).move(x=0.05), "L", wear=wearing(2))
    for z in (-0.46, 0.46):
        d.add("grip", box(0.05, 1.44, 0.14, 0.015).move(0.22, 0, z), "L")
        d.add("trim", box(0.05, 0.16, 0.2, 0.015).move(0.255, 0.3, z), "L")
    for y in (-0.6, 0.6):
        for z in (-0.76, 0.76):
            d.add("trim", box(0.12, 0.24, 0.24, 0.04).move(0.17, y, z), "L", wear=0.011)
    d.add("grip", tube([(0.08, 0.7, -0.24), (0.08, 0.86, -0.2), (0.08, 0.9, 0.0), (0.08, 0.86, 0.2), (0.08, 0.7, 0.24)], 0.05, 6), "L")
    for g, c, y, z, q in (("lab0", (230, 90, 70), 0.1, 0.04, NG(12, 0.24)), ("lab1", (240, 236, 220), -0.36, -0.08, [(0.13, -0.24), (0.13, 0.24), (-0.13, 0.24), (-0.13, -0.24)])):
        d.col(g, c)
        d.soft.add(g)
        d.add(g, FP(q, 0.012, 0.01, 0.008).rot("x", 12 if g == "lab1" else 0).move(0.215, y, z), "L")
    d.add("glow", FP(STAR(4, 0.05, 0.16), 0.02, 0.01, 0.012).move(0.225, 0.1, 0.04), "L")


@w("snow_shovel", "bardiche", 2)
def _(d):  # its edge has been filed every winter since the big one
    top = PO(d, 1.55, 2.2, 0.085, off=0.95)
    TB(d, "grip", C((-1.5, 0.0), (-1.72, 0.2), (-2.0, 0.22), (-2.04, 0.0), (-2.0, -0.22), (-1.72, -0.2), (-1.5, 0.0), n=1), 0.06, 6)
    # (the scoop: three slats bent forward, a steel lip)
    prof = [(top - 0.1, 0.0), (top + 0.3, 0.05), (top + 0.8, -0.03), (top + 1.2, -0.17)]
    for g, zc, hw in (("blade", 0.0, 0.76), ):
        R = []
        for y, x in prof:
            q = hw * (0.55 + 0.45 * min(1, (y - top + 0.1) / 0.5))
            R.append([[x - 0.035, y, -q], [x + 0.1, y, -q - 0.02], [x + 0.03, y, -q + 0.1], [x + 0.03, y, q - 0.1], [x + 0.1, y, q + 0.02], [x - 0.035, y, q]])
        d.add(g, loft(R), wear=wearing(2))
    for z in (-0.4, 0.0, 0.4):
        TB(d, "blade", [(x + 0.045, y, z) for y, x in prof[1:]], 0.026, 4, tone=0.8)
    y, x = prof[-1]
    d.add("trim", loft([[[x - 0.045, y - 0.12, -0.78], [x + 0.055, y - 0.1, -0.78], [x + 0.055, y - 0.1, 0.78], [x - 0.045, y - 0.12, 0.78]], [[x - 0.05, y + 0.14, -0.8], [x - 0.044, y + 0.14, -0.8], [x - 0.044, y + 0.14, 0.8], [x - 0.05, y + 0.14, 0.8]]]))
    BX(d, "trim", (0.2, 0.4, 0.24), (0, top - 0.1, 0), 0.03)
    for z in (-0.5, 0.2, 0.56):
        d.add("glow", ico(0.12, 0).scale(0.6, 0.7, 1.3).move(x + 0.06, y - 0.2 + 0.1 * z, z))
    points(d, top + 0.3, top + 1.3, -0.7, -0.7)


@w("acorn_beads", "beads", 2)
def _(d):  # every squirrel in the park knows who has these
    put_grip(d, 2, -0.2, 0.2, 0.075)
    p = FL(d, "Loop", (0, 0.2, 0), sway=(10, 0, 8), period=2.6, level=(0, 1, 0))
    def acorn(k):
        return (lathe([(-0.15 * k, 0.01), (-0.1 * k, 0.05 * k), (0.0, 0.092 * k), (0.06 * k, 0.09 * k)], 7), lathe([(0.03 * k, 0.11 * k), (0.09 * k, 0.1 * k), (0.13 * k, 0.03 * k), (0.2 * k, 0.018 * k)], 7))
    n = 10
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        nut, cup = acorn(1.15)
        put = lambda q: q.rot("x", -math.degrees(a) + 90 + (20 if i % 2 else -16)).move(0, 0.76 - 0.6 * math.cos(a), 0.4 * math.sin(a))
        d.add("blade", put(nut), pivot=p)
        d.add("trim", put(cup), pivot=p)
    TB(d, "cloth", [(0, 0.76 - 0.6 * math.cos(2 * math.pi * i / 16), 0.4 * math.sin(2 * math.pi * i / 16)) for i in range(16)], 0.016, 3, pivot=p, closed=True)
    nut, cup = acorn(2.0)
    d.add("glow", nut.scale(1, -1, 1).move(y=1.58), pivot=p)
    d.add("trim", cup.scale(1, -1, 1).move(y=1.58), pivot=p)
    d.col("leaf", (226, 130, 50))
    d.soft.add("leaf")
    leaf = [(0.0, 0.0), (0.06, 0.05), (0.12, 0.14), (0.18, 0.09), (0.26, 0.2), (0.33, 0.11), (0.42, 0.2), (0.47, 0.08), (0.6, 0.0)]
    for s in (1, -1):
        d.add("leaf", FP(leaf + [(y, -z) for y, z in leaf[-2:0:-1]], 0.012, 0.01, 0.008).rot("x", 118 * s).move(0.03 * s, 1.36, 0), pivot=p)
    d.point("Core", (0, 1.58, 0))
    points(d, 0.4, 1.86)


@w("ceiling_lamp", "spear", 2)
def _(d):  # a street lamp from a street that hung the other way up; it still comes on at dusk
    top = PO(d, 1.75, 2.35, 0.08, off=1.2)
    LA(d, "blade", [(-1.86, 0.2), (-1.8, 0.22), (-1.7, 0.13), (-1.62, 0.15), (-1.5, 0.09)], 8)
    for k in range(4):
        LA(d, "blade", [(1.75 + 0.12 * k, 0.09), (1.8 + 0.12 * k, 0.12), (1.85 + 0.12 * k, 0.09)], 8)
    TB(d, "blade", [(top - 0.14, -0.42), (top - 0.14, 0.42)], 0.035, 5)
    for s in (1, -1):
        d.add("blade", ico(0.06, 0).move(0, top - 0.14, 0.42 * s))
        TB(d, "blade", C((top - 0.14, 0.3 * s), (top - 0.34, 0.24 * s), (top - 0.42, 0.07 * s)), 0.024, 4)
    LA(d, "blade", [(top - 0.1, 0.1), (top, 0.18), (top + 0.06, 0.2)], 6, turn=0.5)
    for k in range(6):
        d.add("blade", tube([(0.19, top + 0.06, 0), (0.3, top + 0.62, 0)], 0.02, 4).rot("y", 60 * k + 30))
    d.add("glow", lathe([(top + 0.07, 0.14), (top + 0.6, 0.25)], 6), tone=0.9)
    LA(d, "blade", [(top + 0.6, 0.35), (top + 0.66, 0.36), (top + 0.84, 0.2), (top + 0.92, 0.08), (top + 0.98, 0.12), (top + 1.04, 0.05)], 6)
    RB(d, S((top + 1.0, 0.05), (top + 1.16, 0.13), (top + 1.8, 0.0)), [(top + 1.06, 0, 0.05), (top + 1.6, 0, 0.03)], g="trim")
    points(d, top + 0.3, top + 1.8)
    d.point("Core", (0, top + 0.34, 0))


# ── C ─────────────────────────────────────────────────────────────────────────
@w("rainline", "katana", 3)
def _(d):  # three lines of rain falling side by side; the guard is the ring the first drop makes
    HI(d, 0.62, 0.075, pom="disc")
    for r, w_ in ((0.34, 0.035), (0.24, 0.03), (0.13, 0.03)):
        d.add("trim" if r != 0.24 else "glow", hoop(r, 0.05, w_, 18, axis="y").move(y=0.66 + 0.02 * (r < 0.3)), wear=0.01 if r != 0.24 else None)
    for k in range(3):
        d.add("trim", box(0.03, 0.03, 0.66).rot("y", 60 * k).move(y=0.65))
    BL(d, ST(C((0.68, 0.02), (1.8, -0.04), (3.0, 0.0), (3.72, 0.14)), [0.055, 0.065, 0.068, 0.065, 0.06, 0.05, 0.0]), 0.034, 0.05)
    BL(d, ST(C((1.02, 0.17), (1.9, 0.12), (2.7, 0.17)), [0.0, 0.035, 0.038, 0.03, 0.0]), 0.02, 0.03, g="glow")
    BL(d, ST(C((1.5, -0.18), (2.3, -0.18), (3.16, -0.08)), [0.0, 0.034, 0.036, 0.03, 0.0]), 0.02, 0.03, tone=0.86)
    p = FL(d, "Shards", (0, 1.0, 0), bob=0.12, period=1.5)
    for y, z, r in ((0.98, -0.16, 0.05), (1.34, 0.26, 0.04), (2.9, 0.26, 0.045), (3.36, -0.12, 0.04)):
        d.add("glow", lathe([(y - r, 0.01), (y - 0.5 * r, 0.8 * r), (y + 0.2 * r, 0.8 * r), (y + 2.4 * r, 0.003)], 6).move(z=z), pivot=p)
    d.info["oneEdge"] = True
    points(d, 0.9, 3.72, -0.06, 0.14)


@w("school_slate", "tablet", 3)
def _(d):  # it keeps count. It always kept count
    d.info["view"] = "face"
    o = [(0.62, -0.5), (0.62, 0.5), (-0.6, 0.5), (-0.6, -0.5)]
    if area2(o) < 0:
        o = o[::-1]
    d.add("blade", plate(o, 0.02, 0.05, 0.04), wear=None, tone=0.8)
    d.add("wood", plate([(y * 1.14, z * 1.16) for y, z in o], 0.03, 0.085, 0.05, [inset(o, 0.03)], hole_bevel=0.02))
    for y in (0.62, -0.61):
        for z in (0.51, -0.51):
            d.add("trim", box(0.2, 0.17, 0.17, 0.03).move(0, y, z), wear=0.01)
    # (four strokes and the fifth across them: they come up one by one)
    for i in range(5):
        p = FL(d, "Grow%d" % (i + 1), (0, 0, 0))
        ln = [(0.34, -0.27 + 0.17 * i), (-0.12, -0.3 + 0.17 * i)] if i < 4 else [(-0.06, -0.4), (0.26, 0.36)]
        LN(d, ln, x=0.052, w=0.05, lift=0.012, pivot=p)
    LN(d, C((-0.3, -0.34), (-0.36, 0.0), (-0.3, 0.3)), x=0.052, w=0.024, g="trim")
    p = FL(d, "Lamp", (0, -0.68, 0.4), sway=(12, 0, 9), period=2.0, level=(0, -1, 0))
    TB(d, "cloth", [(-0.68, 0.4), (-0.98, 0.44)], 0.014, 3, pivot=p)
    d.col("sponge", (250, 214, 110))
    d.soft.add("sponge")
    d.add("sponge", box(0.16, 0.2, 0.28, 0.05).move(0, -1.08, 0.44), pivot=p)
    d.add("glow", lathe([(-0.2, 0.035), (0.16, 0.04)], 6).rot("x", 80).move(0.0, 0.76, -0.1))
    d.point("Core", (0.1, 0.1, 0)).point("Tip", (0, 0.72, 0))


@w("fishbone_longbow", "longbow", 3)
def _(d):  # a head at one end, a tail at the other, and it still bends like a fish turning
    H, zs = 1.95, 0.5
    BOW(d, H - 0.1, zs, L=2.0)
    P = C((0.26, -0.02), (0.8, -0.18), (1.4, -0.06), (H, 0.42), n=2)
    for s in (1, -1):
        for i in range(len(P) - 1):
            a, b = P[i], P[i + 1]
            for u in (0.25, 0.75):
                y, z = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u
                r = 0.085 - 0.004 * (i * 2 + u)
                d.add("blade", lathe([(-0.09, r * 0.6), (-0.06, r), (0.0, r * 0.55), (0.06, r), (0.09, r * 0.6)], 7).rot("x", math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))).move(0, y * s, z) if s > 0 else lathe([(-0.09, r * 0.6), (-0.06, r), (0.0, r * 0.55), (0.06, r), (0.09, r * 0.6)], 7).rot("x", -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))).move(0, y * s, z))
        for i in range(6):
            u = 0.12 + 0.13 * i
            k = u * (len(P) - 1)
            a = P[int(k)]
            L = 0.62 * math.sin(math.pi * (0.3 + 0.62 * u))
            SP(d, "trim", [(a[0] * s, a[1] - 0.04), ((a[0] + 0.1) * s, a[1] - 0.04 - L * 0.55), ((a[0] + 0.3) * s, a[1] - 0.04 - L)], 0.05, 0.04, wear=False)
    # (the head above, an eye of light; the tail below)
    y, z = P[-1]
    PL(d, "blade", [(y - 0.1, z + 0.14), (y - 0.12, z - 0.2), (y + 0.2, z - 0.3), (y + 0.62, z - 0.16), (y + 0.34, z - 0.06), (y + 0.56, z + 0.04), (y + 0.24, z + 0.18)][::-1], 0.05, 0.07, 0.02, [NG(8, 0.055, y + 0.16, z - 0.08)])
    d.add("glow", ico(0.06, 1).move(0, y + 0.16, z - 0.08))
    for k in range(5):
        SP(d, "trim", [(-y + 0.04, z), (-y - 0.3, z - 0.2 + 0.1 * k), (-y - 0.62 + 0.05 * abs(k - 2) * -1, z - 0.42 + 0.21 * k)], 0.05, 0.035, wear=False)


@w("anvil_maul", "hammer", 3)
def _(d):  # an apprentice's anvil on the apprentice's broom handle; the face of it never quite cools
    HA(d, 1.5, r=0.088, pom="ring")
    y = 1.5
    BX(d, "blade", (0.44, 0.36, 0.72), (0, y + 0.26, -0.04), 0.04)
    d.add("blade", horn([(0, y + 0.3, 0.3), (0, y + 0.3, 0.66), (0, y + 0.36, 1.02)], [0.3, 0.22, 0.02], [0.36, 0.26, 0.02], n=8), wear=wearing(3))
    BX(d, "blade", (0.3, 0.26, 0.4), (0, y + 0.0, 0.0), 0.05, tone=0.86)
    d.add("blade", box(0.5, 0.14, 0.8, 0.04, top=(0.7, 0.7)).scale(1, -1, 1).move(0, y - 0.16, 0) if False else box(0.5, 0.14, 0.8, 0.04).move(0, y - 0.16, 0), wear=wearing(3))
    BX(d, "glow", (0.46, 0.06, 0.6), (0, y + 0.47, -0.08), 0.02)
    BX(d, "glow", (0.36, 0.28, 0.05), (0, y + 0.26, -0.42), 0.02)
    for a in (0, 1):
        TB(d, "trim", [(-0.24 + 0.48 * a, y - 0.24, -0.3), (0.0, y - 0.46, -0.02), (0.24 - 0.48 * a, y - 0.24, 0.28)], 0.03, 5)
    LA(d, "trim", [(y - 0.6, 0.1), (y - 0.5, 0.13), (y - 0.36, 0.12), (y - 0.24, 0.17)], 8)
    d.point("StrikeFace", (0, y + 0.26, -0.45)).point("HammerCore", (0, y + 0.2, 0))
    points(d, y, y + 0.5, -0.4, -0.45)


@w("moth_daggers", "daggers", 3)
def _(d):  # two moths asleep on two needles; they open their wings when somebody is quick
    HI(d, r=0.072, pom="drop")
    d.soft |= {"fur", "wing2"}
    d.col("fur", (240, 228, 206)).col("wing2", (190, 160, 190))
    for i in range(4):
        LA(d, "fur", [(0.46 + 0.09 * i, 0.09), (0.5 + 0.09 * i, 0.135 - 0.012 * i), (0.55 + 0.09 * i, 0.08)], 8)
    RB(d, S((0.8, 0.05), (1.0, 0.095), (1.7, 0.06), (2.05, 0.0)), [(0.86, 0, 0.05), (1.9, 0, 0.025)])
    for nm, s in (("ShiftA", 1), ("ShiftB", -1)):
        p = FL(d, nm, (0, 0.6, 0.06 * s))
        up = [(0.56, 0.08), (0.74, 0.16), (1.06, 0.44), (1.16, 0.78), (1.02, 0.86), (0.78, 0.74), (0.6, 0.5), (0.5, 0.26)]
        lo = [(0.54, 0.08), (0.5, 0.3), (0.4, 0.52), (0.2, 0.62), (0.12, 0.5), (0.22, 0.26), (0.42, 0.1)]
        for g, o in (("trim", up), ("wing2", lo)):
            o = [(y, z * s) for y, z in o]
            if area2(o) < 0:
                o = o[::-1]
            PL(d, g, o, 0.02, 0.022, 0.008, pivot=p, wear=False)
        d.add("glow", FP(NG(10, 0.085, 0.86, 0.6 * s), 0.03, 0.02, 0.02), pivot=p)
        d.add("dark", FP(NG(8, 0.04, 0.86, 0.6 * s), 0.038, 0.01, 0.03), pivot=p, tone=0.4)
        d.add("glow", FP(NG(8, 0.05, 0.3, 0.44 * s), 0.03, 0.01, 0.02), pivot=p)
        q = C((0.84, 0.05 * s), (1.0, 0.2 * s), (1.24, 0.26 * s))
        TB(d, "fur", q, 0.016, 3)
        for j in range(1, 4):
            y, z = q[j]
            TB(d, "fur", [(y, z), (y + 0.1, z + 0.09 * s)], 0.01, 3)
    points(d, 0.9, 2.05)

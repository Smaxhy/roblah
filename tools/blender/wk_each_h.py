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


# ── B ─────────────────────────────────────────────────────────────────────────
@w("stag_katars", "katar", 4)
def _(d):  # a stag beetle on each fist: its shell over the hand, its jaws ahead of it
    q = 0.57
    d.add("grip", shell(0.24, 0.62, q, q))
    d.add("trim", shell(0.3, 0.38, q + 0.03, q + 0.03))
    # (the wing cases, split down the middle; the head)
    for s in (1, -1):
        d.add("blade", loft([[[q + 0.02, 0.62, 0.02 * s], [q + 0.02, 0.6, 0.44 * s], [q + 0.1, 0.6, 0.34 * s], [q + 0.14, 0.62, 0.04 * s]], [[q + 0.04, 0.2, 0.02 * s], [q + 0.02, 0.2, 0.62 * s], [q + 0.24, 0.2, 0.4 * s], [q + 0.3, 0.2, 0.04 * s]], [[q + 0.02, -0.12, 0.02 * s], [q + 0.0, -0.12, 0.56 * s], [q + 0.16, -0.12, 0.36 * s], [q + 0.2, -0.12, 0.04 * s]]][::s]), wear=wearing(4))
    d.add("trim", box(0.3, 0.26, 0.9, 0.06).move(q + 0.02, -0.24, 0), wear=0.011)
    for s in (1, -1):
        d.add("glow", ico(0.09, 1).move(q + 0.14, -0.26, 0.36 * s))
    for nm, s in (("ShiftA", 1), ("ShiftB", -1)):
        p = FL(d, nm, (q, -0.34, 0.3 * s))
        P = [(q, y, z * s) for y, z in C((-0.32, 0.3), (-0.62, 0.62), (-1.1, 0.72), (-1.5, 0.44), (-1.66, 0.14), n=2)]
        m = len(P)
        d.add("blade", horn(P, [0.26 * (1 - (i / (m - 1)) ** 2) + 0.01 for i in range(m)], [0.2 * (1 - (i / (m - 1)) ** 2) + 0.01 for i in range(m)]), pivot=p, wear=wearing(4))
        for a, b in (((-0.96, 0.64), (-0.92, 0.3)), ((-1.28, 0.56), (-1.2, 0.32))):
            d.add("trim", horn([(q, a[0], a[1] * s), (q, (a[0] + b[0]) / 2 - 0.03, (a[1] + b[1]) / 2 * s), (q, b[0], b[1] * s)], [0.16, 0.1, 0.01], [0.12, 0.08, 0.01]), pivot=p)
    for s in (1, -1):
        d.add("trim", tube([(q + 0.1, -0.36, 0.1 * s), (q + 0.34, -0.52, 0.2 * s), (q + 0.4, -0.74, 0.14 * s)], [0.02, 0.018, 0.026], 4))
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.4, 0)).point("Tip", (q, -1.62, 0)).point("EdgeTip", (q, -1.4, 0.5)).point("EdgeBase", (q, -0.5, 0.5))


@w("kaleidoscope", "prism", 4)
def _(d):  # a brass tube and, always just ahead of it, whatever it is showing you now
    p = FL(d, "Core", (0, 0, 0), sway=(6, 0, 10), bob=0.05, period=4)
    T = lambda q: q.rot("x", 62)
    d.add("blade", T(lathe([(-0.74, 0.12), (-0.7, 0.17), (-0.3, 0.18), (0.1, 0.24), (0.4, 0.27)], 12)), pivot=p, wear=wearing(4))
    for y, r in ((-0.68, 0.2), (-0.26, 0.21), (0.08, 0.27), (0.4, 0.32)):
        d.add("trim", T(hoop(r, 0.07, 0.04, 14).move(y=y)), pivot=p, wear=0.01)
    d.add("dark", T(lathe([(-0.76, 0.02), (-0.75, 0.1)], 10)), pivot=p, tone=0.3)
    q = FL(d, "RingPivot", (0, 0.3, 0.56), spin=(0, 0, 0), sway=(0, 0, 60), period=6)
    cols = ((236, 84, 110), (255, 190, 70), (110, 214, 130), (80, 170, 250), (176, 110, 240), (255, 240, 190))
    for i, c in enumerate(cols):
        g = "pane%d" % i
        d.col(g, c)
        d.soft.add(g)
        for r0, r1, w_, t in ((0.06, 0.46, 0.15, 0.0), (0.4, 0.72, 0.1, 30)):
            pane = FP([(r0, 0.0), ((r0 + r1) / 2, w_), (r1, 0.0), ((r0 + r1) / 2, -w_)], 0.02, 0.012, 0.012).rot("x", 60 * i + t).rot("y", 90)
            d.add(g, T(pane.rot("x", -90).move(y=0.62 + (0.1 if t else 0))), pivot=q)
    d.add("glow", T(gem(0.16, 0.24, 0.16, 6).move(y=0.62)), pivot=q)
    d.point("Tip", (0, 0.6, 0.6))


@w("paperknife", "spellblade", 4)
def _(d):  # a letter opener as long as a sword, its point a pen's; pages come loose behind it as it goes
    d.col("paper", (244, 238, 220))
    d.soft.add("paper")
    HI(d, 0.5, 0.074, pom=False)
    LA(d, "trim", [(-0.66, 0.03), (-0.62, 0.11), (-0.54, 0.12), (-0.5, 0.07)], 8)
    # (the guard: a page rolled at both ends)
    PL(d, "paper", [(0.5, -0.5), (0.5, 0.5), (0.7, 0.5), (0.7, -0.5)][::-1], 0.012, 0.05, 0.04, wear=False)
    for s in (1, -1):
        d.add("paper", tube([(0, 0.6 + 0.12 * math.cos(a) * (1 - a / 14), (0.52 + 0.1 * math.sin(a) * (1 - a / 14)) * s) for a in [i * 0.9 for i in range(9)]], 0.045, 5))
        d.add("trim", box(0.16, 0.24, 0.07, 0.02).move(0, 0.6, 0.38 * s), wear=0.01)
    BL(d, [(0.7, 0.08), (0.7, -0.08), (1.0, -0.12), (2.3, -0.1), (2.46, -0.2), (2.72, -0.15), (3.3, 0.0), (2.72, 0.15), (2.46, 0.2), (2.3, 0.1), (1.0, 0.12)], 0.034, 0.05, holes=[NG(8, 0.05, 2.56, 0)])
    LN(d, [(2.62, 0), (3.24, 0)], x=0.036, w=0.02, g="dark", tone=0.3)
    LN(d, [(1.06, -0.03), (2.2, -0.03)], [(1.06, 0.03), (1.86, 0.03)], x=0.035, w=0.018)
    p = FL(d, "Shards", (0, 1.4, 0.2), sway=(9, 6, 7), bob=0.06, period=2.6)
    for i, (y, z, a) in enumerate(((0.98, 0.34, 24), (1.42, 0.42, -14), (1.9, 0.36, 34))):
        d.add("paper", FP([(-0.15, -0.11), (-0.15, 0.11), (0.09, 0.11), (0.15, 0.04), (0.15, -0.11)], 0.01, 0.008, 0.007).rot("y", 20 * (i - 1)).rot("x", a).move(0.03 * (i - 1), y, z), pivot=p, tone=1.0 - 0.06 * i)
        d.add("glow", ribs([[(0.012, 0.06, -0.06), (0.012, 0.06, 0.04)], [(0.012, 0.0, -0.06), (0.012, 0.0, 0.06)]], 0.02, 0.006).rot("y", 20 * (i - 1)).rot("x", a).move(0.03 * (i - 1), y, z), pivot=p)
    points(d, 0.9, 3.3)


@w("portcullis", "shieldspear", 4)
def _(d):  # the last gate of a castle that isn't there: bars, points, and the arch it used to drop from
    F.arming(d, 4, "spear")
    arch = [(-0.5, -0.94)] + [(0.36 + 0.94 * math.sin(math.radians(a)), -0.94 * math.cos(math.radians(a))) for a in range(0, 181, 18)] + [(-0.5, 0.94)]
    in_ = [(-0.5, 0.7)] + [(0.36 + 0.7 * math.sin(math.radians(a)), 0.7 * math.cos(math.radians(a))) for a in range(0, 181, 18)] + [(-0.5, -0.7)]
    o = arch + in_
    if area2(o) < 0:
        o = o[::-1]
    d.add("blade", plate(o, 0.03, 0.16, 0.1, two=False, cap=True), "L", wear=wearing(4))
    for i in range(7):
        a = math.radians(18 + 24 * i)
        d.add("trim", box(0.06, 0.05, 0.26, 0.01).rot("x", math.degrees(a) - 90 + 90).move(0.16, 0.36 + 0.82 * math.sin(a), -0.82 * math.cos(a)), "L", tone=0.8)
    for k in range(5):
        z = -0.56 + 0.28 * k
        top = 0.36 + 0.7 * math.sqrt(max(0, 1 - (z / 0.7) ** 2))
        d.add("trim", box(0.11, top + 0.9, 0.1, 0.02).move(0.02, (top - 0.9) / 2, z), "L", wear=0.011)
        d.add("trim", lathe([(-0.42, 0.003), (-0.12, 0.09), (0.0, 0.05)], 4).move(0.02, -0.86, z), "L")
    for y in (-0.62, -0.24, 0.14, 0.52):
        w_ = min(1.36, 2 * 0.7 * math.sqrt(max(0.05, 1 - (max(0, y - 0.36) / 0.7) ** 2)))
        d.add("trim", box(0.09, 0.09, w_, 0.02).move(0.07, y, 0), "L", wear=0.011)
        for k in range(5):
            z = -0.56 + 0.28 * k
            if abs(z) < w_ / 2:
                d.add("cap", ico(0.045, 0).move(0.13, y, z), "L")
    shield_back(d, 4, 1.4)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    d.add("glow", FP(STAR(4, 0.09, 0.24), 0.05, 0.02, 0.02).move(0.19, 1.16, 0), "L")
    d.add("glow", box(0.03, 0.05, 1.2).move(0.1, -0.44, 0), "L", tone=0.8)


@w("boiler_fists", "gauntlets", 4)
def _(d):  # a boiler on each arm: two gauges, one valve, and a chimney by the elbow
    q = KN(d, big=0.02)
    d.add("blade", shell(0.18, 0.98, q + 0.1, q + 0.1), wear=wearing(4))
    for y in (0.22, 0.58, 0.94):
        d.add("trim", shell(y - 0.05, y + 0.05, q + 0.15, q + 0.15), wear=0.011)
        for z in (-0.44, -0.15, 0.15, 0.44):
            d.add("cap", ico(0.035, 0).move(q + 0.17, y, z))
    for i in range(4):
        z = (i - 1.5) * 0.26
        d.add("trim", tube([(q + 0.12, 0.2, z), (q + 0.26, 0.06, z), (q + 0.2, -0.1, z)], 0.05, 6))
        d.add("blade", lathe([(0, 0.09), (0.12, 0.11), (0.18, 0.08)], 8).rot("z", 180).move(q + 0.02, -0.04, z), wear=wearing(4))
    d.add("trim", lathe([(0, 0.17), (0.06, 0.18), (0.08, 0.14)], 12).rot("z", -90).move(q + 0.12, 0.4, -0.02), wear=0.01)
    d.col("dial", (246, 240, 222))
    d.soft.add("dial")
    d.add("dial", lathe([(0.0, 0.14), (0.02, 0.13)], 12).rot("z", -90).move(q + 0.19, 0.4, -0.02))
    # (the needle climbs: one stroke after another round the dial)
    for i in range(5):
        p = FL(d, "Grow%d" % (i + 1), (0, 0, 0))
        a = math.radians(-120 + 60 * i)
        d.add("glow", ribs([[(0, 0.07 * math.cos(a), 0.07 * math.sin(a)), (0, 0.125 * math.cos(a), 0.125 * math.sin(a))]], 0.035, 0.012, two=False).move(q + 0.215, 0.4, -0.02), pivot=p)
    d.add("glow", box(0.03, 0.12, 0.34, 0.01).move(q + 0.12, 0.74, 0.0))
    d.add("trim", lathe([(0.0, 0.1), (0.42, 0.09), (0.44, 0.14), (0.54, 0.15), (0.56, 0.08)], 8).move(q + 0.06, 0.92, 0.36), wear=0.011)
    RG(d, 0.13, 0.035, 0.03, y=0.72, axis="x", g="dark", n=10, x=q + 0.2, z=-0.42)


@w("late_bloomer", "lotus", 4)
def _(d):  # shut tight in the bag; it opens a ring of petals at a time for whoever looks after people
    top = PO(d, 1.85, 2.1, 0.08, off=0.85)
    d.soft |= {"petal", "petal2"}
    d.col("petal", (246, 176, 204)).col("petal2", (252, 220, 230))
    TB(d, "blade", [(0.055 * math.cos(u * 9), top - 1.0 + 1.0 * u, 0.1 * math.sin(u * 9)) for u in [i / 14 for i in range(15)]], 0.03, 4)
    d.add("blade", lathe([(top - 0.12, 0.09), (top + 0.02, 0.2), (top + 0.1, 0.18)], 9))
    d.add("glow", lathe([(top + 0.06, 0.1), (top + 0.24, 0.19), (top + 0.44, 0.13), (top + 0.6, 0.01)], 8))
    # (the bud's own leaves, then five rings: each opens wider than the last)
    P, _g = petal([(0.12, top), (0.24, top + 0.2), (0.17, top + 0.6)], [0.12, 0.26, 0.02], cup=0.4, thick=0.02)
    d.add("petal2", round__(P, 5))
    for i, (g, n, r, h, w_, st) in enumerate((("petal", 6, 0.42, 0.66, 0.34, 30), ("petal2", 6, 0.62, 0.62, 0.4, 0), ("petal", 7, 0.82, 0.5, 0.44, 20), ("petal2", 8, 0.98, 0.32, 0.46, 0), ("blade", 7, 1.12, 0.06, 0.4, 25))):
        nm = FL(d, "Grow%d" % (i + 1), (0, 0, 0))
        P, _g = petal([(0.14, top + 0.02 - 0.03 * i), (r * 0.62, top + h * (0.34 - 0.03 * i)), (r, top + h)], [0.14, w_, 0.02], cup=0.3, thick=0.022)
        d.add(g, round__(P, n, st), pivot=nm)
    for a, y in ((20, top - 0.34), (200, top - 0.62)):
        d.add("blade", FP(NG(9, 0.26, 0.0, 0.32), 0.02, 0.03, 0.01).rot("z", 90).rot("y", a).move(y=y))
    d.point("Star", (0, top + 0.4, 0)).point("Core", (0, top + 0.4, 0)).point("Tip", (0, top + 0.7, 0))


@w("leaf_axes", "throwingaxes", 4)
def _(d):  # two oak leaves that fell with a good deal more purpose than the rest
    d.info["view"] = "side"
    HI(d, 0.46, 0.08, pom=False)
    d.add("trim", lathe([(-0.2, 0.01), (-0.12, 0.09), (0.0, 0.14), (0.05, 0.13)], 8).move(y=-0.5))
    d.add("wood", lathe([(0.03, 0.16), (0.1, 0.13), (0.14, 0.05)], 8).move(y=-0.5))
    TB(d, "wood", C((0.44, 0.0), (0.8, 0.04), (1.1, -0.06), n=1), [0.07, 0.06, 0.055, 0.05, 0.045], 6)
    leaf = [(0.62, 0.0), (0.66, -0.2), (0.62, -0.42), (0.82, -0.5), (0.98, -0.4), (0.98, -0.72), (1.24, -0.82), (1.36, -0.6), (1.44, -0.86), (1.7, -0.8), (1.68, -0.54), (1.86, -0.6), (2.02, -0.34), (1.8, -0.14), (1.94, 0.04), (1.72, 0.22), (1.5, 0.12), (1.46, 0.36), (1.2, 0.38), (1.12, 0.16), (0.94, 0.26), (0.8, 0.12)]
    if area2(leaf) < 0:
        leaf = leaf[::-1]
    BL(d, leaf, 0.05, 0.06)
    LN(d, C((0.7, -0.02), (1.2, -0.14), (1.86, -0.3)), [(1.0, -0.1), (0.8, -0.38)], [(1.24, -0.16), (1.18, -0.66)], [(1.48, -0.2), (1.6, -0.68)], [(1.1, -0.12), (1.3, 0.24)], [(1.42, -0.18), (1.74, 0.08)], x=0.05, w=0.026)
    points(d, 0.9, 1.9, -0.5, -0.6)


# ── A ─────────────────────────────────────────────────────────────────────────
@w("night_shutters", "tonfa", 4)
def _(d):  # window shutters from a house nobody comes out of; light leaks through the slats
    y1, y0 = 2.1, -0.95
    LA(d, "wood", [(y0 - 0.05, 0.08), (y0, 0.1), (y1 - 0.04, 0.1), (y1, 0.07)], 8)
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", ico(0.13, 1).move(-1.0, 0, 0))
    fr = [(y0 + 0.2, -0.1), (y1 - 0.3, -0.1), (y1 - 0.06, -0.4), (y1 - 0.3, -0.72), (y0 + 0.2, -0.72)]
    fr = fr if area2(fr) > 0 else fr[::-1]
    PL(d, "blade", fr, 0.03, 0.06, 0.04, holes=[inset(fr, 0.1)])
    IN(d, inset(fr, 0.09), x=-0.004, g="glow", h=0.008, tone=0.8)
    n = 9
    for i in range(n):
        y = y0 + 0.38 + (y1 - y0 - 0.95) * i / (n - 1)
        d.add("blade", box(0.03, 0.24, 0.46, 0.008).rot("z", 32).move(0, y, -0.41), wear=None, tone=0.84 + 0.16 * (i % 2))
    BL(d, [(y0 + 0.2, -0.7), (y1 - 0.34, -0.7), (y1 + 0.34, -0.34), (y1 - 0.2, -0.86), (y0 + 0.3, -0.86)][::-1], 0.03, 0.05, g="trim")
    for y in (y0 + 0.4, 0.5, y1 - 0.5):
        LA(d, "trim", [(y - 0.08, 0.12), (y + 0.08, 0.12)], 8, wear=False)
        BX(d, "trim", (0.06, 0.12, 0.2), (0.05, y, -0.14), 0.015)
    d.info["mirror"], d.info["oneEdge"], d.info["carry"], d.info["flat"] = True, True, "hips", "z"
    points(d, y0 + 0.3, y1 + 0.3, -0.8, -0.4)
    d.point("KnuckleR", (0, y1, 0))


@w("thin_moon", "karambit", 4)
def _(d):  # a moon two nights old, held by its dark side; one star has never left it
    HI(d, 0.44, 0.078, pom=False)
    RG(d, 0.17, 0.07, 0.05, y=-0.62, axis="x", n=12)
    d.add("glow", ico(0.05, 0).move(0, -0.8, 0))
    y, z, r = 1.26, -0.12, 0.86
    outer = [(y + r * math.cos(math.radians(a)), z + r * math.sin(math.radians(a))) for a in range(200, -125, -13)]
    inner = [(y + 0.16 + r * 0.8 * math.cos(math.radians(a)), z - 0.1 + r * 0.8 * math.sin(math.radians(a))) for a in range(-118, 200, 13)]
    o = outer + inner
    if area2(o) < 0:
        o = o[::-1]
    BL(d, o, 0.05, 0.08)
    LN(d, [(y + 0.06 + r * 0.9 * math.cos(math.radians(a)), z - 0.04 + r * 0.9 * math.sin(math.radians(a))) for a in range(180, -70, -14)], x=0.05, w=0.028)
    for a, q in ((150, 0.075), (96, 0.1), (40, 0.07)):
        d.add("trim", FP(NG(9, q, y + 0.03 + r * 0.9 * math.cos(math.radians(a)), z - 0.02 + r * 0.9 * math.sin(math.radians(a))), 0.058, 0.02, 0.05))
    BX(d, "trim", (0.16, 0.14, 0.24), (0, 0.48, -0.02), 0.03)
    p = FL(d, "Core", (0, y + 0.1, z - 0.1), sway=(0, 0, 0), spin=(0, 40, 0), bob=0.05, period=3)
    d.add("glow", FP(STAR(4, 0.07, 0.3, 0, 0), 0.05, 0.03, 0.01).move(0, y + 0.14, z - 0.12) + FP(STAR(4, 0.05, 0.16, 0, 0, 45), 0.04, 0.02, 0.01).move(0, y + 0.14, z - 0.12), pivot=p)
    points(d, 0.7, y + r * 0.6, 0.4, -0.9)


def _bank(d, limb, y0, k):
    """the stone and lamplight both halves of the bridge have"""
    d.col("stone", (186, 178, 164)).col("moss", (96, 132, 84))


@w("near_bank", "roundshield", 4)
def _(d):  # half a stone bridge: one arch, a parapet, a lamp lit for whoever is on the other side
    _bank(d, "L", 0, 1)
    F.arming(d, 4, "sword")
    # (the arch: a half-round of cut stones over dark water)
    o = [(-0.66, -1.12)] + [(-0.66 + 1.62 * math.sin(math.radians(a)), -1.12 * math.cos(math.radians(a))) for a in range(12, 169, 12)] + [(-0.66, 1.12)]
    if area2(o) < 0:
        o = o[::-1]
    SH(d, o, 0.08, 0.06, 0.05, curve=0.0)
    for i in range(9):
        a = 10 + 20 * i
        q = [(-0.62 + r * math.sin(math.radians(b)) * (1.5 / 1.0), -r * math.cos(math.radians(b))) for r, b in ((0.66, a - 8.6), (0.98, a - 8.6), (0.98, a + 8.6), (0.66, a + 8.6))]
        if area2(q) < 0:
            q = q[::-1]
        SF(d, "stone", q, 0.08, 0.07 + 0.02 * (i == 4), 0.03, 0.04, tone=0.9 + 0.1 * (i % 2))
    w_ = [(-0.62, -0.64)] + [(-0.62 + 0.96 * math.sin(math.radians(a)), -0.64 * math.cos(math.radians(a))) for a in range(15, 166, 15)] + [(-0.62, 0.64)]
    if area2(w_) < 0:
        w_ = w_[::-1]
    SF(d, "dark", w_, 0.075, 0.02, 0.02, 0.015, wear=False, tone=0.55)
    LL(d, [(-0.5, -0.5), (-0.46, -0.2), (-0.5, 0.1), (-0.46, 0.46)], [(-0.34, -0.36), (-0.3, -0.06), (-0.34, 0.3)], [(-0.2, -0.2), (-0.17, 0.16)], x=0.1, w=0.035)
    d.add("stone", box(0.2, 0.17, 2.36, 0.03).move(0.08, -0.72, 0), "L", tone=0.86)
    d.add("moss", ico(0.12, 0).scale(0.5, 0.5, 1.6).move(0.17, -0.66, 0.7) + ico(0.1, 0).scale(0.5, 0.5, 1.4).move(0.15, 0.62, -0.62), "L")
    # (the lamp on its post, over the keystone)
    d.add("trim", tube([(0.1, 0.9, 0), (0.1, 1.24, 0)], 0.045, 5), "L")
    d.add("trim", lathe([(1.2, 0.1), (1.24, 0.13)], 6).move(x=0.1) + lathe([(1.46, 0.16), (1.56, 0.06), (1.64, 0.02)], 6).move(x=0.1), "L", wear=0.01)
    d.add("glow", lathe([(1.24, 0.09), (1.46, 0.13)], 6).move(x=0.1), "L")


@w("far_bank", "longbow", 4)
def _(d):  # the other half: a bridge hung on its own string, two small towers, a lamp on each
    _bank(d, "R", 0, 1)
    H, zs = 1.95, 0.5
    BOW(d, H, zs, L=2.0)
    P = C((0.24, -0.06), (0.8, -0.3), (1.4, -0.16), (H + 0.08, 0.4), n=2)
    LIMB(d, P, [0.2, 0.19, 0.17, 0.15, 0.13, 0.11, 0.08], 0.17, "blade")
    for i in range(1, len(P)):  # (planks across the back of it)
        y, z = P[i]
        BOTH(d, "wood", box(0.3, 0.07, 0.16, 0.015).move(0, y - 0.1, z + 0.02), tone=0.9)
    # (a tower each side of the hand, its cable to the tip)
    BOTH(d, "stone", box(0.2, 0.2, 0.72, 0.03).move(0, 0.62, -0.56) + box(0.25, 0.26, 0.12, 0.02).move(0, 0.62, -0.86))
    BOTH(d, "glow", ico(0.09, 1).scale(1, 1, 1.2).move(0, 0.62, -1.02))
    BOTH(d, "trim", tube([(0, *p) for p in C((0.62, -0.84), (1.2, -0.42), (H, 0.34), n=2)], 0.022, 4) + tube([(0, *p) for p in C((0.62, -0.84), (0.34, -0.5), (0.2, -0.16), n=2)], 0.022, 4), wear=False)
    for y, z0, z1 in ((0.92, -0.6, -0.36), (1.18, -0.42, -0.3), (1.46, -0.2, -0.14)):
        BOTH(d, "trim", tube([(0, y, z0 - 0.03), (0, y, z1)], 0.014, 3), wear=False)
    d.add("moss", ico(0.1, 0).scale(1, 1.4, 0.6).move(0.02, -0.54, -0.3))


@w("organ_harp", "harp", 4)
def _(d):  # a chapel organ small enough to carry: seven pipes for the pillar, strings where the choir stood
    d.info["view"] = "face"
    PL(d, "wood", ST(C((-0.86, -0.7), (-0.8, 0.0), (-0.5, 0.62), n=1), [0.13, 0.15, 0.13, 0.12, 0.1]), 0.03, 0.17, 0.11, wear=False)
    # (the pipes, each with its mouth)
    for i in range(7):
        h = 1.86 - 0.14 * i
        z, y0 = -0.66 + 0.155 * i, -0.72 + 0.035 * i * i * 0.35
        r = 0.082 - 0.004 * i
        d.add("blade", lathe([(y0, 0.03), (y0 + 0.14, r), (y0 + h * (0.98 - 0.02 * i), r), (y0 + h, r * 1.12)], 8).move(0, 0, z) if i < 3 else lathe([(y0, 0.03), (y0 + 0.12, r), (y0 + 0.3 + 0.03 * (7 - i), r), (y0 + 0.36 + 0.03 * (7 - i), r * 1.12)], 8).move(0.0, 0, z), wear=wearing(4))
        d.add("glow", box(0.03, 0.06, 0.07).move(r, y0 + 0.26, z) + box(0.03, 0.06, 0.07).move(-r, y0 + 0.26, z))
    d.add("trim", box(0.26, 0.09, 0.56, 0.02).move(0, 0.2, -0.52), wear=0.011)
    # (the arm over the top, a wing carved into it, and the strings)
    PL(d, "trim", ST(C((0.98, -0.68), (1.16, -0.24), (0.9, 0.24), (0.36, 0.6), (-0.4, 0.68), n=2), [0.1, 0.13, 0.14, 0.13, 0.12, 0.11, 0.1, 0.1, 0.09]), 0.03, 0.09, 0.05)
    for i, (y, z) in enumerate(((1.08, -0.3), (1.0, 0.0), (0.8, 0.26), (0.5, 0.5))):
        SP(d, "trim", [(y, z), (y + 0.24, z + 0.14), (y + 0.34, z + 0.38)], 0.17, 0.06)
    for i in range(6):
        u = (i + 0.6) / 6.4
        TB(d, "glow", [(-0.66 + 0.24 * u * u, -0.1 + 0.7 * u), (1.02 - 0.72 * u * u, -0.14 + 0.72 * u)], 0.012, 3)
    d.add("glow", FP(STAR(6, 0.06, 0.15), 0.1, 0.02, 0.05).move(0, 1.06, -0.62))
    d.point("Core", (0, 0.1, 0.2)).point("Tip", (0, 1.1, 0))


@w("waiting_noon", "sundisc", 4)
def _(d):  # a sundial that has only ever had one hour on it
    d.info["view"] = "face"
    y = 0.2
    PL(d, "blade", NG(24, 0.7, y, 0), 0.05, 0.06, 0.03)
    PL(d, "trim", NG(24, 0.76, y, 0), 0.03, 0.085, 0.05, [NG(24, 0.63, y, 0)])
    for i in range(12):
        a = 30 * i
        for s in (0.062, ):
            d.add("dark" if i else "glow", FP(S((0.42, 0.022), (0.58, 0.03)) if i else S((0.4, 0.05), (0.6, 0.0)), 0.012, 0.008, 0.01).rot("x", a).move(x=s, y=y) + FP(S((0.42, 0.022), (0.58, 0.03)) if i else S((0.4, 0.05), (0.6, 0.0)), 0.012, 0.008, 0.01).rot("x", a).move(x=-s, y=y), tone=0.5 if i else None)
    # (the fin that throws the shadow, straight out of the plate; the shadow, at noon, under it)
    for s in (1, -1):
        g = Geo([[0, y - 0.3, -0.02], [0, y - 0.3, 0.02], [0, y + 0.34, -0.02], [0, y + 0.34, 0.02], [0.42, y + 0.34, -0.015], [0.42, y + 0.34, 0.015]], [[0, 1, 3, 2], [2, 3, 5, 4], [0, 2, 4], [1, 5, 3], [0, 4, 5, 1]], [1] * 5).move(x=0.05)
        d.add("trim", g if s > 0 else g.scale(-1, 1, 1))
    # (eight rays, long and short, and the sun itself going nowhere just above)
    for i in range(8):
        d.add("trim", FP(S((0.74, 0.1), (1.12 if i % 2 == 0 else 0.94, 0.0)), 0.04, 0.03, 0.015).rot("x", 45 * i).move(y=y) if i != 4 else FP(S((0.74, 0.1), (0.8, 0.09)), 0.04, 0.02, 0.015).rot("x", 180).move(y=y), wear=0.011)
    p = FL(d, "Core", (0, y + 1.36, 0), spin=(0, 0, 0), sway=(0, 0, 20), bob=0.03, period=5)
    d.add("glow", ico(0.15, 1).move(y=y + 1.36), pivot=p)
    d.add("glow", (FP(STAR(12, 0.19, 0.3, 0, 0), 0.02, 0.01, 0.008, [NG(12, 0.17)])).move(y=y + 1.36), pivot=p, tone=0.9)
    d.add("grip", grip(0.78, 0.078, 5, 8).move(y=-0.98))
    LA(d, "trim", [(-1.5, 0.03), (-1.44, 0.1), (-1.36, 0.08)], 8)
    LA(d, "trim", [(-0.62, 0.08), (-0.56, 0.12), (-0.5, 0.09)], 8)
    d.point("Halo", (0, y, 0)).point("Tip", (0, y + 1.5, 0))


@w("stopped_hour", "hourglass", 4)
def _(d):  # the sand stopped halfway down. So did everything else in the room
    p = FL(d, "Core", (0, 0, 0), sway=(0, 14, 5), bob=0.04, period=5)
    for s in (1, -1):
        d.add("trim", lathe([(0.58, 0.34), (0.62, 0.44), (0.7, 0.44), (0.74, 0.3), (0.86, 0.06)], 6).scale(1, s, 1) if s > 0 else lathe([(-0.86, 0.06), (-0.74, 0.3), (-0.7, 0.44), (-0.62, 0.44), (-0.58, 0.34)], 6), pivot=p, wear=0.011)
        d.add("glow", gem(0.09, 0.2, 0.09, 4).move(y=0.94 * s), pivot=p)
    d.add("blade", lathe([(-0.58, 0.3), (-0.36, 0.33), (-0.05, 0.05), (0.05, 0.05), (0.36, 0.33), (0.58, 0.3)], 12), pivot=p, tone=0.95)
    d.add("glow", lathe([(-0.57, 0.31), (-0.42, 0.24), (-0.34, 0.03)], 12).scale(1.05, 1, 1.05) + lathe([(0.16, 0.05), (0.36, 0.32), (0.4, 0.05)], 12).scale(1.06, 1, 1.06), pivot=p)
    # (the grains, hanging where they were)
    rng = random.Random(3)
    for i in range(9):
        a, r, y = rng.random() * 6.28, 0.36 + 0.16 * rng.random(), -0.24 + 0.055 * i
        d.add("glow", ico(0.026, 0).move(r * math.cos(a), y, r * math.sin(a)), pivot=p)
    for a in (45, 165, 285):
        d.add("trim", tube([(0.38, -0.62, 0), (0.46, 0.0, 0), (0.38, 0.62, 0)], [0.035, 0.028, 0.035], 5).rot("y", a), pivot=p, wear=False)
    # (a clock's ring round the waist, tipped, twelve marks, both hands stuck at ten to)
    q = FL(d, "RingPivot", (0, 0, 0), spin=(0, 0, 0), sway=(0, 6, 0), period=6)
    T = lambda g: g.rot("z", 24)
    d.add("trim", T(hoop(0.86, 0.09, 0.035, 28)), pivot=q, wear=0.01)
    for i in range(12):
        d.add("glow" if i % 3 == 0 else "trim", T(box(0.13 if i % 3 == 0 else 0.08, 0.13, 0.05).move(0.86, 0, 0).rot("y", 30 * i)), pivot=q)
    for a, L in ((60, 0.7), (118, 0.46)):
        d.add("dark", T(FP(S((0.36, 0.025), (L * 0.86, 0.05), (L + 0.06, 0.0)), 0.015, 0.01, 0.01).rot("z", -90).rot("y", a)), pivot=q, tone=0.5)
    d.point("Tip", (0, 0.9, 0))


@w("tide_and_moon", "twinorbs", 4)
def _(d):  # one pulls, one comes: a small moon with its craters, a drop of sea standing up in a wave
    p = FL(d, "Core", (0, 0, 0), spin=(0, 24, 0), bob=0.05, period=4)
    d.col("moon", (232, 230, 216))
    m = ico(0.24, 2)
    d.add("moon", m.move(-0.36, 0.14, 0), pivot=p)
    for v, r in (((-0.7, 0.5, -0.5), 0.07), ((-0.2, 0.75, 0.6), 0.055), ((-0.6, -0.3, 0.7), 0.08), ((0.3, 0.2, -0.93), 0.06), ((-0.9, -0.1, 0.1), 0.05)):
        n = np.array(v) / np.linalg.norm(v)
        d.add("trim", ico(r, 1).scale(1, 1, 1).move(*(np.array([-0.36, 0.14, 0]) + n * (0.24 - r * 0.72))), pivot=p, tone=0.7)
    d.add("glow", hoop(0.33, 0.03, 0.02, 20).rot("z", 28).move(-0.36, 0.14, 0), pivot=p)
    # (the wave: three crests round a drop, each curling over)
    q = lambda g: g.move(0.36, -0.1, 0)
    d.add("blade", q(ico(0.21, 2)), pivot=p, tone=0.92)
    for k in range(3):
        P = C((0.17, -0.1), (0.29, 0.06), (0.26, 0.26), (0.08, 0.36), (0.0, 0.27), n=2)
        d.add("blade" if k else "glow", q(horn([(a, b, 0) for a, b in P], [0.17, 0.2, 0.2, 0.18, 0.15, 0.12, 0.09, 0.05, 0.01], [0.09, 0.08, 0.07, 0.06, 0.05, 0.04, 0.03, 0.02, 0.01]).rot("y", 120 * k)), pivot=p)
    for i in range(5):
        a = 1.26 * i
        d.add("glow", q(ico(0.03, 0).move(0.36 * math.cos(a), 0.24 + 0.05 * (i % 3), 0.36 * math.sin(a))), pivot=p)
    LA(d, "trim", [(-0.62, 0.02), (-0.52, 0.12), (-0.46, 0.2), (-0.42, 0.21), (-0.4, 0.14)], 8)
    TB(d, "trim", [(-0.42, -0.12, 0.0) if False else (-0.1, -0.42, 0), (-0.32, -0.26, 0), (-0.42, -0.1, 0)], 0.025, 4)
    TB(d, "trim", [(0.1, -0.42, 0), (0.3, -0.38, 0), (0.38, -0.3, 0)], 0.025, 4)
    d.point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.4, 0))


# ── S ─────────────────────────────────────────────────────────────────────────
@w("tally_cleaver", "cleaver", 5)
def _(d):  # one notch for every great thing it has put down; there is room for more
    HI(d, 0.66, 0.095, pom="ring")
    BX(d, "trim", (0.26, 0.2, 0.62), (0, 0.76, -0.1), 0.05)
    o = [(0.84, 0.16), (0.84, -0.34), (1.1, -0.62), (3.3, -0.94), (3.86, -0.6), (3.6, -0.46), (3.92, -0.2), (3.62, 0.02), (3.8, 0.26), (3.0, 0.22), (2.84, 0.34), (2.5, 0.2), (2.2, 0.32), (1.94, 0.18), (1.5, 0.26)]
    if area2(o) < 0:
        o = o[::-1]
    BL(d, o, 0.075, 0.13, holes=[NG(8, 0.1, 3.3, -0.1)])
    # (the tally: five strokes and a bar across them, cut deep and lit one at a time)
    for i in range(6):
        p = FL(d, "Grow%d" % (i + 1), (0, 0, 0))
        ln = [(1.2 + 0.32 * i, 0.04), (1.26 + 0.32 * i, -0.36)] if i < 5 else [(1.1, -0.28), (2.66, -0.02)]
        LN(d, ln, x=0.076, w=0.085, lift=0.014, pivot=p)
    LN(d, [(1.1, -0.5), (3.2, -0.8)], x=0.05, w=0.02, g="trim")
    for y, z in ((2.9, 0.1), (1.3, 0.12)):
        d.add("cap", ico(0.05, 0).move(0.08, y, z) + ico(0.05, 0).move(-0.08, y, z))
    # (what it keeps: a fang, a claw and a coin on a cord)
    p = FL(d, "Tassel", (0, -0.8, 0), sway=(14, 0, 10), period=1.9)
    d.col("bone", (236, 226, 200))
    for k, (z, L) in enumerate(((0.0, 0.34), (0.1, 0.52), (-0.1, 0.44))):
        TB(d, "grip", [(-0.78, z * 0.3), (-0.78 - L, z)], 0.018, 3, pivot=p)
        y = -0.78 - L
        if k < 2:
            d.add("bone", horn([(0, y + 0.03, z), (0, y - 0.14, z + 0.02), (0, y - 0.28, z + 0.12)], [0.11, 0.08, 0.01], [0.09, 0.07, 0.01]), pivot=p)
        else:
            d.add("trim", FP(NG(10, 0.11, y - 0.1, z), 0.03, 0.02, 0.02), pivot=p)
    points(d, 1.2, 3.8, -0.5, -0.7)


@w("drawbridge", "halberd", 5)
def _(d):  # up, it is a tower on a pole; down, it is a road, and whoever stood there is under it
    top = PO(d, 1.85, 2.2, 0.088)
    d.col("plank", (158, 112, 70))
    # (the gatehouse: two small towers with teeth, a lit arch between them)
    y = top + 0.1
    for z in (-0.3, 0.3):
        d.add("trim", lathe([(-0.36, 0.17), (0.5, 0.16), (0.54, 0.21), (0.66, 0.21)], 8).move(0, y, z), wear=0.012)
        for k in range(4):
            d.add("trim", box(0.09, 0.13, 0.09).move(0.15, 0, 0).rot("y", 90 * k + 45).move(0, y + 0.72, z))
    BX(d, "trim", (0.26, 0.72, 0.5), (0, y + 0.0, 0), 0.02)
    d.add("glow", FP([(-0.26, -0.13), (-0.26, 0.13), (0.06, 0.13), (0.2, 0.07), (0.25, 0.0), (0.2, -0.07), (0.06, -0.13)][::-1], 0.02, 0.012, 0.012).move(0.135, y, 0) + FP([(-0.26, -0.13), (-0.26, 0.13), (0.06, 0.13), (0.2, 0.07), (0.25, 0.0), (0.2, -0.07), (0.06, -0.13)][::-1], 0.02, 0.012, 0.012).move(-0.135, y, 0))
    LA(d, "trim", [(top - 0.5, 0.1), (top - 0.4, 0.15), (top - 0.26, 0.2)], 8)
    RB(d, S((y + 0.6, 0.08), (y + 0.8, 0.19), (y + 1.7, 0.0)), [(y + 0.7, 0, 0.08), (y + 1.4, 0, 0.05)])
    # (the bridge: planks bound in iron, its lip an axe's; it swings on the hinge)
    p = FL(d, "ShiftA", (0, y - 0.26, -0.46))
    h = y - 0.26
    plank = lambda i: FP([(h - 0.05 + 0.36 * i, -0.5), (h - 0.05 + 0.36 * i, -0.98 - 0.07 * i), (h + 0.29 + 0.36 * i, -1.0 - 0.07 * i), (h + 0.29 + 0.36 * i, -0.5)], 0.06, 0.02, 0.045)
    for i in range(4):
        d.add("plank", plank(i), pivot=p, tone=0.86 + 0.14 * (i % 2))
    for z in (-0.58, -0.88):
        d.add("trim", box(0.16, 1.44, 0.09, 0.02).move(0, h + 0.68, z), pivot=p, wear=0.012)
    e = [(h - 0.22, -0.94), (h - 0.3, -1.2), (h + 0.3, -1.5), (h + 0.96, -1.56), (h + 1.66, -1.36), (h + 1.44, -1.12), (h + 1.42, -0.5), (h + 1.3, -0.5), (h + 1.3, -1.16)]
    if area2(e) < 0:
        e = e[::-1]
    BL(d, e, 0.06, 0.1, pivot=p)
    LN(d, C((h + 0.1, -1.3), (h + 0.7, -1.42), (h + 1.3, -1.32)), x=0.06, w=0.04, pivot=p)
    for s in (0.09, -0.09):
        d.add("trim", chain([(s, y + 0.5, -0.36), (s, h + 1.2, -0.62)], 0.13, 0.022, 3, 6), pivot=p)
    d.add("cap", lathe([(-0.16, 0.08), (0.16, 0.08)], 8).rot("z", 90).move(0, h - 0.02, -0.46), wear=0.01)
    PL(d, "trim", [(y + 0.1, 0.44), (y + 0.24, 0.62), (y + 0.1, 0.96), (y - 0.04, 0.62)][::-1] if area2([(y + 0.1, 0.44), (y + 0.24, 0.62), (y + 0.1, 0.96), (y - 0.04, 0.62)]) < 0 else [(y + 0.1, 0.44), (y + 0.24, 0.62), (y + 0.1, 0.96), (y - 0.04, 0.62)], 0.03, 0.07, 0.02)
    points(d, h, y + 1.7, -1.4, -0.1)


@w("grafted_branch", "rod", 5)
def _(d):  # one living branch and a twig from everybody it ever helped, each tied on with a different thread
    top = PO(d, 1.8, 1.5, 0.08, off=0.85)
    P = C((top - 0.1, 0.0), (top + 0.4, 0.06), (top + 0.9, -0.06), (top + 1.3, -0.4), (top + 1.24, -0.86), (top + 0.86, -0.96), n=2)
    TB(d, "wood", P, [0.095 - 0.07 * (i / (len(P) - 1)) ** 1.4 for i in range(len(P))], 7)
    for (y, z), (y2, z2) in (((top + 0.2, 0.02), (top + 0.56, 0.44)), ((top + 0.7, 0.02), (top + 1.24, 0.3)), ((top + 1.24, -0.3), (top + 1.74, -0.3)), ((top + 1.32, -0.62), (top + 1.68, -0.94))):
        TB(d, "wood", C((y, z), ((y + y2) / 2 - 0.02, (z + z2) / 2 + 0.05), (y2, z2), n=1), [0.055, 0.045, 0.02], 5)
    cols = ((214, 74, 70), (70, 130, 214), (240, 190, 70), (130, 90, 190), (90, 180, 120), (240, 140, 60))
    for i, (y, z) in enumerate(((top - 0.02, 0.0), (top + 0.24, 0.05), (top + 0.52, 0.06), (top + 0.76, 0.0), (top + 1.1, -0.2), (top + 1.3, -0.5))):
        g = "knot%d" % (i % 3)  # (three colours of thread: each is a piece of its own to build)
        d.col(g, cols[i % 3])
        d.soft.add(g)
        for k in range(2):
            d.add(g, hoop(0.112 - 0.008 * i, 0.05, 0.03, 7).move(0, y + 0.06 * k, z))
    # (six sprays of leaves and blossom: one for each time it has helped, up to six)
    d.soft |= {"leaf", "bloom"}
    d.col("leaf", (120, 190, 96)).col("bloom", (255, 214, 226))
    lf = [(0.0, 0.0), (0.1, 0.09), (0.24, 0.1), (0.38, 0.0), (0.24, -0.1), (0.1, -0.09)]
    lf = lf if area2(lf) > 0 else lf[::-1]
    for i, (y, z) in enumerate(((top + 0.56, 0.44), (top + 1.24, 0.3), (top + 1.74, -0.3), (top + 1.68, -0.94), (top + 1.0, -0.98), (top + 0.36, -0.2))):
        p = FL(d, "Grow%d" % (i + 1), (0, 0, 0))
        for k in range(6):
            d.add("leaf", FP(lf, 0.014, 0.014, 0.008).rot("z", -48).rot("y", 60 * k + 20 * i).move(0, y - 0.04, z), pivot=p, tone=0.84 + 0.16 * (k % 2))
        d.add("bloom", round__(FP([(0.0, 0.0), (0.07, 0.05), (0.14, 0.0), (0.07, -0.05)][::-1], 0.012, 0.01, 0.008).rot("z", -30), 5).move(0, y + 0.1, z), pivot=p)
        d.add("bloom", ico(0.05, 0).move(0, y + 0.12, z), pivot=p, tone=0.9)
    q = FL(d, "Lamp", (0, top + 0.86, -0.96), sway=(10, 0, 8), period=2.4, level=(0, -1, 0))
    TB(d, "trim", [(top + 0.86, -0.96), (top + 0.66, -0.96)], 0.014, 3, pivot=q)
    d.add("glow", lathe([(-0.2, 0.02), (-0.12, 0.13), (0.02, 0.15), (0.12, 0.07), (0.16, 0.03)], 8).move(0, top + 0.52, -0.96), pivot=q)
    d.point("Star", (0, top + 0.9, -0.5)).point("Core", (0, top + 0.52, -0.96)).point("Tip", (0, top + 1.7, -0.3))

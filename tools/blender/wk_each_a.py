"""WEAPON KIT, THE A WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403
from weapons_kit import petal


def feather(L, w_, t=0.028, notch=0.6):
    """a flight feather from (0, 0) up +Y"""
    return FP([(0.0, -0.02), (L * 0.2, -w_ * 0.8), (L * notch, -w_), (L * (notch + 0.04), -w_ * 0.55), (L * (notch + 0.12), -w_ * 0.95), (L * 0.88, -w_ * 0.7), (L, 0.0), (L * 0.86, w_ * 0.6), (L * 0.3, w_ * 0.6), (0.0, 0.02)], t, 0.03, 0.006)


# ── blades ────────────────────────────────────────────────────────────────────
@w("golem_heart_blade", "sword", 4)
def _(d):  # a slab off a golem, its core still beating in the hilt behind four stone fingers
    HI(d, pom="block")
    BX(d, "blade", (0.26, 0.4, 0.6), (0, 0.78, 0), 0.07)
    d.add("glow", ico(0.19, 1).scale(0.9, 1, 1).move(y=0.8))
    for z in (-0.2, 0.2):
        for s in (1, -1):
            d.add("trim", box(0.06, 0.4, 0.09, 0.02).rot("x", 20 * (1 if z > 0 else -1)).move(0.17 * s, 0.8, z * 0.75), wear=0.01)
    BL(d, [(0.96, -0.24), (1.5, -0.26), (1.54, -0.34), (2.2, -0.3), (2.26, -0.22), (3.1, -0.24), (3.5, -0.06), (3.62, 0.16), (3.2, 0.2), (3.14, 0.3), (2.5, 0.28), (2.46, 0.2), (1.7, 0.24), (1.6, 0.32), (0.96, 0.24)], 0.1, 0.09, 0.02)
    LN(d, [(1.0, 0.0), (1.4, 0.05), (1.5, -0.08), (2.1, 0.03), (2.3, -0.06), (2.9, 0.04)], [(1.5, -0.08), (1.6, -0.2)], [(2.1, 0.03), (2.2, 0.16)], x=0.1, w=0.035)
    points(d, 1.1, 3.6)


@w("sun_moon_blades", "twinswords", 4)
def _(d):  # a sun for one side of the guard and a moon for the other, the blade split between them
    HI(d, r=0.08, pom="moon")
    PL(d, "trim", STAR(8, 0.13, 0.27, 0.66, -0.26), 0.025, 0.08, 0.02)
    d.add("glow", ico(0.09, 0).scale(1.2, 1, 1).move(y=0.66, z=-0.26))
    PL(d, "trim", ST([(0.66 + 0.24 * math.cos(math.radians(a)), 0.3 + 0.24 * math.sin(math.radians(a))) for a in range(-60, 241, 30)], [0, 0.04, 0.06, 0.08, 0.09, 0.09, 0.08, 0.07, 0.05, 0.03, 0]), 0.02, 0.07, 0.02)
    BX(d, "trim", (0.16, 0.16, 0.24), (0, 0.6, 0.02), 0.03)
    BL(d, [(0.68, -0.02), (0.68, -0.16), (1.6, -0.2), (2.5, -0.1), (3.05, 0.02), (2.4, -0.02)], 0.05, 0.05)
    BL(d, [(0.68, 0.02), (2.0, 0.02), (2.55, 0.1), (2.9, 0.3), (2.3, 0.24), (1.5, 0.2), (0.68, 0.16)], 0.05, 0.05, g="dark")
    LN(d, [(0.8, 0.0), (2.3, 0.0)], x=0.02, w=0.035, lift=0.02)
    points(d, 0.9, 3.0)


@w("jr_sevenbridge_greatsword", "greatsword", 4)
def _(d):  # a frozen bridge: seven arches cut along it, icicles under the deck
    G = 0.8
    HI(d, G, 0.105, pom="drop")
    GD(d, [(0.78, 0), (0.78, 0.3), (0.6, 0.62), (0.86, 0.6), (1.0, 0.34), (1.0, 0)], 0.14)
    deck = [(0.98, 0.3), (4.4, 0.3), (4.7, 0.1), (4.4, -0.16)]
    y = 4.3
    ar = []
    for i in range(7):
        a, b = 4.3 - 0.46 * i, 4.3 - 0.46 * i - 0.34
        ar += [(a, -0.36 - 0.02 * i), (a - 0.03, -0.16), (a - 0.17, -0.06), (b + 0.03, -0.16), (b, -0.36 - 0.02 * i)]
    BL(d, deck + [p for p in ar] + [(0.98, -0.4)], 0.08, 0.05, 0.012)
    LN(d, [(1.1, 0.12), (4.3, 0.12)], x=0.08, w=0.04)
    for i in range(7):
        SP(d, "trim", [(1.2 + 0.46 * i, 0.28), (1.24 + 0.46 * i, 0.4), (1.3 + 0.46 * i, 0.5 + 0.05 * (i % 2))], 0.12, 0.08, wear=False)
    GM(d, 0.9, 0, 0.1, 0.13)
    points(d, 1.4, 4.7, -0.3, 0.1)
    d.point("OffGrip", (0, -0.55, 0))


@w("gatebreaker_claymore", "greatsword", 4)
def _(d):  # a crowbar of a sword: its tip split like a pry-bar from the day it met the Gate
    G = 0.8
    HI(d, G, 0.105, pom="ring")
    for s in (1, -1):
        SP(d, "trim", [(0.84, 0.05 * s), (0.98, 0.4 * s), (1.26, 0.74 * s)], 0.17, 0.14)
        d.add("trim", hoop(0.09, 0.05, 0.05, 8, axis="x").move(y=1.32, z=0.8 * s))
    BL(d, [(0.9, -0.2), (1.24, -0.22), (1.36, -0.44), (1.5, -0.24), (3.6, -0.26), (4.3, -0.3), (4.72, -0.12), (4.36, -0.06), (4.1, 0.0), (4.4, 0.08), (4.6, 0.26), (4.2, 0.32), (3.6, 0.26), (1.5, 0.24), (1.36, 0.44), (1.24, 0.22), (0.9, 0.2)], 0.09, 0.09)
    LN(d, [(4.06, 0.0), (3.8, 0.05), (3.6, -0.04), (3.3, 0.06), (3.1, 0.0), (2.6, 0.04)], [(3.6, -0.04), (3.5, -0.15)], [(3.3, 0.06), (3.2, 0.17)], x=0.09, w=0.04)
    PL(d, "grip", [(0.98, -0.15), (1.3, -0.14), (1.3, 0.14), (0.98, 0.15)], 0.02, 0.12, 0.08)
    points(d, 1.5, 4.7)
    d.point("OffGrip", (0, -0.55, 0))


@w("thousand_cut", "katana", 4)
def _(d):  # one perfect line, and the cuts it left hanging in the air behind it
    HI(d, 0.56, 0.08, pom="disc")
    g = FP(NG(16, 0.3, rz=0.3), 0.045, 0.03, 0.03, [Q(ST(A(0, 0, 0.18, a, a + 90, 4), [0.0, 0.03, 0.04, 0.03, 0.0])) for a in (15, 135, 255)]).rot("z", 90)
    d.add("trim", g.move(y=0.6), wear={"w": 0.011})
    n = 9
    B = [(0.66 + 3.2 * i / n, 0.02 + 0.44 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.09) for y, z in B[:-1]] + [(3.98, 0.52)] + [(y, z + 0.08) for y, z in B[:-1]][::-1], 0.045, 0.05)
    p = FL(d, "Shards", (0, 2.0, 0.3), sway=(0, 0, 3), bob=0.03, period=2.8)
    for k in range(3):
        a, b = 2.6 - 0.5 * k, 0.34 + 0.15 * k
        PL(d, "glow", ST(C((a - 0.7, b - 0.12), (a, b + 0.0), (a + 0.8, b + 0.26)), [0.0, 0.025, 0.03, 0.02, 0.0]), 0.005, 0.012, 0.006, wear=False, pivot=p)
    tassel(d, -0.66, -0.1, 0.42, 5)
    points(d, 0.9, 3.98, -0.08, 0.5)


@w("stormcutter", "odachi", 4)
def _(d):  # its back stepped like a stroke of lightning, long and lean
    G = 0.95
    HI(d, G, 0.1, pom="horns")
    d.add("trim", FP(STAR(4, 0.2, 0.42), 0.05, 0.03, 0.03).rot("z", 90).move(y=1.0), wear=0.012)
    BL(d, [(1.06, -0.14), (2.4, -0.1), (3.8, 0.1), (4.7, 0.34), (5.3, 0.7), (4.6, 0.58), (4.64, 0.72), (3.9, 0.42), (3.94, 0.54), (3.1, 0.28), (3.14, 0.4), (2.2, 0.16), (2.24, 0.28), (1.06, 0.14)], 0.06, 0.07)
    LN(d, [(1.2, 0.02), (2.1, 0.03), (2.0, 0.1), (3.0, 0.16), (2.9, 0.22), (3.8, 0.32), (3.7, 0.36), (4.6, 0.52)], x=0.06, w=0.035)
    BX(d, "trim", (0.15, 0.2, 0.34), (0, 1.12, 0), 0.03)
    tassel(d, -G - 0.06, -0.12, 0.5, 5)
    d.info["hand"] = 0.4
    points(d, 1.6, 5.3, -0.1, 0.7)


@w("jr_second_dawn_odachi", "odachi", 4)
def _(d):  # two suns on one hilt; the blade plain below its ridge and gilded above it
    G = 0.95
    HI(d, G, 0.1, pom="disc")
    for z in (-0.17, 0.17):
        d.add("trim", FP(NG(12, 0.24), 0.045, 0.03, 0.02).rot("z", 90).move(y=1.0 + (0.02 if z > 0 else 0), z=z), wear=0.012)
    n = 9
    B = [(1.06 + 4.2 * i / n, 0.02 + 0.6 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.17) for y, z in B[:-1]] + [(5.42, 0.66)] + [(y, z + 0.02) for y, z in B[:-1]][::-1], 0.06, 0.07)
    PL(d, "trim", [(y, z - 0.01) for y, z in B[:-1]] + [(5.2, 0.62), (4.9, 0.66)] + [(y, z + 0.14) for y, z in B[:-2]][::-1], 0.02, 0.05, 0.03)
    for i in (2, 4, 6):
        y, z = B[i]
        PL(d, "trim", A(y, z + 0.13, 0.13, 0, 180, 5), 0.02, 0.04, 0.02)
        d.add("glow", ico(0.05, 0).move(0, y, z + 0.17))
    LN(d, [(y, z + 0.005) for y, z in B[1:-1]], x=0.055, w=0.026)
    d.info["hand"] = 0.4
    points(d, 1.6, 5.4, -0.1, 0.6)


@w("titan_cleaver", "cleaver", 4)
def _(d):  # a slaughterhouse door with a handle: rivets, a gut-hook, a bite taken out by a building
    HI(d, 0.52, 0.1, pom="ring")
    o = [(0.55, 0.16), (0.55, -0.4), (0.8, -0.86), (1.5, -0.92), (1.66, -0.7), (1.8, -0.92), (3.0, -1.0), (3.4, -0.7), (3.3, -0.3), (3.62, 0.1), (3.3, 0.34), (3.0, 0.2), (2.6, 0.24), (0.9, 0.2)]
    BL(d, o, 0.09, 0.11, 0.012, holes=[NG(8, 0.13, 3.0, -0.1)])
    PL(d, "trim", [(0.5, 0.24), (0.5, -0.02), (2.5, 0.0), (2.7, 0.26)], 0.02, 0.12, 0.08)
    for y in (0.75, 1.2, 1.65, 2.1):
        d.add("cap", ico(0.055, 0).move(0.12, y, 0.11) + ico(0.055, 0).move(-0.12, y, 0.11))
    IN(d, [(1.0, -0.36), (2.6, -0.42), (2.9, -0.6), (2.5, -0.62), (1.1, -0.56)], 0.09, "dark", 0.006)
    LN(d, [(1.1, -0.46), (1.7, -0.48), (1.8, -0.42), (2.2, -0.52), (2.7, -0.54)], x=0.096, w=0.06, lift=0.014)
    d.info["oneEdge"] = True
    points(d, 1.0, 3.3, -0.9, -0.9)


@w("cinderfang_falchion", "falchion", 4)
def _(d):  # a jaw: the edge toothed with embers, the back a black snout
    HI(d, pom="claw")
    GD(d, [(0.5, 0), (0.44, 0.2), (0.6, 0.44), (0.72, 0.16), (0.76, 0)])
    te = []
    for i in range(6):
        y = 1.3 + 0.34 * i
        te += [(y, -0.24 - 0.035 * i), (y + 0.2, -0.4 - 0.035 * i)]
    BL(d, [(0.72, 0.13), (0.72, -0.14), (1.15, -0.17)] + te + [(3.4, -0.2), (3.52, 0.12), (3.2, 0.22), (2.9, 0.14), (2.7, 0.24), (1.4, 0.16)], 0.064, 0.08)
    for i in range(6):
        y = 1.3 + 0.34 * i
        PL(d, "glow", [(y + 0.02, -0.235 - 0.035 * i), (y + 0.215, -0.42 - 0.035 * i), (y + 0.3, -0.28 - 0.035 * i)], 0.01, 0.03, 0.015, wear=False)
    LN(d, [(0.9, 0.02), (2.6, -0.02), (3.1, 0.06)], x=0.063, w=0.04)
    GM(d, 3.15, 0.0, 0.05, 0.05, 1.0, set_=False)
    d.info["oneEdge"] = True
    points(d, 1.0, 3.5, -0.2, 0.1)


@w("emberscript_spellblade", "spellblade", 4)
def _(d):  # a letter opener for the gods: a pen's nib for a tip, words down both faces
    HI(d, pom="drop")
    GD(d, [(0.52, 0), (0.44, 0.12), (0.4, 0.36), (0.56, 0.5), (0.68, 0.36), (0.62, 0.22), (0.78, 0.0)])
    o = S((0.74, 0.14), (1.2, 0.17), (2.4, 0.2), (2.6, 0.29), (2.86, 0.2), (3.5, 0.0))
    BL(d, o, 0.055, 0.06, holes=[NG(6, 0.06, 2.62, 0)])
    LN(d, [(2.7, 0), (3.4, 0)], x=0.05, w=0.018, g="dark")
    gl = ([(0.07, -0.06), (-0.07, 0.0), (0.07, 0.06)], [(0.07, 0.0), (-0.07, 0.0)], [(0.0, -0.07), (0.07, 0.0), (0.0, 0.07), (-0.06, 0.0)], [(0.07, -0.05), (0.0, 0.05), (-0.07, -0.05)], [(-0.07, -0.06), (0.07, -0.02), (-0.03, 0.02), (0.07, 0.07)])
    for i in range(9):
        LN(d, [(0.98 + 0.17 * i + a, b) for a, b in gl[i % 5]], x=0.056, w=0.026)
    GM(d, 0.6, 0, 0.07, 0.1)
    points(d, 0.9, 3.5)


@w("whisperwind_rapier", "rapier", 4)
def _(d):  # the guard a gust that never settled: three ribbons of steel wound round the hand
    HI(d, r=0.072, pom="drop")
    LA(d, "trim", [(0.5, 0.08), (0.56, 0.14), (0.64, 0.05)], 8)
    for k in range(3):
        P = [((0.12 + 0.24 * math.sin(math.pi * u)) * math.cos(u * 4.4 + 2.1 * k), 0.62 - 1.0 * u, (0.12 + 0.24 * math.sin(math.pi * u)) * math.sin(u * 4.4 + 2.1 * k)) for u in [i / 9 for i in range(10)]]
        d.add("trim", tube(P, [0.03, 0.034, 0.036, 0.036, 0.034, 0.03, 0.026, 0.022, 0.018, 0.01], 4), wear=None)
    b = lambda u, h, z=0: [[0, 0.62 + u * 3.35, z - h], [h * 0.6, 0.62 + u * 3.35, z], [0, 0.62 + u * 3.35, z + h], [-h * 0.6, 0.62 + u * 3.35, z]]
    d.add("blade", loft([b(0, 0.08), b(0.1, 0.075, 0.02), b(0.25, 0.066, -0.03), b(0.42, 0.058, 0.03), b(0.6, 0.048, -0.02), b(0.8, 0.034, 0.01), b(1, 0.003)]), wear=wearing(4))
    p = FL(d, "RingPivot", (0, 1.4, 0), spin=(0, 70, 0), bob=0.05, period=2.4)
    d.add("glow", tube([(0.2 * math.cos(a), 1.2 + 0.13 * a, 0.2 * math.sin(a)) for a in [i * 0.5 for i in range(9)]], [0.004, 0.012, 0.016, 0.018, 0.018, 0.016, 0.014, 0.01, 0.004], 3), pivot=p)
    points(d, 1.1, 3.97)


@w("shadowglass", "daggers", 4)
def _(d):  # flaked black glass, knapped not forged, violet only where the light finds an edge
    HI(d, r=0.078, pom="wedge")
    BX(d, "trim", (0.16, 0.12, 0.3), (0, 0.55, 0), 0.03)
    o = [(0.6, -0.1), (0.72, -0.22), (0.86, -0.16), (0.98, -0.25), (1.16, -0.18), (1.3, -0.24), (1.5, -0.13), (1.62, -0.15), (1.95, 0.02), (1.66, 0.13), (1.52, 0.1), (1.34, 0.21), (1.18, 0.15), (1.0, 0.24), (0.84, 0.15), (0.7, 0.2), (0.6, 0.1)]
    RB(d, o, [(0.66, 0.0, 0.07), (0.9, 0.03, 0.09), (1.12, -0.03, 0.07), (1.35, 0.03, 0.075), (1.6, -0.01, 0.045)])
    LN(d, [(1.1, -0.21), (1.3, -0.23), (1.5, -0.13)], [(0.86, 0.15), (1.0, 0.23), (1.18, 0.15)], x=0.014, w=0.03, lift=0.014)
    points(d, 0.8, 1.95)


@w("second_shadow_daggers", "daggers", 4)
def _(d):  # the blade, and its shadow a moment behind it
    HI(d, r=0.078, pom="moon")
    GD(d, [(0.48, 0), (0.48, 0.2), (0.38, 0.3), (0.56, 0.32), (0.66, 0.14), (0.68, 0)])
    o = [(0.64, -0.1), (1.0, -0.16), (1.4, -0.1), (1.85, 0.06), (1.4, 0.06), (0.64, 0.05)]
    BL(d, o, 0.05, 0.05, g="trim")
    sh = [(0.64, 0.08), (0.95, 0.12), (1.3, 0.13), (1.62, 0.28), (1.24, 0.3), (0.9, 0.26), (0.64, 0.18)]
    PL(d, "blade", sh, 0.03, 0.035, 0.01)
    PL(d, "glow", [(0.72, 0.21), (1.0, 0.31), (1.3, 0.47), (0.94, 0.42)], 0.02, 0.018, 0.008, wear=False)
    LN(d, [(0.76, -0.03), (1.4, -0.03)], x=0.051, w=0.024)
    points(d, 0.8, 1.85)


@w("wasp_sting_tanto", "tanto", 4)
def _(d):  # a wasp's abdomen for a grip end, bands to the point, two veined wings for the guard
    HI(d, 0.46, 0.074, pom=False)
    for i, (y, r) in enumerate(((-0.56, 0.12), (-0.72, 0.14), (-0.88, 0.12), (-1.02, 0.08))):
        LA(d, "blade" if i % 2 else "grip", [(y - 0.08, r * 0.8), (y, r), (y + 0.08, r * 0.8)], 7, wear=False)
    LA(d, "cap", [(-1.3, 0.004), (-1.12, 0.05), (-1.08, 0.07)], 5)
    for s in (1, -1):
        for y0, L in ((0.56, 0.62), (0.5, 0.44)):
            o = ST(C((y0, 0.06), (y0 + 0.02, 0.06 + L * 0.5), (y0 - 0.1, 0.06 + L)), [0.03, 0.1, 0.11, 0.07, 0.0])
            PL(d, "trim", [(y, z * s) for y, z in o][::s], 0.012, 0.024, 0.01)
            LN(d, [(y0, 0.1 * s), (y0 + 0.0, (0.06 + L * 0.8) * s)], x=0.024, w=0.014)
    for i in range(4):
        y0, y1, w0, w1 = 0.56 + 0.32 * i, 0.56 + 0.32 * (i + 1), 0.17 - 0.03 * i, 0.17 - 0.03 * (i + 1)
        o = [(y0, -w0), (y1 - 0.02, -w1 - 0.01), (y1 - 0.02, w1 * 0.8), (y0, w0 * 0.8)] if i < 3 else [(y0, -w0), (y1 + 0.3, 0.02), (y0, w0 * 0.8)]
        BL(d, o, 0.055 - 0.006 * i, 0.04, 0.01, g="blade" if i % 2 == 0 else "grip")
    d.add("glow", lathe([(0, 0.03), (0.06, 0.05), (0.14, 0.003)], 5).move(y=2.16, z=0.02))
    points(d, 0.7, 2.14)


@w("moonless_sai", "sai", 4)
def _(d):  # three black thorns, the outer two bent back like a bat's ears
    HI(d, r=0.076, pom="horns")
    RB(d, S((0.55, 0.1), (0.8, 0.06), (1.9, 0.05), (2.35, 0)), [(0.6, 0, 0.07), (2.2, 0, 0.03)])
    for s in (1, -1):
        o = ST(C((0.6, 0.05), (0.52, 0.34), (0.86, 0.56), (1.3, 0.44), (1.62, 0.56)), [0.08, 0.09, 0.09, 0.08, 0.06, 0.04, 0.0])
        BL(d, [(y, z * s) for y, z in o][::s], 0.05, 0.04)
        SP(d, "trim", [(0.7, 0.5 * s), (0.6, 0.68 * s), (0.36, 0.72 * s)], 0.13, 0.07)
    LN(d, [(0.8, 0), (1.7, 0)], x=0.06, w=0.024)
    GM(d, 0.64, 0, 0.075, 0.08)
    points(d, 0.9, 2.35)


@w("jade_serpent_hooks", "hookswords", 4)
def _(d):  # a snake standing on its tail: the body winds, the head hooks over with its fangs out
    HI(d, r=0.076, pom="drop")
    B = C((0.5, 0.0), (0.95, 0.14), (1.4, -0.08), (1.85, 0.12), (2.3, -0.04), (2.65, 0.02), (2.88, -0.18), (2.8, -0.46), n=3)
    BL(d, ST(B, [0.09, 0.1, 0.1, 0.1, 0.1, 0.11, 0.12, 0.14]), 0.055, 0.05)
    e = B[-1]
    BL(d, Q([(0.1, 0.1), (0.16, -0.08), (0.02, -0.36), (-0.06, -0.18), (-0.2, -0.3), (-0.12, 0.08)], *e), 0.07, 0.04, 0.02)
    d.add("glow", ico(0.045, 0).move(0.07, e[0] + 0.06, e[1] - 0.08) + ico(0.045, 0).move(-0.07, e[0] + 0.06, e[1] - 0.08))
    for i in range(3, 20, 3):
        LN(d, [(B[i][0] - 0.05, B[i][1] - 0.05), (B[i][0] + 0.03, B[i][1]), (B[i][0] - 0.05, B[i][1] + 0.05)], x=0.056, w=0.024, g="trim")
    g = ST(C((0.56, -0.12), (0.3, -0.52), (-0.1, -0.5), (-0.5, -0.12)), [0.05, 0.08, 0.09, 0.09, 0.08, 0.06, 0.04])
    PL(d, "trim", g, 0.025, 0.05, 0.02)
    SP(d, "trim", [(0.3, -0.56), (0.5, -0.74), (0.8, -0.72)], 0.14, 0.07)
    d.info["oneEdge"] = True
    points(d, 1.0, 2.8, -0.1, -0.7)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("wyvern_lance", "spear", 4)
def _(d):  # a wyvern's tail: vertebrae down the pole, the barbed spade at the end
    top = PO(d, 1.75, 2.7)
    for i in range(6):
        y = 1.2 + 0.27 * i
        r = 0.11 + 0.012 * i
        LA(d, "blade", [(y - 0.12, r * 0.7), (y, r * 1.2), (y + 0.1, r * 0.8)], 6, wear=False)
        SP(d, "trim", [(y, r), (y + 0.02, r + 0.16 + 0.02 * i), (y - 0.14, r + 0.26 + 0.02 * i)], 0.13, 0.07, wear=False)
    y = top + 0.05
    RB(d, [(y - 0.1, -0.1), (y + 0.1, -0.2), (y + 0.02, -0.44), (y + 0.42, -0.36), (y + 0.36, -0.52), (y + 0.84, -0.26), (y + 1.7, 0.0), (y + 0.84, 0.26), (y + 0.36, 0.52), (y + 0.42, 0.36), (y + 0.02, 0.44), (y + 0.1, 0.2), (y - 0.1, 0.1)], [(y, 0, 0.13), (y + 0.6, 0, 0.12), (y + 1.3, 0, 0.05)])
    LN(d, [(0.12, y + 0.2, 0.05), (0.1, y + 0.7, 0.05), (0.055, y + 1.2, 0.01)], [(0.12, y + 0.2, -0.05), (0.1, y + 0.7, -0.05), (0.055, y + 1.2, -0.01)], w=0.03, lift=0.014)
    points(d, y + 0.2, y + 1.7)


@w("stormfork", "trident", 4)
def _(d):  # square-shouldered: a tuning fork with a rod of lightning standing in it
    top = PO(d, 1.75, 2.7)
    collar(d, 4, top, 0.1)
    BX(d, "trim", (0.2, 0.18, 0.9), (0, top + 0.2, 0), 0.04)
    for s in (1, -1):
        o = [(top + 0.16, 0.32), (top + 0.16, 0.52), (top + 0.9, 0.52), (top + 1.0, 0.66), (top + 1.55, 0.44), (top + 0.9, 0.32)]
        BL(d, [(y, z * s) for y, z in o][::s], 0.07, 0.05)
        LN(d, [(top + 0.34, 0.42 * s), (top + 0.9, 0.42 * s)], x=0.071, w=0.03)
        BX(d, "cap", (0.17, 0.1, 0.28), (0, top + 0.62, 0.42 * s), 0.02)
    BL(d, ST([(top + 0.2, 0.0), (top + 0.7, 0.07), (top + 0.74, -0.06), (top + 1.2, 0.05), (top + 1.26, -0.05), (top + 1.9, 0.0)], [0.09, 0.09, 0.09, 0.07, 0.06, 0.0]), 0.06, 0.04, g="trim")
    d.add("glow", tube([(0, top + 1.3, 0.44), (0, top + 1.12, 0.2), (0, top + 1.3, 0.12), (0, top + 1.16, -0.1), (0, top + 1.34, -0.2), (0, top + 1.2, -0.44)], 0.02, 3))
    points(d, top + 0.3, top + 1.9)


@w("jr_tidewall_trident", "trident", 4)
def _(d):  # three waves standing up in a row, the middle one highest, each with its crest breaking
    top = PO(d, 1.75, 2.7)
    LA(d, "trim", [(top - 0.24, 0.09), (top - 0.1, 0.17), (top + 0.08, 0.12)], 8)
    PL(d, "trim", [(top, -0.62), (top + 0.12, -0.7), (top + 0.26, -0.5), (top + 0.18, 0.0), (top + 0.26, 0.5), (top + 0.12, 0.7), (top, 0.62), (top - 0.08, 0.0)], 0.03, 0.09, 0.05)
    for z, h, k in ((-0.46, 1.0, 0.85), (0.0, 1.45, 1.1), (0.46, 1.0, 0.85)):
        o = [(top + 0.12, z + 0.15 * k), (top + 0.12, z - 0.15 * k), (top + h * 0.6, z - 0.13 * k), (top + h * 0.86, z - 0.2 * k), (top + h * 0.84, z - 0.32 * k), (top + h * 1.02, z - 0.24 * k), (top + h * 1.16, z + 0.04), (top + h * 0.7, z + 0.13 * k)]
        BL(d, o, 0.065, 0.06)
        LN(d, C((top + 0.24, z + 0.02), (top + h * 0.6, z), (top + h * 0.92, z - 0.12 * k)), x=0.066, w=0.03)
    points(d, top + 0.2, top + 1.6)
    p = FL(d, "Shards", (0, top + 1, 0), bob=0.08, sway=(0, 0, 3), period=2.4)
    for y, z in ((1.24, -0.72), (1.66, -0.34), (1.3, 0.2)):
        d.add("glow", ico(0.045, 0).move(0, top + y, z), pivot=p)


@w("solar_glaive", "glaive", 4)
def _(d):  # a sun disc at the socket, the blade a flare thrown up from it
    top = PO(d, 1.75, 2.6)
    PL(d, "trim", STAR(10, 0.24, 0.42, top + 0.2, 0), 0.03, 0.09, 0.02)
    d.add("glow", ico(0.18, 1).scale(0.75, 1, 1).move(y=top + 0.2))
    BL(d, [(top + 0.4, 0.1), (top + 0.44, -0.24), (top + 0.9, -0.52), (top + 0.86, -0.3), (top + 1.3, -0.46), (top + 1.22, -0.2), (top + 1.9, -0.12), (top + 2.1, 0.12), (top + 1.6, 0.06), (top + 1.2, 0.2), (top + 0.8, 0.14)], 0.062, 0.08)
    SP(d, "trim", [(top + 0.3, 0.3), (top + 0.5, 0.56), (top + 0.86, 0.5)], 0.16, 0.08)
    LN(d, C((top + 0.5, -0.05), (top + 1.0, -0.14), (top + 1.7, 0.0)), x=0.062, w=0.04)
    points(d, top + 0.5, top + 2.1, -0.4, 0.1)


@w("galewall_bardiche", "bardiche", 4)
def _(d):  # a sail of steel, full of wind, slotted so that it whistles
    top = PO(d, 1.75, 2.5)
    for y in (1.3, 2.35):
        BX(d, "trim", (0.2, 0.18, 0.3), (0, y, -0.02), 0.04)
    o = [(1.05, -0.12), (1.2, -0.24), (1.6, -0.74), (2.3, -0.96), (3.0, -0.84), (3.6, -0.3), (3.7, 0.1), (3.2, -0.06), (2.6, -0.14), (1.5, -0.12)]
    sl = [ST(C((1.5 + 0.42 * i, -0.3 - 0.03 * i), (1.72 + 0.42 * i, -0.44 - 0.03 * i), (1.9 + 0.42 * i, -0.66 - 0.0 * i)), [0.0, 0.045, 0.05, 0.03, 0.0]) for i in range(3)]
    BL(d, o, 0.06, 0.09, holes=sl)
    for i in range(3):
        LN(d, C((1.52 + 0.42 * i, -0.22 - 0.03 * i), (1.82 + 0.42 * i, -0.36 - 0.03 * i), (2.02 + 0.42 * i, -0.62)), x=0.06, w=0.028)
    SP(d, "trim", [(top - 0.1, 0.08), (top + 0.1, 0.36), (top + 0.5, 0.42)], 0.18, 0.1)
    p = FL(d, "Tassel", (0, 1.24, 0.1), sway=(12, 0, 8), period=2)
    PL(d, "cloth", ST(C((1.24, 0.1), (1.1, 0.4), (1.3, 0.7), (1.12, 0.98)), [0.04, 0.08, 0.09, 0.07, 0.05, 0.03, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, 1.5, 3.7, -0.8, 0.0)


@w("glacier_halberd", "halberd", 4)
def _(d):  # a calving glacier: a cliff of ice for an axe, a berg for a spike, a pick of old blue ice
    top = PO(d, 1.75, 2.75)
    y = top - 0.2
    BL(d, [(y + 0.36, -0.1), (y + 0.6, -0.5), (y + 0.5, -0.98), (y + 0.24, -0.88), (y + 0.16, -1.06), (y - 0.1, -0.86), (y - 0.18, -1.0), (y - 0.5, -0.74), (y - 0.36, -0.5), (y - 0.5, -0.36), (y - 0.2, -0.1)], 0.1, 0.12, 0.012)
    RB(d, [(y + 0.3, -0.14), (y + 0.7, -0.26), (y + 1.1, -0.12), (y + 1.7, 0.03), (y + 1.2, 0.14), (y + 0.9, 0.26), (y + 0.3, 0.14)], [(y + 0.3, 0, 0.12), (y + 0.8, 0.0, 0.11), (y + 1.4, 0.02, 0.04)])
    d.add("blade", pk(y, 0.1, 0.72, 0.3), wear=wearing(4))
    BX(d, "trim", (0.24, 0.5, 0.26), (0, y + 0.06, 0), 0.05)
    LN(d, [(y + 0.36, -0.3), (y + 0.2, -0.44), (y + 0.26, -0.62), (y, -0.7)], [(y + 0.2, -0.44), (y - 0.16, -0.4), (y - 0.26, -0.58)], x=0.1, w=0.032)
    GM(d, y + 0.06, 0, 0.09, 0.13)
    points(d, y, y + 1.7, -0.8, 0)


def pk(y, z0, L, w_, drop=0.2):
    return horn([(0, y, z0), (0, y + w_ * 0.2, z0 + L * 0.4), (0, y, z0 + L * 0.75), (0, y - drop, z0 + L)], [w_, w_ * 0.8, w_ * 0.45, 0.004], [w_ * 0.8, w_ * 0.6, w_ * 0.36, 0.004])


@w("wraith_harvester", "scythe", 4)
def _(d):  # a torn shroud caught on a hook, a skull's hollow face at the bend
    top = PO(d, 1.85, 2.75)
    y = top
    BL(d, [(y + 0.1, 0.14), (y + 0.44, -0.12), (y + 0.4, -0.7), (y + 0.1, -1.24), (y - 0.5, -1.62), (y - 0.16, -1.2), (y - 0.02, -0.76), (y + 0.02, -0.3), (y - 0.14, 0.06)], 0.055, 0.08)
    for i, z in enumerate((-0.3, -0.55, -0.8, -1.02)):
        yy = y + 0.02 - 0.1 * i
        PL(d, "dark", [(yy + 0.04, z + 0.1), (yy + 0.02, z - 0.12), (yy - 0.34 - 0.08 * (i % 2), z - 0.1), (yy - 0.24, z), (yy - 0.44, z + 0.06)], 0.02, 0.02, 0.01, wear=False)
    sk = S((y - 0.12, 0.1), (y + 0.0, 0.12), (y + 0.06, 0.22), (y + 0.3, 0.2), (y + 0.42, 0.0))
    PL(d, "trim", sk, 0.04, 0.14, 0.07)
    IN(d, [(y + 0.12, -0.04), (y + 0.2, -0.16), (y + 0.24, -0.05)], 0.14, "glow", 0.012)
    IN(d, [(y + 0.12, 0.04), (y + 0.24, 0.05), (y + 0.2, 0.16)], 0.14, "glow", 0.012)
    for z in (-0.06, 0, 0.06):
        LN(d, [(y - 0.1, z), (y + 0.0, z)], x=0.1, w=0.018, g="dark")
    SP(d, "trim", [(y + 0.2, 0.18), (y + 0.4, 0.4), (y + 0.8, 0.42)], 0.13, 0.08)
    points(d, y + 0.1, y - 0.5, -0.3, -1.6)


@w("windrunner_javelins", "javelin", 4)
def _(d):  # a swift's body: long pointed head, swept wings halfway down, a forked tail
    d.add("wood", lathe([(-1.5, 0.03), (-1.1, 0.055), (2.3, 0.055)], 6))
    d.add("grip", grip(1.0, 0.075, 5, 8, y0=-0.5))
    RB(d, S((2.1, 0.06), (2.3, 0.15), (2.6, 0.12), (3.3, 0)), [(2.15, 0, 0.07), (3.0, 0, 0.03)])
    for s in (1, -1):
        for y, L in ((1.5, 0.6), (1.25, 0.42)):
            o = [(y + 0.1, 0.04), (y - 0.06, L * 0.6), (y - 0.5, L), (y - 0.26, L * 0.5), (y - 0.14, 0.04)]
            BL(d, [(a, b * s) for a, b in o][::s], 0.03, 0.03)
        PL(d, "trim", [(a, b * s) for a, b in [(-1.2, 0.03), (-1.36, 0.16), (-1.9, 0.26), (-1.5, 0.03)]][::s], 0.015, 0.02, 0.008)
    LA(d, "trim", [(1.96, 0.07), (2.05, 0.11), (2.16, 0.07)], 6)
    LN(d, [(2.3, 0), (2.9, 0)], x=0.06, w=0.024)
    d.add("glow", tube([(0.1 * math.cos(u * 10), 0.6 + 0.6 * u, 0.1 * math.sin(u * 10)) for u in [i / 12 for i in range(13)]], 0.012, 3))
    points(d, 2.2, 3.3)


# ── staffs ────────────────────────────────────────────────────────────────────
@w("sage_staff", "staff", 4)
def _(d):  # an armillary: three rings of crystal turning on three axes round a clear stone
    top = PO(d, 1.85, 2.3, off=0.85)
    collar(d, 4, top, 0.1)
    c = top + 0.66
    RD(d, "trim", HN([(0.06, top + 0.02), (0.24, top + 0.06), (0.3, top + 0.22)], 0.1, 0.07), 4)
    for k, (r, ax) in enumerate(((0.62, "x"), (0.5, "z"), (0.38, "y"))):
        p = FL(d, ("RingPivot", "RingPivot2", "RingPivot3")[k], (0, c, 0), spin=((0, 24, 0), (18, 0, 0), (0, 0, 26))[k], period=4)
        d.add("trim", hoop(r, 0.06, 0.035, 18, axis=ax).move(y=c), pivot=p)
        for i in range(4 if k else 6):
            a = 360 * i / (4 if k else 6) + 30
            g = gem(0.07, 0.17, 0.07, 4)
            g = g.move(y=r).rot("x", a) if ax == "x" else g.rot("x", 90).move(y=r).rot("z", a) if ax == "z" else g.move(x=r).rot("y", a)
            d.add("glow", g.move(y=c), pivot=p)
    p = FL(d, "Star", (0, c, 0), spin=(0, -30, 0), bob=0.03, period=3)
    GE(d, (0.24, 0.42), (0, c, 0), 6, pivot=p)
    d.point("Tip", (0, c + 0.6, 0)).point("Core", (0, c, 0))


@w("tidecaller_staff", "staff", 4)
def _(d):  # a wave curling over a drop of the sea
    top = PO(d, 1.85, 2.3, off=0.85)
    LA(d, "trim", [(top - 0.2, 0.09), (top - 0.08, 0.17), (top + 0.04, 0.12)], 8)
    W_ = C((top - 0.02, 0.0), (top + 0.36, 0.32), (top + 0.86, 0.4), (top + 1.24, 0.12), (top + 1.2, -0.3), (top + 0.94, -0.46), (top + 0.76, -0.34), n=3)
    BL(d, ST(W_, [0.1, 0.14, 0.19, 0.23, 0.22, 0.16, 0.1, 0.04]), 0.09, 0.07, 0.02)
    BL(d, ST(C((top, -0.04), (top + 0.2, -0.3), (top + 0.12, -0.62), (top + 0.3, -0.78)), [0.09, 0.1, 0.08, 0.06, 0.03, 0.0]), 0.06, 0.05)
    LN(d, W_[2:-3], x=0.09, w=0.04)
    for i in (9, 12, 15):
        p, q = W_[i], W_[i + 1]
        SP(d, "trim", [(p[0] + 0.1, p[1]), (p[0] + 0.24, p[1] - 0.14), (p[0] + 0.22, p[1] - 0.34)], 0.13, 0.07, wear=False)
    p = FL(d, "Star", (0, top + 0.72, -0.02), bob=0.05, spin=(0, 24, 0), period=2.8)
    d.add("glow", lathe([(-0.2, 0.05), (-0.12, 0.14), (0.02, 0.16), (0.14, 0.09), (0.34, 0.003)], 8).move(y=top + 0.68, z=-0.02), pivot=p)
    d.point("Tip", (0, top + 1.3, 0)).point("Core", (0, top + 0.72, 0))


@w("halo_crescent", "crescent", 4)
def _(d):  # horns up: a bull's crescent, the halo floating level across it
    top = PO(d, 1.85, 2.3, off=0.85)
    collar(d, 4, top, 0.1)
    c = top + 0.62
    BL(d, ST([(c + 0.56 * math.cos(math.radians(a)), 0.62 * math.sin(math.radians(a))) for a in range(52, 310, 17)], [0, 0.05, 0.08, 0.11, 0.14, 0.16, 0.17, 0.17, 0.17, 0.16, 0.14, 0.11, 0.08, 0.05, 0]), 0.07, 0.06)
    for s in (1, -1):
        SP(d, "trim", [(c - 0.2, 0.66 * s), (c - 0.02, 0.92 * s), (c + 0.4, 0.96 * s)], 0.16, 0.08)
    PL(d, "trim", S((c - 0.5, 0.0), (c - 0.42, 0.1), (c - 0.2, 0.05), (c + 0.02, 0.0)), 0.03, 0.1, 0.03)
    p = FL(d, "Halo", (0, c + 0.42, 0), spin=(0, 26, 0), bob=0.05, period=3.6)
    d.add("glow", hoop(0.46, 0.05, 0.045, 24).move(y=c + 0.42), pivot=p)
    d.add("trim", round__(gem(0.07, 0.22, 0.07, 4).move(0.46, c + 0.42, 0), 4), pivot=p)
    d.point("Star", (0, c + 0.42, 0)).point("Core", (0, c + 0.1, 0)).point("Tip", (0, c + 0.6, 0))


@w("snow_lotus_staff", "lotus", 4)
def _(d):  # a lotus of ice: straight-sided crystal petals round a cold white heart
    top = PO(d, 1.85, 2.35, 0.08, off=0.85)
    LA(d, "trim", [(top - 0.26, 0.09), (top - 0.12, 0.18), (top + 0.04, 0.12)], 6)
    for n, tilt, L, w_, st in ((6, 18, 0.86, 0.26, 0), (6, 46, 0.78, 0.28, 30), (6, 78, 0.62, 0.24, 0)):
        q = gem(0.1, L, w_, 4, low=0.55).move(y=L * 0.5).rot("z", -tilt).move(0.05, top + 0.04, 0)
        RD(d, "blade", q, n, st)
    q = gem(0.07, 0.4, 0.2, 4, low=0.5).move(y=0.2).rot("z", -112).move(0.06, top, 0)
    RD(d, "trim", q, 6, 30)
    p = FL(d, "Star", (0, top + 0.6, 0), spin=(0, 30, 0), bob=0.03, period=3.4)
    d.add("glow", star(6, 0.05, 0.17, 0.06).rot("y", 90).rot("z", 0).move(y=top + 0.62) + gem(0.12, 0.3, 0.12, 6).move(y=top + 0.62), pivot=p)
    d.point("Core", (0, top + 0.6, 0)).point("Tip", (0, top + 0.95, 0))


@w("sanctum_rod", "rod", 4)
def _(d):  # a chapel in small: four posts, a peaked roof, a light left on inside
    top = PO(d, 1.8, 2.1, 0.08, off=0.85)
    LA(d, "trim", [(top - 0.16, 0.09), (top - 0.04, 0.26), (top + 0.06, 0.28), (top + 0.1, 0.2)], 8)
    for a in (45, 135, 225, 315):
        d.add("blade", box(0.07, 0.56, 0.07, 0.015).move(0.27, top + 0.36, 0).rot("y", a), wear=wearing(4))
    for a in (0, 90, 180, 270):
        ar = FP([(0, 0.2), (0.12, 0.2), (0.24, 0.1), (0.28, 0.0), (0.24, -0.1), (0.12, -0.2), (0, -0.2), (0.1, -0.13), (0.19, 0.0), (0.1, 0.13)], 0.025, 0.01, 0.015).move(x=0.2, y=top + 0.44)
        d.add("trim", ar.rot("y", a))
    LA(d, "trim", [(top + 0.62, 0.3), (top + 0.68, 0.36), (top + 0.74, 0.3)], 4, turn=0.0)
    LA(d, "blade", [(top + 0.74, 0.3), (top + 1.3, 0.004)], 4, turn=0.0)
    d.add("trim", box(0.04, 0.3, 0.04, 0.008).move(y=top + 1.42) + box(0.04, 0.04, 0.18, 0.008).move(y=top + 1.44))
    p = FL(d, "Star", (0, top + 0.36, 0), bob=0.03, spin=(0, 20, 0), period=2.4)
    GE(d, (0.17, 0.34), (0, top + 0.36, 0), 6, pivot=p)
    q = FL(d, "RingPivot", (0, top + 0.9, 0), spin=(0, 26, 0), bob=0.03, period=4)
    RG(d, 0.52, 0.05, 0.03, y=top + 0.86, n=22, pivot=q, g="trim")
    for i in range(3):
        d.add("glow", ico(0.05, 0).move(0.52, top + 0.86, 0).rot("y", 120 * i), pivot=q)
    d.point("Core", (0, top + 0.36, 0)).point("Tip", (0, top + 1.5, 0))


@w("blossom_parasol", "parasol", 4)
def _(d):  # half open: a bell of overlapping petals about to turn right out
    d.soft |= {"cloth2"}
    d.col("cloth2", "blade")
    HI(d, r=0.072, pom="ball")
    d.add("wood", lathe([(0.48, 0.045), (2.9, 0.035)], 6))
    for n, k, st, y in ((8, 1.0, 0, 0.0), (8, 0.7, 22, 0.35)):
        P, lip = petal([(0.05, 2.62), (0.2 * k, 2.4), (0.36 * k, 1.9 + y * 0.6), (0.5 * k, 1.4 + y), (0.66 * k, 1.1 + y)], [0.05, 0.16, 0.28 * k + 0.05, 0.34 * k + 0.05, 0.02], cup=0.2, thick=0.012, lip=0.012 if k == 1 else None)
        d.add("cloth2", round__(P, n, st))
        if k == 1:
            d.add("trim", round__(lip, n, st))
    for a in range(0, 360, 90):
        d.add("trim", tube([(0.05, 1.1, 0), (0.36, 1.7, 0)], 0.016, 3).rot("y", a + 45))
    LA(d, "trim", [(1.02, 0.06), (1.08, 0.1), (1.16, 0.06)], 6)
    LA(d, "trim", [(2.56, 0.06), (2.66, 0.11), (2.74, 0.06), (3.05, 0.004)], 6)
    p = FL(d, "Shards", (0, 1.4, 0), spin=(0, 22, 0), bob=0.1, period=4)
    for i in range(5):
        d.add("glow", FP(S((-0.07, 0), (0, 0.05), (0.09, 0)), 0.012, 0.012, 0.004).rot("z", 50).move(0.8, 1.0 + 0.2 * (i % 3), 0).rot("y", 72 * i), pivot=p)
    points(d, 1.0, 3.0)


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("thunderbit_axes", "throwingaxes", 4)
def _(d):  # the bit a bolt's fork: two prongs and a sharp notch between
    HA(d, 1.35, 0.074)
    y = 1.12
    BL(d, Q([(0.2, 0.12), (0.26, -0.14), (0.62, -0.34), (0.36, -0.42), (0.44, -0.78), (0.12, -0.5), (0.04, -0.4), (-0.1, -0.54), (-0.44, -0.62), (-0.24, -0.38), (-0.4, -0.3), (-0.16, -0.12), (-0.14, 0.12)], y), 0.062, 0.07)
    LN(d, [(y + 0.1, 0.0), (y + 0.16, -0.24), (y + 0.24, -0.4), (y + 0.34, -0.64)], [(y + 0.05, -0.1), (y - 0.12, -0.34), (y - 0.32, -0.52)], x=0.062, w=0.034)
    SP(d, "trim", [(y + 0.05, 0.08), (y + 0.2, 0.3), (y + 0.02, 0.5)], 0.22, 0.12)
    LA(d, "trim", [(y + 0.18, 0.09), (y + 0.24, 0.12), (y + 0.5, 0.004)], 5)
    points(d, y - 0.2, y + 0.3, -0.5, -0.7)


@w("thunderhead", "greataxe", 4)
def _(d):  # an anvil cloud: billows along the back, a flat front that comes down like rain
    y1 = 2.5
    shaft(d, 4, -1.15, y1, 0.105, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.35
    o = [(0.3, -0.12), (0.66, -0.3), (0.86, -0.7), (0.7, -1.06), (-0.62, -1.12), (-0.8, -0.86), (-0.5, -0.4), (-0.3, -0.12)]
    BL(d, Q(o, y), 0.08, 0.12)
    for a, b, r in ((0.5, -0.22, 0.2), (0.74, -0.5, 0.22), (0.3, -0.36, 0.17), (0.02, 0.32, 0.26), (0.32, 0.42, 0.2), (-0.2, 0.46, 0.18), (0.1, 0.62, 0.16)):
        d.add("blade", ico(r, 1).scale(0.55, 1, 1).move(0, y + a, b), wear=None)
    for k, z in enumerate((-0.6, -0.84)):
        LN(d, [(y + 0.5 - 0.1 * k, z), (y + 0.1, z - 0.08), (y + 0.14, z + 0.06), (y - 0.5, z - 0.06)], x=0.08, w=0.045)
    BX(d, "trim", (0.24, 0.62, 0.26), (0, y, 0), 0.05)
    points(d, y - 0.6, y + 0.7, -1.05, -1.05)


@w("golem_maul", "hammer", 4)
def _(d):  # a golem's own closed fist on the end of a beam
    shaft(d, 4, -1.1, 1.6, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.8
    BX(d, "blade", (0.7, 0.74, 0.66), (0, y, 0.12), 0.1)
    for i, a in enumerate((-0.28, -0.09, 0.1, 0.29)):
        BX(d, "blade", (0.76, 0.17, 0.34), (0, y + a, -0.38 - 0.02 * (i % 2)), 0.05)
        BX(d, "blade", (0.3, 0.16, 0.26), (0.32, y + a, -0.1), 0.04, wear=False)
    BX(d, "blade", (0.2, 0.44, 0.24), (-0.42, y + 0.04, -0.2), 0.05, rot=(("x", -14),))
    LA(d, "trim", [(y - 0.6, 0.2), (y - 0.5, 0.32), (y - 0.36, 0.32)], 8)
    LA(d, "trim", [(-0.05, 0.3), (0.05, 0.3)], 8, at=(0, y, 0.5), rot=(("x", 90),))
    d.add("glow", ico(0.2, 0).scale(1, 1, 0.5).move(y=y, z=0.56))
    for a in (-0.185, 0.005, 0.195):
        LN(d, [(0.385, y + a, -0.52), (0.385, y + a, -0.24)], w=0.03, lift=0.014)
    d.point("StrikeFace", (0, y, -0.58)).point("HammerCore", (0, y, 0.4))
    points(d, y - 0.3, y, -0.5, -0.58)


@w("stormanvil", "warhammer", 4)
def _(d):  # an anvil turned on its side, horn and all
    y1 = 2.2
    shaft(d, 4, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.08
    PL(d, "blade", [(y + 0.34, -0.6), (y - 0.3, -0.6), (y - 0.36, -0.42), (y - 0.16, -0.22), (y - 0.16, 0.12), (y - 0.36, 0.3), (y - 0.36, 0.42), (y - 0.1, 0.46), (y + 0.02, 0.62), (y + 0.24, 1.12), (y + 0.34, 0.5)], 0.06, 0.25, 0.18, wear=wearing(4))
    PL(d, "trim", [(y + 0.34, -0.66), (y + 0.42, -0.66), (y + 0.42, 0.44), (y + 0.34, 0.5)], 0.02, 0.28, 0.24)
    BX(d, "trim", (0.56, 0.24, 0.3), (0, y + 0.02, -0.02), 0.04)
    LN(d, [(y + 0.24, -0.5), (y + 0.06, -0.34), (y + 0.14, -0.28), (y - 0.1, -0.16)], x=0.25, w=0.045)
    LN(d, [(y + 0.24, 0.24), (y + 0.1, 0.44), (y + 0.2, 0.5), (y + 0.22, 0.86)], x=0.22, w=0.04)
    d.add("glow", plate(NG(6, 0.16), 0.03, 0.03, 0.01).rot("y", 90).move(y=y + 0.02, z=-0.62))
    LA(d, "trim", [(y + 0.4, 0.1), (y + 0.5, 0.12), (y + 0.78, 0.004)], 6)
    d.point("StrikeFace", (0, y, -0.68)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.5, -0.68)


@w("warden_mace", "mace", 4)
def _(d):  # six flanges cut like a castle key's wards, a watch-lamp in the middle
    HA(d, 1.5, 0.08)
    y = 1.86
    q = FP([(-0.4, 0.06), (-0.34, 0.2), (-0.16, 0.24), (-0.16, 0.38), (0.0, 0.4), (0.0, 0.3), (0.1, 0.3), (0.1, 0.44), (0.3, 0.4), (0.44, 0.06)], 0.05, 0.03, 0.02)
    RD(d, "blade", q.move(y=y).rot("y", 90), 6)
    d.add("glow", lathe([(-0.3, 0.1), (0.0, 0.17), (0.32, 0.1)], 6).move(y=y))
    LA(d, "trim", [(y - 0.5, 0.09), (y - 0.44, 0.16), (y - 0.36, 0.14)], 8)
    LA(d, "trim", [(y + 0.4, 0.14), (y + 0.46, 0.18), (y + 0.52, 0.08), (y + 0.6, 0.12), (y + 0.68, 0.1), (y + 0.86, 0.004)], 8)
    points(d, y - 0.4, y + 0.5, -0.3, -0.3)
    d.point("StrikeFace", (0, y, -0.42))


@w("thornstar", "flail", 4)
def _(d):  # two burrs on one stem: seed-heads grown big, hooks on every thorn
    put_grip(d, 4, -0.52, 0.52, 0.085)
    PM(d, "claw", -0.52)
    TB(d, "wood", [(0.48, 0), (0.7, 0.04), (0.94, 0.0)], 0.08, 6)
    LA(d, "trim", [(0.86, 0.09), (0.94, 0.13), (1.08, 0.06)], 6)
    for h, (L, r, dx) in enumerate(((0.56, 0.24, -0.1), (0.9, 0.2, 0.12))):
        p = FL(d, "Ball%d" % h if h else "Ball", (0, 1.02, 0), sway=(9 + 3 * h, 0, 7), period=2.2 + 0.4 * h, level=(0, 0.3, -0.95))
        d.add("trim", chain([(0, 1.02, 0), (dx * 0.6, 1.06, -L * 0.5), (dx, 0.98, -L)], 0.15, 0.022, 3, 6), pivot=p)
        c = np.array([dx, 0.94, -L - r])
        d.add("blade", ico(r, 1).move(*c), pivot=p, wear=wearing(4))
        for v in ico(1.0, 0).v:
            v = np.array(v) / np.linalg.norm(v)
            side = np.cross(v, [0.3, 0.9, 0.2])
            side /= np.linalg.norm(side)
            d.add("trim", horn([tuple(c + v * r * 0.9), tuple(c + v * r * 1.5), tuple(c + v * r * 1.75 + side * r * 0.6)], [r * 0.42, r * 0.26, 0.004], [r * 0.34, r * 0.2, 0.004]), pivot=p)
        d.add("glow", ico(r * 0.45, 0).move(*(c + np.array([r * 0.78, 0, 0]))) + ico(r * 0.45, 0).move(*(c - np.array([r * 0.78, 0, 0]))), pivot=p)
    points(d, 0.8, 0.9, 0, -1.2)

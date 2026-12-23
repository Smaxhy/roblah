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
    d.add("trim", box(0.04, 0.2, 0.04, 0.008).move(y=top + 1.36) + star(4, 0.04, 0.11, 0.04, up=0.18).move(y=top + 1.54) + star(4, 0.04, 0.11, 0.04, up=0.18).rot("y", 180).move(y=top + 1.54))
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


# ── lashes, fists, shields ────────────────────────────────────────────────────
@w("emberlash", "whip", 4)
def _(d):  # a cord of cinders: burnt links round a burning thread, a coal at the end
    HI(d, r=0.085, pom="crown")
    LA(d, "trim", [(0.48, 0.09), (0.56, 0.17), (0.6, 0.1), (0.66, 0.14), (0.74, 0.05)], 6)
    p = FL(d, "Coil", (0, 0.7, 0), sway=(7, 0, 5), period=2.6, level=(0, 0, -1))
    cz, cy, N = -0.8, 0.86, 30
    pts = [(0, 0.7, 0), (0, 0.86, -0.06), (0, 0.98, -0.2)]
    for i in range(N + 1):
        a = math.radians(80 + 360 * i / 12)
        q = 0.36 + 0.12 * i / N
        pts.append((0.075 * (i / 12 - 1.2), cy + q * math.cos(a) * 1.1, cz + q * math.sin(a)))
    pts += [(0.14, cy - 0.44, cz - 0.4), (0.1, cy - 0.4, cz - 0.7), (0.05, cy - 0.2, cz - 0.9)]
    d.add("glow", tube(pts, 0.024, 4), pivot=p)
    for i in range(3, len(pts) - 2, 2):
        a, b = np.array(pts[i]), np.array(pts[i + 1])
        d.add("blade", tube([tuple(a), tuple((a + b) / 2), tuple(b)], [0.045, 0.07, 0.04], 5), pivot=p)
    e = pts[-1]
    d.add("blade", gem(0.2, 0.3, 0.2, 5).rot("x", -60).move(*e), pivot=p, wear=wearing(4))
    d.add("glow", gem(0.1, 0.34, 0.1, 4).rot("x", -60).move(e[0], e[1] + 0.03, e[2] - 0.12), pivot=p)
    points(d, 0.6, 0.9, 0, e[2])


@w("titan_fists", "gauntlets", 4)
def _(d):  # two boulders that happen to have fingers
    rng = random.Random(8)
    b = lambda sx, sy, sz, seed: Geo([[p[0] * (1 + 0.05 * math.sin(seed + 9 * p[1])), p[1], p[2] * (1 + 0.05 * math.cos(seed + 7 * p[1]))] for p in box(sx, sy, sz, min(sx, sy, sz) * 0.2).v], box(sx, sy, sz, min(sx, sy, sz) * 0.2).f)
    d.add("grip", shell(0.1, 0.8, 0.56, 0.56))
    d.add("blade", b(1.44, 0.62, 1.44, 1).move(0.06, -0.12, 0), wear=wearing(4))
    d.add("blade", b(1.3, 0.3, 1.34, 3).move(0.03, 0.4, 0), wear=wearing(4))
    d.add("dark", b(1.24, 0.12, 1.24, 2).move(0.03, 0.24, 0))
    for i in range(4):
        z = (i - 1.5) * 0.34
        d.add("blade", b(0.5, 0.4, 0.31, i).move(0.52, -0.5 - 0.03 * (i % 2), z), wear=wearing(4))
        d.add("blade", b(0.5, 0.3, 0.3, i + 5).move(0.0, -0.58, z))
        LN(d, [(0.775, -0.36, z), (0.78, -0.48, z + 0.06), (0.775, -0.52, z - 0.04), (0.775, -0.66, z + 0.02)], w=0.035, lift=0.016, two=False)
    BK(d, "trim", NG(6, 0.3, 0.1, 0), 0.78, 0.1, 0.05, 0.04)
    BK(d, "glow", NG(6, 0.18, 0.1, 0), 0.87, 0.04, 0.03, 0.015, wear=False)
    for a in (0, 90, 180, 270):
        d.add("trim", box(0.12, 0.34, 0.2, 0.03).move(0.68, 0.42, 0).rot("y", a), wear=0.012)
    d.info["mirror"] = True
    d.point("KnuckleR", (0.5, -0.74, 0)).point("Tip", (0.5, -0.76, 0)).point("EdgeTip", (0.5, -0.7, 0.6)).point("EdgeBase", (0.5, -0.7, -0.6))


@w("silent_moon_katars", "katar", 4)
def _(d):  # a crescent for a blade, laid across the fist: it cuts without being thrust
    q = 0.56
    for z in (-1, 1):
        d.add("trim", FP([(0.6, -0.1), (0.66, 0.05), (0.4, 0.14), (-0.1, 0.1), (-0.1, -0.12), (0.4, -0.06)], 0.05, 0.02, 0.03).rot("y", 90).move(z=z * (q + 0.04)), wear=0.012)
    d.add("grip", shell(0.3, 0.46, q, q) + shell(0.0, 0.12, q, q))
    BX(d, "trim", (0.2, 0.14, q * 2 + 0.2), (0, -0.12, 0), 0.03)
    o = ST([(-0.12 - 0.94 * math.cos(math.radians(a)) + 0.0, 0.98 * math.sin(math.radians(a))) for a in range(-78, 79, 12)], [0.0, 0.05, 0.09, 0.14, 0.18, 0.21, 0.23, 0.24, 0.23, 0.21, 0.18, 0.14, 0.09, 0.05])
    BL(d, o, 0.06, 0.1)
    for z in (-0.4, 0.0, 0.4):
        BX(d, "trim", (0.09, 0.62 if z == 0 else 0.5, 0.11), (0, -0.44 if z == 0 else -0.38, z), 0.02)
    LN(d, [(-0.12 - 0.94 * math.cos(math.radians(a)), 0.98 * math.sin(math.radians(a))) for a in range(-54, 55, 12)], x=0.061, w=0.032)
    GM(d, -0.12, 0, 0.09, 0.1)
    d.info["mirror"] = True
    d.point("KnuckleR", (0, -0.6, 0)).point("Tip", (0, -1.28, 0)).point("EdgeTip", (0, -0.6, -0.9)).point("EdgeBase", (0, -0.6, 0.9))


@w("bulwark", "shield", 4)
def _(d):  # a battered wall of a shield: a corner gone, patched with plates, dents and all
    F.arming(d, 4, "sword")
    o = [(1.24, -0.72), (1.36, -0.3), (1.2, 0.0), (1.3, 0.3), (0.98, 0.5), (1.02, 0.66), (0.7, 0.92), (0.1, 0.94), (-0.5, 0.74), (-1.05, 0.34), (-1.34, 0.0), (-1.05, -0.36), (-0.5, -0.76), (0.1, -0.94), (0.8, -0.92)]
    SH(d, o, 0.1, 0.07, 0.06)
    for q in ([(1.16, -0.7), (1.2, -0.12), (0.62, -0.08), (0.56, -0.76)], [(0.4, 0.2), (0.62, 0.8), (0.02, 0.84), (-0.06, 0.18)], [(-0.3, -0.6), (-0.24, 0.02), (-0.86, 0.06), (-0.84, -0.34)]):
        SF(d, "trim", q, 0.1, 0.05, 0.03, 0.03)
        for y, z in q:
            c = np.mean(q, 0)
            d.add("cap", ico(0.045, 0).move(0.16, y + (c[0] - y) * 0.16, z + (c[1] - z) * 0.16), "L")
    LL(d, [(0.9, 0.3), (0.5, 0.1), (0.34, 0.14), (0.0, -0.2)], x=0.1, g="dark", w=0.03)
    LL(d, [(0.1, -0.7), (-0.06, -0.3)], [(-0.2, 0.5), (-0.6, 0.3)], x=0.1, g="dark", w=0.026)
    SF(d, "trim", NG(8, 0.3, 0.1, 0.0), 0.12, 0.12, 0.07, 0.06)
    GL(d, 0.1, 0, 0.12, 0.23, 1.0)
    BEND(d)


@w("obsidian_rampart", "towershield", 4)
def _(d):  # one sheet of black glass, struck to shape: great scallops of light down it
    F.arming(d, 4, "baton")
    o = [(2.2, -0.62), (1.7, -0.1), (1.62, 0.36), (1.1, 0.94), (0.5, 0.86), (0.1, 1.06), (-0.7, 0.92), (-1.0, 0.98), (-1.5, 0.66), (-2.1, 0.44), (-1.8, -0.1), (-1.5, -0.62), (-0.8, -0.86), (-0.4, -1.06), (0.4, -0.94), (0.9, -1.08), (1.5, -0.98)]
    inner = [(1.3, 0.1, 0.14), (0.8, -0.3, 0.2), (0.5, 0.36, 0.17), (0.0, -0.2, 0.21), (-0.4, 0.3, 0.16), (-0.8, -0.3, 0.18), (-1.3, 0.1, 0.12)]
    d.add("blade", relief(o, inner, [(0, 1), (1, 3), (0, 2), (2, 3), (3, 4), (3, 5), (4, 6), (5, 6)], rim=0.03, two=False, cap=True), "L", wear=wearing(4))
    shield_back(d, 4, 1)
    LL(d, [(1.3, 0.1), (0.8, -0.3), (0.0, -0.2)], [(0.0, -0.2), (-0.4, 0.3), (-1.3, 0.1)], x=0.205, w=0.03)
    for y in (0.9, -0.9):
        SF(d, "trim", [(y - 0.12, -1.04), (y + 0.12, -1.04), (y + 0.1, -0.5), (y, -0.36), (y - 0.1, -0.5)], 0.12, 0.08, 0.03, 0.04)
        SF(d, "trim", [(y - 0.1, 0.5), (y, 0.36), (y + 0.1, 0.5), (y + 0.12, 1.04), (y - 0.12, 1.04)], 0.12, 0.08, 0.03, 0.04)
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("jr_irontide_rampart", "towershield", 4)
def _(d):  # beetle shells riveted into a wall: two wing-cases, a horned head over the top
    F.arming(d, 4, "baton")
    half = [(1.3, 0.02), (1.44, 0.4), (1.2, 0.84), (0.4, 1.06), (-0.6, 0.98), (-1.4, 0.6), (-1.9, 0.06)]
    for s in (1, -1):
        o = [(y, z * s) for y, z in half][::s]
        SF(d, "blade", o, 0.02, 0.17, 0.2, 0.05)
        for k in range(3):
            LL(d, [(1.1 - 0.1 * k, (0.26 + 0.22 * k) * s), (0.0, (0.3 + 0.23 * k) * s), (-1.2 + 0.2 * k, (0.2 + 0.17 * k) * s)], x=0.185, w=0.028, g="dark")
    SH(d, [(1.3, 0.3), (0.4, 0.8), (-1.2, 0.5), (-1.6, 0.0), (-1.2, -0.5), (0.4, -0.8), (1.3, -0.3)], 0.04, 0.05, 0.02)
    SF(d, "trim", S((1.06, 0.0), (1.16, 0.52), (1.5, 0.62), (1.66, 0.3), (1.6, 0.0)), 0.12, 0.14, 0.06, 0.05)
    for s in (1, -1):
        d.add("trim", horn([(0.18, 1.56, 0.2 * s), (0.24, 1.94, 0.42 * s), (0.2, 2.2, 0.2 * s)], [0.17, 0.13, 0.004], [0.13, 0.1, 0.004]), "L", wear=0.012)
        d.add("glow", ico(0.075, 0).move(0.26, 1.34, 0.3 * s), "L")
        for y in (0.8, 0.0, -0.8):
            d.add("cap", ico(0.06, 0).move(0.16, y, (0.86 - 0.1 * (y < -0.5) * 2) * s), "L")
    LL(d, [(1.0, 0), (-1.7, 0)], x=0.09, w=0.05)
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("harbor_wall_shield", "towershield", 4)
def _(d):  # a slab of sea wall: a plain block with a wave cut across it, weed and a mooring ring
    F.arming(d, 4, "baton")
    o = [(1.6, -0.94), (1.72, -0.2), (1.62, 0.3), (1.74, 0.94), (-1.5, 0.98), (-1.66, 0.4), (-1.52, -0.2), (-1.7, -0.96)]
    SH(d, o, 0.17, 0.06, 0.12, curve=0.06)
    for y in (0.95, -0.95):
        LL(d, [(y, -0.94), (y, 0.94)], x=0.17, w=0.035, g="dark")
    LL(d, [(0.94, 0.2), (-0.1, 0.2)], [(-0.94, -0.3), (-1.6, -0.3)], [(1.6, -0.4), (0.96, -0.4)], x=0.17, w=0.035, g="dark")
    wv = C((-0.5, -0.96), (0.0, -0.5), (0.45, -0.1), (0.4, 0.26), (0.16, 0.2), (0.0, 0.5), (0.2, 0.96), n=2)
    SF(d, "trim", wv + [(-0.5, 0.96)], 0.17, 0.05, 0.03, 0.03)
    LL(d, C((-0.3, -0.92), (0.1, -0.5), (0.52, -0.12), (0.46, 0.3), (0.26, 0.3), n=2), x=0.215, w=0.045)
    d.add("cap", hoop(0.2, 0.07, 0.06, 12, axis="x").move(0.26, 1.02, 0.44), "L", wear=0.011)
    BXL = box(0.12, 0.16, 0.16, 0.03).move(0.22, 1.24, 0.44)
    d.add("cap", BXL, "L", wear=0.011)
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("gale_buckler", "buckler", 4)
def _(d):  # a propeller: four curved vanes round a boss, gaps between for the wind to go through
    F.arming(d, 4, "sword")
    sw = d.groups
    for i in range(4):
        P = [(r * math.cos(math.radians(90 * i + t)), r * math.sin(math.radians(90 * i + t))) for r, t in ((0.2, 0), (0.45, 6), (0.7, 20), (0.92, 44))]
        o = ST(P, [0.16, 0.2, 0.2, 0.0])
        d.add("blade", FP(o, 0.05, 0.04, 0.012).move(x=0.06), "L", wear=wearing(4))
        LL(d, P[:3], x=0.112, w=0.03)
    d.add("trim", hoop(0.86, 0.09, 0.05, 24, axis="x").move(x=0.05), "L", wear=0.012)
    SF(d, "trim", NG(8, 0.3), 0.06, 0.16, 0.12, 0.06)
    d.add("glow", gem(0.14, 0.2, 0.2, 6).move(x=0.24), "L")
    shield_back(d, 4, 1)
    d.point("ShieldFace", (0.3, 0, 0), "L")


@w("frostfjord_round", "roundshield", 4)
def _(d):  # a longship's shield frozen over: boards, an iron knot, ice hanging off the rim
    F.arming(d, 4, "axe")
    o = []
    for i in range(24):
        a = 15 * i
        r = 1.18
        if 105 <= a <= 255:
            r = 1.18 + (0.34 if i % 2 else 0.0) * (1 - abs(a - 180) / 130)
        o.append((r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
    SH(d, o, 0.09, 0.05, 0.03)
    for z in (-0.72, -0.36, 0.0, 0.36, 0.72):
        h = math.sqrt(1.02 - z * z)
        LL(d, [(-h, z), (h, z)], x=0.09, w=0.026, g="dark")
    for a in (0, 90):
        q = FP(ST(C((-0.95, 0.0), (-0.4, 0.26), (0.0, 0.0), (0.4, -0.26), (0.95, 0.0)), [0.03, 0.08, 0.07, 0.08, 0.03]), 0.05, 0.02, 0.03).rot("x", a + 45).move(x=0.1)
        d.add("trim", q, "L", wear=0.011)
    d.add("trim", lathe([(0, 0.32), (0.08, 0.3), (0.2, 0.12), (0.24, 0.004)], 10).rot("z", -90).move(x=0.1), "L", wear=0.012)
    d.add("glow", hoop(0.32, 0.04, 0.03, 14, axis="x").move(x=0.13), "L")
    for a in (30, 75, 285, 330):
        d.add("trim", box(0.07, 0.2, 0.12, 0.02).move(0.12, 1.06, 0).rot("x", a), "L", wear=0.01)
    BEND(d)


@w("tidewall_set", "shieldspear", 4)
def _(d):  # a cockle shell for the shield; a narwhal's horn for the spear
    top = PO(d, 1.6, 2.6, 0.078)
    LA(d, "trim", [(top - 0.2, 0.09), (top - 0.06, 0.16), (top + 0.04, 0.12)], 8)
    rings = []
    for i in range(9):
        u = i / 8
        r = 0.13 * (1 - u) + 0.003
        rings.append([[(r if k % 2 == 0 else r * 0.62) * math.cos(math.pi * k / 3 + u * 5), top + 1.4 * u, (r if k % 2 == 0 else r * 0.62) * math.sin(math.pi * k / 3 + u * 5)] for k in range(6)])
    d.add("blade", loft(rings), wear=None)
    d.add("glow", tube([(0.09 * (1 - u) * math.cos(u * 5 + 0.5), top + 1.4 * u, 0.09 * (1 - u) * math.sin(u * 5 + 0.5)) for u in [i / 9 for i in range(9)]], 0.018, 3))
    o = [(-0.86, -0.34)]
    for i in range(9):
        a = -100 + 25 * i
        o += [(-0.2 + 1.24 * math.cos(math.radians(a - 8)), 1.12 * math.sin(math.radians(a - 8))), (-0.2 + 1.36 * math.cos(math.radians(a + 4)), 1.2 * math.sin(math.radians(a + 4)))]
    o += [(-0.86, 0.34), (-1.2, 0.3), (-1.2, -0.3)]
    SH(d, o, 0.1, 0.05, 0.04)
    for i in range(8):
        a = math.radians(-88 + 25 * i)
        SF(d, "blade" if i % 2 else "trim", [(-0.8, 0.06 * (i - 3.5) - 0.02), (-0.8, 0.06 * (i - 3.5) + 0.02), (-0.2 + 1.18 * math.cos(a + 0.1), 1.04 * math.sin(a + 0.1)), (-0.2 + 1.18 * math.cos(a - 0.1), 1.04 * math.sin(a - 0.1))][::-1], 0.09, 0.07, 0.03, 0.02, wear=False)
    SF(d, "trim", [(-1.22, -0.36), (-1.22, 0.36), (-0.78, 0.44), (-0.66, 0.0), (-0.78, -0.44)][::-1], 0.1, 0.1, 0.05, 0.05)
    GL(d, -0.94, 0, 0.12, 0.2, 1.0)
    BEND(d)
    points(d, top + 0.2, top + 1.4)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("venomstar_shuriken", "shuriken", 4)
def _(d):  # a six-legged thing: hooked blades, grooves that drip
    y = 0.98
    o = []
    for i in range(6):
        a = 60 * i
        for t, r in ((-4, 0.62), (10, 0.66), (8, 0.4), (24, 0.26), (40, 0.3)):
            o.append((y + r * math.cos(math.radians(a + t)), r * math.sin(math.radians(a + t))))
    BL(d, o, 0.045, 0.05)
    for i in range(6):
        a = math.radians(60 * i + 2)
        LN(d, [(y + 0.16 * math.cos(a), 0.16 * math.sin(a)), (y + 0.52 * math.cos(a + 0.04), 0.52 * math.sin(a + 0.04))], x=0.046, w=0.036)
    d.add("trim", lathe([(-0.07, 0.17), (0.07, 0.17)], 6).rot("z", 90).move(y=y), wear=0.011)
    d.add("glow", ico(0.09, 0).move(y=y, x=0.07) + ico(0.09, 0).move(y=y, x=-0.07))
    for s in (1, -1):
        g = FP(Q(o, 0, 0, 0.72), 0.034, 0.03, 0.006).move(y=-0.72 * y).rot("x", 30 * s).move(x=0.1 * s, y=y - 0.12, z=-0.42 * s)
        d.add("blade", g, wear=wearing(4))
    d.add("grip", box(0.12, 0.6, 0.3, 0.05).move(y=0.4), tone=0.8)
    points(d, y - 0.5, y + 0.6)


@w("sunwheel_chakrams", "chakram", 4)
def _(d):  # a wheel with spokes of light and a flat-cut flame for every spoke
    y, r = 1.1, 0.58
    o = []
    for i in range(12):
        a = 30 * i
        for t, k in ((-6, 1.0), (4, 1.32), (14, 1.02)):
            o.append((y + r * k * math.cos(math.radians(a + t)), r * k * math.sin(math.radians(a + t))))
    BL(d, o, 0.045, 0.05, holes=[NG(16, r * 0.76, y, 0)], hb=0.03)
    for i in range(8):
        a = 45 * i + 10
        d.add("trim" if i % 2 else "glow", FP([(0.12, -0.035), (r * 0.8, -0.05), (r * 0.8, 0.05), (0.12, 0.035)], 0.035, 0.015, 0.015).rot("x", a).move(y=y))
    d.add("trim", lathe([(-0.08, 0.16), (0.08, 0.16)], 10).rot("z", 90).move(y=y), wear=0.011)
    GM(d, y, 0, 0.09, 0.08, 1.0, set_=False)
    LN(d, NG(18, r * 0.88, y, 0) + NG(18, r * 0.88, y, 0)[:1], x=0.045, w=0.03)
    d.add("grip", box(0.14, 0.16, 0.5, 0.05).move(y=y - r * 0.92) + box(0.1, 0.44, 0.16, 0.04).move(y=0.24))
    points(d, 0.6, y + r)


@w("chainspark_bolas", "bolas", 4)
def _(d):  # three little batteries: finned drums, arcs jumping one to the next
    HI(d, 0.3, 0.088, pom=False)
    cs = []
    for i, (a, L) in enumerate(((0, 1.05), (120, 1.3), (240, 1.5))):
        p = FL(d, "Ball%d" % i if i else "Ball", (0, 0.28, 0), sway=(7 + 2 * i, 0, 9 - 2 * i), period=2.0 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.24 * math.cos(math.radians(a)), 0.24 * math.sin(math.radians(a))
        d.add("trim", chain([(0, 0.26, 0), (x * 0.6, L * 0.6, z * 0.6), (x, L, z)], 0.15, 0.02, 3, 6), pivot=p)
        for k in range(4):
            d.add("blade" if k % 2 == 0 else "dark", lathe([(k * 0.09, 0.15 if k % 2 == 0 else 0.1), (k * 0.09 + 0.08, 0.15 if k % 2 == 0 else 0.1)], 8).move(x, L, z), pivot=p, wear=None)
        d.add("glow", gem(0.12, 0.2, 0.12, 5).move(x, L + 0.44, z), pivot=p)
        d.add("trim", lathe([(-0.05, 0.05), (0, 0.17)], 8).move(x, L, z), pivot=p)
        cs.append((x, L + 0.4, z))
    d.add("glow", tube([cs[0], tuple((np.array(cs[0]) + cs[1]) / 2 + np.array([0.08, 0.08, 0])), cs[1]], 0.014, 3) + tube([cs[1], tuple((np.array(cs[1]) + cs[2]) / 2 + np.array([-0.08, 0.1, 0.0])), cs[2]], 0.014, 3), pivot="Ball")
    points(d, 0.4, 1.7)


@w("comet_sling", "sling", 4)
def _(d):  # the stone already alight in the pouch, its flame blowing back
    HI(d, 0.26, 0.085, pom=False)
    p = FL(d, "Cradle", (0, 0.24, 0), sway=(11, 0, 6), period=2.2, level=(0, 1, 0))
    L = 1.2
    for s in (1, -1):
        d.add("grip", tube([(0, 0.22, 0), (0.03 * s, L * 0.5, s * 0.16), (0, L, s * 0.24)], 0.026, 5), pivot=p)
        d.add("trim", lathe([(-0.06, 0.04), (0, 0.07), (0.06, 0.04)], 6).move(0, L - 0.04, 0.24 * s), pivot=p)
    d.add("blade", FP([(L - 0.04, -0.26), (L + 0.16, -0.24), (L + 0.24, 0.0), (L + 0.16, 0.24), (L - 0.04, 0.26), (L + 0.06, 0.0)], 0.12, 0.04, 0.07), pivot=p, wear=wearing(4))
    rng = random.Random(3)
    b = ico(0.17, 1)
    b.v = [[k * rng.uniform(0.85, 1.12) for k in q] for q in b.v]
    d.add("dark", b.move(y=L + 0.04), pivot=p)
    for x, z, h, w_ in ((0, 0.0, 0.62, 0.17), (0.06, 0.11, 0.44, 0.12), (-0.05, -0.12, 0.4, 0.12), (0.0, 0.2, 0.26, 0.08)):
        d.add("glow", horn([(x, L - 0.02, z), (x * 1.5, L - h * 0.5, z * 1.7), (x, L - h, z * 1.3)], [w_, w_ * 0.7, 0.004], [w_ * 0.8, w_ * 0.5, 0.004]), pivot=p)
    points(d, 0.4, L + 0.2)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("wyvern_longbow", "bow", 4)
def _(d):  # a wyvern's wing-bones, knuckled and clawed, the sinew still on them
    H, zs = 2.0, 0.62
    P = [(0.26, 0.0), (0.72, -0.22), (0.86, -0.2), (1.4, 0.16), (1.52, 0.18), (H, zs)]
    LIMB(d, P, [0.19, 0.13, 0.2, 0.11, 0.16, 0.05], 0.13)
    for y, z, L in ((0.8, -0.24, 0.42), (1.48, 0.1, 0.36)):
        BOTH(d, "trim", horn([(0, y, z), (0, y + 0.14, z - L * 0.6), (0, y - 0.04, z - L)], [0.14, 0.1, 0.004], [0.1, 0.07, 0.004]))
    web = [(0.8, -0.18), (1.42, 0.14), (1.94, 0.56), (1.5, 0.36), (1.2, 0.26), (0.9, 0.08)]
    BOTH(d, "dark", FP(web, 0.012, 0.01, 0.01), wear=False)
    BOTH(d, "glow", ribs([[(0.014, 0.82, -0.12), (0.014, 1.2, 0.2)], [(0.014, 1.42, 0.18), (0.014, 1.48, 0.34)]], 0.02, 0.008))
    BOTH(d, "grip", lathe([(0.34, 0.105), (0.5, 0.11)], 6).rot("x", -20, (0, 0.4, 0)))
    BOTH(d, "trim", horn([(0, H - 0.02, zs), (0, H + 0.14, zs - 0.06), (0, H + 0.2, zs - 0.28)], [0.1, 0.08, 0.004], [0.08, 0.06, 0.004]))
    BOW(d, H, zs)


@w("sunfire_longbow", "longbow", 4)
def _(d):  # limbs that burn: the wood black in the middle, tongues of flame off the outer half
    H, zs = 2.6, 0.6
    P = C((0.24, 0.0), (0.9, 0.02), (1.6, 0.16), (2.2, 0.4), (H, zs), n=2)
    LIMB(d, P, [0.17, 0.16, 0.13, 0.1, 0.05], 0.12, "wood", wear=False)
    for i, L in enumerate((0.3, 0.42, 0.5, 0.44, 0.34)):
        y = 0.8 + 0.36 * i
        z = float(np.interp(y, [a for a, b in P], [b for a, b in P]))
        BOTH(d, "blade" if i % 2 == 0 else "glow", FP(ST(C((y - 0.12, z), (y + 0.1, z - L * 0.42), (y + 0.42, z - L * 0.62), (y + 0.5, z - L)), [0.09, 0.1, 0.09, 0.07, 0.05, 0.03, 0.0]), 0.04, 0.03, 0.01))
    BOTH(d, "trim", FP([(0.2, -0.2), (0.24, 0.15), (0.66, 0.12), (0.92, 0.0), (0.64, -0.14), (0.5, -0.32), (0.38, -0.18)], 0.1, 0.03, 0.05))
    BOTH(d, "glow", stone(0.44, 0, 0.09, 0.06, 0.1, 0.035))
    BOTH(d, "glow", gem(0.12, 0.42, 0.14, 4, low=0.3).rot("x", -24).move(y=H + 0.1, z=zs - 0.06))
    BOW(d, H, zs)


@w("jr_glasswood_longbow", "longbow", 4)
def _(d):  # a living bough: twigs and glass leaves, clear where it bends
    H, zs = 2.6, 0.6
    P = C((0.24, 0.02), (0.7, -0.08), (1.2, 0.04), (1.8, 0.14), (2.2, 0.4), (H, zs), n=2)
    LIMB(d, P, [0.17, 0.14, 0.13, 0.11, 0.08, 0.04], 0.13)
    rng = random.Random(4)
    for i in range(7):
        y = 0.6 + 0.3 * i
        z = float(np.interp(y, [a for a, b in P], [b for a, b in P]))
        s = -1 if i % 3 != 1 else 1
        L = 0.2 + 0.05 * (i % 3)
        tw = [(0, y, z), (0.03, y + 0.12, z + s * L * 0.5), (0.0, y + 0.18, z + s * L)]
        BOTH(d, "wood", tube(tw, [0.03, 0.022, 0.012], 4))
        lf = FP(S((-0.02, 0.0), (0.07, 0.075), (0.16, 0.06), (0.28, 0.0)), 0.016, 0.03, 0.005)
        for k in (0, 1):
            BOTH(d, "trim" if k else "glow", lf.rot("x", s * (40 + 60 * k)).move(0.0, y + 0.16 - 0.08 * k, z + s * L * (1 - 0.4 * k)), wear=False)
    BOTH(d, "trim", tube([(0.09 * math.cos(u * 12), 0.3 + 0.7 * u, -0.02 + 0.1 * math.sin(u * 12)) for u in [i / 12 for i in range(13)]], 0.02, 4))
    BOW(d, H, zs)


@w("vipercam_compound", "compound", 4)
def _(d):  # two snakes biting their own coils: each cam a curled body with the head laid over
    H, zs = 1.65, 0.48
    o = [(0.0, 0.1), (0.3, 0.14), (0.6, 0.02), (0.9, -0.16), (0.98, -0.36), (0.7, -0.36), (0.5, -0.2), (0.3, -0.26), (0.0, -0.1)]
    full = o + [(-y, z) for y, z in reversed(o) if y > 0]
    BL(d, full, 0.09, 0.04, 0.05, holes=[[(0.4, 0.0), (0.62, -0.1), (0.74, -0.24), (0.5, -0.12)], [(-0.4, 0.0), (-0.62, -0.1), (-0.74, -0.24), (-0.5, -0.12)]])
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    LIMB(d, C((0.84, -0.26), (1.2, -0.16), (1.44, 0.02), (H - 0.02, 0.12)), [0.14, 0.13, 0.12, 0.1], 0.15, "blade")
    sp_ = [(0.0, H + (0.09 + 0.022 * i) * math.cos(i * 0.62), 0.3 + (0.09 + 0.022 * i) * math.sin(i * 0.62)) for i in range(11)]
    BOTH(d, "trim", tube(sp_, [0.03 + 0.003 * i for i in range(11)], 5))
    e = sp_[-1]
    BOTH(d, "trim", FP([(0.0, -0.06), (0.08, -0.1), (0.2, -0.05), (0.26, 0.0), (0.2, 0.05), (0.08, 0.1), (0.0, 0.06)], 0.07, 0.03, 0.03).rot("x", 60).move(*e))
    BOTH(d, "glow", ico(0.03, 0).move(0.06, e[1] + 0.02, e[2] + 0.1) + ico(0.03, 0).move(-0.06, e[1] + 0.02, e[2] + 0.1))
    BOTH(d, "glow", gem(0.09, 0.16, 0.09, 5).move(0, H, 0.3))
    for i in range(4):
        BOTH(d, "trim", FP(NG(4, 0.05, 1.0 + 0.14 * i, -0.2 + 0.07 * i), 0.09, 0.02, 0.06), wear=False)
    for x in (0.05, -0.05):
        d.add("dark", lathe([(-H, 0.01), (H, 0.01)], 4).move(x=x, z=0.14))
    F.bow_string(d, H - 0.04, zs)
    F.arrow(d, 4, zs, 1.7)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.4)).point("Core", (0, 0, 0))


@w("thunder_arbalest", "arbalest", 4)
def _(d):  # a cloud-splitter: the bow a double zigzag, two rods either side of the bolt humming
    y1 = XB(d, 1.45, prod=([(0.0, 1.62), (0.34, 1.78), (0.42, 1.56), (0.86, 1.66), (0.92, 1.4), (1.4, 1.12)], [0.24, 0.22, 0.2, 0.17, 0.15, 0.06], 0.16))
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    for s in (1, -1):
        d.add("trim", lathe([(0.9, 0.06), (1.9, 0.05), (1.94, 0.09), (2.02, 0.09), (2.06, 0.03)], 6).move(0.2 * s, 0, 0.1), wear=0.011)
        for y in (1.05, 1.3, 1.55):
            d.add("glow", hoop(0.085, 0.035, 0.03, 8).move(0.2 * s, y, 0.1))
        d.add("trim", box(0.1, 0.12, 0.12, 0.02).move(0.12 * s, 1.1, 0.06))
    d.add("glow", tube([(0.2, 2.06, 0.1), (0.08, 2.14, 0.12), (-0.02, 2.04, 0.1), (-0.2, 2.06, 0.1)], 0.018, 3))
    PL(d, "trim", [(-1.36, 0.17), (-1.6, 0.1), (-1.5, 0.0), (-1.76, -0.08), (-1.56, -0.18), (-1.7, -0.36), (-1.36, -0.3)], 0.025, 0.1, 0.05)
    d.point("OffGrip", (0, 1.0, 0))


# ── wands, pens, fans ─────────────────────────────────────────────────────────
@w("starlight_wand", "wand", 4)
def _(d):  # a silver twig with one star caught at its tip and small ones strung behind
    HI(d, 0.45, 0.068, pom="star")
    TB(d, "wood", [(0.44, 0), (0.7, 0.04), (1.0, -0.02), (1.3, 0.02)], [0.06, 0.05, 0.042, 0.034], 6)
    TB(d, "trim", [(0.075 * math.cos(u * 11), 0.5 + 0.75 * u, 0.075 * math.sin(u * 11)) for u in [i / 14 for i in range(15)]], 0.014, 4)
    s = FP(STAR(5, 0.12, 0.3), 0.07, 0.05, 0.015)
    d.add("blade", s.move(y=1.54, z=0.02), wear=wearing(4))
    d.add("glow", FP(STAR(5, 0.07, 0.17), 0.03, 0.02, 0.01, ()).move(x=0.05, y=1.54, z=0.02) + FP(STAR(5, 0.07, 0.17), 0.03, 0.02, 0.01).move(x=-0.05, y=1.54, z=0.02))
    p = FL(d, "Shards", (0, 1.3, 0), sway=(0, 0, 7), bob=0.04, period=2.8)
    for y, z, r in ((1.5, 0.46, 0.09), (1.3, 0.62, 0.07), (1.08, 0.72, 0.055), (0.88, 0.76, 0.04)):
        d.add("glow", FP(STAR(4, r * 0.35, r), 0.02, 0.015, 0.008).move(y=y, z=z), pivot=p)
    d.point("Star", (0, 1.54, 0)).point("Core", (0, 1.54, 0))
    points(d, 0.7, 1.84)


@w("stillwater_scepter", "scepter", 4)
def _(d):  # a pool held upright: rings going out from one drop, reeds bowed each side
    HA(d, 1.05, 0.08, pom="drop")
    y = 1.56
    LA(d, "trim", [(0.96, 0.09), (1.04, 0.17), (1.12, 0.09)], 8)
    PL(d, "trim", NG(20, 0.48, y, 0), 0.03, 0.08, 0.04, [NG(20, 0.4, y, 0)])
    d.add("blade", plate(NG(20, 0.41), 0.06, 0.035, 0.02).move(y=y), wear=None)
    for r in (0.12, 0.22, 0.32):
        d.add("glow", (hoop(r, 0.02, 0.022, 18, axis="x")).move(0.036, y, 0) + hoop(r, 0.02, 0.022, 18, axis="x").move(-0.036, y, 0))
    d.add("glow", ico(0.06, 0).move(0.05, y, 0) + ico(0.06, 0).move(-0.05, y, 0))
    for s in (1, -1):
        for k, (a, b) in enumerate(((0.62, 0.62), (0.76, 0.3))):
            stem = C((1.06, 0.06 * s), (1.3 + 0.1 * k, a * s), (1.86 + 0.16 * k, (a + 0.02) * s), (2.06 + 0.2 * k, b * s))
            TB(d, "trim", stem, [0.03, 0.028, 0.026, 0.022, 0.02, 0.016, 0.012], 4)
            e = stem[-1]
            d.add("blade", gem(0.08, 0.24, 0.08, 6).rot("x", 30 * s).move(0, e[0], e[1]), wear=wearing(4))
    d.point("Star", (0, y, 0)).point("Core", (0, y, 0))
    points(d, 1.0, y + 0.6)


@w("morning_dew_wand", "dewwand", 4)
def _(d):  # one blade of grass, bent over with a drop at its tip
    HI(d, 0.45, 0.064, pom="ball")
    d.col("leaf", (112, 182, 120))
    d.soft |= {"leaf", "blade"}
    G = C((0.4, 0.0), (0.9, 0.1), (1.4, 0.06), (1.74, -0.18), (1.72, -0.46), n=2)
    BL(d, ST(G, [0.06, 0.09, 0.11, 0.12, 0.11, 0.09, 0.06, 0.03, 0.0]), 0.03, 0.05, 0.006, g="leaf", wear=False)
    BL(d, ST(C((0.42, 0.03), (0.8, 0.3), (1.16, 0.4), (1.3, 0.56)), [0.05, 0.08, 0.08, 0.07, 0.05, 0.02, 0.0]), 0.025, 0.04, 0.006, g="leaf", wear=False)
    BL(d, ST(C((0.42, -0.03), (0.7, -0.24), (0.96, -0.28), (1.02, -0.4)), [0.05, 0.07, 0.07, 0.05, 0.04, 0.02, 0.0]), 0.022, 0.04, 0.006, g="leaf", wear=False)
    LA(d, "trim", [(0.4, 0.075), (0.46, 0.12), (0.54, 0.06)], 7)
    p = FL(d, "Core", (0, 1.5, -0.48), bob=0.04, sway=(0, 0, 6), period=2.2)
    d.add("glow", lathe([(-0.18, 0.04), (-0.12, 0.13), (0.0, 0.15), (0.12, 0.08), (0.28, 0.003)], 8).move(y=1.44, z=-0.48), pivot=p)
    d.add("blade", ico(0.05, 0).move(0.02, 0.9, 0.14) + ico(0.04, 0).move(0.02, 1.12, 0.42) + ico(0.035, 0).move(0.03, 1.34, 0.1))
    points(d, 0.6, 1.8)


@w("stormwriter_quill", "quill", 4)
def _(d):  # a feather whose barbs are forks of lightning
    HI(d, 0.45, 0.062, pom="wedge")
    LA(d, "trim", [(0.4, 0.07), (0.47, 0.11), (0.56, 0.05)], 6)
    ln = C((0.5, 0.0), (1.0, 0.08), (1.6, 0.04), (2.1, -0.2), n=2)
    TB(d, "trim", ln, [0.04 - 0.005 * i for i in range(len(ln))], 5)
    for i in range(7):
        y = 0.72 + 0.2 * i
        z = float(np.interp(y, [a for a, b in ln], [b for a, b in ln]))
        L = 0.42 * math.sin(math.pi * (i + 1.4) / 8.4)
        for s in (1, -1):
            o = [(y, z), (y + 0.12, z + s * L * 0.5), (y + 0.09, z + s * L * 0.55), (y + 0.34, z + s * L), (y + 0.16, z + s * L * 0.76), (y + 0.2, z + s * L * 0.66), (y - 0.1, z + s * 0.02)]
            PL(d, "blade", o[::s], 0.02, 0.022, 0.006, wear=i % 2 == 0)
    LN(d, ln[1:-1], x=0.04, w=0.02)
    BL(d, Q(S((0, 0.05), (0.1, 0.09), (0.42, 0.0)), ln[-1][0] - 0.04, ln[-1][1], turn=-26), 0.02, 0.03)
    LA(d, "glow", [(-1.0, 0.003), (-0.84, 0.045), (-0.72, 0.03)], 4)
    points(d, 0.6, 2.4)


@w("frost_lotus_fan", "warfan", 4)
def _(d):  # nine petals of ice spread flat; shut, the ridge of them is a mace
    HI(d, 0.46, 0.08, pom="block")
    d.add("trim", lathe([(-0.1, 0.13), (0.1, 0.13)], 6).rot("z", 90).move(y=0.52), wear=0.012)
    for i in range(9):
        a = -80 + 20 * i
        L = 1.36 - 0.12 * (i % 2)
        o = S((0.06, 0.04), (0.5, 0.12), (0.84, 0.26), (1.06, 0.2), (L, 0.0))
        q = RBG(o, [(0.1, 0, 0.03), (0.84, 0, 0.06), (1.1, 0, 0.03)]).rot("x", a).move(x=0.02 * (i % 2 - 0.5), y=0.52)
        d.add("blade", q, wear=wearing(4))
        d.add("glow" if i % 2 == 0 else "trim", ribs([[(0.045, 0.3, 0), (0.06, 0.84, 0)]], 0.026, 0.01).rot("x", a).move(x=0.02 * (i % 2 - 0.5), y=0.52))
    for i in range(8):
        a = -70 + 20 * i
        d.add("trim", FP(S((0.5, 0.03), (0.62, 0.07), (0.8, 0.0)), 0.045, 0.02, 0.01).rot("x", a).move(y=0.52))
    GM(d, 0.52, 0, 0.07, 0.1, 1.0)
    points(d, 0.9, 1.9, -0.9, 0)


def RBG(o, ridge, rim=0.006):
    return relief(o, ridge, [(i, i + 1) for i in range(len(ridge) - 1)], rim=rim)


@w("jr_vicemaster_warfan", "warfan", 4)
def _(d):  # formal: a half-round of lacquered slats, the guild's crest across the middle, steel at the rim
    HI(d, 0.46, 0.08, pom="ring")
    pts = A(0.52, 0, 1.36, -76, 76, 14)
    low = A(0.52, 0, 0.42, 76, -76, 8)
    PL(d, "blade", pts + low, 0.03, 0.03, 0.015)
    for i in range(11):
        a = -75 + 15 * i
        d.add("grip", FP([(0.0, -0.022), (1.42, -0.03), (1.42, 0.03), (0.0, 0.022)], 0.04, 0.01, 0.03).rot("x", a).move(y=0.52))
        d.add("trim", FP(S((1.36, 0.06), (1.44, 0.07), (1.58, 0.0)), 0.045, 0.02, 0.012).rot("x", a).move(y=0.52), wear=0.01)
    c = 0.52 + 0.88
    PL(d, "trim", [(c + 0.3, 0.0), (c + 0.18, 0.12), (c + 0.24, 0.42), (c + 0.02, 0.24), (c - 0.12, 0.36), (c - 0.28, 0.0), (c - 0.12, -0.36), (c + 0.02, -0.24), (c + 0.24, -0.42), (c + 0.18, -0.12)], 0.025, 0.07, 0.04)
    GM(d, c, 0, 0.1, 0.068, 1.2)
    LN(d, A(0.52, 0, 1.22, -70, 70, 12), x=0.045, w=0.026)
    d.add("trim", lathe([(-0.09, 0.12), (0.09, 0.12)], 8).rot("z", 90).move(y=0.52), wear=0.012)
    tassel(d, -0.7, -0.02, 0.44, 5)
    points(d, 0.9, 2.05, -1.0, 0)


@w("sunbird_feather_fan", "featherfan", 4)
def _(d):  # a firebird's tail: long eyed plumes between short flames
    HI(d, 0.46, 0.08, pom="crown")
    d.soft.add("blade")
    LA(d, "trim", [(0.46, 0.1), (0.56, 0.17), (0.7, 0.1)], 8)
    for i in range(9):
        a = -72 + 18 * i
        if i % 2 == 0:
            L = 1.5 + 0.2 * math.cos(math.radians(a))
            d.add("blade", FP([(0.1, -0.03), (0.8, -0.04), (1.0, -0.14), (L - 0.2, -0.2), (L, 0.0), (L - 0.2, 0.2), (1.0, 0.14), (0.8, 0.04), (0.1, 0.03)], 0.028, 0.03, 0.006).rot("x", a).move(y=0.56), wear=wearing(4))
            eye = FP(NG(8, 0.12, L - 0.28, 0), 0.04, 0.03, 0.012) + FP(S((L - 0.4, 0.0), (L - 0.3, 0.06), (L - 0.14, 0.0)), 0.055, 0.02, 0.01)
            d.add("trim", FP(NG(8, 0.13, L - 0.28, 0), 0.036, 0.02, 0.012).rot("x", a).move(y=0.56))
            d.add("glow", FP(S((L - 0.4, 0.0), (L - 0.3, 0.07), (L - 0.12, 0.0)), 0.05, 0.02, 0.01).rot("x", a).move(y=0.56))
        else:
            d.add("glow", FP(ST(C((0.1, 0), (0.5, 0.05), (0.8, -0.04), (1.15, 0.03)), [0.05, 0.1, 0.12, 0.1, 0.07, 0.04, 0.0]), 0.024, 0.03, 0.006).rot("x", a).move(y=0.56))
            d.add("blade", FP(S((0.1, 0.03), (0.5, 0.1), (0.72, 0.0)), 0.034, 0.03, 0.006).rot("x", a).move(y=0.56))
    GM(d, 0.58, 0, 0.09, 0.16, 1.1)
    points(d, 0.9, 2.2, -0.9, 0)


# ── what floats ───────────────────────────────────────────────────────────────
@w("aurora_lens", "orb", 4)
def _(d):  # a glass globe with the lights inside, folding like cloth
    p = FL(d, "Core", (0, 0, 0), spin=(0, 18, 0), bob=0.05, period=5)
    for k in range(3):
        V, n = [], 13
        for i in range(n):
            a = 2 * math.pi * i / (n - 1)
            r = 0.24 + 0.06 * math.sin(3 * a + 2 * k)
            V += [[r * math.cos(a), -0.14 + 0.14 * k - 0.1 + 0.04 * math.sin(2 * a), r * math.sin(a)], [r * math.cos(a) * 0.9, -0.14 + 0.14 * k + 0.12 + 0.04 * math.sin(2 * a), r * math.sin(a) * 0.9]]
        f = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(n - 1)]
        t = [((0.6, 1.0, 0.8), (0.8, 0.8, 1.0), (1.0, 0.7, 1.0))[k]] * (2 * len(f))
        d.add("glow", Geo(V, f + [q[::-1] for q in f], t), pivot=p)
    s = ico(0.44, 1)
    ed = set()
    for f in s.f:
        for i in range(3):
            ed.add(tuple(sorted((f[i], f[(i + 1) % 3]))))
    for a, b in sorted(ed):
        d.add("blade", tube([s.v[a], s.v[b]], 0.014, 3), pivot=p)
    LA(d, "trim", [(-0.84, 0.004), (-0.66, 0.07), (-0.56, 0.14), (-0.5, 0.26), (-0.44, 0.2)], 8)
    for a in (0, 120, 240):
        d.add("trim", HN([(0.22, -0.48), (0.46, -0.34), (0.54, -0.02), (0.46, 0.24)], 0.1, 0.07).rot("y", a), wear=0.011)
    d.point("Tip", (0, 0.46, 0)).point("RingPivot", (0, 0, 0))


@w("rimeheart", "crystal", 4, turn=True)
def _(d):  # a heart of ice, veined, with frost blooming off it on every beat
    p = FL(d, "Core", (0, 0, 0), sway=(0, 14, 0), bob=0.07, period=1.4)
    h = [(-0.62, 0.0), (-0.2, 0.42), (0.16, 0.54), (0.42, 0.42), (0.48, 0.2), (0.3, 0.0), (0.44, -0.16), (0.4, -0.36), (0.16, -0.48), (-0.2, -0.38)]
    RB(d, h, [(0.2, 0.24, 0.2), (0.06, 0.0, 0.24), (0.18, -0.22, 0.18), (-0.3, 0.0, 0.14)], edges=[(0, 1), (1, 2), (1, 3)], rim=0.05, g="blade", pivot=p)
    LN(d, [(0.215, 0.3, 0.3), (0.245, 0.06, 0.02), (0.22, -0.1, 0.03), (0.15, -0.34, 0.0)], [(0.245, 0.06, 0.02), (0.19, 0.2, -0.24), (0.13, 0.3, -0.32)], [(0.22, -0.1, 0.03), (0.16, -0.12, 0.2)], w=0.045, lift=0.02, pivot=p)
    for y, z in ((0.5, 0.24), (0.44, -0.12)):
        LA(d, "trim", [(-0.06, 0.1), (0.0, 0.12), (0.12, 0.08), (0.2, 0.1)], 7, at=(0, y, z), pivot=p)
    for a, L in ((50, 0.46), (85, 0.36), (-50, 0.42), (-88, 0.34), (150, 0.3), (-150, 0.34)):
        q = gem(0.09, L, 0.12, 4, low=0.3).move(y=0.4 + L * 0.3).rot("x", a)
        d.add("trim", q, pivot=p, wear=0.011)
    q = FL(d, "RingPivot", (0, 0, 0), spin=(0, 22, 0), bob=0.03, period=4)
    for i in range(4):
        s = Geo()
        for k in range(3):
            s += box(0.02, 0.2, 0.025).rot("x", 60 * k)
        d.add("glow", s.move(x=0.78, y=0.1 * (i % 2)).rot("y", 90 * i), pivot=q)
    d.point("Tip", (0, 0.6, 0))


@w("toxin_glass_prism", "prism", 4)
def _(d):  # a flask's worth of bad light: a leaning column of green glass, bubbling, in a wire cage
    p = FL(d, "Core", (0, 0, 0), spin=(0, 14, 0), bob=0.05, period=4)
    r = lambda y, q, tw: [[q * math.cos(math.radians(120 * k + tw)), y, q * math.sin(math.radians(120 * k + tw))] for k in range(3)]
    d.add("blade", loft([r(-0.5, 0.2, 0), r(-0.36, 0.34, 6), r(0.36, 0.3, 26), r(0.56, 0.12, 32)]), pivot=p, wear=wearing(4))
    d.add("glow", loft([r(-0.3, 0.26, 66), r(0.24, 0.22, 86)]), pivot=p)
    for a in (0, 120, 240):
        d.add("trim", tube([(0.22 * math.cos(math.radians(a)), -0.6, 0.22 * math.sin(math.radians(a))), (0.44 * math.cos(math.radians(a + 20)), -0.3, 0.44 * math.sin(math.radians(a + 20))), (0.42 * math.cos(math.radians(a + 60)), 0.36, 0.42 * math.sin(math.radians(a + 60))), (0.08 * math.cos(math.radians(a + 80)), 0.7, 0.08 * math.sin(math.radians(a + 80)))], 0.028, 4), pivot=p)
    LA(d, "trim", [(-0.86, 0.004), (-0.7, 0.1), (-0.62, 0.24), (-0.54, 0.24), (-0.5, 0.16)], 6, pivot=p)
    LA(d, "trim", [(0.62, 0.12), (0.7, 0.14), (0.76, 0.06), (0.92, 0.004)], 6, pivot=p)
    q = FL(d, "Shards", (0, 0.4, 0), bob=0.12, sway=(0, 8, 0), period=2.4)
    for x, y, z, s in ((0.3, 0.6, 0.2, 0.06), (-0.26, 0.78, -0.1, 0.045), (0.12, 0.98, -0.2, 0.04), (-0.34, 0.4, 0.26, 0.05)):
        d.add("glow", ico(s, 1).move(x, y, z), pivot=q)
    d.point("Tip", (0, 0.7, 0))


@w("gale_runestones", "runestones", 4)
def _(d):  # flat slate skimmers strung on a curl of wind
    p = FL(d, "RingPivot", (0, 0, 0), spin=(0, 60, 0), bob=0.05, period=3)
    for i in range(6):
        a = 60 * i
        o = [(0.0, -0.2), (0.12, -0.1), (0.14, 0.12), (0.02, 0.22), (-0.12, 0.12), (-0.13, -0.1)]
        q = FP(o, 0.05, 0.04, 0.015)
        m = ribs([[[(0.052, 0.06, -0.08), (0.052, -0.04, 0.0), (0.052, 0.06, 0.08)], [(0.052, 0.0, -0.1), (0.052, 0.0, 0.1)], [(0.052, -0.06, -0.06), (0.052, 0.07, 0.0), (0.052, -0.06, 0.06)]][i % 3]], 0.026, 0.01)
        put = lambda g: g.rot("z", 70).move(0.62, 0.34 - 0.13 * i, 0).rot("y", a)
        d.add("blade", put(q), pivot=p, wear=wearing(4))
        d.add("glow", put(m), pivot=p)
    P = [((0.62 + 0.02 * i) * math.cos(-i * 0.52), 0.42 - 0.064 * i, -(0.62 + 0.02 * i) * math.sin(-i * 0.52) * -1) for i in range(14)]
    d.add("trim", tube(P, [0.004, 0.012, 0.018, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.02, 0.018, 0.014, 0.01, 0.004], 4), pivot=p)
    q = FL(d, "Core", (0, 0, 0), spin=(0, -40, 0), bob=0.04, period=2.6)
    d.add("glow", lathe([(-0.24, 0.003), (-0.12, 0.06), (-0.1, 0.12), (0.0, 0.07), (0.03, 0.17), (0.12, 0.1), (0.15, 0.22), (0.2, 0.2)], 8), pivot=q)
    d.point("Tip", (0, 0.3, 0))


# ── books and holy things ─────────────────────────────────────────────────────
@w("void_codex", "tome", 4)
def _(d):  # a book chained shut round a hole: the cover opens on nothing, and it looks out
    W, H, D = 0.92, 1.2, 0.34
    x = BOOK(d, W, H, D)
    FX(d, "dark", NG(12, 0.3, 0.04, 0.02), x - 0.01, 0.02, 0.02, 0.012)
    FX(d, "trim", STAR(8, 0.34, 0.46, 0.04, 0.02), x - 0.01, 0.05, 0.02, 0.02, holes=[NG(12, 0.29, 0.04, 0.02)])
    FX(d, "glow", ST([(0.04 + 0.22 * math.cos(math.radians(a)), 0.02 + 0.22 * math.sin(math.radians(a))) for a in range(20, 300, 28)], [0, 0.03, 0.04, 0.05, 0.05, 0.04, 0.03, 0.02, 0.01, 0]), x + 0.005, 0.02, 0.01, 0.008)
    FX(d, "glow", NG(6, 0.06, 0.04, 0.02), x + 0.01, 0.03, 0.02, 0.01)
    for a, b in (((-0.62, -0.46), (0.62, 0.48)), ((0.62, -0.46), (-0.62, 0.48))):
        for s in (1, -1):
            c1 = [(s * (x + 0.02), a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for u in (0.0, 0.26)]
            c2 = [(s * (x + 0.02), a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u) for u in (0.74, 1.0)]
            d.add("trim", chain(c1, 0.15, 0.022, 3, 6) + chain(c2, 0.15, 0.022, 3, 6))
    BX(d, "trim", (D + 0.16, 0.26, 0.12), (0, 0.04, W / 2 + 0.02), 0.03)
    d.add("glow", box(D + 0.17, 0.1, 0.04).move(0, 0.04, W / 2 + 0.08))
    for y in (0.66, -0.66):
        for z in (-0.46, 0.46):
            BX(d, "trim", (D + 0.12, 0.14, 0.14), (0, y * 0.9, z * 0.94), 0.03)


def open_book(d, W, H, lift, gl=True, cover="blade", angle=24, leaves=3, ragged=0.0):
    d.col("paper", (240, 232, 210))
    d.soft.add("paper")
    for s in (1, -1):
        turn = lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -angle * s).move(x=0.04)
        d.add(cover, turn(FP([(-H / 2, 0.03), (H / 2, 0.03), (H / 2, W), (-H / 2, W)], 0.035, 0.018, 0.022)), wear=wearing(d.t))
        for i in range(leaves):
            R = [(-0.045 - (0.04 + lift * i) * math.sin(math.pi * min(1, k * 0.7 + 0.12)), 0.03 + W * (0.95 - 0.05 * i) * k) for k in (0, 0.3, 0.65, 1.0)]
            V = [[x, -H * 0.46, z] for x, z in R] + [[x, H * (0.46 + 0.02 * i), z] for x, z in R]
            f = [[j, j + 1, 5 + j, 4 + j] for j in range(3)]
            f += [q[::-1] for q in f]
            d.add("glow" if gl and i == leaves - 1 else "paper", turn(Geo(V, f, [0.95 - 0.08 * i] * len(f))))
    d.info["view"] = "face"
    d.point("Core", (-0.2, 0, 0)).point("Tip", (0, H / 2, 0)).point("Spine", (0, 0, 0))


@w("codex_of_thunders", "codex", 4)
def _(d):  # its cover is a drum, its page edges struck: bolts leap from the open leaves
    open_book(d, 0.84, 1.04, 0.09, gl=True)
    for s in (1, -1):
        turn = lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.04)
        d.add("trim", turn(FP(NG(12, 0.32, 0, 0.44), 0.05, 0.03, 0.03).move(x=0.03)), wear=0.011)
        d.add("glow", turn(FP(ST([(0.24, 0.52), (0.0, 0.38), (0.06, 0.5), (-0.24, 0.36)], [0.0, 0.05, 0.05, 0.0]), 0.03, 0.01, 0.015).move(x=0.075)))
        for y in (0.44, -0.44):
            d.add("trim", turn(FP([(y - 0.12, 0.72), (y + 0.12, 0.72), (y + 0.12, 0.9), (y - 0.12, 0.9)], 0.055, 0.02, 0.035)), wear=0.011)
    LA(d, "trim", [(-0.62, 0.03), (-0.54, 0.09), (-0.5, 0.06), (0.5, 0.06), (0.54, 0.09), (0.62, 0.03)], 8, at=(0.05, 0, 0))
    p = FL(d, "Halo", (-0.3, 0.6, 0), sway=(0, 0, 5), bob=0.04, period=1.4)
    for z, h in ((-0.46, 0.5), (-0.1, 0.72), (0.3, 0.56), (0.6, 0.4)):
        PL(d, "glow", ST([(0.5, z), (0.5 + h * 0.4, z + 0.1), (0.5 + h * 0.36, z - 0.04), (0.5 + h, z + 0.05)], [0.05, 0.045, 0.04, 0.0]), 0.01, 0.02, 0.01, wear=False, pivot=p)
    d.groups[("R", "glow", p)] = d.groups[("R", "glow", p)].move(x=-0.26)


@w("furnace_tablet", "tablet", 4)
def _(d):  # a stove door: hinges, a grate, the fire behind it
    d.info["view"] = "face"
    o = [(0.78, -0.5), (0.9, 0.0), (0.78, 0.5), (-0.74, 0.54), (-0.86, 0.3), (-0.86, -0.3), (-0.74, -0.54)]
    win = [(0.42, -0.3), (0.52, 0.0), (0.42, 0.3), (-0.2, 0.3), (-0.2, -0.3)]
    BL(d, o, 0.12, 0.05, 0.07, holes=[win])
    d.add("glow", FP([(y * 0.98, z * 0.98) for y, z in win], 0.03, 0.04, 0.02).paint(lambda c, n, t: (1, 0.8, 0.6) if c[1] < 0.1 else (0.9, 0.55, 0.4)))
    for z in (-0.18, 0.0, 0.18):
        BX(d, "trim", (0.2, 0.76, 0.06), (0, 0.12, z), 0.015)
    BX(d, "trim", (0.21, 0.06, 0.62), (0, 0.12, 0), 0.015)
    for y in (0.5, -0.5):
        BX(d, "trim", (0.3, 0.2, 0.18), (0, y, -0.56), 0.04)
        LA(d, "trim", [(-0.16, 0.06), (0.16, 0.06)], 6, at=(0, y, -0.68))
    d.add("cap", tube([(0.12, 0.0, 0.44), (0.26, 0.0, 0.5), (0.26, -0.2, 0.5), (0.12, -0.24, 0.44)], 0.03, 5) + tube([(-0.12, 0.0, 0.44), (-0.26, 0.0, 0.5), (-0.26, -0.2, 0.5), (-0.12, -0.24, 0.44)], 0.03, 5))
    for i, a in enumerate((-0.36, -0.18, 0.0, 0.18, 0.36)):
        sh = [[(-0.36, a), (-0.48, a + 0.04), (-0.6, a)], [(-0.38, a - 0.05), (-0.48, a + 0.05), (-0.6, a - 0.03)]][i % 2]
        LN(d, sh, x=0.12, w=0.03)
    p = FL(d, "Shards", (0, 0.9, 0), bob=0.1, sway=(0, 0, 4), period=2)
    for y, z, r in ((1.04, -0.2, 0.05), (1.2, 0.1, 0.06), (1.1, 0.32, 0.04)):
        GE(d, (r, r * 2), (0, y, z), 4, pivot=p)
    for z in (-0.3, 0.3):
        LA(d, "trim", [(0.8, 0.09), (1.0, 0.07), (1.04, 0.1), (1.08, 0.1)], 6, at=(0, 0, z))
    d.point("Core", (0.1, 0.1, 0)).point("Tip", (0, 0.9, 0))


@w("jr_lamplight_vessel", "vessel", 4)
def _(d):  # the siege's one lamp: a street-lamp's head on a flask, its flame never lowered
    LA(d, "trim", [(-0.7, 0.2), (-0.62, 0.32), (-0.54, 0.28), (-0.46, 0.14), (-0.4, 0.2)], 8)
    LA(d, "blade", [(-0.4, 0.2), (-0.26, 0.4), (-0.04, 0.42), (0.1, 0.26), (0.18, 0.18)], 8)
    for a in range(0, 360, 90):
        d.add("glow", FP(S((-0.3, 0.0), (-0.16, 0.08), (0.0, 0.0)), 0.02, 0.02, 0.01).move(x=0.4).rot("y", a + 22))
    for a in (45, 135, 225, 315):
        d.add("trim", tube([(0.2, 0.2, 0), (0.3, 0.4, 0), (0.36, 0.74, 0)], 0.028, 4).rot("y", a))
    LA(d, "trim", [(0.16, 0.16), (0.2, 0.26), (0.26, 0.22)], 4, turn=0.5)
    LA(d, "trim", [(0.72, 0.4), (0.78, 0.44), (0.96, 0.22), (1.0, 0.1), (1.06, 0.12), (1.2, 0.004)], 4, turn=0.5)
    p = FL(d, "Core", (0, 0.44, 0), bob=0.02, sway=(0, 0, 4), period=1.6)
    d.add("glow", lathe([(0.26, 0.04), (0.34, 0.13), (0.46, 0.12), (0.68, 0.003)], 6), pivot=p)
    for s in (1, -1):
        TB(d, "trim", [(-0.1, 0.4 * s), (0.16, 0.6 * s), (0.36, 0.5 * s), (0.3, 0.32 * s)], [0.05, 0.05, 0.04, 0.03], 5)
    d.point("Tip", (0, 1.1, 0))


@w("tide_pearl_beads", "beads", 4)
def _(d):  # one great pearl in an open oyster, the string of small ones running up to the hand
    d.add("grip", grip(0.42, 0.075, 3, 8))
    p = FL(d, "Loop", (0, 0.2, 0), sway=(10, 0, 8), period=2.8, level=(0, 1, 0))
    for i in range(14):
        a = 2 * math.pi * (i + 0.5) / 14
        y, z = 0.78 - 0.58 * math.cos(a), 0.34 * math.sin(a) * (1 + 0.3 * math.cos(a))
        d.add("blade" if i % 4 else "trim", ico(0.07 if i % 4 else 0.055, 1 if i % 4 else 0).move(0, y, z), pivot=p)
    y = 1.54
    for s in (1, -1):
        sh = FP([(-0.18, -0.12), (-0.18, 0.12), (0.0, 0.34), (0.14, 0.38), (0.22, 0.26), (0.32, 0.28), (0.34, 0.12), (0.42, 0.08), (0.4, -0.08), (0.34, -0.12), (0.32, -0.28), (0.22, -0.26), (0.14, -0.38), (0.0, -0.34)], 0.07, 0.1, 0.02).rot("z", -24 * s).move(0.17 * s, y, 0)
        d.add("trim", sh, pivot=p, wear=0.011)
    d.add("glow", ico(0.16, 1).move(y=y + 0.06), pivot=p)
    for z, L in ((-0.08, 0.3), (0.0, 0.42), (0.08, 0.28)):
        for k in range(3):
            d.add("blade", ico(0.035, 0).move(0, y + 0.36 + L * (k + 1) / 3, z * (1 + 0.4 * k)), pivot=p)
    d.point("Core", (0, y, 0))
    points(d, 0.4, y + 0.6)


def bell_shape(d, p, y, prof, n=12, g="blade"):
    LA(d, g, [(y + a, r) for a, r in prof], n, pivot=p)


@w("clear_morning_bell", "bell", 4)
def _(d):  # a tall tower-bell with a dove for its crown
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(12, 0, 8), period=2.6, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.14), (0.44, 0.06)], 8)
    y = 0.72
    for s in (1, -1):
        for i in range(3):
            o = ST(C((0.6, 0.04), (0.52 - 0.04 * i, 0.3 + 0.04 * i), (0.56 + 0.1 * i, 0.62 - 0.08 * i)), [0.06, 0.08, 0.05, 0.0])
            PL(d, "trim", [(a, b * s) for a, b in o][::s], 0.02, 0.05 - 0.01 * i, 0.012)
    PL(d, "trim", [(0.44, 0.0), (0.52, 0.09), (0.74, 0.08), (0.84, 0.0), (0.74, -0.08), (0.52, -0.09)], 0.03, 0.1, 0.04)
    bell_shape(d, p, y, [(0.0, 0.14), (0.08, 0.24), (0.5, 0.27), (0.74, 0.33), (0.96, 0.5), (1.02, 0.5)])
    d.add("trim", hoop(0.265, 0.06, 0.03, 14).move(y=y + 0.26) + hoop(0.36, 0.07, 0.04, 14).move(y=y + 0.8), pivot=p)
    for a in range(0, 360, 72):
        d.add("glow", FP(S((0.0, 0.0), (0.1, 0.05), (0.24, 0.0)), 0.02, 0.02, 0.01).move(x=0.29, y=y + 0.42).rot("y", a), pivot=p)
    d.add("glow", lathe([(0, 0.025), (0.24, 0.025), (0.28, 0.1), (0.38, 0.1), (0.42, 0.003)], 6).move(y=y + 0.72), pivot=p)
    d.point("Core", (0, y + 0.6, 0))
    points(d, 0.7, y + 1.1)


@w("morning_bell", "bell", 4)
def _(d):  # a shelter-door bell: round, plain, a bracket and a pull-rope with a knot
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(14, 0, 8), period=2.2, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.13), (0.42, 0.06)], 8)
    PL(d, "trim", [(0.38, -0.5), (0.48, -0.56), (0.56, -0.44), (0.52, 0.0), (0.56, 0.44), (0.48, 0.56), (0.38, 0.5), (0.42, 0.0)], 0.02, 0.07, 0.04)
    for s in (1, -1):
        d.add("trim", tube([(0, 0.5, 0.48 * s), (0, 0.66, 0.5 * s), (0, 0.72, 0.4 * s)], [0.04, 0.035, 0.015], 5))
    y = 0.6
    bell_shape(d, p, y, [(0.0, 0.1), (0.05, 0.3), (0.2, 0.42), (0.46, 0.48), (0.62, 0.62), (0.68, 0.6)], 14)
    d.add("trim", hoop(0.47, 0.09, 0.04, 16).move(y=y + 0.42), pivot=p)
    for a in range(0, 360, 60):
        d.add("trim", FP(NG(4, 0.07), 0.03, 0.02, 0.01).move(x=0.4, y=y + 0.24).rot("y", a), pivot=p)
    d.add("glow", ico(0.13, 1).move(y=y + 0.74), pivot=p)
    d.add("cloth", tube([(0, y + 0.8, 0), (0.02, y + 1.1, 0.03), (0, y + 1.36, 0)], 0.028, 5) + ico(0.08, 0).move(y=y + 1.4) + tube([(0, y + 1.44, 0), (0, y + 1.62, 0.02)], [0.03, 0.05], 5), pivot=p)
    d.point("Core", (0, y + 0.6, 0))
    points(d, 0.7, y + 0.9)

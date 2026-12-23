"""WEAPON KIT, THE C WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403
from wk_each_a import open_book, pk, feather
from wk_each_b import flake
from weapons_kit import petal


# ── blades ────────────────────────────────────────────────────────────────────
@w("crystal_longsword", "sword", 3)
def _(d):  # plain steel to the shoulder, clear crystal from there to the point
    HI(d, pom="ball")
    GD(d, [(0.5, 0), (0.5, 0.36), (0.42, 0.42), (0.62, 0.46), (0.66, 0.36), (0.62, 0)])
    BL(d, S((0.62, 0.16), (1.3, 0.17), (1.5, 0.24), (1.66, 0.14)), 0.055, 0.05, g="trim")
    RB(d, S((1.5, 0.15), (2.2, 0.19), (2.9, 0.14), (3.4, 0.0)), [(1.55, 0, 0.08), (2.3, 0.03, 0.085), (2.9, -0.01, 0.055)])
    LN(d, [(0.75, 0), (1.4, 0)], w=0.026, g="dark", x=0.055)
    points(d, 0.9, 3.4)


@w("warlord_blade", "sword", 3)
def _(d):  # an orc's idea of a sword: a chopper with a spike left on the back
    HI(d, 0.52, 0.095, pom="claw")
    BX(d, "trim", (0.24, 0.16, 0.7), (0, 0.6, -0.02), 0.04)
    BL(d, [(0.68, 0.16), (0.68, -0.22), (1.3, -0.24), (1.4, -0.38), (1.52, -0.26), (2.0, -0.32), (2.1, -0.46), (2.22, -0.36), (2.9, -0.46), (3.2, -0.2), (2.9, 0.12), (2.5, 0.1), (2.62, 0.48), (2.2, 0.2), (1.5, 0.2)], 0.08, 0.08, 0.01)
    LN(d, [(1.0, 0.02), (1.8, -0.04), (2.4, -0.1)], x=0.08, w=0.05, g="trim")
    BX(d, "grip", (0.22, 0.12, 0.46), (0, 1.1, -0.03), 0.03)
    points(d, 0.9, 3.2, -0.25, -0.2)


@w("gale_sabers", "twinswords", 3)
def _(d):  # one thin leaf of steel bent like a reed in wind
    HI(d, r=0.074, pom="ring")
    PL(d, "trim", ST(C((0.56, 0.18), (0.6, -0.2), (0.3, -0.42), (-0.2, -0.36), (-0.5, -0.1)), [0.05, 0.07, 0.06, 0.05, 0.03]), 0.02, 0.05, 0.02)
    BL(d, ST(C((0.58, 0.0), (1.2, -0.12), (1.9, -0.06), (2.6, 0.2), (3.0, 0.52)), [0.09, 0.12, 0.13, 0.12, 0.1, 0.09, 0.07, 0.04, 0.0]), 0.04, 0.05)
    LN(d, C((0.8, -0.03), (1.6, -0.08), (2.4, 0.1)), x=0.04, w=0.022)
    d.info["oneEdge"] = True
    points(d, 0.9, 3.0, -0.1, 0.5)


@w("executioner_slab", "greatsword", 3)
def _(d):  # a door: square end, hinge plates, a ring to hang it by
    G = 0.8
    HI(d, G, 0.105, pom="block")
    BX(d, "trim", (0.26, 0.16, 0.9), (0, 0.9, 0), 0.03)
    BL(d, [(0.98, 0.42), (0.98, -0.42), (4.1, -0.46), (4.2, 0.46)], 0.09, 0.1, 0.012, holes=[NG(8, 0.13, 3.86, 0.18)])
    for y in (1.3, 2.9):
        PL(d, "trim", [(y - 0.12, 0.44), (y + 0.12, 0.44), (y + 0.1, -0.1), (y, -0.26), (y - 0.1, -0.1)], 0.02, 0.12, 0.09)
        for z in (0.3, 0.05):
            d.add("cap", ico(0.045, 0).move(0.12, y, z) + ico(0.045, 0).move(-0.12, y, z))
    points(d, 1.5, 4.15, -0.4, -0.4)
    d.point("OffGrip", (0, -0.55, 0))


@w("riverstone_odachi", "odachi", 3)
def _(d):  # long and pale, its bevel ground in ripples; a hole near the guard makes the whistle
    G = 0.95
    HI(d, G, 0.098, pom="drop")
    d.add("trim", FP(NG(10, 0.32, 0, 0, 0, 0.42), 0.045, 0.03, 0.03).rot("z", 90).move(y=1.0), wear={"w": 0.011})
    n = 9
    B = [(1.06 + 3.9 * i / n, 0.02 + 0.5 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.13) for y, z in B[:-1]] + [(5.1, 0.6)] + [(y, z + 0.11) for y, z in B[:-1]][::-1], 0.052, 0.05, holes=[NG(6, 0.05, 1.3, 0.04)], hb=0.015)
    for i in range(6):
        y, z = B[2 + i]
        LN(d, [(y - 0.1, z - 0.09), (y + 0.02, z - 0.01), (y + 0.16, z - 0.05)], x=0.05, w=0.02, g="trim")
    d.info["hand"] = 0.4
    points(d, 1.5, 5.1, -0.1, 0.6)


@w("galley_cleaver", "cleaver", 3)
def _(d):  # a kitchen cleaver, big: belly, heel, hang-hole, wooden scales with rivets
    HI(d, 0.52, 0.09, pom=False)
    BX(d, "wood", (0.2, 1.2, 0.26), (0, -0.06, 0), 0.06)
    for y in (-0.5, -0.1, 0.3):
        d.add("cap", ico(0.05, 0).move(0.1, y, 0) + ico(0.05, 0).move(-0.1, y, 0))
    BL(d, [(0.54, 0.1), (0.56, -0.12), (0.7, -0.2), (0.76, -0.86), (1.5, -0.96), (2.3, -0.9), (2.56, -0.6), (2.5, 0.02), (2.3, 0.14)], 0.055, 0.16, holes=[NG(8, 0.08, 2.3, -0.1)], hb=0.02)
    LN(d, [(0.9, -0.62), (2.3, -0.66)], x=0.05, w=0.018, g="dark")
    d.info["oneEdge"] = True
    points(d, 0.9, 2.4, -0.85, -0.8)


@w("saltmarsh_falchion", "falchion", 3)
def _(d):  # a marsh reed's curve, a heron's beak at the tip, the back nicked like a tideline
    HI(d, pom="moon")
    GD(d, [(0.5, 0), (0.42, 0.34), (0.54, 0.4), (0.64, 0.12), (0.64, 0)])
    BL(d, [(0.62, 0.12), (0.62, -0.12), (1.4, -0.1), (2.2, -0.26), (2.7, -0.34), (3.05, -0.1), (3.4, 0.26), (2.9, 0.2), (2.6, 0.26), (2.5, 0.16), (2.1, 0.22), (2.0, 0.13), (1.5, 0.18), (1.4, 0.12)], 0.055, 0.08)
    LN(d, C((0.8, 0.0), (1.6, 0.03), (2.5, -0.05)), x=0.055, w=0.03, g="trim")
    d.info["oneEdge"] = True
    points(d, 0.9, 3.4, -0.1, 0.25)


@w("glyphsteel_spellblade", "spellblade", 3)
def _(d):  # a ladder of glyphs in square windows, straight as a ruler
    HI(d, pom="block")
    BX(d, "trim", (0.2, 0.14, 0.66), (0, 0.58, 0), 0.03)
    wn = [[(y, -0.06), (y + 0.16, -0.06), (y + 0.16, 0.06), (y, 0.06)] for y in (0.9, 1.25, 1.6, 1.95, 2.3)]
    BL(d, [(0.64, -0.17), (2.8, -0.17), (3.2, 0.17), (0.64, 0.17)], 0.055, 0.06, holes=wn, hb=0.02)
    for i, q in enumerate(wn):
        d.add("glow", gem(0.05, 0.13, 0.08, 4).move(0, q[0][0] + 0.08, 0))
    LN(d, [(1.13, -0.07), (1.13, 0.07)], [(1.48, -0.07), (1.48, 0.07)], [(1.83, -0.07), (1.83, 0.07)], x=0.055, w=0.02, g="trim")
    points(d, 0.9, 3.2, -0.1, 0.1)


@w("duelist_rapier", "rapier", 3)
def _(d):  # textbook: a cup, a knuckle bow, long quillons curled opposite ways
    HI(d, r=0.072, pom="ball")
    LA(d, "trim", [(0.42, 0.3), (0.46, 0.31), (0.56, 0.24), (0.64, 0.08)], 12)
    TB(d, "trim", C((0.5, 0.28), (0.2, 0.42), (-0.2, 0.36), (-0.5, 0.1)), 0.026, 5)
    for s, e in ((1, 0.2), (-1, -0.2)):
        TB(d, "trim", [(0.6, 0.04 * s), (0.6, 0.44 * s), (0.6 + e, 0.58 * s), (0.6 + e * 1.4, 0.46 * s)], [0.034, 0.03, 0.028, 0.03], 5)
    RB(d, S((0.6, 0.07), (0.9, 0.06), (3.3, 0.03), (3.6, 0.0)), [(0.66, 0, 0.05), (3.2, 0, 0.02)])
    points(d, 1.0, 3.6)


@w("spider_kris", "dagger", 3)
def _(d):  # a wave-bladed kris in the grip of a spider
    HI(d, r=0.078, pom="disc")
    d.add("dark", ico(0.15, 1).scale(0.8, 1, 1.2).move(y=0.58), wear={"to": "trim", "w": 0.011})
    for s in (1, -1):
        for i in range(4):
            TB(d, "dark", [(0.6, 0.1 * s), (0.72 - 0.14 * i, 0.34 * s), (0.62 - 0.22 * i + (0.3 if i == 0 else 0), (0.5 - 0.03 * i) * s)], [0.034, 0.03, 0.008], 4)
    BL(d, ST(C((0.64, 0.0), (0.9, 0.1), (1.15, -0.08), (1.4, 0.08), (1.65, -0.05), (2.05, 0.0)), [0.12, 0.12, 0.11, 0.1, 0.1, 0.09, 0.08, 0.07, 0.05, 0.03, 0.0]), 0.05, 0.06)
    for z in (-0.05, 0.05):
        d.add("glow", ico(0.03, 0).move(0.11, 0.62, z) + ico(0.03, 0).move(-0.11, 0.62, z))
    points(d, 0.9, 2.05)


@w("inkblade_tanto", "tanto", 3)
def _(d):  # a brush-stroke: thick start, dry split at the end
    HI(d, 0.46, 0.075, pom="block")
    d.add("trim", box(0.16, 0.07, 0.34, 0.03).move(y=0.52), wear=0.011)
    BL(d, [(0.56, -0.16), (0.9, -0.17), (1.4, -0.1), (1.96, 0.1), (1.5, 0.04), (1.8, 0.2), (1.3, 0.1), (1.42, 0.2), (0.56, 0.12)], 0.045, 0.05)
    LN(d, [(0.7, -0.03), (1.3, -0.02)], x=0.046, w=0.02)
    points(d, 0.7, 1.96, -0.12, 0.1)


@w("jr_quietstep_tanto", "tanto", 3)
def _(d):  # bound in cord to the very shoulder; a plain chisel point
    HI(d, 0.46, 0.082, pom="ring")
    for i in range(4):
        LA(d, "grip", [(0.52 + 0.1 * i, 0.1), (0.57 + 0.1 * i, 0.115), (0.62 + 0.1 * i, 0.1)], 8, wear=False)
    BL(d, [(0.86, -0.13), (1.62, -0.13), (1.98, 0.1), (0.86, 0.1)], 0.05, 0.07)
    p = FL(d, "Tassel", (0, 0.9, 0.1), sway=(12, 0, 8), period=2)
    PL(d, "cloth", ST([(0.9, 0.12), (0.7, 0.26), (0.5, 0.2), (0.24, 0.3)], [0.02, 0.025, 0.025, 0.01]), 0.008, 0.01, 0.008, wear=False, pivot=p)
    LN(d, [(1.0, 0.03), (1.7, 0.03)], x=0.05, w=0.02, g="trim")
    points(d, 1.0, 1.98, -0.1, 0.1)


@w("talon_karambits", "karambit", 3)
def _(d):  # a talon with the bird's scaled toe still round the grip
    HI(d, 0.5, 0.078, pom=False)
    RG(d, 0.15, 0.07, 0.06, y=-0.66, axis="x", n=8)
    for i in range(4):
        y = 0.4 + 0.12 * i
        SP(d, "trim", [(y, 0.06), (y + 0.02, 0.17), (y - 0.1, 0.24)], 0.13, 0.12, wear=False)
        LA(d, "trim", [(y - 0.06, 0.09), (y, 0.13), (y + 0.05, 0.1)], 6, wear=False)
    BL(d, ST(C((0.76, 0.02), (1.1, 0.14), (1.4, 0.02), (1.5, -0.32), (1.34, -0.68)), [0.13, 0.15, 0.15, 0.14, 0.12, 0.1, 0.07, 0.03, 0.0]), 0.07, 0.07)
    LN(d, C((0.86, 0.06), (1.14, 0.15), (1.36, 0.04)), x=0.068, w=0.02, g="dark")
    d.info["oneEdge"] = True
    points(d, 0.9, 1.34, -0.1, -0.68)


@w("viper_sai", "sai", 3)
def _(d):  # the side prongs are two snakes striking up
    HI(d, r=0.075, pom="drop")
    RB(d, S((0.52, 0.09), (1.7, 0.05), (2.2, 0)), [(0.6, 0, 0.065), (2.0, 0, 0.03)])
    for s in (1, -1):
        P = C((0.6, 0.06 * s), (0.5, 0.36 * s), (0.86, 0.52 * s), (1.12, 0.36 * s), n=2)
        TB(d, "trim", P, [0.055, 0.055, 0.055, 0.05, 0.05, 0.05, 0.055], 5)
        PL(d, "trim", [(a, b * s) for a, b in [(1.04, 0.44), (1.08, 0.28), (1.3, 0.26), (1.46, 0.36), (1.28, 0.38), (1.44, 0.46), (1.26, 0.5)]][::s], 0.02, 0.07, 0.025)
    LN(d, [(0.8, 0.0), (1.7, 0.0)], x=0.05, w=0.02)
    points(d, 0.9, 2.2)


@w("ember_kunai", "kunai", 3)
def _(d):  # a coal-tongs leaf: two halves with a red line between
    HI(d, r=0.068, pom=False)
    RG(d, 0.14, 0.05, 0.05, y=-0.66, axis="x", n=8)
    for s in (1, -1):
        BL(d, [(a, b * s) for a, b in [(0.52, 0.03), (0.52, 0.1), (0.86, 0.3), (1.2, 0.2), (1.8, 0.02), (1.2, 0.04)]][::s], 0.055, 0.06)
    PL(d, "glow", S((0.6, 0.025), (1.1, 0.05), (1.7, 0.0)), 0.01, 0.03, 0.015, wear=False)
    p = FL(d, "Tassel", (0, -0.8, 0), sway=(12, 0, 8), period=1.8)
    PL(d, "cloth", ST(C((-0.8, 0.0), (-1.0, 0.08), (-1.24, -0.04), (-1.5, 0.05)), [0.04, 0.06, 0.06, 0.05, 0.04, 0.02, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, 0.7, 1.8)


@w("crane_hooks", "hookswords", 3)
def _(d):  # a crane: long neck, small head, the bill hooked over; wings for the guard
    HI(d, r=0.074, pom="drop")
    N_ = C((0.5, 0.0), (1.3, 0.06), (2.1, -0.02), (2.7, 0.12), (3.0, -0.08), n=2)
    BL(d, ST(N_, [0.09, 0.08, 0.075, 0.07, 0.065, 0.06, 0.06, 0.065, 0.08]), 0.05, 0.04)
    BL(d, [(2.94, 0.06), (3.12, 0.04), (3.16, -0.14), (3.0, -0.36), (2.62, -0.62), (2.84, -0.3), (2.88, -0.1)], 0.05, 0.05)
    d.add("glow", ico(0.03, 0).move(0.05, 3.05, -0.1) + ico(0.03, 0).move(-0.05, 3.05, -0.1))
    for i in range(3):
        PL(d, "trim", ST(C((0.54 - 0.06 * i, -0.08), (0.34 - 0.1 * i, -0.42 + 0.06 * i), (-0.1 - 0.14 * i, -0.56 + 0.1 * i)), [0.05, 0.07, 0.06, 0.03, 0.0]), 0.015, 0.05 - 0.01 * i, 0.012)
    d.info["oneEdge"] = True
    points(d, 1.0, 2.62, -0.1, -0.6)


@w("reedcutter_sickles", "sickles", 3)
def _(d):  # a thin wide sweep, nearly a full circle, light as wire
    HI(d, r=0.072, pom="ball")
    LA(d, "trim", [(0.48, 0.09), (0.54, 0.13), (0.62, 0.08)], 8)
    c = (1.2, -0.52)
    BL(d, ST([(c[0] + 0.62 * math.cos(math.radians(a)), c[1] + 0.62 * math.sin(math.radians(a))) for a in range(150, -121, -18)], [0.06, 0.07, 0.08, 0.09, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.09, 0.08, 0.07, 0.05, 0.03, 0.0]), 0.035, 0.05)
    LN(d, [(c[0] + 0.64 * math.cos(math.radians(a)), c[1] + 0.64 * math.sin(math.radians(a))) for a in range(110, -70, -18)], x=0.035, w=0.02, g="trim")
    d.info["oneEdge"] = True
    points(d, 0.9, 0.9, -0.1, -1.05)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("ashen_bardiche", "bardiche", 3)
def _(d):  # a burnt plank of a blade, flame-shaped at the top, clean along the cut
    top = PO(d, 1.75, 2.3)
    for y in (1.4, 2.2):
        BX(d, "trim", (0.2, 0.16, 0.28), (0, y, 0), 0.03)
    o = [(1.2, -0.12), (1.1, -0.36), (1.7, -0.6), (2.5, -0.64), (3.0, -0.5), (3.3, -0.62), (3.36, -0.3), (3.8, -0.2), (3.3, 0.02), (3.1, -0.04), (2.9, 0.1), (2.6, -0.12)]
    BL(d, o, 0.055, 0.09, g="blade")
    PL(d, "trim", [(1.12, -0.37), (1.7, -0.61), (2.5, -0.65), (3.0, -0.51), (2.5, -0.55), (1.7, -0.51)], 0.01, 0.03, 0.012, wear=False)
    LN(d, [(1.6, -0.3), (2.0, -0.38), (2.1, -0.28), (2.6, -0.34)], x=0.055, w=0.03)
    points(d, 1.5, 3.8, -0.6, -0.2)


@w("galeblade_glaive", "glaive", 3)
def _(d):  # a sheet of steel so thin it curls: a long feathered S
    top = PO(d, 1.75, 2.7)
    collar(d, 3, top, 0.1)
    BL(d, ST(C((top + 0.08, 0.0), (top + 0.6, -0.2), (top + 1.2, -0.12), (top + 1.7, 0.14), (top + 2.1, 0.06)), [0.12, 0.2, 0.25, 0.26, 0.22, 0.17, 0.12, 0.06, 0.0]), 0.035, 0.09)
    for y in (0.5, 0.85, 1.2):
        SP(d, "blade", [(top + y, 0.06), (top + y - 0.06, 0.26), (top + y - 0.3, 0.38)], 0.16, 0.05, wear=False)
    LN(d, C((top + 0.2, -0.04), (top + 0.8, -0.18), (top + 1.5, 0.02)), x=0.035, w=0.022)
    points(d, top + 0.3, top + 2.1, -0.3, 0)


@w("guard_halberd", "halberd", 3)
def _(d):  # the officer's: a neat square axe, a leaf spike, a hook; a pennon
    top = PO(d, 1.75, 2.7)
    y = top - 0.1
    BL(d, Q([(0.2, -0.1), (0.32, -0.3), (0.42, -0.72), (-0.42, -0.72), (-0.32, -0.3), (-0.2, -0.1)], y), 0.06, 0.09)
    BL(d, S((y + 0.2, 0.07), (y + 0.46, 0.05), (y + 0.8, 0.15), (y + 1.4, 0.0)), 0.055, 0.07)
    SP(d, "blade", [(y + 0.02, 0.08), (y + 0.08, 0.36), (y - 0.16, 0.6)], 0.24, 0.1)
    BX(d, "trim", (0.2, 0.42, 0.22), (0, y, 0), 0.04)
    p = FL(d, "Tassel", (0, y - 0.5, 0.1), sway=(10, 0, 6), period=2.6)
    PL(d, "cloth", [(y - 0.34, 0.08), (y - 0.4, 0.7), (y - 0.54, 0.46), (y - 0.7, 0.7), (y - 0.74, 0.08)], 0.01, 0.012, 0.01, wear=False, pivot=p)
    points(d, y, y + 1.4, -0.6, 0)


@w("jr_tollgate_halberd", "halberd", 3)
def _(d):  # a gate's bar with a blade on it: striped arm, a counterweight, a dent in the haft
    top = PO(d, 1.75, 2.8)
    y = top - 0.3
    BL(d, Q([(0.5, -0.1), (0.52, -0.66), (0.1, -0.78), (-0.44, -0.66), (-0.6, -0.4), (-0.4, -0.1)], y), 0.085, 0.09, 0.02)
    BX(d, "trim", (0.26, 0.26, 1.1), (0, y + 0.06, 0.34), 0.04)
    for z in (0.2, 0.5, 0.8):
        BX(d, "grip", (0.28, 0.28, 0.12), (0, y + 0.06, z), 0.03)
    LA(d, "blade", [(-0.14, 0.22), (0.14, 0.22)], 8, at=(0, y + 0.06, 0.98), rot=(("x", 90),))
    BX(d, "trim", (0.24, 0.9, 0.22), (0, y + 0.04, 0), 0.04)
    BL(d, S((y + 0.5, 0.09), (y + 0.7, 0.14), (y + 1.1, 0.0)), 0.07, 0.07)
    points(d, y, y + 1.1, -0.7, 0)


@w("tidecaller", "trident", 3)
def _(d):  # coral prongs, forked and knobbed, the middle one straight steel
    top = PO(d, 1.75, 2.7)
    collar(d, 3, top, 0.1)
    BL(d, S((top + 0.04, 0.07), (top + 0.9, 0.06), (top + 1.0, 0.14), (top + 1.4, 0.0)), 0.055, 0.05)
    for s in (1, -1):
        TB(d, "trim", C((top + 0.06, 0.04 * s), (top + 0.16, 0.4 * s), (top + 0.6, 0.46 * s), (top + 1.12, 0.6 * s)), [0.085, 0.085, 0.08, 0.075, 0.065, 0.05, 0.02], 5)
        TB(d, "trim", [(top + 0.5, 0.45 * s), (top + 0.76, 0.28 * s), (top + 0.94, 0.3 * s)], [0.06, 0.05, 0.02], 5)
        TB(d, "trim", [(top + 0.3, 0.44 * s), (top + 0.42, 0.68 * s), (top + 0.66, 0.76 * s)], [0.06, 0.045, 0.02], 5)
        for y, z in ((0.2, 0.4), (0.7, 0.48)):
            d.add("trim", ico(0.09, 0).move(0, top + y, z * s))
    d.add("glow", ico(0.07, 0).move(0.07, top + 0.1, 0) + ico(0.07, 0).move(-0.07, top + 0.1, 0))
    points(d, top + 0.3, top + 1.4)


@w("ironhorn_lance", "lance", 3)
def _(d):  # a rhinoceros beetle's horn, forked at the end, on a plain iron bell
    G = 0.52
    put_grip(d, 3, -G, G, 0.1)
    LA(d, "wood", [(-1.3, 0.09), (-1.15, 0.15), (-0.6, 0.13), (-0.52, 0.09)], 8)
    LA(d, "trim", [(0.32, 0.44), (0.38, 0.46), (0.56, 0.3), (0.72, 0.22)], 8)
    H_ = [(0, 0.66, 0.0), (0, 1.6, -0.05), (0, 2.6, 0.06), (0, 3.5, 0.0)]
    d.add("blade", horn(smooth(H_, 2), [0.44, 0.42, 0.38, 0.34, 0.3, 0.26, 0.22], [0.4, 0.38, 0.34, 0.3, 0.26, 0.22, 0.18]), wear=wearing(3))
    for s in (1, -1):
        SP(d, "blade", [(3.36, 0.03 * s), (3.8, 0.2 * s), (4.3, 0.12 * s)], 0.22, 0.17)
    for y, r in ((1.2, 0.24), (2.1, 0.21)):
        LA(d, "trim", [(y - 0.06, r * 0.9), (y, r * 1.12), (y + 0.06, r * 0.9)], 6)
    SP(d, "blade", [(1.5, 0.14), (1.8, 0.36), (2.2, 0.4)], 0.2, 0.14)
    points(d, 1.0, 4.3)


@w("hornet_javelins", "javelin", 3)
def _(d):  # striped shaft, a sting, four small wings
    d.add("wood", lathe([(-1.4, 0.03), (-1.0, 0.055), (2.0, 0.055)], 6))
    d.add("grip", grip(1.0, 0.075, 5, 8, y0=-0.5))
    for i in range(5):
        LA(d, "blade" if i % 2 == 0 else "dark", [(1.2 + 0.2 * i, 0.09 + 0.02 * i), (1.3 + 0.2 * i, 0.12 + 0.02 * i), (1.4 + 0.2 * i, 0.09 + 0.02 * i)], 7, wear=False)
    LA(d, "trim", [(2.18, 0.14), (2.4, 0.09), (3.1, 0.004)], 5)
    for s in (1, -1):
        for y, L in ((1.0, 0.5), (0.86, 0.34)):
            PL(d, "trim", [(a, b * s) for a, b in ST(C((y, 0.04), (y - 0.06, L * 0.5), (y - 0.3, L)), [0.03, 0.08, 0.09, 0.05, 0.0])][::s], 0.01, 0.02, 0.008, wear=False)
    points(d, 1.6, 3.1)


# ── staffs ────────────────────────────────────────────────────────────────────
@w("mana_staff", "staff", 3)
def _(d):  # carved wood split in three round a crystal, bound with bands
    top = PO(d, 1.85, 2.1, off=0.85)
    for a in (0, 120, 240):
        d.add("wood", tube([(0.03, 2.0, 0), (0.24, 2.3, 0), (0.28, 2.7, 0), (0.12, 3.06, 0), (0.18, 3.2, 0)], [0.075, 0.07, 0.06, 0.05, 0.03], 5).rot("y", a), tone=1.3)
    for y, r in ((2.06, 0.13), (2.98, 0.19)):
        LA(d, "trim", [(y - 0.06, r), (y, r * 1.15), (y + 0.06, r)], 9)
    p = FL(d, "Star", (0, 2.54, 0), spin=(0, 24, 0), bob=0.02, period=3)
    GE(d, (0.26, 0.6), (0, 2.54, 0), 6, pivot=p)
    d.point("Core", (0, 2.54, 0)).point("Tip", (0, 3.2, 0))


@w("moonwell_staff", "crescent", 3)
def _(d):  # the moon lying down: a crescent bowl with water in it
    top = PO(d, 1.85, 2.3, off=0.85)
    collar(d, 3, top, 0.1)
    c = top + 0.5
    BL(d, ST([(c + 0.42 - 0.62 * math.cos(math.radians(a)), 0.7 * math.sin(math.radians(a))) for a in range(-96, 97, 16)], [0.0, 0.06, 0.1, 0.14, 0.17, 0.19, 0.2, 0.19, 0.17, 0.14, 0.1, 0.06, 0.0]), 0.09, 0.07, 0.02)
    p = FL(d, "Star", (0, c + 0.1, 0), bob=0.03, sway=(0, 0, 4), period=2.8)
    d.add("glow", FP(A(c + 0.2, 0, 0.42, 90, 270, 8), 0.1, 0.06, 0.03), pivot=p)
    d.add("glow", ico(0.07, 0).move(0, c + 0.42, 0.06) + ico(0.05, 0).move(0, c + 0.6, -0.06), pivot=p)
    for s in (1, -1):
        d.add("trim", ico(0.08, 0).move(0, c + 0.5, 0.7 * s), wear=0.01)
    d.point("Core", (0, c + 0.1, 0)).point("Tip", (0, c + 0.6, 0))


@w("jade_lotus_staff", "lotus", 3)
def _(d):  # carved, not grown: a tight stone bud with four blunt petals peeled back
    top = PO(d, 1.85, 2.35, 0.08, off=0.85)
    LA(d, "trim", [(top - 0.14, 0.09), (top - 0.04, 0.17), (top + 0.06, 0.15)], 8)
    LA(d, "blade", [(top + 0.04, 0.14), (top + 0.26, 0.28), (top + 0.5, 0.24), (top + 0.86, 0.02)], 8)
    P, _ = petal([(0.12, top + 0.04), (0.34, top + 0.2), (0.46, top + 0.46), (0.6, top + 0.56)], [0.14, 0.32, 0.3, 0.04], cup=0.35, thick=0.035)
    d.add("blade", round__(P, 4), wear=wearing(3))
    P, _ = petal([(0.1, top + 0.02), (0.32, top + 0.04), (0.54, top + 0.14), (0.68, top + 0.1)], [0.12, 0.26, 0.24, 0.03], cup=0.25, thick=0.03)
    d.add("trim", round__(P, 4, 45), wear=0.011)
    d.add("glow", tube([(0.2 * math.cos(a), top + 0.62, 0.2 * math.sin(a)) for a in [math.pi * k / 4 for k in range(8)]], 0.02, 3, closed=True))
    d.point("Star", (0, top + 0.5, 0)).point("Core", (0, top + 0.5, 0)).point("Tip", (0, top + 0.86, 0))


@w("steel_rib_parasol", "parasol", 3)
def _(d):  # ribs outside the cloth, sprung steel, their ends sharpened
    d.soft |= {"cloth2"}
    d.col("cloth2", "blade")
    HI(d, r=0.075, pom="block")
    d.add("wood", lathe([(0.48, 0.045), (2.8, 0.035)], 6))
    n = 6
    rings = [[[r * (1 if k % 2 == 0 else 0.6) * math.cos(math.pi * k / n), y, r * (1 if k % 2 == 0 else 0.6) * math.sin(math.pi * k / n)] for k in range(2 * n)] for y, r in ((0.9, 0.2), (1.3, 0.2), (2.0, 0.13), (2.6, 0.04))]
    d.add("cloth2", loft(rings))
    for k in range(6):
        d.add("trim", horn([(0.06, 2.64, 0), (0.17, 2.0, 0.001), (0.25, 1.2, 0), (0.34, 0.6, 0)], [0.04, 0.05, 0.05, 0.004], [0.05, 0.06, 0.06, 0.004]).rot("y", 60 * k), wear=0.01)
    LA(d, "trim", [(1.56, 0.19), (1.62, 0.23), (1.68, 0.19)], 6)
    LA(d, "trim", [(2.58, 0.06), (2.66, 0.1), (2.74, 0.05), (3.2, 0.004)], 6)
    points(d, 0.9, 3.2)


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("wolfbit_axes", "throwingaxes", 3)
def _(d):  # a wolf's head, jaw open: the cut is the teeth
    HA(d, 1.3, 0.072)
    y = 1.1
    BL(d, Q([(0.2, 0.1), (0.46, 0.06), (0.3, -0.1), (0.34, -0.26), (0.16, -0.62), (0.06, -0.58), (0.06, -0.3), (-0.02, -0.34), (-0.04, -0.24), (-0.1, -0.5), (-0.24, -0.42), (-0.24, -0.12), (-0.36, 0.0), (-0.2, 0.12)], y), 0.06, 0.05)
    d.add("glow", ico(0.035, 0).move(0.06, y + 0.2, -0.2) + ico(0.035, 0).move(-0.06, y + 0.2, -0.2))
    BX(d, "trim", (0.17, 0.12, 0.2), (0, y - 0.28, 0), 0.03)
    BX(d, "grip", (0.16, 0.2, 0.18), (0, y + 0.02, 0.02), 0.03)
    points(d, y - 0.2, y + 0.2, -0.5, -0.6)


@w("beetle_breaker_pick", "warpick", 3)
def _(d):  # a jeweller's hammer grown up: narrow four-sided point, small square face
    HA(d, 1.75, 0.078)
    y = 1.56
    d.add("blade", horn([(0, y, 0.0), (0, y + 0.04, -0.4), (0, y - 0.04, -1.1)], [0.24, 0.18, 0.004], [0.2, 0.15, 0.004]), wear=wearing(3))
    d.add("blade", loft([[[-0.08, -0.08, 0], [-0.08, 0.08, 0], [0.08, 0.08, 0], [0.08, -0.08, 0]], [[-0.08, -0.08, 0.28], [-0.08, 0.08, 0.28], [0.08, 0.08, 0.28], [0.08, -0.08, 0.28]], [[-0.14, -0.14, 0.34], [-0.14, 0.14, 0.34], [0.14, 0.14, 0.34], [0.14, -0.14, 0.34]], [[-0.14, -0.14, 0.48], [-0.14, 0.14, 0.48], [0.14, 0.14, 0.48], [0.14, -0.14, 0.48]]]).move(y=y), wear=wearing(3))
    BX(d, "trim", (0.24, 0.32, 0.26), (0, y, 0), 0.05)
    PL(d, "trim", [(y - 0.16, 0.1), (y - 0.5, 0.08), (y - 0.5, -0.08), (y - 0.16, -0.1)], 0.02, 0.1, 0.06)
    LA(d, "trim", [(y + 0.12, 0.1), (y + 0.22, 0.1), (y + 0.42, 0.004)], 4)
    points(d, y, y - 0.04, -0.4, -1.08)


@w("stonebreaker", "hammer", 3)
def _(d):  # a square block, corners knocked off, wedge driven in the top
    shaft(d, 3, -1.1, 1.75, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.68
    BX(d, "blade", (0.62, 0.66, 1.24), (0, y, 0), 0.14)
    for z in (-0.36, 0.36):
        BX(d, "trim", (0.66, 0.7, 0.12), (0, y, z), 0.13)
    BX(d, "wood", (0.14, 0.16, 0.18), (0, y + 0.38, 0), 0.02)
    LN(d, [(y + 0.2, -0.1), (y + 0.02, 0.06), (y - 0.14, -0.04)], x=0.31, w=0.04)
    d.point("StrikeFace", (0, y, -0.64)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.5, -0.64)


@w("forge_warhammer", "warhammer", 3)
def _(d):  # a trip-hammer's head: a long drum one side, a cross-peen the other, still red at the face
    y1 = 2.25
    shaft(d, 3, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.12
    LA(d, "blade", [(0.0, 0.22), (0.5, 0.22), (0.56, 0.28), (0.72, 0.28)], 10, at=(0, y, 0), rot=(("x", -90),))
    d.add("glow", lathe([(0.72, 0.24), (0.76, 0.22)], 10).rot("x", -90).move(y=y))
    BL(d, [(y - 0.22, 0.0), (y + 0.22, 0.0), (y + 0.24, 0.3), (y + 0.06, 0.72), (y - 0.06, 0.72), (y - 0.24, 0.3)], 0.2, 0.1, 0.12)
    BX(d, "trim", (0.52, 0.52, 0.2), (0, y, 0.02), 0.06)
    for x in (0.14, -0.14):
        BX(d, "trim", (0.04, 0.8, 0.12), (x, y - 0.5, 0), 0.01)
    d.point("StrikeFace", (0, y, -0.76)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.6, -0.76)


@w("spiked_morningstar", "mace", 3)
def _(d):  # exactly that
    HA(d, 1.4, 0.08)
    y = 1.76
    d.add("blade", ico(0.3, 1).move(y=y), wear=wearing(3))
    s = ico(1.0, 0)
    dirs = [np.array(v) / np.linalg.norm(v) for v in s.v] + [np.mean([s.v[i] for i in f], 0) for f in s.f]
    for i, v in enumerate(dirs):
        v = v / np.linalg.norm(v)
        L = 0.3 if i < 12 else 0.18
        a = v * 0.27
        d.add("trim" if i < 12 else "blade", horn([tuple(a), tuple(a + v * 0.05 + np.array([1e-3, 0, 1e-3])), tuple(a + v * L)], [0.15, 0.12, 0.003], [0.13, 0.1, 0.003]).move(y=y))
    LA(d, "trim", [(1.3, 0.09), (1.38, 0.15), (1.48, 0.13)], 8)
    points(d, y - 0.4, y + 0.55, -0.3, 0)
    d.point("StrikeFace", (0, y, -0.5))


@w("studded_war_club", "warclub", 3)
def _(d):  # eight sides, forty studs
    HI(d, 0.52, 0.1, pom="ball")
    LA(d, "blade", [(0.5, 0.12), (0.9, 0.2), (2.3, 0.33), (2.42, 0.28)], 8)
    for y in (0.95, 2.34):
        r = float(np.interp(y, [0.5, 0.9, 2.3], [0.12, 0.2, 0.33]))
        LA(d, "trim", [(y - 0.06, r), (y, r * 1.12), (y + 0.06, r)], 8)
    for k in range(8):
        for i in range(5):
            y = 1.16 + 0.24 * i
            r = float(np.interp(y, [0.9, 2.3], [0.2, 0.33])) * 0.93
            d.add("trim", lathe([(0, 0.055), (0.03, 0.05), (0.09, 0.003)], 4).rot("z", -90).move(r, y, 0).rot("y", 45 * k))
    points(d, 1.2, 2.45)


@w("cinder_flail", "flail", 3)
def _(d):  # a brazier on a chain: ribs of iron round live coals
    put_grip(d, 3, -0.52, 0.52, 0.085)
    PM(d, "ball", -0.52)
    LA(d, "wood", [(0.49, 0.08), (0.92, 0.075)], 8)
    LA(d, "trim", [(0.84, 0.09), (0.92, 0.12), (1.04, 0.05)], 8)
    p = FL(d, "Ball", (0, 1.0, 0), sway=(9, 0, 7), period=2.3, level=(0, 0.3, -0.95))
    d.add("trim", chain([(0, 1.0, 0), (0, 1.03, -0.26), (0, 0.96, -0.52)], 0.16, 0.024, 3, 6), pivot=p)
    c = (0, 0.92, -0.82)
    d.add("glow", ico(0.23, 1).move(*c), pivot=p)
    for a in range(0, 180, 36):
        d.add("blade", hoop(0.27, 0.07, 0.035, 12, axis="x").rot("y", 0).rot("z", a).move(*c), pivot=p)
    d.add("trim", lathe([(-0.06, 0.14), (0.04, 0.1)], 7).rot("x", 100).move(0, 0.96, -0.56) + lathe([(-0.02, 0.14), (0.05, 0.1), (0.2, 0.003)], 7).rot("x", -100).move(0, 0.88, -1.08), pivot=p)
    points(d, 0.8, 0.9, 0, -1.2)


# ── lashes, fists, shields ────────────────────────────────────────────────────
@w("linked_chain_whip", "whip", 3)
def _(d):  # nine steel rods, ring to ring, folded; a dart on the end
    HI(d, r=0.085, pom="disc")
    LA(d, "trim", [(0.48, 0.09), (0.56, 0.13), (0.66, 0.06)], 8)
    p = FL(d, "Coil", (0, 0.7, 0), sway=(8, 0, 6), period=2.4, level=(0, 0, -1))
    pts = [(0.7, 0.0), (0.86, -0.3), (0.52, -0.66), (0.98, -0.84), (0.6, -1.14), (1.06, -1.34), (0.74, -1.66)]
    for i in range(6):
        a, b = np.array(pts[i]), np.array(pts[i + 1])
        t = (b - a) / np.linalg.norm(b - a)
        x = 0.05 * (1 if i % 2 else -1)
        d.add("blade", tube([(x, *(a + t * 0.05)), (x, *((a + b) / 2)), (x, *(b - t * 0.05))], [0.035, 0.05, 0.035], 5), pivot=p, wear=None)
        d.add("trim", hoop(0.05, 0.025, 0.022, 7, axis="x").move(0, *b), pivot=p)
    d.add("blade", FP(S((0.0, 0.03), (0.06, 0.11), (0.42, 0.0)), 0.05, 0.03, 0.01).rot("x", -110).move(0, *pts[-1]), pivot=p, wear=wearing(3))
    points(d, 0.6, 0.9, 0, -2.0)


@w("jr_redline_gauntlets", "gauntlets", 3)
def _(d):  # one red line round the wrist, and past it nothing gets by: blunt blocks and a hazard chevron
    q = KN(d)
    d.add("glow", shell(0.24, 0.32, q + 0.035, q + 0.035))
    for a in (0, 90, 180, 270):
        for y in (0.46, 0.62):
            d.add("trim", FP([(0.0, -0.3), (0.12, 0.0), (0.0, 0.3), (-0.1, 0.3), (0.02, 0.0), (-0.1, -0.3)], 0.03, 0.015, 0.02).move(x=q + 0.03, y=y - 0.04).rot("y", a))
    for i in range(4):
        d.add("trim", box(0.16, 0.18, 0.21, 0.04).move(q + 0.08, -0.08, (i - 1.5) * 0.26), wear=0.011)


@w("frosttooth_katars", "katar", 3)
def _(d):  # a jaw: one long tooth, two short, all icicles
    q = 0.56
    for z in (-1, 1):
        d.add("trim", FP([(0.62, -0.08), (0.62, 0.08), (-0.1, 0.12), (-0.1, -0.12)], 0.045, 0.02, 0.03).rot("y", 90).move(z=z * (q + 0.04)), wear=0.011)
    d.add("grip", shell(0.3, 0.46, q, q) + shell(0.0, 0.12, q, q))
    BX(d, "trim", (0.22, 0.14, q * 2 + 0.2), (0, -0.12, 0), 0.04)
    for z, L, r in ((0.0, 1.6, 0.22), (0.38, 0.8, 0.15), (-0.38, 0.8, 0.15), (0.2, 0.5, 0.1), (-0.2, 0.5, 0.1)):
        d.add("blade", lathe([(-L, 0.004), (-L * 0.5, r * 0.55), (0.0, r)], 6).move(0, -0.14, z), wear=wearing(3) if abs(z) != 0.2 else None)
    d.info["mirror"] = True
    d.point("KnuckleR", (0, -0.5, 0)).point("Tip", (0, -1.74, 0)).point("EdgeTip", (0, -1.7, 0)).point("EdgeBase", (0, -0.4, 0))


@w("sparkfist_gauntlet", "runegauntlet", 3)
def _(d):  # copper coils on a leather glove, a spark-plug on each knuckle
    q = KN(d)
    for i in range(5):
        y = 0.3 + 0.1 * i
        d.add("trim", tube([(x, y, z) for x, z in ((q + 0.05, -q), (q + 0.05, q), (q - 0.1, q + 0.05), (-q, q + 0.05), (-q - 0.05, q - 0.1), (-q - 0.05, -q), (-q, -q - 0.05), (q - 0.1, -q - 0.05))], 0.03, 4, closed=True))
    for i in range(4):
        z = (i - 1.5) * 0.26
        d.add("trim", lathe([(0, 0.07), (0.08, 0.07), (0.1, 0.045)], 6).rot("z", -100).move(q, -0.06, z))
        d.add("glow", ico(0.05, 0).move(q + 0.14, -0.08, z))
    BX(d, "trim", (0.14, 0.4, 0.34), (q + 0.06, 0.48, 0), 0.04)
    d.add("glow", box(0.03, 0.24, 0.06).move(q + 0.14, 0.48, -0.07) + box(0.03, 0.24, 0.06).move(q + 0.14, 0.48, 0.07))


@w("ironwood_tonfas", "tonfa", 3)
def _(d):  # square baulks of dark wood, iron-shod
    y1 = 1.9
    BX(d, "blade", (0.2, 2.8, 0.24), (0, 0.5, 0), 0.05)
    for y in (-0.8, 0.0, 1.0, 1.8):
        BX(d, "trim", (0.24, 0.2, 0.28), (0, y, 0), 0.05)
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", lathe([(0.93, 0.08), (0.97, 0.13), (1.08, 0.13), (1.12, 0.08)], 8).rot("z", 90))
    LA(d, "trim", [(y1 - 0.02, 0.13), (y1 + 0.12, 0.08), (y1 + 0.26, 0.004)], 4)
    LN(d, [(0.2, -0.06), (0.86, -0.04)], [(0.3, 0.06), (0.8, 0.07)], [(1.16, 0.0), (1.6, 0.03)], x=0.1, w=0.02, g="dark")
    d.info["mirror"], d.info["carry"], d.info["flat"] = True, "hips", "z"
    points(d, -0.4, y1 + 0.2, -0.12, 0)
    d.point("KnuckleR", (0, y1, 0))


@w("tower_shield", "shield", 3)
def _(d):  # a plain tall wall with a boss, a spine and a studded hem
    F.arming(d, 3, "sword")
    o = [(1.5, -0.8), (1.62, 0.0), (1.5, 0.8), (-1.3, 0.8), (-1.5, 0.0), (-1.3, -0.8)]
    SH(d, o, 0.09, 0.06, 0.05, curve=0.2)
    RIM(d, o, 0.13, 0.06, 0.08)
    SF(d, "trim", [(1.4, -0.1), (1.4, 0.1), (-1.3, 0.1), (-1.3, -0.1)], 0.09, 0.05, 0.03, 0.03)
    SF(d, "trim", NG(8, 0.32, 0.1, 0), 0.1, 0.14, 0.1, 0.05)
    for z in (-0.4, 0.4):
        for y in (1.1, -0.9):
            d.add("cap", ico(0.06, 0).move(0.1, y, z), "L")
    BEND(d)


@w("ember_buckler", "buckler", 3)
def _(d):  # a brazier's lid: slots, coals behind them
    F.arming(d, 3, "sword")
    o = NG(12, 0.86)
    sl = []
    for i in range(6):
        a = 60 * i
        sl.append([(r * math.cos(math.radians(a + t)), r * math.sin(math.radians(a + t))) for r, t in ((0.4, -13), (0.66, -14), (0.7, 0), (0.66, 14), (0.4, 13))])
    d.add("glow", plate(NG(10, 0.74), 0.1, 0.03, 0.02, two=False), "L")
    q = relief(o, [(p[0], p[1], 0.12) for p in inset(o, 0.06)], [(k, (k + 1) % 12) for k in range(12)], sl, rim=0.05, two=False)
    d.add("blade", q.move(x=0.03), "L", wear=wearing(3))
    d.add("trim", lathe([(0, 0.24), (0.1, 0.22), (0.2, 0.1)], 8).rot("z", -90).move(x=0.12), "L", wear=0.012)
    d.add("trim", hoop(0.84, 0.1, 0.06, 18, axis="x").move(x=0.07), "L", wear=0.011)
    shield_back(d, 3, 1)
    d.point("ShieldFace", (0.3, 0, 0), "L")


@w("striped_round", "roundshield", 3)
def _(d):  # painted boards: stripes, a dished boss, one bite out of the rim
    F.arming(d, 3, "axe")
    o = [(1.08 * math.cos(math.radians(a)), 1.08 * math.sin(math.radians(a))) for a in range(0, 360, 20)]
    o[2] = (o[2][0] * 0.82, o[2][1] * 0.82)
    SH(d, o, 0.08, 0.05, 0.05)
    for i, z in enumerate((-0.66, -0.22, 0.22, 0.66)):
        h = math.sqrt(0.98 - (abs(z) + 0.1) ** 2)
        SF(d, "trim" if i % 2 else "grip", [(-h, z - 0.11), (h, z - 0.11), (h, z + 0.11), (-h, z + 0.11)], 0.075, 0.02, 0.01, 0.012, wear=False)
    d.add("trim", lathe([(0, 0.3), (0.06, 0.28), (0.18, 0.12)], 10).rot("z", -90).move(x=0.09), "L", wear=0.012)
    for a in (0, 90, 180, 270):
        d.add("trim", box(0.06, 0.22, 0.14, 0.02).move(0.09, 0.98, 0).rot("x", a + 45), "L", wear=0.01)
    BEND(d)


@w("hoplite_set", "shieldspear", 3)
def _(d):  # a deep bronze bowl with the old key pattern and an owl's eyes
    F.arming(d, 3, "spear")
    n = 18
    rings = [[[x, r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n)] for k in range(n)] for x, r in ((0.0, 1.14), (0.06, 1.12), (0.09, 0.98), (0.22, 0.7), (0.28, 0.3))]
    d.add("blade", outward(loft(rings)), "L", wear=wearing(3))
    d.add("trim", hoop(1.06, 0.08, 0.05, 24, axis="x").move(x=0.08), "L", wear=0.012)
    for i in range(12):
        d.add("trim", box(0.04, 0.12, 0.2, 0.01).move(0.15, 0.86, 0).rot("x", 30 * i), "L")
    for s in (1, -1):
        d.add("trim", hoop(0.19, 0.06, 0.05, 12, axis="x").move(0.28, 0.12, 0.24 * s), "L")
        d.add("glow", ico(0.08, 0).move(0.29, 0.12, 0.24 * s), "L")
        SF(d, "trim", [(0.3, 0.04 * s), (0.42, 0.44 * s), (0.54, 0.5 * s), (0.44, 0.04 * s)][::s], 0.22, 0.06, 0.02, 0.03)
    SF(d, "trim", [(0.1, 0.0), (0.02, 0.07), (-0.2, 0.0), (0.02, -0.07)], 0.28, 0.08, 0.02, 0.02)
    shield_back(d, 3, 1)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("porcupine_armshield", "spikeshield", 3)
def _(d):  # rows of quills, all leaning one way
    o = [(0.96, 0.0), (0.8, 0.42), (0.2, 0.58), (-0.6, 0.5), (-1.0, 0.0), (-0.6, -0.5), (0.2, -0.58), (0.8, -0.42)]
    SH(d, o, 0.12, 0.1, 0.04, curve=0.1)
    k = 0
    for i in range(5):
        for j in range(4 if i % 2 else 3):
            y = 0.7 - 0.34 * i
            z = (j - (1.5 if i % 2 else 1)) * 0.27
            L = 0.44 + 0.06 * ((k * 7) % 3)
            k += 1
            d.add("trim" if k % 3 == 0 else "blade", horn([(0.1, y, z), (0.24, y - 0.16, z * 1.08), (0.3, y - L, z * 1.2)], [0.09, 0.07, 0.003], [0.08, 0.06, 0.003]), "L")
    fist_shell(d, 3, "R", 0.0)
    for z in (-0.3, -0.1, 0.1, 0.3):
        for y in (0.44, 0.12):
            d.add("trim", horn([(0.58, y, z), (0.72, y - 0.1, z), (0.74, y - 0.36, z)], [0.08, 0.06, 0.003], [0.07, 0.05, 0.003]), "R")
    BEND(d)
    d.point("KnuckleR", (0.4, -0.4, 0), "R")
    points(d, -0.25, -0.25, -0.45, 0.45)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("windmill_shuriken", "shuriken", 3)
def _(d):  # four folding sails on a hub, each a half-leaf
    y = 1.06
    for i in range(4):
        q = FP([(0.06, -0.04), (0.2, -0.2), (0.74, -0.1), (0.86, 0.03), (0.3, 0.05), (0.06, 0.06)], 0.035, 0.05, 0.006)
        d.add("blade", q.rot("x", 90 * i + 20).move(x=0.012 * (1 if i % 2 else -1), y=y), wear=wearing(3))
        d.add("cap", ico(0.045, 0).move(0.04, 0.2, 0).rot("x", 90 * i + 20).move(y=y) + ico(0.045, 0).move(-0.04, 0.2, 0).rot("x", 90 * i + 20).move(y=y))
    d.add("trim", hoop(0.15, 0.1, 0.07, 10, axis="x").move(y=y), wear=0.011)
    d.add("grip", box(0.12, 0.7, 0.26, 0.05).move(y=0.46), tone=0.8)
    points(d, y - 0.5, y + 0.8)


@w("chakrams", "chakram", 3)
def _(d):  # plain rings, thick at one side like a waxing moon
    y, r = 1.02, 0.56
    BL(d, NG(22, r, y, 0), 0.045, 0.04, holes=[NG(18, r * 0.72, y + 0.05, -0.05)], hb=0.03)
    LN(d, [(y + r * 0.86 * math.cos(math.radians(a)), r * 0.86 * math.sin(math.radians(a))) for a in range(130, 300, 17)], x=0.045, w=0.026)
    d.add("grip", box(0.14, 0.16, 0.5, 0.05).move(y=y - r * 0.86) + box(0.1, 0.44, 0.16, 0.04).move(y=0.24))
    points(d, 0.6, y + r)


@w("steelwing_boomerang", "boomerang", 3)
def _(d):  # an aeroplane's wing in small: ribbed steel, a sharp elbow
    HI(d, 0.42, 0.076, pom="wedge")
    BL(d, [(0.36, 0.1), (0.36, -0.1), (1.0, -0.12), (1.3, -0.3), (1.12, -0.9), (0.9, -1.4), (1.16, -1.46), (1.5, -1.0), (1.74, -0.34), (1.66, -0.04), (1.3, 0.12)], 0.05, 0.08)
    for a, b in (((0.6, -0.08), (0.6, 0.08)), ((0.86, -0.09), (0.86, 0.09)), ((1.28, -0.5), (1.56, -0.62)), ((1.2, -0.8), (1.48, -0.86)), ((1.1, -1.06), (1.36, -1.14))):
        LN(d, [a, b], x=0.05, w=0.024, g="trim")
    PL(d, "trim", [(1.7, -0.36), (1.94, -0.12), (1.76, 0.12), (1.6, -0.02)], 0.02, 0.05, 0.015)
    points(d, 0.7, 1.1, 0, -1.44)


@w("iron_bolas", "bolas", 3)
def _(d):  # three iron cubes on braided wire
    HI(d, 0.3, 0.088, pom=False)
    for i, (a, L) in enumerate(((20, 1.0), (140, 1.3), (260, 1.55))):
        p = FL(d, "Ball%d" % i if i else "Ball", (0, 0.28, 0), sway=(7 + 2 * i, 0, 9 - 2 * i), period=2.2 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a))
        d.add("trim", tube([(0, 0.26, 0), (x * 0.5, L * 0.6, z * 0.5), (x, L, z)], 0.026, 4), pivot=p)
        d.add("blade", box(0.26, 0.26, 0.26, 0.06).rot("y", 30 * i).move(x, L + 0.12, z), pivot=p, wear=wearing(3))
        d.add("trim", hoop(0.06, 0.03, 0.025, 7, axis="x").move(x, L - 0.04, z), pivot=p)
    points(d, 0.4, 1.7)


@w("slatestone_sling", "sling", 3)
def _(d):  # a leather cradle and a split flat stone, sharp all round
    HI(d, 0.26, 0.085, pom=False)
    p = FL(d, "Cradle", (0, 0.24, 0), sway=(11, 0, 6), period=2.4, level=(0, 1, 0))
    L = 1.2
    for s in (1, -1):
        d.add("grip", tube([(0, 0.22, 0), (0, L * 0.6, s * 0.12), (0, L, s * 0.24)], 0.026, 4), pivot=p)
    d.add("grip", FP([(L - 0.06, -0.26), (L + 0.16, -0.18), (L + 0.2, 0.0), (L + 0.16, 0.18), (L - 0.06, 0.26), (L + 0.0, 0.0)], 0.13, 0.04, 0.1), pivot=p, tone=0.9)
    d.add("blade", FP([(L - 0.2, -0.12), (L - 0.12, 0.14), (L + 0.06, 0.2), (L + 0.14, -0.02), (L + 0.04, -0.2)], 0.08, 0.06, 0.02), pivot=p, wear=wearing(3))
    LN(d, [(L - 0.12, 0.0), (L - 0.02, 0.06), (L - 0.04, -0.08)], x=0.08, w=0.02, pivot=p)
    points(d, 0.4, L + 0.2)


@w("lacquer_blowgun", "blowgun", 3)
def _(d):  # bamboo: swollen joints, a lacquer band, spare darts bound to the side
    y0, y1 = -0.75, 2.0
    prof = []
    for i in range(6):
        y = y0 + 0.55 * i
        prof += [(y, 0.092), (y + 0.05, 0.075), (y + 0.48, 0.075)]
    d.add("blade", lathe(prof, 8))
    d.add("dark", lathe([(prof[-1][0] + 0.001, 0.05), (prof[-1][0] + 0.012, 0.05)], 8))
    HI(d, 0.5, 0.098, pom=False)
    for y in (0.7, 1.6):
        LA(d, "trim", [(y - 0.07, 0.09), (y - 0.05, 0.1), (y + 0.05, 0.1), (y + 0.07, 0.09)], 8)
    for z in (-0.05, 0.05):
        d.add("trim", lathe([(0.8, 0.014), (1.5, 0.014)], 4).move(0.09, 0, z) + lathe([(1.5, 0.03), (1.66, 0.003)], 4).move(0.09, 0, z))
        d.add("cloth", FP([(0.76, -0.04), (0.94, 0.0), (0.76, 0.04)], 0.012, 0.01, 0.006).move(0.09, 0, z))
    points(d, 0.6, 2.0)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("composite_bow", "bow", 3)
def _(d):  # thick at the belly, whip-thin at the ears, sinew bound every span
    H, zs = 1.9, 0.6
    P = C((0.24, 0.0), (0.66, -0.16), (1.2, 0.0), (1.6, 0.36), (H, 0.52), n=2)
    LIMB(d, P, [0.2, 0.19, 0.15, 0.08, 0.06], 0.13)
    for i in (1, 3, 5):
        y, z = P[i]
        BOTH(d, "trim", box(0.15, 0.1, 0.24 - 0.02 * i, 0.03).rot("x", 10 * i - 10).move(y=y, z=z))
    BOW(d, H - 0.04, zs)


@w("hornbeam_recurve", "recurve", 3)
def _(d):  # ears curled right round like a ram's horns
    H, zs = 1.6, 0.62
    P = C((0.26, 0.0), (0.7, -0.08), (1.2, 0.18), (1.56, 0.5), (1.82, 0.42), (1.84, 0.16), (1.66, 0.12), n=2)
    LIMB(d, P, [0.18, 0.17, 0.15, 0.13, 0.12, 0.1, 0.05], 0.14)
    BOTH(d, "trim", box(0.17, 0.12, 0.2, 0.03).move(y=0.4, z=-0.03))
    BOTH(d, "trim", lathe([(-0.05, 0.08), (0.05, 0.08)], 6).move(y=1.5, z=0.5))
    BOW(d, H, zs)


@w("jr_heronwatch_bow", "recurve", 3)
def _(d):  # two herons back to back: bodies the limbs, bills the tips, a plume each
    H, zs = 1.75, 0.62
    P = C((0.24, 0.0), (0.62, -0.2), (1.02, -0.1), (1.4, 0.3), (H, 0.56), n=2)
    LIMB(d, P, [0.24, 0.22, 0.13, 0.08, 0.07], 0.12)
    BOTH(d, "blade", FP([(H - 0.06, 0.62), (H + 0.1, 0.58), (H + 0.12, 0.44), (H + 0.24, 0.1), (H + 0.0, 0.42)], 0.05, 0.02, 0.015))
    BOTH(d, "trim", FP([(H + 0.06, 0.6), (H - 0.1, 0.86), (H + 0.02, 0.64)], 0.02, 0.01, 0.01))
    for i in range(3):
        BOTH(d, "trim", FP(ST(C((0.56 + 0.16 * i, -0.2 + 0.03 * i), (0.7 + 0.16 * i, -0.42 + 0.04 * i), (0.98 + 0.16 * i, -0.46 + 0.05 * i)), [0.06, 0.06, 0.04, 0.02, 0.0]), 0.03, 0.02, 0.008))
    BOTH(d, "glow", ico(0.026, 0).move(0.05, H + 0.04, 0.52) + ico(0.026, 0).move(-0.05, H + 0.04, 0.52))
    BOW(d, H - 0.05, zs)


@w("carbonweave_compound", "compound", 3)
def _(d):  # all straight lines: a truss for a riser, square limbs, flat round cams
    H, zs = 1.6, 0.46
    for s in (1, -1):
        for a, b in (((0.2, 0.06), (0.95, -0.14)), ((0.2, -0.1), (0.95, -0.36)), ((0.34, 0.03), (0.52, -0.2)), ((0.52, -0.2), (0.72, -0.08)), ((0.72, -0.08), (0.95, -0.34))):
            PL(d, "blade", ST([(a[0] * s, a[1]), (b[0] * s, b[1])], 0.045), 0.015, 0.07, 0.04)
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    LIMB(d, [(0.9, -0.24), (1.24, -0.1), (H - 0.02, 0.16)], [0.13, 0.12, 0.1], 0.2, "blade", flat=0.9)
    for s in (1, -1):
        d.add("trim", FP(NG(14, 0.17), 0.04, 0.03, 0.025, [NG(4, 0.06, 0.07, 0), NG(4, 0.06, -0.07, 0)]).move(y=H * s, z=0.22), wear=0.011)
        d.add("glow", ico(0.035, 0).move(0.05, H * s, 0.22) + ico(0.035, 0).move(-0.05, H * s, 0.22))
    for x in (0.05, -0.05):
        d.add("dark", lathe([(-H, 0.01), (H, 0.01)], 4).move(x=x, z=0.08))
    d.add("trim", box(0.03, 0.3, 0.05, 0.01).move(0.12, 0.42, 0.0) + lathe([(0, 0.025), (0.7, 0.025), (0.74, 0.06), (0.84, 0.06)], 6).rot("x", -90).move(y=-0.4, z=-0.2))
    F.bow_string(d, H - 0.04, zs)
    F.arrow(d, 3, zs, 1.7)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.4)).point("Core", (0, 0, 0))


@w("repeater", "crossbow", 3)
def _(d):  # a box magazine on top, a lever to work it
    XB(d, 1.0, prod=([(0.0, 1.12), (0.44, 1.14), (0.84, 0.96), (1.0, 0.76)], [0.16, 0.14, 0.1, 0.05], 0.12))
    BX(d, "wood", (0.24, 0.72, 0.34), (0, 0.52, 0.3), 0.03)
    for y in (0.26, 0.78):
        BX(d, "trim", (0.28, 0.08, 0.38), (0, y, 0.3), 0.02)
    TB(d, "trim", [(0.14, 0.14, 0.1), (0.14, 0.0, 0.36), (0.14, -0.4, 0.46)], 0.03, 5)
    TB(d, "trim", [(-0.14, 0.14, 0.1), (-0.14, 0.0, 0.36), (-0.14, -0.4, 0.46)], 0.03, 5)
    d.add("grip", lathe([(-0.2, 0.05), (0.2, 0.05)], 6).rot("z", 90).move(0, -0.4, 0.46))
    PL(d, "trim", [(-0.9, 0.13), (-1.0, 0.1), (-1.0, -0.2), (-0.9, -0.21)], 0.02, 0.1, 0.06)


@w("siege_arbalest", "arbalest", 3)
def _(d):  # a wall engine carried: timber stock, windlass and crank, a claw at the front
    XB(d, 1.5, prod=([(0.0, 1.66), (0.6, 1.7), (1.16, 1.46), (1.5, 1.1)], [0.28, 0.26, 0.2, 0.1], 0.2))
    d.add("grip", lathe([(0.72, 0.12), (1.3, 0.12)], 8, sz=1.15), tone=0.8)
    BX(d, "trim", (0.3, 0.18, 0.34), (0, 1.4, 0), 0.04)
    BX(d, "trim", (0.3, 0.14, 0.34), (0, 0.6, 0.02), 0.04)
    LA(d, "wood", [(-0.3, 0.1), (0.3, 0.1)], 8, at=(0, -0.7, 0.16), rot=(("z", 90),))
    for s in (1, -1):
        d.add("trim", tube([(0.3 * s, -0.7, 0.16), (0.4 * s, -0.7, 0.16), (0.4 * s, -0.7 + 0.24 * s, 0.26), (0.52 * s, -0.7 + 0.24 * s, 0.26)], 0.03, 5))
        XP(d, "blade", [(1.8, 0.02), (1.84, 0.22), (2.16, 0.26), (2.0, 0.12), (2.04, 0.02)], z=-0.06, t=0.06) if s > 0 else None
    d.point("OffGrip", (0, 1.0, 0))


@w("wasp_crossbows", "handbows", 3)
def _(d):  # striped abdomen for a barrel, wings for the bow
    XB(d, 0.8, stock=False, prod=([(0.0, 0.92), (0.34, 1.0), (0.66, 0.84), (0.8, 0.56)], [0.12, 0.1, 0.08, 0.03], 0.1))
    for i in range(4):
        LA(d, "blade" if i % 2 == 0 else "dark", [(0.5 + 0.14 * i, 0.12), (0.57 + 0.14 * i, 0.17), (0.64 + 0.14 * i, 0.12)], 7, at=(0, 0, 0.12), wear=False)
    XP(d, "trim", ST(C((0.9, 0.1), (0.7, 0.46), (0.3, 0.7)), [0.06, 0.14, 0.15, 0.09, 0.0]), z=0.16, t=0.02, b=0.02, rim=0.008)
    XP(d, "trim", ST(C((0.8, 0.1), (0.44, 0.34), (0.1, 0.42)), [0.05, 0.1, 0.1, 0.06, 0.0]), z=0.13, t=0.018, b=0.02, rim=0.008)
    PM(d, "wedge", -0.52)


# ── wands, pens, fans ─────────────────────────────────────────────────────────
@w("thunderwood_wand", "wand", 3)
def _(d):  # a charred, forked twig, split by the strike that made it
    HI(d, 0.45, 0.07, pom="ball")
    P = [(0, 0.44, 0.0), (0.02, 0.72, 0.06), (0, 0.96, -0.04), (0.01, 1.2, 0.04)]
    d.add("wood", tube(P, [0.068, 0.062, 0.055, 0.05], 5), tone=1.5)
    d.add("wood", tube([(0.01, 1.16, 0.03), (0.0, 1.42, 0.2), (0.02, 1.66, 0.16)], [0.045, 0.035, 0.012], 5) + tube([(0.01, 1.16, 0.03), (0.02, 1.36, -0.12), (0.0, 1.54, -0.1)], [0.042, 0.03, 0.01], 5) + tube([(0.0, 0.9, -0.02), (0.02, 1.0, -0.2), (0.0, 1.12, -0.24)], [0.035, 0.025, 0.008], 5), tone=1.5)
    d.add("glow", tube([(0.05, 0.5, 0.02), (0.075, 0.74, 0.07), (0.055, 0.96, -0.02), (0.06, 1.2, 0.05), (0.035, 1.42, 0.2)], 0.014, 3))
    LA(d, "trim", [(0.4, 0.08), (0.46, 0.11), (0.52, 0.08)], 7)
    points(d, 0.6, 1.66)


@w("silver_sprinkler_wand", "dewwand", 3)
def _(d):  # a pierced ball on a rod
    HI(d, 0.45, 0.066, pom="ball")
    LA(d, "trim", [(0.44, 0.05), (1.0, 0.04), (1.06, 0.09), (1.12, 0.05)], 8)
    d.add("blade", ico(0.24, 1).move(y=1.34), wear=wearing(3))
    for v in ico(1.0, 0).v:
        v = np.array(v) / np.linalg.norm(v)
        q = lathe([(0, 0.045), (0.02, 0.045)], 6)
        ax = np.degrees(np.arctan2(v[2], v[0]))
        q = q.rot("z", -math.degrees(math.acos(max(-1, min(1, v[1]))))).rot("y", -ax)
        d.add("glow", q.move(*(v * 0.225 + np.array([0, 1.34, 0]))))
    d.add("trim", hoop(0.25, 0.06, 0.03, 14).move(y=1.34))
    LA(d, "trim", [(1.56, 0.09), (1.62, 0.05), (1.78, 0.004)], 6)
    points(d, 0.6, 1.7)


@w("firebird_quill", "quill", 3)
def _(d):  # one long flame-shaped plume with an eye in it
    HI(d, 0.45, 0.06, pom="drop")
    ln = C((0.44, 0.0), (1.0, 0.08), (1.7, 0.0), (2.1, -0.2), n=2)
    BL(d, [(0.7, 0.03), (0.86, -0.2), (1.1, -0.1), (1.3, -0.34), (1.46, -0.2), (1.76, -0.42), (2.2, -0.4), (2.0, -0.1), (2.06, 0.12), (1.7, 0.16), (1.72, 0.34), (1.36, 0.22), (1.3, 0.4), (1.0, 0.2)], 0.025, 0.05, 0.005)
    TB(d, "trim", ln, [0.04 - 0.004 * i for i in range(len(ln))], 5)
    IN(d, S((1.5, 0.0), (1.62, 0.09), (1.86, 0.0)), 0.028, "glow", 0.01)
    LA(d, "glow", [(-0.98, 0.003), (-0.82, 0.045), (-0.7, 0.03)], 4)
    points(d, 0.6, 2.2)


@w("jr_smallhours_quill", "quill", 3)
def _(d):  # an owl's pinion: barred, square-ended, a little moon for a charm
    HI(d, 0.45, 0.062, pom="moon")
    o = [(0.6, 0.02), (0.76, -0.2), (1.5, -0.24), (2.0, -0.18), (2.16, 0.02), (2.04, 0.16), (1.4, 0.18), (0.8, 0.14)]
    BL(d, o, 0.028, 0.06, 0.006)
    for i in range(5):
        y = 0.92 + 0.24 * i
        IN(d, [(y, -0.2), (y + 0.06, -0.21), (y + 0.12, 0.0), (y + 0.06, 0.15), (y, 0.14), (y + 0.06, 0.0)], 0.027, "trim", 0.006)
    TB(d, "trim", [(0.42, 0.0), (1.2, 0.02), (2.1, 0.01)], [0.045, 0.036, 0.014], 5)
    LA(d, "glow", [(-0.92, 0.003), (-0.8, 0.03), (-0.72, 0.02)], 4)
    points(d, 0.6, 2.16)


@w("ironrib_fan", "warfan", 3)
def _(d):  # a flat plain half-round: seven steel ribs, pleated silk
    HI(d, 0.46, 0.08, pom="block")
    n = 7
    for i in range(n):
        a = -66 + 22 * i
        d.add("blade", FP([(0.0, -0.035), (1.4, -0.06), (1.5, 0.0), (1.4, 0.06), (0.0, 0.035)], 0.03, 0.02, 0.01).rot("x", a).move(y=0.52), wear=wearing(3))
    pts = []
    for i in range(2 * n - 1):
        a = math.radians(-66 + 11 * i)
        pts.append(((0.02 if i % 2 else -0.02), math.cos(a), math.sin(a)))
    V = [[x, 0.52 + 0.5 * c, 0.5 * s] for x, c, s in pts] + [[x, 0.52 + 1.32 * c, 1.32 * s] for x, c, s in pts]
    m = len(pts)
    f = [[i, i + 1, m + i + 1, m + i] for i in range(m - 1)]
    d.add("cloth", Geo(V, f + [q[::-1] for q in f]).paint(lambda c, nn, t: 0.62 if nn[1] * c[2] > 0 else 0.8))
    d.add("trim", lathe([(-0.07, 0.11), (0.07, 0.11)], 8).rot("z", 90).move(y=0.52), wear=0.011)
    points(d, 0.9, 2.0, -0.9, 0)


@w("crane_feather_fan", "featherfan", 3)
def _(d):  # broad white feathers, black at the tips, a red crown at the root
    HI(d, 0.46, 0.078, pom="drop")
    d.soft.add("blade")
    for i in range(7):
        a = -54 + 18 * i
        L = 1.3 + 0.16 * math.cos(math.radians(a * 1.4))
        x = 0.018 * (1 if i % 2 else -1)
        d.add("blade", FP([(0.1, -0.03), (0.5, -0.17), (L * 0.85, -0.2), (L, 0.0), (L * 0.85, 0.2), (0.5, 0.17), (0.1, 0.03)], 0.024, 0.03, 0.006).rot("x", a).move(x=x, y=0.54), wear=wearing(3))
        d.add("dark", FP([(L * 0.74, -0.19), (L * 0.86, -0.195), (L * 0.99, 0.0), (L * 0.86, 0.195), (L * 0.74, 0.19), (L * 0.8, 0.0)], 0.028, 0.02, 0.01).rot("x", a).move(x=x, y=0.54), tone=0.3)
    PL(d, "trim", A(0.52, 0, 0.36, -70, 70, 6) + [(0.5, 0.08), (0.5, -0.08)], 0.03, 0.06, 0.03)
    points(d, 0.9, 2.0, -0.8, 0)


# ── what floats ───────────────────────────────────────────────────────────────
@w("ember_ash_orbs", "twinorbs", 3)
def _(d):  # half coal, half fire: one ball split down the middle
    p = FL(d, "Core", (0, 0, 0), spin=(0, 24, 0), bob=0.04, period=3)
    s = ico(0.25, 1)
    a = [f for f in s.f if np.mean([s.v[i] for i in f], 0)[0] > -0.02]
    b = [f for f in s.f if np.mean([s.v[i] for i in f], 0)[0] <= -0.02]
    d.add("glow", Geo(s.v, a).move(0.02), pivot=p)
    d.add("dark", Geo([[k * 1.08 for k in q] for q in s.v], b).move(-0.03) + Geo([[k * 0.9 for k in q] for q in s.v], [f[::-1] for f in b]).move(-0.03), pivot=p)
    prongs(d, "trim", 3, [(0.03, -0.42), (0.22, -0.32), (0.32, -0.1), (0.3, 0.08)], 0.08, 0.06)
    for x, y, z, r in ((-0.36, 0.14, 0.05, 0.05), (-0.42, -0.08, -0.1, 0.04), (-0.34, 0.26, -0.1, 0.035)):
        d.add("dark", ico(r, 0).move(x, y, z), pivot=p)
    d.point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.25, 0))


@w("caged_ember", "crystal", 3)
def _(d):  # a birdcage with a coal in it
    p = FL(d, "Core", (0, 0, 0), spin=(0, 18, 0), bob=0.05, period=2.4)
    d.add("glow", gem(0.34, 0.6, 0.34, 6, low=0.45).paint(lambda c, n, t: 1.0 if n[0] > 0 else 0.76), pivot=p)
    for a in range(0, 360, 60):
        d.add("trim", tube([(0.3, -0.5, 0), (0.36, 0.0, 0), (0.28, 0.4, 0), (0.0, 0.62, 0)], 0.024, 4).rot("y", a))
    for y, r in ((-0.5, 0.3), (0.1, 0.36)):
        d.add("trim", hoop(r, 0.06, 0.04, 12).move(y=y))
    LA(d, "trim", [(-0.7, 0.08), (-0.62, 0.32), (-0.52, 0.34), (-0.48, 0.26)], 8)
    RG(d, 0.1, 0.04, 0.035, y=0.76, axis="x", n=8)
    d.point("Tip", (0, 0.7, 0)).point("RingPivot", (0, 0, 0))


@w("splitlight_prism", "prism", 3)
def _(d):  # one beam in, seven out, down a long clear wedge
    p = FL(d, "Core", (0, 0, 0), sway=(0, 12, 0), bob=0.05, period=4)
    r = lambda y, q: [[q * math.cos(math.radians(120 * k + 30)), y, q * math.sin(math.radians(120 * k + 30))] for k in range(3)]
    d.add("blade", loft([r(-0.62, 0.3), r(0.62, 0.3)]), pivot=p, wear=wearing(3))
    for y in (0.66, -0.66):
        d.add("trim", loft([r(y - 0.06, 0.36), r(y + 0.06, 0.36)]), pivot=p, wear=0.012)
    cols = ((1, 0.5, 0.5), (1, 0.75, 0.45), (1, 1, 0.5), (0.6, 1, 0.6), (0.5, 0.9, 1), (0.55, 0.6, 1), (0.85, 0.6, 1))
    for i in range(7):
        y = 0.3 - 0.1 * i
        d.add("glow", FP([(0.0, 0.0), (0.035, 0.02), (0.05 - 0.02 * i, 0.62), (-0.0 - 0.02 * i, 0.62)], 0.012, 0.005, 0.01).rot("y", 90).move(0.12, y, 0).paint(lambda c, n, t, k=cols[i]: k), pivot=p)
    d.add("glow", FP([(-0.03, 0.0), (0.03, 0.0), (0.03, -0.6), (-0.03, -0.6)], 0.012, 0.005, 0.01).rot("y", 90).move(-0.1, 0.05, 0), pivot=p)
    d.point("Tip", (0, 0.7, 0))


@w("sandstorm_hourglass", "hourglass", 3)
def _(d):  # square posts, fat bulbs, the sand inside spun into a twister
    p = FL(d, "Core", (0, 0, 0), spin=(0, 50, 0), bob=0.03, period=3)
    for y in (0.58, -0.58):
        BX(d, "trim", (0.8, 0.12, 0.8), (0, y, 0), 0.04)
    for a in (45, 135, 225, 315):
        d.add("trim", box(0.09, 1.1, 0.09, 0.02).move(0.5, 0, 0).rot("y", a), wear=0.011)
    d.add("blade", lathe([(-0.52, 0.3), (-0.3, 0.32), (-0.04, 0.05), (0.04, 0.05), (0.3, 0.32), (0.52, 0.3)], 10).tone(0.9))
    for k in range(4):
        y = -0.4 + 0.2 * k
        rr = 0.2 + 0.05 * k if k else 0.3
        d.add("glow", hoop(rr + 0.12, 0.05, 0.035, 14, 20 + 60 * k, 300 + 60 * k, taper=True).rot("z", 8 * (-1) ** k).move(y=y), pivot=p)
    d.point("Tip", (0, 0.7, 0)).point("RingPivot", (0, 0, 0))


@w("obsidian_runestones", "runestones", 3)
def _(d):  # five long splinters standing in a ring, points down
    p = FL(d, "RingPivot", (0, 0, 0), spin=(0, 20, 0), bob=0.05, period=4)
    rng = random.Random(6)
    for i in range(5):
        h = 0.7 + 0.14 * (i % 3)
        o = [(h * 0.42, 0.0), (h * 0.3, 0.1), (-h * 0.1, 0.12), (-h * 0.6, 0.0), (-h * 0.06, -0.09), (h * 0.24, -0.12)]
        q = RBQ(o, [(h * 0.2, 0.0, 0.07), (-h * 0.2, 0.0, 0.05)])
        put = lambda g: g.rot("z", rng.uniform(-6, 6)).move(0.56, rng.uniform(-0.1, 0.1), 0).rot("y", 72 * i)
        d.add("blade", put(q), pivot=p, wear=wearing(3))
        d.add("glow", put(ribs([[(0.065, h * 0.2, 0.0), (0.06, -h * 0.16, 0.0)], [(0.066, h * 0.12, -0.05), (0.066, h * 0.04, 0.05)]], 0.026, 0.012)), pivot=p)
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.3, 0))


def RBQ(o, r, rim=0.008):
    return relief(o, r, [(i, i + 1) for i in range(len(r) - 1)], rim=rim)


# ── books and holy things ─────────────────────────────────────────────────────
@w("book_of_gales", "codex", 3)
def _(d):  # loose leaves lifting straight out of the binding
    open_book(d, 0.78, 0.98, 0.1, gl=False, leaves=3)
    p = FL(d, "Halo", (-0.3, 0.2, 0), sway=(0, 9, 0), bob=0.06, period=2.4)
    for i, (y, z, a) in enumerate(((0.62, -0.34, 20), (0.82, 0.06, -14), (0.72, 0.46, 34), (1.06, 0.36, 8))):
        g = FP([(-0.14, -0.1), (0.14, -0.12), (0.16, 0.1), (-0.12, 0.12)], 0.01, 0.01, 0.008).rot("x", a).rot("z", 12 * i - 20).move(-0.2, y, z)
        d.add("paper", g, pivot=p)
    d.add("glow", tube([(-0.2, 0.5, -0.5), (-0.24, 0.74, -0.2), (-0.2, 0.7, 0.2), (-0.24, 0.96, 0.56)], [0.004, 0.016, 0.016, 0.004], 4), pivot=p)
    for s in (1, -1):
        q = FP(ST(C((-0.2, 0.2), (0.0, 0.4), (0.16, 0.26), (0.04, 0.18)), [0.0, 0.03, 0.035, 0.035, 0.03, 0.02, 0.0]), 0.03, 0.01, 0.015)
        d.add("trim", (q if s > 0 else q.scale(1, 1, -1)).move(x=0.035).rot("y", -24 * s).move(x=0.04), wear=0.01)
    LA(d, "trim", [(-0.54, 0.04), (0.54, 0.04)], 6, at=(0.06, 0, 0))


@w("crescent_moon_mirror", "mirror", 3)
def _(d):  # the glass is the dark of the moon, the frame its bright edge
    d.info["view"] = "face"
    BL(d, ST([(0.08 + 0.56 * math.cos(math.radians(a)), 0.56 * math.sin(math.radians(a))) for a in range(30, 331, 20)], [0, 0.05, 0.08, 0.11, 0.14, 0.16, 0.17, 0.18, 0.18, 0.17, 0.16, 0.14, 0.11, 0.08, 0.05, 0.0]), 0.08, 0.05, 0.02)
    PL(d, "trim", NG(16, 0.4, 0.2, 0), 0.03, 0.05, 0.03, [NG(16, 0.34, 0.2, 0)])
    d.add("glow", plate(NG(14, 0.35), 0.06, 0.03, 0.015).move(y=0.2), tone=0.75)
    d.add("grip", lathe([(-1.36, 0.06), (-1.26, 0.09), (-0.62, 0.07)], 8))
    LA(d, "trim", [(-0.72, 0.08), (-0.64, 0.13), (-0.56, 0.09)], 8)
    d.point("Core", (0.1, 0.2, 0)).point("Tip", (0, 0.7, 0))


@w("copper_dawn_disc", "sundisc", 3)
def _(d):  # a hammered plate, half sun: rays only over the top
    d.info["view"] = "face"
    o = []
    for i in range(24):
        a = 15 * i
        up = a <= 90 or a >= 270
        r = (0.92 if i % 2 == 0 else 0.62) if up else 0.62
        o.append((r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
    BL(d, o, 0.06, 0.05, 0.02)
    PL(d, "trim", [(-0.06, -0.66), (0.06, -0.66), (0.06, 0.66), (-0.06, 0.66)], 0.02, 0.09, 0.05)
    PL(d, "trim", A(0.06, 0, 0.34, -90, 90, 8), 0.04, 0.12, 0.05)
    IN(d, A(0.1, 0, 0.22, -90, 90, 6), 0.12, "glow", 0.02)
    for y in (-0.2, -0.36, -0.5):
        w_ = math.sqrt(0.34 - y * y)
        LN(d, [(y, -w_), (y, w_)], x=0.06, w=0.03, g="trim")
    d.point("Core", (0.12, 0.2, 0)).point("Tip", (0, 0.9, 0)).point("Halo", (0, 0, 0))


@w("silver_vessel", "vessel", 3)
def _(d):  # a covered cup, engraved leaves, two slim handles
    LA(d, "blade", [(-0.7, 0.26), (-0.64, 0.3), (-0.56, 0.12), (-0.4, 0.09), (-0.3, 0.2), (-0.06, 0.38), (0.2, 0.36), (0.26, 0.4), (0.3, 0.38)], 10)
    LA(d, "trim", [(0.28, 0.38), (0.36, 0.34), (0.5, 0.14), (0.56, 0.06), (0.62, 0.1), (0.7, 0.08), (0.78, 0.004)], 10)
    for a in range(0, 360, 60):
        d.add("trim", FP(S((-0.16, 0.0), (0.0, 0.07), (0.16, 0.0)), 0.02, 0.02, 0.008).move(x=0.37, y=0.06).rot("y", a), wear=0.01)
    for s in (1, -1):
        TB(d, "trim", C((0.22, 0.36 * s), (0.3, 0.6 * s), (0.0, 0.62 * s), (-0.16, 0.34 * s)), 0.028, 5)
    p = FL(d, "Core", (0, 0.3, 0), spin=(0, 16, 0), period=4)
    d.add("glow", hoop(0.37, 0.05, 0.03, 16).move(y=0.31), pivot=p)
    d.point("Tip", (0, 0.7, 0))


@w("silver_string_lyre", "harp", 3)
def _(d):  # a lyre: two curved arms, a yoke, a round sound-box
    d.info["view"] = "face"
    PL(d, "blade", NG(12, 0.4, -0.5, 0.1), 0.05, 0.13, 0.08)
    d.add("dark", ico(0.11, 0).scale(0.3, 1, 1).move(0.13, -0.5, 0.1) + ico(0.11, 0).scale(0.3, 1, 1).move(-0.13, -0.5, 0.1))
    for s in (1, -1):
        BL(d, ST([(a, 0.1 + b * s) for a, b in C((-0.3, 0.26), (0.1, 0.5), (0.5, 0.36), (0.86, 0.5))], [0.09, 0.09, 0.08, 0.08, 0.07, 0.07, 0.08]), 0.07, 0.03, 0.03)
        d.add("trim", ico(0.09, 0).move(0, 0.88, 0.1 + 0.52 * s), wear=0.01)
    BX(d, "trim", (0.12, 0.12, 0.9), (0, 0.62, 0.1), 0.03)
    for i in range(6):
        z = 0.1 + (i - 2.5) * 0.09
        TB(d, "glow", [(0.62, z), (-0.62, 0.1 + (i - 2.5) * 0.06)], 0.01, 3)
    d.point("Core", (0, 0, 0.1)).point("Tip", (0, 0.9, 0))


@w("mercy_lantern", "censer", 3)
def _(d):  # a six-paned house lantern with a little roof
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(9, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.13), (0.42, 0.05)], 8)
    RG(d, 0.12, 0.04, 0.035, y=0.54, axis="x", n=8, pivot=p)
    y = 0.66
    LA(d, "trim", [(y, 0.06), (y + 0.1, 0.16), (y + 0.3, 0.42), (y + 0.36, 0.42), (y + 0.38, 0.3)], 6, pivot=p)
    d.add("glow", lathe([(y + 0.38, 0.27), (y + 0.88, 0.22)], 6), pivot=p)
    for a in range(0, 360, 60):
        d.add("trim", tube([(0.3, y + 0.36, 0), (0.25, y + 0.9, 0)], 0.028, 4).rot("y", a), pivot=p)
    LA(d, "trim", [(y + 0.86, 0.24), (y + 0.92, 0.32), (y + 1.0, 0.3), (y + 1.06, 0.1), (y + 1.16, 0.004)], 6, pivot=p)
    d.point("Core", (0, y + 0.6, 0))
    points(d, 0.6, y + 1.1)


@w("jr_wardens_lamp", "censer", 3)
def _(d):  # a storm lamp: tank below, chimney above, wire guard, bail handle
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.4, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.12), (0.42, 0.05)], 8)
    for s in (1, -1):
        d.add("trim", tube([(0, 0.4, 0), (0, 0.5, 0.3 * s), (0, 0.8, 0.4 * s), (0, 1.5, 0.36 * s), (0, 1.62, 0.26 * s)], 0.024, 4), pivot=p)
    LA(d, "blade", [(0.6, 0.12), (0.7, 0.22), (0.76, 0.12), (0.86, 0.14), (0.92, 0.24)], 9, pivot=p)
    d.add("glow", lathe([(0.92, 0.2), (1.12, 0.27), (1.34, 0.2)], 9), pivot=p)
    for a in range(0, 360, 90):
        d.add("trim", tube([(0.22, 0.92, 0), (0.31, 1.12, 0), (0.22, 1.36, 0)], 0.016, 3).rot("y", a + 45), pivot=p)
    d.add("trim", hoop(0.31, 0.03, 0.025, 12).move(y=1.12), pivot=p)
    LA(d, "blade", [(1.34, 0.22), (1.4, 0.34), (1.62, 0.36), (1.68, 0.28)], 9, pivot=p)
    d.point("Core", (0, 1.1, 0))
    points(d, 0.6, 1.7)


@w("silver_thurible", "thurible", 3)
def _(d):  # a plain silver cup and dome, cross-cut vents, a foot ring
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.6, 0.08, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.16), (0.4, 0.14)], 8)
    for a in (0, 120, 240):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("trim", chain([(0.12 * c, 0.38, 0.12 * s), (0.24 * c, 0.7, 0.24 * s), (0.36 * c, 1.02, 0.36 * s)], 0.15, 0.018, 3, 6), pivot=p)
    LA(d, "blade", [(0.62, 0.02), (0.68, 0.1), (0.76, 0.28), (0.96, 0.35), (1.0, 0.35)], 8, pivot=p)
    d.add("glow", hoop(0.31, 0.08, 0.03, 14).move(y=1.05), pivot=p)
    LA(d, "blade", [(1.1, 0.35), (1.14, 0.36), (1.34, 0.28), (1.42, 0.12), (1.48, 0.12), (1.54, 0.22), (1.58, 0.2)], 8, pivot=p)
    for a in range(0, 360, 60):
        d.add("glow", (box(0.02, 0.14, 0.035) + box(0.02, 0.035, 0.12)).rot("z", 14).move(0.34, 0.86, 0).rot("y", a), pivot=p)
    d.point("Core", (0, 1.0, 0))
    points(d, 0.6, 1.6)


@w("windchime_bell", "bell", 3)
def _(d):  # a small bell in a ring of hanging tubes
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(12, 0, 8), period=2.2, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.13), (0.42, 0.05)], 8)
    LA(d, "trim", [(0.5, 0.06), (0.56, 0.4), (0.62, 0.42), (0.66, 0.36)], 10, pivot=p)
    for i in range(7):
        a, L = 360 / 7 * i, 0.44 + 0.09 * i
        d.add("blade", lathe([(0.8, 0.045), (0.8 + L, 0.045)], 6).move(0.36, 0, 0).rot("y", a), pivot=p)
        d.add("trim", tube([(0.36, 0.62, 0), (0.36, 0.82, 0)], 0.01, 3).rot("y", a), pivot=p)
    LA(d, "trim", [(0.74, 0.06), (0.8, 0.13), (1.0, 0.16), (1.12, 0.22), (1.14, 0.2)], 9, pivot=p)
    d.add("glow", ico(0.07, 0).move(y=1.16), pivot=p)
    d.add("cloth", FP([(1.24, -0.03), (1.5, -0.12), (1.66, 0.0), (1.5, 0.12), (1.24, 0.03)], 0.014, 0.01, 0.01), pivot=p)
    d.point("Core", (0, 1.1, 0))
    points(d, 0.7, 1.7)


@w("jade_beads", "beads", 3)
def _(d):  # a double string of green, a carved ring at the bottom
    d.add("grip", grip(0.42, 0.075, 3, 8))
    p = FL(d, "Loop", (0, 0.2, 0), sway=(10, 0, 8), period=2.6, level=(0, 1, 0))
    for k, (ry, rz, n) in enumerate(((0.62, 0.36, 13), (0.44, 0.22, 9))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n
            y, z = 0.2 + ry * (1 - math.cos(a)), rz * math.sin(a)
            d.add("blade" if i % 4 else "trim", ico(0.068, 1 if False else 0).move(0.05 * (1 - 2 * k), y, z), pivot=p)
    d.add("blade", FP(NG(12, 0.24), 0.06, 0.04, 0.03, [NG(8, 0.09)]).move(y=1.68), pivot=p, wear=wearing(3))
    d.add("trim", tube([(0, 1.44, 0), (0, 1.5, 0)], 0.03, 5), pivot=p)
    for z in (-0.05, 0.05):
        d.add("cloth", tube([(0, 1.9, z * 0.4), (0, 2.08, z * 1.6), (0, 2.3, z)], [0.02, 0.03, 0.006], 4), pivot=p)
    d.point("Core", (0, 1.68, 0))
    points(d, 0.4, 2.2)

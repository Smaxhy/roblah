"""WEAPON KIT, THE D WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403
from wk_each_a import open_book, pk
from weapons_kit import petal


def SW(d, w0, L, G=0.5, t=2, z=0.0):
    """a plain straight sword's blade from the guard"""
    RB(d, S((G + 0.08, w0), (G + L * 0.86, w0 * 0.8), (G + L, 0.0)), [(G + 0.1, 0, 0.055), (G + L * 0.9, 0, 0.045)])


@w("assoc_longsword", "sword", 2)
def _(d):  # issue pattern: long, narrow, two fullers, a square badge on the guard
    HI(d, pom="ball")
    BX(d, "trim", (0.16, 0.1, 0.9), (0, 0.56, 0), 0.02)
    BX(d, "trim", (0.22, 0.24, 0.24), (0, 0.58, 0), 0.03)
    BL(d, S((0.62, 0.15), (2.7, 0.13), (3.1, 0.0)), 0.05, 0.05)
    LN(d, [(0.8, 0.045), (2.2, 0.04)], [(0.8, -0.045), (2.2, -0.04)], x=0.05, w=0.024, g="dark")
    IN(d, NG(4, 0.07, 0.58, 0), 0.11, "glow", 0.01)
    points(d, 0.9, 3.1)


@w("jr_licence_blade", "sword", 2)
def _(d):  # the academy's prize: swept gilt guard, a waisted blade, the date down the fuller
    HI(d, pom="star")
    GD(d, [(0.5, 0), (0.48, 0.2), (0.36, 0.46), (0.5, 0.54), (0.64, 0.3), (0.66, 0)])
    BL(d, S((0.64, 0.18), (1.0, 0.12), (1.9, 0.12), (2.5, 0.19), (3.2, 0.0)), 0.05, 0.06)
    LN(d, [(0.8, 0), (2.4, 0)], x=0.05, w=0.05, g="dark", lift=0.004)
    for i in range(6):
        y = 0.95 + 0.2 * i
        LN(d, [(y, -0.03), (y + (0.06 if i % 2 else 0.0), 0.03)], [(y + 0.07, -0.03), (y + 0.07, 0.03)], x=0.054, w=0.014, g="glow", lift=0.008)
    points(d, 0.9, 3.2)


@w("training_greatsword", "greatsword", 2)
def _(d):  # a bar of steel with a rounded end and a leather ricasso
    G = 0.8
    HI(d, G, 0.1, pom="ball")
    BX(d, "trim", (0.2, 0.14, 1.2), (0, 0.88, 0), 0.03)
    BL(d, [(0.96, -0.22), (3.8, -0.24), (4.1, -0.14), (4.16, 0.0), (4.1, 0.14), (3.8, 0.24), (0.96, 0.22)], 0.08, 0.07, 0.025)
    BX(d, "grip", (0.22, 0.42, 0.5), (0, 1.2, 0), 0.04)
    for s in (1, -1):
        SP(d, "trim", [(1.46, 0.2 * s), (1.56, 0.36 * s), (1.72, 0.4 * s)], 0.14, 0.08)
    points(d, 1.5, 4.16)
    d.point("OffGrip", (0, -0.55, 0))


@w("plain_katana", "katana", 2)
def _(d):  # nothing to say yet
    HI(d, 0.56, 0.078, pom="block")
    d.add("trim", FP(NG(12, 0.26), 0.035, 0.02, 0.025).rot("z", 90).move(y=0.6))
    n = 8
    B = [(0.64 + 2.9 * i / n, 0.02 + 0.34 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.1) for y, z in B[:-1]] + [(3.62, 0.4)] + [(y, z + 0.08) for y, z in B[:-1]][::-1], 0.045, 0.06)
    points(d, 0.9, 3.62, -0.08, 0.4)


@w("field_odachi", "odachi", 2)
def _(d):  # over-long, a rag tied half way so it can be shouldered
    G = 0.95
    HI(d, G, 0.095, pom="ball")
    d.add("trim", FP(NG(4, 0.3, 0, 0, 45), 0.04, 0.03, 0.03).rot("z", 90).move(y=1.0))
    n = 8
    B = [(1.04 + 3.7 * i / n, 0.02 + 0.46 * (i / n) ** 2) for i in range(n + 1)]
    BL(d, [(y, z - 0.13) for y, z in B[:-1]] + [(4.9, 0.56)] + [(y, z + 0.09) for y, z in B[:-1]][::-1], 0.05, 0.07)
    for k in range(3):
        BX(d, "grip", (0.16, 0.13, 0.32), (0, 1.3 + 0.14 * k, 0.0), 0.03, rot=(("x", 5 * k - 5),))
    p = FL(d, "Tassel", (0, 1.5, 0.12), sway=(12, 0, 8), period=2)
    PL(d, "grip", ST(C((1.5, 0.12), (1.3, 0.34), (1.0, 0.3)), [0.04, 0.05, 0.05, 0.03, 0.0]), 0.01, 0.014, 0.01, wear=False, pivot=p)
    d.info["hand"] = 0.4
    points(d, 1.6, 4.9, -0.1, 0.56)


@w("fencing_rapier", "rapier", 2)
def _(d):  # a sport foil: bell guard, thin square blade, a real point
    HI(d, r=0.07, pom="ball")
    LA(d, "trim", [(0.42, 0.24), (0.5, 0.23), (0.58, 0.14), (0.6, 0.05)], 12)
    LA(d, "blade", [(0.58, 0.05), (3.1, 0.026), (3.12, 0.045), (3.3, 0.003)], 4, turn=0.0)
    BX(d, "grip", (0.1, 0.34, 0.24), (0, 0.24, -0.1), 0.03)
    points(d, 1.0, 3.3)


@w("twin_stilettos", "daggers", 2)
def _(d):  # needles with a barb
    HI(d, r=0.072, pom="ball")
    BX(d, "trim", (0.1, 0.07, 0.46), (0, 0.54, 0), 0.02)
    for s in (1, -1):
        d.add("trim", ico(0.06, 0).move(0, 0.54, 0.24 * s))
    LA(d, "blade", [(0.56, 0.1), (0.8, 0.075), (1.7, 0.03), (1.9, 0.003)], 3, turn=0.0)
    SP(d, "blade", [(1.3, 0.03), (1.24, 0.14), (1.04, 0.2)], 0.1, 0.05)
    points(d, 0.8, 1.9)


@w("hooked_karambits", "karambit", 2)
def _(d):  # a ring, a grip, a short hard hook with a flat back
    HI(d, 0.5, 0.074, pom=False)
    RG(d, 0.15, 0.06, 0.055, y=-0.65, axis="x", n=8, g="trim")
    BL(d, [(0.52, 0.12), (1.0, 0.18), (1.3, 0.1), (1.36, -0.12), (1.1, -0.6), (1.08, -0.3), (0.9, -0.1), (0.52, -0.1)], 0.05, 0.06)
    d.add("cap", ico(0.045, 0).move(0.05, 0.7, 0.02) + ico(0.045, 0).move(-0.05, 0.7, 0.02))
    d.info["oneEdge"] = True
    points(d, 0.7, 1.12, -0.1, -0.58)


@w("kunai_bandolier", "kunai", 2)
def _(d):  # one in hand, two behind it on the strap
    HI(d, r=0.066, pom=False)
    RG(d, 0.14, 0.05, 0.045, y=-0.65, axis="x", n=8)
    RB(d, S((0.5, 0.06), (0.74, 0.2), (1.6, 0.0)), [(0.56, 0, 0.06), (1.3, 0, 0.035)])
    for s in (1, -1):
        q = relief(S((0.3, 0.05), (0.5, 0.15), (1.16, 0.0)), [(0.36, 0, 0.045), (0.9, 0, 0.03)], [(0, 1)], rim=0.006)
        d.add("blade", q.rot("x", 16 * s).move(x=0.09 * s, z=0.02 * s))
    BX(d, "grip", (0.32, 0.14, 0.36), (0, 0.42, 0), 0.04)
    points(d, 0.7, 1.6)


@w("iron_sai", "sai", 2)
def _(d):  # one square bar, two bent ones
    HI(d, r=0.072, pom="block")
    LA(d, "blade", [(0.5, 0.075), (1.9, 0.045), (2.1, 0.003)], 6)
    for s in (1, -1):
        TB(d, "trim", [(0.56, 0.0), (0.56, 0.32 * s), (0.7, 0.42 * s), (1.16, 0.42 * s), (1.36, 0.5 * s)], [0.06, 0.055, 0.052, 0.042, 0.01], 5)
    BX(d, "trim", (0.15, 0.16, 0.2), (0, 0.56, 0), 0.03)
    points(d, 0.9, 2.1)


@w("farmhand_sickles", "sickles", 2)
def _(d):  # a hardware-store sickle: tang, ferrule, a deep narrow C
    d.add("wood", lathe([(-0.66, 0.1), (-0.6, 0.12), (-0.2, 0.085), (0.3, 0.1), (0.56, 0.08)], 8))
    LA(d, "trim", [(0.48, 0.09), (0.62, 0.075)], 8, wear=False)
    P = C((0.6, 0.0), (0.78, 0.22), (1.2, 0.3), (1.62, 0.06), (1.68, -0.4), (1.4, -0.8), n=2)
    BL(d, ST(P, [0.05, 0.07, 0.09, 0.1, 0.11, 0.11, 0.1, 0.09, 0.07, 0.04, 0.0]), 0.035, 0.05)
    d.info["oneEdge"] = True
    points(d, 0.9, 1.4, 0.2, -0.8)


@w("rope_dart_blade", "chainblade", 2)
def _(d):  # a dart, a long chain, a knot
    HI(d, r=0.078, pom="ring")
    d.add("trim", chain([(0, 0.54, 0), (0, 0.9, 0.12), (0, 1.4, -0.08), (0, 1.9, 0.02)], 0.17, 0.028, 3, 6))
    LA(d, "trim", [(0.48, 0.09), (0.58, 0.1), (0.64, 0.05)], 7)
    RB(d, S((1.86, 0.05), (2.0, 0.18), (2.8, 0.0)), [(1.92, 0.0, 0.06), (2.6, 0, 0.03)])
    p = FL(d, "Tassel", (0, 1.92, 0.08), sway=(12, 0, 8), period=1.8)
    for z in (0.12, 0.2):
        PL(d, "cloth", ST([(1.94, 0.06), (1.7, z + 0.08), (1.44, z)], [0.03, 0.04, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, 1.0, 2.8)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("lizard_spear", "spear", 2)
def _(d):  # a jawbone on a stick, teeth still in it
    top = PO(d, 1.75, 2.8)
    for k in range(3):
        LA(d, "trim", [(top - 0.3 + 0.12 * k - 0.05, 0.1), (top - 0.3 + 0.12 * k, 0.125), (top - 0.3 + 0.12 * k + 0.05, 0.1)], 7)
    BL(d, ST(C((top - 0.1, 0.0), (top + 0.4, 0.08), (top + 0.9, 0.02), (top + 1.3, -0.12)), [0.1, 0.13, 0.14, 0.12, 0.1, 0.07, 0.0]), 0.06, 0.05)
    for i in range(5):
        y = top + 0.14 + 0.2 * i
        SP(d, "blade", [(y, -0.06 + 0.02 * i), (y + 0.04, -0.2 + 0.02 * i), (y - 0.04, -0.3 + 0.03 * i)], 0.12, 0.08, wear=False)
    LN(d, [(top + 0.9, -0.02), (top + 1.2, -0.1)], x=0.05, w=0.03)
    points(d, top + 0.2, top + 1.3, -0.1, -0.1)


@w("harbor_trident", "trident", 2)
def _(d):  # a net fork: three straight barbed rods off one bar
    top = PO(d, 1.75, 2.8)
    LA(d, "trim", [(top - 0.16, 0.1), (top + 0.04, 0.12), (top + 0.1, 0.08)], 8)
    BX(d, "blade", (0.12, 0.12, 0.96), (0, top + 0.12, 0), 0.03)
    for z, h in ((-0.42, 0.9), (0.0, 1.1), (0.42, 0.9)):
        d.add("blade", lathe([(0.1, 0.05), (h * 0.8, 0.045)], 5).move(0, top, z))
        BL(d, [(top + h * 0.76, z - 0.04), (top + h * 0.7, z - 0.14), (top + h * 1.1, z), (top + h * 0.76, z + 0.06)], 0.04, 0.03)
    points(d, top + 0.3, top + 1.2)


@w("cadet_halberd", "halberd", 2)
def _(d):  # drill pattern: a half-round axe, a short spike, a square hammer behind
    top = PO(d, 1.75, 2.75)
    y = top - 0.12
    BL(d, [(y + 0.12, -0.08)] + A(y, -0.3, 0.44, -20, -160, 8, rz=0.42) + [(y - 0.12, -0.08)], 0.05, 0.07)
    BX(d, "trim", (0.2, 0.22, 0.34), (0, y, 0.24), 0.03)
    BX(d, "trim", (0.18, 0.4, 0.2), (0, y, 0), 0.03)
    LA(d, "blade", [(y + 0.18, 0.09), (y + 0.8, 0.003)], 4, turn=0.0)
    points(d, y, y + 0.8, -0.6, 0)


@w("harvest_scythe", "scythe", 2)
def _(d):  # a farm scythe: bent snath, two pegs, a long thin blade
    TB(d, "wood", C((-1.9, 0.12), (-0.9, 0.0), (0.2, 0.0), (1.5, 0.06), (2.7, -0.1)), [0.075] + [0.082] * 7 + [0.075], 7)
    d.add("grip", grip(1.1, 0.095, 6, 8, y0=-0.5))
    d.point("OffGrip", (0, 1.4, 0))
    for y, s in ((1.7, 1), (0.8, 1)):
        d.add("wood", lathe([(0.05, 0.05), (0.36, 0.06), (0.4, 0.04)], 6).rot("x", 90).move(0, y, 0.04))
    y = 2.68
    BL(d, ST(C((y + 0.06, 0.1), (y + 0.16, -0.5), (y + 0.02, -1.2), (y - 0.42, -1.86)), [0.09, 0.12, 0.13, 0.12, 0.1, 0.07, 0.0]), 0.04, 0.06)
    BX(d, "trim", (0.18, 0.24, 0.26), (0, y + 0.04, -0.06), 0.03)
    points(d, y, y - 0.4, -0.4, -1.84)


@w("breach_lance", "lance", 2)
def _(d):  # a door-ram: a square-shouldered steel head, strapped timber
    G = 0.52
    put_grip(d, 2, -G, G, 0.1)
    LA(d, "wood", [(-1.3, 0.12), (-0.6, 0.12), (-0.52, 0.09)], 6)
    LA(d, "trim", [(0.3, 0.4), (0.42, 0.4), (0.5, 0.22)], 6)
    LA(d, "wood", [(0.5, 0.2), (3.1, 0.13)], 6)
    for y in (0.9, 1.7, 2.5):
        LA(d, "trim", [(y - 0.08, 0.2 - 0.02 * y), (y - 0.08, 0.235 - 0.022 * y), (y + 0.08, 0.235 - 0.022 * y), (y + 0.08, 0.2 - 0.02 * y)], 6)
    LA(d, "blade", [(3.0, 0.16), (3.1, 0.26), (3.4, 0.24), (3.44, 0.12), (3.9, 0.003)], 4, turn=0.0)
    points(d, 1.0, 3.9)


@w("barbed_javelins", "javelin", 2)
def _(d):  # a harpoon's head
    d.add("wood", lathe([(-1.4, 0.05), (2.7, 0.05)], 6))
    d.add("grip", grip(1.0, 0.072, 5, 8, y0=-0.5))
    BL(d, [(2.6, 0.04), (2.54, 0.24), (2.84, 0.12), (2.76, 0.2), (3.36, 0.0), (2.9, -0.1), (2.6, -0.04)], 0.045, 0.05)
    for k in range(2):
        LA(d, "trim", [(2.46 + 0.1 * k, 0.06), (2.5 + 0.1 * k, 0.09), (2.54 + 0.1 * k, 0.06)], 6)
    d.add("trim", tube([(0, -1.4, 0), (0, -1.5, 0.08), (0, -1.6, 0.0), (0, -1.5, -0.08)], 0.02, 4, closed=True))
    points(d, 2.5, 3.36)


# ── staffs ────────────────────────────────────────────────────────────────────
@w("oak_practice_staff", "staff", 2)
def _(d):  # a pole with a knot at the top and a chip of crystal in the knot
    top = PO(d, 1.85, 2.5, 0.09, off=0.85)
    d.add("wood", ico(0.24, 1).scale(1, 1.3, 1).move(y=top + 0.16), tone=1.0)
    d.add("wood", tube([(0, top + 0.3, 0.06), (0, top + 0.5, 0.16), (0, top + 0.62, 0.1)], [0.1, 0.07, 0.02], 5))
    d.add("glow", gem(0.17, 0.3, 0.17, 5).rot("z", -40).move(0.16, top + 0.2, 0) + gem(0.17, 0.3, 0.17, 5).rot("z", 40).move(-0.16, top + 0.2, 0))
    LA(d, "trim", [(top - 0.16, 0.1), (top - 0.1, 0.13), (top - 0.04, 0.1)], 8)
    d.point("Star", (0, top + 0.2, 0)).point("Core", (0, top + 0.2, 0)).point("Tip", (0, top + 0.6, 0))


@w("willow_rod", "rod", 2)
def _(d):  # a switch looped back on itself, leaves trailing
    d.col("leaf", (122, 160, 96))
    d.soft.add("leaf")
    top = PO(d, 1.8, 2.0, 0.075, off=0.85)
    L_ = [(top - 0.06, 0.0), (top + 0.3, 0.26), (top + 0.76, 0.24), (top + 0.94, -0.04), (top + 0.7, -0.28), (top + 0.34, -0.2), (top + 0.2, 0.02)]
    TB(d, "blade", C(*L_), [0.08, 0.078, 0.074, 0.07, 0.066, 0.062, 0.058, 0.054, 0.05, 0.044, 0.038, 0.03, 0.02], 6)
    p = FL(d, "Tassel", (0, top + 0.84, 0.1), sway=(9, 0, 6), period=2.6)
    for z, L in ((0.16, 0.8), (0.3, 0.6), (-0.16, 0.66)):
        y = top + 0.86 - abs(z) * 0.4
        d.add("blade", tube([(0, y, z), (0.02, y - L * 0.5, z * 1.7), (0, y - L, z * 1.8)], [0.018, 0.014, 0.006], 3), pivot=p)
        for k in range(3):
            yy = y - L * (0.3 + 0.3 * k)
            d.add("leaf", FP(S((-0.18, 0.0), (-0.08, 0.035), (0.02, 0.0)), 0.01, 0.01, 0.005).rot("x", 20 if k % 2 else -20).move(0, yy, z * 1.7), pivot=p)
    d.add("glow", ico(0.09, 0).move(y=top + 0.56))
    d.point("Star", (0, top + 0.56, 0)).point("Core", (0, top + 0.56, 0)).point("Tip", (0, top + 0.95, 0))


@w("pilgrim_crescent", "crescent", 2)
def _(d):  # a silver moon on a peg, a gourd and a bell tied under it
    top = PO(d, 1.85, 2.4, off=0.85)
    LA(d, "trim", [(top - 0.1, 0.1), (top, 0.12), (top + 0.1, 0.06)], 8)
    c = top + 0.42
    BL(d, ST([(c - 0.34 * math.cos(math.radians(a)), 0.36 * math.sin(math.radians(a))) for a in range(-120, 121, 24)], [0, 0.05, 0.08, 0.1, 0.11, 0.12, 0.11, 0.1, 0.08, 0.05, 0.0]), 0.05, 0.04)
    d.add("glow", ico(0.08, 0).move(y=c))
    p = FL(d, "Tassel", (0, top - 0.2, 0.1), sway=(12, 0, 8), period=2)
    d.add("wood", tube([(0, top - 0.1, 0.08), (0, top - 0.3, 0.18)], 0.014, 3), pivot=p)
    d.add("grip", lathe([(-0.42, 0.04), (-0.34, 0.12), (-0.22, 0.12), (-0.14, 0.05), (-0.08, 0.075), (0.0, 0.03)], 7).move(0, top - 0.28, 0.18), pivot=p, tone=1.3)
    d.point("Star", (0, c, 0)).point("Core", (0, c, 0)).point("Tip", (0, c + 0.4, 0))


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("hob_axe", "axe", 2)
def _(d):  # two scrap plates bound to a branch
    HI(d, 0.52, 0.09, pom="block")
    TB(d, "wood", [(0.48, 0), (0.9, 0.05), (1.4, -0.02), (1.96, 0.04)], [0.09, 0.09, 0.085, 0.06], 6)
    y = 1.5
    BL(d, Q([(0.3, -0.04), (0.46, -0.5), (0.2, -0.74), (-0.3, -0.7), (-0.5, -0.36), (-0.24, -0.04)], y), 0.07, 0.08, 0.02)
    BL(d, Q([(0.24, 0.04), (0.34, 0.4), (0.1, 0.62), (-0.2, 0.5), (-0.44, 0.52), (-0.2, 0.04)], y), 0.06, 0.08, 0.02)
    for k in range(3):
        BX(d, "trim", (0.24, 0.08, 0.26), (0, y - 0.2 + 0.2 * k, 0), 0.02, rot=(("x", 16 - 16 * k),))
    points(d, y - 0.3, y + 0.4, -0.65, -0.6)


@w("hatchet_pair", "axes", 2)
def _(d):  # hardware store: flared bit, flat poll, curved handle with a swell
    d.add("wood", tube([(0, a, b) for a, b in C((-0.62, -0.06), (-0.3, 0.02), (0.2, 0.0), (0.8, 0.03), (1.42, 0.0))], [0.11, 0.1, 0.085, 0.085, 0.09, 0.085, 0.08, 0.075, 0.07], 7))
    put_grip(d, 2, -0.4, 0.4, 0.1)
    y = 1.22
    BL(d, Q([(0.16, 0.24), (0.16, -0.14), (0.3, -0.44), (-0.4, -0.5), (-0.14, -0.14), (-0.14, 0.24)], y), 0.075, 0.08, 0.01)
    BX(d, "trim", (0.12, 0.08, 0.14), (0, y + 0.2, 0.02), 0.02)
    points(d, y - 0.2, y + 0.2, -0.46, -0.44)


@w("camp_hatchets", "throwingaxes", 2)
def _(d):  # one piece of steel, skeletonised, cord round the handle
    PL(d, "blade", [(-0.7, -0.08), (-0.7, 0.1), (0.9, 0.06), (1.1, 0.18), (1.36, 0.16), (1.34, -0.1), (1.5, -0.46), (0.84, -0.5), (0.98, -0.12), (0.8, -0.07)], 0.03, 0.045, 0.02, [NG(6, 0.08, 1.16, -0.18), NG(6, 0.045, -0.58, 0.0)], wear=wearing(2))
    put_grip(d, 2, -0.46, 0.46, 0.095)
    points(d, 0.9, 1.4, -0.45, -0.45)


@w("logger_greataxe", "greataxe", 2)
def _(d):  # a felling axe: one big wedge, a long pale haft with a fawn's foot
    TB(d, "wood", C((-1.3, -0.1), (-1.0, 0.02), (0.0, 0.0), (1.4, 0.03), (2.4, 0.0)), [0.14, 0.12, 0.1, 0.1, 0.1, 0.1, 0.095, 0.09, 0.085], 7)
    d.add("grip", grip(1.4, 0.112, 7, 8, y0=-0.95))
    d.point("OffGrip", (0, -0.6, 0))
    y = 2.12
    BL(d, Q([(0.22, 0.36), (0.22, -0.16), (0.5, -0.72), (0.44, -0.86), (-0.5, -0.92), (-0.56, -0.78), (-0.2, -0.16), (-0.22, 0.36)], y), 0.13, 0.1, 0.015)
    LN(d, [(y + 0.36, -0.74), (y - 0.42, -0.78)], x=0.1, w=0.03, g="trim")
    points(d, y - 0.4, y + 0.4, -0.88, -0.84)


@w("quarry_pick", "warpick", 2)
def _(d):  # a mattock cut short: point one way, adze the other
    HA(d, 1.6, 0.085)
    y = 1.46
    d.add("blade", horn([(0, y, 0.02), (0, y + 0.03, -0.5), (0, y - 0.16, -1.0)], [0.2, 0.16, 0.004], [0.2, 0.15, 0.004]), wear=wearing(2))
    BL(d, [(y - 0.08, 0.02), (y + 0.1, 0.02), (y + 0.12, 0.5), (y - 0.02, 0.86), (y - 0.08, 0.86), (y - 0.02, 0.48)], 0.13, 0.04, 0.06)
    BX(d, "blade", (0.24, 0.26, 0.24), (0, y, 0), 0.05)
    points(d, y, y - 0.16, -0.4, -0.98)


@w("builders_hammer", "hammer", 2)
def _(d):  # a claw hammer the size of a person
    shaft(d, 2, -1.1, 1.8, 0.095, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.74
    LA(d, "blade", [(0.0, 0.2), (0.36, 0.16), (0.42, 0.26), (0.62, 0.26)], 8, at=(0, y, 0), rot=(("x", -90),))
    BX(d, "blade", (0.36, 0.4, 0.34), (0, y, 0.04), 0.07)
    for s in (1, -1):
        d.add("blade", horn([(0.1 * s, y + 0.06, 0.16), (0.12 * s, y + 0.08, 0.5), (0.15 * s, y - 0.18, 0.84)], [0.24, 0.18, 0.02], [0.14, 0.12, 0.04]), wear=wearing(2))
    d.point("StrikeFace", (0, y, -0.64)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.5, -0.62)


@w("sledge_warhammer", "warhammer", 2)
def _(d):  # a demolition sledge, a tent-peg of a spike welded on the back
    y1 = 2.2
    shaft(d, 2, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.14
    LA(d, "blade", [(-0.3, 0.24), (-0.24, 0.28), (0.6, 0.28), (0.68, 0.23)], 8, at=(0, y, 0), rot=(("x", -90),))
    LA(d, "trim", [(0.28, 0.15), (0.34, 0.13), (0.95, 0.004)], 4, at=(0, y, 0), rot=(("x", 90),))
    BX(d, "trim", (0.62, 0.12, 0.2), (0, y + 0.02, 0), 0.03)
    d.point("StrikeFace", (0, y, -0.68)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.6, -0.68)


@w("patrol_flanged_mace", "mace", 2)
def _(d):  # six plain fins
    HA(d, 1.3, 0.078)
    y = 1.66
    q = FP([(-0.32, 0.04), (-0.1, 0.26), (0.12, 0.28), (0.32, 0.06)], 0.045, 0.02, 0.025).rot("y", 90)
    RD(d, "blade", q.move(y=y), 6)
    LA(d, "blade", [(1.24, 0.08), (1.34, 0.13), (1.96, 0.12), (2.1, 0.03)], 6)
    points(d, y - 0.4, y + 0.4, -0.26, -0.2)
    d.point("StrikeFace", (0, y, -0.3))


@w("oak_war_club", "warclub", 2)
def _(d):  # a table leg with hoops
    HI(d, 0.52, 0.1, pom="ball")
    d.add("blade", lathe([(0.5, 0.11), (0.7, 0.16), (1.1, 0.15), (1.8, 0.27), (2.2, 0.31), (2.36, 0.24)], 9))
    for y, r in ((1.34, 0.2), (1.76, 0.265), (2.14, 0.31)):
        LA(d, "trim", [(y - 0.06, r), (y - 0.05, r + 0.03), (y + 0.05, r + 0.04), (y + 0.06, r)], 9)
    points(d, 1.2, 2.36)


# ── lashes, fists, shields ────────────────────────────────────────────────────
@w("hunting_whip", "whip", 2)
def _(d):  # braided hide in one tidy coil, a tuft at the end
    HI(d, r=0.088, pom="ball")
    p = FL(d, "Coil", (0, 0.7, 0), sway=(8, 0, 6), period=2.6, level=(0, 0, -1))
    pts = [(0, 0.5, 0), (0, 0.74, -0.04), (0.0, 0.92, -0.2)]
    for i in range(31):
        a = math.radians(70 + 30 * i)
        q = 0.36 + 0.02 * math.sin(i)
        pts.append((0.055 * (i / 12 - 1.2), 0.86 + q * math.cos(a), -0.62 + q * math.sin(a)))
    pts += [(0.07, 0.6, -1.02), (0.03, 0.4, -1.2)]
    n = len(pts)
    d.add("blade", tube(pts, [0.06 - 0.03 * i / n for i in range(n)], 5), pivot=p)
    d.add("trim", FP([(0.44, -1.16), (0.36, -1.12), (0.16, -1.3), (0.22, -1.4), (0.4, -1.26)], 0.02, 0.01, 0.01), pivot=p)
    points(d, 0.6, 0.9, 0, -1.3)


@w("field_kusarigama", "kusarigama", 2)
def _(d):  # a wooden sickle with a peg, a chain, a plumb-bob
    HI(d, r=0.078, pom="ball")
    d.add("wood", lathe([(0.48, 0.07), (1.06, 0.066)], 7))
    BL(d, ST(C((1.0, 0.08), (1.04, -0.36), (0.88, -0.78), (0.52, -1.02)), [0.07, 0.1, 0.11, 0.1, 0.08, 0.05, 0.0]), 0.04, 0.05)
    BX(d, "trim", (0.16, 0.14, 0.2), (0, 1.0, 0.0), 0.02)
    p = FL(d, "Weight", (0, 0, 0), "L", sway=(8, 0, 6), period=2.4, level=(0, -1, 0))
    d.add("trim", chain([(0, -0.1 - 0.34 + 0.34 * math.cos(a), 0.26 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]], 0.17, 0.022, 3, 6) + chain([(0.05, -0.1, 0.1), (0.06, -0.92, 0.14)], 0.17, 0.022, 3, 6), "L", p)
    d.add("blade", lathe([(-1.3, 0.004), (-1.12, 0.12), (-0.98, 0.12), (-0.92, 0.04)], 6).move(0.06, 0, 0.14), "L", p, wear=wearing(2))
    d.info["oneEdge"] = True
    points(d, 0.9, 0.52, -0.2, -1.0)


@w("iron_knuckles", "gauntlets", 2)
def _(d):  # a leather glove with one iron bar across four rings
    q = 0.585
    d.add("grip", shell(-0.14, 0.5, q - 0.03, q))
    d.add("grip", shell(0.44, 0.56, q + 0.01, q + 0.03), tone=0.7)
    BX(d, "blade", (0.26, 0.24, 1.14), (q - 0.02, -0.04, 0), 0.05)
    for i in range(4):
        z = (i - 1.5) * 0.28
        d.add("blade", ico(0.13, 0).move(q + 0.12, -0.06, z), wear=0.011)
        d.add("grip", box(0.5, 0.26, 0.24, 0.05).move(0.2, -0.16, z))
    BK(d, "trim", [(0.4, -0.2), (0.4, 0.2), (0.16, 0.24), (0.16, -0.24)], q, 0.03, 0.02, 0.015)
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.1, 0)).point("Tip", (q, -0.3, 0)).point("EdgeTip", (q, -0.2, 0.4)).point("EdgeBase", (q, -0.2, -0.4))


@w("copper_rune_gauntlet", "runegauntlet", 2)
def _(d):  # wire bent into runes, tacked on leather
    q = 0.585
    d.add("grip", shell(-0.2, 0.66, q - 0.03, q))
    for y in (0.62, 0.1):
        d.add("trim", tube([(a * (q + 0.02), y, b * (q + 0.02)) for a, b in ((1, -0.76), (1, 0.76), (0.76, 1), (-0.76, 1), (-1, 0.76), (-1, -0.76), (-0.76, -1), (0.76, -1))], 0.03, 4, closed=True))
    for a in (0, 90, 270):
        g = tube([(q + 0.03, 0.54, -0.2), (q + 0.03, 0.36, 0.0), (q + 0.03, 0.54, 0.2)], 0.024, 4) + tube([(q + 0.03, 0.54, 0.0), (q + 0.03, 0.18, 0.0)], 0.024, 4)
        d.add("blade", g.rot("y", a))
    d.add("glow", ico(0.07, 0).move(q + 0.04, 0.36, 0))
    for i in range(4):
        d.add("grip", box(0.56, 0.3, 0.24, 0.05).move(0.28, -0.16, (i - 1.5) * 0.28))
        d.add("blade", box(0.1, 0.12, 0.2, 0.02).move(q + 0.02, -0.1, (i - 1.5) * 0.28))
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.1, 0)).point("Tip", (q, -0.3, 0)).point("EdgeTip", (q, -0.2, 0.4)).point("EdgeBase", (q, -0.2, -0.4))


@w("catclaw_gloves", "claws", 2)
def _(d):  # a strap, a plate, three little hooks
    q = 0.58
    d.add("grip", shell(-0.12, 0.42, q - 0.03, q - 0.01))
    for y in (0.34, 0.06):
        d.add("trim", shell(y - 0.04, y + 0.04, q, q))
    BX(d, "blade", (0.08, 0.4, 0.8), (q + 0.02, 0.06, 0), 0.03)
    for z in (-0.26, 0, 0.26):
        d.add("blade", horn([(q + 0.04, -0.02, z), (q + 0.24, -0.14, z), (q + 0.18, -0.46, z), (q - 0.02, -0.58, z)], [0.1, 0.1, 0.08, 0.004], [0.08, 0.08, 0.06, 0.004]), wear=wearing(2))
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.2, 0)).point("Tip", (q, -0.56, 0)).point("EdgeTip", (q, -0.5, 0.3)).point("EdgeBase", (q, -0.5, -0.3))


@w("wolf_katars", "katar", 2)
def _(d):  # one curved fang in an iron frame
    q = 0.56
    for z in (-1, 1):
        d.add("trim", box(0.1, 0.76, 0.07, 0.02).move(0, 0.24, z * (q + 0.03)))
    BX(d, "trim", (0.2, 0.12, q * 2 + 0.16), (0, -0.12, 0), 0.03)
    d.add("grip", shell(0.3, 0.44, q, q))
    d.add("blade", horn([(0, -0.12, 0.02), (0, -0.6, -0.08), (0, -1.0, -0.02), (0, -1.4, 0.18)], [0.5, 0.42, 0.26, 0.004], [0.24, 0.22, 0.14, 0.004]), wear=wearing(2))
    for s in (1, -1):
        SP(d, "blade", [(-0.14, 0.42 * s), (-0.36, 0.5 * s), (-0.6, 0.42 * s)], 0.17, 0.13)
    d.info["mirror"] = True
    d.point("KnuckleR", (0, -0.4, 0)).point("Tip", (0, -1.4, 0.16)).point("EdgeTip", (0, -1.36, 0.16)).point("EdgeBase", (0, -0.4, 0))


@w("riot_tonfas", "tonfa", 2)
def _(d):  # a police tonfa with a machete let into it
    y1 = 1.8
    LA(d, "wood", [(-0.95, 0.09), (-0.9, 0.11), (y1 - 0.04, 0.11), (y1, 0.08)], 8)
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", ico(0.13, 1).move(-1.0, 0, 0))
    BL(d, [(-0.6, -0.06), (-0.5, -0.24), (1.5, -0.32), (2.2, -0.12), (1.9, -0.02)], 0.04, 0.05)
    for y in (-0.4, 0.4, 1.2):
        LA(d, "trim", [(y - 0.06, 0.12), (y + 0.06, 0.12)], 8, wear=False)
    d.info["mirror"], d.info["oneEdge"], d.info["carry"], d.info["flat"] = True, True, "hips", "z"
    points(d, -0.4, 2.2, -0.25, -0.1)
    d.point("KnuckleR", (0, y1, 0))


@w("gatewatch_kite", "shield", 2)
def _(d):  # a long teardrop, quartered, a silver bar down it
    F.arming(d, 2, "sword")
    o = [(1.24, 0.0), (1.12, 0.4), (0.8, 0.66), (0.3, 0.68), (-0.5, 0.44), (-1.6, 0.0)]
    full = o + [(y, -z) for y, z in o[::-1] if z > 1e-6]
    SH(d, full, 0.08, 0.06, 0.05)
    RIM(d, full, 0.11, 0.05, 0.07)
    SF(d, "trim", [(1.06, -0.07), (1.06, 0.07), (-1.3, 0.05), (-1.3, -0.05)], 0.08, 0.04, 0.02, 0.02)
    SF(d, "trim", [(0.52, -0.6), (0.52, 0.6), (0.4, 0.6), (0.4, -0.6)][::-1], 0.08, 0.04, 0.02, 0.02)
    SF(d, "trim", NG(4, 0.2, 0.46, 0), 0.1, 0.07, 0.03, 0.04)
    BEND(d)


@w("riveted_buckler", "buckler", 2)
def _(d):  # twelve rivets
    F.arming(d, 2, "sword")
    SH(d, NG(16, 0.82), 0.07, 0.1, 0.03, curve=0.1)
    d.add("trim", lathe([(0, 0.34), (0.1, 0.3), (0.2, 0.14)], 10).rot("z", -90).move(x=0.06), "L", wear=0.011)
    for i in range(12):
        d.add("trim", ico(0.05, 0).move(0.07, 0.66, 0).rot("x", 30 * i), "L")
    BEND(d)


@w("cordon_pavise", "towershield", 2)
def _(d):  # a police barricade: chevrons, a letterbox to look through
    F.arming(d, 2, "baton")
    o = [(1.5, -0.86), (1.6, -0.76), (1.6, 0.76), (1.5, 0.86), (-1.4, 0.86), (-1.5, 0.76), (-1.5, -0.76), (-1.4, -0.86)]
    slot = [(1.12, -0.46), (1.12, 0.46), (0.92, 0.46), (0.92, -0.46)]
    SH(d, o, 0.09, 0.05, 0.05, holes=[slot], curve=0.14)
    for i in range(4):
        z = -0.76 + 0.44 * i
        SF(d, "trim", [(-0.2, z), (-0.2, z + 0.2), (0.24, z + 0.34), (0.24, z + 0.14)][::-1], 0.085, 0.02, 0.01, 0.012, wear=False)
    for y in (0.44, -0.4, -1.2):
        d.add("dark", box(0.06, 0.07, 1.6, 0.01).move(x=0.09, y=y), "L")
    BEND(d)


@w("patrol_armshield", "spikeshield", 2)
def _(d):  # a riot plate the length of the arm, one spike in the middle
    o = [(0.9, -0.36), (1.0, 0.0), (0.9, 0.36), (-0.8, 0.44), (-0.94, 0.0), (-0.8, -0.44)]
    SH(d, o, 0.09, 0.06, 0.05, curve=0.24)
    d.add("trim", lathe([(0.0, 0.2), (0.06, 0.2), (0.12, 0.12), (0.56, 0.004)], 6).rot("z", -90).move(x=0.08), "L", wear=0.012)
    for y in (0.6, -0.54):
        d.add("trim", box(0.05, 0.14, 0.76, 0.02).move(x=0.09, y=y), "L")
    fist_shell(d, 2, "R", 0.0)
    BEND(d)
    d.point("KnuckleR", (0.4, -0.3, 0), "R")
    points(d, -0.25, -0.25, -0.45, 0.45)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("steel_ring_chakrams", "chakram", 2)
def _(d):  # a flat ring, saw-cut at the quarters
    y, r = 1.0, 0.54
    o = []
    for i in range(16):
        a = 22.5 * i
        o.append((y + r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
        if i % 4 == 2:
            o += [(y + r * 0.86 * math.cos(math.radians(a + 6)), r * 0.86 * math.sin(math.radians(a + 6))), (y + r * math.cos(math.radians(a + 13)), r * math.sin(math.radians(a + 13)))]
    BL(d, o, 0.035, 0.04, holes=[NG(14, r * 0.74, y, 0)], hb=0.02)
    d.add("grip", box(0.12, 0.16, 0.5, 0.05).move(y=y - r * 0.86) + box(0.1, 0.44, 0.16, 0.04).move(y=0.24))
    points(d, 0.6, y + r)


@w("rope_bolas", "bolas", 2)
def _(d):  # river stones netted in cord
    HI(d, 0.3, 0.085, pom=False)
    rng = random.Random(2)
    for i, (a, L) in enumerate(((20, 0.96), (140, 1.24), (260, 1.46))):
        p = FL(d, "Ball%d" % i if i else "Ball", (0, 0.28, 0), sway=(7 + 2 * i, 0, 9 - 2 * i), period=2.2 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.15 * math.cos(math.radians(a)), 0.15 * math.sin(math.radians(a))
        d.add("grip", tube([(0, 0.26, 0), (x * 0.5, L * 0.6, z * 0.5), (x, L, z)], 0.022, 4), pivot=p)
        b = ico(0.15, 1)
        k = [rng.uniform(0.85, 1.15) for _ in range(3)]
        d.add("blade", Geo([[q[0] * k[0], q[1] * k[1], q[2] * k[2]] for q in b.v], b.f).move(x, L + 0.13, z), pivot=p)
        d.add("trim", hoop(0.16, 0.03, 0.02, 8, axis="x").move(x, L + 0.13, z) + hoop(0.16, 0.03, 0.02, 8, axis="z").move(x, L + 0.13, z), pivot=p)
    points(d, 0.4, 1.6)


@w("leather_sling", "sling", 2)
def _(d):  # a strap and one round stone
    HI(d, 0.26, 0.082, pom=False)
    p = FL(d, "Cradle", (0, 0.24, 0), sway=(11, 0, 6), period=2.4, level=(0, 1, 0))
    L = 1.1
    for s in (1, -1):
        d.add("blade", FP([(0.22, -0.025), (0.22, 0.025), (L, 0.05), (L, -0.05)], 0.014, 0.01, 0.01).rot("x", 7 * s), pivot=p)
    d.add("blade", FP([(L - 0.06, -0.18), (L + 0.08, -0.17), (L + 0.16, 0.0), (L + 0.08, 0.17), (L - 0.06, 0.18), (L + 0.02, 0.0)], 0.12, 0.03, 0.1), pivot=p)
    d.add("dark", ico(0.13, 1).move(y=L), pivot=p)
    points(d, 0.4, L + 0.16)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("sentry_longbow", "longbow", 2)
def _(d):  # laminated, straight-limbed, tips kinked forward
    H, zs = 2.3, 0.58
    LIMB(d, [(0.24, 0.0), (0.9, 0.02), (1.7, 0.2), (2.16, 0.52), (H + 0.1, 0.46)], [0.17, 0.15, 0.13, 0.1, 0.08], 0.13)
    for y, z in ((0.5, 0.01), (1.7, 0.2)):
        BOTH(d, "trim", box(0.16, 0.09, 0.2, 0.02).move(y=y, z=z))
    BOW(d, H - 0.12, zs)


@w("range_compound", "compound", 2)
def _(d):  # shop-bought: a plain cast riser, two cams, a sight pin
    H, zs = 1.5, 0.46
    o = [(0.0, 0.1), (0.3, 0.13), (0.7, 0.0), (0.92, -0.16), (0.9, -0.3), (0.56, -0.2), (0.3, -0.08), (0.0, -0.1)]
    full = o + [(-y, z) for y, z in reversed(o) if y > 0]
    BL(d, full, 0.08, 0.03, 0.05)
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    LIMB(d, [(0.84, -0.22), (1.2, -0.08), (H, 0.2)], [0.1, 0.09, 0.07], 0.16, "wood", wear=False)
    for s in (1, -1):
        d.add("trim", hoop(0.16, 0.07, 0.05, 10, axis="x").move(0, H * s, 0.26) + box(0.05, 0.05, 0.3, 0.01).move(0, H * s, 0.26))
    d.add("dark", lathe([(-H, 0.01), (H, 0.01)], 4).move(x=0.05, z=0.12) + lathe([(-H, 0.01), (H, 0.01)], 4).move(x=-0.05, z=0.12))
    d.add("trim", box(0.03, 0.24, 0.05, 0.01).move(0.11, 0.4, 0.0))
    F.bow_string(d, H - 0.04, zs)
    F.arrow(d, 2, zs, 1.6)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.4)).point("Core", (0, 0, 0))


@w("hand_crossbow", "crossbow", 2)
def _(d):  # a pistol grip and a short steel bow
    XB(d, 0.72, stock=False, prod=([(0.0, 0.8), (0.34, 0.86), (0.62, 0.68)], [0.14, 0.12, 0.05], 0.1))
    BX(d, "trim", (0.2, 0.24, 0.22), (0, 0.7, 0.02), 0.03)
    BX(d, "wood", (0.17, 0.2, 0.3), (0, -0.5, -0.1), 0.05)
    RG(d, 0.1, 0.03, 0.03, y=1.0, axis="z", n=8, g="cap")


@w("windlass_arbalest", "arbalest", 2)
def _(d):  # a plain heavy stock with a winder on the butt and a foot-stirrup
    XB(d, 1.4, prod=([(0.0, 1.54), (0.6, 1.62), (1.24, 1.12)], [0.24, 0.21, 0.08], 0.17))
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    RG(d, 0.24, 0.05, 0.05, y=1.86, axis="z", n=10, g="trim")
    BX(d, "trim", (0.28, 0.2, 0.34), (0, -1.2, 0.0), 0.03)
    for s in (1, -1):
        d.add("trim", tube([(0.14 * s, -1.2, 0.0), (0.34 * s, -1.2, 0.0), (0.34 * s, -1.0, 0.0)], 0.03, 5) + ico(0.06, 0).move(0.34 * s, -0.94, 0))
        d.add("dark", tube([(0.07 * s, -1.1, 0.14), (0.07 * s, 0.7, 0.14)], 0.012, 3))
    d.point("OffGrip", (0, 1.0, 0))


# ── magic ─────────────────────────────────────────────────────────────────────
@w("jade_scepter", "scepter", 2)
def _(d):  # a cloud-headed ruyi in green stone
    HI(d, 0.52, 0.082, pom="ball")
    TB(d, "blade", C((0.48, 0.0), (0.8, 0.08), (1.2, 0.02)), [0.09, 0.09, 0.09, 0.09, 0.09], 7)
    y = 1.4
    BL(d, [(y - 0.24, 0.0), (y - 0.16, 0.22), (y - 0.24, 0.4), (y - 0.04, 0.52), (y + 0.16, 0.4), (y + 0.2, 0.2), (y + 0.38, 0.0), (y + 0.2, -0.2), (y + 0.16, -0.4), (y - 0.04, -0.52), (y - 0.24, -0.4), (y - 0.16, -0.22)], 0.1, 0.07, 0.05)
    GM(d, y + 0.04, 0, 0.12, 0.09, 1.0)
    LA(d, "trim", [(1.06, 0.09), (1.12, 0.13), (1.18, 0.1)], 8)
    d.point("Star", (0, y, 0)).point("Core", (0, y, 0))
    points(d, 1.0, y + 0.38)


@w("paper_warfan", "warfan", 2)
def _(d):  # one round uchiwa: paper over a bamboo splay
    HI(d, 0.46, 0.074, pom=False)
    y = 1.2
    PL(d, "blade", [(0.56, -0.2), (0.76, -0.52), (y, -0.68), (y + 0.42, -0.5), (y + 0.6, 0.0), (y + 0.42, 0.5), (y, 0.68), (0.76, 0.52), (0.56, 0.2)], 0.03, 0.022, 0.018, wear=False)
    for a in range(-60, 61, 20):
        L = 1.16 * (1 - abs(a) / 220)
        d.add("grip", FP([(0.0, -0.014), (L, -0.012), (L, 0.012), (0.0, 0.014)], 0.03, 0.005, 0.026).rot("x", a).move(y=0.52))
    PL(d, "trim", NG(12, 0.2, y + 0.1, 0.1), 0.02, 0.03, 0.026, wear=False)
    PL(d, "wood", [(0.44, -0.3), (0.54, -0.32), (0.54, 0.32), (0.44, 0.3)], 0.02, 0.05, 0.03, wear=False)
    points(d, 0.9, 1.8, -0.6, 0)


@w("focus_orb", "orb", 2)
def _(d):  # a ball on three claws
    p = FL(d, "Core", (0, 0, 0), spin=(0, 14, 0), bob=0.05, period=3.6)
    d.add("glow", ico(0.36, 1).paint(lambda c, n, t: 1.0 if n[1] > 0.3 else 0.84 if n[1] > -0.3 else 0.66), pivot=p)
    RD(d, "trim", HN([(0.04, -0.52), (0.26, -0.42), (0.44, -0.12), (0.4, 0.1)], 0.1, 0.07), 3)
    LA(d, "trim", [(-0.66, 0.02), (-0.56, 0.1), (-0.5, 0.06)], 8)
    d.point("Tip", (0, 0.36, 0)).point("RingPivot", (0, 0, 0))


@w("glass_twin_orbs", "twinorbs", 2)
def _(d):  # two bubbles touching
    p = FL(d, "Core", (0, 0, 0), spin=(0, 30, 0), bob=0.04, period=3)
    d.add("glow", ico(0.2, 1).move(-0.12, 0, 0), pivot=p, tone=0.95)
    d.add("blade", ico(0.15, 1).move(0.22, 0.05, 0), pivot=p)
    RG(d, 0.1, 0.05, 0.035, x=0.06, y=0.02, axis="y", n=8, pivot=p, tilt=(("z", 90),))
    LA(d, "trim", [(-0.44, 0.02), (-0.36, 0.13), (-0.3, 0.15), (-0.28, 0.1)], 8)
    d.point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.22, 0))


@w("brass_hourglass", "hourglass", 2)
def _(d):  # a desk timer: round ends, turned pillars
    p = FL(d, "Core", (0, 0, 0), sway=(0, 12, 0), bob=0.03, period=5)
    for y in (0.5, -0.5):
        LA(d, "trim", [(y - 0.06, 0.38), (y - 0.04, 0.42), (y + 0.04, 0.42), (y + 0.06, 0.38)], 12, pivot=p)
    d.add("blade", lathe([(-0.44, 0.24), (-0.3, 0.26), (-0.03, 0.04), (0.03, 0.04), (0.3, 0.26), (0.44, 0.24)], 9), pivot=p)
    d.add("glow", lathe([(-0.42, 0.25), (-0.26, 0.2), (-0.16, 0.02)], 9).scale(1.05, 1, 1.05), pivot=p)
    for a in (30, 150, 270):
        LAq = lathe([(-0.44, 0.03), (-0.1, 0.03), (0.0, 0.06), (0.1, 0.03), (0.44, 0.03)], 5).move(0.34, 0, 0).rot("y", a)
        d.add("trim", LAq, pivot=p)
    d.point("Tip", (0, 0.5, 0))


@w("field_spellbook", "codex", 2)
def _(d):  # open, dog-eared, notes sticking out
    open_book(d, 0.7, 0.9, 0.08, gl=False, leaves=2)
    for s in (1, -1):
        turn = lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.04)
        d.add("trim", turn(FP([(0.44, 0.52), (0.46, 0.72), (0.26, 0.72)], 0.045, 0.01, 0.03)))
        d.add("paper", turn(FP([(0.4, 0.2 + 0.1 * s), (0.62, 0.22 + 0.1 * s), (0.6, 0.38 + 0.1 * s), (0.4, 0.36 + 0.1 * s)], 0.012, 0.005, 0.01).move(x=-0.06)))
        d.add("glow", turn(FP(NG(4, 0.1, 0.0, 0.36), 0.045, 0.02, 0.03)))
    PL(d, "trim", [(-0.44, -0.03), (-0.72, -0.05), (-0.66, 0.0), (-0.72, 0.05), (-0.44, 0.03)], 0.01, 0.012, 0.008, wear=False)


@w("students_grimoire", "tome", 2)
def _(d):  # a ring binder of a book: elastic strap, tabs, a pencil down the spine
    W, H, D = 0.7, 1.16, 0.26
    x = BOOK(d, W, H, D)
    BX(d, "trim", (D + 0.1, H + 0.02, 0.07), (0, 0, 0.26), 0.01)
    for i, y in enumerate((0.34, 0.12, -0.1)):
        d.add("glow" if i == 0 else "trim", box(D * 0.5, 0.14, 0.1, 0.01).move(0, y, W / 2 + 0.03))
    FX(d, "paper", [(0.36, -0.28), (0.36, 0.12), (0.14, 0.12), (0.14, -0.28)], x, 0.012, 0.01, 0.01)
    LN(d, [(0.29, -0.2), (0.29, 0.04)], [(0.21, -0.2), (0.21, -0.02)], x=x + 0.012, w=0.02, g="dark")
    d.add("wood", lathe([(-0.42, 0.035), (0.5, 0.035), (0.64, 0.004)], 6).move(0, 0, -W / 2 - 0.05), tone=1.6)


@w("slate_tablet", "tablet", 2)
def _(d):  # roofing slate with a snapped corner
    d.info["view"] = "face"
    BL(d, [(0.7, -0.44), (0.72, 0.16), (0.5, 0.26), (0.44, 0.46), (-0.66, 0.48), (-0.7, -0.4), (-0.6, -0.5)], 0.06, 0.04, 0.03)
    LN(d, [(0.4, -0.2), (-0.1, -0.2), (0.14, 0.06), (-0.1, 0.24), (-0.5, 0.24)], [(0.3, 0.1), (0.1, 0.3)], [(-0.3, -0.24), (-0.5, -0.06)], x=0.06, w=0.04)
    d.add("trim", hoop(0.08, 0.04, 0.03, 8, axis="x").move(0, 0.74, -0.2))
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.7, 0))


@w("silvered_hand_mirror", "mirror", 2)
def _(d):  # an oval on a turned handle
    d.info["view"] = "face"
    PL(d, "trim", NG(18, 0.6, 0.1, 0, 0, 0.44), 0.04, 0.06, 0.03, [NG(18, 0.5, 0.1, 0, 0, 0.35)])
    d.add("glow", plate(NG(16, 0.51, 0.1, 0, 0, 0.36), 0.06, 0.03, 0.02), tone=0.8)
    LA(d, "trim", [(-1.44, 0.03), (-1.36, 0.1), (-1.28, 0.05), (-0.9, 0.08), (-0.6, 0.05), (-0.48, 0.1)], 8)
    d.add("grip", lathe([(-1.2, 0.075), (-0.74, 0.085)], 8))
    PL(d, "trim", [(0.68, -0.12), (0.8, 0.0), (0.68, 0.12), (0.62, 0.0)], 0.02, 0.05, 0.03)
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.7, 0))


@w("brass_sun_disc", "sundisc", 2)
def _(d):  # a dish on a stick
    d.info["view"] = "face"
    PL(d, "blade", NG(16, 0.56, 0.16, 0), 0.12, 0.06, 0.03)
    for i in range(8):
        d.add("trim", FP(S((0.56, 0.09), (0.74, 0.0)), 0.03, 0.03, 0.02).rot("x", 45 * i + 22).move(y=0.16))
    PL(d, "trim", NG(10, 0.2, 0.16, 0), 0.04, 0.09, 0.06)
    IN(d, NG(8, 0.12, 0.16, 0), 0.09, "glow", 0.02)
    d.add("grip", lathe([(-1.3, 0.07), (-1.2, 0.1), (-0.4, 0.075)], 8))
    d.point("Core", (0.1, 0.16, 0)).point("Tip", (0, 0.8, 0)).point("Halo", (0, 0.16, 0))


@w("lap_harp", "harp", 2)
def _(d):  # a plain triangle, seven strings
    d.info["view"] = "face"
    PL(d, "wood", ST([(-0.7, -0.36), (0.66, -0.44)], [0.11, 0.09]), 0.03, 0.08, 0.05, wear=False)
    PL(d, "wood", ST([(-0.72, -0.4), (0.3, 0.62)], [0.14, 0.12]), 0.03, 0.12, 0.08, wear=False)
    PL(d, "blade", ST(C((0.66, -0.5), (0.72, 0.0), (0.34, 0.68)), [0.1, 0.11, 0.1, 0.09, 0.08]), 0.03, 0.07, 0.04)
    for i in range(7):
        u = (i + 0.5) / 7
        TB(d, "glow", [(-0.6 + 0.86 * u, -0.28 + 0.84 * u), (0.68 - 0.24 * u * u, -0.36 + 0.92 * u)], 0.011, 3)
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.7, 0))


@w("clay_vessel", "vessel", 2)
def _(d):  # a lidded pot, thumb-marks round it
    LA(d, "blade", [(-0.5, 0.2), (-0.44, 0.26), (-0.2, 0.42), (0.04, 0.42), (0.2, 0.3), (0.24, 0.32)], 9)
    d.add("glow", hoop(0.31, 0.06, 0.03, 14).move(y=0.27))
    LA(d, "blade", [(0.31, 0.34), (0.36, 0.34), (0.46, 0.2), (0.5, 0.07), (0.58, 0.1), (0.62, 0.05)], 9)
    for i in range(7):
        d.add("dark", ico(0.05, 0).scale(0.4, 1, 1).move(0.41, -0.08, 0).rot("y", 360 / 7 * i))
    d.point("Tip", (0, 0.6, 0)).point("Core", (0, 0.2, 0))


@w("mending_bell", "bell", 2)
def _(d):  # a school bell
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(14, 0, 8), period=2.2, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.088, 4, 8))
    LA(d, "cap", [(0.28, 0.12), (0.36, 0.12), (0.42, 0.05)], 8)
    LA(d, "blade", [(0.4, 0.08), (0.48, 0.3), (0.62, 0.46), (0.82, 0.52), (0.98, 0.53), (1.02, 0.6), (1.06, 0.58)], 11, pivot=p)
    d.add("trim", hoop(0.53, 0.05, 0.04, 14).move(y=0.86), pivot=p)
    d.add("glow", ico(0.12, 0).move(y=1.1), pivot=p)
    d.point("Core", (0, 1.0, 0))
    points(d, 0.7, 1.3)


@w("cedar_thurible", "thurible", 2)
def _(d):  # a wooden acorn on three cords
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.6, 0.08, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.12), (0.4, 0.05)], 8)
    for a in (0, 120, 240):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("trim", tube([(0, 0.36, 0), (0.24 * c, 0.74, 0.24 * s)], 0.018, 4), pivot=p)
    LA(d, "blade", [(0.68, 0.06), (0.74, 0.26), (0.86, 0.36), (0.94, 0.36)], 9, pivot=p)
    d.add("glow", hoop(0.29, 0.05, 0.03, 12).move(y=0.97), pivot=p)
    d.add("wood", lathe([(1.0, 0.31), (1.16, 0.3), (1.36, 0.14), (1.46, 0.03)], 9), pivot=p, tone=1.5)
    d.point("Core", (0, 0.95, 0))
    points(d, 0.6, 1.5)

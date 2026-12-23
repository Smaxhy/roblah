"""WEAPON KIT, THE E WEAPONS, each as itself: plain and cheap, but no two the same shape."""

from wk_each import *  # noqa: F401,F403
from wk_each_d import SW
from weapons_kit import petal


# ── blades ────────────────────────────────────────────────────────────────────
@w("shortsword", "sword", 1)
def _(d):
    HI(d)
    BX(d, "trim", (0.15, 0.1, 0.62), (0, 0.57, 0), 0.02)
    SW(d, 0.17, 2.0)
    points(d, 0.9, 2.5)


@w("practice_pair", "twinswords", 1)
def _(d):  # blunt bars, hole at the end
    HI(d, r=0.078, pom="block")
    BX(d, "trim", (0.13, 0.13, 0.4), (0, 0.56, 0), 0.02)
    BL(d, [(0.6, -0.11), (2.3, -0.11), (2.42, 0.0), (2.3, 0.11), (0.6, 0.11)], 0.045, 0.03, 0.02, holes=[NG(6, 0.045, 2.22, 0)], hb=0.012)
    points(d, 0.9, 2.42)


@w("rune_etched_blade", "spellblade", 1)
def _(d):  # a leaf with one line of runes
    HI(d, pom="ball")
    BX(d, "trim", (0.14, 0.1, 0.5), (0, 0.56, 0), 0.02)
    BL(d, S((0.6, 0.1), (1.5, 0.22), (2.3, 0.0)), 0.045, 0.06)
    for i in range(4):
        LN(d, [(0.9 + 0.26 * i, -0.05), (1.0 + 0.26 * i, 0.05), (1.08 + 0.26 * i, -0.04)], x=0.045, w=0.024)
    points(d, 0.9, 2.3)


@w("militia_falchion", "falchion", 1)
def _(d):  # a machete that widens to a clipped end
    HI(d, pom="ring")
    BX(d, "trim", (0.13, 0.08, 0.38), (0, 0.55, -0.02), 0.02)
    BL(d, [(0.58, 0.11), (0.58, -0.11), (1.7, -0.2), (2.2, -0.34), (2.5, -0.2), (2.46, 0.02), (2.2, 0.14)], 0.045, 0.06)
    d.info["oneEdge"] = True
    points(d, 0.9, 2.5, -0.15, -0.15)


@w("butcher_cleaver", "cleaver", 1)
def _(d):  # a rectangle
    HI(d, 0.5, 0.095, pom="plain")
    BL(d, [(0.52, 0.09), (0.54, -0.1), (0.66, -0.66), (1.86, -0.68), (1.9, 0.12)], 0.05, 0.1, holes=[NG(6, 0.06, 1.74, -0.02)], hb=0.012)
    d.info["oneEdge"] = True
    points(d, 0.8, 1.8, -0.64, -0.64)


@w("steel_dagger", "dagger", 1)
def _(d):  # a broad waisted dagger, its guard's arms turned forward
    HI(d, r=0.078)
    GD(d, [(0.5, 0.0), (0.5, 0.1), (0.56, 0.2), (0.72, 0.31), (0.74, 0.22), (0.62, 0.1), (0.62, 0.0)], 0.09)
    BL(d, S((0.6, 0.15), (0.98, 0.1), (1.42, 0.17), (1.92, 0.0)), 0.05, 0.08)
    points(d, 0.8, 1.92)


@w("goblin_fang", "dagger", 1)
def _(d):  # a tooth in a stick
    HI(d, r=0.085, pom="block")
    d.add("blade", horn([(0, 0.46, 0.0), (0, 1.0, 0.1), (0, 1.5, 0.04), (0, 1.86, -0.14)], [0.24, 0.22, 0.15, 0.004], [0.18, 0.15, 0.1, 0.004]))
    for y in (0.4, 0.5):
        LA(d, "trim", [(y - 0.04, 0.1), (y, 0.13), (y + 0.04, 0.1)], 6)
    points(d, 0.7, 1.86, 0, -0.14)


@w("alley_twins", "daggers", 1)
def _(d):  # no guard, clip point
    HI(d, r=0.076, pom="ball")
    LA(d, "trim", [(0.46, 0.09), (0.56, 0.08)], 8)
    BL(d, [(0.54, 0.09), (0.54, -0.11), (1.2, -0.13), (1.56, 0.02), (1.28, 0.03), (1.2, 0.1)], 0.04, 0.05)
    points(d, 0.7, 1.56, -0.1, 0)


@w("alley_tanto", "tanto", 1)
def _(d):  # chisel-ended
    HI(d, 0.46, 0.076, pom="plain")
    BX(d, "trim", (0.12, 0.06, 0.26), (0, 0.5, 0), 0.02)
    BL(d, [(0.54, -0.1), (1.7, -0.11), (1.94, 0.09), (0.54, 0.08)], 0.04, 0.05)
    points(d, 0.7, 1.94, -0.08, 0.08)


@w("throwing_knife_belt", "kunai", 1)
def _(d):  # one flat piece, a hole, and three more on a strap
    PL(d, "blade", S((-0.62, 0.05), (-0.5, 0.1), (0.5, 0.06), (0.74, 0.16), (1.36, 0.0)), 0.03, 0.035, 0.012, [NG(6, 0.04, -0.52, 0)], hb=0.01)
    put_grip(d, 1, -0.4, 0.4, 0.085)
    points(d, 0.7, 1.36)


@w("practice_sai", "sai", 1)
def _(d):  # blunt round bars
    HI(d, r=0.074, pom="ball")
    LA(d, "blade", [(0.48, 0.065), (1.76, 0.05), (1.82, 0.03)], 6)
    for s in (1, -1):
        TB(d, "blade", C((0.54, 0.0), (0.56, 0.3 * s), (0.8, 0.38 * s), (1.06, 0.36 * s)), 0.045, 5)
    points(d, 0.8, 1.82)


@w("practice_hooks", "hookswords", 1)
def _(d):  # a crook and a plain hand-guard
    HI(d, r=0.074, pom="plain")
    P = C((0.5, 0.0), (1.4, 0.0), (2.2, 0.02), (2.56, -0.14), (2.5, -0.44), (2.24, -0.48), n=2)
    BL(d, ST(P, [0.08, 0.075, 0.075, 0.075, 0.07, 0.07, 0.07, 0.07, 0.065, 0.06, 0.05]), 0.04, 0.03, 0.015)
    PL(d, "trim", [(0.46, -0.08), (0.5, -0.38), (-0.44, -0.38), (-0.44, -0.08), (-0.36, -0.08), (-0.34, -0.3), (0.4, -0.3), (0.38, -0.08)], 0.015, 0.045, 0.02)
    d.info["oneEdge"] = True
    points(d, 0.9, 2.26, -0.1, -0.46)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("hunter_spear", "spear", 1)
def _(d):
    top = PO(d, 1.75, 2.9)
    LA(d, "trim", [(top - 0.12, 0.1), (top + 0.1, 0.09)], 8)
    RB(d, S((top + 0.06, 0.05), (top + 0.3, 0.17), (top + 0.9, 0.0)), [(top + 0.1, 0, 0.05), (top + 0.7, 0, 0.03)])
    points(d, top + 0.1, top + 0.9)


@w("guardpost_glaive", "glaive", 1)
def _(d):  # a kitchen knife on a pole
    top = PO(d, 1.75, 2.7)
    LA(d, "trim", [(top - 0.14, 0.1), (top + 0.1, 0.1)], 8)
    BL(d, [(top + 0.06, 0.08), (top + 0.06, -0.12), (top + 0.9, -0.24), (top + 1.3, 0.04), (top + 1.0, 0.1)], 0.045, 0.06)
    points(d, top + 0.2, top + 1.3, -0.15, 0)


@w("night_watch_bardiche", "bardiche", 1)
def _(d):  # a crescent bolted on at two places
    top = PO(d, 1.75, 2.5)
    BL(d, [(1.5, -0.08), (1.56, -0.34), (2.2, -0.54), (2.8, -0.44), (3.1, -0.02), (2.6, -0.14), (2.3, -0.2), (1.8, -0.18)], 0.045, 0.06)
    for y in (1.6, 2.4):
        BX(d, "trim", (0.2, 0.12, 0.3), (0, y, -0.05), 0.02)
    points(d, 1.7, 3.1, -0.4, 0)


@w("practice_javelins", "javelin", 1)
def _(d):
    d.add("wood", lathe([(-1.4, 0.05), (2.8, 0.05)], 6))
    put_grip(d, 1, -0.4, 0.4, 0.07)
    LA(d, "blade", [(2.7, 0.075), (2.76, 0.085), (3.34, 0.003)], 6)
    points(d, 2.2, 3.34)


@w("pond_lotus_staff", "lotus", 1)
def _(d):  # a carved bud and two pads
    top = PO(d, 1.85, 2.4, 0.082, off=0.85)
    d.add("trim", lathe([(top, 0.09), (top + 0.16, 0.24), (top + 0.36, 0.2), (top + 0.62, 0.01)], 6))
    P, _ = petal([(0.1, top), (0.26, top + 0.12), (0.34, top + 0.4)], [0.1, 0.24, 0.02], cup=0.3, thick=0.02)
    d.add("trim", round__(P, 5))
    for a, y in ((0, top - 0.16), (170, top - 0.36)):
        d.add("blade", FP(NG(8, 0.24, 0.0, 0.3), 0.02, 0.03, 0.01).rot("z", 90).rot("y", a).move(y=y))
    d.add("glow", ico(0.07, 0).move(y=top + 0.6))
    d.point("Star", (0, top + 0.5, 0)).point("Core", (0, top + 0.5, 0)).point("Tip", (0, top + 0.7, 0))


@w("oiled_paper_parasol", "parasol", 1)
def _(d):  # shut tight, tied with a string
    HI(d, r=0.072, pom="plain")
    d.add("wood", lathe([(0.48, 0.045), (2.6, 0.035)], 6))
    n = 7
    d.add("blade", loft([[[r * (1 if k % 2 == 0 else 0.7) * math.cos(math.pi * k / n), y, r * (1 if k % 2 == 0 else 0.7) * math.sin(math.pi * k / n)] for k in range(2 * n)] for y, r in ((0.76, 0.19), (1.3, 0.16), (2.3, 0.05))]))
    LA(d, "trim", [(1.2, 0.175), (1.28, 0.175)], 7)
    LA(d, "glow", [(2.56, 0.05), (2.66, 0.06), (2.84, 0.003)], 5)
    points(d, 0.8, 2.84)


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("woodsman_axe", "axe", 1)
def _(d):
    HA(d, 1.7, 0.085)
    y = 1.5
    BL(d, Q([(0.15, 0.2), (0.15, -0.14), (0.26, -0.5), (-0.36, -0.52), (-0.14, -0.14), (-0.14, 0.2)], y), 0.08, 0.07, 0.01)
    points(d, y - 0.2, y + 0.2, -0.5, -0.48)


@w("iron_mace", "mace", 1)
def _(d):
    HA(d, 1.4, 0.08)
    d.add("blade", ico(0.3, 1).move(y=1.62))
    LA(d, "trim", [(1.26, 0.09), (1.34, 0.12), (1.4, 0.1)], 7)
    points(d, 1.3, 1.92, -0.2, 0)
    d.point("StrikeFace", (0, 1.62, -0.3))


@w("chain_flail", "flail", 1)
def _(d):
    put_grip(d, 1, -0.52, 0.52, 0.085)
    PM(d, "plain", -0.52)
    LA(d, "wood", [(0.49, 0.08), (0.94, 0.075)], 7)
    LA(d, "trim", [(0.84, 0.09), (0.98, 0.09), (1.02, 0.04)], 7)
    p = FL(d, "Ball", (0, 1.0, 0), sway=(9, 0, 7), period=2.2, level=(0, 0.3, -0.95))
    d.add("trim", chain([(0, 1.0, 0), (0, 1.02, -0.3), (0, 0.94, -0.6)], 0.17, 0.026, 3, 6), pivot=p)
    d.add("blade", ico(0.23, 1).move(y=0.9, z=-0.82), pivot=p)
    points(d, 0.8, 0.9, 0, -1.05)


# ── fists, shields ────────────────────────────────────────────────────────────
@w("brawler_wraps", "gauntlets", 1)
def _(d):  # tape, crossing over the back of the hand
    q = 0.57
    d.add("grip", shell(-0.1, 0.5, q - 0.02, q - 0.02))
    for i in range(4):
        y = 0.02 + 0.14 * i
        d.add("blade", shell(y - 0.055, y + 0.055, q + 0.005 * (i % 2), q + 0.012).rot("x", 3 if i % 2 else -3))
    for s in (1, -1):
        d.add("trim", FP([(-0.02, -0.4 * s), (0.08, -0.44 * s), (0.44, 0.34 * s), (0.34, 0.38 * s)][::s], 0.02, 0.01, 0.015).move(x=q + 0.01))
    for i in range(4):
        d.add("blade", box(0.56, 0.24, 0.25, 0.06).move(0.27, -0.14, (i - 1.5) * 0.275))
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.1, 0)).point("Tip", (q, -0.26, 0)).point("EdgeTip", (q, -0.2, 0.4)).point("EdgeBase", (q, -0.2, -0.4))


@w("punch_katars", "katar", 1)
def _(d):  # a triangle on a bar
    q = 0.56
    for z in (-1, 1):
        d.add("trim", box(0.09, 0.64, 0.06, 0.02).move(0, 0.2, z * (q + 0.03)))
    BX(d, "trim", (0.16, 0.1, q * 2 + 0.14), (0, -0.12, 0), 0.02)
    d.add("grip", shell(0.3, 0.42, q, q))
    RB(d, [(-0.14, -0.26), (-0.14, 0.26), (-1.2, 0.0)], [(-0.16, 0, 0.07), (-1.0, 0, 0.03)])
    d.info["mirror"] = True
    d.point("KnuckleR", (0, -0.4, 0)).point("Tip", (0, -1.2, 0)).point("EdgeTip", (0, -1.2, 0)).point("EdgeBase", (0, -0.3, 0))


@w("riot_shield", "shield", 1)
def _(d):  # a clear-topped riot shield: a rounded oblong with a window, and a baton
    F.arming(d, 1, "baton")
    o = [(1.3, -0.5), (1.3, 0.5), (1.06, 0.74), (-1.1, 0.74), (-1.3, 0.54), (-1.3, -0.54), (-1.1, -0.74), (1.06, -0.74)]
    SH(d, o, 0.07, 0.04, 0.04, curve=0.26)
    SF(d, "trim", [(1.1, -0.5), (1.1, 0.5), (0.4, 0.54), (0.4, -0.54)][::-1], 0.065, 0.02, 0.02, 0.015)
    SF(d, "trim", [(-0.3, -0.5), (-0.3, 0.5), (-0.5, 0.5), (-0.5, -0.5)][::-1], 0.065, 0.02, 0.02, 0.015)
    BEND(d)


@w("training_buckler", "buckler", 1)
def _(d):  # a dinner plate with a bump
    F.arming(d, 1, "sword")
    SH(d, NG(12, 0.66), 0.06, 0.08, 0.03, curve=0.0)
    d.add("trim", lathe([(0, 0.26), (0.14, 0.2), (0.2, 0.06)], 8).rot("z", -90).move(x=0.05), "L")


@w("linden_round", "roundshield", 1)
def _(d):  # six planks, an iron rim
    F.arming(d, 1, "axe")
    # (each plank sawn by eye: the round comes out stepped)
    o = []
    for i, (z, a, b) in enumerate(((-0.86, 0.5, -0.62), (-0.5, 0.98, -0.88), (-0.15, 1.14, -1.02), (0.2, 1.02, -1.16), (0.55, 0.82, -1.0), (0.9, 0.56, -0.5))):
        o.append((i, z, a, b))
    up = [q for i, z, a, b in o for q in ((a, z - 0.17), (a - 0.03, z + 0.17))]
    dn = [q for i, z, a, b in o for q in ((b, z - 0.17), (b + 0.03, z + 0.17))]
    SH(d, up + dn[::-1], 0.07, 0.04, 0.05)
    for z in (-0.68, -0.33, 0.02, 0.37, 0.72):
        h = math.sqrt(1.0 - z * z) * 0.92
        LL(d, [(-h, z), (h, z)], x=0.07, w=0.03, g="dark")
    d.add("trim", hoop(0.72, 0.09, 0.05, 16, axis="x").move(x=0.08), "L")
    d.add("trim", lathe([(0, 0.24), (0.14, 0.16), (0.18, 0.05)], 8).rot("z", -90).move(x=0.06), "L")
    BEND(d)


@w("phalanx_set", "shieldspear", 1)
def _(d):  # a bronze round with a notch each side for the spear
    F.arming(d, 1, "spear")
    o = []
    for i in range(20):
        a = 18 * i
        r = 0.82 if i in (5, 15) else 1.08
        o.append((r * math.cos(math.radians(a)), r * math.sin(math.radians(a))))
    SH(d, o, 0.08, 0.1, 0.04)
    SF(d, "trim", [(0.6, 0.0), (-0.46, 0.42), (-0.6, 0.3), (0.2, 0.0), (-0.6, -0.3), (-0.46, -0.42)][::-1], 0.08, 0.04, 0.02, 0.02)
    BEND(d)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("steel_shuriken", "shuriken", 1)
def _(d):  # four points
    y = 0.96
    BL(d, STAR(4, 0.17, 0.56, y, 0), 0.03, 0.05, holes=[NG(6, 0.07, y, 0)], hb=0.015)
    for s in (1, -1):
        d.add("blade", FP(STAR(4, 0.12, 0.4), 0.025, 0.04, 0.006).rot("x", 40 * s).move(0.07 * s, y - 0.12, -0.3 * s))
    d.add("grip", box(0.12, 0.6, 0.28, 0.05).move(y=0.4), tone=0.8)
    points(d, y - 0.4, y + 0.56)


@w("bentwood_boomerang", "boomerang", 1)
def _(d):  # one bent branch
    B = C((-0.6, 0.02), (0.5, 0.06), (1.1, -0.04), (1.36, -0.4), (1.1, -1.2), n=2)
    BL(d, ST(B, [0.08, 0.1, 0.11, 0.13, 0.14, 0.13, 0.12, 0.11, 0.07]), 0.05, 0.05, 0.015)
    put_grip(d, 1, -0.4, 0.4, 0.1)
    LN(d, [(0.7, -0.04), (0.7, 0.14)], [(0.82, -0.06), (0.82, 0.13)], x=0.05, w=0.03, g="trim")
    points(d, 0.7, 1.1, 0, -1.2)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("hunting_bow", "bow", 1)
def _(d):  # one stave
    H, zs = 1.7, 0.56
    LIMB(d, C((0.22, 0.0), (0.8, 0.04), (1.3, 0.24), (H, zs), n=2), [0.15, 0.13, 0.1, 0.06], 0.12)
    BOW(d, H, zs)


@w("yew_longbow", "longbow", 1)
def _(d):  # a long D of pale wood, horn nocks
    H, zs = 2.5, 0.62
    LIMB(d, C((0.22, -0.02), (1.0, 0.04), (1.8, 0.24), (H, zs), n=2), [0.19, 0.16, 0.12, 0.05], 0.16)
    BOTH(d, "trim", lathe([(-0.08, 0.05), (0.02, 0.055), (0.12, 0.004)], 5).rot("x", 28).move(y=H, z=zs))
    BOW(d, H - 0.04, zs)


@w("club_recurve", "recurve", 1)
def _(d):  # a take-down: chunky riser, bolts, bent limbs
    H, zs = 1.6, 0.56
    BOTH(d, "blade", FP([(0.2, -0.12), (0.22, 0.12), (0.6, 0.06), (0.7, -0.1), (0.5, -0.24), (0.36, -0.12)], 0.08, 0.02, 0.05))
    LIMB(d, C((0.56, -0.08), (1.0, 0.06), (1.4, 0.42), (H, 0.52), (H + 0.14, 0.38), n=2), [0.11, 0.1, 0.09, 0.08, 0.05], 0.16, "wood", wear=False)
    BOTH(d, "trim", ico(0.05, 0).move(0.09, 0.56, -0.07))
    BOW(d, H - 0.08, zs)


@w("pocket_crossbows", "handbows", 1)
def _(d):  # a clothes-peg with a bow on it
    XB(d, 0.66, stock=False, prod=([(0.0, 0.74), (0.26, 0.76), (0.5, 0.62)], [0.11, 0.1, 0.05], 0.09))
    BX(d, "trim", (0.17, 0.14, 0.2), (0, 0.66, 0.02), 0.02)


@w("reed_blowgun", "blowgun", 1)
def _(d):
    d.add("blade", lathe([(-0.75, 0.07), (1.7, 0.062)], 7))
    d.add("dark", lathe([(1.701, 0.04), (1.71, 0.04)], 7))
    for y in (-0.62, 0.7, 1.3):
        LA(d, "blade", [(y - 0.03, 0.07), (y, 0.082), (y + 0.03, 0.07)], 7)
    put_grip(d, 1, -0.45, 0.45, 0.085)
    points(d, 0.6, 1.7)


# ── magic ─────────────────────────────────────────────────────────────────────
@w("apprentice_wand", "wand", 1)
def _(d):  # turned wood, a sliver at the tip
    HI(d, 0.45, 0.072)
    d.add("wood", lathe([(0.44, 0.06), (0.54, 0.075), (0.6, 0.05), (1.04, 0.036), (1.08, 0.055), (1.12, 0.04)], 7))
    d.add("glow", gem(0.08, 0.26, 0.08, 4).move(y=1.22))
    points(d, 0.6, 1.34)


@w("spark_wand", "wand", 1)
def _(d):  # a bent twig with a wire round it, two ends nearly touching
    HI(d, 0.45, 0.07, pom="ball")
    TB(d, "wood", [(0.44, 0.0), (0.8, 0.08), (1.1, -0.02)], [0.06, 0.05, 0.04], 5)
    for s in (1, -1):
        TB(d, "trim", [(1.06, -0.02), (1.2, 0.14 * s - 0.02), (1.4, 0.1 * s - 0.02), (1.44, 0.03 * s - 0.02)], 0.024, 4)
    d.add("glow", ico(0.06, 0).move(0, 1.46, -0.02) + tube([(0, 1.24, -0.12), (0, 1.3, -0.02), (0, 1.22, 0.08)], 0.014, 3))
    points(d, 0.6, 1.5)


@w("medic_scepter", "scepter", 1)
def _(d):  # a baton with a heart on it
    HA(d, 1.1, 0.08)
    y = 1.3
    PL(d, "blade", NG(8, 0.34, y, 0, 22.5), 0.05, 0.09, 0.05)
    PL(d, "trim", [(y - 0.24, 0.0), (y + 0.02, 0.21), (y + 0.15, 0.19), (y + 0.19, 0.09), (y + 0.1, 0.0), (y + 0.19, -0.09), (y + 0.15, -0.19), (y + 0.02, -0.21)], 0.02, 0.12, 0.09)
    LA(d, "glow", [(y + 0.3, 0.07), (y + 0.4, 0.09), (y + 0.52, 0.03)], 6)
    d.point("Star", (0, y, 0)).point("Core", (0, y, 0))
    points(d, 0.9, y + 0.5)


@w("willow_dew_wand", "dewwand", 1)
def _(d):  # three switches tied together
    HI(d, 0.45, 0.066, pom="plain")
    for z, h, x in ((0.0, 1.4, 0.02), (0.2, 1.2, -0.02), (-0.18, 1.14, 0.0)):
        TB(d, "blade", [(x, 0.42, 0.0), (x, 0.8, z * 0.7), (x, h, z * 1.8)], [0.035, 0.028, 0.012], 4)
        d.add("glow", ico(0.045, 0).move(x, h + 0.03, z * 1.84))
    LA(d, "trim", [(0.5, 0.06), (0.6, 0.06)], 7)
    points(d, 0.6, 1.44)


@w("goose_quill", "quill", 1)
def _(d):
    HI(d, 0.45, 0.058, pom=False)
    BL(d, [(0.6, 0.0), (0.76, -0.12), (1.5, -0.12), (1.8, -0.04), (1.86, 0.06), (1.5, 0.16), (0.9, 0.16)], 0.022, 0.05, 0.006)
    TB(d, "blade", [(0.4, 0.0), (1.8, 0.03)], [0.04, 0.012], 4)
    LA(d, "glow", [(-0.76, 0.003), (-0.56, 0.035), (-0.44, 0.05)], 4)
    points(d, 0.6, 1.86)


@w("goose_feather_fan", "featherfan", 1)
def _(d):  # five plain feathers
    HI(d, 0.46, 0.074)
    for i in range(5):
        a = -44 + 22 * i
        d.add("blade", FP([(0.08, -0.03), (0.5, -0.17), (1.0, -0.17), (1.16, 0.0), (1.0, 0.17), (0.5, 0.17), (0.08, 0.03)], 0.02, 0.03, 0.006).rot("x", a).move(x=0.018 * (1 if i % 2 else -1), y=0.54))
    LA(d, "trim", [(0.44, 0.08), (0.54, 0.14), (0.66, 0.08)], 7)
    points(d, 0.9, 1.7, -0.6, 0)


@w("cracked_crystal", "crystal", 1)
def _(d):  # a lump on a stone, split
    p = FL(d, "Core", (0, 0, 0), sway=(0, 12, 0), bob=0.05, period=4)
    d.add("glow", gem(0.4, 0.9, 0.4, 5, low=0.4).scale(1, 1, 0.9).move(-0.05, 0, 0).paint(lambda c, n, t: 1.0 if n[0] > 0.1 else 0.74), pivot=p)
    d.add("glow", gem(0.2, 0.46, 0.2, 5, low=0.3).rot("z", -24).move(0.24, -0.1, 0.04).paint(lambda c, n, t: 0.86), pivot=p)
    d.add("dark", tube([(0.1, 0.36, 0.1), (0.17, 0.1, 0.02), (0.1, -0.06, 0.12)], 0.014, 3), pivot=p)
    d.add("trim", ico(0.24, 0).scale(1.2, 0.6, 1.1).move(y=-0.44), pivot=p)
    d.point("Tip", (0, 0.5, 0)).point("RingPivot", (0, 0, 0))


@w("quartz_prism", "prism", 1)
def _(d):  # a six-sided point
    p = FL(d, "Core", (0, 0, 0), spin=(0, 14, 0), bob=0.05, period=4)
    r = lambda y, q: [[q * math.cos(math.radians(60 * k)), y, q * math.sin(math.radians(60 * k))] for k in range(6)]
    d.add("blade", loft([r(-0.44, 0.24), r(0.34, 0.24), r(0.66, 0.01)]), pivot=p)
    LA(d, "trim", [(-0.52, 0.2), (-0.44, 0.3), (-0.34, 0.27)], 6, pivot=p)
    d.add("glow", tube([(-0.7, 0.0, 0), (0, 0.06, 0)], 0.02, 3) + tube([(0, 0.06, 0), (0.66, 0.24, 0)], 0.016, 3) + tube([(0, 0.06, 0), (0.66, 0.0, 0)], 0.016, 3), pivot=p)
    d.point("Tip", (0, 0.6, 0))


@w("pebble_runestones", "runestones", 1)
def _(d):  # five round pebbles
    p = FL(d, "RingPivot", (0, 0, 0), spin=(0, 22, 0), bob=0.05, period=4)
    for i in range(5):
        b = ico(0.15, 1).scale(0.6, 1.1, 1.0)
        put = lambda q: q.move(0.5, 0.08 * ((i * 2) % 5 - 2), 0).rot("y", 72 * i)
        d.add("blade", put(b), pivot=p)
        d.add("glow", put(ribs([[[(0.094, 0.07, 0), (0.094, -0.07, 0)], [(0.094, 0.05, -0.05), (0.094, -0.04, 0.0), (0.094, 0.05, 0.05)]][i % 2]], 0.028, 0.01)), pivot=p)
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.2, 0))


@w("clay_tablet", "tablet", 1)
def _(d):  # a loaf of clay
    d.info["view"] = "face"
    BL(d, [(0.52, -0.3), (0.58, 0.04), (0.5, 0.34), (0.1, 0.42), (-0.44, 0.38), (-0.56, 0.1), (-0.5, -0.32), (-0.1, -0.42)], 0.11, 0.1, 0.05)
    for y, z in ((0.3, -0.12), (0.3, 0.16), (0.0, 0.02), (-0.28, -0.14), (-0.28, 0.16)):
        LN(d, [(y + 0.07, z - 0.05), (y - 0.05, z), (y + 0.07, z + 0.05)], x=0.105, w=0.034)
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.56, 0))


@w("field_lantern", "censer", 1)
def _(d):  # a camping lantern
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.6, level=(0, 1, 0))
    put_grip(d, 1, -0.3, 0.3, 0.085)
    for s in (1, -1):
        d.add("trim", tube([(0, 0.3, 0), (0, 0.44, 0.26 * s), (0, 0.72, 0.28 * s)], 0.022, 4), pivot=p)
    LA(d, "blade", [(0.6, 0.22), (0.66, 0.32), (0.78, 0.32)], 8, pivot=p)
    d.add("glow", lathe([(0.78, 0.24), (1.16, 0.24)], 8), pivot=p)
    LA(d, "blade", [(1.16, 0.32), (1.42, 0.32), (1.46, 0.28)], 8, pivot=p)
    d.point("Core", (0, 0.95, 0))
    points(d, 0.6, 1.46)


@w("tin_thurible", "thurible", 1)
def _(d):  # a tin can with holes on a wire
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.6, level=(0, 1, 0))
    put_grip(d, 1, -0.3, 0.3, 0.08)
    for a in (0, 180):
        d.add("trim", tube([(0, 0.3, 0), (0.12, 0.6, 0), (0.24, 0.86, 0)], 0.018, 3).rot("y", a), pivot=p)
    LA(d, "blade", [(0.8, 0.26), (0.84, 0.28), (1.3, 0.28), (1.34, 0.24)], 9, pivot=p)
    for y in (0.96, 1.14):
        for i in range(6):
            d.add("glow", box(0.02, 0.07, 0.07).move(0.275, y, 0).rot("y", 60 * i + 30 * (y > 1)), pivot=p)
    d.point("Core", (0, 1.05, 0))
    points(d, 0.6, 1.34)


@w("shrine_handbell", "bell", 1)
def _(d):  # a little cluster of round bells on a stick
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(14, 0, 9), period=2, level=(0, 1, 0))
    put_grip(d, 1, -0.3, 0.3, 0.085)
    LA(d, "wood", [(0.28, 0.06), (0.9, 0.05)], 6)
    d.add("trim", hoop(0.24, 0.05, 0.04, 9).move(y=0.56) + hoop(0.15, 0.05, 0.04, 8).move(y=0.86))
    for i in range(6):
        d.add("blade", ico(0.1, 0).move(0.26, 0.68, 0).rot("y", 60 * i), pivot=p)
    for i in range(3):
        d.add("blade", ico(0.1, 0).move(0.16, 0.98, 0).rot("y", 120 * i), pivot=p)
    d.add("glow", ico(0.07, 0).move(y=1.06), pivot=p)
    d.point("Core", (0, 0.8, 0))
    points(d, 0.6, 1.1)


@w("wooden_beads", "beads", 1)
def _(d):
    put_grip(d, 1, -0.2, 0.2, 0.075)
    p = FL(d, "Loop", (0, 0.2, 0), sway=(10, 0, 8), period=2.6, level=(0, 1, 0))
    for i in range(12):
        a = 2 * math.pi * (i + 0.5) / 12
        d.add("blade", ico(0.075, 0).move(0, 0.74 - 0.56 * math.cos(a), 0.34 * math.sin(a)), pivot=p)
    d.add("glow", ico(0.1, 0).move(y=1.38), pivot=p)
    d.add("cloth", tube([(0, 1.46, 0), (0, 1.6, 0.02), (0, 1.74, 0)], [0.02, 0.04, 0.03], 4), pivot=p)
    d.point("Core", (0, 1.38, 0))
    points(d, 0.4, 1.7)

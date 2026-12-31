"""
WEAPON KIT, THE SECOND PACK (BitLeveling): the weapons of Hunter/WeaponsGate, one drawing each. They are
packed by themselves (weapons_kit.py pack more) into WeaponPack/More.luau, MoreDesigns.luau and
WeaponsMore01.luau.., so this pack and the first never touch each other's files.

A pivot whose name starts with Shift or Grow is still: client/WeaponShift turns or slides it (a pair of
shears that opens, a book that fills): Hunter/WeaponsGate SHIFT has how far.
"""
from wk_each import *  # noqa: F401,F403
from wk_each import _skeleton  # noqa: F401
from wk_each_a import RBG, open_book
from wk_each_b import flake  # noqa: F401
from weapons_kit import petal  # noqa: F401


# ── E ─────────────────────────────────────────────────────────────────────────
@w("caretakers_broom", "staff", 1)
def _(d):  # a witch's broom that has only ever swept: straw tied twice, a moon charm on a string
    top = PO(d, 1.85, 2.0, 0.075, off=0.85)
    n = 11
    rg = lambda y, r, k=0.82: [[r * (1 if i % 2 else k) * math.cos(math.pi * i / n), y, 0.62 * r * (1 if i % 2 else k) * math.sin(math.pi * i / n)] for i in range(2 * n)]
    d.add("blade", loft([rg(top - 0.16, 0.13), rg(top + 0.1, 0.2), rg(top + 0.24, 0.17), rg(top + 0.6, 0.34), rg(top + 0.94, 0.47)]))
    rng = random.Random(4)
    for i in range(13):
        a = 2 * math.pi * i / 13
        r = 0.36 * (0.5 + 0.5 * (i % 2))
        d.add("blade", FP(S((-0.2, 0.05), (0.0, 0.06), (0.26 + 0.12 * rng.random(), 0.0)), 0.04, 0.02, 0.02).rot("x", 26 * math.sin(a)).rot("z", -14 * math.cos(a)).move(r * math.cos(a), top + 0.98, 0.7 * r * math.sin(a)), tone=0.8 + 0.25 * rng.random())
    for y, r in ((top + 0.03, 0.2), (top + 0.25, 0.2)):
        LA(d, "trim", [(y - 0.04, r * 0.96), (y, r * 1.1), (y + 0.04, r * 0.96)], 9, sz=0.68)
    p = FL(d, "Tassel", (0, top, 0.14), sway=(12, 0, 8), period=2.4)
    TB(d, "trim", [(top + 0.02, 0.13), (top - 0.12, 0.2), (top - 0.34, 0.2)], 0.014, 3, pivot=p)
    d.add("glow", FP(ST(A(top - 0.46, 0.2, 0.1, 30, 300, 7), [0, 0.03, 0.045, 0.05, 0.045, 0.03, 0]), 0.03, 0.012, 0.015), pivot=p)
    d.point("Star", (0, top + 0.6, 0)).point("Core", (0, top + 0.6, 0)).point("Tip", (0, top + 1.2, 0))


@w("bowl_of_small_light", "orb", 1)
def _(d):  # a goldfish bowl, and the one who lives in it
    LA(d, "blade", [(-0.4, 0.16), (-0.34, 0.24), (-0.2, 0.37), (0.02, 0.43), (0.04, 0.4)], 12)
    d.add("glow", lathe([(-0.02, 0.385), (0.03, 0.39), (0.035, 0.02)], 12), tone=0.72)
    d.add("blade", hoop(0.32, 0.06, 0.045, 16).move(y=0.42))
    for a in range(0, 360, 60):
        d.add("blade", tube([(0.41, 0.02, 0), (0.42, 0.14, 0), (0.39, 0.28, 0), (0.32, 0.42, 0)], 0.014, 3).rot("y", a))
    p = FL(d, "Core", (0, 0, 0), spin=(0, 46, 0), bob=0.03, period=2.6)
    f = FP(C((0.0, -0.17), (0.09, -0.05), (0.07, 0.08), (0.02, 0.13), (0.13, 0.26), (0.0, 0.2), (-0.1, 0.27), (-0.02, 0.13), (-0.07, 0.06), (-0.08, -0.06), n=1), 0.055, 0.04, 0.008)
    d.col("fish", (255, 150, 60))
    d.add("fish", f.move(x=0.2, y=0.2), pivot=p)
    d.add("dark", ico(0.02, 0).move(0.25, 0.22, -0.1) + ico(0.02, 0).move(0.15, 0.22, -0.1), pivot=p, tone=0.3)
    for y, z, r in ((0.32, -0.12, 0.028), (0.4, 0.02, 0.02)):
        d.add("glow", ico(r, 0).move(0.16, y, z), pivot=p)
    LA(d, "trim", [(-0.5, 0.2), (-0.44, 0.24), (-0.38, 0.17)], 10)
    d.point("Tip", (0, 0.46, 0)).point("RingPivot", (0, 0, 0))


@w("umbrella_broken", "rapier", 1)
def _(d):  # blown inside out years ago: the spike is good, the ribs guard the hand, half the cloth is left
    put_grip(d, 1, -0.45, 0.5, 0.075)
    TB(d, "grip", C((-0.44, 0), (-0.72, 0.02), (-0.88, 0.16), (-0.8, 0.34), (-0.62, 0.34), n=2), [0.075, 0.075, 0.075, 0.074, 0.073, 0.072, 0.07, 0.066, 0.06], 6)
    LA(d, "trim", [(0.48, 0.09), (0.56, 0.12), (0.66, 0.05)], 8)
    LA(d, "blade", [(0.6, 0.045), (2.7, 0.04), (2.76, 0.075), (2.82, 0.05), (3.5, 0.003)], 6)
    ribs_ = [(0.05, 1.5, 0), (0.24, 1.2, 0.001), (0.42, 0.78, 0), (0.62, 0.62, 0), (0.78, 0.76, 0)]
    for k in range(6):
        d.add("trim", tube([(x, y, 0) for x, y, _ in ribs_], [0.02, 0.02, 0.018, 0.015, 0.01], 3).rot("y", 60 * k + 15))
    d.soft.add("cloth")
    for k in (0, 1, 3):
        a, b = math.radians(60 * k + 15), math.radians(60 * k + 75)
        P = [(x, y) for x, y, _ in ribs_[:4]]
        V, F_ = [], []
        for x, y in P:
            for ang, m in ((a, 1.0), ((a + b) / 2, 0.8), (b, 1.0)):
                V.append([x * m * math.cos(ang), y, -x * m * math.sin(ang)])
        for r_ in range(3):
            for c_ in range(2):
                q = [3 * r_ + c_, 3 * r_ + c_ + 1, 3 * r_ + c_ + 4, 3 * r_ + c_ + 3]
                F_ += [q, q[::-1]]
        d.add("cloth", Geo(V, F_, [0.85] * len(F_)))
    LA(d, "trim", [(1.44, 0.05), (1.5, 0.08), (1.56, 0.05)], 6)
    points(d, 0.9, 3.5)


@w("rake_hands", "claws", 1)
def _(d):  # the good garden rake, sawn in half and tied on
    q = 0.57
    d.add("grip", shell(-0.1, 0.5, q - 0.02, q - 0.02))
    for y in (0.08, 0.4):
        d.add("trim", shell(y, y + 0.08, q + 0.01, q + 0.02))
    d.add("wood", box(0.14, 0.9, 0.16, 0.03).move(q + 0.06, 0.26, 0))
    d.add("blade", box(0.12, 0.14, 1.24, 0.03).move(q + 0.08, -0.22, 0))
    for i in range(6):
        z = (i - 2.5) * 0.23
        d.add("blade", horn([(q + 0.1, -0.2, z), (q + 0.26, -0.5, z * 1.06), (q + 0.1, -0.98, z * 1.12)], [0.09, 0.075, 0.01], [0.08, 0.065, 0.01]))
    d.info["mirror"] = True
    d.point("KnuckleR", (q, -0.4, 0)).point("Tip", (q + 0.1, -0.95, 0)).point("EdgeTip", (q, -0.9, 0.5)).point("EdgeBase", (q, -0.9, -0.5))


@w("door_slightly_used", "towershield", 1)
def _(d):  # somebody's front door: four panels, a brass knob, a letter slot, both hinges
    F.arming(d, 1, "baton")
    o = [(1.55, -0.72), (1.55, 0.72), (-1.5, 0.72), (-1.5, -0.72)]
    SH(d, o, 0.08, 0.03, 0.06, curve=0.0)
    for y, h in ((0.92, 0.5), (-0.62, 0.72)):
        for z in (-0.33, 0.33):
            p = [(y + h * 0.9, z - 0.23), (y + h * 0.9, z + 0.23), (y - h * 0.9 + 0.1, z + 0.23), (y - h * 0.9 + 0.1, z - 0.23)]
            SF(d, "wood", p, 0.075, 0.035, 0.05, 0.004, wear=False, tone=0.8)
    BX(d, "trim", (0.05, 0.12, 0.4), (0.1, 0.24, 0.0), 0.02, limb="L")
    d.add("dark", box(0.02, 0.04, 0.3).move(0.13, 0.24, 0), "L", tone=0.4)
    d.add("trim", lathe([(0, 0.1), (0.03, 0.1), (0.06, 0.04), (0.12, 0.05), (0.18, 0.09), (0.25, 0.05)], 8).rot("z", -90).move(0.08, -0.02, -0.56), "L")
    for y in (1.1, -1.1):
        d.add("trim", box(0.04, 0.22, 0.3, 0.01).move(0.09, y, 0.6) + lathe([(-0.14, 0.05), (0.14, 0.05)], 6).move(0.09, y, 0.76), "L")
    d.add("glow", plate([(0.62, -0.04), (0.62, 0.1), (0.56, 0.1), (0.42, 0.02), (0.36, 0.02), (0.52, 0.07), (0.56, -0.04)][::-1], 0.006, 0.02, 0.012, two=False).move(x=0.12), "L")


@w("giants_rolling_pin", "warclub", 1)
def _(d):  # beech, and about a hundred kilos of flour ground into it
    HI(d, 0.52, 0.1, pom=False)
    LA(d, "wood", [(-0.72, 0.07), (-0.66, 0.13), (-0.54, 0.12), (-0.5, 0.09)], 9)
    LA(d, "trim", [(0.5, 0.1), (0.56, 0.15), (0.64, 0.12)], 9)
    LA(d, "blade", [(0.64, 0.12), (0.68, 0.24), (0.76, 0.31), (2.24, 0.31), (2.32, 0.24), (2.36, 0.12)], 12)
    LA(d, "trim", [(2.36, 0.12), (2.44, 0.15), (2.5, 0.1)], 9)
    LA(d, "grip", [(2.48, 0.09), (2.56, 0.12), (2.8, 0.13), (2.9, 0.07)], 9)
    for y, h in ((1.0, 0.05), (1.5, 0.16), (2.05, 0.06)):
        d.add("glow", lathe([(y - h, 0.312), (y - h, 0.318), (y + h, 0.318), (y + h, 0.312)], 12), tone=0.85)
    points(d, 0.9, 2.5)


@w("forked_slingshot", "sling", 1)
def _(d):  # a crotch of ash and two strips of old tyre
    HI(d, 0.44, 0.085, pom="plain")
    for s in (1, -1):
        TB(d, "wood", C((0.4, 0.0), (0.62, 0.05 * s), (0.86, 0.26 * s), (1.3, 0.34 * s), n=2), [0.1, 0.1, 0.095, 0.085, 0.08, 0.075, 0.07], 6)
        LA(d, "trim", [(1.14, 0.08), (1.18, 0.095), (1.28, 0.095), (1.3, 0.08)], 6, at=(0, 0, 0.335 * s))
    p = FL(d, "Cradle", (0, 1.22, 0), sway=(6, 0, 8), period=1.8)
    for s in (1, -1):
        d.add("cloth", FP([(1.2, 0.33 * s), (1.26, 0.33 * s), (0.96, 0.08 * s), (0.9, 0.09 * s)][::s], 0.03, 0.01, 0.02).rot("z", 0), pivot=p, tone=0.7)
    d.add("grip", FP([(1.02, -0.12), (1.02, 0.12), (0.86, 0.1), (0.86, -0.1)], 0.07, 0.03, 0.04), pivot=p)
    d.add("glow", ico(0.1, 1).move(0.05, 0.94, 0), pivot=p)
    TB(d, "trim", [(0.08 * math.cos(i * 1.2), 0.5 + 0.03 * i, 0.09 * math.sin(i * 1.2)) for i in range(7)], 0.02, 3)
    points(d, 0.5, 1.4)


@w("good_kettle", "vessel", 1)
def _(d):  # it has been on for forty years and never once boiled dry
    LA(d, "blade", [(-0.46, 0.36), (-0.42, 0.44), (-0.26, 0.48), (-0.04, 0.42), (0.12, 0.27), (0.16, 0.28)], 11)
    LA(d, "blade", [(0.17, 0.26), (0.24, 0.2), (0.29, 0.06)], 11, tone=0.85)
    LA(d, "wood", [(0.28, 0.035), (0.32, 0.07), (0.38, 0.07), (0.42, 0.03)], 8)
    TB(d, "blade", [(-0.24, -0.4), (-0.12, -0.6), (0.1, -0.68), (0.2, -0.78)], [0.13, 0.1, 0.075, 0.07], 7)
    TB(d, "trim", C((0.08, -0.32), (0.44, -0.36), (0.66, 0.0), (0.44, 0.36), (0.08, 0.32), n=2), 0.032, 5)
    d.add("wood", grip(0.44, 0.06, 4, 7).rot("x", 90).move(y=0.62))
    d.add("dark", lathe([(-0.47, 0.375), (-0.4, 0.45), (-0.36, 0.455)], 11), tone=0.5)
    p = FL(d, "Shards", (0, 0.3, -0.8), sway=(5, 0, 7), bob=0.05, period=2.2)
    for k, (z, h) in enumerate(((-0.82, 0.42), (-0.92, 0.3))):
        TB(d, "glow", [(0.03 * k, 0.26 + h * u, z + 0.07 * math.sin(5 * u + k)) for u in (0, 0.25, 0.5, 0.75, 1)], [0.004, 0.028, 0.034, 0.022, 0.003], 5, pivot=p)
    d.point("Tip", (0, 0.5, 0)).point("Core", (0, 0.1, 0))


@w("goose_herds_crook", "rod", 1)
def _(d):  # a tall ash crook, a goose bell under the bend
    top = PO(d, 1.8, 1.9, 0.075, off=0.85)
    P = C((top - 0.05, 0.0), (top + 0.45, 0.02), (top + 0.86, -0.12), (top + 0.94, -0.42), (top + 0.68, -0.62), (top + 0.42, -0.5), (top + 0.4, -0.34), n=2)
    TB(d, "wood", P, [0.082 - 0.003 * i for i in range(len(P))], 7)
    d.add("trim", ico(0.075, 1).move(0, top + 0.4, -0.31))
    LA(d, "trim", [(top - 0.1, 0.1), (top - 0.06, 0.115), (top + 0.04, 0.115), (top + 0.08, 0.1)], 7)
    p = FL(d, "Lamp", (0, top + 0.88, -0.24), sway=(14, 0, 8), period=1.8, level=(0, -1, 0))
    TB(d, "trim", [(top + 0.84, -0.24), (top + 0.66, -0.24)], 0.016, 3, pivot=p)
    LA(d, "blade", [(-0.3, 0.13), (-0.26, 0.115), (-0.1, 0.09), (-0.02, 0.03)], 8, at=(0, top + 0.7, -0.24), pivot=p)
    d.add("glow", ico(0.05, 0).move(0, top + 0.38, -0.24), pivot=p)
    d.soft.add("cloth")
    PL(d, "cloth", ST(C((top, 0.09), (top - 0.2, 0.2), (top - 0.44, 0.14)), [0.05, 0.05, 0.045, 0.04, 0.0]), 0.01, 0.012, 0.008, wear=False)
    d.point("Star", (0, top + 0.6, -0.3)).point("Core", (0, top + 0.6, -0.3)).point("Tip", (0, top + 0.95, -0.2))


@w("fence_post", "greatsword", 1)
def _(d):  # two pickets, a rail and the wire that was on them
    G = 0.8
    put_grip(d, 1, -G, G, 0.1)
    PM(d, "block", -G)
    BX(d, "wood", (0.2, 0.2, 1.0), (0, 0.92, 0), 0.03)
    BL(d, [(0.9, -0.36), (0.9, -0.02), (4.0, -0.02), (4.4, -0.19), (4.0, -0.36)][::-1], 0.08, 0.03, 0.05)
    BL(d, [(0.9, 0.06), (0.9, 0.36), (3.0, 0.36), (3.34, 0.21), (3.0, 0.06)][::-1], 0.08, 0.03, 0.05)
    BX(d, "wood", (0.22, 0.24, 0.9), (0, 2.4, 0.0), 0.03, tone=0.8)
    for y in (0.92, 2.4):
        for z in (-0.2, 0.2):
            d.add("trim", ico(0.05, 0).move(0.12, y, z) + ico(0.05, 0).move(-0.12, y, z))
    W_ = [(0.13 * math.cos(a), 3.0 + 0.09 * a, -0.19 + 0.22 * math.sin(a)) for a in [i * 0.7 for i in range(14)]]
    TB(d, "trim", W_, 0.018, 3)
    for i in range(1, 14, 3):
        x, y, z = W_[i]
        d.add("trim", gem(0.03, 0.2, 0.03, 4).rot("x", 40 * i).move(x, y, z))
    points(d, 1.2, 4.4, -0.3, -0.19)
    d.point("OffGrip", (0, -0.55, 0))


@w("gleaners_cradle", "scythe", 1)
def _(d):  # a cradle scythe: the blade below, four wooden fingers above to catch what falls
    TB(d, "wood", C((-1.9, 0.1), (-0.6, 0.0), (0.9, 0.02), (2.7, 0.0), n=2), [0.08, 0.085, 0.085, 0.085, 0.085, 0.08, 0.075], 7)
    put_grip(d, 1, -0.5, 0.6, 0.1)
    d.point("OffGrip", (0, 1.4, 0))
    d.add("wood", lathe([(0.05, 0.05), (0.32, 0.055), (0.36, 0.04)], 6).rot("x", 90).move(0, 1.4, 0.04))
    y = 2.62
    BL(d, ST(C((y, 0.1), (y + 0.06, -0.5), (y - 0.1, -1.2), (y - 0.5, -1.8)), [0.08, 0.11, 0.12, 0.11, 0.09, 0.06, 0.0]), 0.035, 0.05)
    for k in range(3):
        L = 1.35 - 0.16 * k
        TB(d, "wood", C((y - 0.32 - 0.24 * k, 0.0), (y - 0.26 - 0.24 * k, -0.5 * L), (y - 0.5 - 0.24 * k, -L)), [0.035, 0.034, 0.032, 0.03, 0.012], 4, tone=0.85)
    TB(d, "wood", [(y - 0.02, -0.42), (y - 0.84, -0.46)], 0.028, 4, tone=0.7)
    BX(d, "trim", (0.17, 0.22, 0.22), (0, y, 0.0), 0.03)
    d.soft.add("cloth")
    PL(d, "cloth", ST([(y - 0.95, 0.06), (y - 1.2, 0.2), (y - 1.46, 0.16)], [0.05, 0.05, 0.0]), 0.01, 0.012, 0.008, wear=False)
    points(d, y, y - 0.5, -0.4, -1.78)


# ── D ─────────────────────────────────────────────────────────────────────────
@w("street_lid", "roundshield", 2)
def _(d):  # a manhole cover: a grid of cast squares, two holes to lift it by, a crowbar to do it with
    put_grip(d, 2, -0.52, 0.52, 0.08)
    TB(d, "blade", C((-0.86, 0.12), (-0.66, 0.0), (0.4, 0.0), (1.4, 0.0), (1.72, -0.06), (1.8, -0.26), (1.66, -0.42), n=2), [0.03, 0.06, 0.07] + [0.075] * 7 + [0.07, 0.06, 0.02], 6)
    points(d, 0.7, 1.75, 0, -0.3)
    d.info.update({"maxblocks": 14})
    o = NG(24, 1.08)
    SH(d, o, 0.1, 0.06, 0.07, holes=[NG(8, 0.075, 0.74, 0), NG(8, 0.075, -0.74, 0)], curve=0.0)
    RIM(d, o, 0.1, 0.07, 0.07, g="blade")
    for i in range(7):
        for j in range(7):
            y, z = (i - 3) * 0.24, (j - 3) * 0.24
            if y * y + z * z < 0.68 and not (abs(z) < 0.1 and abs(y) > 0.6) and not (abs(y) < 0.3 and abs(z) < 0.3):
                SF(d, "trim", [(y - 0.08, z - 0.08), (y - 0.08, z + 0.08), (y + 0.08, z + 0.08), (y + 0.08, z - 0.08)][::-1], 0.095, 0.03, 0.02, 0.014, wear=False)
    SF(d, "trim", NG(16, 0.3), 0.095, 0.045, 0.03, 0.02)
    SF(d, "glow", STAR(3, 0.07, 0.2, 0, 0, 0), 0.135, 0.02, 0.012, 0.01, wear=False)


@w("bent_street_sign", "boomerang", 2)
def _(d):  # ONE WAY, and it did come back
    HI(d, 0.4, 0.08, pom=False)
    o = [(0.36, 0.17), (0.36, -0.17), (1.02, -0.2), (1.02, -0.86), (0.76, -0.86), (1.2, -1.46), (1.64, -0.86), (1.4, -0.86), (1.4, 0.17)]
    BL(d, o, 0.045, 0.03, 0.025)
    i_ = inset(o, 0.055)
    d.add("trim", plate(o, 0.012, 0.055, 0.045, [i_], hole_bevel=0.012))
    LN(d, [(0.52, -0.02), (1.2, -0.02), (1.2, -1.12)], x=0.046, w=0.075)
    for y, z in ((0.44, 0.1), (1.3, 0.08)):
        d.add("cap", ico(0.04, 0).move(0.06, y, z) + ico(0.04, 0).move(-0.06, y, z))
    PL(d, "cap", [(-0.38, 0.11), (-0.38, -0.11), (-0.54, -0.1), (-0.54, 0.1)], 0.02, 0.05, 0.03)
    points(d, 0.7, 1.2, 0, -1.44)


@w("fairground_sparkler", "wand", 2)
def _(d):  # paid for with the last coin; it has never burned down
    HI(d, 0.42, 0.066, pom="ring")
    LA(d, "wood", [(0.4, 0.05), (1.0, 0.05), (1.02, 0.024), (1.36, 0.022)], 7)
    TB(d, "trim", [(0.052 * math.cos(u * 14), 0.44 + 0.54 * u, 0.052 * math.sin(u * 14)) for u in [i / 16 for i in range(17)]], 0.016, 4)
    p = FL(d, "Core", (0, 1.5, 0), spin=(0, 0, 0), sway=(0, 0, 14), bob=0.03, period=0.9)
    d.add("glow", ico(0.12, 1).move(y=1.5), pivot=p)
    rng = random.Random(9)
    n = 26
    for i in range(n):
        u = 1 - 2 * (i + 0.5) / n
        a = 2.39996 * i
        r = math.sqrt(1 - u * u)
        v = np.array([r * math.cos(a), u, r * math.sin(a)])
        L = 0.3 + 0.26 * rng.random() + (0.12 if i % 4 == 0 else 0)
        c = np.array([0, 1.5, 0])
        d.add("glow", tube([tuple(c + v * 0.1), tuple(c + v * L * 0.6 + 0.002), tuple(c + v * L)], [0.016, 0.012, 0.003], 3), pivot=p, tone=0.8 + 0.2 * (i % 2))
        if i % 4 == 0:
            d.add("glow", FP(STAR(4, 0.02, 0.06), 0.012, 0.01, 0.006).move(*(c + v * (L + 0.04))), pivot=p)
    d.point("Star", (0, 1.5, 0))
    points(d, 0.7, 2.0)


@w("padlock_flail", "flail", 2)
def _(d):  # the lock off a gate that should have stayed shut
    HI(d, 0.52, 0.088, pom="ring")
    LA(d, "wood", [(0.49, 0.08), (1.0, 0.076)], 7)
    LA(d, "trim", [(0.88, 0.1), (1.04, 0.1), (1.08, 0.04)], 7)
    p = FL(d, "Ball", (0, 1.06, 0), sway=(9, 0, 7), period=2.2, level=(0, 0.2, -0.98))
    d.add("trim", chain([(0, 1.06, 0), (0, 1.08, -0.3), (0, 1.04, -0.56)], 0.17, 0.026, 3, 6), pivot=p)
    d.add("trim", tube([(0, 1.24, -1.0), (0, 1.24, -0.76), (0, 1.2, -0.6), (0, 1.04, -0.54), (0, 0.88, -0.6), (0, 0.84, -0.76), (0, 0.84, -1.0)], 0.055, 6), pivot=p)
    d.add("blade", box(0.3, 0.76, 0.62, 0.07).move(0, 1.04, -1.24), pivot=p, wear=wearing(2))
    for y in (0.72, 1.36):
        d.add("trim", box(0.34, 0.09, 0.64, 0.02).move(0, y, -1.24), pivot=p)
    for s in (1, -1):
        d.add("glow", FP([(0.1, -0.1), (0.04, -0.16), (-0.04, -0.16), (-0.1, -0.1), (-0.1, -0.03), (-0.04, 0.03), (-0.07, 0.2), (0.07, 0.2), (0.04, 0.03), (0.1, -0.03)][::-1], 0.02, 0.01, 0.012).move(0.155 * s, 1.04, -1.24), pivot=p)
    points(d, 0.9, 1.04, 0, -1.56)


# ── C ─────────────────────────────────────────────────────────────────────────
@w("antler_axe", "axe", 3)
def _(d):  # shed by something that comes back every autumn to see what became of it
    HI(d, 0.52, 0.088, pom="claw")
    TB(d, "wood", [(0.48, 0), (0.9, 0.05), (1.3, 0.0), (1.8, 0.03)], [0.088, 0.086, 0.09, 0.075], 7)
    y = 1.42
    BL(d, Q([(0.24, -0.06), (0.34, -0.34), (0.54, -0.62), (0.2, -0.74), (-0.14, -0.7), (-0.46, -0.5), (-0.2, -0.32), (-0.2, -0.06)], y), 0.07, 0.09, 0.008)
    beam = C((y - 0.14, 0.08), (y + 0.16, 0.36), (y + 0.62, 0.5), (y + 1.1, 0.34), n=2)
    TB(d, "trim", beam, [0.085, 0.08, 0.074, 0.066, 0.056, 0.04, 0.008], 6)
    for a, b, c_ in (((y + 0.16, 0.36), (y + 0.2, 0.62), (y + 0.42, 0.78)), ((y + 0.46, 0.47), (y + 0.56, 0.7), (y + 0.86, 0.8)), ((y + 0.3, 0.42), (y + 0.52, 0.2), (y + 0.86, 0.14)), ((y + 0.72, 0.48), (y + 0.86, 0.28), (y + 1.16, 0.1))):
        SP(d, "trim", [a, b, c_], 0.12, 0.1, wear=False)
    for k in range(3):
        BX(d, "grip", (0.22, 0.07, 0.24), (0, y - 0.16 + 0.15 * k, 0.0), 0.02, rot=(("x", 14 - 14 * k),))
    LN(d, C((y + 0.34, -0.54), (y + 0.02, -0.56), (y - 0.26, -0.46)), x=0.06, w=0.035)
    GM(d, y, -0.2, 0.075, 0.07, 1.2)
    points(d, y - 0.35, y + 0.4, -0.6, -0.68)


@w("skiff_anchor", "chainblade", 3)
def _(d):  # a boat's anchor with its flukes put to a grindstone
    HI(d, r=0.082, pom="ring")
    LA(d, "trim", [(0.48, 0.09), (0.58, 0.12), (0.66, 0.06)], 7)
    d.add("trim", chain([(0, 0.6, 0), (0, 0.96, 0.12), (0, 1.42, -0.06), (0, 1.8, 0.0)], 0.19, 0.03, 3, 6))
    y = 1.86
    RG(d, 0.12, 0.05, 0.05, y=y, axis="x", g="blade", n=10)
    LA(d, "blade", [(y + 0.1, 0.06), (y + 0.2, 0.08), (y + 1.2, 0.075), (y + 1.42, 0.09)], 6)
    d.add("wood", lathe([(-0.5, 0.045), (0.0, 0.07), (0.5, 0.045)], 7).rot("z", 90).move(y=y + 0.3))
    for s in (1, -1):
        d.add("blade", horn([(0, y + 1.34, 0.0), (0, y + 1.28, 0.36 * s), (0, y + 0.98, 0.66 * s), (0, y + 0.66, 0.78 * s)], [0.17, 0.17, 0.14, 0.03], [0.13, 0.13, 0.1, 0.02]), wear=wearing(3))
        BL(d, [(a, b * s) for a, b in [(y + 1.0, 0.56), (y + 0.98, 0.98), (y + 0.42, 0.84), (y + 0.8, 0.5)]][::s], 0.05, 0.06)
    BL(d, S((y + 1.3, 0.14), (y + 1.46, 0.13), (y + 1.78, 0.0)), 0.06, 0.07)
    p = FL(d, "Tassel", (0, y + 0.3, 0.0), sway=(9, 0, 9), period=2.2)
    d.col("weed", (70, 130, 104))
    d.soft.add("weed")
    for x, L in ((0.3, 0.6), (-0.36, 0.44)):
        d.add("weed", FP(ST([(0, 0), (-L * 0.4, 0.05), (-L * 0.7, -0.03), (-L, 0.03)], [0.03, 0.045, 0.04, 0.0]), 0.01, 0.01, 0.006).move(x, y + 0.28, 0.06), pivot=p)
    GM(d, y + 1.2, 0, 0.07, 0.07, 1.2)
    points(d, 1.0, y + 1.78)


@w("nave_candlestick", "scepter", 3)
def _(d):  # three branches, three flames: nobody remembers lighting it
    HI(d, 0.52, 0.08, pom="disc")
    LA(d, "blade", [(0.5, 0.09), (0.58, 0.15), (0.64, 0.07), (0.9, 0.06), (0.98, 0.11), (1.04, 0.06), (1.3, 0.06)], 8)
    wax = (250, 240, 214)
    d.col("wax", wax)
    p = FL(d, "Shards", (0, 1.7, 0), sway=(5, 0, 5), period=1.1)
    for z, y in ((0.0, 1.34), (0.48, 1.14), (-0.48, 1.14)):
        if z:
            TB(d, "blade", C((0.98, 0.0), (0.86, z * 0.55), (0.96, z * 0.98), (y, z), n=2), 0.04, 6)
        LA(d, "blade", [(y - 0.04, 0.05), (y, 0.15), (y + 0.03, 0.16), (y + 0.05, 0.1)], 9, at=(0, 0, z))
        h = 0.46 if z == 0 else 0.34
        LA(d, "wax", [(y + 0.03, 0.09), (y + 0.06, 0.075), (y + h - 0.02, 0.07), (y + h, 0.05)], 8, at=(0, 0, z), wear=False)
        for a, L in ((20, 0.2), (150, 0.12), (260, 0.26)):
            d.add("wax", gem(0.05, L, 0.05, 5, low=0.25).move(0.07, y + h - L * 0.42, 0).rot("y", a).move(z=z))
        d.add("glow", lathe([(y + h, 0.012), (y + h + 0.05, 0.055), (y + h + 0.13, 0.045), (y + h + 0.3, 0.002)], 6).move(z=z), pivot=p)
    d.point("Star", (0, 1.98, 0)).point("Core", (0, 1.9, 0))
    points(d, 0.9, 2.1)


# ── B ─────────────────────────────────────────────────────────────────────────
@w("wardrobe_shears", "hookswords", 4)
def _(d):  # a costume-maker's shears, one pair in each hand: shut they are a sword, open they are the end of an argument
    s_ = 1
    put_grip(d, 4, -0.46, 0.42, 0.078)
    # (the bows: the hand's own ring, and the one behind it)
    d.add("trim", tube([(0, y, z) for y, z in C((0.5, -0.02), (0.36, -0.3), (-0.1, -0.44), (-0.5, -0.32), (-0.62, -0.06), (-0.5, 0.06), n=2)], [0.045, 0.05, 0.055, 0.058, 0.058, 0.055, 0.05, 0.05, 0.05, 0.048, 0.045], 6), wear=0.011)
    half = [(0.44, 0.1), (0.5, -0.1), (0.8, -0.15), (1.1, -0.17), (3.0, -0.05), (3.12, 0.02), (1.1, 0.08), (0.8, 0.13)]
    for nm, x, tn in (("ShiftA", 0.04, 1.0), ("ShiftB", -0.04, 0.8)):
        p = FL(d, nm, (0, 0.8, 0))
        o = half if nm == "ShiftA" else [(y, -z) for y, z in half][::-1]
        g = relief(o, [(q[0], q[1], 0.034) for q in (best_inset(o, 0.06) or o)], [], [], rim=0.012)
        d.add("blade", g.move(x=x), pivot=p, tone=tn, wear=wearing(4))
        z0 = -0.1 if nm == "ShiftA" else 0.1
        d.add("glow", ribs([[(0.036, 1.1, z0 * 0.4), (0.036, 2.9, z0 * -0.1)]], 0.02, 0.008).move(x=x), pivot=p)
        if nm == "ShiftB":
            d.add("trim", tube([(x, y, z) for y, z in C((0.7, 0.08), (0.5, 0.28), (0.14, 0.4), (-0.24, 0.34), (-0.34, 0.14), (-0.1, 0.1), (0.3, 0.12), n=2)], 0.04, 6), pivot=p)
    d.add("cap", lathe([(-0.12, 0.05), (-0.1, 0.1), (0.1, 0.1), (0.12, 0.05)], 8).rot("z", 90).move(y=0.8), wear=0.01)
    d.add("glow", ico(0.05, 0).move(0.12, 0.8, 0) + ico(0.05, 0).move(-0.12, 0.8, 0))
    p = FL(d, "Tassel", (0, -0.6, 0.0), sway=(12, 0, 8), period=1.9)
    d.soft.add("cloth")
    for z, L in ((0.0, 0.62), (0.1, 0.46)):
        PL(d, "cloth", ST(C((-0.6, z), (-0.8, z + 0.1), (-0.6 - L, z + 0.02)), [0.03, 0.045, 0.045, 0.04, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, 0.9, 3.12)


@w("field_guide", "codex", 4)
def _(d):  # everything it has met is drawn in it; every new thing puts out another marker
    open_book(d, 0.84, 1.04, 0.1, gl=False, leaves=3)
    ink = lambda s, *ln: d.add("dark", (lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.05))(ribs([[(0.06, *p) for p in l] for l in ln], 0.02, 0.008, two=False)), tone=0.4)
    # (a beetle on one page, a claw on the other)
    ink(1, A(0.12, 0.42, 0.16, 0, 360, 10), [(0.28, 0.42), (-0.06, 0.42)], [(0.2, 0.28), (0.3, 0.16)], [(0.1, 0.26), (0.08, 0.14)], [(0.2, 0.56), (0.3, 0.68)], [(0.1, 0.58), (0.08, 0.7)], [(-0.24, 0.2), (-0.24, 0.68)], [(-0.34, 0.2), (-0.34, 0.56)])
    ink(-1, C((0.34, 0.24), (0.1, 0.36), (-0.1, 0.62)), C((0.36, 0.4), (0.14, 0.52), (0.02, 0.7)), [(-0.2, 0.2), (-0.2, 0.64)], [(-0.3, 0.2), (-0.3, 0.5)])
    cols = ((236, 92, 84), (250, 180, 70), (120, 200, 110), (90, 170, 240), (170, 120, 230), (250, 236, 200))
    for i, c in enumerate(cols):
        g = "tab%d" % i
        d.col(g, c)
        d.soft.add(g)
        s = 1 if i % 2 else -1
        k = i // 2
        nm = "Grow%d" % (i + 1)
        p = FL(d, nm, (0, 0, 0))
        q = FP([(0.3, 0.2 + 0.2 * k), (0.3, 0.32 + 0.2 * k), (0.5, 0.32 + 0.2 * k), (0.56, 0.26 + 0.2 * k), (0.5, 0.2 + 0.2 * k)], 0.012, 0.012, 0.01)
        d.add(g, (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.03), pivot=p)
    LA(d, "trim", [(-0.58, 0.03), (-0.54, 0.07), (0.54, 0.07), (0.58, 0.03)], 7, at=(0.05, 0, 0))
    p = FL(d, "Lamp", (0.08, -0.5, 0.0), sway=(10, 0, 8), period=2.2, level=(0, -1, 0))
    TB(d, "trim", [(0.08, -0.5, 0), (0.1, -0.74, 0.02)], 0.014, 3, pivot=p)
    d.add("trim", hoop(0.17, 0.05, 0.04, 14, axis="x").move(0.1, -0.94, 0.02), pivot=p, wear=0.01)
    d.add("glow", FP(NG(12, 0.15), 0.03, 0.04, 0.008).move(0.1, -0.94, 0.02), pivot=p, tone=0.8)
    d.add("grip", lathe([(-0.4, 0.03), (-0.34, 0.045), (-0.18, 0.03)], 6).move(0.1, -0.94, 0.02), pivot=p)
    d.point("Core", (0.1, 0.1, 0)).point("Tip", (0, 0.6, 0)).point("Halo", (0, 0.1, 0))


@w("toadstool_parasol", "parasol", 4)
def _(d):  # it was a mushroom until it was picked; it still thinks it is
    d.soft |= {"gill"}
    d.col("gill", (244, 226, 200)).col("spot", (255, 246, 232))
    HI(d, r=0.078, pom="ball")
    TB(d, "gill", [(0.48, 0.0), (1.0, 0.05), (1.6, 0.0), (2.2, 0.03)], [0.085, 0.07, 0.075, 0.09], 8)
    d.add("gill", lathe([(1.02, 0.09), (0.94, 0.26), (0.98, 0.27), (1.1, 0.1)], 10))
    n = 14
    d.add("blade", lathe([(1.92, 0.98), (1.98, 1.04), (2.1, 1.0), (2.34, 0.8), (2.54, 0.5), (2.64, 0.22), (2.68, 0.02)], n), wear=None)
    d.add("gill", lathe([(2.16, 0.1), (2.0, 0.6), (1.93, 0.97)], n), tone=0.8)
    for i in range(n):
        d.add("gill", FP([(0.0, 0.12), (-0.1, 0.5), (-0.16, 0.92), (0.02, 0.9), (0.14, 0.3)], 0.012, 0.01, 0.008).move(y=2.05).rot("y", 360 / n * i))
    for a, r_, y, q in ((0, 0.62, 2.45, 0.15), (72, 0.66, 2.42, 0.11), (140, 0.56, 2.48, 0.14), (215, 0.64, 2.43, 0.16), (290, 0.6, 2.46, 0.12), (36, 0.92, 2.2, 0.09), (108, 0.9, 2.22, 0.12), (180, 0.92, 2.2, 0.1), (252, 0.9, 2.22, 0.1), (324, 0.92, 2.2, 0.12), (10, 0.1, 2.67, 0.16)):
        t_ = 34 if r_ < 0.3 else 48 if r_ < 0.8 else 66
        d.add("spot", lathe([(-0.02, q), (0.035, q * 0.75), (0.05, 0.01)], 7).rot("z", -(0 if r_ < 0.3 else t_ - 12)).move(r_, y - 0.01, 0).rot("y", a))
    p = FL(d, "Shards", (0, 1.7, 0), sway=(0, 14, 0), bob=0.1, period=3.4)
    for a, r_, y in ((20, 0.6, 1.66), (120, 0.74, 1.5), (200, 0.5, 1.36), (300, 0.7, 1.6), (260, 0.34, 1.2)):
        d.add("glow", ico(0.032, 0).move(r_, y, 0).rot("y", a), pivot=p)
    points(d, 0.9, 2.68)
    d.point("Core", (0, 2.2, 0))


@w("mainspring_bow", "compound", 4)
def _(d):  # wound once, by somebody who isn't here any more; it has nine hundred years left on the spring
    H, zs = 1.62, 0.48
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    ro = [(0.2, 0.1), (0.24, -0.12), (0.5, -0.34), (0.9, -0.38), (1.06, -0.24), (0.94, -0.1), (0.6, -0.12), (0.46, 0.06)]
    BOTH(d, "blade", FP(ro, 0.07, 0.03, 0.035, [NG(8, 0.075, 0.74, -0.24)]))
    LIMB(d, [(0.98, -0.24), (1.3, -0.1), (H, 0.18)], [0.12, 0.11, 0.08], 0.16, "wood", wear=False)
    # (gears for cams, their teeth meshed with a small one)
    gear = lambda n, r0, r1, t, h=0.1: FP([p for i in range(n) for p in [(r_ * math.cos(math.radians(360 * (i + u) / n)), r_ * math.sin(math.radians(360 * (i + u) / n))) for u, r_ in ((0.0, r0), (0.12, r1), (0.42, r1), (0.54, r0))]], t, 0.02, t * 0.6, [NG(8, h)])
    for s in (1, -1):
        p = FL(d, "RingPivot" if s > 0 else "RingPivot2", (0, H * s, 0.24), spin=(26 * s, 0, 0))
        d.add("trim", gear(12, 0.22, 0.28, 0.045, 0.12).move(y=H * s, z=0.24), pivot=p, wear=0.01)
        d.add("glow", FP(NG(8, 0.06), 0.06, 0.02, 0.03).move(y=H * s, z=0.24), pivot=p)
        q = FL(d, "RingPivot3" if s > 0 else "RingPivot4", (0, (H - 0.33) * s, 0.06), spin=(-52 * s, 0, 0))
        d.add("cap", gear(8, 0.11, 0.155, 0.04, 0.05).move(y=(H - 0.33) * s, z=0.06), pivot=q)
    # (the mainspring, coiled in front of the hand)
    P = [((0.05 + 0.0125 * i) * math.cos(i * 0.55), (0.05 + 0.0125 * i) * math.sin(i * 0.55)) for i in range(26)]
    for s in (1, -1):
        d.add("trim", tube([(0.075 * s, y + 0.44, z - 0.12) for y, z in P], 0.02, 4))
    d.add("trim", hoop(0.4, 0.07, 0.05, 20, axis="x").move(y=0.44, z=-0.12), wear=0.011)
    d.add("glow", ico(0.05, 0).move(0.08, 0.44, -0.12) + ico(0.05, 0).move(-0.08, 0.44, -0.12))
    d.add("dark", lathe([(-H, 0.01), (H, 0.01)], 4).move(x=0.05, z=0.1) + lathe([(-H, 0.01), (H, 0.01)], 4).move(x=-0.05, z=0.1))
    F.bow_string(d, H - 0.02, zs)
    F.arrow(d, 4, zs, 1.7)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.4)).point("Core", (0, 0, 0))


# ── A ─────────────────────────────────────────────────────────────────────────
@w("lantern_on_a_chain", "kusarigama", 4)
def _(d):  # the grave-keeper's: a crow-billed hook, and the light he never let go out
    HI(d, r=0.08, pom="moon")
    d.add("wood", lathe([(0.48, 0.072), (1.16, 0.066)], 7))
    BX(d, "trim", (0.2, 0.24, 0.26), (0, 1.14, 0), 0.04)
    BL(d, [(1.02, 0.1), (1.3, 0.14), (1.52, 0.0), (1.62, -0.34), (1.5, -0.86), (1.14, -1.3), (0.62, -1.46), (0.98, -1.1), (1.16, -0.7), (1.2, -0.34), (1.06, -0.12)], 0.05, 0.08)
    for i in range(4):
        SP(d, "trim", [(1.46 - 0.05 * i, -0.04 - 0.2 * i), (1.72 - 0.06 * i, -0.06 - 0.24 * i), (1.86 - 0.1 * i, 0.08 - 0.26 * i)], 0.13, 0.05)
    LN(d, C((1.36, -0.06), (1.4, -0.44), (1.24, -0.88), (0.9, -1.24)), x=0.05, w=0.03)
    GM(d, 1.14, 0, 0.07, 0.11)
    p = FL(d, "Weight", (0, 0, 0), "L", sway=(8, 0, 6), period=2.4, level=(0, -1, 0))
    for k in range(2):
        r = 0.32 + 0.06 * k
        d.add("trim", chain([((k - 0.5) * 0.12, -0.1 - r + r * math.cos(a), r * 0.8 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]], 0.17, 0.02, 3, 6), "L", p)
    d.add("trim", chain([(0.05, -0.1, 0.06), (0.06, -0.86, 0.08)], 0.17, 0.022, 3, 6), "L", p)
    y = -1.36
    at = lambda g: g.move(0.06, y, 0.08)
    d.add("trim", at(hoop(0.09, 0.04, 0.035, 8, axis="x").move(y=0.46)), "L", p)
    d.add("blade", at(lathe([(0.24, 0.3), (0.3, 0.27), (0.4, 0.06)], 6)), "L", p, wear=wearing(4))
    d.add("blade", at(lathe([(-0.36, 0.2), (-0.3, 0.3), (-0.24, 0.3)], 6)), "L", p, wear=wearing(4))
    for k in range(6):
        d.add("trim", at(box(0.045, 0.5, 0.045).move(0.25, 0, 0).rot("y", 60 * k)), "L", p)
    d.add("glow", at(lathe([(-0.2, 0.06), (-0.1, 0.15), (0.02, 0.12), (0.2, 0.004)], 6)), "L", p)
    d.info["oneEdge"] = True
    # (the chain as a plain block too: without it the lantern floats below the hand)
    d.info["also"] = [("L", "trim", (0.055, -0.53, 0.07), (0.09, 0.96, 0.09), p)]
    points(d, 1.0, 0.7, -0.2, -1.42)


@w("bell_jelly_lamp", "thurible", 4)
def _(d):  # it swims beside you as if there were still sea there
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(9, 0, 7), period=3.0, level=(0, 1, 0))
    put_grip(d, 4, -0.3, 0.3, 0.078)
    PM(d, "drop", -0.3)
    for a in (0, 120, 240):
        d.add("trim", chain([(0.02, 0.32, 0), (0.16, 0.62, 0), (0.24, 0.92, 0)], 0.13, 0.016, 3, 6).rot("y", a), pivot=p)
    # (upside down in the hand's space: the lamp hangs, its bell toward the hand)
    n = 12
    y = 1.12
    d.add("glow", lathe([(y - 0.24, 0.02), (y - 0.2, 0.2), (y - 0.08, 0.38), (y + 0.1, 0.46), (y + 0.2, 0.44)], n), pivot=p, tone=0.82)
    d.add("blade", lathe([(y - 0.29, 0.03), (y - 0.26, 0.17), (y - 0.2, 0.24)], n), pivot=p, wear=wearing(4))
    for k in range(6):
        d.add("blade", tube([(0.2, y - 0.23, 0), (0.4, y - 0.08, 0), (0.48, y + 0.1, 0), (0.47, y + 0.22, 0)], [0.028, 0.026, 0.024, 0.02], 4).rot("y", 60 * k), pivot=p)
    fr = []
    for i in range(24):
        a = 2 * math.pi * i / 24
        r = 0.46 + 0.04 * (i % 2)
        fr.append((r * math.cos(a), y + 0.22 + 0.05 * (i % 2), r * math.sin(a)))
    d.add("trim", tube(fr, 0.028, 4, closed=True), pivot=p)
    q = FL(d, "Tassel", (0, y + 0.2, 0), sway=(8, 14, 8), period=2.0, level=(0, 1, 0))
    rng = random.Random(2)
    for i in range(9):
        a, L = 40 * i, 0.7 + 0.5 * rng.random()
        r = 0.34 if i % 2 else 0.18
        T = [(r + 0.05 * math.sin(6 * u + i), y + 0.14 + L * u, 0.05 * math.cos(5 * u + i)) for u in [k / 6 for k in range(7)]]
        d.add("glow" if i % 3 else "trim", tube(T, [0.026, 0.024, 0.022, 0.02, 0.016, 0.012, 0.003], 4).rot("y", a), pivot=q, tone=None if i % 3 == 0 else 0.9)
    d.point("Core", (0, y, 0))
    points(d, 0.6, y + 1.1)


# ── S ─────────────────────────────────────────────────────────────────────────
@w("first_key", "javelin", 5)
def _(d):  # every Gate is a copy of the first one, and so is every lock
    LA(d, "blade", [(-1.3, 0.05), (-1.24, 0.075), (2.3, 0.075), (2.36, 0.1)], 8)
    d.add("grip", grip(1.06, 0.095, 6, 8, y0=-0.53))
    for y in (-0.6, 0.62, 1.5):
        LA(d, "trim", [(y - 0.08, 0.09), (y - 0.04, 0.14), (y + 0.04, 0.14), (y + 0.08, 0.09)], 8)
    # (the bow: a ring of three rings, a small Gate standing open in the middle)
    y = -1.5
    for a in (180, 60, 300):
        c = (y + 0.34 * math.cos(math.radians(a)), 0.34 * math.sin(math.radians(a)))
        PL(d, "trim", NG(14, 0.3, *c), 0.03, 0.085, 0.04, [NG(14, 0.18, *c)])
        GM(d, c[0], c[1], 0.05, -0.02, 1.0, set_=False)
    PL(d, "trim", NG(16, 0.27, y, 0), 0.03, 0.1, 0.05, [NG(16, 0.17, y, 0)])
    p = FL(d, "Core", (0, y, 0), spin=(0, 40, 0), period=3)
    d.add("glow", gem(0.16, 0.34, 0.16, 6).move(y=y), pivot=p)
    # (the bit: a gate's skyline for teeth)
    BL(d, [(1.62, -0.06), (1.62, -0.5), (1.74, -0.5), (1.74, -0.72), (1.92, -0.72), (1.92, -0.44), (2.02, -0.44), (2.02, -0.8), (2.2, -0.8), (2.2, -0.56), (2.3, -0.56), (2.3, -0.06)], 0.06, 0.035, 0.02, holes=[NG(6, 0.07, 1.96, -0.24)])
    BL(d, [(1.8, 0.06), (1.8, 0.34), (1.9, 0.34), (1.9, 0.5), (2.06, 0.5), (2.06, 0.3), (2.2, 0.3), (2.2, 0.06)][::-1], 0.06, 0.035, 0.02)
    RB(d, S((2.3, 0.08), (2.5, 0.2), (2.72, 0.13), (3.6, 0.0)), [(2.4, 0, 0.09), (2.6, 0, 0.1), (3.3, 0, 0.04)])
    LN(d, [(0.72, 0), (1.42, 0)], x=0.074, w=0.04)
    LN(d, [(2.6, 0), (3.3, 0)], x=0.09, w=0.03)
    # (three small ones on a ring of light, going round it)
    q = FL(d, "RingPivot", (0, 1.06, 0), spin=(0, 70, 0), bob=0.05, period=3)
    d.add("glow", hoop(0.42, 0.025, 0.02, 20).move(y=1.06), pivot=q)
    for i in range(3):
        k = hoop(0.055, 0.03, 0.025, 7, axis="x").move(y=0.1) + box(0.025, 0.2, 0.03).move(y=-0.05) + box(0.02, 0.05, 0.08).move(y=-0.12, z=-0.04)
        d.add("trim", k.move(x=0.42, y=0.94).rot("y", 120 * i), pivot=q)
    points(d, 1.7, 3.6)

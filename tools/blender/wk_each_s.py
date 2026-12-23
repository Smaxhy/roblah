"""WEAPON KIT, THE S WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403


# ── swords ────────────────────────────────────────────────────────────────────
@w("starfall_edge", "sword")
def _(d):  # a falling star: its burning head at the guard, its tail the blade, breaking into sparks
    HI(d)
    PL(d, "trim", STAR(4, 0.12, 0.62, 0.78, 0, 45), 0.05, 0.13, 0.03)
    PL(d, "trim", STAR(4, 0.13, 0.4, 0.78, 0, 0), 0.04, 0.16, 0.05)
    GM(d, 0.78, 0, 0.13, 0.15, 1.2)
    BL(d, [(0.95, -0.15), (1.2, -0.12), (1.55, -0.2), (1.62, -0.36), (1.95, -0.19), (2.6, -0.15), (2.66, -0.29), (3.0, -0.12), (3.5, -0.09), (4.05, 0.02), (3.4, 0.12), (2.9, 0.13), (2.7, 0.3), (2.45, 0.16), (1.9, 0.18), (1.7, 0.34), (1.4, 0.19), (1.15, 0.12), (0.95, 0.15)], 0.065, 0.1)
    IN(d, [(1.1, 0), (1.4, -0.06), (2.4, -0.045), (3.55, 0.012), (2.4, 0.05), (1.4, 0.06)], 0.064)
    p = FL(d, "Shards", spin=(0, 0, 0), bob=0.05, period=2.6)
    for y, z, h in ((3.3, -0.3, 0.2), (3.75, 0.2, 0.17), (2.95, 0.4, 0.15)):
        GE(d, (0.08, h), (0, y, z), 4, pivot=p)
    points(d, 1.2, 4.05)


@w("astral_spellblade", "spellblade")
def _(d):  # a slice of night cut out of the sky: a crescent back, a window full of stars
    HI(d)
    GD(d, [(0.5, 0), (0.5, 0.3), (0.42, 0.5), (0.62, 0.62), (0.78, 0.44), (0.72, 0.2), (0.9, 0.0)])
    o = [(0.8, -0.16), (1.1, -0.2), (1.7, -0.36), (2.5, -0.36), (3.2, -0.2), (3.8, 0.14), (3.1, 0.2), (2.75, 0.12), (2.7, 0.3), (2.3, 0.22), (1.6, 0.2), (1.2, 0.32), (1.1, 0.15), (0.8, 0.15)]
    win = [(1.3, -0.02), (1.75, -0.17), (2.45, -0.18), (3.0, -0.08), (2.5, 0.03), (1.8, 0.08)]
    BL(d, o, 0.06, 0.07, holes=[win])
    d.add("dark", box(0.03, 1.8, 0.3).move(y=2.1, z=-0.05))
    for y, z, r in ((1.5, -0.03, 0.05), (1.78, -0.1, 0.035), (1.95, 0.02, 0.06), (2.25, -0.11, 0.04), (2.5, -0.03, 0.065), (2.78, -0.08, 0.035)):
        d.add("glow", star(4, r * 0.3, r, 0.02, up=r * 1.7).move(x=0.012, y=y, z=z) + star(4, r * 0.3, r, 0.02, up=r * 1.7).scale(-1, 1, 1).move(x=-0.012, y=y, z=z))
    LN(d, [(1.5, -0.03), (1.78, -0.1), (1.95, 0.02), (2.25, -0.11), (2.5, -0.03), (2.78, -0.08)], x=0.018, w=0.012, lift=0.006)
    GM(d, 0.68, 0, 0.09, 0.09)
    p = FL(d, "Shards", (0, 3.2, -0.02), sway=(0, 0, 6), bob=0.05, period=3.4)
    for y, z, h in ((3.62, -0.2, 0.22), (3.95, -0.02, 0.18)):
        GE(d, (0.1, h), (0, y, z), 4, pivot=p, g="blade")
    points(d, 1.0, 3.8, -0.2, 0.14)


@w("tempest_falchion", "falchion")
def _(d):  # its back is a thunderbolt, its belly a rising squall
    HI(d)
    GD(d, [(0.5, 0), (0.48, 0.25), (0.34, 0.45), (0.6, 0.36), (0.8, 0.5), (0.74, 0.2), (0.8, 0)])
    BL(d, [(0.76, 0.13), (0.76, -0.13), (1.3, -0.16), (1.9, -0.28), (2.5, -0.5), (3.0, -0.5), (3.45, -0.24), (3.85, 0.4), (3.3, 0.16), (3.36, 0.42), (2.7, 0.12), (2.78, 0.38), (2.1, 0.1), (2.16, 0.32), (1.5, 0.12)], 0.064, 0.09)
    bolt = [(0.95, 0.0), (1.45, -0.09), (1.4, 0.0), (2.05, -0.14), (1.98, -0.02), (2.7, -0.26), (2.6, -0.1), (3.2, -0.16)]
    LN(d, bolt, x=0.064, w=0.055, lift=0.014)
    LN(d, [(2.0, -0.13), (2.2, -0.24)], [(2.65, -0.22), (2.85, -0.38)], w=0.025)
    GM(d, 0.64, 0, 0.085, 0.1)
    points(d, 1.0, 3.85, -0.2, 0.3)


@w("starneedle", "rapier")
def _(d):  # one ray of light let out of a star: its guard is the star, seen from the front
    HI(d, r=0.075)
    LA(d, "trim", [(0.46, 0.09), (0.52, 0.2), (0.57, 0.2), (0.66, 0.06)], 8)
    s = plate(STAR(8, 0.16, 0.5, 0, 0, 0), 0.035, 0.05, 0.012).rot("z", 90)
    s2 = plate(STAR(4, 0.12, 0.7, 0, 0, 45), 0.035, 0.035, 0.012).rot("z", 90)
    d.add("trim", s.move(y=0.6) + s2.move(y=0.63), wear={"w": 0.011, "least": 0.12})
    for a in (0, 180):
        TB(d, "trim", [(0, 0.58, 0.44), (0, 0.3, 0.5), (0, -0.1, 0.4), (0, -0.46, 0.14)] if a == 0 else [(0, 0.58, -0.44), (0, 0.38, -0.48), (0, 0.2, -0.4)], [0.034, 0.03, 0.026, 0.02] if a == 0 else [0.034, 0.028, 0.012], 4)
    b = lambda u, h: [[0, 0.66 + u * 3.5, -h], [h * 0.6, 0.66 + u * 3.5, 0], [0, 0.66 + u * 3.5, h], [-h * 0.6, 0.66 + u * 3.5, 0]]
    d.add("blade", loft([b(0, 0.09), b(0.05, 0.13), b(0.1, 0.08), b(0.14, 0.11), b(0.17, 0.07), b(0.7, 0.045), b(1, 0.004)]), wear=wearing(5))
    LN(d, [(0.047, 1.2, 0), (0.036, 2.9, 0)], [(0.058, 0.8, 0), (0.05, 1.14, 0)], w=0.022)
    d.add("glow", gem(0.2, 0.36, 0.2, 4).move(y=0.7))
    p = FL(d, "RingPivot", (0, 2.6, 0), spin=(0, 60, 0), period=3)
    for i, y in enumerate((1.9, 2.5, 3.1)):
        d.add("glow", star(4, 0.02, 0.09 - 0.015 * i, 0.02, up=0.14).move(x=0.15 - 0.03 * i, y=y).rot("y", 120 * i), pivot=p)
    points(d, 1.2, 4.16)


@w("ashen_oath_katana", "katana")
def _(d):  # burnt to charcoal along its back, the ember still eating toward the edge
    HI(d, 0.56, 0.082)
    g = plate(NG(6, 0.3, rz=0.36), 0.04, 0.05, 0.03, [NG(5, 0.07, 0.0, 0.2), NG(5, 0.07, 0.0, -0.2)]).rot("z", 90)
    d.add("trim", g.move(y=0.6), wear={"w": 0.012})
    n = 11
    back = [(0.66 + 3.0 * i / n, 0.1 + 0.46 * (i / n) ** 2) for i in range(n + 1)]
    edge = [(y, z - 0.23 + 0.03 * (i / n)) for i, (y, z) in enumerate(back)]
    char = [(y, z - (0.11 if i % 2 else 0.05)) for i, (y, z) in enumerate(back)]
    BL(d, edge[:-1] + [(3.86, 0.56)] + char[::-1], 0.045, 0.05)
    PL(d, "dark", char[:-1] + [(back[-2][0] + 0.05, back[-2][1])] + [(y, z + (0.05 if i % 3 == 1 else 0)) for i, (y, z) in enumerate(back[:-1])][::-1], 0.03, 0.058, 0.03, wear=False)
    LN(d, char[:-1], x=0.056, w=0.032, lift=0.014)
    p = FL(d, "Shards", (0, 2.4, 0.4), sway=(0, 0, 5), bob=0.09, period=2.2)
    for y, z, r in ((1.9, 0.42, 0.05), (2.5, 0.55, 0.06), (3.05, 0.68, 0.05), (3.4, 0.86, 0.035)):
        GE(d, (r, r * 2), (0, y, z), 4, pivot=p)
    tassel(d, -0.66, -0.1, 0.4, 5)
    points(d, 1.0, 3.86, -0.1, 0.56)


@w("heavenrend", "odachi")
def _(d):  # the longest blade there is: white, split down its length by a tear of light, feathers at its throat
    G = 0.95
    HI(d, G, 0.1)
    for s in (1, -1):
        for i in range(3):
            q = ST(C((1.0, 0.06), (1.12 + 0.07 * i, 0.26 + 0.06 * i), (1.42 + 0.14 * i, 0.42 + 0.02 * i)), [0.08, 0.08, 0.0])
            PL(d, "trim", [(y, z * s) for y, z in q][::s], 0.02, 0.1 - 0.02 * i, 0.03)
    n = 9
    mid = [(1.02 + 4.4 * i / n, 0.02 + 0.62 * (i / n) ** 2) for i in range(n + 1)]
    front = [(y, z - 0.02 - 0.012 * (i % 2)) for i, (y, z) in enumerate(mid)]
    BL(d, [(1.02, -0.17), (1.5, -0.16), (2.8, -0.08), (4.0, 0.1), (5.0, 0.36), (5.62, 0.72)] + front[::-1][1:], 0.055, 0.07)
    BL(d, [(y, z + 0.05 + 0.012 * (i % 2)) for i, (y, z) in enumerate(mid[:-1])] + [(5.25, 0.86), (4.6, 0.62), (4.5, 0.74), (4.2, 0.5), (3.0, 0.3), (2.9, 0.42), (2.6, 0.24), (1.02, 0.17)], 0.05, 0.05)
    PL(d, "glow", ST(mid[:-1], [0.05] * (n - 1) + [0.0]), 0.01, 0.03, 0.02, wear=False)
    for u in (0.12, 0.35, 0.6):
        BX(d, "trim", (0.14, 0.08, 0.36), (0, 1.02 + 4.4 * u, 0.02 + 0.62 * u * u), 0.02)
    GM(d, 1.12, 0, 0.1, 0.1)
    tassel(d, -G - 0.08, -0.12, 0.5, 5)
    d.info["hand"] = 0.4
    points(d, 1.6, 5.6, -0.1, 0.7)


@w("dragonkin_fang", "greatsword")
def _(d):  # one great fang, ivory, its root still set in the jaw
    G = 0.8
    HI(d, G, 0.11)
    PL(d, "grip", [(0.8, -0.36), (0.98, -0.62), (1.3, -0.52), (1.42, -0.2), (1.36, 0.1), (1.5, 0.36), (1.36, 0.6), (1.0, 0.56), (0.8, 0.34)], 0.07, 0.2, 0.09, wear=0.016)
    RB(d, [(1.05, -0.36), (1.6, -0.46), (2.4, -0.5), (3.3, -0.36), (4.1, 0.02), (4.75, 0.56), (4.2, 0.46), (3.5, 0.36), (2.6, 0.36), (1.8, 0.4), (1.05, 0.32)], [(1.1, 0.0, 0.15), (1.9, -0.02, 0.14), (2.8, 0.0, 0.11), (3.6, 0.12, 0.08), (4.3, 0.36, 0.04)], rim=0.01)
    LN(d, [(0.153, 1.5, 0.12), (0.135, 2.1, 0.06), (0.12, 2.7, 0.12), (0.09, 3.4, 0.14)], [(0.12, 1.55, -0.2), (0.12, 2.1, -0.22), (0.095, 2.7, -0.18)], [(0.13, 2.1, 0.06), (0.11, 2.3, 0.2)], [(0.12, 2.1, -0.22), (0.1, 2.35, -0.34)], w=0.03, lift=0.014)
    for z, y in ((-0.5, 1.15), (0.52, 1.2)):
        s = 1 if z > 0 else -1
        SP(d, "blade", [(y, z), (y + 0.24, z + 0.16 * s), (y + 0.6, z + 0.12 * s)], 0.2, 0.16)
    SP(d, "blade", [(-0.86, 0), (-1.12, 0.05), (-1.36, -0.06)], 0.2, 0.18)
    GM(d, 1.16, 0.0, 0.12, 0.19)
    points(d, 1.6, 4.75, -0.3, 0.56)
    d.point("OffGrip", (0, -0.55, 0)).point("Furnace", (0, 1.8, 0))


@w("twin_comets", "twinswords")
def _(d):  # a rock at the guard, its burning tail streaming behind: the blade
    HI(d, r=0.08)
    d.add("dark", ico(0.27, 1).scale(0.62, 1, 1).move(y=0.78), wear={"to": "trim", "w": 0.018, "angle": 20, "least": 0.12, "most": 14})
    LN(d, [(0.17, 0.66, -0.12), (0.18, 0.8, 0.02), (0.16, 0.92, -0.08)], [(0.18, 0.8, 0.02), (0.14, 0.84, 0.16)], w=0.03, lift=0.012)
    BL(d, [(0.84, -0.24), (1.4, -0.26), (2.1, -0.14), (2.8, 0.1), (3.3, 0.44), (2.6, 0.26), (2.0, 0.12), (1.6, 0.04), (0.95, 0.0)], 0.055, 0.08)
    PL(d, "trim", [(0.95, 0.02), (1.5, 0.08), (2.1, 0.2), (2.75, 0.46), (2.1, 0.32), (1.4, 0.2), (0.9, 0.16)], 0.03, 0.05, 0.012)
    PL(d, "glow", [(0.86, 0.17), (1.3, 0.25), (1.75, 0.4), (2.25, 0.68), (1.6, 0.5), (1.2, 0.36), (0.8, 0.26)], 0.02, 0.035, 0.012, wear=False)
    LN(d, [(1.05, -0.13), (1.6, -0.12), (2.3, 0.03)], w=0.03, x=0.056)
    points(d, 1.1, 3.3, -0.15, 0.4)


# ── small blades ──────────────────────────────────────────────────────────────
@w("fang_of_the_deep", "dagger")
def _(d):  # a tooth from something at the bottom: hooked, translucent, gum and barnacle at its root
    HI(d)
    PL(d, "dark", [(0.5, -0.22), (0.66, -0.36), (0.88, -0.3), (0.98, -0.1), (0.9, 0.08), (1.02, 0.24), (0.8, 0.34), (0.55, 0.26)], 0.05, 0.15, 0.08, wear={"to": "trim", "w": 0.014})
    RB(d, [(0.78, -0.24), (1.15, -0.34), (1.6, -0.3), (2.05, -0.06), (2.35, 0.34), (1.9, 0.18), (1.5, 0.12), (1.15, 0.16), (0.8, 0.22)], [(0.85, 0, 0.12), (1.3, -0.08, 0.1), (1.75, -0.02, 0.07), (2.1, 0.14, 0.03)])
    for y, z in ((1.12, -0.33), (1.38, -0.33), (1.62, -0.27)):
        SP(d, "blade", [(y - 0.06, z + 0.03), (y + 0.02, z - 0.08), (y + 0.16, z - 0.1)], 0.1, 0.05, wear=False)
    LN(d, [(0.11, 0.95, 0.05), (0.09, 1.4, 0.0), (0.06, 1.85, 0.06)], w=0.035, lift=0.014)
    for y, z, r in ((0.7, -0.18, 0.05), (0.76, 0.14, 0.06), (0.62, 0.02, 0.045)):
        d.add("glow", ico(r, 0).move(0.14, y, z) + ico(r, 0).move(-0.14, y, z))
    points(d, 0.9, 2.35, -0.2, 0.34)


@w("coil_fangs", "daggers")
def _(d):  # a live coil wound round the blade between two contacts, sparking
    HI(d, r=0.08)
    LA(d, "trim", [(0.52, 0.1), (0.56, 0.22), (0.64, 0.22), (0.68, 0.12)], 8)
    LA(d, "trim", [(0.74, 0.1), (0.78, 0.18), (0.84, 0.18), (0.88, 0.1)], 8)
    BL(d, S((0.68, 0.08), (0.95, 0.08), (1.05, 0.2), (1.3, 0.11), (1.75, 0.12), (1.85, 0.22), (2.0, 0.12), (2.4, 0)), 0.05, 0.07)
    pts = [(0.15 * math.cos(u * 25), 1.02 + 0.76 * u, 0.2 * math.sin(u * 25)) for u in [i / 26 for i in range(27)]]
    d.add("glow", tube(pts, 0.024, 4))
    for s in (1, -1):
        SP(d, "trim", [(0.6, 0.18 * s), (0.7, 0.36 * s), (0.98, 0.34 * s)], 0.12, 0.09)
        d.add("glow", ico(0.05, 0).move(0, 1.02, 0.35 * s))
    points(d, 0.9, 2.4)


@w("flicker_tanto", "tanto")
def _(d):  # caught between two places: the blade in three slices, each a step out of line
    HI(d, 0.46, 0.076)
    BX(d, "trim", (0.2, 0.1, 0.36), (0, 0.52, 0), 0.03)
    o1 = [(0.58, -0.12), (1.02, -0.13), (1.12, 0.09), (0.58, 0.09)]
    o2 = [(1.1, -0.2), (1.48, -0.2), (1.58, 0.02), (1.2, 0.02)]
    o3 = [(1.54, -0.06), (1.9, -0.05), (2.26, 0.17), (1.64, 0.16)]
    for o in (o1, o2, o3):
        BL(d, o, 0.05, 0.05)
    PL(d, "glow", [(0.98, -0.1), (1.14, -0.17), (1.22, 0.0), (1.08, 0.06)], 0.02, 0.025, 0.018, wear=False)
    PL(d, "glow", [(1.44, -0.16), (1.58, -0.03), (1.68, 0.13), (1.54, -0.02)], 0.02, 0.025, 0.018, wear=False)
    p = FL(d, "Shards", (0, 1.4, 0), sway=(0, 0, 9), bob=0.04, period=1.1)
    PL(d, "glow", ST([(1.2, 0.18), (1.5, 0.24), (1.95, 0.42)], [0.03, 0.03, 0.0]), 0.01, 0.012, 0.006, wear=False, pivot=p)
    PL(d, "glow", ST([(0.95, 0.2), (1.2, 0.3), (1.5, 0.42)], [0.02, 0.02, 0.0]), 0.01, 0.012, 0.006, wear=False, pivot=p)
    tassel(d, -0.6, -0.08, 0.3, 4)
    points(d, 0.7, 2.26, -0.1, 0.17)


@w("nightclaw_karambits", "karambit")
def _(d):  # a panther's paw: the ring its pad, three claws one behind another
    HI(d, 0.5, 0.078, pom=False)
    RG(d, 0.16, 0.08, 0.07, y=-0.68, axis="x", n=10)
    PL(d, "trim", [(0.46, -0.16), (0.6, -0.26), (0.78, -0.12), (0.84, 0.14), (0.7, 0.3), (0.48, 0.2)], 0.04, 0.1, 0.05)
    for k, (oy, oz, q) in enumerate(((0, 0, 1.0), (-0.1, 0.16, 0.8), (-0.2, 0.3, 0.6))):
        path = [(0.7 + oy, 0.02 + oz), (1.06 + oy * q, 0.12 + oz), (1.34 * (0.4 + 0.6 * q) + 0.1, 0.0 + oz), (1.42 * (0.4 + 0.6 * q) + 0.05, -0.3 + oz * 0.9), (1.24 * (0.4 + 0.6 * q) + 0.05, -0.62 * q + oz * 0.7)]
        BL(d, ST(C(*path), [0.12 * q, 0.13 * q, 0.12 * q, 0.09 * q, 0.0]), 0.05 - 0.008 * k, 0.05, g="blade" if k == 0 else "dark")
    LN(d, C((0.84, 0.05), (1.1, 0.12), (1.3, -0.02), (1.32, -0.28)), x=0.052, w=0.03)
    GM(d, 0.65, 0.02, 0.08, 0.1)
    d.info["oneEdge"] = True
    points(d, 0.9, 1.29, -0.1, -0.62)


@w("galeforce_kunai", "kunai")
def _(d):  # six thrown as one: a pinwheel of blades folded to a point
    HI(d, r=0.07, pom=False)
    RG(d, 0.14, 0.05, 0.05, y=-0.66, axis="x", n=8)
    BL(d, S((0.55, 0.06), (0.8, 0.14), (1.05, 0.24), (1.4, 0.13), (2.1, 0)), 0.06, 0.1)
    for s in (1, -1):
        for i in range(2):
            o = ST(C((0.62, 0.08), (0.86 + 0.1 * i, 0.26 + 0.12 * i), (1.3 + 0.0 * i, 0.44 + 0.2 * i)), [0.05, 0.09, 0.0])
            BL(d, [(y, z * s) for y, z in o][::s], 0.04 - 0.01 * i, 0.04)
    LN(d, [(0.85, 0), (1.75, 0)], w=0.04)
    GM(d, 0.62, 0, 0.07, 0.07)
    p = FL(d, "Tassel", (0, -0.78, 0), sway=(12, 0, 8), period=1.8)
    for z, L in ((-0.05, 0.6), (0.06, 0.45)):
        PL(d, "cloth", ST([(-0.78, z), (-0.98, z * 2.4), (-0.86 - L, z * 0.5)], [0.05, 0.06, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    points(d, 0.8, 2.1)


@w("stormprong_sai", "sai")
def _(d):  # three lightning rods with the arc jumping between them
    HI(d, r=0.078)
    RB(d, S((0.55, 0.09), (0.9, 0.1), (1.0, 0.16), (1.1, 0.07), (2.2, 0.045), (2.55, 0)), [(0.6, 0, 0.07), (2.4, 0, 0.03)])
    for s in (1, -1):
        zig = [(0.62, 0.06), (0.62, 0.34), (0.88, 0.4), (0.86, 0.5), (1.22, 0.44), (1.2, 0.54), (1.72, 0.4)]
        o = ST(zig, [0.07, 0.07, 0.06, 0.055, 0.05, 0.04, 0.0])
        PL(d, "trim", [(y, z * s) for y, z in o][::s], 0.022, 0.055, 0.02)
        arc = [(1.66, 0.4), (1.78, 0.28), (1.68, 0.22), (1.86, 0.1), (1.8, 0.03)]
        d.add("glow", tube([(0, y, z * s) for y, z in arc], 0.018, 3))
        d.add("glow", ico(0.055, 0).move(0, 1.72, 0.4 * s))
        d.add("glow", tube([(0, y, z * s) for y, z in ((0.98, 0.46), (1.06, 0.3), (0.98, 0.24), (1.1, 0.1))], 0.015, 3))
    GM(d, 0.66, 0, 0.08, 0.08)
    points(d, 0.9, 2.55)


@w("eclipse_sickles", "sickles")
def _(d):  # a dark moon sliding over a bright one: two crescents, one inside the other, not quite meeting
    HI(d, r=0.078)
    GD(d, [(0.48, 0), (0.46, 0.16), (0.62, 0.2), (0.74, 0)])
    o = crescent_blade(1.32, -0.42, 0.72, 0.34, -10, -262, 14)
    BL(d, [(p[0], p[1]) for p in o], 0.05, 0.08)
    q = crescent_blade(1.38, -0.5, 0.5, 0.14, -20, -250, 12)
    PL(d, "glow", q, 0.02, 0.035, 0.012, wear=False)
    BX(d, "dark", (0.12, 0.5, 0.14), (0, 0.84, 0.02), 0.03)
    for a in (-40, -100, -160):
        b = math.radians(a)
        SP(d, "trim", [(1.32 + 0.7 * math.sin(b), -0.42 + 0.7 * math.cos(b)), (1.32 + 0.86 * math.sin(b + 0.1), -0.42 + 0.86 * math.cos(b + 0.1)), (1.32 + 0.98 * math.sin(b + 0.35), -0.42 + 0.98 * math.cos(b + 0.35))], 0.15, 0.07)
    d.info["oneEdge"] = True
    points(d, 1.0, o[14][0], -0.3, o[14][1])


@w("thunderhook_swords", "hookswords")
def _(d):  # hooks that are two arms of one bolt; a crescent of lightning over the knuckles
    HI(d, r=0.078)
    zig = [(0.5, 0.0), (1.2, 0.02), (1.3, -0.1), (2.1, 0.06), (2.2, -0.06), (2.9, 0.1), (3.12, -0.06), (3.08, -0.34), (2.8, -0.52), (2.44, -0.5)]
    BL(d, ST(zig, [0.1, 0.1, 0.1, 0.095, 0.095, 0.1, 0.12, 0.11, 0.08, 0.0]), 0.05, 0.06)
    LN(d, zig[1:-2], x=0.052, w=0.035)
    g = ST(C((0.62, -0.42), (0.3, -0.62), (0.0, -0.7), (-0.3, -0.62), (-0.62, -0.42)), [0, 0.09, 0.12, 0.09, 0])
    PL(d, "trim", g, 0.03, 0.05, 0.015)
    BX(d, "trim", (0.1, 0.08, 0.5), (0, 0.5, -0.24), 0.02)
    BX(d, "trim", (0.1, 0.08, 0.5), (0, -0.46, -0.24), 0.02)
    for y in (-0.3, 0.0, 0.3):
        SP(d, "glow", [(y, -0.74 + abs(y) * 0.2), (y + 0.05, -0.88 + abs(y) * 0.2), (y + 0.02, -1.02 + abs(y) * 0.2)], 0.1, 0.05)
    SP(d, "blade", [(2.96, 0.14), (3.2, 0.24), (3.48, 0.2)], 0.16, 0.07)
    d.info["oneEdge"] = True
    points(d, 1.0, 2.44, -0.1, -0.5)


@w("starchain_blade", "chainblade")
def _(d):  # a constellation: five stars on a chain, the last one long
    HI(d, r=0.08)
    GD(d, [(0.5, 0), (0.46, 0.2), (0.6, 0.42), (0.7, 0.18), (0.82, 0)])
    y = 0.98
    for i, (r, z) in enumerate(((0.3, 0.06), (0.26, -0.08), (0.22, 0.07), (0.19, -0.05))):
        PL(d, "blade", STAR(4, r * 0.3, r, y, z, 45 * 0) if i % 2 == 0 else STAR(5, r * 0.44, r, y, z, 0), 0.03, 0.06, 0.008)
        GM(d, y, z, 0.05, 0.045, 1.0, set_=False)
        ny = y + r + 0.32 - 0.03 * i
        nz = (-0.08, 0.07, -0.05, 0.0)[i]
        d.add("trim", chain([(0, y + r * 0.8, z), (0, ny - r * 0.55, nz)], 0.13, 0.022, 3, 6))
        d.add("glow", tube([(0.03, y, z), (0.03, ny, nz)], 0.012, 3))
        y = ny
    BL(d, S((y - 0.16, 0.05), (y, 0.2), (y + 0.1, 0.07), (y + 0.75, 0)), 0.05, 0.05)
    d.add("trim", chain([(0, 0.76, 0), (0, 0.9, 0.04)], 0.13, 0.022, 3, 6))
    GM(d, 0.64, 0, 0.07, 0.09)
    points(d, 0.9, y + 0.75)


# ── poles ─────────────────────────────────────────────────────────────────────
@w("jr_eventide_scythe", "scythe")
def _(d):  # evening coming down: a long wing of dusk, darkest at the edge, the last light along its spine
    top = PO(d, 1.85, 2.95)
    collar(d, 5, top - 0.12, 0.1)
    y = top
    BL(d, [(y + 0.16, 0.34), (y + 0.42, 0.1), (y + 0.56, -0.3), (y + 0.5, -0.9), (y + 0.2, -1.5), (y - 0.45, -2.05), (y - 0.14, -1.45), (y - 0.3, -1.3), (y + 0.0, -1.0), (y - 0.22, -0.82), (y + 0.02, -0.56), (y - 0.24, -0.36), (y - 0.06, -0.1), (y - 0.1, 0.12)], 0.06, 0.1)
    PL(d, "trim", ST(C((y + 0.05, 0.3), (y + 0.4, 0.02), (y + 0.52, -0.4), (y + 0.42, -0.95), (y + 0.14, -1.5)), [0.05, 0.06, 0.055, 0.045, 0.0]), 0.02, 0.08, 0.05)
    LN(d, C((y + 0.14, -0.05), (y + 0.3, -0.4), (y + 0.22, -0.95), (y - 0.06, -1.5)), x=0.062, w=0.035)
    for i, (yy, zz, r) in enumerate(((y + 0.22, 0.16, 0.09), (y + 0.27, -0.24, 0.05), (y + 0.24, -0.6, 0.035))):
        GM(d, yy, zz, r, 0.07, 1.0, set_=i == 0)
    SP(d, "blade", [(y + 0.1, 0.24), (y + 0.02, 0.5), (y - 0.28, 0.62)], 0.24, 0.09)
    p = FL(d, "Shards", (0, y - 0.3, -1.0), sway=(0, 0, 4), bob=0.08, period=4.4)
    for a, b, h in ((-0.55, -1.2, 0.2), (-0.5, -0.7, 0.15), (-0.75, -1.7, 0.16)):
        GE(d, (0.07, h), (0, y + a, b), 4, pivot=p)
    points(d, y + 0.2, y - 0.4, -0.4, -2.0)


@w("abyssal_trident", "trident")
def _(d):  # drowned things grew on it: tentacle prongs, suckers alight, an eye in the fork
    top = PO(d, 1.75, 2.9)
    LA(d, "trim", [(top - 0.34, 0.1), (top - 0.2, 0.2), (top - 0.02, 0.14), (top + 0.1, 0.24), (top + 0.2, 0.12)], 8)
    RB(d, S((top + 0.1, 0.08), (top + 0.6, 0.07), (top + 0.72, 0.17), (top + 0.86, 0.1), (top + 1.45, 0)), [(top + 0.2, 0, 0.08), (top + 1.2, 0, 0.05)])
    for s in (1, -1):
        P = C((top + 0.1, 0.05), (top + 0.02, 0.34), (top + 0.3, 0.56), (top + 0.68, 0.42), (top + 0.98, 0.5), (top + 1.18, 0.74), (top + 1.06, 0.9), n=3)
        d.add("blade", tube([(0, a, b * s) for a, b in P], [0.1 - 0.092 * i / (len(P) - 1) for i in range(len(P))], 6), wear=wearing(5))
        for i in range(3, len(P) - 3, 2):
            d.add("glow", ico(0.045 - 0.0015 * i, 0).move(0, P[i][0] + 0.01, (P[i][1] - 0.075) * s))
        SP(d, "trim", [(top - 0.1, 0.12 * s), (top - 0.26, 0.34 * s), (top - 0.56, 0.3 * s)], 0.14, 0.1)
    PL(d, "cap", [(top + 0.08, 0), (top + 0.26, 0.16), (top + 0.44, 0), (top + 0.26, -0.16)], 0.03, 0.14, 0.08)
    GM(d, top + 0.26, 0, 0.09, 0.13, 1.2, set_=False)
    TB(d, "dark", [(0.09 * math.cos(u * 14), 0.8 + 1.7 * u, 0.09 * math.sin(u * 14)) for u in [i / 24 for i in range(25)]], 0.03, 4)
    points(d, top + 0.3, top + 1.45)


@w("voidmoon_glaive", "glaive")
def _(d):  # a new moon on a pole: a black disc bitten to a blade, its lit rim behind
    top = PO(d, 1.75, 2.7)
    collar(d, 5, top, 0.1)
    c = (top + 0.95, 0.12)
    moon = A(*c, 0.95, 160, 385, 14) + C((c[0] + 0.62, 0.62), (c[0] + 0.12, 0.3), (c[0] - 0.4, 0.34), (c[0] - 0.8, 0.44))
    o = ST([(c[0] + 0.98 * math.cos(math.radians(a)), c[1] - 0.98 * math.sin(math.radians(a))) for a in range(-24, 200, 16)], [0.0, 0.12, 0.22, 0.29, 0.32, 0.34, 0.34, 0.32, 0.3, 0.26, 0.2, 0.16, 0.13, 0.1])
    BL(d, o, 0.06, 0.12)
    PL(d, "glow", ST([(c[0] + 0.62 * math.cos(math.radians(a)), c[1] - 0.62 * math.sin(math.radians(a))) for a in range(-10, 190, 16)], [0, 0.03, 0.05, 0.05, 0.05, 0.03, 0]), 0.01, 0.045, 0.02, wear=False)
    BX(d, "trim", (0.16, 0.36, 0.26), (0, top + 0.12, 0.0), 0.04)
    SP(d, "trim", [(top + 0.1, 0.1), (top + 0.24, 0.42), (top + 0.62, 0.52)], 0.2, 0.1)
    p = FL(d, "Star", (0, c[0], c[1] - 0.02), spin=(0, 40, 0), bob=0.04, period=3.6)
    GE(d, (0.22, 0.34), (0, c[0], c[1] - 0.02), 6, pivot=p, g="dark")
    d.add("glow", hoop(0.2, 0.03, 0.03, 14, axis="x").move(0, c[0], c[1] - 0.02), pivot=p)
    points(d, top + 0.4, top + 1.85, -0.75, -0.2)


@w("titanmoon_bardiche", "bardiche")
def _(d):  # a full white moon's limb, taller than its bearer's chest, craters down it
    top = PO(d, 1.75, 2.5)
    for y in (1.55, top - 0.05):
        BX(d, "trim", (0.2, 0.2, 0.32), (0, y, -0.03), 0.04)
    o = [(1.25, -0.18), (1.35, -0.5), (1.9, -0.72), (2.6, -0.74), (3.3, -0.5), (3.95, 0.16), (3.4, 0.05), (2.95, 0.12), (2.6, -0.1), (2.45, -0.3), (1.75, -0.3), (1.6, -0.1)]
    BL(d, o, 0.066, 0.1)
    PL(d, "trim", [(2.5, -0.02), (3.0, 0.16), (3.36, 0.1), (3.7, 0.12), (3.2, 0.0), (2.7, -0.14)], 0.02, 0.09, 0.05)
    for y, z, r in ((1.75, -0.52, 0.1), (2.2, -0.55, 0.13), (2.72, -0.46, 0.085), (3.05, -0.28, 0.12), (3.42, -0.06, 0.06)):
        IN(d, NG(8, r, y, z), 0.06, "dark", 0.012)
        LN(d, [(p[0], p[1]) for p in NG(8, r, y, z)[2:7]], x=0.07, w=0.022)
    SP(d, "trim", [(2.62, 0.06), (2.7, 0.3), (2.46, 0.52)], 0.2, 0.1)
    GM(d, top - 0.05, -0.03, 0.09, 0.11)
    points(d, 1.6, 3.95, -0.6, 0.1)


@w("dawnbreaker", "lance")
def _(d):  # the sun coming up over the hand: a rayed half-disc for a cup, a spire of light
    G = 0.52
    put_grip(d, 5, -G, G, 0.1)
    LA(d, "trim", [(-1.75, 0.004), (-1.4, 0.13), (-1.2, 0.16), (-0.62, 0.12), (-0.52, 0.09)], 6)
    LA(d, "trim", [(0.32, 0.5), (0.38, 0.54), (0.56, 0.4), (0.74, 0.26)], 10)
    for i in range(9):
        a = -80 + 20 * i
        L = (0.62, 0.4)[i % 2]
        q = plate(S((0.0, 0.07), (L * 0.35, 0.1), (L, 0.0)), 0.025, 0.05, 0.012).move(y=0.44).rot("x", a).move(y=0.5)
        d.add("trim" if i % 2 == 0 else "glow", q, wear={"w": 0.011, "least": 0.12} if i % 2 == 0 else None)
    r = lambda y, a, b: [[a * math.cos(k * math.pi / 4) if k % 2 == 0 else b * math.cos(k * math.pi / 4), y, a * math.sin(k * math.pi / 4) if k % 2 == 0 else b * math.sin(k * math.pi / 4)] for k in range(8)]
    d.add("blade", loft([r(0.7, 0.26, 0.16), r(1.5, 0.3, 0.13), r(1.7, 0.2, 0.12), r(2.4, 0.24, 0.1), r(2.6, 0.15, 0.09), r(3.6, 0.16, 0.06), r(3.75, 0.1, 0.05), r(5.0, 0.004, 0.003)]), wear=wearing(5))
    for y, q in ((1.6, 0.24), (2.5, 0.19), (3.68, 0.13)):
        LA(d, "trim", [(y - 0.07, q * 0.8), (y, q), (y + 0.07, q * 0.8)], 8)
    for a in (0, 90, 180, 270):
        d.add("glow", tube([(0.11, 0.85, 0.11), (0.09, 1.5, 0.09)], 0.03, 3).rot("y", a) + tube([(0.08, 1.75, 0.08), (0.07, 2.4, 0.07)], 0.024, 3).rot("y", a))
    points(d, 1.0, 5.0)


@w("deep_gate_staff", "staff")
def _(d):  # the Gate itself at its head: a broken ring standing open on nothing
    top = PO(d, 1.85, 2.4, off=0.85)
    collar(d, 5, top, 0.1)
    c = top + 0.72
    n = 14
    o = []
    for i in range(n):
        a = 2 * math.pi * i / n
        o.append((c + (0.62 + (0.1 if i % 2 else 0) + (0.12 if i in (0, 7) else 0)) * math.cos(a), (0.56 + (0.08 if i % 2 else 0)) * math.sin(a)))
    PL(d, "blade", o, 0.05, 0.1, 0.04, [NG(10, 0.42, c, 0, 0, 0.38)], wear={"to": "trim", "w": 0.016, "least": 0.1})
    d.add("glow", plate(NG(10, 0.415, c, 0, 0, 0.375), 0.12, 0.02, 0.012).paint(lambda q, nn, t: (0.36, 0.2, 0.5) if math.hypot(q[1] - c, q[2]) < 0.2 else (0.75, 0.6, 0.9)))
    LN(d, [(p[0], p[1]) for p in NG(12, 0.47, c, 0, 0, 0.43)] + [NG(12, 0.47, c, 0, 0, 0.43)[0]], x=0.1, w=0.03)
    for s in (1, -1):
        SP(d, "trim", [(top + 0.02, 0.08 * s), (top + 0.1, 0.5 * s), (top + 0.52, 0.78 * s), (top + 1.0, 0.72 * s)], 0.17, 0.11)
        SP(d, "trim", [(c + 0.6, 0.12 * s), (c + 0.86, 0.22 * s), (c + 1.12, 0.12 * s)], 0.13, 0.08)
    p = FL(d, "RingPivot", (0, c, 0), sway=(0, 12, 0), bob=0.05, period=4.6)
    d.add("dark", round__(gem(0.09, 0.26, 0.09, 4).move(0.5, c + 0.05, 0), 3), pivot=p, wear={"to": "trim", "w": 0.01, "least": 0.1})
    d.point("Star", (0, c, 0)).point("Tip", (0, c + 0.7, 0)).point("Core", (0, c, 0))


@w("sunbreak_staff", "staff")
def _(d):  # a molten core held between three black tines, the crust splitting off it
    top = PO(d, 1.85, 2.3, off=0.85)
    collar(d, 5, top, 0.1)
    c = top + 0.68
    d.col("char", (48, 40, 42))
    prongs(d, "char", 3, [(0.06, top), (0.4, top + 0.1), (0.52, top + 0.6), (0.3, top + 1.34)], 0.2, 0.15, 0, {"to": "trim", "w": 0.013, "angle": 25})
    prongs(d, "trim", 3, [(0.1, top + 0.02), (0.36, top - 0.12), (0.56, top - 0.02), (0.6, top + 0.24)], 0.12, 0.08, 60, 0.012)
    p = FL(d, "Star", (0, c, 0), spin=(0, 22, 0), bob=0.04, period=3)
    rng = random.Random(4)
    d.add("glow", ico(0.24, 1).paint(lambda q, nn, t: rng.choice([0.8, 1.0, 0.9])), pivot=p)
    s = ico(0.31, 1)
    crust = Geo()
    for i, f in enumerate(s.f):
        if i % 3 == 0:
            P = np.array([s.v[k] for k in f])
            m = P.mean(0)
            P = m + (P - m) * 0.86
            crust += outward(Geo([list(q) for q in P] + [list(q * 0.86) for q in P], [[0, 1, 2], [5, 4, 3], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]]))
    d.add("blade", crust.move(y=c), pivot=p)
    d.pivots[p]["at"] = (0, c, 0)
    d.groups[("R", "glow", p)] = d.groups[("R", "glow", p)].move(y=c)
    d.point("Core", (0, c, 0)).point("Tip", (0, top + 1.3, 0))


@w("last_light", "crescent")
def _(d):  # a candle at the end of the world: a tall crescent cradling one flame
    top = PO(d, 1.85, 2.35, off=0.85)
    collar(d, 5, top, 0.1)
    c = top + 0.86
    PL(d, "trim", ST([(c + 0.78 * math.cos(math.radians(a)), 0.62 * math.sin(math.radians(a))) for a in range(28, 334, 18)], [0, 0.05, 0.09, 0.12, 0.14, 0.15, 0.15, 0.15, 0.15, 0.14, 0.12, 0.09, 0.05, 0]), 0.03, 0.08, 0.02)
    PL(d, "blade", ST([(c + 0.98 * math.cos(math.radians(a)), 0.86 * math.sin(math.radians(a))) for a in range(100, 262, 16)], [0, 0.05, 0.08, 0.1, 0.1, 0.1, 0.08, 0.05, 0]), 0.03, 0.05, 0.012)
    for a in (125, 155, 205, 235):
        q = plate(S((0, 0.05), (0.1, 0.06), (0.3, 0)), 0.02, 0.04, 0.012).move(y=1.0).rot("x", a).move(y=c)
        d.add("trim", q)
    p = FL(d, "Star", (0, c, 0), bob=0.04, sway=(0, 0, 5), period=1.9)
    fl = S((c - 0.36, 0.0), (c - 0.3, 0.12), (c - 0.12, 0.19), (c + 0.1, 0.12), (c + 0.24, 0.1), (c + 0.58, 0.0))
    RB(d, [(y, z + 0.05 * math.sin((y - c) * 5)) for y, z in fl], [(c - 0.24, 0, 0.12), (c, 0.01, 0.1), (c + 0.3, 0.04, 0.03)], g="glow", pivot=p, wear=False)
    LA(d, "cap", [(c - 0.62, 0.05), (c - 0.5, 0.14), (c - 0.4, 0.18), (c - 0.36, 0.12)], 8)
    q = FL(d, "RingPivot", (0, c, 0), spin=(0, 26, 0), bob=0.03, period=4)
    RG(d, 0.36, 0.045, 0.02, 0, 140, c, taper=True, pivot=q)
    RG(d, 0.36, 0.045, 0.02, 180, 320, c, taper=True, pivot=q)
    d.point("Core", (0, c, 0)).point("Tip", (0, c + 0.8, 0))


@w("thousand_petal_staff", "lotus")
def _(d):  # a flower that never stops opening: five rings of petals, wider and wider
    from weapons_kit import petal

    d.soft |= {"blade", "leaf"}
    d.col("leaf", (86, 158, 112))
    top = PO(d, 1.85, 2.4, 0.08, off=0.85)
    LA(d, "trim", [(top - 0.3, 0.09), (top - 0.16, 0.2), (top + 0.02, 0.14)], 8)
    for k, (op, h, wd, n, tn) in enumerate(((0.55, 0.78, 0.16, 5, 1.0), (1.1, 0.68, 0.2, 6, 0.97), (1.8, 0.52, 0.22, 8, 0.93), (2.6, 0.32, 0.22, 9, 0.88), (3.3, 0.06, 0.2, 10, 0.82))):
        b = top + 0.06 - 0.03 * k
        P, lip = petal([(0.05, b), (0.17 * op, b + h * 0.18), (0.25 * op, b + h * 0.5), (0.26 * op, b + h)], [0.06, wd, wd * 0.95, 0.006], cup=0.3, thick=0.012, lip=0.01 if k < 3 else None)
        d.add("blade", round__(P.paint(lambda c, nn, t, tn=tn: tn * (0.8 + 0.2 * max(0, nn[1]))), n, k * 21))
        if k < 3:
            d.add("trim", round__(lip, n, k * 21))
    p = FL(d, "Star", (0, top + 0.62, 0), spin=(0, 34, 0), bob=0.04, period=3)
    GE(d, (0.2, 0.42), (0, top + 0.62, 0), 6, pivot=p)
    q = FL(d, "RingPivot", (0, top + 0.4, 0), spin=(0, -20, 0), bob=0.08, period=5)
    for i in range(6):
        s = plate(S((-0.1, 0), (0, 0.06), (0.14, 0)), 0.015, 0.014, 0.004).rot("z", -50 + 12 * (i % 3)).move(0.95 + 0.1 * (i % 2), top + 0.35 + 0.16 * (i % 3 - 1), 0).rot("y", 60 * i)
        d.add("glow", s, pivot=q)
    d.add("leaf", tube([(0.1 * math.cos(u * 11), top - 0.2 - 1.2 * u, 0.1 * math.sin(u * 11)) for u in [i / 12 for i in range(13)]], 0.02, 4))
    d.point("Core", (0, top + 0.5, 0)).point("Tip", (0, top + 0.95, 0))


@w("moonshade_parasol", "parasol")
def _(d):  # closed like a night flower: long crescent panels, a moon for its ferrule
    d.soft |= {"cloth2"}
    d.col("cloth2", "blade")
    HI(d, r=0.075, pom="moon")
    d.add("wood", lathe([(0.48, 0.045), (2.9, 0.035)], 6))
    n = 8
    rings = []
    for u, r in ((0, 0.3), (0.03, 0.34), (0.22, 0.27), (0.42, 0.15), (0.52, 0.2), (0.74, 0.14), (1.0, 0.04)):
        rings.append([[r * (1 if k % 2 == 0 else 0.42) * math.cos(math.pi * k / n + u * 1.1), 0.72 + 1.95 * u - (0.22 if k % 2 == 0 and u < 0.02 else 0.12 if k % 2 == 0 and u < 0.05 else 0), r * (1 if k % 2 == 0 else 0.42) * math.sin(math.pi * k / n + u * 1.1)] for k in range(2 * n)])
    d.add("cloth2", loft(rings))
    LA(d, "trim", [(1.44, 0.15), (1.5, 0.19), (1.56, 0.17)], 8)
    TB(d, "glow", [(0.27 * math.cos(math.pi * 2 * k / 16 + 0.1), 0.86 + (0.0 if k % 2 else -0.12), 0.27 * math.sin(math.pi * 2 * k / 16 + 0.1)) for k in range(16)], 0.016, 3, closed=True)
    PL(d, "trim", ST([(3.0 + 0.3 * math.cos(math.radians(a)), 0.3 * math.sin(math.radians(a))) for a in range(40, 330, 20)], [0, 0.05, 0.08, 0.1, 0.1, 0.1, 0.08, 0.05, 0]), 0.025, 0.06, 0.015)
    LA(d, "trim", [(2.6, 0.06), (2.66, 0.1), (2.74, 0.05)], 6)
    p = FL(d, "Star", (0, 3.02, 0), spin=(0, 40, 0), bob=0.03, period=3)
    GE(d, (0.12, 0.2), (0, 3.02, 0), 6, pivot=p)
    LA(d, "trim", [(3.28, 0.05), (3.62, 0.004)], 5)
    for k in range(4):
        TB(d, "trim", [(0, 1.5, 0), (0, 1.5, 0.001)], 0.001) if False else None
    tassel(d, -0.62, -0.1, 0.42, 5)
    points(d, 0.8, 3.6)


# ── axes and hammers ──────────────────────────────────────────────────────────
@w("world_splitter", "axe")
def _(d):  # the split runs through the axe as well: two slabs of stone and the fault between them
    top = HA(d, 1.9)
    y = 1.45
    for s, q in ((-1, [(0.62, -0.1), (0.72, -0.5), (0.4, -0.95), (0.0, -1.06), (-0.44, -0.86), (-0.66, -0.52), (-0.3, -0.36), (-0.2, -0.1)]), (1, [(0.5, 0.1), (0.8, 0.44), (0.5, 0.8), (0.14, 0.92), (-0.16, 0.76), (-0.5, 0.84), (-0.3, 0.4), (-0.22, 0.1)])):
        BL(d, Q(q, y), 0.12, 0.16, 0.012)
    BX(d, "trim", (0.3, 0.86, 0.26), (0, y + 0.12, 0), 0.05)
    LN(d, [(y + 0.6, -0.26), (y + 0.34, -0.42), (y + 0.4, -0.58), (y + 0.02, -0.78), (y + 0.06, -0.95)], [(y + 0.34, -0.42), (y - 0.04, -0.4), (y - 0.3, -0.62)], [(y + 0.4, 0.3), (y + 0.2, 0.5), (y + 0.3, 0.72)], [(y + 0.2, 0.5), (y - 0.2, 0.6)], x=0.12, w=0.05, lift=0.014)
    GM(d, y + 0.12, 0, 0.13, 0.16)
    p = FL(d, "Shards", (0, y, 0), sway=(0, 0, 4), bob=0.05, period=3)
    for a, b, h in ((0.72, -0.86, 0.16), (0.9, 0.1, 0.18), (0.84, -0.3, 0.13), (-0.42, -1.12, 0.13)):
        GE(d, (h * 0.8, h), (0, y + a, b), 5, pivot=p, g="blade")
    points(d, y - 0.4, y + 0.4, -0.95, -0.95)


@w("eclipse_twin_axes", "axes")
def _(d):  # each a sun with the moon biting it: a round bit, the dark disc set across its middle
    HA(d, 1.62, 0.08)
    y = 1.2
    ring = [(y + 0.5 * math.cos(math.radians(a)), -0.42 + 0.56 * math.sin(math.radians(a))) for a in range(28, -209, -16)]
    BL(d, ST(ring, [0.0, 0.1, 0.15, 0.17, 0.18, 0.18, 0.18, 0.18, 0.18, 0.18, 0.17, 0.15, 0.1, 0.0]), 0.055, 0.08)
    PL(d, "dark", NG(12, 0.27, y, -0.4), 0.05, 0.1, 0.05, wear={"to": "trim", "w": 0.012})
    LN(d, NG(12, 0.3, y, -0.4)[2:11], x=0.05, w=0.05, lift=0.02)
    for a in (-50, -90, -130):
        b = math.radians(a)
        SP(d, "trim", [(y + 0.62 * math.cos(b), -0.42 + 0.68 * math.sin(b)), (y + 0.76 * math.cos(b), -0.42 + 0.84 * math.sin(b)), (y + 0.92 * math.cos(b + 0.16), -0.42 + 1.0 * math.sin(b + 0.16))], 0.12, 0.05)
    SP(d, "blade", [(y, 0.06), (y + 0.06, 0.32), (y - 0.14, 0.62)], 0.24, 0.12)
    BX(d, "trim", (0.2, 0.36, 0.2), (0, y, 0), 0.04)
    points(d, y - 0.4, y + 0.2, -0.9, -0.95)


@w("magma_hatchets", "throwingaxes")
def _(d):  # a chipped obsidian bit, still running at the edge
    HA(d, 1.4, 0.075)
    d.col("obs", (44, 36, 40), "SmoothPlastic", 0.18)
    y = 1.12
    o = [(0.36, 0.14), (0.42, -0.2), (0.62, -0.42), (0.46, -0.66), (0.2, -0.6), (0.12, -0.74), (-0.14, -0.62), (-0.36, -0.5), (-0.42, -0.24), (-0.18, -0.2), (-0.16, 0.14)]
    RB(d, Q(o, y), [(y + 0.1, 0.05, 0.1), (y + 0.12, -0.24, 0.09), (y + 0.26, -0.44, 0.05)], edges=[(0, 1), (1, 2)], g="obs", rim=0.012)
    PL(d, "glow", Q([(0.63, -0.42), (0.47, -0.67), (0.2, -0.61), (0.12, -0.75), (-0.15, -0.63), (-0.37, -0.51), (-0.33, -0.44), (-0.12, -0.54), (0.1, -0.64), (0.22, -0.52), (0.44, -0.56)], y), 0.01, 0.03, 0.02, wear=False)
    LN(d, [(0.09, y + 0.3, 0.0), (0.09, y + 0.05, -0.12), (0.07, y + 0.1, -0.32), (0.04, y - 0.12, -0.5)], [(0.09, y + 0.05, -0.12), (0.06, y - 0.2, -0.22)], w=0.035, lift=0.016)
    SP(d, "obs", [(y + 0.1, 0.12), (y + 0.16, 0.3), (y + 0.4, 0.42)], 0.2, 0.12)
    for dy in (0.24, -0.06):
        LA(d, "trim", [(y + dy - 0.05, 0.1), (y + dy, 0.13), (y + dy + 0.05, 0.1)], 6)
    p = FL(d, "Shards", (0, y - 0.4, -0.5), bob=0.1, sway=(0, 0, 3), period=1.8)
    for a, b, h in ((-0.56, -0.44, 0.13), (-0.72, -0.56, 0.09)):
        GE(d, (h * 0.5, h), (0, y + a, b), 4, pivot=p)
    points(d, y - 0.3, y + 0.4, -0.55, -0.6)


@w("ruinmaker", "greataxe")
def _(d):  # a piece of a fortress wall on a beam: battlements down its edge
    y1 = 2.6
    shaft(d, 5, -1.15, y1 + 0.2, 0.11, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.45
    cr = [(1.0, -0.3), (1.0, -0.98), (0.72, -0.98), (0.72, -0.8), (0.46, -0.8), (0.46, -1.12), (0.14, -1.12), (0.14, -0.92), (-0.12, -0.92), (-0.12, -1.12), (-0.44, -1.12), (-0.44, -0.8), (-0.7, -0.8), (-0.7, -0.96), (-0.92, -0.9), (-0.62, -0.3), (-0.4, -0.12), (0.7, -0.12)]
    BL(d, Q(cr, y), 0.13, 0.07, 0.02)
    BL(d, Q([(0.66, 0.1), (0.8, 0.5), (0.52, 0.86), (0.1, 0.96), (0.2, 0.6), (-0.2, 0.42), (-0.36, 0.1)], y), 0.11, 0.1, 0.014)
    for a in (0.5, 0.1, -0.3):
        LN(d, [(y + a, -0.16), (y + a, -0.72)], x=0.13, w=0.022, g="dark")
    for a, b in ((0.7, -0.4), (0.3, -0.56), (-0.1, -0.36), (-0.44, -0.5)):
        LN(d, [(y + a, b), (y + a - 0.2, b)], x=0.13, w=0.022, g="dark")
    BX(d, "trim", (0.32, 1.2, 0.3), (0, y + 0.14, 0), 0.05)
    for s in (0.6, -0.3):
        BX(d, "trim", (0.36, 0.16, 0.36), (0, y + s, 0), 0.04)
    LN(d, [(y + 0.5, -0.62), (y + 0.24, -0.5), (y + 0.3, -0.34), (y - 0.05, -0.62), (y - 0.3, -0.56)], x=0.135, w=0.05, lift=0.014)
    GM(d, y + 0.14, 0, 0.14, 0.17)
    SP(d, "trim", [(y + 0.74, 0), (y + 1.0, 0.02), (y + 1.3, 0.0)], 0.24, 0.2)
    points(d, y - 0.6, y + 0.8, -1.1, -1.0)


@w("earthshaker", "hammer")
def _(d):  # a boulder in a cage of iron, cracked and burning inside
    shaft(d, 5, -1.1, 1.75, 0.105, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.95
    rng = random.Random(9)
    b = ico(0.62, 1)
    b.v = [[q[0] * 0.8 * rng.uniform(0.9, 1.08), q[1] * 0.92 * rng.uniform(0.92, 1.06), q[2] * 1.2 * rng.uniform(0.93, 1.05)] for q in b.v]
    d.add("blade", b.move(y=y), wear=wearing(5))
    for s in (1, -1):
        z = 0.5 * s
        PL(d, "trim", NG(8, 0.62, 0, 0, 22.5, 0.54), 0.05, 0.09, 0.05, [NG(8, 0.36, 0, 0, 22.5, 0.32)], wear=False) if False else None
        fr = plate(NG(8, 0.6, 0, 0, 22.5), 0.05, 0.08, 0.05, [NG(8, 0.34, 0, 0, 22.5)]).rot("y", 90).move(y=y, z=z * 1.05)
        d.add("trim", fr, wear=0.016)
        d.add("glow", plate(NG(8, 0.33, 0, 0, 22.5), 0.1, 0.05, 0.02).rot("y", 90).move(y=y, z=z * 1.16))
    for a in (45, 135, 225, 315):
        q = math.radians(a)
        BX(d, "trim", (0.13, 0.13, 1.1), (0.52 * math.cos(q), y + 0.52 * math.sin(q), 0), 0.03)
    for ln in ([(0.47, y + 0.4, -0.2), (0.53, y + 0.1, 0.05), (0.5, y + 0.02, -0.18), (0.48, y - 0.34, 0.1)], [(0.53, y + 0.1, 0.05), (0.48, y + 0.18, 0.3)]):
        LN(d, ln, w=0.06, lift=0.03)
    LA(d, "trim", [(y - 0.72, 0.13), (y - 0.62, 0.24), (y - 0.5, 0.2)], 8)
    LA(d, "trim", [(y + 0.5, 0.2), (y + 0.62, 0.24), (y + 0.9, 0.004)], 8)
    d.point("StrikeFace", (0, y, -0.68)).point("HammerCore", (0, y, 0))
    points(d, y - 0.4, y, -0.6, -0.68)


@w("sealbreaker_maul", "warhammer")
def _(d):  # a great seal-stamp on one face, a chisel wedge on the other, a broken chain hanging off it
    y1 = 2.35
    shaft(d, 5, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.12
    LA(d, "blade", [(0.0, 0.26), (0.24, 0.28), (0.34, 0.44), (0.5, 0.46), (0.56, 0.4)], 12, at=(0, y, -0.12), rot=(("x", -90),))
    d.add("glow", plate(STAR(6, 0.16, 0.34), 0.03, 0.03, 0.01).rot("y", 90).move(y=y, z=-0.69))
    d.add("trim", hoop(0.38, 0.05, 0.04, 12, axis="z").move(y=y, z=-0.69))
    BL(d, [(y - 0.24, 0.1), (y + 0.24, 0.1), (y + 0.4, 0.4), (y + 0.34, 0.66), (y + 0.02, 1.02), (y - 0.3, 0.62), (y - 0.34, 0.36)], 0.19, 0.24, 0.02)
    BX(d, "trim", (0.42, 0.62, 0.34), (0, y, 0.02), 0.06)
    GM(d, y, 0.02, 0.13, 0.21, 1.3)
    LA(d, "trim", [(y + 0.28, 0.16), (y + 0.42, 0.12), (y + 0.74, 0.004)], 6)
    p = FL(d, "Tassel", (0, y - 0.3, 0.42), sway=(9, 0, 6), period=2.0)
    d.add("trim", chain([(0, y - 0.26, 0.42), (0.02, y - 0.6, 0.5), (0, y - 0.95, 0.46)], 0.2, 0.03, 4, 6), pivot=p)
    d.add("trim", hoop(0.1, 0.04, 0.035, 8, 30, 290, axis="x").move(y=y - 1.06, z=0.46), pivot=p)
    d.point("StrikeFace", (0, y, -0.7)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.6, -0.7)


@w("skyfallen_pick", "warpick")
def _(d):  # a shard of broken sky lashed to a haft: one long splinter, smaller ones hanging near it
    HA(d, 1.95, 0.08)
    y = 1.7
    d.add("blade", loft([[[0.0, y + 0.2, 0.62], [0.05, y + 0.1, 0.62], [0, y + 0.02, 0.62], [-0.05, y + 0.1, 0.62]], [[0, y + 0.28, 0.1], [0.14, y + 0.04, 0.1], [0, y - 0.2, 0.1], [-0.14, y + 0.04, 0.1]], [[0, y + 0.22, -0.36], [0.11, y + 0.0, -0.36], [0, y - 0.18, -0.36], [-0.11, y + 0.0, -0.36]], [[0, y + 0.06, -0.8], [0.06, y - 0.08, -0.8], [0, y - 0.2, -0.8], [-0.06, y - 0.08, -0.8]], [[0, y - 0.24, -1.26], [0.003, y - 0.25, -1.26], [0, y - 0.26, -1.26], [-0.003, y - 0.25, -1.26]]]), wear=wearing(5))
    LN(d, [(0.1, y + 0.08, 0.3), (0.13, y + 0.06, 0.0), (0.1, y + 0.02, -0.36), (0.055, y - 0.07, -0.78)], [(0.13, y + 0.06, 0.0), (0.1, y - 0.08, -0.16)], w=0.035, lift=0.014)
    for s in (0.12, -0.1):
        LA(d, "trim", [(-0.06, 0.24), (0, 0.27), (0.06, 0.24)], 8, at=(0, y + 0.03, s), rot=(("x", 90),), sz=1)
    GM(d, y + 0.04, 0.01, 0.1, 0.2, 1.3)
    p = FL(d, "Shards", (0, y, -0.4), sway=(0, 0, 5), bob=0.06, period=3.4)
    for a, b, h in ((0.46, -0.24, 0.3), (0.34, -0.66, 0.22), (0.12, -1.0, 0.16), (0.5, 0.34, 0.2)):
        GE(d, (h * 0.4, h), (0, y + a, b), 5, pivot=p, g="blade", rot=(("x", 60),))
    points(d, y, y - 0.24, -0.4, -1.24)


@w("mountain_root_club", "warclub")
def _(d):  # a pillar's foot: six sides of rock, roots still gripping it, ore in the cracks
    HI(d, 0.52, 0.1, pom="block")
    r = lambda y, q, tw=0: [[q * math.cos(math.radians(60 * k + tw)), y, q * math.sin(math.radians(60 * k + tw))] for k in range(6)]
    d.add("blade", loft([r(0.5, 0.13), r(0.9, 0.2, 5), r(1.0, 0.27, 8), r(1.8, 0.32, 14), r(1.86, 0.4, 14), r(2.2, 0.43, 18), r(2.3, 0.36, 18), r(2.52, 0.33, 20), r(2.6, 0.2, 20)]), wear=wearing(5))
    for k in range(5):
        a = 72 * k
        P = [(0.12, 0.45, 0), (0.24, 0.85, 0.05), (0.31, 1.2, -0.04), (0.36, 1.6, 0.06), (0.3, 1.95 + 0.1 * (k % 2), 0.0)]
        d.add("wood", tube(P, [0.055, 0.05, 0.042, 0.03, 0.008], 5).rot("y", a), tone=1.5)
    for k in range(6):
        a = 60 * k + 45
        q = gem(0.13, 0.34 + 0.06 * (k % 2), 0.13, 4, low=0.3).rot("z", -62).move(0.4, 2.02 + 0.06 * (k % 2), 0).rot("y", a)
        d.add("trim", q, wear=0.011)
    for a in (20, 140, 260):
        d.add("glow", tube([(0.3, 1.1, 0), (0.33, 1.35, 0.1), (0.35, 1.5, -0.02), (0.4, 1.8, 0.08)], 0.03, 3).rot("y", a))
    LA(d, "trim", [(0.46, 0.13), (0.52, 0.17), (0.6, 0.15)], 6)
    points(d, 1.4, 2.6)


@w("meteor_flail", "flail")
def _(d):  # a fallen star on a chain, its tail of fire frozen in stone behind it
    put_grip(d, 5, -0.52, 0.52, 0.085)
    PM(d, "claw", -0.52)
    LA(d, "wood", [(0.49, 0.08), (0.96, 0.075)], 8)
    LA(d, "trim", [(0.86, 0.09), (0.94, 0.14), (1.06, 0.14), (1.14, 0.05)], 8)
    p = FL(d, "Ball", (0, 1.04, 0), sway=(9, 0, 7), period=2.2, level=(0, 0.3, -0.95))
    d.add("trim", chain([(0, 1.06, 0), (0, 1.12, -0.3), (0, 1.0, -0.56)], 0.17, 0.028, 4, 6), pivot=p)
    rng = random.Random(6)
    b = ico(0.34, 1)
    b.v = [[k * rng.uniform(0.86, 1.1) for k in q] for q in b.v]
    d.add("blade", b.move(y=0.9, z=-0.86), pivot=p, wear=wearing(5))
    for i, (x, yy) in enumerate(((0.0, 0.2), (0.17, 0.05), (-0.17, 0.05), (0.1, -0.14), (-0.1, -0.14))):
        d.add("blade" if i % 2 else "glow", horn([(x * 1.2, 0.9 + yy, -0.72), (x * 1.6, 1.0 + yy * 1.4, -0.42), (x * 1.1, 1.12 + yy * 2.1, 0.0 - 0.1 * i % 0.3)], [0.2, 0.14, 0.004], [0.17, 0.11, 0.004]), pivot=p)
    d.add("glow", tube([(0.28, 1.0, -1.0), (0.33, 0.86, -0.9), (0.27, 0.7, -0.98)], 0.03, 3) + tube([(-0.28, 1.0, -1.0), (-0.33, 0.86, -0.9), (-0.27, 0.7, -0.98)], 0.03, 3) + tube([(0.12, 1.1, -1.1), (0, 0.92, -1.2), (0.1, 0.74, -1.12)], 0.03, 3), pivot=p)
    points(d, 0.8, 0.9, 0, -1.2)

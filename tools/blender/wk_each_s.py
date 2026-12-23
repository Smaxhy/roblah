"""WEAPON KIT, THE S WEAPONS, each as itself (wk_each.py says how these are written)."""

from wk_each import *  # noqa: F401,F403


# ── swords ────────────────────────────────────────────────────────────────────
@w("starfall_edge", "sword")
def _(d):  # a falling star: its burning head at the guard, its tail the blade, a strip of night down the middle, breaking into sparks
    HI(d, pom="star")
    PL(d, "trim", STAR(4, 0.14, 0.74, 0.8, 0, 45), 0.05, 0.12, 0.03)
    PL(d, "trim", STAR(4, 0.15, 0.5, 0.8, 0, 0), 0.04, 0.16, 0.05)
    LA(d, "trim", [(-0.09, 0.24), (0, 0.3), (0.09, 0.24)], 8, rot=[("z", 90)], at=(0, 0.8, 0))
    d.add("glow", star(8, 0.1, 0.22, 0.2, up=0.3).move(y=0.8))
    night = [(1.2, 0.0), (1.42, -0.12), (1.9, -0.1), (2.5, -0.115), (3.1, -0.06), (3.6, 0.02), (3.0, 0.08), (2.4, 0.09), (1.8, 0.12), (1.4, 0.11)]
    BL(d, [(0.95, -0.2), (1.25, -0.17), (1.6, -0.3), (1.7, -0.54), (2.05, -0.3), (2.6, -0.25), (2.72, -0.45), (3.1, -0.21), (3.6, -0.13), (4.3, 0.04), (3.55, 0.19), (3.05, 0.2), (2.85, 0.46), (2.5, 0.26), (1.95, 0.28), (1.72, 0.52), (1.42, 0.3), (1.2, 0.17), (0.95, 0.2)], 0.07, 0.13, holes=[night])
    d.add("dark", FP(Q(night, 0, 0, 1.0), 0.045, 0.02, 0.03))
    LN(d, night + night[:1], x=0.07, w=0.03, g="trim")
    ps = [(1.45, 0.02, 0.055), (1.72, -0.05, 0.04), (1.98, 0.04, 0.065), (2.3, -0.045, 0.045), (2.6, 0.02, 0.06), (2.95, 0.0, 0.04), (3.25, 0.01, 0.05)]
    for y, z, r in ps:
        g = star(4, r * 0.3, r, 0.022, up=r * 1.7)
        d.add("glow", g.move(x=0.046, y=y, z=z) + g.scale(-1, 1, 1).move(x=-0.046, y=y, z=z))
    LN(d, [p[:2] for p in ps], x=0.046, w=0.013, lift=0.006)
    for s in (1, -1):  # (the fire it trails: two tongues off its head, up past the blade's shoulders)
        PL(d, "glow", [(y, z * s) for y, z in ((0.96, 0.16), (1.18, 0.3), (1.5, 0.42), (1.98, 0.74), (1.5, 0.6), (1.12, 0.42))][::s], 0.02, 0.03, 0.01, wear=False)
        SP(d, "trim", [(0.86, 0.24 * s), (1.12, 0.5 * s), (1.5, 0.62 * s)], 0.13, 0.09)
    p = FL(d, "Shards", spin=(0, 0, 0), bob=0.05, period=2.6)
    for y, z, h in ((3.45, -0.38, 0.26), (3.95, 0.3, 0.22), (3.3, 0.46, 0.2), (2.35, -0.6, 0.17), (2.3, 0.66, 0.17)):
        GE(d, (0.1, h), (0, y, z), 4, pivot=p)
    points(d, 1.2, 4.3)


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
def _(d):  # one ray of light let out of a star: its guard is the star, two threads of light wound up the blade
    HI(d, r=0.078, pom="star")
    LA(d, "trim", [(0.46, 0.1), (0.52, 0.26), (0.57, 0.27), (0.68, 0.08)], 8)
    s = plate(STAR(8, 0.24, 0.6, 0, 0, 0), 0.04, 0.05, 0.012).rot("z", 90)
    s2 = plate(STAR(4, 0.16, 0.86, 0, 0, 45), 0.035, 0.035, 0.012).rot("z", 90)
    d.add("trim", s.move(y=0.6) + s2.move(y=0.64), wear={"w": 0.013, "least": 0.12})
    d.add("glow", star(8, 0.12, 0.33, 0.06).rot("z", 90).move(y=0.66))
    for q in ([(0, 0.6, 0.55), (0, 0.32, 0.64), (0, -0.1, 0.52), (0, -0.48, 0.16)], [(0, 0.6, -0.55), (0, 0.36, -0.6), (0, 0.12, -0.46), (0, 0.18, -0.3)], [(0.3, 0.6, 0.3), (0.36, 0.3, 0.42), (0.22, 0.02, 0.5)], [(-0.3, 0.6, 0.3), (-0.36, 0.3, 0.42), (-0.22, 0.02, 0.5)]):
        TB(d, "trim", q, [0.04, 0.037, 0.034, 0.022][:len(q)], 5)
    b = lambda u, h, t: [[0, 0.66 + u * 3.7, -h], [t, 0.66 + u * 3.7, 0], [0, 0.66 + u * 3.7, h], [-t, 0.66 + u * 3.7, 0]]
    d.add("blade", loft([b(0, 0.11, 0.08), b(0.04, 0.24, 0.1), b(0.1, 0.12, 0.08), b(0.16, 0.2, 0.09), b(0.22, 0.12, 0.08), b(0.75, 0.085, 0.055), b(0.92, 0.05, 0.035), b(1, 0.004, 0.004)]), wear=wearing(5))
    PL(d, "trim", S((0.78, 0.0), (0.98, 0.09), (1.2, 0.0)), 0.02, 0.1, 0.05)
    GM(d, 0.98, 0, 0.07, 0.1, 1.5, set_=False)
    LN(d, [(0.092, 1.26, 0), (0.078, 2.2, 0), (0.062, 3.4, 0)], w=0.028)
    n = 30
    for k in (0, math.pi):
        path = [((0.27 - 0.17 * i / n) * math.cos(k + 9.4 * i / n), 0.86 + 2.35 * i / n, (0.27 - 0.17 * i / n) * math.sin(k + 9.4 * i / n)) for i in range(n + 1)]
        d.add("trim" if k else "glow", tube(path, [0.02 * (1 - 0.6 * i / n) for i in range(n + 1)], 3))
    p = FL(d, "RingPivot", (0, 2.6, 0), spin=(0, 60, 0), period=3)
    for i, y in enumerate((1.75, 2.3, 2.85, 3.4)):
        d.add("glow", star(4, 0.028, 0.12 - 0.016 * i, 0.026, up=0.2 - 0.02 * i).move(x=0.28 - 0.04 * i, y=y).rot("y", 100 * i), pivot=p)
    points(d, 1.2, 4.36)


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
def _(d):  # the longest blade there is: white, split down its length by a tear of light, a pair of wings at its throat
    G = 0.95
    HI(d, G, 0.1, pom="drop")
    for s in (1, -1):  # (three long feathers a side, the last swept up along the blade)
        for i, (up, out, w) in enumerate(((0.34, 0.92, 0.12), (0.74, 0.86, 0.12), (1.16, 0.7, 0.11))):
            q = ST(C((1.0, 0.04), (1.0 + up * 0.4, out * 0.66), (1.0 + up, out)), [w * 0.8, w, w * 1.05, w * 0.9, w * 0.55, 0.0][:len(C((1.0, 0.04), (1.0 + up * 0.4, out * 0.66), (1.0 + up, out)))])
            PL(d, "trim" if i != 1 else "edge", [(y, z * s) for y, z in q][::s], 0.028, 0.12 - 0.022 * i, 0.02)
        PL(d, "trim", [(y, z * s) for y, z in ((0.9, 0.0), (0.92, 0.3), (0.72, 0.52), (1.0, 0.44), (1.16, 0.2), (1.2, 0.0))][::s], 0.03, 0.13, 0.04)
    n = 9
    mid = [(1.02 + 4.5 * i / n, 0.02 + 0.7 * (i / n) ** 2) for i in range(n + 1)]
    front = [(y, z - 0.035 - 0.022 * (i % 2)) for i, (y, z) in enumerate(mid)]
    BL(d, [(1.02, -0.26), (1.3, -0.24), (1.42, -0.34), (1.8, -0.27), (2.8, -0.2), (4.0, -0.01), (5.0, 0.3), (5.8, 0.82)] + front[::-1][1:], 0.062, 0.11)
    BL(d, [(y, z + 0.075 + 0.022 * (i % 2)) for i, (y, z) in enumerate(mid[:-1])] + [(5.35, 0.98), (4.75, 0.78), (4.62, 0.98), (4.25, 0.66), (3.75, 0.52), (3.6, 0.74), (3.25, 0.44), (2.75, 0.36), (2.6, 0.56), (2.25, 0.32), (1.02, 0.25)], 0.056, 0.08)
    PL(d, "glow", ST(mid[:-1], [0.085] * (n - 1) + [0.0]), 0.012, 0.036, 0.02, wear=False)
    for u, k in ((0.13, 1.0), (0.36, 0.9), (0.6, 0.8)):
        y, z = 1.02 + 4.5 * u, 0.02 + 0.7 * u * u
        PL(d, "trim", [(y - 0.12, z), (y, z - 0.27 * k), (y + 0.12, z), (y, z + 0.27 * k)], 0.03, 0.085, 0.03)
        GM(d, y, z, 0.045, 0.085, 1.2, set_=False)
    GM(d, 1.06, 0, 0.12, 0.14)
    p = FL(d, "Shards", (0, 5.2, 0.5), sway=(0, 0, 4), bob=0.06, period=3.2)
    for y, z, h in ((5.0, 1.05, 0.24), (5.45, 1.16, 0.18), (5.1, 0.02, 0.2)):
        GE(d, (0.09, h), (0, y, z), 4, pivot=p)
    tassel(d, -G - 0.4, 0.0, 0.5, 5)
    d.info["hand"] = 0.4
    points(d, 1.6, 5.8, -0.2, 0.82)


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
        d.add("blade", round__(P.paint(lambda c, nn, t, tn=tn: tn * (0.9 + 0.1 * max(0, nn[1]))), n, k * 21))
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


# ── lashes, fists, shields ────────────────────────────────────────────────────
@w("voidcoil", "whip")
def _(d):  # a serpent of the void, coiled, its jaws open at the end
    HI(d, r=0.085)
    LA(d, "trim", [(0.48, 0.09), (0.54, 0.15), (0.62, 0.14), (0.72, 0.05)], 8)
    p = FL(d, "Coil", (0, 0.7, 0), sway=(7, 0, 5), period=2.8, level=(0, 0, -1))
    r, cz, cy = 0.52, -0.92, 0.86
    pts = [(0, 0.68, 0), (0, 0.86, -0.06), (0, 0.98, -0.22)]
    N = 34
    for i in range(N + 1):
        a = math.radians(70 + 360 * i / 12)
        q = r * (1.04 - 0.34 * i / N)
        pts.append((0.09 * (i / 12 - 1.4), cy + q * math.cos(a) * 0.9, cz + q * math.sin(a)))
    pts += [(0.16, cy - 0.1, cz - 0.62), (0.12, cy + 0.02, cz - 0.86), (0.06, cy + 0.12, cz - 1.06)]
    n = len(pts)
    d.add("blade", tube(pts, [0.075 - 0.01 * i / n for i in range(n)], 6), pivot=p)
    d.add("glow", tube([(q[0] + 0.05, q[1] + 0.03, q[2]) for q in pts[3:-2:2]], 0.022, 3), pivot=p)
    for i in range(5, n - 4, 4):
        q = np.array(pts[i])
        v = q - np.array([0, cy, cz])
        v /= np.linalg.norm(v)
        d.add("trim", horn([tuple(q), tuple(q + v * 0.08 + np.array([1e-3, 0.02, 0])), tuple(q + v * 0.2)], [0.11, 0.07, 0.004], [0.05, 0.035, 0.004]), pivot=p)
    e = pts[-1]
    for s in (1, -1):
        h = FP([(0, 0.02), (0.05, 0.1), (0.3, 0.12), (0.48, 0.02), (0.3, 0.02), (0.22, -0.02)], 0.1, 0.04, 0.03)
        h = h.scale(1, 1, s).rot("x", -90 + 16 * s).move(*e)
        d.add("trim", h, pivot=p, wear=0.011)
    d.add("glow", ico(0.035, 0).move(e[0] + 0.08, e[1] + 0.09, e[2] - 0.12) + ico(0.035, 0).move(e[0] - 0.08, e[1] + 0.09, e[2] - 0.12), pivot=p)
    points(d, 0.6, 0.9, 0, e[2])


@w("thunderchain_kusarigama", "kusarigama")
def _(d):  # the sickle a thunderbolt bent round, the weight a storm in a cage
    HI(d, r=0.078)
    LA(d, "trim", [(0.48, 0.1), (0.54, 0.16), (0.7, 0.12), (0.76, 0.08)], 8)
    zig = [(0.6, 0.02), (1.0, 0.12), (1.06, -0.02), (1.36, 0.0), (1.34, -0.34), (1.52, -0.4), (1.3, -0.72), (1.38, -0.86), (0.96, -1.16)]
    BL(d, ST(zig, [0.09, 0.11, 0.12, 0.13, 0.13, 0.12, 0.1, 0.08, 0.0]), 0.05, 0.06)
    LN(d, zig[1:-1], x=0.052, w=0.032)
    SP(d, "blade", [(1.34, 0.06), (1.6, 0.16), (1.86, 0.1)], 0.18, 0.08)
    p = FL(d, "Weight", (0, 0, 0), "L", sway=(8, 0, 6), period=2.4, level=(0, -1, 0))
    for k in range(2):
        r = 0.36 + 0.1 * k
        d.add("trim", chain([((k - 0.5) * 0.12, -0.1 - r + r * math.cos(a), r * 0.75 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]], 0.18, 0.024, 3, 6), "L", p)
    d.add("trim", chain([(0.05, -0.1, 0.1), (0.06, -0.96, 0.14)], 0.18, 0.024, 3, 6), "L", p)
    d.add("grip", lathe([(-0.2, 0.06), (-0.14, 0.09), (0.12, 0.09)], 7), "L")
    c = (0.06, -1.22, 0.14)
    d.add("glow", gem(0.22, 0.34, 0.22, 6).move(*c), "L", p)
    for a in range(0, 180, 60):
        d.add("trim", hoop(0.22, 0.045, 0.03, 10, axis="x").rot("y", a).move(*c), "L", p)
    d.add("trim", lathe([(-0.42, 0.004), (-0.24, 0.1), (-0.18, 0.06)], 5).move(*c), "L", p, wear=0.011)
    d.info["oneEdge"] = True
    points(d, 0.9, 0.96, -0.2, -1.14)


@w("wyrmclaw", "claws")
def _(d):  # a dragon's hand over yours: scaled, four hooked talons and a spur
    q = 0.6
    d.add("grip", shell(-0.1, 0.7, q - 0.04, q - 0.04))
    for i in range(4):
        y = 0.66 - 0.2 * i
        for z in (-0.4, -0.13, 0.13, 0.4):
            o = Q(S((-0.2, 0), (-0.08, 0.13), (0.1, 0.14), (0.14, 0)), y, z + (0.13 if i % 2 else 0) * 0.5)
            BK(d, "blade", o, q - 0.06 + 0.02 * i, 0.09, 0.05, 0.02, wear=i == 3)
    d.add("blade", shell(0.02, 0.62, q - 0.02, q + 0.03, 0.2), wear=wearing(5))
    for i in range(4):
        z = (i - 1.5) * 0.3
        L = (1.1, 1.3, 1.26, 1.02)[i]
        P = [(q - 0.02, 0.06, z), (q + 0.24, -0.2, z * 1.1), (q + 0.22, -0.66 * L, z * 1.18), (q - 0.16, -L, z * 1.1)]
        d.add("dark", horn(P[:2] + [((P[1][0] + P[2][0]) / 2 + 0.02, (P[1][1] + P[2][1]) / 2, z * 1.14)], [0.22, 0.21, 0.17], [0.2, 0.18, 0.14]), wear=0.011)
        d.add("glow", horn(P[1:], [0.17, 0.13, 0.004], [0.13, 0.1, 0.004]).paint(lambda c, nn, t: 1.0 if c[1] < -0.6 else 0.7))
    d.add("dark", horn([(0.1, 0.1, -0.58), (0.2, -0.1, -0.86), (0.2, -0.5, -0.86), (0.05, -0.76, -0.7)], [0.2, 0.18, 0.12, 0.004], [0.18, 0.16, 0.1, 0.004]), wear=0.011)
    for a, h in ((60, 1.15), (0, 1.3), (-60, 1.15)):
        d.add("trim", HN([(q, 0.56), (q + 0.26, 0.76), (q + 0.2, h)], 0.24, 0.16).rot("y", a), wear=0.012)
    d.info["mirror"] = True
    d.point("KnuckleR", (q + 0.1, -0.7, 0)).point("Tip", (q, -1.25, 0)).point("EdgeTip", (q, -1.2, 0.4)).point("EdgeBase", (q, -1.2, -0.4))


@w("thunderclaw", "katar")
def _(d):  # three bolts driven out of one fist
    q = 0.56
    for z in (-1, 1):
        d.add("trim", FP([(0.72, -0.06), (0.62, 0.16), (0.3, 0.1), (0.24, 0.2), (-0.14, 0.12), (-0.14, -0.14), (0.3, -0.12)], 0.05, 0.02, 0.03).rot("y", 90).move(z=z * (q + 0.05)), wear=0.012)
    d.add("grip", shell(0.3, 0.46, q, q) + shell(0.0, 0.12, q, q))
    BX(d, "trim", (0.24, 0.16, q * 2 + 0.24), (0, -0.14, 0), 0.04)
    BL(d, ST([(-0.18, 0), (-0.62, 0.05), (-0.66, -0.07), (-1.2, 0.04), (-1.26, -0.05), (-2.0, 0.0)], [0.2, 0.18, 0.17, 0.12, 0.1, 0.0]), 0.075, 0.08)
    for s in (1, -1):
        o = ST([(-0.18, 0.42), (-0.5, 0.52), (-0.54, 0.42), (-0.9, 0.56), (-0.95, 0.47), (-1.42, 0.6)], [0.12, 0.11, 0.1, 0.08, 0.07, 0.0])
        BL(d, [(y, z * s) for y, z in o][::s], 0.055, 0.05)
        LN(d, [(-0.24, 0.42 * s), (-0.52, 0.5 * s), (-0.56, 0.43 * s), (-1.1, 0.53 * s)], x=0.056, w=0.028)
        SP(d, "trim", [(-0.1, 0.56 * s), (0.02, 0.8 * s), (0.4, 0.86 * s)], 0.16, 0.1)
    LN(d, [(-0.3, 0), (-0.63, 0.04), (-0.68, -0.05), (-1.22, 0.03), (-1.6, 0.0)], x=0.076, w=0.04)
    GM(d, -0.14, 0, 0.09, 0.11)
    d.info["mirror"] = True
    d.point("KnuckleR", (0, -0.5, 0)).point("Tip", (0, -2.0, 0)).point("EdgeTip", (0, -2.0, 0)).point("EdgeBase", (0, -0.4, 0))


@w("hundred_rune_gauntlet", "runegauntlet")
def _(d):  # a hand made of written plates, a wheel of runes turning round the wrist
    q = KN(d, big=0.05)
    from weapons_kit import NAMED  # noqa: F401

    rn = ([(0, 0.07), (0, -0.07)], [(-0.05, 0.05), (0.05, 0), (-0.05, -0.05)], [(0.05, 0.05), (-0.05, 0), (0.05, 0), (-0.05, -0.05)], [(0, 0.07), (0.05, 0), (0, -0.07), (-0.05, 0), (0, 0.07)])
    d.add("blade", shell(0.7, 1.2, q - 0.02, q + 0.12, 0.22), wear=wearing(5))
    d.add("trim", shell(1.18, 1.3, q + 0.12, q + 0.15, 0.22), wear=0.014)
    k = 0
    for a in range(0, 360, 90):
        for y, x in ((0.86, q + 0.045), (1.04, q + 0.085)):
            for z in (-0.3, 0.0, 0.3):
                ln = [(x, y + p[1], z + p[0]) for p in rn[k % 4]]
                k += 1
                d.add("glow", ribs([ln], 0.026, 0.018, two=False).rot("y", a))
    BK(d, "trim", NG(8, 0.32, 0.34, 0, 22.5), q + 0.02, 0.08, 0.04, 0.03)
    BK(d, "glow", STAR(4, 0.08, 0.24, 0.34, 0), q + 0.09, 0.03, 0.01, 0.012, wear=False)
    p = FL(d, "RingPivot", (0, 0.95, 0), spin=(0, 30, 0), bob=0.03, period=4)
    RG(d, 1.02, 0.12, 0.03, y=0.95, n=20, pivot=p)
    for i in range(10):
        ln = [(1.045, 0.95 + b[1] * 0.7, b[0] * 0.9) for b in rn[i % 4]]
        d.add("glow", ribs([ln], 0.022, 0.012, two=False).rot("y", 36 * i), pivot=p)


@w("shadowguard_tonfas", "tonfa")
def _(d):  # half there: smoke-edged blades that end in nothing
    y1 = 2.05
    LA(d, "trim", [(-0.95, 0.06), (-0.88, 0.11), (y1 - 0.2, 0.1), (y1 - 0.05, 0.07)], 6)
    d.add("grip", lathe([(0.0, 0.08), (0.95, 0.08)], 8).rot("z", 90), tone=0.9)
    d.add("cap", lathe([(0.93, 0.08), (0.97, 0.13), (1.06, 0.13), (1.12, 0.05)], 8).rot("z", 90))
    o = [(-0.75, 0.0), (-1.1, -0.2), (-0.7, -0.24), (-0.86, -0.44), (-0.3, -0.36), (0.2, -0.42), (0.1, -0.56), (0.7, -0.46), (1.2, -0.5), (1.1, -0.66), (1.8, -0.4), (2.3, -0.3), (2.15, -0.14), (2.55, 0.06), (1.9, 0.03)]
    BL(d, o, 0.05, 0.06)
    LN(d, [(-0.6, -0.22), (0.2, -0.27), (1.2, -0.32), (1.8, -0.24), (2.2, -0.08)], x=0.052, w=0.032)
    SP(d, "trim", [(-0.7, 0.05), (-0.86, 0.26), (-1.24, 0.3)], 0.16, 0.1)
    p = FL(d, "Shards", (0, 1.0, -0.4), sway=(0, 0, 4), bob=0.06, period=2.6)
    for a, b, h in ((2.62, -0.2, 0.2), (2.36, -0.5, 0.16), (0.44, -0.72, 0.15), (1.5, -0.74, 0.17), (-0.5, -0.6, 0.13)):
        GE(d, (h * 0.35, h), (0, a, b), 4, pivot=p, g="blade", rot=(("x", 40),))
    GM(d, 0, 0, 0.08, 0.1)
    d.info["mirror"], d.info["oneEdge"], d.info["carry"], d.info["flat"] = True, True, "hips", "z"
    points(d, -0.4, 2.5, -0.35, 0)
    d.point("KnuckleR", (0, y1, 0))


@w("last_line_aegis", "towershield")
def _(d):  # a city gate carried on an arm: two towers, an arch, a barred door of light between them
    F.arming(d, 5, "baton")
    o = [(1.5, 0.0), (1.62, 0.34), (1.95, 0.4), (1.95, 0.56), (1.78, 0.56), (1.78, 0.7), (1.95, 0.7), (1.95, 0.86), (1.78, 0.86), (1.78, 1.0), (1.95, 1.0), (1.95, 1.14), (1.4, 1.14), (1.3, 1.0), (-1.2, 1.0), (-1.45, 0.86), (-1.6, 0.5), (-2.05, 0.0)]
    full = o + [(y, -z) for y, z in o[::-1] if z > 1e-6]
    SH(d, full, 0.12, 0.07, 0.07, curve=0.14)
    arch = [(-1.0, 0.0), (-1.0, 0.44), (0.5, 0.44), (0.86, 0.28), (1.04, 0.0)]
    af = arch + [(y, -z) for y, z in arch[::-1] if z > 1e-6]
    SF(d, "trim", [((y - 0) * 1.12 + 0.02, z * 1.36) for y, z in af], 0.11, 0.09, 0.05, 0.05, [af])
    d.add("glow", relief(af, [(0.2, 0, 0.03)], [], rim=0.02, two=False).move(x=0.115).paint(lambda c, n, t: 0.62 + 0.38 * max(0, min(1, (c[1] + 1) / 2))), "L")
    for z in (-0.26, 0, 0.26):
        d.add("trim", box(0.05, 1.86, 0.07, 0.015).move(x=0.17, y=0.0, z=z), "L", wear=0.011)
    for y in (-0.6, 0.0, 0.5):
        d.add("trim", box(0.05, 0.07, 0.84, 0.015).move(x=0.18, y=y), "L", wear=0.011)
    for s in (1, -1):
        for y in (1.2, 0.5, -0.2, -0.9):
            LL(d, [(y, 0.66 * s), (y, 0.98 * s)], x=0.12, g="dark", w=0.022)
        SF(d, "glow", [(1.36, 0.7 * s), (1.36, 0.84 * s), (1.0, 0.84 * s), (1.0, 0.7 * s)][::s], 0.115, 0.02, 0.01, 0.01)
    GL(d, 1.3, 0, 0.13, 0.13)
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("stormwall_round", "roundshield")
def _(d):  # a storm seen from above: cloud arms spiralling into a crackling eye
    F.arming(d, 5, "axe")
    o = []
    for i in range(8):
        a = 45 * i
        o += [(1.32 * math.cos(math.radians(a)), 1.32 * math.sin(math.radians(a))), (1.18 * math.cos(math.radians(a + 14)), 1.18 * math.sin(math.radians(a + 14))), (1.0 * math.cos(math.radians(a + 32)), 1.0 * math.sin(math.radians(a + 32)))]
    SH(d, o, 0.09, 0.06, 0.05)
    for i in range(8):
        a = 45 * i
        P = [(r * math.cos(math.radians(a + t)), r * math.sin(math.radians(a + t))) for r, t in ((0.36, 70), (0.62, 48), (0.92, 22), (1.24, 2))]
        if i % 2 == 0:
            SF(d, "trim", ST(P, [0.07, 0.1, 0.1, 0.0]), 0.09, 0.05, 0.03, 0.015)
        else:
            LL(d, [(P[0][0], P[0][1]), (P[1][0] * 1.04, P[1][1] * 0.94), (P[1][0] * 1.1, P[1][1] * 1.12), (P[2][0], P[2][1])], x=0.09, w=0.05)
    SF(d, "trim", NG(8, 0.42), 0.09, 0.12, 0.08, 0.05)
    d.add("glow", ico(0.23, 1).scale(0.7, 1, 1).move(x=0.22), "L")
    for a in range(0, 360, 90):
        d.add("trim", horn([(0.2, 0.3, 0), (0.36, 0.26, 0.001), (0.4, 0.06, 0)], [0.12, 0.09, 0.004], [0.1, 0.07, 0.004]).rot("x", a + 45), "L", wear=0.011)
    BEND(d)


@w("sunwall_set", "shieldspear")
def _(d):  # the shield a rising sun over a wall, the spear its longest ray
    top = PO(d, 1.6, 2.8, 0.078, off=None or 1.4)
    collar(d, 5, top, 0.1)
    RB(d, S((top + 0.1, 0.07), (top + 0.2, 0.26), (top + 0.42, 0.12), (top + 0.7, 0.2), (top + 1.3, 0)), [(top + 0.14, 0, 0.08), (top + 1.0, 0, 0.05)])
    for s in (1, -1):
        SP(d, "trim", [(top + 0.06, 0.1 * s), (top + 0.2, 0.34 * s), (top + 0.56, 0.36 * s)], 0.13, 0.08)
    LN(d, [(top + 0.3, 0), (top + 1.0, 0)], x=0.07, w=0.04)
    rays = []
    for i in range(9):
        a = -80 + 20 * i
        r = 1.4 if i % 2 == 0 else 1.12
        rays += [(0.86 * math.cos(math.radians(a - 9)), 0.86 * math.sin(math.radians(a - 9))), (r * math.cos(math.radians(a)), r * math.sin(math.radians(a)))]
    rays += [(0.86 * math.cos(math.radians(89)), 0.86 * math.sin(math.radians(89)))]
    o = rays + [(-0.05, 1.0), (-0.9, 0.9), (-1.2, 0.5), (-1.3, 0.0), (-1.2, -0.5), (-0.9, -0.9), (-0.05, -1.0)]
    SH(d, o, 0.1, 0.05, 0.05)
    SF(d, "trim", A(0.02, 0, 0.72, -90, 90, 10) + [(-0.04, 0.72), (-0.04, -0.72)], 0.1, 0.08, 0.05, 0.03)
    d.add("glow", relief(A(0.1, 0, 0.5, -90, 90, 8), [(0.28, 0, 0.09)], [], rim=0.02, two=False).move(x=0.17), "L")
    for y in (-0.16, -0.46, -0.76):
        LL(d, [(y, -0.86), (y, 0.86)], x=0.1, w=0.026, g="dark")
        for z in ((-0.5, 0.1, 0.62) if y != -0.46 else (-0.24, 0.36)):
            LL(d, [(y, z), (y - 0.3, z)], x=0.1, w=0.026, g="dark")
    SF(d, "trim", [(-0.1, -1.0), (0.02, -1.02), (0.02, 1.02), (-0.1, 1.0)], 0.09, 0.08, 0.02, 0.05)
    BEND(d)
    points(d, top + 0.2, top + 1.3)


@w("sunspike_armshield", "spikeshield")
def _(d):  # noon on an arm: a disc of long spikes, no two rays the same length
    o = []
    for i in range(12):
        a = 30 * i
        r = (1.5, 0.92, 1.2, 0.96)[i % 4] * (1.12 if i == 0 else 1)
        o += [(r * math.cos(math.radians(a)), r * 0.86 * math.sin(math.radians(a))), (0.66 * math.cos(math.radians(a + 15)), 0.62 * math.sin(math.radians(a + 15)))]
    SH(d, o, 0.1, 0.06, 0.02, curve=0.08)
    SF(d, "trim", NG(12, 0.6, rz=0.56), 0.09, 0.08, 0.05, 0.04)
    for i in range(12):
        if i % 2 == 0:
            a = math.radians(30 * i)
            LL(d, [(0.66 * math.cos(a), 0.62 * math.sin(a)), ((1.2, 0.95)[(i // 2) % 2] * math.cos(a), (1.02, 0.8)[(i // 2) % 2] * math.sin(a))], x=0.095, w=0.045)
    d.add("trim", lathe([(0.0, 0.3), (0.08, 0.28), (0.62, 0.005)], 8).rot("z", -90).move(x=0.16), "L", wear=0.013)
    d.add("glow", hoop(0.38, 0.05, 0.04, 14, axis="x").move(x=0.19), "L")
    fist_shell(d, 5, "R", 0.0)
    for z in (-0.42, -0.14, 0.14, 0.42):
        d.add("trim", lathe([(0, 0.11), (0.42, 0.004)], 5).rot("x", 180).rot("z", 24).move(0.3, -0.24, z), "R", wear=0.011)
    d.add("glow", relief(NG(8, 0.18, 0.4, 0), [(0.4, 0, 0.05)], [], rim=0.02, two=False).move(x=0.63), "R")
    BEND(d)
    d.point("KnuckleR", (0.4, -0.5, 0), "R")
    points(d, -0.3, -0.3, -0.45, 0.45)


# ── thrown ────────────────────────────────────────────────────────────────────
@w("voidstar_shuriken", "shuriken")
def _(d):  # a star with its middle gone: five blades turning round a hole
    y = 0.6  # (its lowest point is in the fist)
    o = []
    for i in range(5):
        a = 72 * i
        for t, r in ((-8, 0.74), (16, 0.42), (30, 0.36), (46, 0.44)):
            o.append((y + r * math.cos(math.radians(a + t)), r * math.sin(math.radians(a + t))))
    BL(d, o, 0.05, 0.06, holes=[NG(5, 0.17, y, 0, 36)])
    LN(d, NG(5, 0.25, y, 0, 36) + NG(5, 0.25, y, 0, 36)[:1], x=0.051, w=0.04)
    for s in (1, -1):
        g = FP(Q(o, 0, 0, 0.78, turn=0), 0.036, 0.04, 0.006, [Q(NG(5, 0.17, y, 0, 36), 0, 0, 0.78)]).move(y=-0.78 * y).rot("x", 34 * s).move(x=0.1 * s, y=y - 0.1, z=-0.4 * s)
        d.add("dark", g, wear={"to": "trim", "w": 0.012, "least": 0.12})
    p = FL(d, "Star", (0, y, 0), spin=(60, 0, 0), bob=0.0, period=3)
    d.add("glow", gem(0.13, 0.2, 0.13, 6).move(y=y), pivot=p)
    points(d, y - 0.4, y + 0.7)


@w("jr_comet_chakrams", "chakram")
def _(d):  # a ring that is a comet: its head at one place, its tail all the way round
    y, r = 0.56, 0.62  # (its tail runs through the fist, wrapped there)
    P = [(y - r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a in range(30, 384, 18)]
    BL(d, ST(P, [0.2, 0.19, 0.17, 0.16, 0.14, 0.13, 0.12, 0.11, 0.1, 0.09, 0.08, 0.07, 0.06, 0.05, 0.045, 0.04, 0.03, 0.03, 0.02, 0.0]), 0.05, 0.05)
    for k, (a, L) in enumerate(((60, 0.5), (110, 0.44), (160, 0.38), (210, 0.32), (260, 0.24))):
        b = math.radians(a)
        c = np.array([y - (r + 0.1) * math.cos(b), (r + 0.1) * math.sin(b)])
        t = np.array([math.sin(b), math.cos(b)])
        n = np.array([-math.cos(b), math.sin(b)])
        PL(d, "trim" if k % 2 == 0 else "blade", ST([tuple(c - n * 0.06), tuple(c + t * L * 0.5 + n * 0.05), tuple(c + t * L + n * 0.2)], [0.07, 0.05, 0.0]), 0.02, 0.04, 0.01)
    LN(d, P[1:-3], x=0.05, w=0.035)
    d.add("glow", gem(0.24, 0.3, 0.3, 6).move(0, P[0][0], P[0][1]))
    d.add("trim", hoop(0.2, 0.05, 0.04, 10, axis="x").move(0, P[0][0], P[0][1]))
    RIMGRIP(d, y - r, 0.2)
    points(d, y - 0.55 * r, y + r, -0.7 * r)


@w("solar_arc_boomerang", "boomerang")
def _(d):  # a quarter of the sun's edge, flares thrown off it
    P = [(1.02 - 1.0 * math.cos(math.radians(a)) + 0.0, -0.98 + 1.06 * math.sin(math.radians(a))) for a in range(36, 200, 14)]
    HI(d, 0.42, 0.08, pom="disc")
    B = C((0.3, 0.02), (0.9, 0.08), (1.4, -0.06), (1.72, -0.44), (1.78, -0.92), (1.62, -1.4), n=3)
    BL(d, ST(B, [0.13, 0.16, 0.19, 0.2, 0.2, 0.19, 0.17, 0.12, 0.0]), 0.06, 0.08)
    LN(d, B[2:-2], x=0.06, w=0.05)
    for i, h in ((3, 0.2), (5, 0.34), (7, 0.44), (9, 0.4), (11, 0.32), (13, 0.2)):
        p, q = np.array(B[i]), np.array(B[i + 1])
        t = (q - p) / np.linalg.norm(q - p)
        n = np.array([-t[1], t[0]])
        PL(d, "trim", [tuple(p - t * 0.12 + n * 0.12), tuple(p + n * (0.14 + h) - t * 0.12), tuple(p + t * 0.13 + n * 0.12)], 0.02, 0.045, 0.012)
    GM(d, 1.5, -0.18, 0.1, 0.065)
    points(d, 0.8, 1.62, 0, -1.38)


@w("starbind_bolas", "bolas")
def _(d):  # three captured stars, each in its own bent orbit, on threads of light
    HI(d, 0.3, 0.09, pom=False)
    for i, (a, L) in enumerate(((20, 1.0), (140, 1.36), (260, 1.66))):
        p = FL(d, "Ball%d" % i if i else "Ball", (0, 0.28, 0), sway=(7 + 2 * i, 0, 9 - 2 * i), period=2.2 + 0.3 * i, level=(0, 1, 0))
        x, z = 0.2 * math.cos(math.radians(a)), 0.2 * math.sin(math.radians(a))
        d.add("glow", tube([(0, 0.26, 0), (x * 0.6, L * 0.6, z * 0.6), (x, L, z)], 0.016, 3), pivot=p)
        c = (x, L + 0.14, z)
        d.add("blade", ico(0.15, 1).move(*c), pivot=p, wear=wearing(5))
        d.add("glow", star(4, 0.05, 0.13, 0.03).move(x=0.15, y=0).move(*c) + star(4, 0.05, 0.13, 0.03).rot("y", 180).move(x=-0.15).move(*c), pivot=p)
        d.add("trim", hoop(0.25, 0.04, 0.025, 14, 20, 320, taper=True).rot("z", 28 - 30 * i).rot("y", 40 * i).move(*c), pivot=p)
    points(d, 0.4, 1.8)


@w("gravity_sling", "sling")
def _(d):  # the stone so heavy the air bends round it: rings closing on a black core
    HI(d, 0.26, 0.085, pom=False)
    p = FL(d, "Cradle", (0, 0.24, 0), sway=(11, 0, 6), period=2.4, level=(0, 1, 0))
    L = 1.3
    for s in (1, -1):
        d.add("trim", chain([(0, 0.22, 0), (0, L * 0.55, s * 0.12), (0, L, s * 0.3)], 0.17, 0.022, 3, 6), pivot=p)
        d.add("trim", horn([(0, L - 0.08, 0.3 * s), (0, L + 0.18, 0.36 * s), (0, L + 0.42, 0.16 * s)], [0.13, 0.12, 0.004], [0.1, 0.09, 0.004]), pivot=p, wear=0.011)
    d.add("dark", ico(0.19, 1).move(y=L + 0.08), pivot=p)
    for k, r in enumerate((0.25, 0.33, 0.42)):
        d.add("glow", hoop(r, 0.022, 0.018, 16, 0, 360 if k < 2 else 250, taper=k == 2).rot("z", 20 - 26 * k).rot("y", 50 * k).move(y=L + 0.08), pivot=p)
    points(d, 0.4, L + 0.4)


@w("silent_star_blowgun", "blowgun")
def _(d):  # a flute for one note: the star at its mouth opens like a flower
    y0, y1 = -0.8, 2.3
    d.add("wood", lathe([(y0, 0.08), (y1, 0.066)], 8))
    HI(d, 0.5, 0.092, pom=False)
    LA(d, "trim", [(y0 - 0.2, 0.15), (y0 - 0.1, 0.09), (y0 + 0.06, 0.1)], 8)
    LA(d, "trim", [(y1 - 0.3, 0.07), (y1 - 0.2, 0.13), (y1, 0.09), (y1 + 0.06, 0.12)], 8)
    d.add("dark", lathe([(y1 + 0.061, 0.055), (y1 + 0.07, 0.055)], 8))
    for a in range(0, 360, 72):
        q = plate(S((0, 0.05), (0.22, 0.12), (0.62, 0)), 0.03, 0.03, 0.01).rot("z", -58).move(0.06, y1 - 0.02, 0).rot("y", a)
        d.add("blade", q, wear=wearing(5))
        q = plate(S((0, 0.03), (0.1, 0.05), (0.34, 0)), 0.02, 0.02, 0.008).rot("z", -30).move(0.08, y1 - 0.02, 0).rot("y", a + 36)
        d.add("trim", q)
    for i, y in enumerate((0.8, 1.05, 1.3, 1.55)):
        LA(d, "cap", [(y - 0.04, 0.085), (y, 0.1), (y + 0.04, 0.085)], 8)
        d.add("glow", star(4, 0.02, 0.06, 0.02, up=0.1).move(x=0.09, y=y + 0.12) + star(4, 0.02, 0.06, 0.02, up=0.1).rot("y", 180).move(x=-0.09, y=y + 0.12))
    p = FL(d, "Star", (0, y1 + 0.42, 0), spin=(0, 50, 0), bob=0.04, period=2.6)
    d.add("glow", star(4, 0.03, 0.12, 0.05, up=0.2).move(y=y1 + 0.42), pivot=p)
    tassel(d, 1.7, -0.12, 0.5, 5)
    points(d, 0.6, y1)


# ── bows ──────────────────────────────────────────────────────────────────────
@w("skypiercer", "bow")
def _(d):  # a falcon stooping: folded wings for limbs, feather over feather
    H, zs = 2.15, 0.6
    P = C((0.24, 0.0), (0.7, -0.12), (1.2, 0.02), (1.7, 0.3), (H, zs), n=2)
    LIMB(d, P, [0.17, 0.15, 0.13, 0.1, 0.06], 0.11)
    for i, (y, z, L) in enumerate(((0.62, -0.12, 0.5), (0.95, -0.06, 0.6), (1.28, 0.06, 0.66), (1.6, 0.24, 0.66), (1.9, 0.42, 0.56))):
        q = FP(ST([(y - 0.1, z), (y + L * 0.5, z - 0.2), (y + L, z - 0.12)], [0.08, 0.09, 0.0]), 0.035 - 0.003 * i, 0.03, 0.008)
        BOTH(d, "blade" if i % 2 == 0 else "trim", q)
    BOTH(d, "trim", FP([(0.22, -0.2), (0.24, 0.15), (0.5, 0.12), (0.74, -0.02), (0.6, -0.22), (0.4, -0.18), (0.34, -0.42)], 0.1, 0.03, 0.05))
    BOTH(d, "glow", ribs([[(0.066, y, z) for y, z in P[1:-1]]], 0.03, 0.012))
    for s in (1, -1):
        d.add("glow", stone(0.4 * s, 0, 0.09, 0.055, 0.1, 0.035))
    BOW(d, H, zs)


@w("aurora_longbow", "longbow")
def _(d):  # curtains of northern light hanging off two ribs of ice
    H, zs = 2.75, 0.6
    P = C((0.24, 0.0), (0.9, -0.06), (1.7, 0.1), (2.3, 0.34), (H, zs), n=2)
    LIMB(d, P, [0.18, 0.15, 0.12, 0.1, 0.06], 0.12)
    for k, (o0, dz) in enumerate(((0.1, -0.16), (0.0, -0.3))):
        top = [(0.6 + 0.24 * i, float(np.interp(0.6 + 0.24 * i, [a for a, b in P], [b for a, b in P])) - 0.05 - 0.02 * k) for i in range(8)]
        low = [(y + 0.05, z + dz - (0.16 if i % 2 else 0.02) - 0.03 * k) for i, (y, z) in enumerate(top)]
        q = relief(top + low[::-1], [], [], rim=0.012).move(x=0.02 * (1 - 2 * k))
        q = q.paint(lambda c, n, t, k=k: (0.7, 1.0, 0.9) if (int(c[1] * 4) + k) % 3 == 0 else (0.85, 0.75, 1.0) if (int(c[1] * 4) + k) % 3 == 1 else (0.6, 0.85, 1.0))
        d.add("glow", q + q.scale(1, -1, 1))
    for y in (0.75, 1.35, 1.95):
        z = float(np.interp(y, [a for a, b in P], [b for a, b in P]))
        BOTH(d, "trim", box(0.17, 0.09, 0.24, 0.03).move(y=y, z=z))
    BOTH(d, "trim", FP([(0.22, -0.18), (0.24, 0.14), (0.62, 0.1), (0.52, -0.12), (0.7, -0.26), (0.36, -0.22)], 0.1, 0.03, 0.05))
    BOTH(d, "blade", gem(0.16, 0.6, 0.16, 5, low=0.3).rot("x", -30).move(y=H + 0.12, z=zs - 0.12))
    BOW(d, H, zs)


@w("long_horizon_bow", "longbow")
def _(d):  # one long straight line with the wind bending only its ends; a lens to see that far
    H, zs = 2.7, 0.46
    P = C((0.24, 0.02), (1.0, 0.0), (1.9, 0.04), (2.4, 0.22), (H, zs), (H + 0.12, zs + 0.28), n=2)
    LIMB(d, P, [0.13, 0.13, 0.12, 0.1, 0.08, 0.01], 0.13)
    P2 = C((0.5, -0.24), (1.2, -0.3), (1.9, -0.16), (2.3, 0.06), n=2)
    LIMB(d, P2, [0.05, 0.07, 0.06, 0.03], 0.06, "trim")
    for y, z0, z1 in ((0.62, -0.26, 0.0), (1.2, -0.3, 0.0), (1.85, -0.18, 0.02)):
        BOTH(d, "trim", box(0.05, 0.05, abs(z1 - z0), 0.012).move(y=y, z=(z0 + z1) / 2))
    BOTH(d, "glow", ribs([[(0.07, 0.6, 0.0), (0.07, 1.9, 0.03)]], 0.028, 0.012))
    d.add("trim", hoop(0.24, 0.07, 0.05, 16, axis="z").move(x=0.0, y=0.52, z=-0.32), wear=0.011)
    d.add("glow", plate(NG(12, 0.2), 0.06, 0.02, 0.008).rot("y", 90).move(y=0.52, z=-0.32), tone=0.7)
    BOTH(d, "trim", FP([(0.2, -0.16), (0.24, 0.14), (0.5, 0.12), (0.62, 0.0), (0.5, -0.16)], 0.1, 0.03, 0.05))
    p = FL(d, "Tassel", (0, -H + 0.1, zs), sway=(12, 0, 8), period=2.2)
    PL(d, "cloth", ST(C((-H + 0.1, zs), (-H - 0.1, zs + 0.3), (-H + 0.05, zs + 0.7)), [0.03, 0.07, 0.06, 0.0]), 0.01, 0.012, 0.008, wear=False, pivot=p)
    BOW(d, H, zs, r=0.09)


@w("dawnwing_recurve", "recurve")
def _(d):  # two swans' necks, a sunrise between them
    H, zs = 1.85, 0.62
    P = C((0.26, 0.02), (0.7, -0.2), (1.15, -0.02), (1.5, 0.42), (H, 0.6), (H + 0.26, 0.36), (H + 0.2, 0.08), n=2)
    LIMB(d, P, [0.2, 0.18, 0.15, 0.12, 0.1, 0.09, 0.09], 0.13)
    e = (H + 0.2, 0.06)
    BOTH(d, "blade", FP(Q([(0.1, 0.02), (0.1, -0.1), (-0.04, -0.14), (-0.1, -0.04), (-0.06, 0.06)], *e), 0.06, 0.02, 0.02))
    BOTH(d, "trim", FP(Q([(0.02, -0.12), (-0.08, -0.3), (-0.1, -0.1)], *e), 0.035, 0.015, 0.012))
    for i in range(4):
        y, z = 0.6 + 0.22 * i, (-0.18, -0.16, -0.04, 0.1)[i]
        BOTH(d, "blade" if i % 2 == 0 else "trim", FP(ST(C((y - 0.04, z - 0.04), (y + 0.12, z - 0.3), (y + 0.42, z - 0.46 + 0.05 * i)), [0.07, 0.08, 0.05, 0.0]), 0.035, 0.03, 0.008))
    for i in range(5):
        a = -50 + 25 * i
        d.add("trim" if i % 2 == 0 else "glow", FP(S((0.0, 0.05), (0.34 if i % 2 == 0 else 0.24, 0.0)), 0.04, 0.02, 0.012).move(y=0.14).rot("x", -90 + a).move(z=-0.08))
    BOTH(d, "glow", ribs([[(0.07, y, z) for y, z in P[1:7]]], 0.032, 0.012))
    BOW(d, H - 0.05, zs)


@w("frostline_compound", "compound")
def _(d):  # a machine grown out of ice: cams that are snowflakes, limbs that are icicles
    H, zs = 1.75, 0.5
    o = [(0.0, 0.1), (0.3, 0.15), (0.6, 0.0), (0.98, -0.2), (1.1, -0.46), (0.86, -0.4), (0.8, -0.6), (0.6, -0.34), (0.52, -0.46), (0.36, -0.14), (0.0, -0.1)]
    full = o + [(-y, z) for y, z in reversed(o) if y > 0]
    win = [(0.42, 0.02), (0.66, -0.1), (0.8, -0.26), (0.6, -0.2)]
    BL(d, full, 0.09, 0.03, 0.04, holes=[win, [(-y, z) for y, z in win]])
    d.add("grip", grip(0.5, 0.09, 4, 8, sz=1.2))
    LIMB(d, [(0.92, -0.34), (1.3, -0.16), (H, 0.2)], [0.15, 0.13, 0.08], 0.17, "blade")
    for y, z, h in ((1.05, -0.36, 0.34), (1.25, -0.26, 0.26), (1.45, -0.12, 0.2)):
        BOTH(d, "blade", gem(0.08, h, 0.08, 4, low=0.2).rot("x", 200).move(y=y, z=z - h * 0.4))
    for s in (1, -1):
        g = Geo()
        for k in range(6):
            g += box(0.05, 0.26, 0.05, 0.01).move(y=0.13).rot("x", 60 * k)
            g += (box(0.045, 0.11, 0.035).rot("x", 50).move(y=0.17, z=0.03) + box(0.045, 0.11, 0.035).rot("x", -50).move(y=0.17, z=-0.03)).rot("x", 60 * k)
        d.add("trim", g.move(y=H * s, z=0.3))
        d.add("glow", ico(0.07, 0).move(0, H * s, 0.3))
    for x in (0.05, -0.05):
        d.add("glow", lathe([(-H, 0.009), (H, 0.009)], 3).move(x=x, z=0.16))
    BOTH(d, "glow", ribs([[(0.092, 0.3, 0.05), (0.092, 0.84, -0.3), (0.092, 1.02, -0.42)]], 0.03, 0.012))
    d.add("trim", lathe([(0, 0.03), (0.62, 0.025), (0.66, 0.06), (0.74, 0.004)], 6).rot("x", -90).move(y=-0.34, z=-0.12))
    F.bow_string(d, H - 0.04, zs)
    F.arrow(d, 5, zs, 1.7)
    d.point("EdgeBase", (0, -H, 0.3)).point("EdgeTip", (0, H, 0.3)).point("Tip", (0, 0, -1.4)).point("Core", (0, 0, 0))


@w("starbolt_crossbow", "crossbow")
def _(d):  # its bow a shooting star's trail, the star at the muzzle
    XB(d, 1.0, prod=([(0.0, 1.13), (0.36, 1.3), (0.8, 1.16), (1.14, 0.78), (1.3, 0.92)], [0.22, 0.19, 0.14, 0.1, 0.02], 0.12))
    XP(d, "trim", [(1.2, 0.1), (1.44, 0.3), (1.32, 0.52), (1.62, 0.72), (1.24, 0.66), (1.08, 0.3)], z=0.06, t=0.05)
    s = FP(STAR(4, 0.1, 0.4), 0.06, 0.04, 0.012) + FP(STAR(4, 0.08, 0.24, turn=45), 0.08, 0.03, 0.02)
    d.add("trim", s.rot("y", 90).move(y=1.16, z=-0.08), wear=0.011)
    d.add("glow", gem(0.17, 0.26, 0.17, 4).move(y=1.16, z=0.02))
    PL(d, "trim", [(-0.9, 0.12), (-1.14, 0.3), (-1.3, 0.26), (-1.06, 0.02), (-1.2, -0.26), (-0.94, -0.2)], 0.025, 0.09, 0.04)
    for y in (0.7, 0.9):
        BX(d, "cap", (0.2, 0.06, 0.22), (0, y, 0), 0.02)


@w("eclipse_arbalest", "arbalest")
def _(d):  # a sun and its shadow at the front: the bolt goes through the ring of fire
    y1 = XB(d, 1.5, prod=([(0.0, 1.62), (0.46, 1.84), (0.98, 1.66), (1.36, 1.2), (1.34, 0.86)], [0.26, 0.24, 0.19, 0.13, 0.03], 0.17))
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    d.add("trim", hoop(0.42, 0.14, 0.12, 18, axis="y").move(y=y1 + 0.12, z=0.1), wear=0.013)
    d.add("glow", hoop(0.34, 0.05, 0.05, 18, axis="y").move(y=y1 + 0.16, z=0.1))
    for a in range(0, 360, 45):
        d.add("trim", HN([(0.44, y1 + 0.12), (0.56, y1 + 0.18), (0.62, y1 + (0.5 if a % 90 == 0 else 0.34))], 0.15, 0.1).rot("y", a + 22).move(z=0.1), wear=0.011)
    d.add("dark", lathe([(-0.05, 0.2), (0.05, 0.2)], 12).rot("x", 90).move(y=-0.7, z=0.3), wear=0.012)
    d.add("glow", hoop(0.21, 0.04, 0.03, 12, axis="z").move(y=-0.7, z=0.36))
    XP(d, "trim", [(1.56, 0.1), (1.7, 0.5), (1.56, 0.9), (1.42, 0.5)], z=-0.06, t=0.05)
    PL(d, "trim", [(-1.4, 0.16), (-1.72, 0.3), (-1.6, -0.02), (-1.86, -0.34), (-1.4, -0.3)], 0.03, 0.1, 0.04)
    d.point("OffGrip", (0, 1.0, 0))


@w("meteor_crossbows", "handbows")
def _(d):  # fists of burning rock, their arms breaking apart as they fly
    XB(d, 0.8, stock=False, prod=([(0.0, 0.92), (0.26, 0.98), (0.5, 0.84)], [0.24, 0.2, 0.12], 0.14))
    rng = random.Random(2)
    b = ico(0.24, 1)
    b.v = [[q * rng.uniform(0.85, 1.12) for q in p] for p in b.v]
    d.add("blade", b.move(y=0.84, z=-0.06), wear=wearing(5))
    d.add("glow", tube([(0.2, 0.98, 0.02), (0.24, 0.84, -0.06), (0.18, 0.7, 0.0)], 0.028, 3) + tube([(-0.2, 0.98, 0.02), (-0.24, 0.84, -0.06), (-0.18, 0.7, 0.0)], 0.028, 3))
    for x, y, h, a in ((0.56, 0.78, 0.26, 40), (0.72, 0.64, 0.2, 60), (0.84, 0.48, 0.15, 80)):
        for s in (1, -1):
            d.add("blade", gem(0.12, h, 0.12, 5).rot("z", -a * s).move(x * s, y, 0.05), wear=wearing(5))
    d.add("glow", tube([(0.5, 0.82, 0.05), (0.7, 0.66, 0.05), (0.86, 0.46, 0.05)], 0.018, 3) + tube([(-0.5, 0.82, 0.05), (-0.7, 0.66, 0.05), (-0.86, 0.46, 0.05)], 0.018, 3))
    for s in (1, -1):
        d.add("trim", horn([(0.1 * s, 0.98, 0.0), (0.2 * s, 1.2, 0.06), (0.1 * s, 1.5, 0.1)], [0.14, 0.1, 0.004], [0.1, 0.08, 0.004]), wear=0.011)
    PM(d, "claw", -0.52)


# ── wands, sceptres, pens and fans ────────────────────────────────────────────
@w("vesper_wand", "wand")
def _(d):  # a splinter of night held in a silver setting of thorns
    HI(d, 0.45, 0.07, pom="moon")
    LA(d, "trim", [(0.44, 0.075), (0.5, 0.12), (0.58, 0.07), (0.8, 0.06)], 6)
    d.add("blade", loft([[[0.045 * k * math.cos(a), y, 0.075 * k * math.sin(a)] for a in (0, math.pi / 2, math.pi, 3 * math.pi / 2)] for y, k in ((0.72, 1.0), (0.95, 1.7), (1.2, 1.25), (2.0, 0.05))]), wear=wearing(5))
    LN(d, [(0.078, 0.95, 0), (0.058, 1.2, 0), (0.02, 1.7, 0)], w=0.024)
    for k, (a, h) in enumerate(((0, 1.5), (90, 1.22), (180, 1.36), (270, 1.14))):
        d.add("trim", HN([(0.06, 0.62), (0.2, 0.76), (0.2, 1.0), (0.11, h)], 0.08, 0.06).rot("y", a + 45), wear=0.01)
        d.add("trim", HN([(0.17, 0.8), (0.28, 0.86), (0.3, 1.0)], 0.05, 0.04).rot("y", a + 45))
    d.add("glow", gem(0.12, 0.2, 0.12, 6).move(y=0.68))
    p = FL(d, "RingPivot", (0, 1.3, 0), sway=(14, 0, 10), period=4)
    RG(d, 0.26, 0.04, 0.02, 20, 200, 1.3, taper=True, pivot=p, tilt=None)
    points(d, 0.7, 2.0)


@w("dawn_scepter", "scepter")
def _(d):  # a sunrise on a stick: rays standing up off a horizon
    HA(d, 1.1, 0.082)
    y = 1.12
    LA(d, "trim", [(y - 0.14, 0.09), (y - 0.04, 0.2), (y + 0.02, 0.2), (y + 0.06, 0.1)], 8)
    PL(d, "trim", [(y + 0.02, -0.62), (y + 0.12, -0.66), (y + 0.16, 0.66), (y + 0.02, 0.62)], 0.03, 0.1, 0.05)
    PL(d, "glow", A(y + 0.14, 0, 0.32, -90, 90, 8), 0.08, 0.1, 0.03, wear=False)
    for i in range(7):
        a = -75 + 25 * i
        L = (0.62, 0.4)[i % 2]
        q = FP(S((0, 0.05), (L * 0.4, 0.075), (L, 0)), 0.045, 0.03, 0.01).move(y=0.36).rot("x", a).move(y=y + 0.14)
        d.add("trim" if i % 2 == 0 else "blade", q, wear=0.011)
    for s in (1, -1):
        for i in range(3):
            PL(d, "blade", [(p, z * s) for p, z in ST(C((y + 0.02, 0.3 + 0.1 * i), (y - 0.12 - 0.08 * i, 0.5 + 0.06 * i), (y + 0.1 - 0.16 * i, 0.86 - 0.02 * i)), [0.05, 0.06, 0.04, 0.0])][::s], 0.02, 0.05 - 0.008 * i, 0.012)
    d.point("Star", (0, y + 0.3, 0)).point("Core", (0, y + 0.3, 0))
    points(d, y, y + 1.1)


@w("jr_daybreak_scepter", "scepter")
def _(d):  # the nation's: a torch in a laurel crown, a globe of first light in it
    HA(d, 1.05, 0.082, pom="crown")
    y = 1.0
    RD(d, "trim", HN([(0.08, y), (0.3, y + 0.1), (0.36, y + 0.4), (0.26, y + 0.66)], 0.17, 0.07), 6)
    LA(d, "trim", [(y - 0.06, 0.1), (y + 0.06, 0.24), (y + 0.12, 0.26), (y + 0.16, 0.16)], 12)
    d.add("glow", ico(0.23, 1).move(y=y + 0.4))
    for s in (1, -1):
        stem = C((y - 0.1, 0.14 * s), (y + 0.1, 0.5 * s), (y + 0.55, 0.62 * s), (y + 1.0, 0.36 * s), n=3)
        TB(d, "trim", stem, 0.022, 4)
        for i in range(1, len(stem) - 1):
            p, q = np.array(stem[i]), np.array(stem[i + 1])
            t = (q - p) / np.linalg.norm(q - p)
            for e in (1, -1):
                n = np.array([-t[1], t[0]]) * e
                PL(d, "blade", [tuple(p), tuple(p + t * 0.1 + n * 0.1), tuple(p + t * 0.26 + n * 0.12), tuple(p + t * 0.14 + n * 0.02)][::e], 0.012, 0.024, 0.008, wear=False)
    d.add("trim", FP(STAR(5, 0.06, 0.15), 0.05, 0.02, 0.015).move(y=y + 1.04), wear=0.01)
    d.point("Star", (0, y + 0.4, 0)).point("Core", (0, y + 0.4, 0))
    points(d, y, y + 1.1)


@w("rainmaker_wand", "dewwand")
def _(d):  # a cloud on a stem with the rain always just about to fall
    HI(d, 0.45, 0.066, pom="drop")
    d.soft.add("blade")
    TB(d, "trim", [(0.44, 0), (0.8, 0.06), (1.2, 0.0), (1.4, -0.04)], [0.05, 0.045, 0.04, 0.035], 6)
    c = Geo()
    for x, y, z, r in ((0, 1.56, 0, 0.26), (0.05, 1.5, 0.27, 0.19), (-0.04, 1.5, -0.26, 0.2), (0.0, 1.46, 0.45, 0.12), (0.03, 1.46, -0.44, 0.13), (0.12, 1.62, 0.12, 0.16), (-0.12, 1.63, -0.1, 0.17)):
        q = ico(r, 1)
        q.v = [[a, max(b, -r * 0.42), e] for a, b, e in q.v]
        c += q.move(x, y, z)
    d.add("blade", c)
    p = FL(d, "Core", (0, 1.3, 0), bob=0.07, period=1.6)
    for x, y, z, h in ((0.06, 1.18, -0.36, 0.17), (-0.05, 1.08, -0.18, 0.2), (0.08, 1.14, 0.2, 0.18), (-0.04, 1.02, 0.36, 0.16)):
        d.add("glow", lathe([(-h * 0.4, h * 0.1), (-h * 0.2, h * 0.24), (h * 0.1, h * 0.2), (h * 0.6, 0.003)], 6).move(x, y, z), pivot=p)
    bolt = [(1.4, 0.05), (1.2, 0.12), (1.24, 0.02), (0.98, 0.1)]
    PL(d, "glow", ST(bolt, [0.05, 0.05, 0.04, 0.0]), 0.01, 0.03, 0.015, wear=False)
    points(d, 0.6, 1.9)


@w("first_word_quill", "quill")
def _(d):  # a great white plume, its nib a point of light, the word still hanging in the air
    HI(d, 0.45, 0.062, pom="drop")
    d.soft.add("blade")
    LA(d, "trim", [(0.4, 0.07), (0.46, 0.1), (0.54, 0.05)], 8)
    ln = C((0.5, 0.0), (1.1, 0.12), (1.7, 0.1), (2.3, -0.22), n=3)
    up, dn = [], []
    for i, (y, z) in enumerate(ln):
        u = i / (len(ln) - 1)
        w_ = 0.34 * math.sin(math.pi * min(1, u * 0.9 + 0.12)) ** 0.8
        up.append((y + 0.12, z + w_))
        dn.append((y + 0.08, z - w_ * 0.8))
        if i in (2, 4, 6):
            up.append((y + 0.16, z + w_ * 0.45))
        if i in (3, 5):
            dn.append((y + 0.12, z - w_ * 0.35))
    BL(d, [ln[0]] + dn[1:-1] + [(2.42, -0.4)] + up[1:-1][::-1], 0.03, 0.05, 0.005)
    TB(d, "trim", ln, [0.045 - 0.004 * i for i in range(len(ln))], 5)
    LN(d, *[[(ln[i][0], ln[i][1]), (ln[i][0] + 0.14, ln[i][1] + 0.2)] for i in (2, 4, 6)], x=0.032, w=0.018)
    LA(d, "glow", [(-1.02, 0.003), (-0.86, 0.045), (-0.74, 0.03)], 4)
    p = FL(d, "RingPivot", (0, 1.6, 0), sway=(0, 14, 0), bob=0.05, period=3.4)
    for pts in ([(1.3, -0.5), (1.5, -0.42), (1.42, -0.6), (1.62, -0.52)], [(1.72, -0.62), (1.9, -0.56), (1.84, -0.72)], [(2.0, -0.66), (2.12, -0.58)]):
        d.add("glow", tube([(0, *q) for q in pts], 0.018, 3), pivot=p)
    points(d, 0.6, 2.4)


@w("ninth_wind_fan", "warfan")
def _(d):  # nine blades, each a gust: they curl over at the end like breaking waves
    HI(d, 0.46, 0.08, pom="ring")
    d.add("trim", lathe([(-0.09, 0.13), (0.09, 0.13)], 8).rot("z", 90).move(y=0.52), wear=0.012)
    for i in range(9):
        a = -84 + 21 * i
        s = 1 if a < 0 else -1 if a > 0 else 1
        L = 1.5 + 0.12 * math.cos(math.radians(a))
        o = ST(C((0.0, 0.0), (0.7, -0.03 * s), (1.2, 0.0), (L, 0.14 * s), (L - 0.12, 0.32 * s), n=2), [0.05, 0.09, 0.13, 0.16, 0.18, 0.17, 0.13, 0.08, 0.0])
        q = FP(o, 0.028, 0.03, 0.006).rot("x", a).move(x=0.016 * (i - 4), y=0.52)
        d.add("blade" if i % 2 == 0 else "trim", q, wear=wearing(5) if i % 2 == 0 else 0.01)
        d.add("glow", ribs([[(0.03, 0.4, 0), (0.03, 1.3, 0.02 * s)]], 0.022, 0.01).rot("x", a).move(x=0.016 * (i - 4), y=0.52))
    TB(d, "glow", [(0.09, 0.52 + 0.98 * math.cos(math.radians(a)), 0.98 * math.sin(math.radians(a))) for a in range(-84, 85, 14)], 0.02, 3)
    GM(d, 0.52, 0, 0.07, 0.09, 1.0)
    points(d, 0.9, 2.1, -1.0, 0)


@w("storm_roc_fan", "featherfan")
def _(d):  # seven flight feathers of a bird the size of a storm
    HI(d, 0.46, 0.08, pom="claw")
    d.soft.add("blade")
    LA(d, "trim", [(0.44, 0.1), (0.52, 0.2), (0.62, 0.16), (0.72, 0.2), (0.78, 0.1)], 8)
    for i, L in enumerate((1.15, 1.5, 1.75, 1.9, 1.7, 1.45, 1.1)):
        a = -66 + 22 * i
        o = [(0.1, -0.03), (0.3, -0.16), (0.8, -0.2), (0.86, -0.12), (0.98, -0.21), (L * 0.86, -0.16), (L, 0.02), (L * 0.9, 0.12), (0.74, 0.17), (0.66, 0.08), (0.54, 0.16), (0.28, 0.12), (0.1, 0.03)]
        x = 0.022 * (i - 3)
        d.add("blade", FP(o, 0.026, 0.04, 0.006).rot("x", a).move(x=x, y=0.6), wear=wearing(5))
        d.add("dark", FP([(L * 0.72, -0.17), (L * 0.87, -0.155), (L * 0.99, 0.02), (L * 0.9, 0.11), (L * 0.74, 0.14)], 0.031, 0.02, 0.012).rot("x", a).move(x=x, y=0.6))
        d.add("glow", ribs([[(0.03, 0.2, 0), (0.03, 0.5, 0.02), (0.03, 0.54, -0.03), (0.03, 0.95, 0.0), (0.03, L * 0.8, 0)]], 0.026, 0.01).rot("x", a).move(x=x, y=0.6))
    GM(d, 0.6, 0, 0.08, 0.2, 1.0)
    points(d, 0.9, 2.5, -0.9, 0)


# ── what floats ───────────────────────────────────────────────────────────────
def shell_ball(d, r, pivot, seed, part=0.6, g="dark", y=0.0):
    """a broken crust round something: some of an icosphere's faces, thick"""
    rng = random.Random(seed)
    s = ico(r, 1)
    q = Geo()
    for f in s.f:
        if rng.random() < part:
            P = np.array([s.v[k] for k in f])
            m = P.mean(0)
            P = m + (P - m) * 0.88
            q += outward(Geo([list(p) for p in P] + [list(p * 0.84) for p in P], [[0, 1, 2], [5, 4, 3], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]]))
    d.add(g, q.move(y=y), pivot=pivot, wear=None)


@w("quiet_sun_orb", "orb")
def _(d):  # a sun held still: prominences looping off it, a plain band to hold it by
    p = FL(d, "Core", (0, 0, 0), spin=(0, 12, 0), bob=0.04, period=4)
    rng = random.Random(1)
    d.add("glow", ico(0.36, 1).paint(lambda c, n, t: rng.choice([(1, 0.86, 0.6), (1, 1, 0.86), (1, 0.72, 0.5)])), pivot=p)
    for a, b, h in ((0, 0, 0.3), (70, 40, 0.22), (150, -30, 0.26), (220, 20, 0.2), (290, -50, 0.3)):
        P = [(0.33 * math.cos(math.radians(k)) + (h * math.sin(math.radians((k + 28) / 56 * 180))) * 1.0, 0, 0.33 * math.sin(math.radians(k))) for k in range(-28, 29, 8)]
        d.add("blade", tube([(x, y, z) for x, y, z in P], [0.022, 0.034, 0.04, 0.044, 0.044, 0.04, 0.034, 0.022], 4).rot("x", b).rot("y", a), pivot=p)
    RG(d, 0.56, 0.12, 0.06, y=0, n=20, tilt=(("z", 18),))
    for a in range(0, 360, 60):
        d.add("trim", HN([(0.58, 0), (0.7, 0.03), (0.84, 0.0)], 0.13, 0.09).rot("y", a).rot("z", 18), wear=0.011)
    LA(d, "cap", [(-0.86, 0.004), (-0.7, 0.08), (-0.62, 0.16), (-0.52, 0.24), (-0.48, 0.18)], 8)
    d.point("Tip", (0, 0.4, 0)).point("RingPivot", (0, 0, 0))


@w("hollow_star_orb", "orb")
def _(d):  # a black shell with one hole in it, and through the hole one far star
    p = FL(d, "Core", (0, 0, 0), spin=(0, 16, 0), bob=0.05, period=6)
    s = ico(0.42, 2)
    keep, inn = [], []
    for f in s.f:
        c = np.mean([s.v[k] for k in f], 0)
        c /= np.linalg.norm(c)
        if c @ np.array([0.45, 0.15, -0.88]) < 0.72:
            keep.append(f)
    d.add("dark", Geo(s.v, keep), pivot=p, wear=None)
    d.add("blade", Geo([[q * 0.9 for q in v] for v in s.v], [f[::-1] for f in keep]).tone(0.4), pivot=p)
    d.add("glow", star(4, 0.03, 0.13, 0.03, up=0.2).rot("y", 117).move(0.06, 0.02, -0.12), pivot=p)
    ax = np.array([0.45, 0.15, -0.88])
    rim = hoop(0.3, 0.06, 0.05, 14, axis="z")
    rim = rim.rot("x", 9).rot("y", -27).move(*(ax / np.linalg.norm(ax) * 0.3))
    d.add("trim", rim, pivot=p, wear=0.011)
    q = FL(d, "RingPivot", (0, 0, 0), sway=(16, 0, 12), period=5)
    RG(d, 0.62, 0.08, 0.03, 10, 170, taper=True, pivot=q)
    RG(d, 0.62, 0.08, 0.03, 190, 350, taper=True, pivot=q)
    for a in (0, 180):
        d.add("trim", gem(0.1, 0.34, 0.1, 4).move(0.62, 0, 0).rot("y", a), pivot=q, wear=0.01)
    d.point("Tip", (0, 0.44, 0))


@w("binary_star_orbs", "twinorbs")
def _(d):  # a big star and a small one, tied by a ribbon of fire
    p = FL(d, "Core", (0, 0, 0), spin=(0, 40, 0), bob=0.04, period=3)
    rng = random.Random(3)
    f = lambda c, n, t: rng.choice([1.0, 0.9, 0.8])
    d.add("glow", ico(0.22, 1).paint(f).move(-0.12, 0, 0), pivot=p)
    d.add("blade", ico(0.12, 1).move(0.3, 0.08, 0), pivot=p)
    d.add("glow", tube([(0.02, 0.18, 0), (0.18, 0.24, 0.06), (0.32, 0.16, 0.04), (0.4, 0.06, 0.0), (0.34, -0.06, -0.04)], [0.05, 0.036, 0.026, 0.018, 0.008], 4), pivot=p)
    q = FL(d, "RingPivot", (0, 0, 0), sway=(12, 0, 12), period=4)
    RG(d, 0.5, 0.06, 0.03, 0, 300, taper=True, pivot=q, tilt=(("z", 24),))
    d.add("trim", round__(HN([(0.5, 0), (0.6, 0.02), (0.72, 0)], 0.1, 0.06), 5).rot("z", 24), pivot=q)
    d.point("Tip", (0, 0.24, 0))


@w("abyss_lens", "crystal", turn=True)
def _(d):  # an eye of dark glass, lidded with metal; something behind the slit
    p = FL(d, "Core", (0, 0, 0), sway=(0, 18, 0), bob=0.05, period=5)
    lens = S((-0.3, 0.0), (-0.24, 0.2), (0, 0.5), (0.24, 0.2), (0.3, 0.0))
    lo = [(0.36 * math.cos(math.radians(a)), 0.62 * math.sin(math.radians(a))) for a in range(0, 360, 24)]
    eye = [(0.0, -0.7), (0.2, -0.42), (0.36, 0.0), (0.2, 0.42), (0.0, 0.7), (-0.2, 0.42), (-0.36, 0.0), (-0.2, -0.42)]
    PL(d, "blade", eye, 0.16, 0.2, 0.05, pivot=p)
    IN(d, NG(8, 0.2, 0, 0, 22.5), 0.2, "glow", 0.02, pivot=p)
    IN(d, [(0.19, 0), (0, 0.05), (-0.19, 0), (0, -0.05)], 0.22, "dark", 0.012, pivot=p)
    for s in (1, -1):
        o = [(0.05 * s, -0.86), (0.26 * s, -0.5), (0.46 * s, 0.0), (0.26 * s, 0.5), (0.05 * s, 0.86), (0.42 * s, 0.56), (0.66 * s, 0.0), (0.42 * s, -0.56)][::s]
        PL(d, "trim", o, 0.04, 0.14, 0.05, pivot=p)
        for z, h in ((-0.42, 0.86), (-0.16, 1.0), (0.16, 1.0), (0.42, 0.86)):
            SP(d, "trim", [(0.54 * s, z), (0.74 * s, z * 1.1), (h * s, z * 1.5)], 0.12, 0.09, pivot=p)
    LA(d, "glow", [(-1.02, 0.004), (-0.88, 0.05), (-0.76, 0.004)], 4)
    ORBIT(d, 3, 0.72, lambda i: gem(0.08, 0.24, 0.08, 4))
    d.point("Tip", (0, 0.7, 0))


@w("null_prism", "prism")
def _(d):  # a triangle of nothing in a triangle of light, and the pieces of what went in
    p = FL(d, "Core", (0, 0, 0), spin=(0, 20, 0), bob=0.05, period=4)
    tri = lambda r, x: [[x, r * math.cos(math.radians(120 * i)), r * math.sin(math.radians(120 * i))] for i in range(3)]
    d.add("dark", loft([tri(0.44, -0.3), tri(0.44, 0.3)]), pivot=p, wear={"to": "trim", "w": 0.022, "least": 0.2})
    for x in (-0.31, 0.31):
        q = relief(NG(3, 0.3), [(0, 0, 0.012)], [], rim=0.006, two=False)
        d.add("glow", q.move(x=x) if x > 0 else q.scale(-1, 1, 1).move(x=x), pivot=p, tone=0.7)
    PL(d, "trim", NG(3, 0.92), 0.05, 0.07, 0.03, [NG(3, 0.68)], pivot=p)
    for i in range(3):
        a = 120 * i + 60
        SP(d, "trim", [(0.46 * math.cos(math.radians(a)), 0.46 * math.sin(math.radians(a))), (0.62 * math.cos(math.radians(a)), 0.62 * math.sin(math.radians(a))), (0.8 * math.cos(math.radians(a)), 0.8 * math.sin(math.radians(a)))], 0.2, 0.1, pivot=p)
    q = FL(d, "Shards", (0, 0, 0), spin=(0, -16, 0), bob=0.07, period=5)
    for i, a in enumerate((20, 95, 160, 230, 310)):
        d.add("glow" if i % 2 else "blade", loft([tri(0.09, -0.03), tri(0.09, 0.03)]).rot("x", 40 * i).move(0.82, 0.16 * ((i * 2) % 5 - 2), 0).rot("y", a), pivot=q)
    d.point("Tip", (0, 0.92, 0))


@w("long_nights_hourglass", "hourglass")
def _(d):  # night in the top bulb, stars falling through; three pillars that are crescent moons
    p = FL(d, "Core", (0, 0, 0), sway=(0, 14, 0), bob=0.04, period=5)
    d.add("dark", lathe([(0.06, 0.04), (0.2, 0.2), (0.4, 0.29), (0.56, 0.24)], 8), pivot=p, tone=1.0)
    d.add("blade", lathe([(-0.56, 0.24), (-0.4, 0.29), (-0.2, 0.2), (-0.06, 0.04)], 8), pivot=p, tone=1.2)
    d.add("glow", lathe([(-0.54, 0.25), (-0.44, 0.2), (-0.3, 0.02)], 8).scale(1.06, 1, 1.06) + lathe([(-0.4, 0.012), (0.16, 0.012)], 3), pivot=p)
    for y in (0.62, -0.62):
        LA(d, "trim", [(y - 0.07, 0.36), (y - 0.03, 0.44), (y + 0.03, 0.44), (y + 0.07, 0.36)], 12, pivot=p)
        s = 1 if y > 0 else -1
        d.add("trim", (lathe([(0, 0.3), (0.06, 0.26), (0.12, 0.1), (0.34, 0.004)], 12) if s > 0 else lathe([(-0.34, 0.004), (-0.12, 0.1), (-0.06, 0.26), (0, 0.3)], 12)).move(y=y + 0.06 * s), pivot=p, wear=0.011)
    for a in (0, 120, 240):
        q = FP(ST([(0.6 * math.cos(math.radians(b)), 0.6 * math.sin(math.radians(b)) - 0.18) for b in range(22, 159, 17)], [0, 0.04, 0.07, 0.09, 0.09, 0.07, 0.04, 0.02, 0]), 0.045, 0.025, 0.012)
        d.add("trim", q.rot("y", a), pivot=p, wear=0.011)
    for x, y, z in ((0.2, 0.4, 0.16), (-0.12, 0.3, 0.2), (0.24, 0.3, -0.1), (-0.2, 0.44, -0.14), (0.02, 0.46, -0.28), (0.05, 0.36, 0.28)):
        d.add("glow", ico(0.03, 0).move(x, y, z), pivot=p)
    ORBIT(d, 5, 0.74, lambda i: star(4, 0.025, 0.07, 0.02, up=0.11))
    d.point("Tip", (0, 0.9, 0))


@w("dawnfire_runestones", "runestones")
def _(d):  # seven embers in charred husks, circling a small flame
    p = FL(d, "RingPivot", (0, 0, 0), spin=(0, 24, 0), bob=0.05, period=4)
    rng = random.Random(5)
    for i in range(7):
        a = 360 / 7 * i
        h = rng.uniform(0.26, 0.38)
        y = (0.16, -0.14, 0.04, 0.24, -0.22, 0.1, -0.06)[i]
        put = lambda q: q.rot("x", rng.uniform(-20, 20)).move(0.7, y, 0).rot("y", a)
        c = gem(0.2, h, 0.2, 5, low=0.42)
        d.add("glow", put(c.scale(0.9)), pivot=p)
        half = Geo(c.v, [f for k, f in enumerate(c.f) if k % 5 in (0, 1, 3)])
        half = half + Geo([[q * 0.92 for q in v] for v in half.v], [f[::-1] for f in half.f])
        d.add("dark", put(half), pivot=p, wear=None)
        d.add("blade", put(gem(0.09, 0.14, 0.09, 4).move(0.0, h * 0.62, 0.05)), pivot=p)
    q = FL(d, "Core", (0, 0, 0), bob=0.05, sway=(0, 0, 5), period=1.8)
    d.add("glow", lathe([(-0.24, 0.02), (-0.14, 0.13), (0.02, 0.15), (0.2, 0.07), (0.44, 0.003)], 6), pivot=q)
    d.add("blade", lathe([(-0.12, 0.02), (-0.02, 0.17), (0.06, 0.1), (0.26, 0.003)], 5).move(0.06, -0.1, 0.05), pivot=q)
    LA(d, "trim", [(-0.44, 0.004), (-0.34, 0.12), (-0.26, 0.2), (-0.22, 0.14)], 7)
    d.point("Tip", (0, 0.4, 0))


# ── books and holy things ─────────────────────────────────────────────────────
@w("pulse_ledger", "tome")
def _(d):  # a chart recorder bound as a book: the needle's line runs right off the cover
    W, H, D = 1.0, 1.26, 0.38
    x = BOOK(d, W, H, D)
    FX(d, "trim", [(-H / 2 - 0.05, -W / 2 - 0.05), (H / 2 + 0.05, -W / 2 - 0.05), (H / 2 + 0.05, -W / 2 + 0.16), (-H / 2 - 0.05, -W / 2 + 0.16)], x - 0.03, 0.05)
    FX(d, "dark", [(-0.34, -0.26), (0.34, -0.26), (0.34, 0.42), (-0.34, 0.42)], x - 0.005, 0.02)
    FX(d, "trim", [(-0.42, -0.34), (0.42, -0.34), (0.42, 0.5), (-0.42, 0.5)], x - 0.01, 0.045, 0.015, 0.03, holes=[[(-0.34, -0.26), (0.34, -0.26), (0.34, 0.42), (-0.34, 0.42)]])
    ln = [(0.0, -0.26), (0.0, -0.1), (0.1, -0.06), (-0.06, 0.0), (0.3, 0.06), (-0.28, 0.13), (0.12, 0.18), (0.0, 0.24), (0.0, 0.5), (0.18, 0.56), (-0.16, 0.66), (0.08, 0.74), (0.0, 0.82)]
    d.add("glow", ribs([[(x + 0.025 if z < 0.5 else x + 0.02, y, z) for y, z in ln]], 0.036, 0.02))
    for z in (-0.12, 0.08, 0.28):
        LN(d, [(-0.33, z), (0.33, z)], x=x + 0.014, w=0.008, g="trim", lift=0.004)
    for y in (0.5, -0.5):
        BX(d, "trim", (D + 0.16, 0.14, 0.14), (0, y, W / 2 + 0.02), 0.03)
        for s in (1, -1):
            d.add("glow", lathe([(-0.05, 0.05), (0.05, 0.05)], 6).rot("z", 90).move(s * (D / 2 + 0.05), y, W / 2 - 0.16))
    for y in (-0.42, 0.0, 0.42):
        d.add("trim", tube([(-D / 2 - 0.02, y, -W / 2), (0, y, -W / 2 - 0.12), (D / 2 + 0.02, y, -W / 2)], 0.04, 5))
    p = FL(d, "RingPivot", (0, 0, 0), sway=(0, 0, 8), bob=0.02, period=1.4)
    d.add("glow", tube([(0, 0.7, -0.3), (0, 0.9, -0.24), (0, 0.84, -0.12), (0, 1.02, -0.06)], 0.022, 3) + tube([(0, 0.7, 0.2), (0, 0.86, 0.26), (0, 0.8, 0.34), (0, 0.94, 0.4)], 0.018, 3), pivot=p)


def open_book(d, W, H, lift, gl=True, cover="blade", angle=24, holes=None, leaves=3):
    """an open book, its leaves lifting; its spine at 0"""
    d.col("paper", (240, 232, 210))
    d.soft.add("paper")
    for s in (1, -1):
        turn = lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -angle * s).move(x=0.04)
        d.add(cover, turn(FP([(-H / 2, 0.03), (H / 2, 0.03), (H / 2, W), (-H / 2, W)], 0.035, 0.018, 0.022)), wear=wearing(d.t))
        for i in range(leaves):
            u = (0, 0.3, 0.65, 1.0)
            R = [(-0.045 - (0.04 + lift * i) * math.sin(math.pi * min(1, k * 0.7 + 0.12)), 0.03 + W * (0.95 - 0.05 * i) * k) for k in u]
            V = [[x, -H * 0.46, z] for x, z in R] + [[x, H * (0.46 + 0.02 * i), z] for x, z in R]
            F_ = [[j, j + 1, 5 + j, 4 + j] for j in range(3)]
            F_ += [q[::-1] for q in F_]
            d.add("glow" if gl and i == leaves - 1 else "paper", turn(Geo(V, F_, [0.95 - 0.08 * i] * len(F_))))
    d.info["view"] = "face"
    d.point("Core", (-0.2, 0, 0)).point("Tip", (0, H / 2, 0)).point("Spine", (0, 0, 0))


@w("last_page", "codex")
def _(d):  # a book open at its last leaf: that one page stands up by itself, blank and shining
    open_book(d, 0.86, 1.1, 0.06, gl=False, leaves=2)
    d.info["view"] = "face"
    p = FL(d, "Halo", (-0.3, 0, 0.0), sway=(0, 7, 0), bob=0.05, period=4)
    V, n = [], 6
    for i in range(n):
        u = i / (n - 1)
        for y in (-0.52, 0.7):
            V.append([-0.24 - 0.22 * math.sin(u * 2.4), y + 0.1 * u, -0.42 + 0.84 * u])
    f = [[2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1] for i in range(n - 1)]
    d.add("glow", Geo(V, f + [q[::-1] for q in f], [0.96] * (2 * len(f))), pivot=p)
    for s in (1, -1):
        for y in (0.5, -0.5):
            q = FP([(0, 0), (0.06, 0.24), (0.16, 0.3), (-0.02, 0.36), (-0.16, 0.1)], 0.045, 0.02, 0.02).move(y=y * 1.02, z=0.5)
            q = q if y > 0 else q.scale(1, -1, 1)
            d.add("trim", (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.05), wear=0.011)
        d.add("trim", FP(ST(C((-0.6, 0.0), (-0.86, 0.2 * s), (-0.74, 0.44 * s)), [0.05, 0.05, 0.03, 0.0]), 0.04, 0.02, 0.015).move(x=0.05), wear=0.011)
    LA(d, "trim", [(-0.66, 0.02), (-0.58, 0.08), (0.58, 0.08), (0.66, 0.02)], 6, at=(0.05, 0, 0))
    PL(d, "cloth", [(-0.5, -0.05), (-0.95, -0.09), (-0.88, 0.0), (-0.95, 0.09), (-0.5, 0.05)], 0.01, 0.012, 0.008, wear=False)
    q = FL(d, "Shards", (0, 0, 0), spin=(0, 0, 0), bob=0.08, period=3)
    for y, z in ((0.86, -0.3), (0.98, 0.1), (0.84, 0.42)):
        d.add("glow", star(4, 0.02, 0.06, 0.02, up=0.1).rot("y", 90 * 0).move(-0.3, y, z), pivot=q)


@w("jr_crownless_codex", "codex")
def _(d):  # the Court's own book: a broken crown on its spine, its corners the crown's lost points
    open_book(d, 0.88, 1.12, 0.09, gl=True, leaves=3)
    for i, (z, h) in enumerate(((-0.5, 0.26), (-0.26, 0.42), (0.0, 0.14), (0.26, 0.38), (0.5, 0.3))):
        broken = i == 2
        o = [(0.5, z - 0.13), (0.62, z - 0.12), (0.6 + h * (0.4 if broken else 1.0), z + (0.03 if broken else 0.0)), (0.62 + (0.05 if broken else 0), z + 0.12), (0.5, z + 0.13)]
        d.add("trim", FP(o, 0.06, 0.02, 0.03).move(x=0.06 + 0.32 * abs(z)), wear=0.011)
        if not broken:
            d.add("glow", ico(0.045, 0).move(0.06 + 0.32 * abs(z), 0.62 + h + 0.03, z))
    for s in (1, -1):
        q = FP([(-0.62, 0.5), (-0.62, 0.96), (-0.44, 0.94), (-0.5, 0.74), (-0.9, 0.86), (-0.56, 0.6)], 0.05, 0.02, 0.025)
        d.add("trim", (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.05), wear=0.011)
    LA(d, "trim", [(-0.66, 0.02), (-0.6, 0.08), (0.6, 0.08), (0.66, 0.02)], 6, at=(0.06, 0, 0))
    p = FL(d, "Shards", (0, 0.9, 0), sway=(0, 14, 0), bob=0.07, period=3.6)
    d.add("trim", FP(S((0.0, 0.08), (0.12, 0.1), (0.34, 0.0)), 0.05, 0.02, 0.015).rot("x", 24).move(y=0.86), pivot=p, wear=0.01)
    d.add("glow", ico(0.05, 0).move(y=1.26, z=0.16), pivot=p)
    TB(d, "glow", [(-0.22, 0.3, -0.5), (-0.28, 0.1, -0.2), (-0.26, 0.16, 0.05), (-0.3, -0.1, 0.24), (-0.22, -0.24, 0.55)], 0.018, 3)


@w("deep_rune_tablet", "tablet")
def _(d):  # a door out of the deep, whole: a keyhole of dark in it, its frame in pieces around it
    o = [(0.96, 0.0), (0.86, 0.3), (0.6, 0.46), (-0.5, 0.5), (-0.72, 0.62), (-0.9, 0.62), (-0.9, 0.0)]
    full = o + [(y, -z) for y, z in o[::-1] if z > 1e-6]
    key = [(0.5, 0.0), (0.42, 0.14), (0.26, 0.17), (0.14, 0.08), (-0.34, 0.16), (-0.34, 0.0)]
    kf = key + [(y, -z) for y, z in key[::-1] if z > 1e-6]
    BL(d, full, 0.11, 0.06, 0.05, holes=[kf])
    d.add("glow", FP([(y * 0.98, z * 0.98) for y, z in kf], 0.03, 0.05, 0.012).paint(lambda c, n, t: 0.45 + 0.4 * abs(c[2]) * 6))
    LN(d, kf + kf[:1], x=0.112, w=0.03)
    for s in (1, -1):
        for y, k in ((0.5, 0), (0.24, 1), (-0.02, 2), (-0.28, 0), (-0.54, 1)):
            sh = ([(0.09, 0), (-0.09, 0), (0.0, 0.08)], [(0.08, 0.07), (0.0, -0.06), (-0.08, 0.07)], [(0.08, 0.0), (0.0, 0.08), (-0.08, 0.0), (0.0, -0.06), (0.08, 0.0)])[k]
            LN(d, [(y + a, (0.32 + b) * s) for a, b in sh], x=0.111, w=0.024)
    p = FL(d, "Shards", (0, 0, 0), sway=(0, 0, 3), bob=0.06, period=4)
    for q in ([(0.7, 0.62), (1.0, 0.42), (1.16, 0.5), (0.78, 0.8)], [(0.5, 0.64), (0.2, 0.68), (0.18, 0.84), (0.54, 0.8)], [(-0.1, 0.7), (-0.44, 0.74), (-0.4, 0.9), (-0.08, 0.84)], [(1.12, 0.1), (1.12, -0.24), (1.28, -0.2), (1.3, 0.06)], [(0.7, -0.6), (0.9, -0.44), (1.04, -0.56), (0.74, -0.78)], [(0.3, -0.66), (-0.06, -0.7), (0.0, -0.86), (0.28, -0.82)]):
        PL(d, "trim", q, 0.03, 0.08, 0.04, pivot=p)
    d.info["view"] = "face"
    d.point("Core", (0.1, 0.26, 0)).point("Tip", (0, 0.9, 0))


@w("eclipse_mirror", "mirror")
def _(d):  # totality: a black glass, a corona of long uneven flames, the moon a finger's width off
    d.info["view"] = "face"
    PL(d, "dark", NG(20, 0.5), 0.05, 0.06, 0.04, wear=False)
    IN(d, NG(20, 0.42), 0.062, "blade", 0.008, tone=0.45)
    PL(d, "trim", NG(20, 0.6), 0.03, 0.09, 0.05, [NG(20, 0.5)])
    d.add("glow", hoop(0.52, 0.05, 0.05, 24, axis="x").move(x=0.09) + hoop(0.52, 0.05, 0.05, 24, axis="x").move(x=-0.09))
    for i in range(18):
        a = 20 * i
        L = (0.42, 0.2, 0.3)[i % 3] * (1.4 if i in (0, 9) else 1)
        q = FP([(0.0, -0.08), (L * 0.5, -0.05), (L, 0.05), (L * 0.45, 0.04), (0.0, 0.08)], 0.04, 0.02, 0.01).move(y=0.58).rot("x", a)
        d.add("trim" if i % 3 else "glow", q, wear=0.01 if i % 3 else None)
    p = FL(d, "RingPivot", (0, 0, 0), spin=(12, 0, 0), bob=0.0, period=6)
    PL(d, "blade", ST([(0.98 * math.cos(math.radians(a)), 0.98 * math.sin(math.radians(a))) for a in range(200, 341, 14)], [0, 0.03, 0.05, 0.07, 0.08, 0.08, 0.07, 0.05, 0.03, 0.02, 0]), 0.02, 0.035, 0.01, pivot=p)
    d.add("glow", ico(0.06, 0).move(0, 0.98, 0.0), pivot=p)
    d.point("Core", (0.1, 0, 0)).point("Tip", (0, 0.9, 0))


@w("zenith_sun_disc", "sundisc")
def _(d):  # the sun at its height: a face of facets, long rays and wavy ones by turns
    d.info["view"] = "face"
    n = 12
    f = STAR(n, 0.3, 0.44)
    PL(d, "trim", NG(24, 0.56), 0.05, 0.1, 0.05)
    IN(d, STAR(n, 0.24, 0.46), 0.1, "glow", 0.03)
    for i in range(12):
        a = 30 * i
        if i % 2 == 0:
            q = FP(S((0, 0.12), (0.5 if i % 4 else 0.66, 0.0)), 0.05, 0.05, 0.01)
            g = "blade"
        else:
            q = FP(ST([(0, 0), (0.14, 0.05), (0.26, -0.03), (0.42, 0.04)], [0.08, 0.06, 0.045, 0.0]), 0.04, 0.03, 0.01)
            g = "glow"
        d.add(g, q.move(y=0.54).rot("x", a), wear=wearing(5) if g == "blade" else None)
    d.add("trim", (hoop(0.36, 0.05, 0.05, 20, axis="x")).move(x=0.12) + hoop(0.36, 0.05, 0.05, 20, axis="x").move(x=-0.12))
    d.add("glow", gem(0.34, 0.34, 0.34, 8))
    p = FL(d, "Halo", (0, 0, 0), spin=(20, 0, 0), bob=0.03, period=5)
    d.add("trim", hoop(1.2, 0.05, 0.03, 26, 20, 160, axis="x", taper=True) + hoop(1.2, 0.05, 0.03, 26, 200, 340, axis="x", taper=True), pivot=p)
    d.add("glow", ico(0.06, 0).move(y=1.2) + ico(0.06, 0).move(y=-1.2), pivot=p)
    d.point("Core", (0.15, 0, 0)).point("Tip", (0, 1.1, 0))


@w("deep_spring_vessel", "vessel")
def _(d):  # a jar grown over with river-stone and moss, still brimming; the spring climbs out of it
    d.soft.add("glow")
    d.col("moss", (88, 128, 84))
    LA(d, "blade", [(-0.62, 0.12), (-0.56, 0.24), (-0.44, 0.2), (-0.2, 0.42), (0.1, 0.46), (0.3, 0.32), (0.36, 0.24), (0.46, 0.36), (0.52, 0.34)], 9)
    d.add("glow", lathe([(0.4, 0.28), (0.44, 0.27)], 9))
    for i, a in enumerate((10, 80, 130, 200, 260, 320)):
        y = (-0.24, 0.12, -0.1, 0.2, -0.3, 0.02)[i]
        d.add("trim", ico(0.1 + 0.015 * (i % 3), 0).scale(0.6, 1, 1.1).move(0.43 - 0.06 * abs(y), y, 0).rot("y", a), wear=0.01)
    for a in (40, 170, 290):
        d.add("moss", round__(gem(0.12, 0.2, 0.06, 5), 1).rot("z", 40).move(0.44, 0.06, 0).rot("y", a) + tube([(0.3, 0.46, 0), (0.46, 0.34, 0.04), (0.5, 0.1, 0.1), (0.46, -0.2, 0.06)], [0.05, 0.05, 0.04, 0.01], 4).rot("y", a))
    for s in (1, -1):
        TB(d, "trim", [(0.4, 0.34 * s), (0.44, 0.62 * s), (0.1, 0.7 * s), (-0.1, 0.44 * s)], [0.05, 0.05, 0.045, 0.03], 5)
    p = FL(d, "Core", (0, 0.5, 0), spin=(0, 40, 0), bob=0.05, period=2.6)
    for k in range(2):
        P = [((0.2 - 0.16 * u) * math.cos(u * 8 + math.pi * k), 0.46 + 0.7 * u, (0.2 - 0.16 * u) * math.sin(u * 8 + math.pi * k)) for u in [i / 10 for i in range(11)]]
        d.add("glow", tube(P, [0.045 - 0.0038 * i for i in range(11)], 4), pivot=p)
    d.add("glow", ico(0.07, 1).move(y=1.26) + ico(0.04, 0).move(0.16, 1.0, 0.06) + ico(0.035, 0).move(-0.14, 1.12, 0.05), pivot=p)
    d.point("Tip", (0, 1.2, 0))


@w("dawn_chord_harp", "harp")
def _(d):  # the frame a sun half risen, its strings the first rays
    d.info["view"] = "face"
    P = C((-0.86, 0.22), (-0.6, -0.3), (0.0, -0.5), (0.62, -0.38), (1.0, 0.05), (0.98, 0.5), (0.78, 0.7), n=2)
    BL(d, ST(P, [0.13, 0.13, 0.13, 0.13, 0.12, 0.12, 0.11, 0.11, 0.1, 0.09, 0.08, 0.06, 0.0]), 0.08, 0.05, 0.03)
    PL(d, "trim", ST([(-0.86, 0.22), (-0.2, 0.54), (0.62, 0.72)], [0.12, 0.1, 0.05]), 0.03, 0.1, 0.05)
    for i in range(8):
        u = i / 7
        a = np.array([-0.62 + 1.1 * u, 0.36 + 0.36 * u])
        b = np.array([float(np.interp(u, [0, 0.5, 1], [-0.52, 0.2, 0.86])), float(np.interp(u, [0, 0.5, 1], [-0.24, -0.4, -0.1]))])
        TB(d, "glow", [tuple(a), tuple(b)], 0.011, 3)
    for i in range(6):
        k = 2 + 2 * i if 2 + 2 * i < len(P) - 1 else len(P) - 2
        p, q = np.array(P[k]), np.array(P[min(k + 1, len(P) - 1)])
        t = (q - p) / max(1e-6, np.linalg.norm(q - p))
        n = np.array([-t[1], t[0]])
        n = n if n @ (p - np.array([0.1, 0.2])) > 0 else -n
        L = (0.4, 0.26)[i % 2]
        PL(d, "trim", [tuple(p - t * 0.09 + n * 0.1), tuple(p + n * (0.1 + L)), tuple(p + t * 0.09 + n * 0.1)], 0.02, 0.05, 0.012)
    GM(d, -0.8, 0.2, 0.1, 0.1)
    p = FL(d, "RingPivot", (0, 0.2, 0.3), sway=(0, 12, 0), bob=0.05, period=3)
    for y, z in ((0.3, 0.86), (0.0, 0.8), (0.62, 0.96)):
        d.add("glow", ico(0.045, 0).move(0, y, z) + box(0.02, 0.2, 0.02).move(0, y + 0.1, z + 0.04), pivot=p)
    d.point("Core", (0, 0.2, 0.1)).point("Tip", (0, 1.0, 0))


@w("long_night_lantern", "censer")
def _(d):  # a lighthouse on a chain: tall, many-paned, burning at the top of its tower
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(8, 0, 6), period=3, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8), None or "R")
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.13), (0.4, 0.06)], 8)
    d.add("trim", chain([(0, 0.36, 0), (0, 0.74, 0)], 0.17, 0.024, 4, 6), pivot=p)
    y = 0.78
    LA(d, "trim", [(y, 0.03), (y + 0.06, 0.12), (y + 0.2, 0.34), (y + 0.26, 0.36), (y + 0.3, 0.24)], 8, pivot=p)
    d.add("glow", lathe([(y + 0.3, 0.2), (y + 0.72, 0.2)], 8), pivot=p)
    for a in range(0, 360, 45):
        d.add("trim", box(0.05, 0.46, 0.05, 0.01).move(0.24, y + 0.51, 0).rot("y", a), pivot=p)
    LA(d, "trim", [(y + 0.72, 0.24), (y + 0.76, 0.38), (y + 0.82, 0.38), (y + 0.86, 0.26)], 8, pivot=p)
    LA(d, "blade", [(y + 0.86, 0.24), (y + 1.4, 0.17), (y + 1.44, 0.22), (y + 1.52, 0.22), (y + 1.6, 0.004)], 8, pivot=p)
    for yy, a in ((y + 0.98, 0), (y + 1.12, 90), (y + 1.24, 180), (y + 0.98, 180), (y + 1.24, 0)):
        d.add("glow", box(0.05, 0.1, 0.06).move(0.215, yy, 0).rot("y", a + 22), pivot=p)
    for a in range(0, 360, 90):
        d.add("trim", HN([(0.34, y + 0.24), (0.5, y + 0.2), (0.56, y + 0.02)], 0.1, 0.07).rot("y", a), pivot=p, wear=0.01)
    d.point("Core", (0, y + 0.5, 0))
    points(d, 0.6, y + 1.5)


@w("thousand_mornings", "thurible")
def _(d):  # an egg of pierced gold that opens like a dawn, the smoke rising through it
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.6, 0.08, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.14), (0.38, 0.05)], 8)
    for a in (0, 120, 240):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("trim", chain([(0, 0.34, 0), (0.22 * c, 0.8, 0.22 * s), (0.36 * c, 1.12, 0.36 * s)], 0.15, 0.018, 3, 6), pivot=p)
    y = 1.14
    d.add("glow", ico(0.24, 1).scale(1, 1.1, 1).move(y=y + 0.16), pivot=p)
    from weapons_kit import petal

    P, lip = petal([(0.1, 0.62), (0.3, 0.48), (0.42, 0.2), (0.44, -0.04), (0.36, -0.2)], [0.1, 0.26, 0.34, 0.26, 0.01], cup=0.15, thick=0.02, lip=0.013)
    d.add("blade", round__(P.move(y=y), 7), pivot=p, wear=None)
    d.add("trim", round__(lip.move(y=y), 7), pivot=p)
    LA(d, "trim", [(y + 0.56, 0.22), (y + 0.62, 0.26), (y + 0.7, 0.16), (y + 0.76, 0.2), (y + 0.8, 0.08), (y + 1.02, 0.004)], 8, pivot=p)
    RG(d, 0.4, 0.06, 0.04, y=y - 0.02, n=18, pivot=p)
    q = FL(d, "RingPivot", (0, y, 0), spin=(0, 24, 0), bob=0.06, period=3.4)
    for a, h in ((0, 0.0), (130, 0.14), (250, -0.1)):
        d.add("glow", tube([(0.5, y + h, 0), (0.56, y - 0.14 + h, 0.1), (0.48, y - 0.26 + h, 0.16), (0.52, y - 0.4 + h, 0.12)], [0.01, 0.028, 0.022, 0.006], 4).rot("y", a), pivot=q)
    d.point("Core", (0, y + 0.1, 0))
    points(d, 0.6, y + 1.0)


@w("dawnsong_bell", "bell")
def _(d):  # a lily of brass, a bird's wings for its yoke, small bells answering
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(12, 0, 8), period=2.4, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.36, 0.16), (0.44, 0.07)], 8)
    for s in (1, -1):
        for i in range(4):
            o = ST(C((0.52, 0.06), (0.44 - 0.02 * i, 0.4 + 0.08 * i), (0.64 + 0.12 * i, 0.72 - 0.02 * i)), [0.05, 0.07, 0.05, 0.0])
            PL(d, "trim" if i % 2 == 0 else "blade", [(y, z * s) for y, z in o][::s], 0.02, 0.05 - 0.007 * i, 0.012)
    y = 0.56
    LA(d, "blade", [(y, 0.1), (y + 0.08, 0.24), (y + 0.4, 0.3), (y + 0.66, 0.4), (y + 0.86, 0.6), (y + 0.92, 0.56)], 12, pivot=p)
    d.add("trim", hoop(0.31, 0.08, 0.04, 16).move(y=y + 0.4) + hoop(0.44, 0.05, 0.03, 16).move(y=y + 0.7), pivot=p)
    for a in range(0, 360, 60):
        q = FP(S((0, 0.12), (0.1, 0.13), (0.28, 0)), 0.02, 0.02, 0.008).rot("z", -48).move(0.55, y + 0.84, 0).rot("y", a)
        d.add("blade", q, pivot=p)
        d.add("glow", tube([(0.26, y + 0.12, 0), (0.33, y + 0.42, 0), (0.42, y + 0.66, 0)], 0.016, 3).rot("y", a + 30), pivot=p)
    d.add("glow", lathe([(0.0, 0.03), (0.3, 0.03), (0.36, 0.12), (0.48, 0.12), (0.56, 0.003)], 6).move(y=y + 0.6), pivot=p)
    q = FL(d, "RingPivot", (0, 0.5, 0), "R", sway=(16, 0, 14), period=1.7, level=(0, 1, 0))
    for s in (1, -1):
        d.add("trim", tube([(0, 0.56, 0.62 * s), (0, 0.8, 0.64 * s)], 0.01, 3) + lathe([(0.8, 0.03), (0.86, 0.07), (0.98, 0.11), (1.0, 0.1)], 7).move(z=0.64 * s), pivot=q)
        d.add("glow", ico(0.04, 0).move(0, 1.01, 0.64 * s), pivot=q)
    d.point("Core", (0, y + 0.7, 0))
    points(d, 0.7, y + 1.1)


@w("starlight_beads", "beads")
def _(d):  # a loop of small stars, the biggest hanging lowest, a comet for its tassel
    d.add("grip", grip(0.42, 0.075, 3, 8))
    p = FL(d, "Loop", (0, 0.2, 0), sway=(10, 0, 8), period=2.6, level=(0, 1, 0))
    n = 15
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        y, z = 0.92 - 0.72 * math.cos(a), 0.46 * math.sin(a)
        r = 0.055 + 0.05 * ((1 - math.cos(a)) / 2)
        if i % 3 == 1:
            g = star(5, r * 0.55, r * 1.5, r * 0.8).rot("x", 40 * i).move(y=y, z=z)
            d.add("trim", g + g.scale(-1, 1, 1), pivot=p)
        else:
            d.add("glow" if i % 3 == 0 else "blade", ico(r, 1 if i % 3 else 0).move(0, y, z), pivot=p)
    d.add("trim", tube([(0, 0.92 - 0.72 * math.cos(2 * math.pi * i / 24), 0.46 * math.sin(2 * math.pi * i / 24)) for i in range(24)], 0.012, 3, closed=True), pivot=p)
    s = star(8, 0.1, 0.26, 0.12, up=0.34).move(y=1.82)
    d.add("trim", s + s.scale(-1, 1, 1), pivot=p, wear=0.011)
    d.add("glow", gem(0.17, 0.2, 0.17, 6).move(y=1.82), pivot=p)
    for z, L in ((-0.07, 0.5), (0.0, 0.66), (0.07, 0.46)):
        d.add("cloth", tube([(0, 2.02, z * 0.5), (0, 2.1 + L * 0.4, z * 1.6), (0, 2.02 + L, z)], [0.02, 0.03, 0.004], 4), pivot=p)
    d.point("Core", (0, 1.82, 0))
    points(d, 0.4, 2.2)


# ── the island arcs' prizes ───────────────────────────────────────────────────
@w("queens_lattice_bow", "longbow")
def _(d):  # honeycomb limbs of green hive glass, a few cells still full; her jaws over the grip
    H, zs = 2.6, 0.62
    P = C((0.24, 0.0), (0.8, -0.2), (1.5, -0.1), (2.15, 0.24), (H, zs), n=2)
    LIMB(d, P, [0.14, 0.11, 0.1, 0.08, 0.05], 0.1, g="trim")
    ys, zs_ = [a for a, b in P], [b for a, b in P]
    on = lambda y: float(np.interp(y, ys, zs_))
    r = 0.172
    cells = [(0.62 + 0.29 * i, on(0.62 + 0.29 * i) - 0.17) for i in range(6)] + [(0.765 + 0.29 * i, on(0.765 + 0.29 * i) - 0.42) for i in range(4)] + [(0.91 + 0.29 * i, on(0.91 + 0.29 * i) - 0.67) for i in range(2)]
    for i, (y, z) in enumerate(cells):  # (cells wall to wall, the limb through their tops)
        BOTH(d, "blade", plate(NG(6, r, y, z, 30), 0.016, 0.045, 0.024, [NG(6, r * 0.7, y, z, 30)]), wear=False)
        if i in (1, 4, 7, 10):
            BOTH(d, "glow", plate(NG(6, r * 0.72, y, z, 30), 0.03, 0.026, 0.01))
    BOTH(d, "grip", FP(ST([(0.2, 0.02), (0.34, -0.26), (0.22, -0.56), (0.05, -0.62)], [0.1, 0.1, 0.06, 0.0]), 0.09, 0.03, 0.04))
    BOTH(d, "trim", FP([(H - 0.16, zs - 0.2), (H + 0.02, zs - 0.06), (H + 0.22, zs - 0.18), (H + 0.1, zs + 0.06), (H - 0.06, zs + 0.06)], 0.05, 0.02, 0.02))
    for s in (1, -1):
        d.add("glow", stone(0.3 * s, -0.1, 0.09, 0.05, 0.1, 0.035))
    BOW(d, H, zs, L=2.1)


@w("glasswing_lancets", "daggers")
def _(d):  # a wasp's wing for a blade: panes of glass between dark veins, a sting past its end
    HI(d, 0.46, 0.078, pom=False)
    LA(d, "trim", [(-0.44, 0.09), (-0.52, 0.13), (-0.62, 0.12), (-0.72, 0.09), (-0.94, 0.004)], 8)
    for y in (-0.55, -0.68):
        LA(d, "dark", [(y - 0.03, 0.118), (y, 0.135), (y + 0.03, 0.118)], 8)
    LA(d, "trim", [(0.44, 0.09), (0.52, 0.17), (0.64, 0.17), (0.72, 0.08)], 8)
    # (the wing: a leading vein nearly straight, the trailing edge bellied and notched)
    o = [(0.62, 0.1), (0.7, -0.1), (1.05, -0.34), (1.42, -0.44), (1.66, -0.4), (1.72, -0.3), (2.0, -0.28), (2.24, -0.12), (2.42, 0.1), (1.9, 0.17), (1.2, 0.15)]
    BL(d, o, 0.032, 0.05)
    for ln in ([(0.7, 0.05), (1.3, 0.1), (2.4, 0.09)], [(0.75, 0.02), (1.2, -0.12), (1.64, -0.36)], [(1.0, 0.07), (1.5, -0.04), (2.18, -0.12)], [(1.12, -0.09), (1.22, -0.36)], [(1.42, -0.02), (1.5, -0.24)], [(1.72, 0.1), (1.86, -0.08), (1.76, -0.28)]):
        LN(d, ln, x=0.03, w=0.035, g="dark", lift=0.014)
    for y, z in ((1.02, -0.18), (1.36, -0.3), (1.62, -0.16)):
        GM(d, y, z, 0.045, 0.03, 1.5, set_=False)
    SP(d, "trim", [(2.3, 0.09), (2.5, 0.12), (2.78, 0.05)], 0.07, 0.07)
    for s in (1, -1):  # (two feelers for a guard)
        SP(d, "trim", [(0.56, 0.12 * s), (0.74, 0.34 * s), (1.0, 0.46 * s), (1.16, 0.4 * s)][: 4 if s > 0 else 3], 0.05, 0.05)
    points(d, 0.8, 2.74, -0.2, 0.05)


@w("last_ferry_bell", "bell")
def _(d):  # a pier's bell in its iron bracket, rope round its crown, a small anchor for a clapper
    p = FL(d, "Lamp", (0, 0.42, 0), sway=(11, 0, 6), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.62, 0.085, 4, 8))
    LA(d, "cap", [(0.26, 0.1), (0.34, 0.17), (0.42, 0.08)], 8)
    # the bracket: two arms down past the bell's shoulders, their feet turned out
    for s in (1, -1):
        PL(d, "wood", [(y, z * s) for y, z in ST([(0.4, 0.0), (0.44, 0.4), (0.62, 0.64), (1.05, 0.68), (1.22, 0.86)], [0.07, 0.08, 0.075, 0.065, 0.02])][::s], 0.02, 0.07, 0.04)
        GM(d, 0.62, 0.62 * s, 0.07, 0.06, 1.0)
    y = 0.58
    LA(d, "blade", [(y - 0.06, 0.12), (y + 0.04, 0.3), (y + 0.16, 0.36), (y + 0.55, 0.39), (y + 0.74, 0.5), (y + 0.82, 0.56), (y + 0.9, 0.55), (y + 0.9, 0.46)], 14, pivot=p)
    d.add("trim", hoop(0.385, 0.07, 0.035, 16).move(y=y + 0.24) + hoop(0.52, 0.06, 0.035, 16).move(y=y + 0.76), pivot=p)
    for k in range(3):  # (the rope, three turns)
        d.add("grip", hoop(0.17 + 0.055 * k, 0.055, 0.05, 12).move(y=y - 0.05 + 0.055 * k), pivot=p)
    for s in (1, -1):  # (a wave, cut round it)
        d.add("glow", tube([((0.4 + 0.012 * (i % 2)) * math.cos(math.radians(a)) * s, y + 0.44 + (0.05 if i % 2 else -0.03), 0.41 * math.sin(math.radians(a))) for i, a in enumerate(range(-75, 76, 25))], 0.02, 4), pivot=p)
    # the anchor
    d.add("glow", ico(0.13, 1).move(y=y + 0.84), pivot=p)
    d.add("trim", lathe([(y + 0.8, 0.03), (y + 1.36, 0.035), (y + 1.42, 0.06), (y + 1.52, 0.004)], 6), pivot=p)
    d.add("trim", box(0.05, 0.05, 0.36, 0.015).move(y=y + 1.0), pivot=p)
    for s in (1, -1):
        d.add("trim", horn([(0, y + 1.42, 0.0), (0, y + 1.38, 0.18 * s), (0, y + 1.22, 0.32 * s), (0, y + 1.1, 0.33 * s)], [0.07, 0.07, 0.09, 0.004], [0.06, 0.05, 0.04, 0.004]), pivot=p)
    d.point("Core", (0, y + 0.84, 0))
    points(d, 0.7, y + 1.5)


@w("cinder_drake_fang", "greatsword")
def _(d):  # a whole tooth, its three roots gripped in a jaw of dark iron, the mountain's heat in them
    put_grip(d, 5, -0.98, 0.62, 0.1)
    LA(d, "cap", [(-1.3, 0.004), (-1.16, 0.13), (-1.02, 0.14), (-0.94, 0.09)], 6)
    o = [(0.98, -0.5), (1.5, -0.62), (2.2, -0.6), (3.0, -0.4), (3.8, 0.02), (4.62, 0.72), (3.9, 0.44), (3.2, 0.26), (2.5, 0.2), (1.8, 0.24), (1.0, 0.38)]
    RB(d, o, [(1.05, -0.05, 0.16), (1.9, -0.18, 0.17), (2.8, -0.1, 0.13), (3.6, 0.14, 0.08), (4.3, 0.52, 0.03)], rim=0.012)
    for i in range(6):  # (its inner edge, saw-toothed)
        y = 1.55 + 0.36 * i
        z = float(np.interp(y, [1.5, 2.2, 3.0, 3.8], [-0.61, -0.6, -0.4, 0.02]))
        SP(d, "blade", [(y - 0.12, z + 0.2), (y + 0.0, z + 0.0), (y + 0.2, z - 0.15)], 0.26, 0.09, wear=False)
    for z, k in ((-0.38, 1), (-0.04, 1.25), (0.28, 0.9)):  # (the roots)
        d.add("blade", horn([(0, 1.12, z), (0, 0.86, z * 0.95), (0, 0.72 - 0.06 * k, z * 0.8)], [0.24, 0.18, 0.1], [0.24, 0.2, 0.1]))
        d.add("glow", tube([(0.105, 0.86, z * 0.95), (0.15, 1.15, z * 0.9), (0.14, 1.5 + 0.3 * k, z * 0.8 - 0.06), (0.08, 1.9 + 0.35 * k, z * 0.7 - 0.08)], [0.03, 0.034, 0.024, 0.006], 4))
        d.add("glow", tube([(-0.105, 0.86, z * 0.95), (-0.15, 1.15, z * 0.9), (-0.14, 1.5 + 0.3 * k, z * 0.8 - 0.06), (-0.08, 1.9 + 0.35 * k, z * 0.7 - 0.08)], [0.03, 0.034, 0.024, 0.006], 4))
    PL(d, "dark", [(0.56, -0.2), (0.62, -0.5), (0.86, -0.72), (1.24, -0.76), (1.02, -0.58), (0.86, -0.34), (0.8, 0.0), (0.86, 0.3), (1.02, 0.5), (1.24, 0.62), (0.84, 0.6), (0.62, 0.42), (0.56, 0.18)], 0.03, 0.19, 0.12, wear={"to": "trim", "w": 0.016})
    GM(d, 0.68, 0, 0.18, 0.1, 1.2)
    d.point("OffGrip", (0, -0.62, 0))
    points(d, 1.5, 4.6, -0.6, 0.7)


@w("grandfathers_hand", "hammer")
def _(d):  # five columns of black basalt bound together like fingers, warm in the joints, on a pine haft
    d.col("pine", (142, 98, 60))
    d.add("pine", horn([(0, -1.15, 0.03), (0, -0.4, 0.0), (0, 0.5, 0.03), (0, 1.3, -0.02), (0, 2.1, 0.0)], [0.2, 0.19, 0.18, 0.19, 0.2], [0.2, 0.19, 0.18, 0.19, 0.2]))
    for y, z in ((0.86, 0.12), (1.22, -0.12)):
        SP(d, "pine", [(y, z * 0.5), (y + 0.1, z * 1.6), (y + 0.12, z * 2.1)], 0.07, 0.07)
    d.add("grip", grip(0.9, 0.115, 6, 8).move(y=-0.35))
    LA(d, "cap", [(-1.28, 0.1), (-1.22, 0.15), (-1.08, 0.15), (-1.04, 0.1)], 6)
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.86
    hexes = [(0.0, 0.0, -1.0, 0.62), (0.0, 0.4, -0.82, 0.5), (0.0, -0.4, -0.88, 0.44), (0.35, 0.2, -0.7, 0.4), (-0.35, 0.2, -0.76, 0.36), (0.35, -0.2, -0.62, 0.56), (-0.35, -0.2, -0.68, 0.3)]
    rng = random.Random(4)
    for x, dy, z0, z1 in hexes:
        tl = rng.uniform(-0.05, 0.05)
        g = lathe([(z0, 0.15), (z0 + 0.05, 0.21), (z1 - 0.05 + tl, 0.21), (z1 + tl, 0.14)], 6)
        g.v = [[p[0], p[2], p[1]] for p in g.v]
        g.f = [list(q)[::-1] for q in g.f]
        d.add("blade", g.move(x, y + dy, 0), wear=wearing(5))
    d.add("glow", box(0.5, 0.62, 0.86, 0.05).move(y=y, z=-0.08))
    for z in (-0.36, 0.16):
        for a, b in (((0.0, 0.66), (0.52, 0.36)), ((0.52, 0.36), (0.52, -0.36)), ((0.52, -0.36), (0.0, -0.66))):
            for s in (1, -1):
                d.add("trim", tube([(a[0] * s, y + a[1], z), (b[0] * s, y + b[1], z)], 0.05, 5))
    d.point("StrikeFace", (0, y, -1.0)).point("HammerCore", (0, y, 0))
    points(d, y - 0.4, y + 0.4, -0.88, -0.82)


@w("crater_heart_orb", "orb")
def _(d):  # a burning stone in the mouth of a small black mountain, the snow drawn back in a ring
    p = FL(d, "Core", (0, 0.22, 0), spin=(0, 14, 0), bob=0.05, period=4.5)
    rng = random.Random(8)
    h = ico(0.32, 1)
    h.v = [[q[0] * (1 + 0.16 * (q[1] > 0)), q[1] * 1.12 - 0.1 * abs(q[0]) , q[2]] for q in h.v]
    d.add("glow", h.paint(lambda c, n, t: rng.choice([(1, 0.78, 0.42), (1, 0.55, 0.3), (1, 0.42, 0.2)])).move(y=0.22), pivot=p)
    # the mountain: ragged at its mouth, ridged down its sides
    N = 14
    d.col("rock", (62, 58, 66))
    rim = [0.12 * rng.uniform(-1, 1.2) for _ in range(N)]
    ring = lambda y, r, k=0.0, j=0.0: [[(r + j * (i % 2)) * math.cos(2 * math.pi * i / N), y + k * rim[i], (r + j * (i % 2)) * math.sin(2 * math.pi * i / N)] for i in range(N)]
    d.add("rock", loft([ring(-0.62, 0.7, 0, 0.1), ring(-0.5, 0.66, 0, 0.09), ring(-0.2, 0.48, 0.3, 0.05), ring(0.06, 0.4, 1.4, 0.02), ring(0.02, 0.33, 1.0, 0.0), ring(-0.3, 0.16, 0, 0.0)]))
    for a in range(20, 380, 72):
        q = math.radians(a)
        d.add("glow", tube([((0.36 + 0.02) * math.cos(q), 0.04, 0.38 * math.sin(q)), (0.5 * math.cos(q + 0.1), -0.16, 0.5 * math.sin(q + 0.1)), (0.6 * math.cos(q - 0.08), -0.34, 0.6 * math.sin(q - 0.08)), (0.74 * math.cos(q + 0.06), -0.54, 0.74 * math.sin(q + 0.06))], [0.02, 0.034, 0.03, 0.01], 4))
    LA(d, "cap", [(-0.98, 0.004), (-0.82, 0.16), (-0.7, 0.42), (-0.6, 0.66)], 7)
    r = FL(d, "RingPivot", (0, -0.12, 0), spin=(0, -10, 0), period=6)
    for i in range(9):
        a = i / 9 * 360
        d.add("trim", ico(0.07 + 0.03 * (i % 3), 0).move(0.98, -0.12 + 0.05 * (i % 2), 0).rot("y", a), pivot=r)
    points(d, -0.5, 0.6)

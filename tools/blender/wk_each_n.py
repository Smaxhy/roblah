"""
WEAPON KIT, THE SECOND PACK, PART SEVEN (BitLeveling): what Kettlehorn gives (Games/BitLeveling/KettlehornArc), S-grade,
one for each class. Black glass out of the lava, copper that lay in the sea, and somewhere in it a fire that breathes.
Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
from wk_each import *  # noqa: F401,F403
from wk_core import *  # noqa: F401,F403

TAU = 2 * math.pi


def kettle(d):
    d.col("blade", (54, 48, 60), "SmoothPlastic", 0.3).col("trim", (190, 108, 62), "Metal", 0.12).col("cap", (222, 150, 92), "Metal", 0.12)
    d.col("old", (86, 140, 124), "Metal").col("glow", (255, 138, 52)).col("hot", (255, 214, 128), "Neon").col("grip", (72, 46, 38), "Fabric").col("skin", (196, 158, 122), "Fabric").col("rock", (62, 56, 62), "SmoothPlastic")


def verdigris(c, n, t):
    """copper that has stood in the sea: green where it looks up"""
    t = t if isinstance(t, (int, float)) else 1.0
    k = max(0.0, n[1]) * 0.55
    return (t * (1 - 0.45 * k), t * (1 + 0.1 * k), t * (1 + 0.28 * k))


def chips(d, path, w0, seed, g="blade", x=0.0):
    """splinters of black glass that stand up along a line, each its own size"""
    rng = random.Random(seed)
    for (y, z), k in zip(path, range(len(path))):
        h = w0 * rng.uniform(0.8, 1.5)
        d.add(g, gem(0.09, h, 0.12, 4, low=0.25).rot("x", rng.uniform(-30, 30)).move(x, y, z), wear=0.02)


# ── TANKER ──
@w("pane_captains_glaive", "glaive", 5)
def _(d):  # one whole window pane, broken into a blade: leaded in copper down its back, and the hall it hung in still lit inside
    kettle(d)
    top = PO(d, 1.75, 2.62)
    collar(d, 5, top, 0.1)
    y = top
    o = [(y + 0.06, -0.2), (y + 0.34, -0.36), (y + 0.7, -0.62), (y + 1.2, -0.68), (y + 1.62, -0.52), (y + 2.24, -0.02), (y + 1.66, 0.12), (y + 1.5, 0.3), (y + 1.18, 0.16), (y + 0.86, 0.34), (y + 0.6, 0.18), (y + 0.06, 0.2)]
    BL(d, o, 0.066, 0.13)
    # (the lead between its panes: copper, in lines that were straight once)
    seams = [[(y + 0.12, 0.0), (y + 0.7, -0.06), (y + 1.24, -0.16), (y + 1.98, -0.06)], [(y + 0.7, -0.06), (y + 0.74, -0.52)], [(y + 1.24, -0.16), (y + 1.2, -0.58)], [(y + 0.7, -0.06), (y + 0.86, 0.26)], [(y + 1.24, -0.16), (y + 1.48, 0.22)]]
    LN(d, *seams, x=0.066, w=0.05, g="trim", lift=0.02)
    # (and the light behind two of them)
    for q in ([(y + 0.3, -0.24), (y + 0.64, -0.46), (y + 0.62, -0.12), (y + 0.26, -0.08)], [(y + 0.84, -0.14), (y + 0.84, -0.48), (y + 1.12, -0.5), (y + 1.14, -0.2)], [(y + 0.78, 0.0), (y + 0.92, 0.2), (y + 1.14, 0.08), (y + 1.12, -0.06)]):
        IN(d, q, 0.052, "glow", 0.018)
    for i, (yy, zz) in enumerate(((y + 0.5, 0.3), (y + 0.2, 0.36))):
        SP(d, "blade", [(yy - 0.1, 0.12), (yy + 0.06, zz), (yy + 0.34 - 0.1 * i, zz + 0.12)], 0.16, 0.08)
    BX(d, "trim", (0.2, 0.3, 0.44), (0, top - 0.02, 0), 0.05)
    GM(d, top, 0.0, 0.1, 0.11)
    p = FL(d, "Shards", spin=(0, 0, 0), bob=0.05, period=3.0)
    for yy, zz, h in ((y + 1.5, -0.84, 0.24), (y + 0.86, -0.86, 0.18), (y + 1.86, 0.34, 0.2)):
        GE(d, (0.1, h), (0, yy, zz), 4, pivot=p, g="blade")
    points(d, y + 0.3, y + 2.2, -0.62, -0.1)


# ── FIGHTER ──
@w("long_beat", "warhammer", 5)
def _(d):  # the last drummer's beater, with the last of his drum for a head: copper shell, hide on both faces, and it is still warm from three hundred years
    kettle(d)
    y1 = 2.3
    shaft(d, 5, -1.2, y1, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = y1 - 0.1
    lay = (("x", -90),)
    # (the shell lies along the blow, a little wider in the middle, dented)
    P = [(-0.72, 0.44), (-0.66, 0.5), (-0.3, 0.56), (0.0, 0.58), (0.3, 0.56), (0.66, 0.5), (0.72, 0.44)]
    d.add("trim", lathe(P, 14).rot("x", -90).paint(verdigris).move(y=y), wear=0.014)
    for z, s in ((-0.74, -1), (0.74, 1)):
        d.add("skin", lathe([(0.0, 0.46), (0.06, 0.43), (0.1, 0.0)], 14).rot("x", -90 if s < 0 else 90).move(0, y, z), wear=None)
        d.add("cap", hoop(0.5, 0.11, 0.07, 14, axis="z").move(y=y, z=z - 0.02 * s))
        for i in range(7):
            a = TAU * i / 7
            d.add("old", ico(0.06, 0).move(0.52 * math.cos(a), y + 0.52 * math.sin(a), z - 0.02 * s))
    # (its cords, in a zigzag round the shell, and the glow under them)
    for i in range(7):
        a, b = TAU * i / 7, TAU * (i + 0.5) / 7
        d.add("grip", tube([(0.53 * math.cos(a), y + 0.53 * math.sin(a), -0.66), (0.61 * math.cos((a + b) / 2), y + 0.61 * math.sin((a + b) / 2), 0.0), (0.53 * math.cos(b), y + 0.53 * math.sin(b), 0.66)], 0.022, 4))
    d.add("glow", hoop(0.585, 0.05, 0.03, 18, axis="z").move(y=y))
    for q in ((0.0, 0.32, 60), (0.4, 0.26, 200), (0.7, 0.3, 320)):
        a = math.radians(q[2])
        d.add("hot", tube([(0.12 * math.cos(a), y + 0.12 * math.sin(a), -0.85), (0.24 * math.cos(a + 0.3), y + 0.24 * math.sin(a + 0.3), -0.845), (0.38 * math.cos(a + 0.1), y + 0.38 * math.sin(a + 0.1), -0.83)], [0.018, 0.026, 0.006], 4))
    d.add("glow", plate(NG(10, 0.15), 0.03, 0.02, 0.008).rot("y", 90).move(y=y, z=-0.85))
    BX(d, "trim", (0.3, 0.3, 0.4), (0, y - 0.58, 0), 0.06)
    LA(d, "cap", [(y + 0.56, 0.14), (y + 0.64, 0.18), (y + 0.76, 0.1), (y + 0.92, 0.004)], 8)
    # (his band, off his arm)
    p = FL(d, "Tassel", (0, y - 0.62, 0.24), sway=(9, 0, 6), period=2.0)
    PL(d, "grip", ST(C((y - 0.62, 0.2), (y - 0.95, 0.3), (y - 1.3, 0.24)), [0.05, 0.08, 0.05, 0.0]), 0.01, 0.02, 0.01, wear=False, pivot=p)
    d.point("StrikeFace", (0, y, -0.86)).point("HammerCore", (0, y, 0))
    points(d, y - 0.3, y, -0.7, -0.86)


# ── ASSASSIN ──
@w("lowharbor_hooks", "sickles", 5)
def _(d):  # a diver's boat hook, twice, and the sea grew black glass over the iron: the long one pulls you in, the short one keeps you
    kettle(d)
    HI(d, r=0.078)
    GD(d, [(0.48, 0), (0.44, 0.18), (0.58, 0.24), (0.7, 0)])
    PL(d, "trim", [(0.56, -0.1), (1.0, -0.07), (1.36, -0.02), (1.5, 0.12), (1.3, 0.14), (0.98, 0.1), (0.56, 0.1)], 0.03, 0.1, 0.03)
    hook = C((1.24, 0.06), (1.7, 0.12), (2.02, -0.14), (2.06, -0.56), (1.8, -0.88), (1.44, -0.9))
    BL(d, ST(hook, [0.1, 0.15, 0.17, 0.16, 0.12, 0.0]), 0.06, 0.08)
    back = C((1.3, 0.1), (1.52, 0.3), (1.44, 0.56), (1.2, 0.66))
    BL(d, ST(back, [0.09, 0.1, 0.08, 0.0]), 0.05, 0.05)
    LN(d, C((1.28, 0.06), (1.7, 0.08), (1.95, -0.16), (1.98, -0.52), (1.78, -0.76)), x=0.056, w=0.03)
    for k, (yy, zz) in enumerate(((1.86, 0.1), (2.12, -0.2), (2.16, -0.5))):
        SP(d, "blade", [(yy, zz), (yy + 0.1, zz + 0.08 - 0.05 * k), (yy + 0.24 - 0.04 * k, zz + 0.13 - 0.1 * k)], 0.11, 0.05)
    # (the ring its line ran through)
    d.add("old", hoop(0.13, 0.05, 0.05, 12, axis="x").move(y=1.12, z=0.26))
    d.add("trim", chain([(0, 1.0, 0.28), (0.02, 0.78, 0.4), (0, 0.56, 0.36)], 0.12, 0.02, 3, 6))
    GM(d, 0.82, 0.01, 0.07, 0.07)
    d.info["oneEdge"] = True
    points(d, 1.3, 1.5, -0.1, -0.88)


# ── RANGER ──
@w("eel_spine_bow", "longbow", 5)
def _(d):  # the backbone of a river of fire, bent and strung: every bone of it a step smaller, and what ran through them still does
    kettle(d)
    d.col("bone", (214, 196, 172), "SmoothPlastic")
    H, zs = 2.72, 0.6
    P = C((0.22, 0.02), (0.8, -0.12), (1.5, -0.04), (2.1, 0.2), (2.5, 0.44), (H, zs), n=3)
    yy = [a for a, b in P]
    zz = [b for a, b in P]
    at = lambda y: float(np.interp(y, yy, zz))
    LIMB(d, P, [0.05, 0.06, 0.05, 0.045, 0.03], 0.08, "glow", wear=False)
    y, k = 0.36, 0
    while y < 2.5:
        r = 0.17 * (1 - 0.5 * (y - 0.36) / 2.2)
        lean = math.degrees(math.atan2(at(y + 0.05) - at(y - 0.05), 0.1))
        ring_ = lathe([(-r * 0.62, r * 0.7), (-r * 0.4, r * 1.05), (0.0, r * 0.82), (r * 0.4, r * 1.05), (r * 0.62, r * 0.7)], 7).rot("x", lean).move(y=y, z=at(y))
        BOTH(d, "bone" if k % 3 else "blade", ring_)
        # (a thorn off each, forward, longest in the middle of the limb)
        q = (0.5 + 0.5 * math.sin(math.pi * min(1, (y - 0.2) / 2.0))) * 0.42
        BOTH(d, "bone", horn([(0, y, at(y) - r * 0.7), (0, y + 0.06, at(y) - r - q * 0.6), (0, y + 0.2, at(y) - r - q)], [r * 0.44, r * 0.3, 0.004], [r * 0.34, r * 0.22, 0.004]))
        y += r * 1.75
        k += 1
    BOTH(d, "blade", FP([(0.2, -0.22), (0.24, 0.16), (0.5, 0.1), (0.62, -0.04), (0.44, -0.26)], 0.12, 0.03, 0.05))
    BOTH(d, "trim", box(0.2, 0.1, 0.36, 0.03).move(y=0.3, z=-0.02))
    # (its jaw is where the arrow goes)
    for s in (1, -1):
        d.add("bone", horn([(0.1 * s, 0.2, -0.16), (0.16 * s, 0.24, -0.4), (0.08 * s, 0.16, -0.66)], [0.09, 0.07, 0.004], [0.07, 0.05, 0.004]))
        d.add("bone", horn([(0.1 * s, -0.12, -0.16), (0.14 * s, -0.22, -0.34), (0.06 * s, -0.16, -0.5)], [0.07, 0.05, 0.004], [0.06, 0.04, 0.004]))
        d.add("hot", ico(0.05, 1).move(0.13 * s, 0.32, -0.2))
    BOTH(d, "blade", horn([(0, H - 0.1, zs), (0, H + 0.16, zs - 0.1), (0, H + 0.42, zs - 0.34)], [0.07, 0.06, 0.004], [0.05, 0.04, 0.004]))
    BOW(d, H, zs)


# ── MAGE ──
@w("last_breath", "warfan", 5)
def _(d):  # a pair of bellows somebody made a fan of: hide in folds between copper ribs, a nozzle at its foot, and one breath left in it
    kettle(d)
    HI(d, 0.46, 0.08, pom="ring")
    y0 = 0.52
    n = 8
    # (the folds: up on one rib, down in the next, each its own shade)
    for i in range(2 * n):
        a0, a1 = -80 + 160 * i / (2 * n), -80 + 160 * (i + 1) / (2 * n)
        L = lambda a: 1.42 + 0.1 * math.cos(math.radians(a) * 3)
        rows = []
        for a, x in ((a0, 0.075 if i % 2 == 0 else -0.045), (a1, -0.045 if i % 2 == 0 else 0.075)):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            rows.append([(x * 0.4, y0 + 0.34 * c, 0.34 * s), (x, y0 + 0.86 * c, 0.86 * s), (x * 1.1, y0 + (L(a) - 0.05) * c, (L(a) - 0.05) * s)])
        q = Geo()
        for r0 in range(2):
            for off, flip in ((0.012, False), (-0.012, True)):
                f = [rows[0][r0], rows[0][r0 + 1], rows[1][r0 + 1], rows[1][r0]]
                f = [(p[0] + off, p[1], p[2]) for p in f]
                b = len(q.v)
                q.v += [list(p) for p in f]
                q.f.append([b, b + 1, b + 2, b + 3] if not flip else [b + 3, b + 2, b + 1, b])
                q.t.append((0.82, 0.78, 0.76) if i % 2 else 1.05)
        d.add("skin" if i % 4 < 2 else "grip", q, wear=None)
    for i in range(n + 1):
        a = -80 + 160 * i / n
        L = 1.5 + (0.16 if i % 2 == 0 else 0.04)
        o = ST([(0.1, 0.0), (0.8, 0.0), (L - 0.16, 0.0), (L, 0.0)], [0.05, 0.045, 0.07, 0.0])
        d.add("trim" if i % 2 else "cap", FP(o, 0.1, 0.02, 0.02).rot("x", a).move(x=0.06, y=y0), wear=0.012)
        if i % 2 == 0:
            d.add("blade", FP([(L - 0.24, -0.13), (L + 0.22, 0.0), (L - 0.24, 0.13), (L - 0.12, 0.0)], 0.07, 0.03, 0.008).rot("x", a).move(x=0.03, y=y0))
    # (embers along the hem)
    d.add("glow", tube([(0.03, y0 + 1.36 * math.cos(math.radians(a)), 1.36 * math.sin(math.radians(a))) for a in range(-80, 81, 10)], 0.026, 4))
    for a in (-60, -20, 20, 60):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("hot", tube([(0.085, y0 + 0.44 * c, 0.44 * s), (0.1, y0 + 0.74 * c, 0.74 * s), (0.09, y0 + 1.12 * c, 1.12 * s)], [0.012, 0.022, 0.005], 4))
    # (the nozzle and its plate, green from the sea)
    d.add("trim", lathe([(-0.1, 0.3), (-0.06, 0.34), (0.06, 0.34), (0.1, 0.3)], 12).rot("z", 90).paint(verdigris).move(y=y0), wear=0.012)
    d.add("old", hoop(0.24, 0.05, 0.26, 12, axis="x").move(y=y0))
    GM(d, y0, 0, 0.12, 0.13, 1.0)
    points(d, 0.9, y0 + 1.7, -1.0, 0)


# ── HEALER ──
@w("last_lamp", "thurible", 5)
def _(d):  # the lamp that hung at Lowharbor's gate: a diver's copper cage round a glass, and it never went out down there
    kettle(d)
    d.col("glass", (150, 214, 200), "SmoothPlastic", 0.25)
    p = FL(d, "Lamp", (0, 0.1, 0), sway=(10, 0, 7), period=2.8, level=(0, 1, 0))
    d.add("grip", grip(0.6, 0.08, 4, 8))
    LA(d, "cap", [(0.28, 0.1), (0.34, 0.15), (0.4, 0.05)], 8)
    d.add("old", hoop(0.12, 0.04, 0.04, 10, axis="x").move(y=0.5), pivot=p)
    d.add("trim", chain([(0, 0.56, 0), (0.03, 0.72, 0.02), (0, 0.88, 0)], 0.14, 0.022, 3, 6), pivot=p)
    y = 1.3
    # (its roof: a diver's helmet, turned to a lamp)
    LA(d, "trim", [(y + 0.7, 0.05), (y + 0.64, 0.14), (y + 0.56, 0.2), (y + 0.5, 0.34), (y + 0.4, 0.42), (y + 0.34, 0.44), (y + 0.3, 0.4)][::-1], 12, pivot=p)
    LA(d, "trim", [(y - 0.62, 0.0), (y - 0.56, 0.2), (y - 0.46, 0.3), (y - 0.36, 0.44), (y - 0.3, 0.44), (y - 0.26, 0.38)], 12, pivot=p)
    d.add("glass", lathe([(y - 0.3, 0.3), (y - 0.12, 0.36), (y + 0.14, 0.36), (y + 0.34, 0.3)], 12), pivot=p, wear=None)
    d.add("glow", gem(0.17, 0.5, 0.17, 6, low=0.42).move(y=y), pivot=p)
    d.add("hot", ico(0.09, 1).move(y=y - 0.03), pivot=p)
    for i in range(4):
        a = 45 + 90 * i
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        d.add("cap", tube([(0.4 * c, y - 0.34, 0.4 * s), (0.47 * c, y, 0.47 * s), (0.4 * c, y + 0.36, 0.4 * s)], 0.032, 5), pivot=p)
        b, q = math.cos(math.radians(a - 45)), math.sin(math.radians(a - 45))
        d.add("old", ico(0.06, 0).move(0.45 * b, y + 0.33, 0.45 * q), pivot=p)
        d.add("old", ico(0.06, 0).move(0.45 * b, y - 0.33, 0.45 * q), pivot=p)
    for h in (0.12, -0.12):
        d.add("cap", hoop(0.455, 0.035, 0.03, 16).move(y=y + h), pivot=p)
    # (barnacles: it hung there a long time)
    rng = random.Random(7)
    for i in range(9):
        a, h = rng.uniform(0, TAU), rng.choice((-0.42, 0.44, 0.52))
        r = 0.36 if h < 0 else 0.4 if h < 0.5 else 0.3
        d.add("rock", lathe([(0.0, 0.05), (0.05, 0.03), (0.045, 0.0)], 6).move(r * math.cos(a), y + h, r * math.sin(a)), pivot=p)
    q = FL(d, "RingPivot", (0, y, 0), spin=(0, 22, 0), bob=0.05, period=3.2)
    for i in range(3):
        d.add("glow", gem(0.05, 0.16, 0.05, 4).move(0.68, y + 0.1 * (i - 1), 0).rot("y", 120 * i), pivot=q)
    d.point("Core", (0, y, 0))
    points(d, 0.7, y + 0.7)

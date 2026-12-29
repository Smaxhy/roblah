"""
WEAPON KIT, THE SECOND PACK, PART FOUR (BitLeveling): what the Measure leaves behind (Hunter/Measure/Arms), S-grade.
All of one hand: white paint worn at the edges, old brass, black ticks like a ruler's, and one small light.
Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
from wk_each import *  # noqa: F401,F403
from wk_each_i import turned

TAU = 2 * math.pi


def brass(d):
    d.col("blade", (240, 236, 224)).col("trim", (206, 162, 84), "Metal", 0.1).col("cap", (206, 162, 84), "Metal", 0.1).col("old", (120, 88, 48), "Metal")
    d.col("ink", (40, 38, 46)).col("glow", (255, 244, 214)).col("grip", (58, 50, 52), "Fabric").col("glassy", (206, 214, 226), "SmoothPlastic", 0.25)


def ticks(d, y0, y1, step, z, x, long=0.2, short=0.11, w=0.022, s=1, **kw):
    """a ruler's marks along both flats: every fifth one long, from the edge at z inward (s: which way)"""
    n = int((y1 - y0) / step + 0.5)
    LN(d, *[[(y0 + i * step, z), (y0 + i * step, z + s * (long if i % 5 == 0 else short))] for i in range(n + 1)], x=x, w=w, g="ink", lift=0.008, **kw)


def pan(r, h=0.1, n=16):
    """one of its pans, open upward, its foot at y = 0"""
    return turned([(0.0, 0.03), (h * 0.18, r * 0.5), (h * 0.5, r * 0.84), (h, r)], 0, 360, n, r * 0.09)


@w("mz_longbeam", "greatsword", 5)
def _(d):  # the beam itself, one side of it ground down; at the hand the wedge it used to rock on, and two small pans
    brass(d)
    HI(d, 0.72, 0.092, pom=False)
    LA(d, "cap", [(-0.98, 0.03), (-0.92, 0.12), (-0.8, 0.17), (-0.73, 0.1)], 8)
    b = 0.98
    o = [(b, -0.24), (b + 0.3, -0.36), (4.1, -0.36), (4.62, 0.3), (b, 0.3)]
    RB(d, o, [(b + 0.06, 0.1, 0.1), (4.2, 0.14, 0.09)], h=0.09)
    PL(d, "trim", [(b, 0.2), (4.4, 0.2), (4.56, 0.36), (b, 0.36)], 0.02, 0.11, 0.02)
    ticks(d, b + 0.32, 3.9, 0.17, -0.02, 0.104, 0.2, 0.11, 0.026)
    # (the wedge)
    PL(d, "old", [(0.74, -0.52), (0.74, 0.52), (1.26, 0.0)], 0.04, 0.16, 0.03)
    BX(d, "trim", (0.26, 0.14, 1.7), (0, 0.74, 0), 0.04)
    for s in (1, -1):
        LA(d, "trim", [(-0.11, 0.02), (-0.07, 0.1), (0.07, 0.1), (0.11, 0.02)], 8, at=(0, 0.74, s * 0.88))
        p = FL(d, "Weight" if s > 0 else "Tassel", (0, 0.68, s * 0.88), sway=(9, 0, 7), period=3.1 + 0.4 * s)
        for a in (0, 120, 240):
            c, t = math.cos(math.radians(a)), math.sin(math.radians(a))
            d.add("old", tube([(0, 0.66, s * 0.88), (c * 0.2, 0.22, s * 0.88 + t * 0.2)], 0.014, 4), pivot=p)
        d.add("trim", pan(0.23, 0.1).move(0, 0.12, s * 0.88), pivot=p)
    q = FL(d, "Core", (0, 1.02, 0), bob=0.02, period=3)
    d.add("glow", ico(0.09, 1).move(0.1, 1.0, 0), pivot=q)
    d.add("glow", ico(0.09, 1).move(-0.1, 1.0, 0), pivot=q)
    points(d, 1.4, 4.6)


@w("mz_even_ground", "towershield", 5)
def _(d):  # a pan as tall as you are, rings beaten into it, ticks round the rim, the line across its middle
    brass(d)
    F.arming(d, 5, "baton")
    H, W_ = 1.62, 1.06
    o = [(H * math.cos(a), W_ * math.sin(a)) for a in [TAU * i / 26 for i in range(26)]]
    SH(d, o, 0.12, 0.16, 0.06, g="trim")
    RIM(d, o, 0.13, 0.1, 0.11, g="old")
    for k, g, x in ((0.74, "blade", 0.15), (0.46, "trim", 0.19), (0.2, "old", 0.24)):
        SF(d, g, [(y * k, z * k) for y, z in o], x, 0.07, 0.03, 0.02)
    # (ticks: one every ten degrees, the long ones at the quarters)
    L = []
    for i in range(36):
        a = TAU * i / 36
        r0 = 0.88 if i % 9 else 0.8
        L.append([(H * r0 * math.cos(a), W_ * r0 * math.sin(a)), (H * 0.95 * math.cos(a), W_ * 0.95 * math.sin(a))])
    LL(d, *L, x=0.19, w=0.03, g="ink")
    LL(d, [(0.0, -W_ * 0.72), (0.0, -W_ * 0.24)], [(0.0, W_ * 0.24), (0.0, W_ * 0.72)], x=0.235, w=0.05, g="glow")
    LL(d, *[[(-0.09, z), (0.09, z)] for z in (-0.68, -0.56, -0.44, -0.32, 0.32, 0.44, 0.56, 0.68)], x=0.235, w=0.026, g="ink")
    GL(d, 0.0, 0.0, 0.13, 0.32, 1.0)
    for y, z in ((1.28, 0.42), (1.28, -0.42), (-1.28, 0.42), (-1.28, -0.42)):
        d.add("cap", ico(0.075, 1).move(0.21, y, z), "L")
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("mz_two_grains", "daggers", 5)
def _(d):  # the smallest weight in the box, a knob to lift it by, and an edge as long as a grain is wide
    brass(d)
    HI(d, 0.44, 0.072, pom=False)
    LA(d, "cap", [(-0.86, 0.03), (-0.82, 0.12), (-0.74, 0.15), (-0.66, 0.1), (-0.62, 0.07), (-0.58, 0.16), (-0.46, 0.17), (-0.43, 0.08)], 10)
    LA(d, "trim", [(0.42, 0.1), (0.46, 0.2), (0.62, 0.22), (0.66, 0.12)], 10)
    LA(d, "ink", [(0.52, 0.215), (0.56, 0.217)], 10)
    b = 0.64
    o = [(b, -0.15), (b + 0.2, -0.19), (b + 1.06, -0.17), (b + 1.42, 0.14), (b + 0.1, 0.14), (b, 0.1)]
    BL(d, o, 0.052, 0.085, holes=[NG(10, 0.055, b + 0.2, -0.02)])
    ticks(d, b + 0.36, b + 1.1, 0.074, 0.13, 0.058, 0.13, 0.07, 0.016, -1)
    p = FL(d, "Core", (0, b + 0.2, -0.02), bob=0.01, period=2.2)
    d.add("glow", ico(0.04, 1).move(0, b + 0.2, -0.02), pivot=p)
    points(d, b + 0.2, b + 1.4)


@w("mz_plumbline", "longbow", 5)
def _(d):  # two rules hinged at the hand; a plumb bob off the lower end that hangs straight however you hold it
    brass(d)
    H, zs = 2.6, 0.55
    BOW(d, H - 0.08, zs, L=2.1)
    arm = [(0.34, -0.26), (H, 0.42), (H, 0.6), (H - 0.1, 0.62), (0.28, -0.04)]
    BOTH(d, "blade", FP(arm, 0.12, 0.03, 0.09))
    BOTH(d, "trim", FP([(0.34, -0.29), (H - 0.02, 0.4), (H - 0.04, 0.45), (0.34, -0.22)], 0.17, 0.015, 0.14))
    k = (0.86) / (H - 0.34) * 0.8
    L = []
    for i in range(18):
        y = 0.5 + i * 0.112
        z = -0.2 + (y - 0.34) * 0.301
        L.append([(y, z), (y + 0.02, z + (0.17 if i % 5 == 0 else 0.1))])
    LN(d, *L, x=0.066, w=0.02, g="ink", lift=0.008)
    LN(d, *[[(-y, z) for y, z in ln] for ln in L], x=0.066, w=0.02, g="ink", lift=0.008)
    # (the hinge: a brass drum with a light in it)
    d.add("trim", lathe([(-0.17, 0.04), (-0.15, 0.24), (0.15, 0.24), (0.17, 0.04)], 14).rot("z", 90).move(0, 0.0, -0.3), wear=0.01)
    d.add("old", lathe([(-0.2, 0.02), (-0.19, 0.13), (0.19, 0.13), (0.2, 0.02)], 12).rot("z", 90).move(0, 0.0, -0.3))
    for s in (1, -1):
        SP(d, "trim", [(s * 0.1, -0.14), (s * 0.3, -0.12), (s * 0.42, -0.16)], 0.14, 0.13)
    q = FL(d, "Core", (0, 0, -0.3), bob=0.0, period=2.4)
    d.add("glow", lathe([(-0.215, 0.02), (-0.2, 0.07), (0.2, 0.07), (0.215, 0.02)], 10).rot("z", 90).move(0, 0, -0.3), pivot=q)
    for s in (1, -1):
        d.add("cap", ico(0.09, 1).move(0, s * H, 0.52))
    t = FL(d, "Tassel", (0, -H + 0.02, 0.52), sway=(8, 0, 6), period=2.9)
    d.add("old", tube([(0, -H, 0.52), (0, -H - 0.42, 0.52)], 0.012, 4), pivot=t)
    d.add("trim", lathe([(-H - 0.86, 0.004), (-H - 0.62, 0.1), (-H - 0.52, 0.12), (-H - 0.45, 0.07), (-H - 0.4, 0.05)], 10).move(0, 0, 0.52), pivot=t)


@w("mz_awake_orb", "orb", 5)
def _(d):  # the orb of the exam centre, small: brass lids half open on it, and what looks out is looking the other way
    brass(d)
    r = 0.52
    p = FL(d, "Core", (0, 0, 0), bob=0.03, spin=(0, 10, 0), period=3.4)
    d.add("glassy", ico(r * 0.86, 2), pivot=p)
    d.add("glow", ico(r * 0.36, 1).move(0, 0, r * 0.62), pivot=p)
    d.add("ink", ico(r * 0.15, 1).move(0, 0, r * 0.95), pivot=p)
    # (the lids: a slice of a shell above, one below, riveted on two pins)
    for s in (1, -1):
        shell_ = turned([(0.0, r * 1.02), (r * 0.42, r * 0.93), (r * 0.76, r * 0.66), (r * 0.98, r * 0.2)], 0, 360, 18, 0.05)
        d.add("trim", (shell_ if s > 0 else shell_.scale(1, -1, 1)).move(0, s * 0.1, 0).rot("x", -s * 16), wear=0.012)
        d.add("old", hoop(r * 1.05, 0.05, 0.05, 20).move(0, s * 0.11, 0).rot("x", -s * 16))
        d.add("cap", lathe([(-0.09, 0.03), (-0.07, 0.1), (0.07, 0.1), (0.09, 0.03)], 8).rot("z", 90).move(s * r * 1.08, 0, 0))
        d.add("cap", lathe([(0.0, 0.1), (0.06, 0.13), (0.12, 0.05), (0.24, 0.0)], 8).scale(1, s, 1).move(0, s * (r * 1.02 + 0.06), 0).rot("x", -s * 16))
    # (a ruled ring goes round it)
    h = FL(d, "Halo", (0, 0, 0), spin=(0, -16, 0), period=5)
    d.add("blade", hoop(r * 1.5, 0.1, 0.02, 30), pivot=h)
    for i in range(30):
        L = 0.075 if i % 5 == 0 else 0.04
        a = TAU * i / 30
        d.add("ink", box(0.012, L, 0.018).move(r * 1.5 + 0.014, 0.05 - L / 2, 0).rot("y", math.degrees(a)), pivot=h)
    points(d, -r * 1.3, r * 1.4)


@w("mz_true_bell", "bell", 5)
def _(d):  # a scale's weight with its foot cut out and a tongue hung in it: a ring to lift it by, a number struck in its side
    brass(d)
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, 5, -0.36, 0.36, 0.08)
    LA(d, "cap", [(-0.5, 0.04), (-0.46, 0.12), (-0.38, 0.12), (-0.34, 0.08)], 10)
    d.add("old", hoop(0.13, 0.035, 0.035, 14).rot("x", 90).move(0, -0.62, 0))
    y = 0.36
    # (the knob, its neck, the body: straight sides, a rounded shoulder, a square lip)
    LA(d, "trim", [(y, 0.08), (y + 0.04, 0.2), (y + 0.14, 0.24), (y + 0.24, 0.17), (y + 0.3, 0.13)], 12)
    P = [(y + 0.28, 0.12), (y + 0.34, 0.34), (y + 0.44, 0.44), (y + 0.96, 0.52), (y + 1.0, 0.6), (y + 1.1, 0.6)]
    d.add("trim", turned(P, 0, 360, 20, 0.06), wear=0.014)
    d.add("blade", turned([(y + 0.56, 0.475), (y + 0.84, 0.518)], 0, 360, 20, 0.02, None, 1.0, 1.0))
    for i in range(24):
        L = 0.12 if i % 6 == 0 else 0.07
        d.add("ink", box(0.02, L, 0.022).move(0.522, y + 0.84 - L / 2, 0).rot("y", 15 * i))
    d.add("old", hoop(0.61, 0.05, 0.03, 20).move(y=y + 1.05))
    d.add("glow", hoop(0.5, 0.02, 0.012, 20).move(y=y + 1.1))
    p = FL(d, "Tassel", (0, y + 0.4, 0), sway=(9, 0, 9), period=2.2)
    d.add("old", tube([(0, y + 0.4, 0), (0, y + 0.98, 0)], 0.025, 5), pivot=p)
    d.add("glow", ico(0.12, 1).move(0, y + 1.06, 0), pivot=p)

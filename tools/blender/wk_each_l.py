"""
WEAPON KIT, THE SECOND PACK, PART SIX (BitLeveling): what the Plumb Line leaves behind (Hunter/Measure/Arms,
act = 3), S-grade. White stone, old brass, one chalk line down everything, and what is left of a crown.
Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
from wk_each import *  # noqa: F401,F403
from wk_each_i import turned

TAU = 2 * math.pi


def plumb(d):
    d.col("blade", (236, 230, 216)).col("trim", (206, 162, 84), "Metal", 0.1).col("cap", (222, 184, 104), "Metal", 0.1).col("old", (120, 88, 48), "Metal")
    d.col("ink", (52, 48, 58)).col("glow", (255, 236, 178)).col("grip", (64, 52, 48), "Fabric").col("red", (188, 48, 54))


def ccw(o):
    return o if area2(o) > 0 else o[::-1]


def bob(d, y, r, L, at=(0, 0, 0), pivot=None, turn=None):
    """a plumb bob, hanging: a cap, a round body, a long point down; y its top, r its girth, L its length"""
    P = [(y, r * 0.2), (y - L * 0.05, r * 0.44), (y - L * 0.13, r * 0.44), (y - L * 0.17, r * 0.72), (y - L * 0.27, r), (y - L * 0.4, r), (y - L * 0.52, r * 0.78), (y - L * 0.74, r * 0.36), (y - L, 0.0)]
    g = lathe(P[::-1], 14)
    d.add("trim", (turn(g) if turn else g).move(*at), pivot=pivot, wear=0.012)
    for f in (0.24, 0.43):
        h = hoop(r * 1.03, 0.045, 0.035, 18).move(y=y - L * f)
        d.add("old", (turn(h) if turn else h).move(*at), pivot=pivot)


@w("mk_dead_weight", "hammer", 5)
def _(d):  # the point of it on a handle: a bob as big as a head, laid over, its point the way it wants to go; a white block for the other face
    plumb(d)
    shaft(d, 5, -1.1, 1.62, 0.1, (-0.95, 0.5))
    d.point("OffGrip", (0, -0.6, 0))
    y = 1.92
    lay = lambda g: g.rot("x", 90)
    # (the bob lies along the blow: its point is at -Z)
    P = [(-1.34, 0.0), (-0.98, 0.16), (-0.66, 0.34), (-0.42, 0.47), (-0.2, 0.52), (0.12, 0.52), (0.26, 0.42), (0.34, 0.42)]
    d.add("trim", lay(lathe(P, 16)).move(y=y), wear=0.016)
    for z, r in ((-0.3, 0.53), (0.04, 0.545)):
        d.add("old", lay(hoop(r, 0.07, 0.05, 20)).move(0, y, z))
    d.add("glow", lay(hoop(0.545, 0.03, 0.03, 20)).move(0, y, -0.13))
    for i in range(12):
        a = TAU * i / 12
        d.add("cap", ico(0.045, 0).move(0.55 * math.cos(a), y + 0.55 * math.sin(a), 0.04))
    # (the other face: a block of the white floor, with a line cut across it)
    d.add("blade", box(0.84, 0.84, 0.42, 0.07).move(0, y, 0.56), wear=wearing(5))
    for q in (0, 90):
        d.add("ink", box(0.03, 0.7, 0.03).rot("z", q).move(0, y, 0.775))
    LA(d, "trim", [(y - 0.78, 0.11), (y - 0.7, 0.2), (y - 0.56, 0.2), (y - 0.5, 0.14)], 10)
    LA(d, "cap", [(y + 0.5, 0.16), (y + 0.58, 0.2), (y + 0.66, 0.1), (y + 0.78, 0.0)], 10)
    LA(d, "trim", [(-1.24, 0.0), (-1.2, 0.1), (-1.08, 0.15), (-1.0, 0.1)], 10)
    # (and its line, wound round the handle and never let go)
    for i in range(4):
        d.add("glow", hoop(0.115, 0.03, 0.02, 12).rot("x", 8).move(y=0.78 + 0.1 * i))
    d.point("StrikeFace", (0, y, -1.3)).point("HammerCore", (0, y, 0))
    points(d, y - 0.4, y, -1.0, -1.2)


@w("mk_white_ground", "towershield", 5)
def _(d):  # a slab of a finished world, its foot cut to a point like the bob: four fields on it, a line that stops in the middle, one corner broken where color comes through
    plumb(d)
    F.arming(d, 5, "baton")
    H, W_ = 1.7, 0.98
    o = [(-H - 0.2, 0), (-H + 0.9, -W_), (H, -W_), (H, W_ - 1.0), (H - 0.3, W_ - 0.84), (H - 0.42, W_ - 0.44), (H - 0.86, W_ - 0.26), (H - 1.0, W_), (-H + 0.9, W_)]
    SH(d, ccw(o), 0.14, 0.09, 0.07, g="blade", curve=0.05)
    # (what is under the white, at the broken corner)
    SF(d, "red", ccw([(H - 0.3, W_ - 0.3), (H - 0.94, W_ - 0.08), (H - 0.8, W_ - 0.34), (H - 0.36, W_ - 0.52), (H - 0.24, W_ - 0.9), (H - 0.08, W_ - 0.9)]), 0.02, 0.09, 0.03, 0.03)
    # (brass on three of its edges)
    for y0, z0, sy, sz in ((0.45, -W_ + 0.05, 2 * H - 0.9, 0.1), (H - 0.05, -0.5, 0.1, 0.96), (-0.05, W_ - 0.05, 1.5, 0.1)):
        d.add("trim", box(0.2, sy, sz, 0.03).move(0.05, y0, z0), "L", wear=0.012)
    for s in (1, -1):
        d.add("trim", tube([(0.07, -H + 0.9, s * (W_ - 0.04)), (0.07, -H - 0.16, 0)], 0.075, 6), "L", wear=0.012)
    for y0, z0 in ((-H + 0.9, -W_ + 0.06), (-H + 0.9, W_ - 0.06), (H - 0.08, -W_ + 0.08), (-H - 0.12, 0)):
        d.add("cap", ico(0.1, 1).move(0.18, y0, z0), "L")
    # (the fields, and the line down the middle: it comes from above and stops at the boss)
    LL(d, [(0.06, -W_ + 0.12), (0.06, -0.34)], [(0.06, 0.34), (0.06, W_ - 0.12)], [(-H + 0.16, 0.0), (-0.3, 0.0)], x=0.16, w=0.03, g="ink")
    LL(d, [(H - 0.12, 0.0), (0.42, 0.0)], x=0.165, w=0.07, g="glow")
    for i in range(6):
        for s in (1, -1):
            y = -H + 0.3 + 0.2 * i
            LL(d, [(y, 0.05 * s), (y, (0.2 if i % 3 == 0 else 0.12) * s)], x=0.16, w=0.018, g="ink")
    SF(d, "old", NG(16, 0.38, 0.06, 0), 0.15, 0.08, 0.05, 0.03)
    SF(d, "trim", NG(16, 0.28, 0.06, 0), 0.22, 0.08, 0.06, 0.02)
    d.add("cap", lathe([(0.0, 0.17), (0.08, 0.15), (0.2, 0.06), (0.3, 0.0)], 10).rot("z", -90).move(0.28, 0.06, 0), "L")
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("mk_two_cuts", "daggers", 5)
def _(d):  # half a blade in each hand: straight at the back as if it had been ruled, and a small bob on a line from the foot of it
    plumb(d)
    HI(d, 0.44, 0.07, pom=False)
    LA(d, "trim", [(-0.62, 0.05), (-0.58, 0.11), (-0.5, 0.12), (-0.44, 0.08)], 10)
    d.add("trim", box(0.17, 0.12, 0.62, 0.03).move(0, 0.5, -0.06), wear=0.012)
    d.add("cap", box(0.2, 0.07, 0.2, 0.02).move(0, 0.5, 0.18))
    b = 0.56
    # (a square back, a square step half way up, and a point cut at one angle)
    o = ccw([(b, -0.3), (b + 0.66, -0.27), (b + 0.66, -0.2), (b + 1.3, -0.17), (b + 1.72, 0.12), (b, 0.12)])
    RB(d, o, [(b + 0.06, 0.03, 0.075), (b + 0.7, 0.04, 0.07), (b + 1.3, 0.05, 0.05), (b + 1.62, 0.1, 0.02)], g="blade")
    LN(d, [(b + 0.08, 0.09), (b + 1.6, 0.1)], x=0.05, w=0.03, g="glow", lift=0.03)
    for i in range(7):
        y = b + 0.16 + 0.16 * i
        LN(d, [(y, 0.075), (y, -0.02 if i % 3 == 0 else 0.03)], x=0.062, w=0.014, g="ink", lift=0.028)
    t = FL(d, "Tassel", (0, -0.62, 0), sway=(12, 0, 10), period=1.9)
    d.add("glow", tube([(0, -0.6, 0), (0, -0.9, 0)], 0.012, 4), pivot=t)
    bob(d, -0.88, 0.09, 0.36, pivot=t)
    points(d, b + 0.1, b + 1.7)


@w("mk_straight_down", "longbow", 5)
def _(d):  # two square white beams bent once each, brass at every joint, and a bob hung at its foot that says which way down is
    plumb(d)
    H, zs = 2.7, 0.6
    BOW(d, H - 0.08, zs, L=2.1)
    arm = ccw([(0.3, -0.1), (0.46, -0.3), (1.42, -0.42), (1.6, -0.36), (H, 0.46), (H + 0.04, 0.64), (H - 0.1, 0.62), (1.52, -0.18), (1.4, -0.24), (0.56, -0.12), (0.36, 0.06)])
    BOTH(d, "blade", FP(arm, 0.085, 0.05, 0.03))
    line = ccw([(0.56, -0.24), (1.42, -0.35), (1.56, -0.3), (H - 0.1, 0.44), (H - 0.13, 0.48), (1.53, -0.25), (1.41, -0.3), (0.57, -0.19)])
    BOTH(d, "glow", FP(line, 0.1, 0.012, 0.07))
    for s in (1, -1):
        # (a brass plate over the bend, a pin through it, a cap at the end)
        q = ccw([(s * 1.2, -0.48), (s * 1.72, -0.42), (s * 1.8, -0.2), (s * 1.5, -0.08), (s * 1.22, -0.18)])
        d.add("trim", FP(q, 0.12, 0.04, 0.05), wear=0.012)
        d.add("cap", lathe([(-0.16, 0.03), (-0.13, 0.09), (0.13, 0.09), (0.16, 0.03)], 9).rot("z", 90).move(0, s * 1.5, -0.27))
        d.add("trim", box(0.2, 0.2, 0.24, 0.04).rot("x", s * -32).move(0, s * (H - 0.02), 0.54), wear=0.012)
        LA(d, "trim", [(s * 0.33, 0.1), (s * 0.37, 0.145), (s * 0.44, 0.145), (s * 0.48, 0.09)][:: s], 10)
    t = FL(d, "Tassel", (0, -H - 0.06, 0.56), sway=(9, 0, 7), period=2.6)
    d.add("glow", tube([(0, -H - 0.06, 0.56), (0, -H - 0.5, 0.56)], 0.014, 4), pivot=t)
    bob(d, -H - 0.46, 0.13, 0.52, (0, 0, 0.56), pivot=t)
    q = FL(d, "Core", (0, 0, -0.38), bob=0.02, period=2.6)
    d.add("glow", ico(0.07, 1).move(0, 0, -0.38), pivot=q)


@w("mk_crown_shard", "orb", 5)
def _(d):  # a third of a crown, bent, with two of its points and the stump of one; the color its world had, held in the bend of it
    plumb(d)
    r = 0.62
    p = FL(d, "Core", (0, 0, 0), bob=0.03, spin=(0, 12, 0), period=3.2)
    c = ico(r * 0.58, 1)
    rng = random.Random(5)
    c.v = [[q[0] * rng.uniform(0.86, 1.1), q[1] * rng.uniform(1.0, 1.3), q[2] * rng.uniform(0.86, 1.1)] for q in c.v]
    d.add("red", c, pivot=p)
    d.add("glow", ico(r * 0.2, 1).move(r * 0.5, 0.1, 0.1), pivot=p)
    d.add("glow", ico(r * 0.13, 1).move(-r * 0.44, -0.16, -0.2), pivot=p)
    # (the band: a bent piece of it, broken at both its ends)
    n, a0, a1 = 9, 28, 332
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n - 1))
        L = r * math.radians((a1 - a0) / (n - 1)) * 1.12
        at = lambda g: g.rot("y", -math.degrees(a)).move(r * 1.12 * math.cos(a), -0.12, r * 1.12 * math.sin(a))
        d.add("trim", at(box(0.09, 0.26, L, 0.03)), wear=0.012)
        d.add("old", at(box(0.12, 0.06, L, 0.015).move(y=-0.13)))
        d.add("old", at(box(0.12, 0.05, L, 0.015).move(y=0.12)))
        if i % 2 == 0:
            d.add("cap", at(ico(0.06, 0).move(0.05, 0, 0)))
        # (its points: tall in front, one broken off short)
        h = (0.0, 0.52, 0.0, 0.7, 0.0, 0.94, 0.0, 0.2, 0.0)[i]
        if h:
            pt = [(0.1, -0.15), (0.1 + h, -0.0 if h > 0.3 else -0.1), (0.1 + h * (1.0 if h > 0.3 else 0.6), 0.0 if h > 0.3 else 0.12), (0.1, 0.15)]
            pt = pt if h < 0.3 else [(0.1, -0.15), (0.1 + h, 0.0), (0.1, 0.15)]
            d.add("trim", at(FP(ccw(pt), 0.045, 0.03, 0.015)), wear=0.011)
            if h > 0.3:
                d.add("cap", at(ico(0.065, 1).move(0, 0.12 + h, 0)))
    # (and a line that went through it, cut)
    h = FL(d, "Halo", (0, 0, 0), spin=(0, -14, 0), period=5)
    for s in (1, -1):
        d.add("blade", tube([(0.0, s * 0.62, 0.0), (0.0, s * 1.0, 0.0)], 0.022, 5), pivot=h)
        d.add("blade", ico(0.05, 0).move(0, s * 0.6, 0), pivot=h)
    points(d, -r * 1.3, r * 1.5)


@w("mk_cut_loose", "bell", 5)
def _(d):  # a brass bob sawn open at its widest and hung with a tongue: its cut line still on the top, frayed, going where it likes
    plumb(d)
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, 5, -0.36, 0.36, 0.08)
    LA(d, "cap", [(-0.52, 0.03), (-0.48, 0.12), (-0.4, 0.13), (-0.34, 0.08)], 10)
    y = 0.36
    # (a long neck, a point turned upside down, then the wide mouth)
    LA(d, "old", [(y, 0.09), (y + 0.05, 0.17), (y + 0.12, 0.17), (y + 0.17, 0.1)], 12)
    P = [(y + 0.15, 0.09), (y + 0.34, 0.16), (y + 0.56, 0.32), (y + 0.74, 0.56), (y + 0.88, 0.68), (y + 1.02, 0.7), (y + 1.12, 0.64)]
    d.add("trim", turned(P, 0, 360, 22, 0.06), wear=0.014)
    d.add("blade", hoop(0.71, 0.1, 0.045, 24).move(y=y + 0.95), wear=0.01)
    for i in range(24):
        a = TAU * i / 24
        d.add("ink", box(0.02, 0.09 if i % 6 == 0 else 0.05, 0.022).move(0.735, y + 0.95, 0).rot("y", 15 * i))
    d.add("glow", hoop(0.62, 0.025, 0.02, 24).move(y=y + 1.13))
    for i in range(4):
        a = math.radians(90 * i + 45)
        d.add("cap", ico(0.075, 1).move(0.57 * math.cos(a), y + 0.7, 0.57 * math.sin(a)))
    p = FL(d, "Core", (0, y + 0.5, 0), sway=(10, 0, 10), period=2.1)
    d.add("old", tube([(0, y + 0.45, 0), (0, y + 1.0, 0)], 0.026, 5), pivot=p)
    d.add("glow", lathe([(y + 0.94, 0.05), (y + 1.02, 0.13), (y + 1.12, 0.13), (y + 1.34, 0.0)], 10), pivot=p)
    # (the line: cut, three threads of it, waving off the pommel)
    q = FL(d, "Tassel", (0, -0.54, 0), sway=(16, 0, 14), period=1.7)
    d.add("blade", tube([(0, -0.5, 0), (0.03, -0.72, 0.05), (-0.03, -0.94, 0.02)], 0.028, 5), pivot=q)
    for k in range(3):
        a = TAU * k / 3
        d.add("blade", tube([(-0.03, -0.92, 0.02), (-0.03 + 0.08 * math.cos(a), -1.08, 0.02 + 0.08 * math.sin(a)), (-0.03 + 0.2 * math.cos(a), -1.18, 0.02 + 0.2 * math.sin(a))], 0.013, 4), pivot=q)

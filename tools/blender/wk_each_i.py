"""
WEAPON KIT, THE SECOND PACK, PART THREE (BitLeveling): the Monarchs' own (Hunter/Invasion/Regalia), S-grade.
One look for each Monarch, shared by its six, so you can tell from across the street whose it was:
  Corrow     cast bronze from a broken bell: pieces of its wall with the broken edge left on, bands, the loops it hung by
  Isaura     glass rain that never melted: long drops falling side by side, the crown a drop makes where it lands
  Marrowen   the red harvest: ears of red grain that lean left, straw cord, the moon that is a sickle
  Saverne    the low water: anchors, wound rope, barnacles, air going up
Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
from wk_each import *  # noqa: F401,F403
from wk_each_a import open_book  # noqa: F401
from wk_each_h import XL, ZL
from weapons_kit import petal

TAU = 2 * math.pi


def turned(P, a0=0.0, a1=360.0, n=14, th=0.035, jag=None, sx=1.0, inner=0.6):
    """a piece of a turned wall, open where a bell is: P (y, r) from its crown to its edge; jag: how much further
    each point of the edge goes (a broken edge), over and over; from a0 to a1 degrees round +Y"""
    full = a1 - a0 >= 359.9
    m = n if full else n + 1
    k = len(P)
    s = 1.0 if P[-1][0] > P[0][0] else -1.0
    V, F_, T = [], [], []
    for i in range(m):
        a = math.radians(a0 + (a1 - a0) * i / n)
        for off in (0.0, th):
            for j, (y, r) in enumerate(P):
                yy, rr = y, r
                if j == k - 1 and jag:
                    e = jag[i % len(jag)]
                    dy, dr = P[-1][0] - P[-2][0], P[-1][1] - P[-2][1]
                    yy, rr = y + s * e, r + dr * e / max(1e-6, abs(dy))
                V.append([(rr - off) * math.cos(a) * sx, yy, (rr - off) * math.sin(a)])
    W_ = 2 * k

    def put(q, way, t):
        p = [np.array(V[i]) for i in q]
        nn = normal(p)
        F_.append(q if float(nn @ np.array(way, float)) >= 0 else q[::-1])
        T.append(t)

    for i in range(n):
        A_, B_ = i * W_, ((i + 1) % m) * W_
        am = math.radians(a0 + (a1 - a0) * (i + 0.5) / n)
        o = (math.cos(am), 0.0, math.sin(am))
        for j in range(k - 1):
            dy, dr = P[j + 1][0] - P[j][0], P[j + 1][1] - P[j][1]
            way = np.array([o[0], 0, o[2]]) * abs(dy) + np.array([0, -dr * (1 if dy > 0 else -1), 0])
            put([A_ + j, A_ + j + 1, B_ + j + 1, B_ + j], way, 1.0)
            put([A_ + k + j, A_ + k + j + 1, B_ + k + j + 1, B_ + k + j], -way, inner)
        put([A_ + k - 1, A_ + 2 * k - 1, B_ + 2 * k - 1, B_ + k - 1], (0, s, 0), 1.25)
        put([A_, A_ + k, B_ + k, B_], (0, -s, 0), 0.9)
    if not full:
        for i, sg in ((0, -1), (n, 1)):
            a = math.radians(a0 + (a1 - a0) * i / n)
            way = (-math.sin(a) * sg, 0, math.cos(a) * sg)
            for j in range(k - 1):
                put([i * W_ + j, i * W_ + j + 1, i * W_ + k + j + 1, i * W_ + k + j], way, 1.25)
    return Geo(V, F_, T)


def at_(P, y, a, off=0.0, sx=1.0):
    """a point on that wall"""
    Q_ = sorted(P)
    r = float(np.interp(y, [p[0] for p in Q_], [p[1] for p in Q_])) + off
    return (r * math.cos(math.radians(a)) * sx, y, r * math.sin(math.radians(a)))


def crack(d, P, pts, r=0.016, off=0.006, sx=1.0, move=(0, 0, 0), g="glow", pivot=None, limb="R", rot=None):
    """a thin bright line over a wall: (y, degrees) points"""
    q = tube([at_(P, y, a, off, sx) for y, a in pts], [r * (0.35 if i in (0, len(pts) - 1) else 1.0) for i in range(len(pts))], 3)
    for t in rot or ():
        q = q.rot(*t)
    d.add(g, q.move(*move), limb, pivot)


# ════════════════════════════ CORROW: the broken bell ════════════════════════════
JAG = (0.0, 0.15, 0.03, 0.23, 0.07, 0.12, -0.04, 0.19, 0.05, 0.26, 0.02, 0.1)


def cast(d):
    d.col("cast", (170, 112, 58), "SmoothPlastic", 0.12).col("old", (96, 148, 126))


def loops(y, r=0.1, h=0.2, n=4, s=1, w=0.032):
    """what a bell hangs by: arched loops round its crown"""
    q = Geo()
    for i in range(n):
        q += tube([(r * 0.35, y, 0), (r * 1.25, y + s * h * 0.35, 0), (r * 1.2, y + s * h * 0.8, 0), (r * 0.5, y + s * h, 0), (0.0, y + s * h * 0.86, 0)], w, 5).rot("y", 360 * i / n + 45)
    return q


def band(d, P, y, w=0.05, a0=0, a1=360, n=14, sx=1.0, g="trim", off=0.018, pivot=None, limb="R", move=(0, 0, 0)):
    q = turned([(y - w / 2, at_(P, y - w / 2, 0)[0] + off), (y + w / 2, at_(P, y + w / 2, 0)[0] + off)], a0, a1, n, 0.03, None, sx, 1.0)
    d.add(g, q.move(*move), limb, pivot)


@w("corrow_bells_tongue", "greatsword", 5)
def _(d):  # the clapper of the last bell, edges filed on; what is left of the bell keeps the hand
    cast(d)
    HI(d, 0.68, 0.095, pom=False)
    LA(d, "cap", [(-0.84, 0.05), (-0.78, 0.13), (-0.7, 0.13), (-0.66, 0.09)], 8)
    d.add("trim", loops(-0.8, 0.13, 0.26, 4, -1), wear=0.01)
    # (the bell: its mouth toward the point, one side of it gone)
    P = [(0.64, 0.1), (0.7, 0.24), (0.86, 0.32), (1.16, 0.37), (1.4, 0.46), (1.58, 0.6)]
    sx = 0.66
    d.add("cast", turned(P, 0, 360, 24, 0.045, JAG, sx), wear=0.012)
    for y in (0.9, 0.97, 1.36):
        band(d, P, y, 0.035, n=24, sx=sx)
    d.add("old", turned([(1.0, 0.352), (1.12, 0.372)], 0, 360, 24, 0.02, None, sx, 1.0))
    crack(d, P, [(1.62, 262), (1.44, 270), (1.3, 258), (1.18, 272), (1.02, 262), (0.88, 268)], 0.02, 0.012, sx)
    crack(d, P, [(1.6, 84), (1.42, 96), (1.24, 86), (1.1, 95)], 0.018, 0.012, sx)
    # (the tongue: slim, swelling to the weight that rings, then the short tail)
    o = S((0.86, 0.1), (1.7, 0.17), (2.7, 0.23), (3.18, 0.33), (3.46, 0.5), (3.72, 0.585), (3.98, 0.52), (4.2, 0.3), (4.34, 0.17), (4.9, 0.0))
    RB(d, o, [(1.0, 0, 0.09), (2.7, 0, 0.08), (3.3, 0, 0.12), (3.72, 0, 0.2), (4.1, 0, 0.12), (4.6, 0, 0.05)], g="blade")
    LN(d, [(1.7, 0.0), (3.1, 0.0)], x=0.088, w=0.05, g="cast", lift=0.012)
    for s in (1, -1):
        d.add("trim", tube([(0.17 * math.cos(b) * 0.0 + s * (0.2 - 0.02), 3.72 + 0.2 * math.cos(b), 0.2 * math.sin(b)) for b in [TAU * i / 14 for i in range(14)]], 0.022, 4, closed=True))
        d.add("glow", ico(0.06, 0).move(s * 0.19, 3.72, 0))
    # (the last of its note: two rings of it that never quite go out)
    for i, (y, r) in enumerate(((3.72, 0.76), (2.5, 0.42))):
        p = FL(d, ("Halo", "RingPivot")[i], (0, y, 0), bob=0.14, spin=(0, 14 - 28 * i, 0), period=4.4 + i)
        d.add("trim", (hoop(r, 0.04, 0.022, 26, 10, 165, taper=True) + hoop(r, 0.04, 0.022, 26, 190, 345, taper=True)).move(y=y), pivot=p)
    points(d, 1.6, 4.9)


@w("corrow_toll_and_answer", "twinorbs", 5)
def _(d):  # two bells with no mouths, each closed over its own sound: a tall one that asks, a wide one that knows
    cast(d)
    d.both = False
    for limb, k in (("R", 0), ("L", 1)):
        nm = "" if k == 0 else "L"
        P = [[(0.4, 0.05), (0.36, 0.15), (0.26, 0.2), (0.02, 0.225), (-0.16, 0.28), (-0.27, 0.36), (-0.33, 0.37), (-0.4, 0.27), (-0.44, 0.02)], [(0.26, 0.05), (0.23, 0.2), (0.12, 0.29), (-0.06, 0.34), (-0.18, 0.44), (-0.25, 0.46), (-0.32, 0.34), (-0.36, 0.02)]][k]
        p = FL(d, "Core" + nm, (0, 0, 0), limb, spin=(0, 14 - 28 * k, 0), sway=(5, 0, 7), bob=0.05, period=3.4 + 0.5 * k)
        d.add("cast", lathe(P[::-1], 14), limb, p, wear=0.011)
        for y in ((0.2, 0.14, -0.13) if k == 0 else (0.1, 0.04, -0.15)):
            band(d, P[:6], y, 0.032, n=14, pivot=p, limb=limb)
        d.add("trim", loops(P[0][0] - 0.02, 0.09 + 0.03 * k, 0.19, 4 if k == 0 else 6, 1, 0.026), limb, p, wear=False)
        d.add("glow", hoop(P[-3][1] - 0.012, 0.03, 0.02, 14).move(y=P[-3][0] - 0.02), limb, p)
        # (a mark on each: the one that asks has a hook with a dot under it, the other a whole ring)
        for a in (0, 120, 240):
            if k == 0:
                crack(d, P[:6], [(0.02, a - 14), (0.09, a - 6), (0.08, a + 12), (0.0, a + 12), (-0.05, a)], 0.014, 0.012, pivot=p, limb=limb)
                d.add("glow", ico(0.022, 0).move(*at_(P[:6], -0.1, a, 0.01)), limb, p)
            else:
                q = [at_(P[:6], -0.05 + 0.065 * math.cos(b), a + 14 * math.sin(b), 0.012) for b in [TAU * i / 9 for i in range(9)]]
                d.add("glow", tube(q, 0.014, 3, closed=True), limb, p)
        # (its share of the bell that broke, going round it: three pieces of the wall)
        q = FL(d, "RingPivot" + nm, (0, 0, 0), limb, spin=(0, -22 + 44 * k, 0), bob=0.04, period=4)
        R_ = [(0.2, 0.52), (0.02, 0.56), (-0.14, 0.62)] if k == 0 else [(0.12, 0.6), (-0.02, 0.66), (-0.14, 0.72)]
        for i in range(3):
            d.add("blade", turned(R_, 120 * i + 4, 120 * i + 74, 6, 0.035, (0.0, 0.13, 0.04, 0.2, 0.02, 0.09, -0.02), 1.0, 0.7), limb, q, wear=0.01)
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.4, 0))


@w("corrow_bellringers_rope", "chainblade", 5)
def _(d):  # the rope a bell was rung by: its striped woollen grip, then knots, and a blade tied in the last one
    cast(d)
    d.col("wool", (242, 232, 206)).col("rope", (196, 164, 116))
    d.soft |= {"wool", "rope"}
    HI(d, 0.52, 0.08, pom=False)
    # (the soft part you pull: bands of wool, dark and light)
    y = 0.5
    for i in range(6):
        r0, r1 = [0.09, 0.15, 0.175, 0.18, 0.17, 0.14, 0.07][i:i + 2]
        d.add("wool" if i % 2 == 0 else "dark", lathe([(y, r0), (y + 0.03, (r0 + r1) / 2 + 0.03), (y + 0.11, (r0 + r1) / 2 + 0.03), (y + 0.14, r1)], 9), tone=None if i % 2 == 0 else 1.5)
        y += 0.14
    # (the rope itself, never straight; a piece of the bell tied into each knot)
    R_ = C((1.3, 0.0), (1.55, 0.2), (1.9, 0.14), (2.16, -0.16), (2.5, -0.2), (2.76, 0.06), (3.04, 0.1), (3.2, 0.0), n=3)
    for a in range(3):
        d.add("rope", tube([(0.04 * math.cos(TAU * (i * 0.27 + a / 3)), p[0], p[1] + 0.04 * math.sin(TAU * (i * 0.27 + a / 3))) for i, p in enumerate(R_)], 0.042, 4))
    for i, (yy, z, s) in enumerate(((1.72, 0.2, 1), (2.33, -0.22, -1), (2.9, 0.12, 1))):
        d.add("rope", ico(0.115, 1).move(0, yy, z))
        d.add("rope", hoop(0.105, 0.05, 0.035, 9).rot("x", 60 * s).move(0, yy, z))
        o = Q([(-0.13, 0.05), (-0.2, 0.32), (-0.02, 0.26), (0.02, 0.56), (0.12, 0.3), (0.26, 0.36), (0.13, 0.05)], turn=0)
        o = [(yy + a_ * 0.95, z + s * b_ * 1.05) for a_, b_ in o]
        BL(d, o if area2(o) > 0 else o[::-1], 0.045, 0.05, g="blade")
        d.add("trim", tube([(0.046, yy - 0.1, z + s * 0.12), (0.046, yy + 0.02, z + s * 0.15), (0.046, yy + 0.11, z + s * 0.12)], 0.016, 3) + tube([(-0.046, yy - 0.1, z + s * 0.12), (-0.046, yy + 0.02, z + s * 0.15), (-0.046, yy + 0.11, z + s * 0.12)], 0.016, 3))
    # (the knot at the end is a blade now: a long splinter of the lip)
    d.add("rope", ico(0.15, 1).move(0, 3.22, 0))
    for t in (35, -35):
        d.add("rope", hoop(0.14, 0.06, 0.04, 9).rot("x", t).move(0, 3.22, 0))
    o = [(3.2, 0.1), (3.12, -0.12), (3.4, -0.36), (3.62, -0.22), (3.84, -0.34), (4.5, -0.02), (3.96, 0.1), (3.8, 0.26), (3.56, 0.14)]
    BL(d, o if area2(o) > 0 else o[::-1], 0.06, 0.09)
    crackz = [(3.34, -0.06), (3.54, 0.02), (3.7, -0.12), (3.9, -0.02), (4.1, -0.1)]
    LN(d, crackz, x=0.056, w=0.034)
    # (its loose end, still swinging)
    p = FL(d, "Tassel", (0, -0.52, 0), sway=(14, 0, 10), period=1.8)
    LA(d, "trim", [(-0.62, 0.05), (-0.57, 0.1), (-0.52, 0.09)], 8)
    d.add("rope", tube([(0, -0.6, 0), (0, -0.8, 0.06), (0, -1.02, 0.02)], [0.05, 0.045, 0.04], 5), pivot=p)
    d.add("wool", lathe([(-1.34, 0.12), (-1.3, 0.13), (-1.08, 0.06), (-1.0, 0.02)], 7).move(0, 0, 0.02), pivot=p)
    points(d, 1.3, 4.5)


@w("corrow_two_rims", "chakram", 5)
def _(d):  # the bell's lip broke in two clean rings: one for the hand, one that turns inside it and never touches
    cast(d)
    y, r = 1.08, 0.7
    ring = lambda r0, r1, a0, a1, n: A(y, 0, r1, a0, a1, n) + A(y, 0, r0, a1, a0, n)
    # (the outer one: open at the top, where its two ends pass each other)
    o = A(y, 0, r, 12, 345, 26) + [(y + r * 1.34, -0.02)] + A(y, 0, r * 0.76, 352, 20, 22)
    BL(d, o if area2(o) > 0 else o[::-1], 0.07, 0.08)
    d.add("cast", tube([(0.05, y + r * 0.83 * math.cos(b), r * 0.83 * math.sin(b)) for b in [math.radians(28 + 314 * i / 24) for i in range(25)]], 0.028, 4) + tube([(-0.05, y + r * 0.83 * math.cos(b), r * 0.83 * math.sin(b)) for b in [math.radians(28 + 314 * i / 24) for i in range(25)]], 0.028, 4))
    for a in (70, 125, 235, 290):  # (stumps of the loops it hung by, sharp now)
        b = math.radians(a)
        c = (y + r * math.cos(b), r * math.sin(b))
        SP(d, "trim", [(c[0] - 0.04 * math.cos(b), c[1] - 0.04 * math.sin(b)), (c[0] + 0.15 * math.cos(b + 0.25), c[1] + 0.15 * math.sin(b + 0.25)), (c[0] + 0.24 * math.cos(b + 0.75), c[1] + 0.24 * math.sin(b + 0.75))], 0.2, 0.1)
    # (the inner one, tipped, slowly turning)
    p = FL(d, "RingPivot", (0, y, 0), spin=(0, 38, 0), bob=0.0, period=4)
    q = hoop(r * 0.56, 0.13, 0.05, 24).rot("z", 90).rot("y", 24)
    d.add("blade", q.move(y=y), pivot=p, wear=wearing(5))
    d.add("glow", hoop(r * 0.565, 0.026, 0.066, 24).rot("z", 90).rot("y", 24).move(y=y), pivot=p)
    d.add("trim", (hoop(r * 0.5, 0.05, 0.035, 20).rot("z", 90).rot("y", 24)).move(y=y), pivot=p)
    d.add("glow", ico(0.075, 1).move(y=y), pivot=p)
    RIMGRIP(d, y - r * 0.88, r * 0.24)
    points(d, y, y + r)


@w("corrow_the_striker", "mace", 5)
def _(d):  # the hammer that struck the hours, in the last four pieces of what it struck
    cast(d)
    put_grip(d, 5, -0.52, 0.52, 0.09)
    LA(d, "cap", [(-0.68, 0.06), (-0.62, 0.14), (-0.54, 0.13), (-0.5, 0.09)], 8)
    d.add("trim", loops(-0.64, 0.12, 0.22, 4, -1, 0.028))
    d.add("wood", lathe([(0.5, 0.085), (1.7, 0.075)], 8))
    for y in (0.62, 1.0, 1.38):
        LA(d, "trim", [(y - 0.05, 0.09), (y, 0.125), (y + 0.05, 0.09)], 8)
    y = 1.5
    # (four pieces of the wall round it, standing open like a flower)
    P = [(y - 0.12, 0.09), (y - 0.02, 0.24), (y + 0.24, 0.42), (y + 0.56, 0.52), (y + 0.86, 0.6)]
    for i, J in enumerate(((0.0, 0.16, 0.38, 0.12, 0.02), (0.06, 0.32, 0.14, 0.24, 0.0), (0.0, 0.1, 0.3, 0.42, 0.06), (0.04, 0.26, 0.1, 0.02, -0.04))):
        d.add("cast", turned(P, 90 * i + 10, 90 * i + 80, 4, 0.05, J), wear=0.013)
        band(d, P, y + 0.2, 0.04, 90 * i + 10, 90 * i + 80, 4)
        band(d, P, y + 0.27, 0.03, 90 * i + 10, 90 * i + 80, 4)
        crack(d, P, [(y + 0.84, 90 * i + 40), (y + 0.68, 90 * i + 50), (y + 0.54, 90 * i + 38), (y + 0.42, 90 * i + 47)], 0.016, 0.01)
    # (and the ball, which moves a little in there, as it did)
    p = FL(d, "Core", (0, y + 0.1, 0), sway=(5, 0, 6), period=2.2)
    d.add("wood", lathe([(y - 0.05, 0.06), (y + 0.6, 0.05)], 6), pivot=p)
    d.add("blade", ico(0.34, 2).move(y=y + 0.78), pivot=p, wear={"to": "edge", "w": 0.01, "angle": 14, "least": 0.12, "most": 20})
    d.add("trim", hoop(0.345, 0.05, 0.02, 18).move(y=y + 0.78), pivot=p)
    d.add("blade", lathe([(y + 1.08, 0.12), (y + 1.2, 0.09), (y + 1.46, 0.004)], 7), pivot=p, wear=0.012)
    d.add("glow", hoop(0.355, 0.016, 0.018, 18).move(y=y + 0.78), pivot=p)
    points(d, y + 0.5, y + 1.4)
    d.point("StrikeFace", (0, y + 0.8, -0.4))


@w("corrow_quiet_bell", "bell", 5)
def _(d):  # the only whole one: small, pale and clean, its tongue wrapped in white cloth
    cast(d)
    d.col("white", (255, 248, 230)).col("cloth3", (252, 250, 244))
    d.soft |= {"cloth3", "white"}
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, 5, -0.36, 0.36, 0.08)
    LA(d, "cap", [(-0.5, 0.05), (-0.45, 0.12), (-0.38, 0.11), (-0.34, 0.08)], 8)
    d.add("trim", loops(-0.46, 0.1, 0.2, 4, -1, 0.026))
    y = 0.38
    P = [(y, 0.1), (y + 0.05, 0.22), (y + 0.16, 0.3), (y + 0.42, 0.345), (y + 0.62, 0.44), (y + 0.78, 0.6), (y + 0.86, 0.66)]
    n = 20
    # (its lip goes in eight soft waves)
    wave = [0.05 * (1 + math.cos(TAU * i / (n / 5))) for i in range(n)]
    d.add("white", turned(P, 0, 360, n, 0.04, wave), wear={"w": 0.012, "angle": 24, "most": 40, "least": 0.08})
    for yy, w_ in ((y + 0.22, 0.035), (y + 0.29, 0.035), (y + 0.66, 0.05)):
        band(d, P, yy, w_, n=n)
    # (round it, a wreath: small leaves in gold)
    for i in range(10):
        a = 36 * i
        lf = FP([(-0.09, 0.0), (0.0, 0.045), (0.11, 0.0), (0.0, -0.045)], 0.018, 0.012, 0.008).rot("x", 90 + (24 if i % 2 else -24))
        d.add("trim", lf.rot("z", -14).move(0.4, y + 0.46, 0).rot("y", a))
    d.add("glow", hoop(0.6, 0.02, 0.012, n).move(y=y + 0.76))
    d.add("glow", lathe([(y + 0.3, 0.02), (y + 0.34, 0.27), (y + 0.36, 0.02)], 10), tone=0.8)
    p = FL(d, "Core", (0, y + 0.3, 0), sway=(10, 0, 8), period=2.4)
    d.add("trim", lathe([(y + 0.3, 0.03), (y + 0.86, 0.03)], 5), pivot=p)
    d.add("cloth3", ico(0.17, 1).scale(1, 1.2, 1).move(y=y + 1.0), pivot=p)
    d.add("trim", hoop(0.135, 0.035, 0.03, 9).move(y=y + 0.87), pivot=p)
    d.add("cloth3", FP([(0.0, -0.02), (0.02, 0.04), (0.34, 0.12), (0.3, 0.04), (0.38, -0.02), (0.04, -0.06)], 0.012, 0.01, 0.01).move(y=y + 1.08), pivot=p)
    # (a ribbon at the crown)
    q = FL(d, "Tassel", (0, y - 0.02, 0.1), sway=(12, 0, 8), period=2.8)
    for s, L in ((1, 0.62), (-1, 0.46)):
        d.add("cloth3", FP(ST(C((y, 0.1), (y + 0.2, 0.3 * 1), (y + L, 0.42 + 0.1 * s), n=2), [0.05, 0.06, 0.07, 0.06, 0.05]), 0.012, 0.012, 0.01).move(x=0.05 * s), pivot=q)
    d.point("Core", (0, y + 0.6, 0)).point("Tip", (0, y + 0.95, 0))


# ════════════════════════════ ISAURA: rain that turned to glass ════════════════════════════
def glass(g, k=1.0):
    """glass that isn't see-through (nothing here can be): bright and deep bands down its faces, as light falls in it"""
    def f(c, n, t):
        s = math.sin(4.2 * c[1] + 5.0 * n[2] + 3.1 * n[0] + 2.0 * c[2])
        b = 1.0 if s > 0.35 else 0.86 if s > -0.45 else 0.7
        b *= k * (0.9 + 0.1 * n[1])
        return (min(1, b * (0.94 if b > 0.8 else 0.8)), min(1, b * (0.98 if b > 0.8 else 0.93)), min(1, b * 1.06))
    return g.paint(f)


def rain(d):
    d.col("clear", (224, 242, 255), "SmoothPlastic", 0.18).col("deep", (112, 160, 224), "SmoothPlastic", 0.12)


def drop(L, r, n=7):
    """a falling drop, its long tail up: from 0 to L"""
    return lathe([(0.0, 0.004), (r * 0.28, r * 0.7), (r * 0.9, r), (r * 1.7, r * 0.84), (L * 0.5, r * 0.4), (L * 0.78, r * 0.15), (L, 0.003)], n)


def hung(L, r, n=6):
    """a drop on its thread, from 0 down to -L"""
    return drop(r * 4.4, r, n).move(y=-L) + tube([(0, -L + r * 4.2, 0), (0.001, -L * 0.4, 0), (0, 0, 0)], 0.008, 3)


def splash(r, h, n=8, th=0.03, beads=True):
    """the crown a drop makes where it lands; -> (the crown, its beads)"""
    P = [(0.0, r * 0.62), (h * 0.35, r * 0.74), (h * 0.7, r * 0.96)]
    c = turned(P, 0, 360, n * 2, th, (0.0, h * 0.75), 1.0, 0.8)
    b = Geo()
    if beads:
        k = r * 0.96 + (r * 0.22) / (h * 0.35) * h * 0.75
        for i in range(n):
            b += ico(r * 0.115, 0).move(k * math.cos(TAU * (i + 0.5) / n), h * (1.72 if i % 2 else 1.6), k * math.sin(TAU * (i + 0.5) / n))
    return c, b


def lands(d, y, r, h, n=8, g="clear", pivot=None, flip=False, at=(0, 0), limb="R"):
    c, b = splash(r, h, n)
    if flip:
        c, b = c.rot("x", 180), b.rot("x", 180)
    d.add(g, glass(c).move(at[0], y, at[1]), limb, pivot)
    d.add("glow", b.move(at[0], y, at[1]), limb, pivot)


@w("isaura_long_rain", "spear", 5)
def _(d):  # one line of rain, and the four that were falling beside it
    rain(d)
    top = PO(d, 1.95, 2.2, 0.07)
    lands(d, top - 0.06, 0.3, 0.3, 8)
    # (drops running up the shaft, each a little longer than the last)
    for i, y in enumerate((1.0, 1.36, 1.76)):
        LA(d, "trim", [(y - 0.05, 0.075), (y, 0.115), (y + 0.05, 0.075)], 7)
        d.add("clear", glass(lathe([(y + 0.04, 0.08), (y + 0.1, 0.12), (y + 0.2, 0.07)], 7)))
    b = top + 0.12
    o = S((b - 0.1, 0.03), (b + 0.02, 0.15), (b + 0.2, 0.205), (b + 0.42, 0.18), (b + 0.8, 0.1), (b + 1.3, 0.05), (b + 2.05, 0.0))
    RB(d, o, [(b + 0.02, 0, 0.09), (b + 0.24, 0, 0.12), (b + 0.8, 0, 0.06), (b + 1.7, 0, 0.02)], g="blade")
    IN(d, S((b + 0.08, 0.0), (b + 0.22, 0.07), (b + 0.5, 0.045), (b + 1.1, 0.0)), x=0.085, g="glow", h=0.03)
    # (rain falls in lines, side by side, none of them level)
    p = FL(d, "Shards", (0, b, 0), bob=0.12, sway=(0, 6, 0), period=3.6)
    for x, y, z, L, r in ((0.05, b - 0.3, -0.36, 1.5, 0.075), (-0.05, b + 0.16, 0.34, 1.7, 0.08), (-0.2, b - 0.75, 0.2, 1.2, 0.06), (0.2, b - 0.95, -0.2, 1.1, 0.06)):
        d.add("clear", glass(drop(L, r, 6)).move(x, y, z), pivot=p)
        d.add("glow", ico(r * 0.62, 0).move(x + (0.03 if x > 0 else -0.03), y + r, z), pivot=p)
    # (where it touches the ground: rings going out)
    LA(d, "clear", [(-2.36, 0.003), (-2.06, 0.1), (-1.94, 0.06)], 7)
    q = FL(d, "RingPivot", (0, -1.9, 0), bob=0.05, period=2.6)
    d.add("trim", hoop(0.3, 0.02, 0.03, 20).move(y=-1.98) + hoop(0.5, 0.016, 0.022, 26).move(y=-2.02), pivot=q)
    points(d, b, b + 2.0)


@w("isaura_face_in_the_glass", "prism", 5)
def _(d):  # a pane out of the rain with somebody asleep in it. The somebody is never you
    rain(d)
    d.col("night", (54, 78, 140), "SmoothPlastic", 0.16).col("skin", (238, 246, 255))
    d.soft.add("skin")
    p = FL(d, "Core", (0, 0.1, 0), sway=(4, 0, 7), bob=0.05, period=4.2)
    F_ = lambda o, t=0.05, b=0.03, rim=0.02, holes=(): FP(o if area2(o) > 0 else o[::-1], t, b, rim, holes).rot("y", 90)
    # (the pane: a drop seen from its flat side, its tail up)
    pane = C((-0.6, 0.0), (-0.5, 0.3), (-0.14, 0.52), (0.28, 0.44), (0.66, 0.16), (1.16, 0.02), n=3)
    pane = pane + [(y, -z) for y, z in pane[::-1][1:-1]]
    d.add("night", F_(pane, 0.05, 0.08, 0.02), pivot=p)
    ring_ = [(y, z) for y, z in inset(pane if area2(pane) > 0 else pane[::-1], 0.06)]
    d.add("trim", F_(pane, 0.085, 0.02, 0.05, [ring_]), pivot=p, wear=0.01)
    both = lambda g: g + g.scale(1, 1, -1)
    # (light lying across it)
    for y0, w_ in ((0.52, 0.05), (0.4, 0.022)):
        d.add("clear", both(FP(ST([(y0 - 0.18, -0.34), (y0 + 0.14, 0.12)], [w_, w_ * 0.8]), 0.012, 0.01, 0.01).rot("y", 90).move(z=0.055)), pivot=p, tone=0.9)
    # (a sleeping face: eyes shut, almost smiling, one drop on its cheek)
    face = [(-0.36 + 0.31 * math.cos(b) + 0.27, 0.24 * math.sin(b) * (1.0 - 0.18 * (math.cos(b) < 0) * -math.cos(b))) for b in [TAU * i / 18 for i in range(18)]]
    d.add("skin", both(relief(face if area2(face) > 0 else face[::-1], [(-0.09, 0.0, 0.07)], [], rim=0.0, two=False).rot("y", -90).move(z=0.05)), pivot=p)
    eye = lambda s, z: [(s * (0.11 + 0.055 * math.cos(b)), -0.045 - 0.035 * math.sin(b), z) for b in [math.pi * i / 6 for i in range(7)]]
    for s in (1, -1):
        for sd in (1, -1):
            d.add("dark", tube(eye(s, sd * 0.112), 0.014, 3), pivot=p, tone=0.7)
    for sd in (1, -1):
        d.add("dark", tube([(-0.06, -0.205, sd * 0.1), (0.0, -0.222, sd * 0.108), (0.06, -0.205, sd * 0.1)], 0.011, 3), pivot=p, tone=0.9)
        d.add("glow", drop(0.16, 0.032, 5).move(0.12, -0.24, sd * 0.1), pivot=p)
    # (a crown of the rain that made it, and what still drips off it)
    for a, L in ((-58, 0.4), (-34, 0.56), (34, 0.56), (58, 0.4)):
        b = math.radians(a)
        d.add("clear", glass(drop(L, 0.05, 6)).move(y=0.5).rot("z", -a * 0.9).move(0.0, 0.0, 0.0), pivot=p)
    q = FL(d, "Tassel", (0, -0.4, 0), sway=(9, 0, 8), period=2.6)
    for i, (x, L) in enumerate(((-0.34, 0.34), (-0.17, 0.58), (0.0, 0.42), (0.17, 0.7), (0.34, 0.38))):
        y = -0.52 + 0.5 * x * x
        d.add("clear", glass(hung(L, 0.045)).move(x, y, 0), pivot=q)
    d.add("glow", ico(0.03, 0).move(0.17, -1.17, 0) + ico(0.03, 0).move(-0.17, -1.04, 0), pivot=q)
    d.point("Tip", (0, 1.2, 0))


@w("isaura_two_drops", "daggers", 5)
def _(d):  # each a drop held by its round end, the rest of it drawn out until it cuts
    rain(d)
    HI(d, 0.46, 0.074, pom=False)
    LA(d, "trim", [(-0.54, 0.05), (-0.5, 0.1), (-0.44, 0.08)], 7)
    d.add("clear", glass(drop(0.3, 0.09, 7).rot("x", 180).move(y=-0.5)))
    lands(d, 0.44, 0.27, 0.22, 7)
    b = 0.58
    hole = NG(12, 0.1, b + 0.32, 0)
    o = S((b, 0.05), (b + 0.08, 0.18), (b + 0.26, 0.26), (b + 0.46, 0.24), (b + 0.74, 0.14), (b + 1.06, 0.07), (b + 1.62, 0.0))
    BL(d, o, 0.06, 0.08, holes=[hole])
    d.add("trim", tube([(0.0, b + 0.32 + 0.105 * math.cos(a), 0.105 * math.sin(a)) for a in [TAU * i / 12 for i in range(12)]], 0.03, 5, closed=True))
    LN(d, [(b + 0.56, 0.0), (b + 1.3, 0.0)], x=0.05, w=0.035)
    p = FL(d, "Core", (0, b + 0.32, 0), bob=0.02, sway=(0, 20, 0), period=2.4)
    d.add("glow", drop(0.17, 0.042, 6).move(y=b + 0.25), pivot=p)
    for s in (1, -1):  # (two small ones that came down with it)
        q = FL(d, "Shift%d" % 1 if False else ("Shards" if s > 0 else "Weight"), (0, b + 0.2, 0), bob=0.07 + 0.02 * s, period=2.8 + 0.5 * s)
        d.add("clear", glass(drop(0.62, 0.05, 6)).move(0, b + (0.14 if s > 0 else -0.04), 0.36 * s), pivot=q)
    points(d, b + 0.3, b + 1.6)


@w("isaura_first_drop", "longbow", 5)
def _(d):  # two streams that part and meet again, and at the hand the one you hear
    rain(d)
    H, zs = 2.45, 0.62
    BOW(d, H - 0.12, zs, L=2.1)
    P = C((0.24, -0.02), (0.72, -0.34), (1.34, -0.3), (1.9, 0.12), (H, 0.6), n=3)
    LIMB(d, P, [0.2, 0.19, 0.17, 0.16, 0.13, 0.1, 0.05], 0.15, "blade")
    P2 = C((0.3, 0.06), (0.8, 0.12), (1.3, 0.04), (1.76, 0.02), n=2)
    BOTH(d, "clear", glass(tube([(0, *p) for p in P2], [0.055, 0.06, 0.055, 0.05, 0.045, 0.04, 0.035][:len(P2)], 5)))
    BOTH(d, "deep", FP(ST(P[1:-3], [0.02, 0.035, 0.03, 0.0]), 0.085, 0.01, 0.075))
    # (a drop over each tip, tail out)
    for s in (1, -1):
        g = glass(drop(0.62, 0.095, 7)).rot("x", 26).move(0, H - 0.06, 0.6)
        d.add("clear", g if s > 0 else g.scale(1, -1, 1))
        BOTH(d, "trim", hoop(0.075, 0.05, 0.03, 8).rot("x", 40).move(0, H - 0.04, 0.6)) if s > 0 else None
    # (the first drop, in front of the hand, just before it lands)
    d.add("trim", hoop(0.25, 0.05, 0.04, 20).rot("z", 90).move(0, 0.0, -0.36), wear=0.01)
    SP(d, "trim", [(0.22, -0.02), (0.3, -0.16), (0.24, -0.3)], 0.1, 0.09)
    SP(d, "trim", [(-0.22, -0.02), (-0.3, -0.16), (-0.24, -0.3)], 0.1, 0.09)
    p = FL(d, "Core", (0, 0, -0.36), bob=0.05, period=2.2)
    d.add("glow", drop(0.4, 0.11, 8).move(0, -0.14, -0.36), pivot=p)
    # (and the ones after it, off the upper limb)
    q = FL(d, "Tassel", (0, 1.2, -0.3), sway=(7, 0, 5), period=2.7)
    for y, z, L in ((0.86, -0.4, 0.42), (1.12, -0.42, 0.7), (1.4, -0.36, 0.5), (1.62, -0.22, 0.86), (1.86, 0.0, 0.62)):
        d.add("clear", glass(hung(L, 0.042)).move(0.0, y - 0.05, z), pivot=q)


@w("isaura_window_and_rain", "shieldspear", 5)
def _(d):  # a tall window with the weather still running down it, and one line of the weather for the other hand
    rain(d)
    # (the spear)
    top = PO(d, 1.6, 2.3, 0.072, off=1.4)
    lands(d, top - 0.06, 0.26, 0.24, 7)
    o = S((top, 0.04), (top + 0.12, 0.16), (top + 0.3, 0.2), (top + 0.6, 0.14), (top + 1.0, 0.06), (top + 1.6, 0.0))
    RB(d, o, [(top + 0.08, 0, 0.08), (top + 0.3, 0, 0.1), (top + 1.3, 0, 0.03)])
    LN(d, [(top + 0.4, 0.0), (top + 1.1, 0.0)], x=0.085, w=0.035)
    # (the window: a pointed arch, two lights and a round one, a sill)
    half = [(-1.12, 0.74), (0.3, 0.74), (0.66, 0.66), (1.02, 0.44), (1.32, 0.0)]
    H_ = half + [(y, -z) for y, z in half[::-1][1:]]
    H_ = H_ if area2(H_) > 0 else H_[::-1]
    d.add("clear", glass(relief(H_, [(y * 0.98, z * 0.96, 0.02) for y, z in H_], [(i, (i + 1) % len(H_)) for i in range(len(H_))], [], rim=0.02, two=False, cap=True).move(x=0.0)), "L")
    lights = []
    for s in (1, -1):
        c = [(-0.98, 0.07), (-0.98, 0.6), (0.2, 0.6), (0.44, 0.5), (0.6, 0.33), (0.44, 0.17), (0.2, 0.07)]
        c = [(y, z * s) for y, z in c]
        lights.append(c if area2(c) > 0 else c[::-1])
    eye = NG(14, 0.2, 0.84, 0.0, 12)
    eye = eye if area2(eye) > 0 else eye[::-1]
    d.add("trim", plate(H_, 0.03, 0.15, 0.1, [*lights, eye], two=False, cap=True), "L", wear=0.012)
    # (each pane its own bit of sky, running)
    def pane(o, dy):
        def f(c, n, t):
            s = math.sin(3.6 * (c[1] + dy) + 5.5 * c[2])
            b = 1.0 if s > 0.2 else 0.88
            return (b * 0.72, b * 0.86, b)
        return relief(o, [((y - sum(p[0] for p in o) / len(o)) * 0.55 + sum(p[0] for p in o) / len(o), (z - sum(p[1] for p in o) / len(o)) * 0.5 + sum(p[1] for p in o) / len(o), 0.03) for y, z in o], [(i, (i + 1) % len(o)) for i in range(len(o))], [], rim=0.0, two=False).paint(f)
    for o, dy in ((lights[0], 0.0), (lights[1], 0.9), (eye, 0.4)):
        d.add("clear", pane(o, dy).move(x=0.05), "L")
    for y in (-0.56, -0.1):  # (its bars)
        d.add("trim", box(0.1, 0.05, 1.2).move(0.08, y, 0), "L")
    for s in (1, -1):
        d.add("trim", box(0.09, 1.3, 0.045).move(0.08, -0.36, 0.335 * s), "L")
    d.add("trim", box(0.3, 0.12, 1.74, 0.03).move(0.05, -1.14, 0), "L", wear=0.012)
    d.add("dark", box(0.24, 0.09, 1.5, 0.02).move(0.03, -1.24, 0), "L", tone=0.9)
    SF(d, "trim", [(1.22, -0.1), (1.42, 0.0), (1.22, 0.1), (1.1, 0.0)][::1] if area2([(1.22, -0.1), (1.42, 0.0), (1.22, 0.1), (1.1, 0.0)]) > 0 else [(1.22, 0.1), (1.42, 0.0), (1.22, -0.1), (1.1, 0.0)], 0.1, 0.08, 0.02, 0.03)
    # (drops on their way down the glass)
    p = FL(d, "Shards", (0.14, 0, 0), "L", bob=0.07, period=4.5)
    for y, z, L in ((0.02, -0.2, 0.4), (-0.42, 0.44, 0.5), (-0.7, -0.46, 0.3), (0.12, 0.24, 0.3), (-0.86, 0.2, 0.34)):
        d.add("glow", drop(L, 0.036, 5).move(0.1, y, z), "L", p)
    q = FL(d, "Tassel", (0.05, -1.24, 0), "L", sway=(5, 0, 6), period=2.6)
    for z, L in ((-0.66, 0.34), (-0.36, 0.2), (-0.05, 0.46), (0.3, 0.26), (0.62, 0.4)):
        d.add("clear", glass(hung(L, 0.04)).move(0.05, -1.24, z), "L", q)
    shield_back(d, 5, 1.2)
    d.point("ShieldFace", (0.3, 0, 0), "L")
    points(d, top + 0.2, top + 1.6)


@w("isaura_dry_under_glass", "parasol", 5)
def _(d):  # open, all of glass: rings where the rain lands on it, a drop at every rib, a small light where it's dry
    rain(d)
    HI(d, 0.52, 0.074, pom=False)
    d.add("trim", tube([(0, -0.5, 0), (0, -0.68, 0), (0, -0.86, -0.06), (0, -0.92, -0.2), (0, -0.82, -0.32), (0, -0.7, -0.33)], [0.07, 0.062, 0.058, 0.054, 0.05, 0.03], 6), wear=0.01)
    d.add("wood", lathe([(0.5, 0.045), (2.7, 0.038)], 6))
    y = 2.72
    P = [(y, 0.03), (y - 0.05, 0.3), (y - 0.2, 0.58), (y - 0.44, 0.8), (y - 0.72, 0.92)]
    n = 16
    wave = [0.0 if i % 2 else 0.12 for i in range(n)]
    d.add("clear", glass(turned(P, 0, 360, n, 0.03, wave, 1.0, 0.8)))
    for i in range(8):
        a = 360 * i / 8
        Q_ = [at_(P, yy, a, 0.012) for yy in (y - 0.02, y - 0.06, y - 0.2, y - 0.44, y - 0.72, y - 0.84)]
        Q_[-1] = (Q_[-2][0] * 1.045, y - 0.86, Q_[-2][2] * 1.045)
        d.add("trim", tube(Q_, 0.02, 3))
        d.add("trim", tube([(0.05 * math.cos(math.radians(a)), y - 0.86, 0.05 * math.sin(math.radians(a))), at_(P, y - 0.44, a, -0.04)], 0.014, 3)) if i % 2 == 0 else None
    # (rings on it, where drops have only just landed)
    for a, yy, k in ((40, y - 0.13, 1.0), (165, y - 0.3, 0.8), (285, y - 0.2, 0.9)):
        c = np.array(at_(P, yy, a, 0.03))
        ti = 34 if yy > y - 0.25 else 50
        for r in (0.09, 0.17):
            d.add("glow", hoop(r * k, 0.014, 0.016, 12).rot("z", -ti).rot("y", -a).move(*c))
    LA(d, "trim", [(y - 0.02, 0.05), (y + 0.03, 0.09), (y + 0.08, 0.05)], 7)
    d.add("clear", glass(drop(0.52, 0.075, 7)).move(y=y + 0.06))
    LA(d, "trim", [(y - 0.92, 0.045), (y - 0.86, 0.09), (y - 0.8, 0.05)], 7)
    # (at every rib a drop that never lets go)
    p = FL(d, "Tassel", (0, y - 0.86, 0), sway=(4, 0, 4), period=2.4)
    for i in range(8):
        a = math.radians(45 * i)
        d.add("clear", glass(hung(0.2 + 0.1 * (i % 2), 0.04, 5)).move(0.95 * math.cos(a), y - 0.86, 0.95 * math.sin(a)), pivot=p)
    # (and a warm little light under it)
    d.col("lamp", (255, 226, 170), "Neon")
    q = FL(d, "Lamp", (0, y - 0.3, 0.3), sway=(9, 0, 7), period=2.9)
    d.add("trim", tube([(0, y - 0.24, 0.3), (0, y - 0.62, 0.3)], 0.01, 3) + hoop(0.075, 0.03, 0.02, 8).move(0, y - 0.62, 0.3), pivot=q)
    d.add("lamp", lathe([(-0.12, 0.02), (-0.05, 0.085), (0.04, 0.08), (0.1, 0.03)], 7).move(0, y - 0.74, 0.3), pivot=q)
    points(d, y - 0.7, y + 0.5)

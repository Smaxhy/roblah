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
    d.point("Core", (0, 0, 0)).point("Tip", (0, 0.4, 0)).point("Focus@L", (0, 0, 0), "L")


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
    y, r = 0.64, 0.7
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
    d.col("night", (96, 142, 216), "SmoothPlastic", 0.1).col("skin", (238, 246, 255))
    d.soft |= {"skin", "night"}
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
    d.add("skin", both(relief(face if area2(face) > 0 else face[::-1], [(-0.09, 0.0, 0.07)], [], rim=0.0, two=False).rot("y", -90).paint(lambda c, n, t: (1.0, 1.0, 1.0) if c[1] > -0.16 else (0.93, 0.95, 1.0)).move(z=0.05)), pivot=p)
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


# ════════════════════════════ MARROWEN: the red harvest ════════════════════════════
def field(d):
    d.col("grain", (222, 66, 64)).col("straw", (232, 194, 124)).col("stem", (166, 84, 64))
    d.soft |= {"straw"}


def ear(L=0.6, w=0.13, n=6, rows=4, awn=0.3):
    """an ear of grain, standing: -> (its kernels, its awns)"""
    k, a = Geo(), Geo()
    for i in range(n):
        u = i / (n - 1)
        s = math.sin(math.pi * (0.22 + 0.66 * u)) ** 0.8
        for j in range(rows):
            g = gem(w * 0.62 * s + 0.012, L / n * 1.75, w * 0.5 * s + 0.01, 4, low=0.36).rot("z", -20).move(w * 0.42 * s, L * (0.1 + 0.8 * u), 0).rot("y", 360 * j / rows + (45 if i % 2 else 0))
            k += g
    k += gem(w * 0.4, L * 0.28, w * 0.4, 4, low=0.3).move(y=L * 0.98)
    if awn:
        for j in range(5):
            t = 360 * j / 5
            a += tube([(0.0, L * 0.86, 0), (w * 0.5, L * 0.86 + awn * 0.55, 0), (w * 0.72, L * 0.86 + awn, 0)], [0.008, 0.007, 0.002], 3).rot("y", t)
    return k, a


def grain(d, at, L=0.6, w=0.13, lean=0, n=6, pivot=None, stem=0.0, limb="R", spin=0, awn=0.3, rows=4, out=0):
    """an ear where it grows; lean: to the left (degrees toward -Z); out: away from the middle (toward +X)"""
    k, a = ear(L, w, n, rows, awn)
    T_ = lambda g: g.rot("y", spin).rot("z", -out).rot("x", -lean).move(*at)
    d.add("grain", T_(k), limb, pivot)
    if awn:
        d.add("straw", T_(a), limb, pivot)
    if stem:
        d.add("stem", T_(tube([(0, -stem, 0), (0.004, -stem * 0.5, 0.012), (0, L * 0.12, 0)], 0.017, 4)), limb, pivot)


def tied(d, y, r, z=0.0, bow=True, limb="R", pivot=None, g="straw"):
    """straw cord, three times round and knotted"""
    for i, t in enumerate((7, -6, 4)):
        d.add(g, hoop(r, 0.045, 0.035, 9).rot("x", t).move(0, y + 0.05 * (i - 1), z), limb, pivot)
    if bow:
        for s in (1, -1):
            d.add(g, tube([(0.0, y, z + r), (0.02, y + 0.1, z + r + 0.07 * 1.4), (0.0, y + 0.03, z + r + 0.16)] if s > 0 else [(0.0, y, z + r), (0.01, y - 0.12, z + r + 0.06), (0.0, y - 0.26, z + r + 0.04)], 0.02, 4), limb, pivot)


@w("marrowen_the_last_row", "scythe", 5)
def _(d):  # one row of the red field still stands along its back, leaning left, as it always did
    field(d)
    top = PO(d, 1.85, 2.75, 0.085, off=1.2)
    y = top - 0.02
    back = C((y + 0.34, 0.2), (y + 0.42, -0.4), (y + 0.3, -1.05), (y - 0.08, -1.66), (y - 0.7, -2.12), n=3)
    belly = C((y - 0.7, -2.12), (y - 0.3, -1.52), (y - 0.08, -0.98), (y - 0.1, -0.44), (y - 0.26, 0.02), n=3)[1:]
    o = back + belly + [(y - 0.12, 0.2)]
    BL(d, o if area2(o) > 0 else o[::-1], 0.062, 0.12)
    LN(d, [(a - 0.12, b) for a, b in back[1:-3]], x=0.062, w=0.03, g="straw")
    LN(d, [(a + 0.035, b) for a, b in belly[1:-2]], x=0.036, w=0.018)
    tied(d, y - 0.08, 0.14)
    tied(d, y + 0.2, 0.13, bow=False)
    LA(d, "trim", [(y - 0.36, 0.09), (y - 0.3, 0.15), (y - 0.22, 0.12)], 8)
    # (the row)
    for i in range(6):
        nm = FL(d, ("Tassel", "Shards", "Weight")[i // 2], (0, y + 0.3, -0.35 - 0.5 * (i // 2)), sway=(5, 0, 2), period=2.3 + 0.35 * (i // 2)) if i % 2 == 0 else ("Tassel", "Shards", "Weight")[i // 2]
        b = back[1 + i * 2] if 1 + i * 2 < len(back) else back[-2]
        L = (0.66, 0.78, 0.8, 0.72, 0.6, 0.46)[i]
        grain(d, (0.0, b[0] + 0.12, b[1]), L, 0.16, 22 + 7 * i, 5, nm, 0.16, awn=0.26)
    # (a shock of it, cut and tied, at the foot)
    for k in range(3):
        grain(d, (0.05 * math.cos(2.1 * k), -1.98, 0.05 * math.sin(2.1 * k)), -0.4 if False else 0.34, 0.1, 0, 4, spin=120 * k, out=162, awn=0.16)
    tied(d, -1.86, 0.1, bow=False)
    d.info["oneEdge"] = True
    points(d, y, y - 0.7, 0, -2.1)


@w("marrowen_reapers_almanac", "tome", 5)
def _(d):  # open at today: the field stands up out of the page, under a moon that is a sickle
    field(d)
    open_book(d, 0.9, 1.12, 0.08, gl=False, cover="blade")
    d.info["carry"] = "beltR"
    LA(d, "trim", [(-0.64, 0.03), (-0.57, 0.08), (-0.52, 0.055), (0.52, 0.055), (0.57, 0.08), (0.64, 0.03)], 8, at=(0.05, 0, 0))
    side = lambda s: (lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.04))
    for s in (1, -1):
        t = side(s)
        for y in (0.46, -0.46):
            d.add("trim", t(FP([(y - 0.11, 0.7), (y + 0.11, 0.7), (y + 0.11, 0.93), (y - 0.11, 0.93)], 0.05, 0.02, 0.035)), wear=0.011)
        # (on the cover: one ear, in gold)
        k, a = ear(0.62, 0.13, 6, 2, 0.24)
        d.add("trim", t((k + a).rot("y", 90).scale(0.6, 1, 1).move(0.05, -0.36, 0.46)), tone=0.95)
        # (the days, down the page; and what the moon does)
        if s > 0:
            for i in range(5):
                d.add("dark", t(box(0.012, 0.024, 0.42 if i % 2 == 0 else 0.3).move(-0.262, 0.12 - 0.13 * i, 0.46 if i % 2 == 0 else 0.4)), tone=0.8)
            for i in range(4):
                o = [NG(9, 0.055, 0.34, 0.26 + 0.135 * i), ST(A(0.34, 0.26 + 0.135 * i, 0.045, 200, -20, 6), [0.0, 0.02, 0.028, 0.02, 0.0])][i % 2]
                d.add("grain", t(FP(o if area2(o) > 0 else o[::-1], 0.01, 0.01, 0.008).move(x=-0.262)))
    # (the field: three rows, standing off the page)
    p = FL(d, "Shards", (-0.18, -0.1, -0.4), sway=(0, 5, 5), period=2.8)
    q = side(-1)
    for r in range(3):
        for c in range(3):
            k, a = ear(0.34 + 0.05 * c, 0.11, 4, 3, 0.14)
            g = lambda e: q(e.rot("z", 62).move(-0.12, -0.36 + 0.3 * r, 0.24 + 0.24 * c))
            d.add("grain", g(k), pivot=p)
            d.add("straw", g(a), pivot=p)
            d.add("stem", g(tube([(0, -0.03, 0), (0, 0.06, 0)], 0.016, 3)), pivot=p)
    # (the moon over it, and the ears that grew past the top of the page)
    m = FL(d, "Halo", (-0.1, 0.86, 0.1), sway=(6, 0, 4), bob=0.04, period=3.8)
    o = ST(A(0.94, 0.16, 0.36, -150, 78, 14), [0.0, 0.06, 0.09, 0.1, 0.1, 0.09, 0.06, 0.0])
    d.add("blade", FP(o if area2(o) > 0 else o[::-1], 0.05, 0.05, 0.008).move(x=-0.12), pivot=m, wear=wearing(5))
    d.add("glow", tube([(-0.12, 0.94 + 0.27 * math.cos(b), 0.16 + 0.27 * math.sin(b)) for b in [math.radians(-120 + 170 * i / 12) for i in range(13)]], 0.014, 3), pivot=m)
    for z, L, le in ((-0.62, 0.42, 26), (-0.4, 0.56, 20), (-0.16, 0.46, 14)):
        grain(d, (-0.08, 0.62, z), L, 0.13, le, 5, None, 0.16, awn=0.2)
    # (straw ribbons to keep the page)
    w_ = FL(d, "Tassel", (0, -0.56, 0.05), sway=(10, 0, 8), period=2.2)
    for z, L in ((0.02, 0.5), (0.14, 0.36)):
        d.add("straw", FP(ST([(-0.52, z * 0.5), (-0.52 - L * 0.5, z), (-0.52 - L, z + 0.06)], [0.03, 0.035, 0.03]), 0.012, 0.01, 0.01).move(x=-0.05), pivot=w_)
    d.point("Core", (-0.2, 0, 0)).point("Tip", (-0.1, 1.3, 0.1))


@w("marrowen_left_then_right", "sickles", 5)
def _(d):  # two moons for cutting: the left one a thin one, the right one nearly full of teeth
    field(d)
    d.both = False
    for limb, r, a0, a1, wd, nm in (("R", 0.66, -52, 196, 0.2, ""), ("L", 0.56, -30, 236, 0.13, "L")):
        G = 0.52
        d.add("grip", grip(2 * G, 0.078, 6, 9), limb)
        d.add("cap", lathe([(-G - 0.1, 0.06), (-G - 0.05, 0.12), (-G + 0.02, 0.1)], 8), limb)
        for i in range(3):
            d.add("straw", hoop(0.105, 0.045, 0.034, 9).rot("x", (6, -5, 4)[i]).move(y=G + 0.02 + 0.05 * i), limb)
        d.add("trim", lathe([(G + 0.12, 0.08), (G + 0.2, 0.13), (G + 0.3, 0.07)], 8), limb, wear=0.011)
        y = G + 0.16
        cy, cz = y + 0.64 * r + 0.06, -0.77 * r + 0.05
        o = crescent_blade(cy, cz, r, wd, a0, a1)
        d.add("blade", plate(o, 0.05, 0.055, 0.007), limb, wear=wearing(5))
        d.add("glow", on_face(relief(crescent_blade(cy, cz, r * 0.9, 0.028, a0 + 30, a1 - 18), [], [], rim=0.006, two=False), 0.05), limb)
        # (grain along its back; on the thin one, only where it begins)
        for i in range(7 if limb == "R" else 3):
            a = math.radians((16 + 24 * i) if limb == "R" else (6 + 27 * i))
            c = (cy + r * 1.02 * math.cos(a) if False else cy + r * math.sin(a), cz + r * math.cos(a))
            t = math.degrees(math.atan2(math.cos(a), math.sin(a)))
            s = 1.0 - 0.07 * i
            d.add("grain", (gem(0.1 * s, 0.3 * s, 0.13 * s, 4, low=0.35).move(y=0.07 * s)).rot("x", t - 34).move(0, *c), limb)
        # (what is left of a stalk, hanging)
        q = FL(d, "Tassel" + nm, (0, -G - 0.06, 0), limb, sway=(14, 0, 9), period=2.0 if limb == "R" else 2.3)
        k, a_ = ear(0.32, 0.12, 4, 4, 0.16)
        T_ = lambda e: e.rot("x", 176).move(0, -G - 0.3, 0.05)
        d.add("grain", T_(k), limb, q)
        d.add("straw", T_(a_) + tube([(0, -G - 0.06, 0), (0, -G - 0.2, 0.05), (0, -G - 0.34, 0.05)], 0.018, 4), limb, q)
        if limb == "R":
            points(d, y + 0.1, cy + r, cz - r, cz)
    d.info["oneEdge"] = True


@w("marrowen_planting_stakes", "javelin", 5)
def _(d):  # a stake to mark a row with; the seed is in the point, and it has started already
    field(d)
    r = 0.06
    d.add("wood", lathe([(-1.7, 0.03), (-1.4, r), (1.7, r)], 6))
    d.add("grip", grip(1.0, r * 1.3, 5, 8, y0=-0.5))
    for y in (-0.56, 0.56):
        LA(d, "trim", [(y - 0.05, r * 1.2), (y, r * 1.9), (y + 0.05, r * 1.2)], 7)
    # (the point: a long twisted stake, four sides, cut to a needle)
    R_ = []
    for i in range(9):
        u = i / 8
        rr = (0.16, 0.2, 0.185, 0.165, 0.14, 0.11, 0.08, 0.045, 0.004)[i]
        R_.append([[rr * math.cos(TAU * k / 4 + u * 2.2), 2.08 + 1.05 * u, rr * math.sin(TAU * k / 4 + u * 2.2)] for k in range(4)])
    d.add("blade", loft(R_), wear=wearing(5))
    # (the seed, in a cage of its own husk)
    p = FL(d, "Core", (0, 1.86, 0), bob=0.02, spin=(0, 30, 0), period=2.6)
    d.add("glow", gem(0.17, 0.34, 0.17, 6, low=0.4).move(y=1.86), pivot=p)
    P, _g = petal([(0.05, 1.6), (0.2, 1.8), (0.09, 2.14)], [0.06, 0.2, 0.05], cup=0.35, thick=0.02)
    d.add("trim", round__(P, 4), wear=0.01)
    # (two leaves already out)
    for s in (1, -1):
        L_ = C((1.5, 0.03), (1.62, 0.26), (1.98, 0.5), (2.4, 0.52), n=2)
        o = ST([(a, b * s) for a, b in L_], [0.02, 0.09, 0.15, 0.17, 0.14, 0.08, 0.0])
        BL(d, o if area2(o) > 0 else o[::-1], 0.035, 0.05, g="grain")
        LN(d, [(a, b * s) for a, b in L_[1:-1]], x=0.034, w=0.014, g="straw")
    tied(d, 1.5, 0.095)
    # (its feathers: three ears)
    for k in range(3):
        grain(d, (0.05 * math.cos(TAU * k / 3), -1.5, 0.05 * math.sin(TAU * k / 3)), 0.46, 0.12, 0, 5, spin=0, awn=0.0) if False else None
        g, a = ear(0.5, 0.12, 5, 4, 0.2)
        T_ = lambda e: e.rot("x", 180).rot("z", 24).move(0.05, -1.36, 0).rot("y", 120 * k)
        d.add("grain", T_(g))
        d.add("straw", T_(a))
    tied(d, -1.32, 0.09, bow=False)
    points(d, 2.1, 3.12)


@w("marrowen_scarecrows_arm", "glaive", 5)
def _(d):  # its coat sleeve still on, straw at the cuff, and in place of the hand what it kept the crows off with
    field(d)
    d.col("coat", (150, 46, 52)).col("patch", (92, 104, 136))
    d.soft |= {"coat", "patch"}
    top = PO(d, 1.85, 2.1, 0.082)
    y = top - 0.62
    # (the sleeve, torn at the shoulder and the cuff)
    P = [(y, 0.15), (y + 0.24, 0.21), (y + 0.5, 0.2), (y + 0.74, 0.24), (y + 0.92, 0.3)]
    d.add("coat", turned(P, 0, 360, 12, 0.035, (0.0, 0.1, 0.03, 0.14, -0.02, 0.07), 0.9, 0.55))
    d.add("coat", turned([(y + 0.3, 0.2), (y + 0.02, 0.25), (y - 0.16, 0.31)], 0, 360, 12, 0.03, (0.02, 0.2, 0.0, 0.12, 0.05, 0.26), 0.9, 0.55), tone=0.86)
    d.add("patch", FP([(y + 0.36, -0.1), (y + 0.4, 0.09), (y + 0.6, 0.07), (y + 0.57, -0.11)], 0.012, 0.01, 0.01).move(x=0.2) + FP([(y + 0.36, -0.1), (y + 0.4, 0.09), (y + 0.6, 0.07), (y + 0.57, -0.11)], 0.012, 0.01, 0.01).move(x=-0.2))
    for i in range(3):
        d.add("trim", ico(0.035, 0).move(0, y + 0.72 - 0.12 * i, -0.25 + 0.015 * i))
    tied(d, y + 0.84, 0.27)
    # (straw for a hand)
    rng = random.Random(8)
    for i in range(16):
        a, o_ = TAU * i / 16, 0.16 + 0.1 * rng.random()
        L = 0.42 + 0.3 * rng.random()
        d.add("straw", tube([(0.1 * math.cos(a), y + 0.8, 0.1 * math.sin(a)), ((0.12 + o_ * 0.5) * math.cos(a), y + 0.8 + L * 0.6, (0.12 + o_ * 0.5) * math.sin(a)), ((0.12 + o_ * 1.5) * math.cos(a + 0.2), y + 0.8 + L, (0.12 + o_ * 1.5) * math.sin(a + 0.2))], [0.022, 0.02, 0.006], 3), tone=0.86 + 0.14 * (i % 2))
    b = y + 0.86
    back = C((b, 0.1), (b + 0.5, 0.2), (b + 1.1, 0.12), (b + 1.66, -0.24), (b + 2.0, -0.7), n=3)
    belly = C((b + 2.0, -0.7), (b + 1.46, -0.6), (b + 0.96, -0.52), (b + 0.5, -0.34), (b, -0.1), n=3)[1:]
    o = back + belly
    # (three bites out of its back, where birds sat)
    BL(d, o if area2(o) > 0 else o[::-1], 0.062, 0.12)
    LN(d, [(p[0], p[1] - 0.1) for p in back[1:-3]], x=0.06, w=0.028, g="straw")
    LN(d, [(p[0] + 0.02, p[1] + 0.06) for p in belly[2:-2]], x=0.045, w=0.02)
    # (the arm's other half: the crosspiece, a rag and a tin lid on it, to turn in the wind)
    yy = y - 0.36
    d.add("wood", lathe([(-0.62, 0.05), (0.62, 0.05)], 6).rot("x", 90).move(y=yy))
    tied(d, yy, 0.12, bow=False)
    p = FL(d, "Tassel", (0, yy, 0.5), sway=(8, 0, 12), period=2.2)
    rag = [(yy - 0.02, 0.36), (yy - 0.02, 0.6), (yy - 0.44, 0.66), (yy - 0.34, 0.54), (yy - 0.62, 0.5), (yy - 0.4, 0.42), (yy - 0.5, 0.34)]
    d.add("coat", FP(rag if area2(rag) > 0 else rag[::-1], 0.014, 0.012, 0.012), pivot=p)
    q = FL(d, "Weight", (0, yy, -0.52), spin=(0, 60, 0), sway=(0, 0, 10), period=1.9)
    d.add("straw", tube([(0, yy, -0.52), (0, yy - 0.24, -0.52)], 0.01, 3), pivot=q)
    d.add("trim", FP(NG(10, 0.13, yy - 0.36, -0.52), 0.02, 0.02, 0.012), pivot=q, wear=0.01)
    d.add("glow", FP(NG(6, 0.04, yy - 0.36, -0.52), 0.028, 0.01, 0.02), pivot=q)
    points(d, b + 0.3, b + 2.0, -0.4, -0.7)


@w("marrowen_one_white_flower", "lotus", 5)
def _(d):  # one white flower; the red grain leans away from it on every side, as if somebody had walked round it
    field(d)
    d.info["worn"] = 30
    d.col("white", (255, 252, 248)).col("blush", (255, 226, 218)).col("gold", (250, 206, 110))
    d.soft |= {"white", "blush"}
    top = PO(d, 1.85, 2.2, 0.08, off=0.85)
    LA(d, "trim", [(top - 0.24, 0.09), (top - 0.12, 0.17), (top + 0.02, 0.13), (top + 0.1, 0.2)], 9)
    tied(d, top - 0.36, 0.11)
    # (the field round it)
    p = FL(d, "Shards", (0, top - 0.1, 0), sway=(3, 0, 3), period=3.2)
    for i in range(9):
        k, a = ear(0.44 + 0.08 * (i % 2), 0.13, 5, 3, 0.18)
        T_ = lambda e: e.rot("z", -54 - 12 * (i % 2)).move(0.28, top + 0.04 - 0.1 * (i % 2), 0).rot("y", 40 * i)
        d.add("grain", T_(k), pivot=p)
        d.add("straw", T_(a), pivot=p)
        d.add("stem", tube([(0.06, top - 0.16, 0), (0.2, top - 0.06, 0), (0.32, top + 0.06 - 0.1 * (i % 2), 0)], 0.018, 3).rot("y", 40 * i), pivot=p)
    # (the flower: broad, quiet petals; it is open all the way)
    y = top + 0.12
    for n, r, h, w_, st, g in ((7, 0.86, 0.5, 0.52, 0, "white"), (7, 0.62, 0.72, 0.46, 26, "white"), (5, 0.32, 0.74, 0.34, 10, "blush")):
        P, _g = petal([(0.05, y), (r * 0.4, y + h * 0.16), (r * 0.78, y + h * 0.5), (r * 0.98, y + h * 0.86), (r, y + h)], [0.1, w_ * 0.72, w_, w_ * 0.72, w_ * 0.12], cup=0.2, thick=0.02)
        d.add(g, round__(P, n, st))
    q = FL(d, "Core", (0, y + 0.3, 0), bob=0.03, spin=(0, 16, 0), period=3.4)
    d.add("gold", lathe([(y + 0.04, 0.05), (y + 0.2, 0.12), (y + 0.26, 0.1), (y + 0.28, 0.01)], 9), pivot=q)
    for i in range(9):
        d.add("gold", tube([(0.08, y + 0.2, 0), (0.13, y + 0.36, 0)], 0.01, 3).rot("y", 40 * i) + ico(0.026, 0).move(0.135, y + 0.39, 0).rot("y", 40 * i), pivot=q)
    d.col("light", (255, 240, 200), "Neon")
    d.add("light", ico(0.075, 1).move(y=y + 0.46), pivot=q)
    # (one petal that never finishes falling)
    f = FL(d, "Weight", (0, y - 0.2, 0), spin=(0, -26, 0), bob=0.22, period=6.0)
    P, _g = petal([(0.0, -0.13), (0.03, 0.0), (0.0, 0.15)], [0.04, 0.17, 0.02], cup=0.3, thick=0.014)
    d.add("white", P.rot("z", 64).move(0.72, y - 0.24, 0), pivot=f)
    d.point("Star", (0, y + 0.46, 0)).point("Tip", (0, y + 0.9, 0))


# ════════════════════════════ SAVERNE: the low water ════════════════════════════
def sea(d):
    d.col("rope", (212, 188, 146)).col("shell", (226, 220, 200)).col("deep", (34, 84, 104), "SmoothPlastic", 0.08).col("air", (206, 248, 244), "SmoothPlastic", 0.12)
    d.soft |= {"rope", "air"}


def wound(d, y0, y1, r, limb="R", pivot=None, n=None):
    """rope wound tight round a pole"""
    n = n or max(2, int(round((y1 - y0) / 0.062)))
    for i in range(n):
        d.add("rope", hoop(r, 0.06, 0.05, 8).rot("x", 6 if i % 2 else 2).move(y=y0 + (y1 - y0) * (i + 0.5) / n), limb, pivot, tone=0.88 + 0.12 * (i % 2))


def barnacles(d, *at, limb="R", pivot=None):
    """(x, y, z, size, which way they look: (x, y, z))"""
    for x, y, z, k, way in at:
        v = np.array(way, float) / np.linalg.norm(way)
        q = lathe([(0.0, k), (k * 0.9, k * 0.56)], 6)
        h = lathe([(k * 0.88, k * 0.4), (k * 0.94, k * 0.36)], 6)
        ax = math.degrees(math.atan2(math.hypot(v[0], v[2]), v[1]))
        ay = math.degrees(math.atan2(-v[2], v[0]))
        T_ = lambda g: g.rot("z", -ax).rot("y", ay).move(x, y, z)
        d.add("shell", T_(q), limb, pivot)
        d.add("dark", T_(h), limb, pivot, tone=0.6)


def air(d, *at, name="Shards", limb="R", bob=0.13, period=3.0, at0=(0, 0, 0)):
    """bubbles going up"""
    p = FL(d, name, at0, limb, bob=bob, sway=(3, 0, 3), period=period)
    for i, (x, y, z, r) in enumerate(at):
        d.add("air", ico(r, 1 if r > 0.06 else 0).paint(lambda c, n, t: 1.0 if n[1] > 0.45 or (n[0] * 0.6 + n[1] * 0.5 + n[2] * 0.3) > 0.62 else 0.78), limb, p)
        g = d.groups[(limb, "air", p)]
        m = len(ico(r, 1 if r > 0.06 else 0).v)
        for v in g.v[-m:]:
            v[0] += x
            v[1] += y
            v[2] += z
    return p


def arms(cy, r, hw, fl, a=74, n=10, up=1):
    """an anchor's arms and flukes as outlines, its crown at the bottom (up=1): (y, z)"""
    arc = A(cy, 0, r, 180 - a, 180 + a, n, rz=r)
    o = [ST(arc, [hw * 0.62, hw * 0.9, hw * 1.25, hw * 0.9, hw * 0.62])]
    for s in (1, -1):
        b = math.radians(180 - s * a)
        c = np.array([cy + r * math.cos(b), r * math.sin(b)])
        t = np.array([math.sin(b), -math.cos(b)]) * s  # (along the arm, onward)
        t = t if t[0] > 0 else -t
        nn = np.array([-t[1], t[0]])
        k = [c + t * fl * 1.05, c - nn * fl * 0.5 - t * fl * 0.12, c - nn * fl * 0.16 - t * fl * 0.02, c + nn * fl * 0.16 - t * fl * 0.02, c + nn * fl * 0.5 - t * fl * 0.12]
        k = [tuple(p) for p in k]
        k = [k[0], k[1], tuple(c - t * fl * 0.3), k[4]]
        o.append(k)
    return o


def cut(d, o, t=0.06, b=0.05, rim=0.01, g="blade", limb="R", pivot=None, T_=None, wear=True):
    q = FP(o if area2(o) > 0 else o[::-1], t, b, rim)
    d.add(g, T_(q) if T_ else q, limb, pivot, wear=(wearing(5) if g == "blade" else {"w": 0.012, "least": 0.12}) if wear else None)


@w("saverne_low_water", "trident", 5)
def _(d):  # an anchor, stood on its head and sharpened: what held a ship down now goes the other way
    sea(d)
    top = PO(d, 1.8, 2.2, 0.085)
    c = top + 0.78
    # (the arms, their flukes for the outer points)
    for i, o in enumerate(arms(c, 0.74, 0.115, 0.5, a=80)):
        cut(d, o, 0.085 if i == 0 else 0.06, 0.05, 0.02 if i == 0 else 0.006)
    # (the shank goes on through, to the middle point)
    RB(d, S((top - 0.12, 0.09), (top + 0.3, 0.1), (top + 0.86, 0.085), (top + 1.0, 0.22), (top + 1.22, 0.2), (top + 1.96, 0.0)), [(top, 0, 0.1), (top + 0.9, 0, 0.09), (top + 1.1, 0, 0.1), (top + 1.7, 0, 0.04)])
    LN(d, [(top + 0.34, 0.0), (top + 0.84, 0.0)], x=0.1, w=0.05)
    LN(d, A(c, 0, 0.74, 112, 248, 10), x=0.085, w=0.034, g="trim")
    GM(d, top + 0.04, 0, 0.085, 0.1, 1.0)
    # (the stock, with its two round ends, under it; rope over the join)
    y = top - 0.5
    d.add("trim", lathe([(-0.52, 0.05), (0.0, 0.085), (0.52, 0.05)], 8).rot("x", 90).move(y=y), wear=0.012)
    for s in (1, -1):
        d.add("trim", ico(0.1, 1).move(0, y, 0.56 * s))
    wound(d, top - 0.4, top - 0.12, 0.115)
    wound(d, y - 0.34, y - 0.1, 0.11)
    # (a loose end, and a float on it)
    p = FL(d, "Tassel", (0, y - 0.2, 0.1), sway=(9, 0, 7), period=2.7)
    d.add("rope", tube([(0, y - 0.18, 0.1), (0.02, y - 0.4, 0.26), (0.0, y - 0.72, 0.26)], 0.026, 5), pivot=p)
    d.add("blade", ico(0.12, 1).move(0, y - 0.84, 0.26), pivot=p)
    d.add("rope", hoop(0.122, 0.03, 0.02, 9).move(0, y - 0.84, 0.26) + hoop(0.122, 0.03, 0.02, 9).rot("x", 90).move(0, y - 0.84, 0.26), pivot=p)
    barnacles(d, (0.07, top + 0.1, -0.46, 0.075, (1, 0, 0.1)), (0.07, top + 0.2, -0.58, 0.055, (1, 0.2, 0)), (-0.07, top + 0.12, 0.5, 0.07, (-1, 0, 0)), (0.06, top + 0.03, 0.34, 0.05, (1, -0.3, 0)))
    air(d, (0.16, top + 0.7, 0.34, 0.075), (-0.12, top + 1.0, 0.4, 0.05), (0.1, top + 1.24, -0.38, 0.065), (0.0, top + 1.52, -0.3, 0.04), (-0.14, top + 0.86, -0.3, 0.05), at0=(0, top + 0.8, 0))
    # (the ring it hung from, at the foot)
    LA(d, "trim", [(-1.98, 0.06), (-1.9, 0.12), (-1.8, 0.09)], 8)
    d.add("trim", hoop(0.17, 0.06, 0.055, 14).rot("z", 90).move(y=-2.14), wear=0.011)
    points(d, top + 0.9, top + 1.96)


@w("saverne_sea_above", "staff", 5)
def _(d):  # a round piece of the top of the sea, held up on a pole: fish under it, and somebody's boat over them
    sea(d)
    d.col("foam", (232, 250, 246)).col("hull", (176, 112, 74)).col("fish", (255, 176, 96))
    d.soft |= {"foam"}
    top = PO(d, 1.9, 2.3, 0.08, off=1.0)
    y = top + 0.78
    # (coral holds it)
    for i in range(4):
        d.add("trim", tube([(0.05, top - 0.06, 0), (0.24, top + 0.22, 0), (0.42, top + 0.5, 0), (0.46, y - 0.02, 0)], [0.07, 0.06, 0.045, 0.03], 5).rot("y", 90 * i + 45), wear=0.01)
        d.add("trim", tube([(0.26, top + 0.26, 0), (0.3, top + 0.46, 0.12), (0.26, top + 0.6, 0.16)], [0.04, 0.034, 0.012], 4).rot("y", 90 * i + 45))
    LA(d, "trim", [(top - 0.3, 0.09), (top - 0.2, 0.15), (top - 0.08, 0.1)], 8)
    wound(d, top - 0.62, top - 0.32, 0.11)
    # (the surface: light from under it, moving water over it)
    n = 24
    rim = [0.86 + 0.05 * math.sin(TAU * 5 * i / n) for i in range(n)]
    ring_ = lambda k, yy: [[k * rim[i] * math.cos(TAU * i / n), yy + 0.025 * math.sin(TAU * 4 * i / n + k * 5), k * rim[i] * math.sin(TAU * i / n)] for i in range(n)]
    all_ = [(0.02, -0.05), (0.32, -0.05), (0.66, -0.045), (1.0, 0.0), (0.95, 0.06), (0.55, 0.07), (0.02, 0.09)]
    whole = loft([ring_(k, y + dy) for k, dy in all_])
    m = 3 * n  # (the strips under it, then those over it)
    under = Geo(whole.v, whole.f[:m] + whole.f[-2:-1], whole.t[:m] + whole.t[-2:-1])
    over = Geo(whole.v, whole.f[m:-2] + whole.f[-1:], whole.t[m:-2] + whole.t[-1:])

    def lit(c, nn, t):
        r = math.hypot(c[0], c[2])
        a = math.atan2(c[2], c[0])
        s = math.sin(a * 5 + r * 9)
        k = 1.0 if (r < 0.3 or s > 0.3) else 0.88 if r < 0.62 else 0.76
        return (k * 0.8, k * 0.98, k)
    d.add("air", under.paint(lit))
    d.add("blade", over)
    # (waves running round its edge, each about to turn over)
    for i in range(9):
        d.add("blade" if i % 3 else "foam", horn(smooth([(0.8, y + 0.02, 0.0), (0.94, y + 0.14, 0.02), (0.92, y + 0.3, 0.05), (0.76, y + 0.34, 0.09), (0.7, y + 0.26, 0.1)], 2), [0.34, 0.33, 0.31, 0.28, 0.24, 0.2, 0.14, 0.08, 0.02], [0.08, 0.08, 0.07, 0.06, 0.05, 0.045, 0.035, 0.02, 0.01]).rot("y", 40 * i), wear=wearing(5) if i % 3 else None)
    d.add("foam", hoop(0.62, 0.012, 0.03, 20, 20, 150).move(y=y + 0.085) + hoop(0.4, 0.012, 0.03, 16, 200, 330).move(y=y + 0.09))
    # (the boat, seen from under by the fish, and by nobody else)
    b = FL(d, "Halo", (0, y + 0.1, 0), bob=0.035, sway=(6, 0, 5), period=3.3)
    hull = loft([[(z * 1.0 * k, y + yy, x * k2) for z, x in ((0.0, -0.3), (0.12, -0.12), (0.12, 0.14), (0.0, 0.26), (-0.12, 0.14), (-0.12, -0.12))] for k, k2, yy in ((0.35, 0.5, 0.04), (0.8, 0.85, 0.1), (1.0, 1.05, 0.2))])
    d.add("hull", hull, pivot=b)
    d.add("wood", tube([(0, y + 0.18, 0.02), (0, y + 0.66, 0.02)], 0.016, 4), pivot=b)
    sail = [(y + 0.26, 0.05), (y + 0.64, 0.04), (y + 0.3, 0.3)]
    d.add("foam", FP(sail if area2(sail) > 0 else sail[::-1], 0.012, 0.01, 0.01), pivot=b)
    # (three fish, round and round)
    f = FL(d, "RingPivot", (0, y - 0.3, 0), spin=(0, 30, 0), bob=0.04, period=3.6)
    for i in range(3):
        yy = y - 0.3 - 0.09 * i
        g = lathe([(-0.17, 0.012), (-0.08, 0.055), (0.03, 0.07), (0.12, 0.045), (0.17, 0.006)], 6).scale(0.62, 1, 1).rot("x", 90)
        t = FP([(0.0, 0.0), (0.09, 0.12), (0.0, 0.08), (-0.09, 0.12)][::-1], 0.014, 0.012, 0.006).move(z=-0.27)
        d.add("fish" if i == 0 else "glow", (g + t).move(0.36 + 0.05 * i, yy, 0).rot("y", 120 * i), pivot=f)
    air(d, (0.14, top + 0.2, 0.05, 0.045), (-0.1, top + 0.4, 0.12, 0.035), (0.05, top + 0.56, -0.14, 0.05), at0=(0, top + 0.3, 0), period=2.6)
    d.point("Star", (0, y, 0)).point("Core", (0, y - 0.3, 0)).point("Tip", (0, y + 0.6, 0))


@w("saverne_anchor_hooks", "hookswords", 5)
def _(d):  # two small anchors, and somebody had time
    sea(d)
    HI(d, r=0.078, pom=False)
    LA(d, "trim", [(-0.68, 0.06), (-0.6, 0.12), (-0.5, 0.09)], 8)
    d.add("trim", hoop(0.13, 0.05, 0.045, 12).rot("z", 90).move(y=-0.8), wear=0.01)
    # (the stock across, the shank up, both arms at the top; one is longer, and has been filed the most)
    d.add("trim", lathe([(-0.44, 0.045), (0.0, 0.075), (0.44, 0.045)], 7).rot("x", 90).move(y=0.62), wear=0.011)
    for s in (1, -1):
        d.add("trim", ico(0.08, 1).move(0, 0.62, 0.46 * s))
    BL(d, S((0.6, 0.08), (0.9, 0.1), (2.2, 0.085), (2.7, 0.09)), 0.05, 0.05)
    LN(d, [(0.9, 0.0), (2.5, 0.0)], x=0.05, w=0.035)
    big = ST(C((2.62, 0.06), (2.86, -0.16), (2.86, -0.52), (2.62, -0.8), (2.26, -0.86), n=3), [0.12, 0.14, 0.14, 0.13, 0.12, 0.1, 0.1, 0.1])
    small = ST(C((2.66, 0.0), (2.86, 0.22), (2.76, 0.5), (2.5, 0.58), n=3), [0.1, 0.12, 0.11, 0.09])
    cut(d, big, 0.055, 0.07, 0.006)
    cut(d, small, 0.05, 0.06, 0.006)
    cut(d, [(1.78, -0.8), (2.3, -1.16), (2.36, -0.86), (2.42, -0.56)], 0.05, 0.06, 0.006)
    cut(d, [(2.08, 0.54), (2.5, 0.8), (2.56, 0.58), (2.6, 0.38)], 0.045, 0.05, 0.006)
    cut(d, [(2.84, -0.12), (3.2, -0.02), (2.84, 0.12), (2.66, 0.0)], 0.06, 0.05, 0.01, g="trim")
    LN(d, C((2.84, -0.2), (2.82, -0.5), (2.6, -0.76), n=2), x=0.052, w=0.03, g="trim")
    # (a guard for the knuckles: a piece of its chain)
    d.add("trim", chain([(0, 0.6, -0.42), (0, 0.3, -0.56), (0, -0.1, -0.58), (0, -0.46, -0.42), (0, -0.66, -0.14)], 0.2, 0.034, 4, 7))
    wound(d, 0.7, 0.94, 0.09)
    barnacles(d, (0.05, 2.7, -0.7, 0.05, (1, 0, 0)), (-0.05, 2.72, 0.44, 0.045, (-1, 0, 0)))
    p = FL(d, "Tassel", (0, -0.92, 0), sway=(14, 0, 10), period=2.0)
    d.add("rope", tube([(0, -0.9, 0), (0.0, -1.1, 0.05), (0, -1.34, 0.03)], [0.036, 0.034, 0.03], 5) + ico(0.07, 0).move(0, -1.12, 0.05) + lathe([(-1.56, 0.075), (-1.4, 0.05), (-1.32, 0.02)], 6).move(0, 0, 0.03), pivot=p)
    d.info["oneEdge"] = True
    points(d, 1.0, 2.9, -0.1, -0.7)


@w("saverne_harbor_harpoon", "arbalest", 5)
def _(d):  # it throws one thing, and that comes back on a rope
    sea(d)
    k = 1.5
    y1 = XB(d, k, prod=([(0.0, 1.6), (0.4, 1.8), (0.9, 1.78), (1.3, 1.46), (1.56, 0.98)], [0.3, 0.28, 0.22, 0.16, 0.04], 0.18))
    d.add("grip", lathe([(0.72, 0.11), (1.3, 0.11)], 8, sz=1.15), tone=0.8)
    # (the harpoon: a barb each side, then two more)
    LA(d, "trim", [(0.5, 0.05), (2.7, 0.045)], 7, at=(0, 0, 0.2))
    o = S((2.5, 0.05), (2.44, 0.32), (2.86, 0.26), (2.74, 0.12), (2.98, 0.13), (2.92, 0.3), (3.3, 0.18), (3.72, 0.0))
    o = o if area2(o) > 0 else o[::-1]
    d.add("blade", FP(o, 0.06, 0.05, 0.006).rot("y", 90).move(z=0.2), wear=wearing(5))
    d.add("glow", box(0.035, 0.62, 0.14).move(0, 2.96, 0.2), tone=0.95)
    wound(d, 2.1, 2.36, 0.075)
    for q in d.groups[("R", "rope", None)].v:
        q[2] += 0.2
    # (the drum under it, its rope wound on; the line goes up to the harpoon)
    p = FL(d, "Coil", (0, 0.86, -0.36), spin=(0, 0, 0), sway=(10, 0, 0), period=2.2)
    drum = lambda g: g.rot("z", 90).move(0, 0.86, -0.36)
    for s in (1, -1):
        d.add("trim", drum(lathe([(s * 0.2 - 0.025, 0.28), (s * 0.2 + 0.025, 0.28)], 12)), pivot=p, wear=0.01)
    for i in range(5):
        d.add("rope", drum(hoop(0.2 + 0.012 * (i % 2), 0.075, 0.06, 12).move(y=-0.15 + 0.075 * i)), pivot=p, tone=0.86 + 0.14 * (i % 2))
    d.add("cap", drum(lathe([(-0.27, 0.07), (0.27, 0.07)], 6)), pivot=p)
    d.add("cap", box(0.07, 0.07, 0.24).move(0.27, 0.98, -0.36) + box(0.16, 0.06, 0.06).move(0.34, 1.08, -0.36), pivot=p)
    for s in (1, -1):
        d.add("trim", tube([(0.17 * s, 0.6, -0.06), (0.17 * s, 0.86, -0.36), (0.17 * s, 1.1, -0.06)], 0.034, 4))
    d.add("rope", tube(smooth([(0.02, 1.06, -0.42), (0.03, 1.5, -0.44), (0.03, 1.95, -0.2), (0.02, 2.16, 0.12)], 3), 0.026, 4))
    # (a figurehead's crest, worn smooth, and the butt)
    XP(d, "trim", [(1.5, 0.1), (1.62, 0.46), (1.52, 0.8), (1.4, 0.46)], z=-0.08, t=0.05)
    PL(d, "trim", C((-1.36, 0.18), (-1.62, 0.22), (-1.86, 0.02), (-1.8, -0.28), (-1.5, -0.4), (-1.3, -0.24), n=2), 0.03, 0.1, 0.05)
    barnacles(d, (0.09, -1.55, -0.1, 0.06, (1, 0, 0)), (0.09, -1.42, 0.03, 0.045, (1, 0, 0)), (-0.09, -1.58, -0.02, 0.055, (-1, 0, 0)))
    air(d, (0.26, 2.2, 0.36, 0.05), (-0.22, 2.5, 0.4, 0.04), (0.16, 2.86, 0.42, 0.034), at0=(0, 2.4, 0.3), period=2.8)
    d.point("OffGrip", (0, 1.0, 0)).point("Tip", (0, 3.7, 0.2))


@w("saverne_small_anchor", "flail", 5)
def _(d):  # for people
    sea(d)
    G = 0.52
    put_grip(d, 5, -G, G, 0.085)
    LA(d, "trim", [(-0.7, 0.05), (-0.62, 0.13), (-0.5, 0.1)], 8)
    d.add("trim", hoop(0.12, 0.05, 0.045, 12).rot("z", 90).move(y=-0.82), wear=0.01)
    y = 1.06
    d.add("wood", lathe([(G - 0.03, 0.085), (y, 0.08)], 8))
    wound(d, 0.6, 0.84, 0.105)
    LA(d, "trim", [(y - 0.14, 0.09), (y - 0.04, 0.15), (y + 0.06, 0.15), (y + 0.14, 0.06)], 8)
    d.add("trim", hoop(0.1, 0.05, 0.045, 10).rot("x", 90).rot("y", 90).move(0, y + 0.2, 0))
    p = FL(d, "Ball", (0, y + 0.2, 0), sway=(9, 0, 7), period=2.4, level=(0, 0.3, -0.95))
    L = 0.7
    yy = y + 0.44
    d.add("trim", chain([(0, y + 0.2, -0.06), (0, y + 0.34, -L * 0.55), (0, yy, -L)], 0.19, 0.03, 4, 7), pivot=p)
    # (the anchor itself, hanging from its ring: its crown away)
    T_ = lambda g: g.rot("x", 90).move(0, yy, -L)  # (drawn standing with its crown down: down is ahead here)
    d.add("trim", T_(hoop(0.1, 0.05, 0.045, 10).rot("z", 90).move(y=-0.1)), pivot=p)
    d.add("blade", T_(FP(S((-1.2, 0.09), (-0.24, 0.07)), 0.085, 0.04, 0.04)), pivot=p, wear=wearing(5))
    for i, o in enumerate(arms(-0.72, 0.56, 0.1, 0.4, a=78)):
        cut(d, o, 0.09 if i == 0 else 0.06, 0.05, 0.03 if i == 0 else 0.006, pivot=p, T_=T_)
    cut(d, [(-1.24, -0.12), (-1.24, 0.12), (-1.5, 0.0)], 0.085, 0.05, 0.02, g="trim", pivot=p, T_=T_)
    d.add("trim", T_(lathe([(-0.36, 0.04), (0.0, 0.065), (0.36, 0.04)], 7).rot("z", 90).move(y=-0.36)), pivot=p, wear=0.01)
    for s in (1, -1):
        d.add("trim", T_(ico(0.07, 1).move(0.38 * s, -0.36, 0)), pivot=p)
    d.add("glow", T_(FP(S((-1.02, 0.028), (-0.5, 0.022)), 0.095, 0.005, 0.09)), pivot=p)
    d.add("rope", T_(tube([(0.09 * math.cos(u * 9), -0.44 - 0.4 * u, 0.09 * math.sin(u * 9)) for u in [i / 12 for i in range(13)]], 0.028, 4)), pivot=p)
    points(d, y, y + 0.3, 0, -1.4)
    d.point("StrikeFace", (0, yy, -L - 1.3))


@w("saverne_breath_of_air", "vessel", 5)
def _(d):  # what was left in the bell when it went down: a round piece of air, tied up so it can't leave
    sea(d)
    p = FL(d, "Core", (0, 0.14, 0), bob=0.04, sway=(3, 0, 5), period=3.6)
    def shine(c, n, t):
        k = 1.0 if (n[0] * 0.4 + n[1] * 0.75 + n[2] * 0.3) > 0.55 else 0.86 if n[1] > -0.1 else 0.7
        return (k * 0.86, k, k * 0.99)
    d.add("air", ico(0.42, 2).paint(shine).move(y=0.14), pivot=p)
    # (the net: six cords and two rounds, a knot where they cross)
    for i in range(6):
        P = [(0.44 * math.cos(b), 0.14 + 0.44 * math.sin(b), 0) for b in [math.radians(-64 + 146 * j / 8) for j in range(9)]]
        d.add("rope", tube(P, 0.02, 4).rot("y", 60 * i), pivot=p)
        for b in (-22, 24):
            d.add("rope", ico(0.036, 0).move(0.445 * math.cos(math.radians(b)), 0.14 + 0.445 * math.sin(math.radians(b)), 0).rot("y", 60 * i), pivot=p)
    for b in (-22, 24):
        d.add("rope", hoop(0.445 * math.cos(math.radians(b)), 0.034, 0.03, 18).move(y=0.14 + 0.445 * math.sin(math.radians(b))), pivot=p)
    # (over it a big knot and a loop to hang it from)
    d.add("rope", ico(0.095, 1).move(y=0.62), pivot=p)
    d.add("rope", hoop(0.13, 0.05, 0.045, 12).rot("z", 90).move(y=0.8), pivot=p)
    # (under it the rim of the bell: bronze, a row of rivets, things living on it)
    LA(d, "trim", [(-0.62, 0.5), (-0.54, 0.53), (-0.46, 0.44), (-0.3, 0.38), (-0.22, 0.33), (-0.2, 0.26)], 14, wear=True)
    d.add("dark", lathe([(-0.62, 0.48), (-0.5, 0.2), (-0.48, 0.02)], 14), tone=0.8)
    for i in range(10):
        d.add("cap", ico(0.032, 0).move(0.5, -0.5, 0).rot("y", 36 * i))
    for s in (1, -1):  # (its two lugs)
        d.add("trim", hoop(0.085, 0.05, 0.035, 9).rot("x", 90).move(0.53 * s, -0.36, 0))
    barnacles(d, (0.36, -0.42, 0.24, 0.07, (0.7, 0.4, 0.5)), (0.26, -0.36, 0.34, 0.05, (0.5, 0.5, 0.7)), (-0.38, -0.44, 0.22, 0.06, (-0.8, 0.3, 0.4)), (-0.1, -0.44, 0.45, 0.055, (-0.2, 0.3, 1)))
    d.add("glow", hoop(0.345, 0.03, 0.02, 14).move(y=-0.24))
    # (it never quite runs out)
    air(d, (0.36, 0.56, 0.1, 0.07), (0.46, 0.84, -0.05, 0.05), (-0.34, 0.7, 0.12, 0.055), (-0.44, 0.98, 0.0, 0.036), (0.3, 1.1, 0.06, 0.036), at0=(0, 0.7, 0), period=3.2, bob=0.12)
    w_ = FL(d, "Weight", (0, -0.6, 0), sway=(8, 0, 9), period=2.8)
    d.add("rope", tube([(0, -0.5, 0), (0.01, -0.76, 0), (0, -0.92, 0)], 0.022, 4), pivot=w_)
    d.add("trim", lathe([(-1.2, 0.03), (-1.14, 0.09), (-0.98, 0.065), (-0.92, 0.03)], 7), pivot=w_, wear=0.01)
    d.point("Tip", (0, 0.9, 0))

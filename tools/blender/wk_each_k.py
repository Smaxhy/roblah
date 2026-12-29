"""
WEAPON KIT, THE SECOND PACK, PART FIVE (BitLeveling): what the Auditor leaves on its desk (Hunter/Measure/Arms,
act = 2), S-grade. All of one desk: wine leather, black ink that is still wet, old brass, paper, a green lamp.
Space: +Y to the tip, -Z the edge, X the thin way (see wk_each.py).
"""
from wk_each import *  # noqa: F401,F403
from wk_each_a import open_book
from wk_each_i import turned

TAU = 2 * math.pi


def desk(d):
    d.col("blade", (92, 30, 40)).col("trim", (206, 162, 84), "Metal", 0.1).col("cap", (206, 162, 84), "Metal", 0.1).col("old", (120, 88, 48), "Metal")
    d.col("ink", (26, 24, 34)).col("page", (238, 230, 208), "Fabric").col("glow", (150, 120, 255)).col("grip", (48, 38, 42), "Fabric").col("red", (196, 46, 44))


def nib(y, L, w, holes=True):
    """a pen's nib as an outline: shoulders, a waist, a long point; and its breather hole"""
    o = S((y, w * 0.62), (y + L * 0.1, w * 0.84), (y + L * 0.3, w), (y + L * 0.5, w * 0.8), (y + L * 0.74, w * 0.34), (y + L * 0.9, w * 0.13), (y + L, 0.0))
    return o, NG(10, w * 0.21, y + L * 0.36, 0)


@w("ml_last_word", "spear", 5)
def _(d):  # its own pen: a nib as long as your arm, split up the middle, ink still running down to the point; a feather for a foot
    desk(d)
    top = PO(d, 1.7, 1.95, 0.075)
    LA(d, "trim", [(top - 0.42, 0.08), (top - 0.38, 0.14), (top - 0.3, 0.15), (top - 0.26, 0.1), (top - 0.12, 0.12), (top + 0.1, 0.2), (top + 0.18, 0.21), (top + 0.24, 0.15)], 12)
    LA(d, "ink", [(top - 0.24, 0.128), (top - 0.13, 0.142)], 12)
    b = top + 0.12
    o, hole = nib(b, 1.7, 0.36)
    RB(d, o, [(b + 0.08, 0, 0.13), (b + 0.6, 0, 0.14), (b + 1.1, 0, 0.08), (b + 1.6, 0, 0.02)], g="trim", holes=[hole])
    LN(d, [(b + 0.7, 0.0), (b + 1.66, 0.0)], x=0.1, w=0.03, g="ink", lift=0.03)
    # (the ink: a sleeve of it on the nib's lower half, and a drop that never falls)
    IN(d, S((b + 0.96, 0.0), (b + 1.02, 0.17), (b + 1.2, 0.11), (b + 1.5, 0.03), (b + 1.68, 0.0)), x=0.075, g="ink", h=0.03)
    for s in (1, -1):
        SP(d, "trim", [(top + 0.02, 0.17 * s), (top + 0.2, 0.4 * s), (top + 0.52, 0.46 * s)], 0.13, 0.1)
    q = FL(d, "Core", (0, b + 0.61, 0), bob=0.02, period=2.6)
    d.add("glow", ico(0.075, 1).move(0, b + 0.61, 0), pivot=q)
    # (the feather: a rib and two vanes with their notches, standing back from the hand)
    f = FL(d, "Tassel", (0, -1.55, 0), sway=(5, 0, 4), period=3.2)
    for s in (1, -1):
        v = [(-1.02, 0.03), (-1.3, 0.2), (-1.62, 0.32), (-1.66, 0.22), (-1.76, 0.34), (-2.1, 0.33), (-2.14, 0.22), (-2.26, 0.3), (-2.56, 0.2), (-2.82, 0.02)]
        v = [(y, z * s) for y, z in v]
        d.add("page", FP(v if area2(v) > 0 else v[::-1], 0.035, 0.05, 0.008), pivot=f)
        LN(d, *[[(-1.2 - 0.24 * i, 0.03 * s), (-1.34 - 0.24 * i, (0.13 + 0.07 * min(i, 2)) * s)] for i in range(6)], x=0.034, w=0.016, g="old", lift=0.008, pivot=f)
    d.add("old", tube([(0, -0.95, 0), (0, -2.0, 0), (0, -2.86, 0)], 0.032, 5), pivot=f)
    points(d, b + 0.3, b + 1.7)


@w("ml_closed_book", "towershield", 5)
def _(d):  # your own book, shut: boards as tall as you, brass at its corners, five ribs down the back, and the lock in the middle
    desk(d)
    F.arming(d, 5, "baton")
    H, W_ = 1.66, 1.0
    o = [(-H, -W_ + 0.06), (-H + 0.06, -W_), (H - 0.06, -W_), (H, -W_ + 0.06), (H, W_ - 0.1), (H - 0.1, W_), (-H + 0.1, W_), (-H, W_ - 0.1)]
    o = o if area2(o) > 0 else o[::-1]
    SH(d, o, 0.13, 0.08, 0.06, g="blade", curve=0.07)
    # (the paper between its boards, showing on the three sides)
    for y0, z0, sy, sz in ((0, W_ - 0.02, 2 * H - 0.3, 0.09), (H - 0.02, 0.05, 0.09, 1.72), (-H + 0.02, 0.05, 0.09, 1.72)):
        d.add("page", box(0.12, sy, sz, 0.02).move(-0.02, y0, z0), "L")
    # (its back: a rounded spine down the leading side, five bands over it)
    d.add("blade", lathe([(-H - 0.02, 0.05), (-H + 0.04, 0.17), (H - 0.04, 0.17), (H + 0.02, 0.05)], 12).move(0.04, 0, -W_ + 0.02), "L", wear=0.012)
    for i in range(5):
        y = -1.24 + 0.62 * i
        d.add("trim", lathe([(y - 0.055, 0.18), (y - 0.035, 0.2), (y + 0.035, 0.2), (y + 0.055, 0.18)], 12).move(0.04, 0, -W_ + 0.02), "L", wear=0.01)
    # (tooled lines round the board, brass on the corners)
    e = 0.17
    LL(d, [(-H + e, -W_ + 0.34), (H - e, -W_ + 0.34), (H - e, W_ - e), (-H + e, W_ - e), (-H + e, -W_ + 0.34)], x=0.15, w=0.035, g="trim")
    LL(d, [(-H + 0.29, -W_ + 0.46), (H - 0.29, -W_ + 0.46), (H - 0.29, W_ - 0.29), (-H + 0.29, W_ - 0.29), (-H + 0.29, -W_ + 0.46)], x=0.15, w=0.016, g="old")
    for s in (1, -1):
        c = [(s * H, W_), (s * (H - 0.52), W_), (s * (H - 0.4), W_ - 0.22), (s * (H - 0.22), W_ - 0.4), (s * H, W_ - 0.52)]
        SF(d, "trim", c if area2(c) > 0 else c[::-1], 0.13, 0.07, 0.03, 0.02)
        d.add("cap", ico(0.06, 1).move(0.2, s * (H - 0.18), W_ - 0.18), "L")
    # (the straps, the lock over them, and what is behind it)
    for y in (0.62, -0.62):
        SF(d, "ink", [(y - 0.11, -W_ + 0.2), (y + 0.11, -W_ + 0.2), (y + 0.11, W_ + 0.03), (y - 0.11, W_ + 0.03)][::-1] if area2([(y - 0.11, -1), (y + 0.11, -1), (y + 0.11, 1)]) < 0 else [(y - 0.11, -W_ + 0.2), (y + 0.11, -W_ + 0.2), (y + 0.11, W_ + 0.03), (y - 0.11, W_ + 0.03)], 0.13, 0.06, 0.02, 0.02)
        SF(d, "trim", NG(4, 0.2, y, W_ - 0.24, 45), 0.17, 0.06, 0.03, 0.02)
        d.add("cap", ico(0.05, 1).move(0.23, y, W_ - 0.24), "L")
    SF(d, "old", NG(8, 0.44, 0, 0.12, 22.5), 0.14, 0.08, 0.05, 0.03)
    SF(d, "trim", NG(8, 0.34, 0, 0.12, 22.5), 0.2, 0.06, 0.04, 0.02)
    key = [(0.02, 0.05), (-0.17, 0.02), (-0.17, 0.22), (0.02, 0.19), (0.07, 0.21), (0.14, 0.17), (0.16, 0.12), (0.14, 0.07), (0.07, 0.03)]
    SF(d, "glow", key if area2(key) > 0 else key[::-1], 0.245, 0.035, 0.012, 0.01)
    BEND(d)
    d.point("ShieldFace", (0.35, 0, 0), "L")


@w("ml_two_nibs", "daggers", 5)
def _(d):  # a nib in each hand on a stub of its pen, bitten at the end, the ink not dry
    desk(d)
    HI(d, 0.46, 0.07, pom=False)
    LA(d, "ink", [(-1.02, 0.03), (-0.98, 0.075), (-0.86, 0.085), (-0.8, 0.07), (-0.7, 0.095), (-0.5, 0.1), (-0.46, 0.07)], 10)
    LA(d, "trim", [(-0.76, 0.1), (-0.74, 0.115), (-0.66, 0.115), (-0.64, 0.1)], 10)
    LA(d, "trim", [(0.4, 0.08), (0.44, 0.13), (0.52, 0.14), (0.56, 0.1), (0.62, 0.12), (0.76, 0.15), (0.8, 0.1)], 10)
    b = 0.7
    # (a nib that has been ground on one side: a back and an edge)
    o = [(b, -0.12), (b + 0.14, -0.2), (b + 0.42, -0.25), (b + 0.74, -0.2), (b + 1.12, -0.08), (b + 1.52, 0.03), (b + 1.06, 0.1), (b + 0.6, 0.18), (b + 0.3, 0.2), (b, 0.12)]
    RB(d, o, [(b + 0.06, 0, 0.08), (b + 0.5, 0, 0.085), (b + 1.0, 0.02, 0.05), (b + 1.44, 0.03, 0.015)], g="trim", holes=[NG(9, 0.06, b + 0.44, -0.01)])
    LN(d, [(b + 0.54, 0.0), (b + 0.9, 0.012), (b + 1.46, 0.03)], x=0.062, w=0.022, g="ink", lift=0.03)
    IN(d, [(b + 0.78, 0.0), (b + 0.86, -0.12), (b + 1.14, -0.05), (b + 1.5, 0.03), (b + 1.1, 0.07), (b + 0.92, 0.09)], x=0.046, g="ink", h=0.028)
    p = FL(d, "Core", (0, b + 0.44, -0.01), bob=0.01, period=2.2)
    d.add("glow", ico(0.042, 1).move(0, b + 0.44, -0.01), pivot=p)
    points(d, b + 0.2, b + 1.5)


@w("ml_strike_out", "longbow", 5)
def _(d):  # a ruling pen's two long blades for limbs, red where they cut; a wheel at each end that keeps the line straight
    desk(d)
    H, zs = 2.62, 0.62
    BOW(d, H - 0.1, zs, L=2.1)
    arm = [(0.3, -0.12), (0.5, -0.34), (0.95, -0.44), (1.6, -0.3), (2.2, 0.08), (H, 0.52), (H - 0.06, 0.66), (2.1, 0.3), (1.55, -0.06), (0.98, -0.2), (0.56, -0.12), (0.34, 0.06)]
    arm = arm if area2(arm) > 0 else arm[::-1]
    BOTH(d, "ink", FP(arm, 0.075, 0.05, 0.03))
    edge = [(0.52, -0.36), (0.95, -0.47), (1.6, -0.33), (2.2, 0.05), (2.5, 0.36), (2.2, 0.11), (1.6, -0.26), (0.96, -0.4), (0.56, -0.29)]
    edge = edge if area2(edge) > 0 else edge[::-1]
    BOTH(d, "red", FP(edge, 0.09, 0.02, 0.05))
    # (its second leaf, held off by a screw)
    leaf = [(0.44, 0.1), (1.0, -0.04), (1.5, 0.08), (1.86, 0.3), (1.5, 0.16), (1.0, 0.05), (0.5, 0.2)]
    leaf = leaf if area2(leaf) > 0 else leaf[::-1]
    BOTH(d, "trim", FP(leaf, 0.05, 0.02, 0.02))
    for s in (1, -1):
        d.add("cap", lathe([(-0.12, 0.03), (-0.1, 0.09), (0.1, 0.09), (0.12, 0.03)], 9).rot("z", 90).move(0, s * 1.0, -0.12))
        d.add("trim", tube([(0, s * 1.0, -0.2), (0, s * 1.0, 0.08)], 0.03, 5))
        # (the wheels)
        d.add("trim", hoop(0.17, 0.05, 0.05, 16).rot("z", 90).move(0, s * H, 0.6), wear=0.01)
        d.add("old", ico(0.07, 1).move(0, s * H, 0.6))
        for k in range(3):
            a = math.radians(60 * k)
            c, t = 0.15 * math.cos(a), 0.15 * math.sin(a)
            d.add("old", tube([(0, s * H + c, 0.6 + t), (0, s * H - c, 0.6 - t)], 0.014, 4))
        LA(d, "trim", [(s * 0.33, 0.1), (s * 0.37, 0.14), (s * 0.44, 0.14), (s * 0.48, 0.09)][:: s], 10)
    # (at the hand: a small plate with one line struck through it)
    PL(d, "page", [(-0.2, -0.36), (0.2, -0.36), (0.2, -0.14), (-0.2, -0.14)][::-1], 0.03, 0.05, 0.02)
    LN(d, *[[(y, -0.33), (y, -0.17)] for y in (-0.12, -0.06, 0.06, 0.12)], x=0.052, w=0.014, g="ink", lift=0.006)
    LN(d, [(-0.17, -0.31), (0.17, -0.19)], x=0.056, w=0.034, g="red", lift=0.012)
    q = FL(d, "Core", (0, 0, -0.42), bob=0.02, period=2.6)
    d.add("glow", ico(0.075, 1).move(0, 0, -0.42), pivot=q)


@w("ml_open_page", "tome", 5)
def _(d):  # open at the page after your last one: nothing on it, and the pen that belongs to it standing over it by itself
    desk(d)
    open_book(d, 0.94, 1.2, 0.07, gl=False, cover="blade", leaves=2)
    d.info["carry"] = "beltR"
    LA(d, "trim", [(-0.68, 0.03), (-0.61, 0.085), (-0.55, 0.06), (0.55, 0.06), (0.61, 0.085), (0.68, 0.03)], 8, at=(0.05, 0, 0))
    side = lambda s: (lambda q: (q if s > 0 else q.scale(1, 1, -1)).rot("y", -24 * s).move(x=0.04))
    for s in (1, -1):
        t = side(s)
        for y in (0.5, -0.5):
            c = [(y - 0.12, 0.98), (y + 0.12, 0.98), (y + 0.12, 0.8), (y - 0.12, 0.8)]
            c = [(y + (0.12 if y > 0 else -0.12), 0.98), (y + (0.12 if y > 0 else -0.12), 0.7), (y - (0.16 if y > 0 else -0.16), 0.98)]
            d.add("trim", t(FP(c if area2(c) > 0 else c[::-1], 0.052, 0.02, 0.036)), wear=0.011)
        # (on the cover a frame; inside, one page is written full and crossed out, the other is empty)
        d.add("trim", t(ribs([[(0.045, -0.42, 0.2), (0.045, 0.42, 0.2), (0.045, 0.42, 0.78), (0.045, -0.42, 0.78), (0.045, -0.42, 0.2)]], 0.025, 0.012, two=False)))
        if s < 0:
            for i in range(7):
                d.add("ink", t(box(0.012, 0.03, 0.5 if i % 3 else 0.36).move(-0.2, 0.4 - 0.13 * i, 0.5 if i % 3 else 0.43)))
            d.add("red", t(box(0.014, 0.034, 0.76).rot("x", 32).move(-0.215, 0.0, 0.5)))
    # (the pen)
    p = FL(d, "Shards", (-0.5, 0.1, 0.42), bob=0.05, sway=(6, 0, 6), period=2.6)
    g = lambda e: e.rot("x", 28).rot("z", 24).move(-0.42, 0.06, 0.4)
    o, _h = nib(0.0, 0.42, 0.085)
    d.add("trim", g(FP([(-y + 0.2, z) for y, z in o][::-1], 0.03, 0.03, 0.008)), pivot=p)
    d.add("ink", g(lathe([(0.16, 0.05), (0.2, 0.06), (0.56, 0.045), (0.6, 0.02)], 8)), pivot=p)
    for s in (1, -1):
        v = [(0.5, 0.01), (0.66, 0.12), (0.92, 0.17), (0.96, 0.11), (1.12, 0.16), (1.34, 0.08), (1.44, 0.0)]
        v = [(y, z * s) for y, z in v]
        d.add("page", g(FP(v if area2(v) > 0 else v[::-1], 0.02, 0.03, 0.006)), pivot=p)
    d.add("glow", ico(0.05, 1).move(-0.3, -0.18, 0.5), pivot=p)
    # (two leaves that have come loose, and a ribbon)
    m = FL(d, "Halo", (-0.3, 0.7, -0.1), sway=(6, 0, 8), bob=0.06, period=3.4)
    for (x, y, z), a in (((-0.34, 0.78, -0.3), (20, 14)), ((-0.18, 0.98, 0.04), (-26, -10))):
        d.add("page", box(0.012, 0.34, 0.26, 0.004).rot("x", a[0]).rot("z", a[1]).move(x, y, z), pivot=m)
    w_ = FL(d, "Tassel", (0, -0.58, 0.05), sway=(10, 0, 8), period=2.2)
    d.add("red", FP(ST([(-0.52, 0.02), (-0.86, 0.08), (-1.16, 0.02)], [0.04, 0.045, 0.04]), 0.012, 0.01, 0.01).move(x=-0.05), pivot=w_)
    d.point("Core", (-0.2, 0, 0)).point("Tip", (-0.1, 1.2, 0.1))


@w("ml_reading_lamp", "bell", 5)
def _(d):  # the lamp off the last desk: a green glass shade on a brass neck, its pull-chain for a clapper, a bulb that never went out
    desk(d)
    d.col("shade", (30, 104, 74), "SmoothPlastic", 0.12).col("glow", (255, 226, 150))
    d.info["view"] = "front"
    d.info["rotgrip"] = True
    put_grip(d, 5, -0.36, 0.36, 0.08)
    # (the hook it hung from, over the hand)
    LA(d, "trim", [(-0.54, 0.05), (-0.5, 0.13), (-0.42, 0.15), (-0.36, 0.09)], 12)
    d.add("old", tube([(0, -0.52, 0), (0, -0.7, 0), (0, -0.86, 0.1), (0, -0.98, 0.02), (0, -0.96, -0.13), (0, -0.84, -0.17)], 0.032, 6))
    y = 0.36
    LA(d, "trim", [(y, 0.09), (y + 0.05, 0.15), (y + 0.12, 0.1), (y + 0.2, 0.12), (y + 0.26, 0.24), (y + 0.3, 0.26), (y + 0.34, 0.16)], 12)
    # (the shade: glass, eight ribs, brass at both its edges, open downward)
    P = [(y + 0.3, 0.14), (y + 0.33, 0.24), (y + 0.44, 0.42), (y + 0.64, 0.57), (y + 0.88, 0.66), (y + 0.98, 0.66)]
    d.add("shade", turned(P, 0, 360, 20, 0.045), wear=0.012)
    d.add("trim", hoop(0.67, 0.07, 0.035, 22).move(y=y + 0.94), wear=0.01)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        c, t = math.cos(a), math.sin(a)
        d.add("trim", tube([(c * (r + 0.012), h_, t * (r + 0.012)) for h_, r in P[1:5]], 0.017, 4))
    for i in range(16):
        a = math.radians(22.5 * i)
        d.add("cap", ico(0.028, 0).move(0.69 * math.cos(a), y + 0.94, 0.69 * math.sin(a)))
    # (the bulb, and the chain with its bead: they hang out under it)
    p = FL(d, "Core", (0, y + 0.8, 0), bob=0.0, period=3)
    d.add("old", lathe([(y + 0.36, 0.12), (y + 0.62, 0.1)], 9), pivot=p)
    d.add("glow", ico(0.24, 1).move(0, y + 0.82, 0), pivot=p)
    q = FL(d, "Tassel", (0.26, y + 0.7, 0.26), sway=(11, 0, 11), period=2.0)
    for i in range(12):
        d.add("cap", ico(0.024, 0).move(0.26, y + 0.7 + 0.055 * i, 0.26), pivot=q)
    d.add("trim", lathe([(y + 1.36, 0.01), (y + 1.4, 0.03), (y + 1.46, 0.055), (y + 1.5, 0.0)], 8).move(0.26, 0, 0.26), pivot=q)

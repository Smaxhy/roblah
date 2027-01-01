"""
THE WEAPON KIT (BitLeveling): every weapon's 3D model, made in Blender (headless), to the owner's
RaidKit sheets W1-W6, and packed inside the place (Hunter/WeaponPack: nothing is uploaded).

    <venv>/bin/python tools/blender/weapons_kit.py pack             build every design and pack it
    <venv>/bin/python tools/blender/weapons_kit.py pack more        only the second pack (wk_each_g.py)
    <venv>/bin/python tools/blender/weapons_kit.py look kiln sunder pictures while modelling (out/wk_look.png)

The tools it models with are tools/blender/wk_core.py (design space, reliefs, plates, lofts), its
pictures wk_render.py, its packer wk_pack.py. The twelve named RaidKit weapons are in this file;
the families, tier by tier, in wk_families.py.

A weapon is a few MeshParts, one for each colour (steel, worn edges, trim, grip, glow), so a blade
never turns neon whole; each face carries a painted tone. The grip is 1 stud long or more: an R6 arm
is 1 stud thick and has no hand, so its end is the fist and the guard sits just outside it.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wk_core import *  # noqa: E402,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
GOLD, GOLD_HI = (214, 164, 70), (255, 222, 140)


def lines_of(pts, x, close=False):
    p = [(x, y, z) for y, z in pts]
    return p + [p[0]] if close else p


def pm(pts):
    """mirrored across the middle line (z)"""
    return [(y, -z) for y, z in pts]


# ── W1: RIFT FANGS ────────────────────────────────────────────────────────────
def rift_fangs():
    d = Design("rift_fangs", both=True)
    d.col("steel", (66, 68, 84), "SmoothPlastic", 0.06).col("edge", (150, 156, 178)).col("grip", (44, 41, 54), "SmoothPlastic").col("glow", (64, 235, 255), "Neon")
    G = 0.52  # half the grip
    T = Trace((484, 200), 240)
    up = lambda g: g.move(y=G)
    hole = T((411, 202), (433, 179), (450, 202), (433, 227))
    body = T((484, 171), (472, 168), (462, 158), (453, 144), (467, 121), (448, 124), (430, 133), (417, 146), (420, 151), (405, 160), (390, 165), (375, 166), (365, 164), (359, 159), (345, 165), (325, 169), (305, 171), (285, 168), (273, 164), (258, 173), (240, 179), (220, 181), (200, 179), (180, 174), (162, 165), (152, 155), (149, 145),
             (134, 149), (124, 168), (114, 189), (150, 196), (185, 206), (230, 228), (260, 224), (290, 224), (312, 233), (325, 229), (345, 234), (365, 247), (381, 262), (383, 250), (392, 241), (408, 238), (416, 250), (424, 270), (430, 287), (445, 272), (466, 254), (465, 246), (474, 235), (484, 231))
    ridge = T((469, 201), (372, 202), (300, 200), (232, 214), (170, 196), (124, 184), (138, 158), (430, 141), (359, 172), (273, 172), (313, 224), (373, 243), (430, 262))
    hh = [0.075, 0.075, 0.072, 0.06, 0.055, 0.05, 0.05, 0.06, 0.06, 0.058, 0.05, 0.05, 0.05]
    inner = [(p[0], p[1], h) for p, h in zip(ridge, hh)]
    d.add("steel", up(relief(body, inner, [(1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (1, 8), (2, 9), (3, 10), (1, 11)], [hole], rim=0.02, hole_rim=0.06)), wear={"to": "edge", "w": 0.013, "angle": 24})
    d.add("edge", up(ribs([[(h + 0.002, *p) for p, h in zip([ridge[i] for i in s], [hh[i] for i in s])] for s in ([1, 2, 3, 4, 5, 6], [2, 9], [1, 8], [1, 11], [3, 10])], 0.014, 0.006)))
    # the diamond guard, its hole clean through
    o, m = T((368, 202), (436, 148), (482, 202), (436, 260)), T((396, 202), (435, 162), (467, 202), (435, 243))
    fr = relief(o, [(p[0], p[1], 0.125) for p in m], [(i, (i + 1) % 4) for i in range(4)] + [(i, ("o", i)) for i in range(4)] + [(i, ("o", i + 4)) for i in range(4)], [hole], rim=0.06, hole_rim=0.085)
    d.add("steel", up(fr), tone=1.0, wear={"to": "edge", "w": 0.015})
    d.add("steel", up(box(0.2, 0.07, 0.24, 0.02).move(y=0.0)), tone=0.9, wear={"to": "edge", "w": 0.013})
    # the edge of light: the whole hooked tip and the lower edge
    gl = T((171, 112), (140, 125), (112, 142), (99, 159), (80, 181), (62, 210), (42, 249), (65, 232), (85, 224), (110, 218), (145, 217), (180, 224), (206, 235), (232, 249), (255, 243), (285, 241), (305, 243), (318, 246), (328, 242), (342, 245), (360, 252), (381, 264),
           (365, 245), (345, 231), (325, 226), (312, 230), (290, 221), (260, 221), (230, 225), (185, 203), (150, 193), (116, 187), (126, 165), (134, 147), (149, 145))
    gi = T((131, 147), (97, 195), (232, 238), (315, 239), (150, 206))
    d.add("glow", up(relief(gl, [(p[0], p[1], h) for p, h in zip(gi, (0.066, 0.068, 0.05, 0.045, 0.058))], [(0, 1), (1, 4), (4, 2), (2, 3), (1, ("o", 6)), (0, ("o", 0)), (2, ("o", 13)), (3, ("o", 17)), (0, ("o", 2))], rim=0.012)).paint(lambda c, n, t: 0.8 if n[2] < -0.12 else 1.0), wear={"w": 0.016, "angle": 9, "least": 0.12})
    # the grip and the hooked pommel
    d.add("grip", grip(2 * G, 0.092, 6, 10, sz=1.05))
    Q = Trace((612, 200), 240)
    pom = Q((617, 164), (632, 178), (651, 210), (638, 234), (622, 250), (606, 262), (610, 239), (600, 229), (600, 178), (616, 178))
    c = Q((632, 208), (612, 206), (622, 178), (614, 246))
    d.add("steel", relief(pom, [(c[0][0], c[0][1], 0.135), (c[1][0], c[1][1], 0.115), (c[2][0], c[2][1], 0.07), (c[3][0], c[3][1], 0.06)], [(0, 1), (0, 2), (0, 3), (2, ("o", 0)), (3, ("o", 5)), (0, ("o", 2))], rim=0.05).move(y=-G), wear={"to": "edge", "w": 0.014, "angle": 20})
    q = lambda *p: (lambda r: (0, r[0] + G, r[1]))(T(*p))
    d.point("EdgeBase", q((372, 250))).point("EdgeTip", q((42, 249))).point("Tip", q((42, 249))).point("Gem", q((433, 202)))
    return d


# ── W1: KILN ──────────────────────────────────────────────────────────────────
def magma(seed):
    import random as R

    r = R.Random(seed)
    return lambda c, n, t: r.choice([(1.0, 1.0, 0.75), (1.0, 0.98, 0.6), (1.0, 0.66, 0.2), (1.0, 0.5, 0.12), (1.0, 0.86, 0.3), (0.86, 0.36, 0.05), (0.95, 0.42, 0.08)])


def lava_strip(y0, y1, z0, z1, x, n, seed):
    """a strip of molten glass: small facets, each its own heat"""
    import random as R

    r = R.Random(seed)
    pts = [(y0, z0), (y1, z0), (y1, z1), (y0, z1)]
    inner = []
    m = max(3, int(n))
    for i in range(m):
        u = (i + 0.5) / m
        inner.append((y0 + (y1 - y0) * u, z0 + (z1 - z0) * r.uniform(0.2, 0.42), x + r.uniform(0.0, 0.02)))
        inner.append((y0 + (y1 - y0) * (u + 0.35 / m), z0 + (z1 - z0) * r.uniform(0.58, 0.8), x + r.uniform(0.0, 0.02)))
    return relief(pts, inner, [], rim=x).paint(magma(seed))


def kiln():
    d = Design("kiln", hold="great")
    d.col("steel", (62, 63, 74), "SmoothPlastic", 0.05).col("edge", (168, 172, 186), "SmoothPlastic", 0.1).col("trim", (238, 188, 98), "SmoothPlastic", 0.12).col("grip", (46, 44, 54)).col("glow", (255, 214, 90), "Neon")
    G = 0.80
    T = Trace((532, 766), 137)
    up = lambda g: g.move(y=G)
    slab = T((486, 846), (380, 844), (260, 846), (82, 848), (12, 777), (88, 687), (486, 687))
    inn = T((486, 822), (396, 821), (278, 822), (96, 824), (46, 773), (92, 714), (486, 712))
    slot = T((452, 784), (164, 790), (137, 767), (158, 743), (452, 741))
    slot2 = T((436, 776), (170, 780), (158, 766), (168, 750), (436, 751))
    n = len(inn)
    body = relief(slab, [(p[0], p[1], 0.13) for p in inn], [(i, i + 1) for i in range(n - 1)] + [(4, ("o", 4)), (5, ("o", 5)), (3, ("o", 3))], [slot], rim=0.028, hole_rim=0.13)
    # (the ground tip is bare steel, the slab dark)
    tipy = T((92, 700))[0]
    dark, bright = Geo(body.v), Geo(body.v)
    for q, t in zip(body.f, body.t):
        c = np.mean([body.v[i] for i in q], 0)
        nn = normal(np.array([body.v[i] for i in q]))
        tip = c[1] > tipy - 0.02 and abs(nn[0]) < 0.97 and abs(nn[0]) > 0.05
        (bright if tip else dark).f.append(q)
        (bright if tip else dark).t.append(0.92 if tip and c[2] > 0 else 0.62 if tip else None)
    d.add("steel", up(dark)).add("edge", up(bright))
    d.add("steel", up(plate(T((520, 822), (470, 836), (470, 694), (520, 700)), 0.02, 0.125, 0.1)), tone=0.7)
    # the furnace slot: stepped walls down to the fire
    k = len(slot)
    walls = relief(slot, [], [], [slot2], rim=0.13, hole_rim=0.075).tone(0.62)
    d.add("steel", up(walls))
    a, b = T((430, 777), (172, 751))
    d.add("glow", up(lava_strip(a[0], b[0], a[1], b[1], 0.07, 13, 5)))
    # cracks and worn edges
    X = 0.131
    seg = lambda *p: [(X, y, z) for y, z in T(*p)]
    d.add("edge", up(ribs([seg((470, 822), (396, 821), (278, 822), (96, 824), (46, 773), (92, 714)), seg(*[(452, 784), (164, 790), (137, 767), (158, 743), (452, 741), (452, 784)]),
                           seg((216, 718), (196, 742)), seg((309, 722), (293, 742)), seg((378, 718), (356, 742)), seg((300, 790), (281, 822)), seg((122, 716), (113, 731), (102, 747)), seg((196, 790), (160, 821)), seg((410, 787), (390, 811), (396, 821)), seg((94, 768), (84, 777)), seg((107, 804), (101, 821))], 0.017, 0.007)))
    d.add("steel", up(ribs([seg((283, 792), (262, 822), (256, 845)), seg((190, 792), (150, 825)), seg((404, 788), (384, 812), (378, 843))], 0.03, 0.004)), tone=0.3)
    # the brass rail and its clamps
    r0, r1 = T((92, 700)), T((470, 700))
    rail = T((470, 711), (96, 713), (88, 685), (470, 685))
    d.add("trim", up(plate(rail, 0.035, 0.165, 0.13)), wear=0.02)
    for x in (190, 297, 402):
        w = 14.5
        cl = T((x + w, 719), (x - w, 719), (x - w - 3, 681), (x + w + 3, 681))
        d.add("trim", up(plate(cl, 0.045, 0.215, 0.165)), wear=0.02)
    # the guard: brass horns either side of a dark hexagon with its own window of fire
    for s in (1, -1):
        f = (lambda p: T(*p)) if s > 0 else (lambda p: pm(T(*p)))
        cap = f([(464, 673), (491, 672), (497, 652), (506, 652), (508, 700), (478, 712), (466, 692)])
        d.add("trim", up(plate(cap, 0.045, 0.27, 0.19)), wear=0.02)
        rear = f([(504, 654), (512, 664), (528, 679), (519, 694), (519, 740), (504, 740)])
        d.add("steel", up(plate(rear, 0.035, 0.15, 0.1)), tone=0.9, wear={"to": "edge", "w": 0.014})
    hexo = T((478, 712), (495, 700), (512, 714), (512, 800), (496, 812), (478, 798))
    d.add("trim", up(plate(hexo, 0.02, 0.27, 0.2)), wear=0.02)
    d.add("steel", up(on_face(plate(inset(hexo, 0.035), 0.012, 0.02, 0.012, two=False), 0.265)), tone=0.75)
    w = T((488, 722), (501, 788))
    d.add("glow", up(lava_strip(w[1][0], w[0][0], w[1][1], w[0][1], 0.293, 6, 9)))
    d.add("trim", up(plate(T((519, 710), (529, 720), (529, 792), (519, 802), (508, 802), (508, 710)), 0.03, 0.2, 0.15)), wear=0.02)
    d.add("steel", lathe([(G - 0.02, 0.17), (G + 0.05, 0.2), (G + 0.1, 0.2)], 8, sz=1.25), tone=0.9)
    d.add("trim", up(box(0.4, 0.16, 0.5, 0.05).move(y=0.13)), wear=0.02)
    # the grip and the brass pommel
    d.add("grip", grip(2 * G, 0.15, 8, 10, sz=1.1))
    d.add("trim", box(0.4, 0.13, 0.42, 0.06).move(y=-G - 0.03) + box(0.4, 0.13, 0.42, 0.06).move(y=-G - 0.2), wear=0.018).add("steel", box(0.3, 0.08, 0.34, 0.02).move(y=-G - 0.115), tone=0.6)
    q = lambda *p: (lambda r: (0, r[0] + G, r[1]))(T(*p))
    d.point("EdgeBase", q((460, 846))).point("EdgeTip", q((82, 848))).point("Tip", q((12, 777))).point("Furnace", q((300, 765))).point("Gem", (0.3, G + 0.3, 0)).point("OffGrip", (0, -0.55, 0))
    return d


# ── W4: NIGHT NEEDLE ──────────────────────────────────────────────────────────
def spine(T, pts, widths, thick=None, x=0.0):
    """a thorn along traced picture points; widths in pixels"""
    return horn([(x, y, z) for y, z in T(*pts)], [w * 1.45 / T.k for w in widths], [w * 1.25 / T.k for w in (thick or widths)])


def needle_gem(y, z, hy, hz, x, t=0.03):
    """a cut stone set on both flat sides"""
    pts = [(y - hy, z), (y, z - hz), (y + hy, z), (y, z + hz)]
    return on_face(relief(pts, [(y, z, t)], [(0, ("o", i)) for i in range(4)], rim=0.0, two=False), x)


def night_needle():
    d = Design("night_needle")
    d.col("steel", (64, 56, 78), "SmoothPlastic", 0.05).col("edge", (150, 134, 178)).col("grip", (46, 41, 54)).col("glow", (176, 92, 255), "Neon")
    G = 0.52
    T = Trace((286, 226), 326)
    up = lambda g: g.move(y=G)
    st = [(366, 13, 9), (384, 24, 12), (402, 27, 13), (430, 23, 13), (462, 21, 14), (490, 25, 15), (511, 34, 16), (532, 23, 14), (585, 20, 13), (640, 18, 12), (700, 15, 10), (770, 12, 8.5), (850, 9, 7), (930, 6, 5), (1000, 3.4, 3), (1050, 0.3, 0.3)]
    rings = []
    ridge = []
    for k, (px, hw, hx) in enumerate(st):
        y = (px - 286) / 326
        # (the ridge wanders a little: the facets are cut by hand)
        m = -hw * (0.06, 0.16, -0.12, 0.1, -0.14, 0.05)[k % 6] / 326
        rings.append([[0, y, -hw / 326], [hx / 326, y, m], [0, y, hw / 326], [-hx / 326, y, m]])
        ridge.append((hx / 326, y, m))
    # each facet cut in two, each half its own depth of violet
    bl = Geo()
    for a, b, k in zip(rings[:-1], rings[1:], range(99)):
        for q in range(4):
            r = (q + 1) % 4
            tri = [[a[q], b[q], b[r]], [a[q], b[r], a[r]]] if (k + q) % 2 else [[a[q], b[q], a[r]], [b[q], b[r], a[r]]]
            bl += Geo([p for t in tri for p in t], [[0, 1, 2], [3, 4, 5]])
    fl = []
    for q in bl.f:
        p = np.array([bl.v[i] for i in q])
        n, c = normal(p), p.mean(0)
        fl.append(q if n[0] * c[0] + n[2] * c[2] >= 0 else q[::-1])
    bl.f = fl
    rnd = random.Random(7)

    def facet(c, n, t):
        k = rnd.choice((0.0, 0.12, 0.26, 0.42, 0.6))
        k += 0.16 if n[2] > 0 else 0.0
        near = max(0.0, 1 - (c[1] - 0.3) / 0.3) * 0.35  # (darkest where it leaves the guard)
        k = max(0.0, k - near)
        return (0.52 + 0.7 * k, 0.34 + 0.86 * k, 0.62 + 0.5 * k)

    d.col("blade", (150, 74, 236), "SmoothPlastic", 0.12)
    d.add("blade", up(bl.paint(facet)))
    # the light in it: the ridge, veins branching off it to the edges, the edges themselves
    lift = lambda p, k=0.004: (p[0] + k, p[1], p[2])
    veins = [[lift(p) for p in ridge[1:-1]]]
    for i, sg, u, v in ((1, 1, 0.8, 0.5), (2, -1, 0.7, 0.75), (4, 1, 0.75, 0.6), (5, -1, 0.8, 0.8), (7, 1, 0.7, 0.55), (7, -1, 0.75, 0.9), (8, 1, 0.8, 0.8), (9, -1, 0.7, 0.6), (10, 1, 0.75, 0.75), (11, -1, 0.8, 0.7), (12, 1, 0.7, 0.8)):
        a, b = np.array(ridge[i]), np.array(ridge[i + 1])
        e0, e1 = np.array(rings[i][2 if sg > 0 else 0]), np.array(rings[i + 1][2 if sg > 0 else 0])
        s0 = a
        m1 = (a + (b - a) * 0.45) * (1 - u * 0.55) + (e0 + (e1 - e0) * 0.45) * u * 0.55
        m2 = (a + (b - a) * 0.6) * (1 - u * 0.6) + (e0 + (e1 - e0) * 0.6) * u * 0.6
        m3 = (a + (b - a) * v) * (1 - u) + (e0 + (e1 - e0) * v) * u
        m2 = m2 + np.array([0, 0.03, 0])
        veins.append([lift(p, 0.004) for p in (s0, m1, m2, m3)])
    d.add("glow", up(ribs(veins, 0.013, 0.007)), tone=(1.0, 0.9, 1.0))
    ed = [[(0.004, r[q][1], r[q][2]) for r in rings[1:-1]] for q in (0, 2)]
    d.add("glow", up(ribs(ed, 0.014, 0.006)), tone=(0.86, 0.72, 1.0))
    R = lambda *p: [(286 - (x - 286), y) for x, y in p]  # (the sheet has the tip to the right)
    big = [spine(T, R((372, 226), (345, 208), (322, 180), (292, 170), (268, 178), (244, 200)), (20, 21, 20, 16, 10, 1)), spine(T, R((294, 172), (288, 158), (284, 138)), (12, 8, 1)),
           spine(T, R((322, 184), (336, 150), (352, 126), (380, 104), (424, 84)), (20, 19, 18, 12, 1)), spine(T, R((354, 124), (334, 116), (304, 114)), (14, 9, 1)), spine(T, R((350, 134), (362, 150), (374, 172), (362, 196)), (12, 10, 10, 12)),
           spine(T, R((360, 222), (372, 188), (400, 158), (446, 156), (496, 186)), (19, 18, 17, 12, 1)), spine(T, R((400, 160), (392, 146), (388, 128)), (12, 8, 1))]
    thorns = Geo()
    for g in big:
        thorns += g
    # (below it they run longer, and lean another way: no two the same)
    low = big[0].scale(1, 1.06, -1.12) + big[1].scale(1, 1.02, -1.18) + big[2].rot("x", 5).scale(1, 1.0, -1.3) + big[3].rot("x", 3).scale(1, 1.0, -1.26) + big[4].scale(1, 1, -1.05) + big[5].scale(1, 1.1, -0.94) + big[6].scale(1, 1.06, -1.1)
    d.add("steel", up(thorns + low), wear={"to": "edge", "w": 0.012, "angle": 30, "least": 0.05})
    side = big[0] + big[5]
    side = side.scale(1, 0.94, 0.6)
    d.add("steel", up(side.rot("y", 90) + side.rot("y", -90)), wear={"to": "edge", "w": 0.011, "angle": 30, "least": 0.05})
    # the cup, its rings, the pommel
    P = lambda *p: [((x - 286) / 326 + G, r / 326) for x, r in p]
    d.add("steel", lathe(P((280, 24), (289, 32), (296, 30), (298, 24), (306, 33), (322, 38), (338, 30), (356, 12), (372, 3)), 8), tone=0.8, wear={"to": "edge", "w": 0.011})
    d.add("glow", up(needle_gem((330 - 286) / 326, 0, 0.032, 0.05, 0.098)))
    d.add("grip", grip(2 * G, 0.083, 6, 10, sz=1.0))
    d.add("glow", needle_gem(0.02, 0, 0.075, 0.062, 0.083)).add("edge", needle_gem(0.02, 0, 0.1, 0.085, 0.077, 0.022), tone=0.5)
    Q = lambda *p: [((x - 109) / 326 - G, r / 326) for x, r in p]
    d.add("steel", lathe(Q((38, 0.5), (72, 34), (84, 25), (90, 24), (104, 39), (110, 36), (112, 26)), 4, turn=0.0), wear={"to": "edge", "w": 0.013})
    y = (68 - 109) / 326 - G
    # (the stone in the pommel's faces, turned to the flat sides)
    d.add("glow", on_face(gem(0.12, 0.17, 0.04, 4).rot("y", 45).move(y=y), 0.075))
    d.point("Tip", (0, (1050 - 286) / 326 + G, 0)).point("EdgeTip", (0, (1050 - 286) / 326 + G, 0)).point("EdgeBase", (0, G + 0.35, 0)).point("Gem", (0, G + 0.3, 0))
    return d


# ── W4: SUNDER ────────────────────────────────────────────────────────────────
def sunder():
    d = Design("sunder")
    d.col("steel", (206, 210, 224), "SmoothPlastic", 0.12).col("edge", (246, 248, 255), "SmoothPlastic", 0.1).col("dark", (44, 40, 50)).col("trim", (232, 184, 106), "SmoothPlastic", 0.12).col("grip", (240, 228, 210)).col("cord", (206, 30, 44)).col("glow", (236, 24, 48), "Neon")
    G = 0.56
    K = 249
    f = lambda x, y: ((x - 262) / K + G - 0.04, (652 - y) / K)
    top = [(340, 626), (400, 631), (500, 635), (600, 635), (700, 634), (800, 631), (900, 624), (1000, 612), (1050, 601), (1089, 591.5)]
    bot = [(340, 679), (400, 680), (500, 681), (600, 680), (700, 677), (800, 672), (900, 664), (1000, 650), (1050, 634), (1089, 591)]
    mid = [(340, 652), (400, 654), (500, 656), (600, 655), (700, 652), (800, 645), (900, 634), (1000, 621), (1050, 611), (1089, 591.2)]
    rings = []
    for (x, a), (_, b), (_, m) in zip(top, bot, mid):
        y, za = f(x, a)
        zb, zm = f(x, b)[1], f(x, m)[1]
        k = 1 if x < 1000 else 0.8 if x < 1080 else 0.03
        rings.append([[0.004, y, zb], [0.056 * k, y, zm], [0.034 * k, y, za], [-0.034 * k, y, za], [-0.056 * k, y, zm], [-0.004, y, zb]])
    d.add("steel", loft(rings), wear={"to": "edge", "w": 0.013, "angle": 14, "least": 0.15})
    # the red groove, lips of light, the wave
    gu = [f(*p) for p in ((364, 651), (388, 637), (500, 640), (600, 640), (700, 639), (800, 635), (900, 627), (990, 617))]
    gd = [f(*p) for p in ((364, 652), (400, 652), (500, 654), (600, 653), (700, 650), (800, 643.5), (900, 632), (990, 618))]

    def x_at(y, z):
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            if a[0][1] <= y <= b[0][1] + 1e-6:
                u = (y - a[0][1]) / (b[0][1] - a[0][1])
                p = [[a[k][j] + (b[k][j] - a[k][j]) * u for j in (0, 2)] for k in range(3)]
                if z > p[1][1]:
                    w = (z - p[1][1]) / (p[2][1] - p[1][1])
                    return p[1][0] + (p[2][0] - p[1][0]) * w
                w = (z - p[0][1]) / (p[1][1] - p[0][1])
                return p[0][0] + (p[1][0] - p[0][0]) * w
        return 0.0

    V = [[x_at(*p) + 0.007, *p] for p in gu] + [[x_at(*p) + 0.007, *p] for p in gd]
    n = len(gu)
    F = [[i, i + 1, i + n + 1, i + n] for i in range(n - 1)]
    red = Geo(V, F)
    if normal(np.array(V)[F[2]])[0] < 0:
        red.f = [q[::-1] for q in red.f]
    d.add("glow", red + red.scale(-1, 1, 1))
    on = lambda pts, e=0.003: [(x_at(*f(*p)) + e, *f(*p)) for p in pts]
    d.add("edge", ribs([[(p[0] - 0.002, p[1], p[2]) for p in V[:n]], [(p[0] - 0.002, p[1], p[2]) for p in V[n:]], on([(364, 651), (388, 636), (392, 632)])], 0.014, 0.007))
    wave = smooth([(352, 672), (368, 665), (388, 659), (402, 661), (408, 668), (420, 673), (436, 667), (456, 660), (478, 659), (490, 665), (486, 672), (500, 676), (524, 674), (546, 665)], 2)
    d.add("edge", ribs([on(wave)], 0.022, 0.004))
    # the collar and the octagon guard with its gold lines and red stars
    d.add("trim", box(0.13, 0.17, 0.25, 0.03).move(y=G + 0.27) + box(0.17, 0.06, 0.3, 0.03).move(y=G + 0.19), wear=0.013)
    octo = [(0.12, 0.36), (0.24, 0.2), (0.24, -0.2), (0.12, -0.36), (-0.12, -0.36), (-0.24, -0.2), (-0.24, 0.2), (-0.12, 0.36)]
    ring = lambda k, y: [[x * k, y, z * k] for x, z in octo]
    y0, y1 = G + 0.03, G + 0.15
    d.add("dark", loft([ring(0.93, y0), ring(1.0, y0 + 0.02), ring(1.0, y1 - 0.02), ring(0.93, y1)]))
    gl = Geo()
    for y, s in ((y0 + 0.02, -1), (y1 - 0.02, 1)):
        r = ring(1.0, y)
        gl += tube(r, 0.014, 4, closed=True)
        r = ring(0.74, y + s * 0.022)
        gl += tube(r, 0.009, 4, closed=True)
    d.add("trim", gl)
    st = Geo()
    for y, s in ((y0, -1), (y1, 1)):
        for x, z in ((0, 0.235), (0, -0.235)):
            st += star(4, 0.012, 0.03, 0.012, up=0.085).rot("z", 90).rot("y", 90).move(x, y + s * 0.002, z)
    d.add("glow", st)
    # the ivory grip: red showing between the wraps
    hw, hx = 0.108, 0.088
    d.add("grip", lathe([(-G + 0.02, 0.92), (-G + 0.1, 0.98), (0, 1.0), (G - 0.06, 1.04), (G, 1.0)], 12, sz=hw / hx).scale(hx, 1, hx))
    n = 8
    dia, rb = Geo(), []
    for i in range(n):
        y = -G + 0.12 + (2 * G - 0.2) * (i + 0.5) / n
        h = (2 * G - 0.2) / n / 2
        dia += needle_gem(y, 0, h * 0.74, 0.062, hx * 0.99, 0.014)
        for a, b in ((-1, 1), (1, -1)):
            rb.append([(hx * 0.62 if abs(z) > 0.08 else hx * 1.0, yy, z) for yy, z in ((y + h * a, -0.092), (y + h * a * 0.45, -0.05), (y + h * b * 0.45, 0.05), (y + h * b, 0.092))])
    d.add("cord", dia)
    d.add("grip", ribs(rb, 0.034, 0.005), tone=(1.0, 0.98, 0.94))
    d.add("trim", box(0.23, 0.08, 0.27, 0.05).move(y=-G - 0.0) + box(0.25, 0.05, 0.29, 0.05).move(y=-G - 0.16) + box(0.2, 0.08, 0.22, 0.06, top=None).move(y=-G - 0.215) + box(0.22, 0.06, 0.26, 0.05).move(y=G - 0.0), wear=0.012)
    d.add("dark", box(0.22, 0.1, 0.26, 0.05).move(y=-G - 0.09))
    # the tassel: a knot, a flower knot, a gold band, the strands
    d.pivot("Tassel", (0, -G - 0.1, -0.11), sway=(9, 0, 5), period=3.2)
    y, z = -G - 0.1, -0.11
    kn = ico(0.066, 1).scale(1, 1, 0.8).move(0, y, z - 0.03) + ico(0.055, 1).scale(1, 1, 0.8).move(0, y, z - 0.1) + lathe([(-0.06, 0.032), (0.06, 0.032)], 6).rot("x", 90).move(0, y, z - 0.18)
    lob = [(0, y + 0.03 + 0.055 * math.cos(t) * s, z - 0.29 + 0.05 * math.sin(t)) for s in (1,) for t in [2 * math.pi * k / 8 for k in range(8)]]
    kn += tube([(p[0], p[1] + 0.045, p[2]) for p in lob], 0.026, 5, closed=True) + tube([(p[0], p[1] - 0.105, p[2]) for p in lob], 0.026, 5, closed=True) + ico(0.05, 1).move(0, y, z - 0.25) + ico(0.05, 1).move(0, y, z - 0.33)
    d.add("cord", kn, pivot="Tassel")
    d.add("trim", lathe([(-0.045, 0.052), (-0.02, 0.06), (0, 0.054), (0.02, 0.06), (0.045, 0.05)], 8).rot("x", 90).move(0, y, z - 0.405), pivot="Tassel", wear=0.01)
    rng = random.Random(4)
    for i in range(7):
        a = 2 * math.pi * i / 7
        cx, cy = (0.032 * math.cos(a), 0.032 * math.sin(a)) if i else (0, 0)
        k = 1.9 + rng.uniform(-0.3, 0.4)
        L = 0.5 + rng.uniform(-0.05, 0.05)
        path = [(cx, y + cy, z - 0.42), (cx * k, y + cy * k * 1.2, z - 0.42 - L * 0.45), (cx * k * 1.3, y + cy * k * 1.5 - 0.02, z - 0.42 - L)]
        d.add("cord", tube(path, [0.02, 0.031, 0.027], 5), pivot="Tassel", tone=0.7 + 0.1 * (i % 4))
    t = f(1089, 591)
    d.point("EdgeBase", (0, *f(350, 679))).point("EdgeTip", (0, *t)).point("Tip", (0, *t)).point("Gem", (0, G + 0.09, 0))
    return d


# ── W2: ORBIT ─────────────────────────────────────────────────────────────────
def shard(cx, cz, L, w, turn, y=0.0, d=None):
    """a floating splinter in the Y-Z plane, `turn` degrees from +Y"""
    return gem(d or w * 0.8, L, w, 4, low=0.4).rot("y", 20).rot("x", turn).move(y, cx, cz)


def arc_rock(r, w, t, a0, a1, n, seed, axis_at=(0, 0, 0)):
    """a broken piece of a stone ring in the Y-Z plane, its ends pointed, its rim chipped"""
    rng = random.Random(seed)
    rings = []
    for i in range(n + 1):
        u = i / n
        a = math.radians(a0 + (a1 - a0) * u)
        k = 0.05 if i in (0, n) else min(1.0, 0.55 + 1.5 * min(u, 1 - u))
        ro = r + w / 2 * k + rng.uniform(-0.02, 0.03) * (0 if i in (0, n) else 1)
        ri = r - w / 2 * k + rng.uniform(-0.03, 0.02) * (0 if i in (0, n) else 1)
        rm = (ro + ri) / 2 + rng.uniform(-0.03, 0.03) * k
        c, s = math.cos(a), math.sin(a)
        tt = t * k * rng.uniform(0.85, 1.1)
        rings.append([[0, ro * c, ro * s], [tt, rm * c, rm * s], [0, ri * c, ri * s], [-tt, rm * c, rm * s]])
    return loft(rings).move(*axis_at), rings


def orbit():
    d = Design("orbit", hold="pole")
    d.col("steel", (232, 216, 196), "SmoothPlastic", 0.06).col("edge", (255, 248, 236)).col("dark", (78, 58, 138)).col("grip", (62, 48, 104)).col("glow", (208, 170, 255), "Neon")
    K = 155
    T = Trace((574, 296), K)
    t = 0.085
    ups = [(388, 288), (345, 289), (318, 283), (298, 270), (283, 252), (272, 238), (256, 233), (231, 230), (194, 222), (226, 237), (243, 244), (260, 250), (272, 262), (284, 276), (308, 296), (330, 302), (388, 302)]
    prong = plate(T(*ups), 0.035, t, 0.045)
    horn2 = plate(T((292, 243), (287, 232), (286, 212), (276, 200), (262, 193), (267, 212), (264, 234), (276, 246)), 0.025, t * 0.9, 0.04)
    trim = plate(T((288, 238), (298, 254), (318, 264), (333, 262), (348, 250), (342, 267), (368, 283), (340, 284), (312, 277), (296, 263)), 0.02, 0.06, 0.03)
    barb = plate(T((230, 240), (243, 246), (249, 276), (238, 262), (232, 256)), 0.012, 0.05, 0.02)
    iv = prong + horn2 + trim + barb
    d.add("steel", iv + iv.scale(1, 1, -1), wear={"to": "edge", "w": 0.018})
    web = plate(T((236, 220), (252, 232), (285, 268), (268, 292), (250, 296), (246, 262)), 0.03, 0.05, 0.02)
    tip = horn([(0, y, z) for y, z in T((276, 236), (268, 214), (256, 196), (233, 186))], [0.12, 0.13, 0.09, 0.004], [0.1, 0.1, 0.07, 0.004])
    arcA = horn([(0, y, z) for y, z in T((262, 236), (246, 218), (226, 205), (205, 202))], [0.16, 0.16, 0.12, 0.004], [0.13, 0.13, 0.1, 0.004])
    arcB = horn([(0, y, z) for y, z in T((268, 372), (246, 390), (222, 406), (190, 417))], [0.18, 0.18, 0.12, 0.004], [0.13, 0.13, 0.1, 0.004])
    spine_ = plate(T((382, 283), (330, 278), (300, 262), (290, 250), (300, 268), (330, 290), (382, 293)), 0.01, 0.055, 0.04)
    d.add("dark", web + web.scale(1, 1, -1) + tip + tip.scale(1, 1, -1) + arcA + arcB + spine_ + spine_.scale(1, 1, -1), wear={"to": "glow", "w": 0.012, "least": 0.12, "angle": 40, "most": 26})
    # the heart of the crown
    fr, hl = T((262, 296), (290, 268), (322, 296), (290, 324)), T((270, 296), (290, 282), (317, 296), (290, 310))
    m = T((266, 296), (290, 275), (319, 296), (290, 317))
    d.add("steel", relief(fr, [(p[0], p[1], 0.15) for p in m], [(i, (i + 1) % 4) for i in range(4)] + [(i, ("o", i)) for i in range(4)], [hl], rim=0.08, hole_rim=0.11), wear={"to": "edge", "w": 0.018})
    c = T((291, 296))
    d.add("glow", needle_gem(c[0], 0, 0.145, 0.088, 0.1, 0.05))
    d.add("steel", gem(0.12, 0.22, 0.14, 4).move(y=T((252, 296))[0]), wear={"to": "edge", "w": 0.016})
    # the shaft
    P = lambda *p: [((574 - x) / K, r / K) for x, r in reversed(p)]
    d.add("steel", lathe(P((380, 13), (394, 28), (400, 24), (406, 19), (409, 20), (412, 17), (418, 17)), 8), wear={"to": "edge", "w": 0.018})
    d.add("steel", lathe(P((500, 17), (506, 17), (508, 14), (516, 24), (526, 14)), 8), wear={"to": "edge", "w": 0.018})
    y0, y1 = (574 - 502) / K, (574 - 416) / K
    g = grip(y1 - y0, 0.092, 5, 10, y0=y0)
    d.add("grip", g)
    a, b = (574 - 600) / K, (574 - 524) / K
    d.add("grip", grip(b - a, 0.08, 3, 8, y0=a), tone=0.9)
    d.add("steel", lathe(P((590, 6), (602, 10.5), (668, 10.5), (688, 11), (708, 10.5), (760, 10.5), (770, 12)), 8))
    # the lower crest
    n1 = T((688, 296))[0]
    d.add("steel", relief([(n1 - 0.17, 0), (n1, -0.12), (n1 + 0.17, 0), (n1, 0.12)], [(n1 - 0.11, 0, 0.1), (n1, -0.075, 0.1), (n1 + 0.11, 0, 0.1), (n1, 0.075, 0.1)], [(i, (i + 1) % 4) for i in range(4)], rim=0.05), wear={"to": "edge", "w": 0.014})
    d.add("glow", needle_gem(n1, 0, 0.09, 0.055, 0.1, 0.022))
    cr = T((784, 296), (820, 268), (830, 262), (846, 280), (882, 296), (846, 312), (830, 330), (820, 324))
    ci = T((806, 296), (833, 276), (862, 296), (833, 316))
    d.add("steel", relief(cr, [(p[0], p[1], 0.115) for p in ci], [(i, (i + 1) % 4) for i in range(4)] + [(0, ("o", 0)), (1, ("o", 2)), (2, ("o", 4)), (3, ("o", 6))], rim=0.045), wear={"to": "edge", "w": 0.018})
    c2 = T((833, 296))[0]
    d.add("glow", needle_gem(c2, 0, 0.15, 0.1, 0.108, 0.04))
    wing = plate(T((742, 296), (758, 276), (766, 284), (786, 284), (800, 272), (804, 262), (814, 272), (808, 288), (790, 297), (770, 294)), 0.018, 0.075, 0.035)
    d.add("steel", wing + wing.scale(1, 1, -1), wear={"to": "edge", "w": 0.014})
    d.add("dark", plate(T((744, 296), (775, 286), (815, 286), (815, 306), (775, 306)), 0.015, 0.05, 0.03))
    # the star, the broken ring and its splinters: they float
    sy = T((173, 296))[0]
    d.pivot("Star", (0, sy, 0), spin=(0, 40, 0), bob=0.03, period=3.4)
    st = star(4, 0.13, 0.42, 0.1, up=0.47)
    d.add("glow", st.move(y=sy).paint(lambda c, n, t: (1.0, 1.0, 1.0) if n[1] * 0.6 + n[2] > 0.1 else (0.74, 0.56, 1.0)), pivot="Star", wear={"w": 0.02, "angle": 20, "tone": (1.0, 1.0, 1.0)})
    d.pivot("RingPivot", (0, sy, 0), sway=(11, 0, 0), bob=0.0, period=6.0)
    for i, (a0, a1, n) in enumerate(((4, 84, 6), (-88, -14, 6))):
        g, rs = arc_rock(0.66, 0.24, 0.1, a0, a1, n, 11 + i, (0, sy, 0))
        d.add("dark", g, pivot="RingPivot", wear={"to": "glow", "w": 0.03, "angle": 14, "least": 0.1, "most": 30})
    for x, y, L, w, tn in ((138, 169, 0.42, 0.13, -28), (189, 174, 0.17, 0.06, -18), (22, 287, 0.24, 0.07, 80), (70, 393, 0.29, 0.1, 45), (166, 438, 0.4, 0.13, 11)):
        p = T((x, y))
        d.add("dark", shard(p[0], p[1], L, w, tn), pivot="RingPivot", wear={"to": "glow", "w": 0.009, "angle": 30, "least": 0.05, "most": 8})
    d.point("Star", (0, sy, 0)).point("RingPivot", (0, sy, 0)).point("Tip", (0, sy + 0.8, 0)).point("Gem", (0, c[0], 0)).point("OffGrip", (0, 0.85, 0))
    d.info["view"] = "side"
    d.info["blocks"] = {"steel": 9}
    return d


# ── W5: ECLIPSE ───────────────────────────────────────────────────────────────
def eclipse():
    d = Design("eclipse", hold="hover")
    d.col("steel", (206, 202, 214), "SmoothPlastic", 0.14).col("edge", (244, 240, 250), "SmoothPlastic", 0.1).col("dark", (40, 32, 52), "SmoothPlastic", 0.1).col("glow", (190, 84, 255), "Neon")
    r = 0.36
    core = ico(r, 2)
    rng = random.Random(8)
    # (the faces: dark glass, violet where the fire is close under them)
    hot = [np.array(p) / np.linalg.norm(p) for p in ((-0.5, 0.75, 0.3), (0.4, -0.8, 0.35), (-0.7, -0.2, -0.6), (0.6, 0.35, -0.7), (0.1, -0.1, 1.0))]
    d.pivot("Core", (0, 0, 0), spin=(0, 14, 0), bob=0.05, period=4.0)
    d.info["carry"] = "backFlat"
    d.info["blocks"] = {"steel": 0}
    d.add("dark", core.paint(lambda c, n, t: (1.0, 0.85, 1.0) if max(float(n @ h) for h in hot) > 0.93 else rng.choice([0.62, 0.8, 0.5, 0.95])), pivot="Core")
    warm = Geo(core.v)
    for q in core.f:
        c = np.mean([core.v[i] for i in q], 0)
        k = max(float(c / np.linalg.norm(c) @ h) for h in hot)
        if k > 0.95:
            warm.f.append(q)
            warm.t.append((0.72, 0.62, 0.8) if k > 0.975 else (0.42, 0.36, 0.5))
    d.add("glow", warm.scale(1.004), pivot="Core")
    lv = ico(1.0, 1)
    cs = [np.mean([lv.v[i] for i in q], 0) for q in lv.f]
    cs = [c / np.linalg.norm(c) + np.array([rng.uniform(-0.09, 0.09) for _ in range(3)]) for c in cs]
    cs = [c / np.linalg.norm(c) for c in cs]
    ed = {}
    for fi, q in enumerate(lv.f):
        for i in range(3):
            ed.setdefault((min(q[i], q[(i + 1) % 3]), max(q[i], q[(i + 1) % 3])), []).append(fi)
    cracks = Geo()
    for (a, b), fs in ed.items():
        m = (cs[fs[0]] + cs[fs[1]]) / 2
        near = max(float((m / np.linalg.norm(m)) @ h) for h in hot)
        if rng.random() > 0.25 + 0.9 * max(0, near - 0.35):
            continue
        p, q = cs[fs[0]], cs[fs[1]]
        mid = (p + q) / 2
        mid = mid / np.linalg.norm(mid) + np.array([rng.uniform(-0.05, 0.05) for _ in range(3)])
        mid /= np.linalg.norm(mid)
        w = 0.011 + 0.014 * max(0, near - 0.5)
        cracks += tube([p * (r + 0.001), mid * (r + 0.004), q * (r + 0.001)], [w * 0.7, w, w * 0.7], 4)
    d.add("glow", cracks.tone((1.0, 0.86, 1.0)), pivot="Core")
    # two silver hoops, 40 degrees apart, with cut stars on them and lightning in their faces
    def hoop_set(R, wide, seed, stars):
        g = hoop(R, wide, 0.05, 30)
        gl, st = Geo(), Geo()
        rg = random.Random(seed)
        for k in range(5):
            a0 = rg.uniform(0, 360)
            pts = []
            for j in range(6):
                a = math.radians(a0 + j * 5)
                pts.append((math.cos(a) * (R + 0.026), (1 if j % 2 else -1) * wide * 0.2, math.sin(a) * (R + 0.026)))
            gl += tube(pts, 0.007, 3)
        for a in stars:
            s = star(4, 0.07, 0.145, 0.05, up=0.25)
            e = star(4, 0.036, 0.075, 0.075, up=0.14)
            for q_, grp in ((s, st), (e, gl)):
                q2 = q_.move(x=R + 0.035).rot("y", a)
                grp.v, grp.f, grp.t = (grp + q2).v, (grp + q2).f, (grp + q2).t
        return g, st, gl

    d.pivot("RingPivot", (0, 0, 0), spin=(0, 26, 0), bob=0.05, period=4.0)
    d.pivot("RingPivot2", (0, 0, 0), spin=(8, -20, 0), bob=0.05, period=4.0)
    for (R, wd, sd, sts, tilt, tz), pv in zip(((0.8, 0.11, 3, (250, 45, 160), 17, 9), (0.66, 0.11, 5, (225, 0, 100), 58, -40)), ("RingPivot", "RingPivot2")):
        g, st, gl = hoop_set(R, wd, sd, sts)
        turn = lambda q: q.rot("x", tilt).rot("z", tz)
        d.add("steel", turn(g), pivot=pv, wear={"to": "edge", "w": 0.012, "angle": 24, "least": 0.05}).add("steel", turn(st), pivot=pv, wear={"to": "edge", "w": 0.01}).add("glow", turn(gl), pivot=pv)
    sh = Geo()
    for i, (a, h, L) in enumerate(((15, 0.5, 0.32), (60, -0.42, 0.18), (105, 0.62, 0.17), (150, -0.2, 0.28), (195, 0.3, 0.2), (240, -0.5, 0.3), (290, 0.12, 0.17), (330, -0.55, 0.24))):
        sh += gem(L * 0.36, L, L * 0.3, 4, low=0.4).rot("z", rng.uniform(-30, 30)).rot("x", rng.uniform(-30, 30)).move(math.cos(math.radians(a)) * 0.98, h, math.sin(math.radians(a)) * 0.98)
    d.pivot("Shards", (0, 0, 0), spin=(0, -12, 0), bob=0.09, period=5.0)
    d.add("dark", sh.paint(lambda c, n, t: 1.0 if n[1] > 0 else (1.0, 0.7, 1.0)), pivot="Shards", wear={"to": "glow", "w": 0.009, "least": 0.05, "angle": 30, "most": 26})
    d.point("Core", (0, 0, 0)).point("RingPivot", (0, 0, 0)).point("Tip", (0, 0.8, 0))
    d.info["view"] = "front"
    return d


# ── W3: DAWNBLOOM ─────────────────────────────────────────────────────────────
def petal(path, widths, cup=0.35, thick=0.02, lip=None, vein=True):
    """a petal standing in the X-Y plane (its face to +X), along (r, y) points; its rib raised.
    -> (the petal, its gold lips)"""
    n = len(path)
    P = [np.array([p[0], p[1], 0.0]) for p in path]
    C, L, R_, B = [], [], [], []
    for i in range(n):
        t = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
        t /= max(1e-9, np.linalg.norm(t))
        out = np.array([t[1], -t[0], 0.0])  # (away from the axis)
        w = widths[i] / 2
        C.append(P[i] + out * thick)
        B.append(P[i] - out * thick)
        L.append(P[i] - out * w * cup + np.array([0, 0, -w]))
        R_.append(P[i] - out * w * cup + np.array([0, 0, w]))
    V = C + L + R_ + B
    F = []
    for i in range(n - 1):
        F += [[i, i + 1, 2 * n + i + 1, 2 * n + i], [i + 1, i, n + i, n + i + 1], [3 * n + i + 1, 3 * n + i, 2 * n + i, 2 * n + i + 1], [3 * n + i, 3 * n + i + 1, n + i + 1, n + i]]
    g = Geo(V, F)
    g = outward(g)
    lips = Geo()
    if lip:
        for e in (L, R_):
            lips += tube(e, [lip * (0.75 if i in (0, n - 1) else 1.0) for i in range(n)], 3)
    return g, lips


def round_(g, n, start=0.0):
    out = Geo()
    for k in range(n):
        out += g.rot("y", start + 360 * k / n)
    return out


def dawnbloom():
    d = Design("dawnbloom", hold="rod")
    d.col("steel", (240, 234, 238), "SmoothPlastic", 0.02).col("trim", (244, 190, 88), "SmoothPlastic", 0.12).col("grip", (92, 176, 146)).col("glow", (90, 255, 180), "Neon")
    d.soft.add("steel")
    K = 259
    G = 0.52
    # y of a picture column, the grip stretched to an arm's thickness: 487 is the grip's upper end
    Y = lambda x: (487 - x) / K + G
    prof = lambda *p: [(Y(x), r / K) for x, r in reversed(p)]
    gold = lathe(prof((388, 26), (391, 34), (401, 34), (404, 26), (420, 26), (421, 21)), 10) + lathe(prof((465, 21), (468, 21), (474, 21), (476, 17), (478, 20), (485, 20), (487, 17)), 10)
    d.add("trim", gold, wear=0.014)
    d.add("steel", lathe(prof((418, 21), (440, 19), (466, 17)), 10))
    d.add("grip", grip(2 * G, 0.068, 7, 10, cross=False, lean=0.8, depth=0.2))
    Z = lambda x: (607 - x) / K - G
    pr = lambda *p: [(Z(x), r / K) for x, r in reversed(p)]
    d.add("trim", lathe(pr((607, 17), (610, 21), (616, 21), (618, 17), (620, 21), (628, 21), (630, 17)), 10), wear=0.014)
    d.add("steel", lathe(pr((628, 17), (655, 19), (662, 22)), 10))
    d.add("trim", lathe(pr((655, 24), (665, 28), (672, 18), (682, 10)), 8), wear=0.014)
    # the crest at the foot, a cut mint stone in it
    F = lambda *p: [(Z(x), (267 - y) / K) for x, y in p]
    cr = F((680, 267), (700, 252), (718, 237), (738, 236), (750, 252), (770, 267), (750, 284), (738, 301), (718, 298), (700, 283))
    ci = F((702, 267), (730, 252), (754, 267), (730, 281))
    foot = relief(cr, [(p[0], p[1], 0.11) for p in ci], [(i, (i + 1) % 4) for i in range(4)] + [(0, ("o", 0)), (2, ("o", 5)), (1, ("o", 3)), (3, ("o", 7))], rim=0.03)
    d.add("trim", foot + foot.rot("y", 90).scale(0.8, 1, 0.8), wear=0.013)
    curl = horn([(0, y, z) for y, z in F((676, 262), (694, 246), (708, 238), (709, 226))], [0.05, 0.1, 0.07, 0.004], [0.05, 0.08, 0.05, 0.004])
    d.add("trim", round_(curl, 4), wear=0.01)
    d.add("glow", needle_gem(Z(728), 0, 0.075, 0.05, 0.1, 0.035))
    # under the bloom: a cut stone in gold, white leaves lipped with gold, curling gold horns
    f2 = [(Y(x), (266 - y) / K) for x, y in ((300, 266), (342, 244), (392, 266), (342, 289))]
    g2 = [(Y(x), (266 - y) / K) for x, y in ((320, 266), (342, 255), (368, 266), (342, 278))]
    for a in (0, 90):
        fr = on_face(relief(f2, [(p[0], p[1], 0.05) for p in g2], [(i, (i + 1) % 4) for i in range(4)] + [(i, ("o", i)) for i in range(4)], rim=0.0, two=False), 0.085)
        d.add("trim", fr.rot("y", a), wear=0.011)
        d.add("glow", needle_gem(Y(343), 0, 0.075, 0.036, 0.13, 0.025).rot("y", a))
    lf, ll = petal([(0.05, Y(388)), (0.12, Y(368)), (0.19, Y(350)), (0.245, Y(352))], [0.05, 0.15, 0.11, 0.004], lip=0.011)
    d.add("steel", round_(lf, 4, 45)).add("trim", round_(ll, 4, 45), wear=None)
    hn = horn([(x, y, 0) for x, y in ((0.05, Y(335)), (0.14, Y(306)), (0.26, Y(303)), (0.36, Y(322)), (0.44, Y(311)))], [0.06, 0.1, 0.1, 0.07, 0.004], [0.06, 0.08, 0.08, 0.05, 0.004])
    d.add("trim", round_(hn, 6, 30), wear=0.012)
    # the bloom: six wide petals thrown open, six clasping the stone with gold claws, six small ones
    wide, wl = petal([(0.05, Y(300)), (0.2, Y(292)), (0.37, Y(276)), (0.5, Y(246)), (0.57, Y(210)), (0.61, Y(168))], [0.1, 0.26, 0.38, 0.35, 0.21, 0.01], cup=0.3, lip=0.019)
    d.add("steel", round_(wide, 6)).add("trim", round_(wl, 6))
    cl, ll = petal([(0.05, Y(292)), (0.16, Y(262)), (0.27, Y(222)), (0.345, Y(180)), (0.35, Y(135)), (0.29, Y(105))], [0.08, 0.17, 0.23, 0.21, 0.14, 0.05], cup=0.4, lip=0.021)
    claw = horn([(0.33, Y(150), 0), (0.31, Y(112), 0), (0.25, Y(86), 0)], [0.05, 0.08, 0.004], [0.06, 0.09, 0.004]) + horn([(0.29, Y(100), 0), (0.32, Y(88), 0), (0.36, Y(76), 0)], [0.06, 0.05, 0.004], [0.06, 0.04, 0.004])
    d.add("steel", round_(cl, 6, 30)).add("trim", round_(ll, 6, 30)).add("trim", round_(claw, 6, 30), wear=0.012)
    sm, sl = petal([(0.04, Y(306)), (0.15, Y(284)), (0.24, Y(254)), (0.32, Y(218))], [0.1, 0.24, 0.19, 0.005], cup=0.3, lip=0.015)
    d.add("steel", round_(sm, 6, 30)).add("trim", round_(sl, 6, 30))
    # the stone, floating in the flower, two rings of light round it
    cy = Y(153)
    d.pivot("Core", (0, cy, 0), spin=(0, 30, 0), bob=0.05, period=3.6)
    d.add("glow", gem(0.24, 0.54, 0.24, 6, low=0.5).move(y=cy).paint(lambda c, n, t: (1, 1, 1) if n[0] > 0.3 else 0.8 if n[2] > 0 else (0.7, 0.86, 0.8)), pivot="Core", wear={"w": 0.012, "tone": (1.0, 1.0, 1.0), "angle": 10})
    d.pivot("RingPivot", (0, cy, 0), spin=(0, -50, 0), bob=0.05, period=3.6)
    d.add("glow", hoop(0.2, 0.018, 0.018, 26, 0, 300).rot("z", 9).move(y=cy + 0.06) + hoop(0.21, 0.016, 0.016, 26, 90, 400).rot("x", 8).move(y=cy - 0.12), pivot="RingPivot", tone=(1.0, 1.0, 1.0))
    d.point("Core", (0, cy, 0)).point("Tip", (0, cy + 0.35, 0)).point("Gem", (0.13, Y(343), 0)).point("RingPivot", (0, cy, 0))
    return d


# ── W5: SERAPH ────────────────────────────────────────────────────────────────
def seraph():
    """an open book: its spine up +Y, its covers thrown back to 125 degrees, the reader's side +X"""
    d = Design("seraph", hold="hover")
    d.col("steel", (226, 216, 208), "SmoothPlastic", 0.03).col("trim", (244, 190, 92), "SmoothPlastic", 0.12).col("page", (120, 255, 172), "Neon").col("wing", (222, 238, 222)).col("leaf", (52, 150, 104)).col("glow", (96, 255, 168), "Neon")
    d.soft |= {"steel", "wing"}
    d.info["carry"] = "backFlat"
    K = 262
    W, H = 0.98, 0.62  # one cover: how wide, how tall
    # (a cover is modelled flat: u from the spine outward along +Z, y up, its outer face to +X)
    f = lambda *p: [((262 - y - 45) / K * 1.0, (x) / K) for x, y in p]
    cover = [(-H / 2, 0.05), (H / 2, 0.05), (H / 2 + 0.03, W - 0.04), (H / 2 - 0.05, W), (-H / 2 + 0.06, W - 0.05)]
    c = plate(cover, 0.02, 0.04, 0.03)
    rim = tube([(0.044, y, z) for y, z in inset(cover, 0.05)], 0.011, 4, closed=True)
    # the gold corners, each with its green stone
    top = [(H / 2 + 0.05, W - 0.29), (H / 2 + 0.05, W - 0.17), (H / 2 + 0.1, W - 0.17), (H / 2 + 0.13, W + 0.08), (H / 2 - 0.2, W + 0.0), (H / 2 - 0.13, W - 0.06), (H / 2 - 0.06, W - 0.12), (H / 2 - 0.07, W - 0.24)]
    low = [(-H / 2 - 0.02, W - 0.3), (-H / 2 - 0.05, W - 0.04), (-H / 2 + 0.16, W + 0.0), (-H / 2 + 0.17, W - 0.05), (-H / 2 + 0.05, W - 0.11), (-H / 2 + 0.05, W - 0.25)]
    corner = plate(top, 0.022, 0.085, 0.065) + plate(low, 0.018, 0.07, 0.055)
    st = on_face(relief([(H / 2 + 0.045, W - 0.1), (H / 2 + 0.06, W + 0.01), (H / 2 - 0.09, W - 0.03)], [(H / 2 + 0.005, W - 0.04, 0.02)], [], rim=0.0, two=False), 0.085)
    # gold scrolls between the wing and the rim, and by the spine
    sc = Geo()
    for path, w in (([(H / 2 - 0.09, W - 0.13), (H / 2 - 0.2, W - 0.2), (H / 2 - 0.3, W - 0.17), (-0.02, W - 0.21), (-0.12, W - 0.22), (-H / 2 + 0.1, W - 0.3)], [0.012, 0.04, 0.02, 0.03, 0.026, 0.004]),
                    ([(H / 2 - 0.02, 0.2), (H / 2 - 0.1, 0.26), (H / 2 - 0.2, 0.22), (0.0, 0.13), (-0.14, 0.15), (-H / 2 + 0.03, 0.09)], [0.05, 0.05, 0.03, 0.03, 0.022, 0.03]),
                    ([(H / 2 - 0.02, 0.18), (H / 2 - 0.08, 0.13), (H / 2 - 0.14, 0.16)], [0.02, 0.03, 0.004])):
        sc += horn([(0.05, y, z) for y, z in path], w, [0.03] * len(path))
    # the wing: long feathers, each edged with green
    fe, eg = Geo(), Geo()
    base = np.array([-0.1, 0.16])
    for i, (a, L, w) in enumerate(((48, 0.72, 0.1), (32, 0.68, 0.11), (16, 0.6, 0.11), (2, 0.5, 0.1), (-14, 0.38, 0.09), (-32, 0.27, 0.08))):
        t = np.array([math.sin(math.radians(a)), math.cos(math.radians(a))])
        n_ = np.array([t[1], -t[0]])
        b = base + n_ * (0.16 - 0.055 * i)
        tip = base + t * L
        o = [tuple(b), tuple(b + (tip - b) * 0.5 + n_ * w * 0.75), tuple(tip), tuple(b + (tip - b) * 0.55 - n_ * w * 0.5), tuple(b - n_ * w * 0.4)]
        mm = b + (tip - b) * 0.5 + n_ * w * 0.1
        fe += on_face(relief(o, [(mm[0], mm[1], 0.02)], [(0, ("o", 0)), (0, ("o", 2))], rim=0.004, two=False), 0.05 + 0.006 * (5 - i), two=False)
        k = [tuple(np.array(p) - n_ * 0.022 + t * 0.012) for p in o]
        eg += on_face(relief(k, [], [], rim=0.004, two=False), 0.046 + 0.006 * (5 - i), two=False)
    # the pages: three curling wedges of light on the reader's side (-X of a cover)
    pg = Geo()
    for i, (lift, top_, wid) in enumerate(((0.1, 0.2, 0.92), (0.2, 0.26, 0.86), (0.33, 0.33, 0.76))):
        R_ = []
        for u in (0, 0.2, 0.45, 0.72, 1.0):
            x = -0.04 - lift * math.sin(math.pi * min(1, u * 0.72 + 0.12))
            R_.append((x, 0.04 + wid * u))
        V = [[x, -H / 2 + 0.06, z] for x, z in R_] + [[x, H / 2 + top_ * (0.2 + 0.8 * z / wid) * 0.62, z] for x, z in R_]
        n = len(R_)
        F = [[j, j + 1, n + j + 1, n + j] for j in range(n - 1)]
        F += [q[::-1] for q in F]
        tone = [(0.62, 0.86, 0.7), (0.5, 0.78, 0.6), (0.78, 0.95, 0.84)][i]
        pg += Geo(V, F, [tone] * len(F))
        pg += tube([tuple(v) for v in V[n:]] + [tuple(V[n - 1])], 0.011, 3).tone((1.0, 1.0, 1.0))
        # (writing on the top page: rows of light, a circle)
    top_page = [(-0.04 - 0.33 * math.sin(math.pi * min(1, u * 0.72 + 0.12)), 0.04 + 0.76 * u) for u in (0.25, 0.4, 0.55, 0.7, 0.85)]
    for yy, k0, k1 in ((0.3, 1, 5), (0.22, 0, 4), (0.12, 1, 4), (0.02, 0, 5)):
        pts = [(x - 0.012, yy + 0.01 * (i % 2), z) for i, (x, z) in enumerate(top_page[k0:k1])]
        pg += tube(pts, 0.006, 3).tone((1.0, 1.0, 1.0))
    halves = {}
    for name, g, wear in (("steel", c, {"to": "trim", "w": 0.01, "least": 0.3, "most": 4}), ("trim", rim, None), ("trim", corner, 0.012), ("trim", sc, None), ("glow", st, None), ("wing", fe, None), ("leaf", eg, None), ("page", pg, None)):
        for s in (1, -1):
            h = g if s > 0 else g.scale(1, 1, -1)
            h = h.rot("y", -27.5 * s).move(x=0.02)
            d.add(name, h, wear=wear, tone=None)
    # the spine: a round back in three flats, gold caps, a long star with a mint stone
    d.add("steel", box(0.12, H + 0.02, 0.2, 0.045).move(x=0.05), wear={"to": "trim", "w": 0.012, "least": 0.3})
    d.add("trim", box(0.17, 0.08, 0.27, 0.05).move(x=0.05, y=H / 2 + 0.02) + box(0.17, 0.09, 0.27, 0.05, top=(1, 1)).move(x=0.05, y=-H / 2 - 0.02) + gem(0.12, 0.14, 0.2, 4).move(x=0.05, y=-H / 2 - 0.08), wear=0.013)
    d.add("trim", star(4, 0.035, 0.13, 0.05, up=0.27).move(x=0.125), wear=0.012)
    d.add("glow", gem(0.09, 0.22, 0.07, 4).move(x=0.15))
    # the halo over it and the motes about it
    d.pivot("Halo", (0, 0.66, 0), spin=(0, 24, 0), bob=0.03, period=4.4)
    d.add("trim", hoop(0.34, 0.045, 0.04, 28).move(y=0.68) + star(4, 0.03, 0.05, 0.03, up=0.16).move(x=0.34, y=0.68), pivot="Halo", wear=None)
    d.pivot("Shards", (0, 0, 0), spin=(0, 16, 0), bob=0.07, period=5.0)
    sh = Geo()
    for a, y, L in ((10, 0.5, 0.26), (70, -0.3, 0.3), (130, 0.36, 0.22), (185, -0.42, 0.24), (240, 0.1, 0.2), (300, 0.55, 0.22), (340, -0.2, 0.2)):
        sh += gem(L * 0.36, L, L * 0.36, 4).move(1.12 * math.cos(math.radians(a)), y, 1.12 * math.sin(math.radians(a)))
    d.add("glow", sh, pivot="Shards", wear={"w": 0.008, "tone": (1.0, 1.0, 1.0), "least": 0.05, "most": 40})
    d.point("Spine", (0, 0, 0)).point("Halo", (0, 0.68, 0)).point("Tip", (0, 0.5, 0)).point("Core", (-0.2, 0.2, 0))
    d.info["view"] = "face"
    return d


# ── W3: BASTION ───────────────────────────────────────────────────────────────
LION = [
    # the brow, the muzzle, the jaws (traced from the sheet's lion)
    [(198, 660), (204, 652), (222, 648), (233, 648), (224, 653), (212, 655), (206, 660)], [(177, 675), (192, 662), (200, 663), (190, 669), (197, 673), (188, 675), (194, 680), (186, 681), (190, 690), (192, 699), (183, 692)],
    [(210, 664), (216, 659), (226, 658), (220, 666)], [(188, 683), (200, 682), (212, 686), (218, 696), (214, 709), (204, 719), (198, 712), (207, 714), (211, 705), (211, 695), (203, 687), (192, 688)],
    [(197, 718), (206, 722), (214, 719), (222, 709), (236, 701), (243, 690), (243, 671), (247, 680), (245, 698), (228, 710), (218, 722), (214, 735), (203, 728)],
    # the mane
    [(204, 653), (206, 643), (214, 633), (224, 629), (218, 638), (212, 650)], [(219, 645), (222, 634), (232, 626), (244, 621), (241, 625), (262, 622), (278, 617), (271, 629), (262, 636), (258, 630), (240, 632), (228, 638)],
    [(238, 650), (252, 641), (270, 634), (288, 634), (303, 642), (309, 653), (296, 644), (280, 645), (268, 641), (254, 650), (250, 658), (257, 678), (247, 667), (240, 661), (246, 655)],
    [(262, 656), (282, 653), (303, 659), (316, 670), (326, 682), (317, 680), (316, 708), (311, 690), (301, 672), (284, 661)], [(264, 673), (285, 681), (299, 697), (305, 715), (300, 731), (286, 745), (293, 725), (293, 708), (284, 692)],
    [(267, 688), (279, 699), (283, 715), (278, 733), (262, 749), (252, 766), (250, 782), (243, 768), (245, 751), (258, 736), (268, 722), (272, 706)], [(265, 705), (262, 718), (248, 733), (234, 742), (229, 764), (224, 750), (227, 737), (240, 724), (238, 733), (252, 722)],
]


def bastion():
    d = Design("bastion", hold="shieldhammer")
    d.col("steel", (56, 74, 136), "SmoothPlastic", 0.06).col("edge", (126, 146, 206)).col("trim", (246, 192, 92), "SmoothPlastic", 0.12).col("grip", (48, 58, 104)).col("glow", (70, 196, 255), "Neon")
    K = 118.7
    cx, cy = 249.5, 726.5
    f = lambda *p: [((cy - y) / K, (x - cx) / K * 0.93) for x, y in p]
    sym = lambda pts: pts + [(2 * cx - x, y) for x, y in reversed(pts)]
    S = Geo()
    parts = []

    def put(group, g, wear=None, tone=None, back=False):
        parts.append((group, g if back else g, wear, tone))

    one = lambda o, b, t, rim, x0=0.0: plate(o, b, t, rim, two=False, base=0.0, cap=rim >= 0.08).move(x=x0)
    base = f(*sym([(249.5, 505), (180, 540), (130, 562), (100, 580), (98, 830), (110, 850), (165, 885), (249.5, 950)]))
    put("steel", one(base, 0.05, 0.13, 0.08), {"to": "edge", "w": 0.02})
    put("steel", one(f(*sym([(249.5, 612), (232, 588), (165, 612), (165, 720), (207, 760), (207, 890), (249.5, 925)])), 0.03, 0.05, 0.02, 0.13), {"to": "edge", "w": 0.016}, 0.82)
    for s in (0, 1):
        m = (lambda p: p) if s == 0 else (lambda p: [(2 * cx - x, y) for x, y in p])
        put("steel", one(f(*m([(163, 724), (207, 762), (207, 822), (163, 786)])), 0.018, 0.045, 0.02, 0.17), {"to": "edge", "w": 0.016})
        put("steel", one(f(*m([(100, 628), (120, 636), (120, 690), (100, 676)])), 0.018, 0.05, 0.02, 0.12), {"to": "edge", "w": 0.014})
        put("steel", one(f(*m([(100, 742), (124, 760), (124, 815), (100, 832)])), 0.018, 0.05, 0.02, 0.12), {"to": "edge", "w": 0.014})
        # the gold: horned shoulders, side rails, slanted clasps, lower blocks, the foot
        horn_ = f(*m([(80, 541), (100, 543), (138, 524), (134, 560), (124, 610), (100, 622), (94, 640), (86, 636)]))
        put("trim", plate(horn_, 0.05, 0.3, 0.2, two=False, cap=True, crown=([(*f(*m([(99, 556)]))[0], 0.36), (*f(*m([(108, 612)]))[0], 0.32)], [(0, 1)])), 0.024)
        put("trim", one(f(*m([(130, 578), (138, 554), (190, 540), (196, 556), (160, 568)])), 0.03, 0.2, 0.13), 0.02)
        put("trim", one(f(*m([(176, 541), (249.5, 495), (249.5, 520), (232, 530), (180, 548)])), 0.03, 0.22, 0.14), 0.022)
        put("trim", one(f(*m([(126, 580), (165, 600), (238, 566), (249.5, 583), (249.5, 612), (230, 584), (165, 612), (126, 594)])), 0.022, 0.23, 0.17), 0.02)
        put("trim", one(f(*m([(108, 625), (124, 617), (139, 629), (139, 712), (122, 700), (122, 638)])), 0.024, 0.2, 0.14), 0.02)
        put("trim", one(f(*m([(91, 680), (155, 729), (155, 777), (91, 736)])), 0.035, 0.3, 0.2), 0.024)
        put("trim", one(f(*m([(125, 750), (142, 764), (143, 806), (125, 822)])), 0.024, 0.19, 0.14), 0.018)
        blk = f(*m([(100, 838), (142, 806), (172, 833), (164, 886), (122, 862), (100, 852)]))
        c0, c1 = f(*m([(140, 814)]))[0], f(*m([(116, 846)]))[0]
        put("trim", plate(blk, 0.035, 0.27, 0.17, two=False, cap=True, crown=([(c0[0] - 0.04, c0[1], 0.31), (c1[0], c1[1], 0.29)], [(0, 1)])), 0.024)
        put("trim", one(f(*m([(168, 864), (216, 902), (206, 928), (160, 890)])), 0.03, 0.2, 0.13), 0.02)
        put("trim", one(f(*m([(249.5, 790), (249.5, 808), (230, 823), (233, 838), (233, 886), (222, 897), (212, 930), (249.5, 958), (249.5, 912), (228, 894), (234, 886), (222, 884), (224, 838), (214, 824)][:0] or [(249.5, 790), (249.5, 810), (232, 825), (235, 838), (235, 884), (230, 896), (222, 886), (224, 838), (214, 824)])), 0.02, 0.24, 0.18), 0.018)
        put("trim", plate(f(*m([(249.5, 914), (230, 896), (210, 926), (249.5, 958)])), 0.022, 0.27, 0.17, two=False, cap=True), 0.022)
    put("trim", plate(f((234, 524), (249.5, 495), (265, 524), (265, 560), (249.5, 584), (234, 560)), 0.05, 0.27, 0.18, two=False, cap=True, crown=([(*f((249.5, 520))[0], 0.33), (*f((249.5, 566))[0], 0.31)], [(0, 1)])), 0.024)
    put("glow", gem(0.13, 0.44, 0.13, 4, waist=0.26).move(y=f((249.5, 865))[0][0]).move(x=0.21), {"w": 0.012, "tone": (1.0, 1.0, 1.0)})
    lion = Geo()
    for sh in LION:
        o = f(*[(2 * cx - x, y) for x, y in sh])
        lion += relief(o, [], [], rim=0.024, two=False)
    put("glow", lion.move(x=0.18), None, (0.82, 1.0, 1.0))
    # behind it: boards, a brass bar to hold
    put("steel", box(0.05, 2.5, 1.7, 0.03).move(x=-0.02), {"to": "edge", "w": 0.014}, 0.6)
    bar = Geo()
    for z in (-0.42, 0.42):
        bar += box(0.24, 0.24, 0.16, 0.04).move(x=-0.13, z=z) + box(0.06, 0.5, 0.13, 0.03).move(x=-0.06, z=z)
    put("trim", bar, 0.014)
    put("grip", grip(0.72, 0.07, 6, 8).rot("x", 90).move(x=-0.2))
    for group, g, wear, tone in parts:
        d.add(group, g, "L", wear=wear, tone=tone)
    # (bowed: its sides swept back round the arm)
    for key, g in d.groups.items():
        for p in g.v:
            p[0] -= 0.16 * p[2] ** 2
    # ── the hammer ──
    K = 145
    G = 0.52
    T = Trace((570, 708), K, y=(0, -1), edge=(-1, 0))
    up = lambda g: g.move(y=G)
    hy = (708 - 609) / K
    hx = 0.33
    prism = lambda secs: loft([[[-hx * k + c * k, h * k, z], [hx * k - c * k, h * k, z], [hx * k, h * k - c * k, z], [hx * k, -h * k + c * k, z], [hx * k - c * k, -h * k, z], [-hx * k + c * k, -h * k, z], [-hx * k, -h * k + c * k, z], [-hx * k, h * k - c * k, z]] for z, k, h, c in secs])
    zz = lambda x: (x - 570) / K
    h0 = 52 / K
    d.add("steel", up(prism([(zz(510), 1, h0, 0.07), (zz(630), 1, h0, 0.07)]).move(y=hy)), "R", wear={"to": "edge", "w": 0.018})
    for s in (1, -1):
        m = (lambda g: g) if s > 0 else (lambda g: g.scale(1, 1, -1))
        d.add("steel", up(m(prism([(zz(628), 1.0, h0, 0.07), (zz(644), 1.24, h0, 0.1), (zz(655), 1.18, h0, 0.09)])).move(y=hy)), "R", wear={"to": "edge", "w": 0.018})
        d.add("trim", up(m(prism([(zz(652), 1.18, h0, 0.09), (zz(658), 1.2, h0, 0.1), (zz(674), 1.02, h0, 0.09), (zz(685), 0.9, h0, 0.08)])).move(y=hy)), "R", wear=0.02)
        br = [(594, 570), (614, 570), (614, 588), (625, 600), (614, 612), (612, 652), (598, 652), (602, 640), (604, 612), (606, 588), (596, 582)]
        d.add("trim", up(m(on_face(plate(T(*br), 0.018, 0.05, 0.03, two=False), hx))), "R", wear=0.014)
        d.add("glow", up(m(on_face(box(0.03, 0.03, 0.22, 0.008).move(y=hy, z=zz(636)), hx * 1.17) + on_face(ico(0.02, 0).move(y=hy, z=zz(602)), hx))), "R")
    cap = T((558, 588), (558, 566), (545, 558), (570, 536), (595, 558), (582, 566), (582, 588), (570, 592))
    d.add("trim", up(plate(cap, 0.03, hx + 0.07, hx + 0.02)), "R", wear=0.018)
    d.add("trim", up(plate(T((559, 634), (581, 634), (584, 662), (570, 672), (556, 662)), 0.03, hx + 0.06, hx + 0.02)), "R", wear=0.018)
    oc = [(hy + 0.17 * math.cos(math.radians(a)), 0.17 * math.sin(math.radians(a))) for a in range(0, 360, 45)]
    oi = [(hy + 0.125 * math.cos(math.radians(a)), 0.125 * math.sin(math.radians(a))) for a in range(0, 360, 45)]
    d.add("edge", up(on_face(plate(oc, 0.02, 0.09, 0.05, [oi], two=False), hx)), "R")
    d.add("glow", up(on_face(relief(oi, [(hy, 0, 0.09)], [], rim=0.05, two=False), hx)), "R", tone=(0.5, 0.75, 0.95))
    d.add("glow", up(on_face(star(4, 0.03, 0.1, 0.03, up=0.1).move(x=0.085, y=hy), hx)), "R", tone=(1.0, 1.0, 1.0))
    P = lambda *p: [((708 - y) / K + G, r / K) for r, y in reversed(p)]
    d.add("trim", lathe(P((30, 664), (36, 668), (36, 676), (26, 684)), 8) + lathe(P((22, 688), (24, 692), (24, 703), (20, 709)), 8), "R", wear=0.016).add("steel", lathe(P((24, 682), (20, 690)), 8), "R")
    d.add("grip", grip(2 * G, 0.115, 6, 10), "R")
    Q = lambda *p: [((818 - y) / K - G, r / K) for r, y in reversed(p)]
    d.add("trim", lathe(Q((18, 817), (21, 821), (21, 830), (18, 834)), 8) + lathe(Q((26, 845), (32, 849), (32, 857), (26, 863)), 8) + lathe(Q((14, 882), (9, 886)), 8), "R", wear=0.014)
    d.add("steel", lathe(Q((19, 832), (26, 846)), 8) + lathe(Q((27, 861), (12, 884)), 8), "R", wear={"to": "edge", "w": 0.013})
    d.add("glow", needle_gem((818 - 873) / K - G, 0, 0.06, 0.05, 0.13, 0.02), "R")
    d.point("ShieldFace", (0.25, 0, 0), "L").point("HammerCore", (0, hy + G, 0), "R").point("StrikeFace", (0, hy + G, -0.8), "R").point("Tip", (0, hy + G + 0.4, 0), "R").point("EdgeTip", (0, hy + G, -0.8), "R").point("EdgeBase", (0, G + 0.1, 0), "R")
    d.info["view"] = "faceup"
    return d


# ── W6: IRON VOW ──────────────────────────────────────────────────────────────
def iron_vow():
    d = Design("iron_vow", hold="maul")
    d.col("steel", (74, 72, 88), "SmoothPlastic", 0.06).col("edge", (156, 152, 172), "SmoothPlastic", 0.08).col("trim", (232, 178, 92), "SmoothPlastic", 0.12).col("grip", (56, 48, 54)).col("glow", (255, 206, 96), "Neon")
    K = 212
    G = 1.1
    # (y of a picture column: the head's foot, x = 292, sits above the grip; z of a row: 262 is the middle)
    F = lambda *p: [((292 - x) / K + 1.72, (262 - y) / K * 0.93) for x, y in p]
    D = 0.42  # half how deep the head is
    box8 = lambda x0, x1, y0, y1, hx, ch=0.04: (lambda a, b: box(hx * 2, abs(b[0] - a[0]), abs(b[1] - a[1]), ch).move(0, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2))(*F((x0, y0), (x1, y1)))
    d.add("steel", box8(54, 288, 120, 400, D - 0.05))
    face = lambda g: on_face(g, D - 0.05)
    # the ribs between the niches
    rb = Geo()
    for x in (67, 117, 223, 277):
        for y0, y1 in ((160, 236), (300, 376)):
            a, b = F((x - 3, y0), (x + 3, y1))
            rb += face(box(0.07, abs(a[0] - b[0]) * 1.7, abs(a[1] - b[1]), 0.01).move(0, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2))
    d.add("steel", rb, tone=0.9)
    # the shoulders: beams, corner spires, stepped blocks above and below
    for s in (1, -1):
        m = (lambda g: g) if s > 0 else (lambda g: g.scale(1, 1, -1))
        d.add("steel", m(box8(60, 286, 118, 148, D + 0.03) + box8(74, 280, 92, 120, D - 0.04) + box8(100, 256, 68, 94, D - 0.1)), wear={"to": "trim", "w": 0.018, "least": 0.4})
        d.add("steel", m(box8(98, 246, 66, 86, D - 0.06, 0.06)), wear={"to": "edge", "w": 0.016})
        for x in (55, 288):
            for sx in (1, -1):
                y0, z0 = F((x, 122))[0]
                sp = loft([ring_pts(0.13, 0.13, 0, 4, 0.0), ring_pts(0.15, 0.15, 0.09, 4, 0.0), ring_pts(0.155, 0.155, 0.13, 4, 0.0), ring_pts(0.004, 0.004, 0.34, 4, 0.0)]).rot("x", 90 if False else 0)
                sp = Geo([[p[0], p[2], p[1]] for p in sp.v], sp.f, sp.t)
                sp = outward(sp)
                low = Geo([[p[0], p[1], -p[2] * 0.85] for p in sp.v], sp.f, sp.t)
                d.add("steel", m((sp + outward(low)).move(sx * (D - 0.02), y0, z0 - 0.06)), wear={"to": "trim", "w": 0.016, "least": 0.2})
        # the lit window in its gothic arch, twin gold posts beside it
        arch = [(136, 148), (136, 92), (142, 74), (170, 34), (198, 74), (204, 92), (204, 148)]
        glass = [(154, 136), (154, 96), (160, 80), (170, 66), (180, 80), (187, 96), (187, 136)]
        d.add("steel", m(face(plate(F(*arch), 0.03, 0.17, 0.12, [F(*glass)], two=False, hole_bevel=0.03).move(x=0.05))), wear={"to": "trim", "w": 0.014, "angle": 22})
        d.add("glow", m(face(relief(F(*glass), [], [], rim=0.1, two=False))), tone=(1.0, 0.86, 0.55))
        bars = [F((170, 66), (170, 136)), F((162, 84), (162, 136)), F((178, 84), (178, 136)), F((154, 98), (187, 98)), F((154, 117), (187, 117)), F((162, 84), (170, 98)), F((178, 84), (170, 98))]
        d.add("trim", m(face(ribs([[(0.104, *a), (0.104, *b)] for a, b in bars], 0.014, 0.012, two=False))), tone=0.8)
        roof = plate(F((132, 80), (170, 20), (208, 80), (196, 70), (170, 34), (144, 70)), 0.018, D + 0.12, D + 0.06)
        d.add("steel", m(roof), wear={"to": "edge", "w": 0.016})
        top = F((182, 12))[0]
        d.add("steel", m(outward(loft([[[-0.17, F((140, 60))[0][0], F((0, 58))[0][1]], [0.17, F((140, 60))[0][0], F((0, 58))[0][1]], [0.17, F((214, 60))[0][0], F((0, 58))[0][1]], [-0.17, F((214, 60))[0][0], F((0, 58))[0][1]]], [[-0.004, top[0], top[1]], [0.004, top[0], top[1]], [0.004, top[0] - 0.004, top[1]], [-0.004, top[0] - 0.004, top[1]]]]))), wear={"to": "trim", "w": 0.014})
        for x in (124, 216):
            a, b = F((x - 9, 112), (x + 9, 156))
            py, pz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            post = box(0.2, 0.085, abs(a[1] - b[1])).move(D + 0.03, py, pz) + gem(0.2, 0.2, 0.11, 4, low=0.3).rot("x", 90).move(D + 0.03, py, pz + 0.17)
            d.add("trim", m(post + post.scale(-1, 1, 1)), wear=0.013)
        # hooded watchers in the niches
        for x in (88, 254):
            robe = F((x - 12, 246), (x - 13, 188), (x - 9, 172), (x, 161), (x + 9, 172), (x + 13, 188), (x + 12, 246))
            hood = F((x, 176))[0]
            r = relief(robe, [(hood[0], hood[1], 0.05), (*F((x, 200))[0], 0.12), (*F((x, 244))[0], 0.1), (*F((x - 6, 244))[0], 0.07), (*F((x + 6, 244))[0], 0.07), (*F((x, 165))[0], 0.1)], [(1, 2), (1, 0)], rim=0.03, two=False)
            d.add("edge", m(face(r)), tone=0.72)
            d.add("trim", m(face(ribs([[(0.045, *q) for q in F((x - 9, 176), (x - 7, 168), (x, 160), (x + 7, 168), (x + 9, 176))], [(0.125, *F((x, 200))[0]), (0.105, *F((x, 244))[0])]], 0.014, 0.014, two=False))))
            dk = F((x - 4, 181), (x - 4, 173), (x, 168), (x + 4, 173), (x + 4, 181))
            d.add("steel", m(face(relief(dk, [], [], rim=0.105, two=False))), tone=0.35)
    # the cross: four gilded arms bent out round the burning heart
    seg = lambda *p: F(*p)
    cr = Geo()
    q1 = [(152, 262 - 118), (138, 262 - 82), (138, 262 - 60), (152, 262 - 68), (152, 262 - 32), (128, 262 - 6), (118, 262 - 24), (92, 262 - 16), (56, 262 - 2), (56, 262 + 2 - 12 + 10), (96, 262 - 4), (120, 262 - 2), (134, 262 - 2), (166, 262 - 34), (166, 262 - 118)]
    q1 = [(170, 142), (138, 178), (138, 222), (118, 238), (90, 250), (58, 256), (44, 270), (60, 270), (96, 262), (126, 255), (152, 228), (152, 184), (170, 164)]
    mz = 262
    for fx in (1, -1):
        for fy in (1, -1):
            o = [((170 + (x - 170) * fx), (mz + 4 + (y - mz - 8) * fy)) for x, y in q1]
            cr += face(plate(F(*o), 0.022, 0.2, 0.12, two=False))
    d.add("steel", cr, tone=1.0, wear={"to": "trim", "w": 0.018, "angle": 24})
    core = F((170, 266))[0]
    d.add("glow", face(star(4, 0.09, 0.56, 0.05, up=0.62).move(x=0.16, y=core[0], z=core[1])), tone=(1.0, 0.85, 0.6))
    d.add("glow", face(star(4, 0.15, 0.2, 0.12, turn=45).move(x=0.16, y=core[0], z=core[1]) + gem(0.3, 0.44, 0.34, 4).move(x=0.16, y=core[0], z=core[1])), tone=(1.0, 1.0, 0.92), wear={"w": 0.014, "tone": (1.0, 1.0, 1.0)})
    # spikes on the crown of the head
    for y in (255, 294):
        a, b = F((50, y), (12, y))
        d.add("steel", horn([(0, a[0] - 0.05, a[1]), (0, (a[0] + b[0]) / 2, a[1]), (0, b[0], b[1])], [0.14, 0.13, 0.004], [0.16, 0.14, 0.004]), wear={"to": "edge", "w": 0.014})
    # the neck, the collars, the wrapped haft in its gold chain, the crowned foot
    Kh = 189
    top_y = 1.74
    P = lambda *p: [(top_y - (x - 292) / Kh, r / Kh) for x, r in reversed(p)]
    d.add("steel", lathe(P((288, 60), (304, 60), (306, 50), (330, 38), (350, 34), (351, 28), (366, 28), (368, 24), (404, 24)), 8), wear={"to": "edge", "w": 0.016})
    d.add("steel", lathe(P((400, 26), (404, 34), (430, 44), (452, 34), (466, 30), (468, 24)), 8), wear={"to": "trim", "w": 0.016})
    for a in (0, 90, 180, 270):
        d.add("trim", star(4, 0.02, 0.05, 0.02, up=0.11).move(x=0.225, y=top_y - (428 - 292) / Kh).rot("y", a))
    hb = -1.62
    g1 = top_y - (466 - 292) / Kh
    d.add("grip", grip(g1 - hb, 0.125, 9, 8, y0=hb, depth=0.09))
    pts = []
    turns = 4.0
    for i in range(65):
        u = i / 64
        pts.append((math.cos(2 * math.pi * turns * u) * 0.155, hb + 0.12 + (g1 - hb - 0.5) * u + (0.0), math.sin(2 * math.pi * turns * u) * 0.155))
    d.add("trim", chain(pts, 0.24, 0.024, 3, 6))
    Q = lambda *p: [(hb - (x - 832) / Kh, r / Kh) for x, r in reversed(p)]
    d.add("steel", lathe(Q((826, 27), (838, 34), (862, 34), (866, 30), (872, 42), (892, 42), (924, 58), (948, 36), (970, 1)), 4, turn=0.0), wear={"to": "trim", "w": 0.018})
    for a in (45, 135, 225, 315):
        d.add("trim", star(4, 0.022, 0.09, 0.022, up=0.17).rot("z", -12).move(x=0.19, y=hb - (916 - 832) / Kh).rot("y", a))
    d.point("StrikeFace", (0, core[0], -1.15)).point("Core", (0, core[0], 0)).point("Tip", (0, F((12, 262))[0][0], 0)).point("EdgeTip", (0, core[0], -1.15)).point("EdgeBase", (0, 1.7, 0)).point("Gem", (D + 0.2, *core)).point("OffGrip", (0, -0.85, 0))
    d.info["view"] = "side"
    return d


# ── W6: AEGIS ─────────────────────────────────────────────────────────────────
def aegis():
    """a pair of great closed fists: worn over the arm's end (0; +Y up the arm, -Y the knuckles; +X the
    back of the hand, turned outward; the thumb toward -Z). The bulk stands outward, clear of the leg"""
    d = Design("aegis", hold="worn")
    d.col("steel", (48, 86, 224), "SmoothPlastic", 0.08).col("edge", (206, 200, 206), "SmoothPlastic", 0.12).col("dark", (52, 50, 66)).col("glow", (104, 214, 255), "Neon")
    # (picture points of the sheet's left fist: 150 to a stud)
    Y, Z = lambda py: (258 - py) / 150, lambda px: (165 - px) / 150
    IN, CH = -0.58, 0.24
    PY, PX, PW = (-0.52, 0.0, 0.6, 1.08), (0.98, 0.94, 0.86, 0.7), (0.86, 0.9, 0.84, 0.66)
    X = lambda y: float(np.interp(y, PY, PX))
    W = lambda y: float(np.interp(y, PY, PW))

    def ring(y, k=0.0):
        x, w = X(y) + k, W(y) + k
        return [[IN, y, -w], [x - CH, y, -w], [x, y, -w + CH], [x, y, w - CH], [x - CH, y, w], [IN, y, w]]

    def on(u, y):
        """a place on the shell: u -1..1 across the back of the hand (+ the outer side), then round
        the corner (1.4) and along the side to the palm (2.4); and the way out from it"""
        x, w, a, sg = X(y), W(y), abs(u), 1 if u > 0 else -1
        if a <= 1:
            return np.array([x, y, u * (w - CH)]), np.array([1.0, 0, 0.42 * sg * max(0, a - 0.75) / 0.25])
        if a <= 1.4:
            k = (a - 1) / 0.4
            return np.array([x - CH * k, y, sg * (w - CH + CH * k)]), np.array([1 - k * 0.58, 0, sg * (0.42 + 0.58 * k)])
        k = a - 1.4
        return np.array([x - CH + (IN - x + CH) * k, y, sg * w]), np.array([0.42 * max(0, 1 - 4 * k), 0, sg * 1.0])

    def band(rows, t=0.1):
        """a silver strap laid on the shell: (u, its lower edge, its upper edge) along it, bevelled"""
        rs = []
        for u, lo, hi in rows:
            r = []
            for f, h in ((0.0, -0.05), (0.0, t * 0.55), (0.24, t), (0.76, t), (1.0, t * 0.55), (1.0, -0.05)):
                q, n = on(u, lo + (hi - lo) * f)
                r.append((q + n / np.linalg.norm(n) * h).tolist())
            rs.append(r)
        return outward(loft(rs))

    # the arm's sleeve, its silver cuff up on the thumb's side
    d.add("dark", box(1.2, 0.62, 1.2, 0.12).move(x=0.02, y=0.92), tone=0.8)
    d.add("edge", box(1.34, 0.24, 0.8, 0.09).move(x=0.02, y=1.12, z=-0.3), wear={"w": 0.014, "least": 0.2})
    d.add("dark", box(1.2, 0.02, 1.0, 0.0).move(x=0.02, y=1.24), tone=0.45)
    # the back of the hand: three blue plates, each lapping the next
    for a, b, k, tn in ((0.42, 1.06, -0.03, 0.9), (-0.12, 0.5, 0.0, 1.0), (-0.52, -0.04, 0.03, 0.9)):
        d.add("steel", outward(loft([ring(a, k), ring((a + b) / 2, k + 0.015), ring(b, k - 0.03)])), tone=None if tn == 1 else tn, wear={"w": 0.013, "least": 0.2, "tone": (1.5, 1.4, 1.2), "most": 12})
    # a blue plate standing up the arm's back
    d.add("steel", plate([(0.8, -0.22), (1.36, -0.16), (1.38, 0.16), (0.8, 0.3)], 0.05, 0.1, 0.06, two=False).move(x=0.62), wear=0.013)
    # the straps: one down from the jewel round the thumb's side, a great chevron, a scalloped one
    # over the knuckles
    d.add("edge", band([(2.3, 0.46, 0.68), (1.9, 0.46, 0.7), (1.5, 0.46, 0.72)]) + band([(0.12, 0.72, 0.98), (-0.3, 0.6, 0.84), (-0.8, 0.44, 0.66), (-1.0, 0.4, 0.6), (-1.4, 0.36, 0.56), (-2.3, 0.36, 0.54)]), wear={"w": 0.014, "least": 0.15})
    d.add("edge", band([(2.3, -0.06, 0.14), (1.4, -0.06, 0.16), (1.0, -0.04, 0.16), (0.56, -0.3, 0.04), (0.02, 0.0, 0.26), (-0.76, -0.06, 0.16), (-1.0, -0.1, 0.1), (-1.4, -0.14, 0.08), (-2.3, -0.14, 0.06)], 0.13), wear={"w": 0.014, "least": 0.15})
    d.add("edge", band([(2.3, -0.56, -0.36), (1.4, -0.58, -0.36), (1.0, -0.6, -0.36), (0.72, -0.44, -0.22), (0.42, -0.52, -0.28), (0.0, -0.38, -0.1), (-0.42, -0.52, -0.28), (-0.72, -0.44, -0.22), (-1.0, -0.6, -0.36), (-1.4, -0.58, -0.38), (-2.3, -0.56, -0.38)], 0.12), wear={"w": 0.014, "least": 0.15})
    # the jewel on the outer side: a silver frame, a cut blue stone in it, a bright arrow cross
    hexa = lambda r: [(r * math.cos(math.radians(a)) * 1.06, r * math.sin(math.radians(a)) * 0.96) for a in range(0, 360, 60)]
    fr = plate(hexa(0.53), 0.05, 0.2, 0.06, [hexa(0.37)], two=False, hole_bevel=0.05)
    pl = relief(hexa(0.38), [(p[0], p[1], 0.12) for p in hexa(0.25)] + [(0, 0, 0.13)], [(i, (i + 1) % 6) for i in range(6)], rim=0.05, two=False)
    facet = (1.5, 1.05, 0.72, 0.6, 0.9, 1.3)
    pl = pl.paint(lambda c, n, t: (0.9, 1.5, 1.14) if n[0] > 0.995 else tuple(facet[int((math.degrees(math.atan2(c[2], c[1])) % 360) // 60)] * k for k in (0.9, 1.15, 1.06)))
    ar = Geo()
    for o in ([(0.28, 0.0), (0.14, 0.075), (0.15, 0.022), (-0.1, 0.022), (-0.13, 0.06), (-0.29, 0.0), (-0.13, -0.06), (-0.1, -0.022), (0.15, -0.022), (0.14, -0.075)], [(0.0, 0.19), (0.075, 0.12), (0.06, 0.05), (0.09, 0.0), (0.06, -0.05), (0.075, -0.12), (0.0, -0.19), (0.03, -0.1), (0.04, 0.0), (0.03, 0.1)]):
        ar += relief(o, [], [], rim=0.02, two=False)
    y0, z0 = 0.58, 0.44
    put = lambda g, x: g.move(x=x).rot("y", -20).move(x=X(y0) - 0.06, y=y0, z=z0)
    d.add("edge", put(fr, 0.0), wear=0.016)
    d.add("steel", put(pl, 0.0), wear={"w": 0.01, "tone": (1.5, 1.7, 1.2)})
    d.add("glow", put(ar, 0.125), tone=(0.9, 1.0, 1.0))
    # the one swept fin, from the frame up past the cuff; its other end down beside the stone
    fin = [(0.86, 0.36), (1.12, 0.3), (1.32, 0.26), (1.72, 0.22), (1.36, 0.1), (1.2, 0.0), (1.12, -0.16), (0.72, -0.16), (0.66, -0.02), (0.92, 0.02)]
    d.add("edge", plate(fin, 0.05, 0.13, 0.05, two=False, base=-0.05).move(x=X(0.8) + 0.03), wear={"w": 0.016, "least": 0.1})
    # runes: a column on the back of the hand, slits of light down the outer side
    tri = [[(0.055, 0.0), (-0.045, 0.05), (-0.045, -0.05), (0.055, 0.0)], [(0.05, 0.045), (-0.05, -0.045), (0.05, -0.045), (0.05, 0.045)], [(0.05, -0.05), (-0.05, 0.05), (0.05, 0.05), (-0.05, -0.05), (0.05, -0.05)]]
    rn = Geo()
    for i in range(3):
        rn += ribs([[(X(0.5 - i * 0.14) + 0.0, y + 0.5 - i * 0.14, z - 0.22) for y, z in tri[i]]], 0.022, 0.03, two=False)
    for y in (-0.26, 0.34):
        g = ribs([[(0, 0.1, 0), (0, -0.12, 0.0)]], 0.05, 0.02, two=False)
        d.add("glow", g.rot("y", -90).move(x=0.4, y=y, z=W(y) + 0.02) + g.rot("y", 90).move(x=0.4, y=y, z=-W(y) - 0.02))
    d.add("glow", rn)
    # THE FIST, the biggest thing: four thick fingers folded under, each two plates and a pad
    zz = [-0.645, -0.215, 0.215, 0.645]
    d.add("dark", box(1.36, 0.5, 1.64, 0.1).move(x=0.12, y=-0.62), tone=0.7)
    for i, z in enumerate(zz):
        dy = 0.05 * abs(i - 1.5) - 0.025
        w = 0.2

        def seg(prof, w, ch=0.045):
            """a finger's joint: its outline in x, y, thick across z, its long edges bevelled"""
            c = np.mean(prof, 0)
            small = [((x - c[0]) * (1 - ch * 2.4) + c[0], (y - c[1]) * (1 - ch * 2.4) + c[1]) for x, y in prof]
            r = lambda pr, zz_: [[x, y + dy, z + zz_] for x, y in pr]
            return outward(loft([r(small, -w), r(prof, -w + ch), r(prof, w - ch), r(small, w)]))

        a = seg([(0.55, -0.42), (0.98, -0.42), (1.12, -0.52), (1.16, -0.86), (1.0, -0.92), (0.55, -0.86)], w)
        b = seg([(0.5, -0.9), (1.0, -0.95), (1.12, -0.9), (1.02, -1.2), (0.86, -1.3), (0.34, -1.3), (0.3, -0.95)], w)
        c = seg([(0.26, -0.8), (0.28, -1.28), (-0.4, -1.2), (-0.56, -1.04), (-0.56, -0.76)], w - 0.01)
        d.add("steel", a, wear={"w": 0.016, "least": 0.1, "tone": (1.6, 1.5, 1.24)})
        d.add("steel", b, tone=0.72, wear={"w": 0.014, "least": 0.12, "tone": (1.2, 1.15, 1.05), "most": 10})
        d.add("dark", c, tone=1.0)
        mk = ribs([[(0, 0.13, -0.015), (0, -0.13, 0.02)], [(0, 0.07, -0.08), (0, 0.01, 0.0), (0, 0.08, 0.075)] if i % 2 else [(0, 0.03, -0.075), (0, 0.06, 0.0), (0, -0.01, 0.07)], [(0, -0.07, -0.06), (0, -0.03, 0.0), (0, -0.09, 0.06)]], 0.026, 0.014, two=False)
        d.add("glow", mk.rot("z", 6.7).move(1.145, -0.69 + dy, z))
    # the thumb, bent down across the first finger's side
    d.add("dark", box(0.44, 0.4, 0.3, 0.07).rot("x", 14).move(0.42, -0.24, -0.98) + box(0.4, 0.42, 0.3, 0.07).rot("x", -6).move(0.5, -0.64, -1.04))
    d.add("steel", box(0.1, 0.34, 0.26, 0.04).rot("x", 14).move(0.66, -0.24, -0.98) + box(0.1, 0.36, 0.26, 0.04).rot("x", -6).move(0.72, -0.64, -1.04), wear={"w": 0.012, "least": 0.15})
    for (lb, grp, pv), g in list(d.groups.items()):
        g = g.scale(1, 1.04, 0.86)
        d.groups[("R", grp, pv)] = g
        d.groups[("L", grp, pv)] = g.scale(-1, 1, 1)
    d.point("KnuckleR", (0.75, -1.2, 0)).point("KnuckleL", (-0.75, -1.2, 0), "L").point("Core", (X(y0) + 0.2, y0, z0)).point("Tip", (0.6, -1.32, 0)).point("EdgeTip", (0.7, -1.2, 0.7)).point("EdgeBase", (0.7, -1.2, -0.7))
    d.info["view"] = "face"
    d.info["pair"] = True
    return d


# ── W2: REDLINE ───────────────────────────────────────────────────────────────
def redline():
    """a bow: +Y and -Y its limbs, -Z the way it shoots, the string behind"""
    d = Design("redline", hold="bow")
    d.col("steel", (60, 56, 72), "SmoothPlastic", 0.06).col("edge", (142, 136, 160)).col("trim", (186, 180, 186), "SmoothPlastic", 0.14).col("grip", (54, 48, 68)).col("glow", (255, 44, 72), "Neon")
    K = 172
    T = Trace((465, 664), K, y=(-1, 0), edge=(0, -1))
    limb = T((330, 700), (322, 694), (296, 682), (262, 686), (228, 702), (197, 733), (172, 736), (146, 744), (124, 760), (110, 774), (100, 770), (92, 780), (84, 742), (100, 734), (128, 720), (166, 695), (200, 668), (231, 648), (236, 653), (262, 648), (290, 634), (303, 617), (281, 613), (308, 596), (350, 584), (393, 577), (374, 596), (361, 616), (366, 630), (382, 638), (404, 640), (396, 652), (376, 662), (346, 668))
    ins = T((318, 640), (270, 664), (214, 684), (190, 706), (150, 716), (112, 748), (326, 610), (356, 640))
    ih = (0.1, 0.09, 0.08, 0.075, 0.07, 0.055, 0.07, 0.08)
    lb = relief(limb, [(p[0], p[1], h) for p, h in zip(ins, ih)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (0, 6), (0, 7)], rim=0.03)
    both = lambda g: g + g.scale(1, -1, 1)
    d.add("steel", both(lb), wear={"to": "edge", "w": 0.018, "angle": 22, "least": 0.12})
    line = lambda pts, x, w: ribs([[(x, *p) for p in T(*pts)]], w, 0.012)
    d.add("glow", both(line([(333, 628), (310, 648), (277, 668), (240, 674), (216, 685), (206, 700), (196, 710), (168, 720)], 0.088, 0.034) + line([(277, 668), (268, 678)], 0.086, 0.026) + line([(182, 698), (170, 716), (156, 730), (142, 737)], 0.074, 0.03) + line([(130, 734), (120, 742), (100, 747)], 0.062, 0.03)))
    # the burning tips
    tp = T((94, 780), (60, 794), (38, 808), (20, 823), (32, 794), (44, 772), (60, 750), (76, 731), (84, 742), (110, 740), (126, 738), (104, 760))
    ti = T((56, 780), (80, 750))
    d.add("glow", both(relief(tp, [(ti[0][0], ti[0][1], 0.1), (ti[1][0], ti[1][1], 0.09)], [(0, 1), (0, ("o", 3)), (1, ("o", 7)), (0, ("o", 0)), (1, ("o", 10))], rim=0.03).paint(lambda c, n, t: 0.75 if n[2] > 0 else 1.0)), wear={"w": 0.016, "angle": 12, "tone": (1.0, 1.0, 1.0)})
    # the silver frame round the hand, the red stone in the middle of it
    fr = T((332, 627), (318, 640), (311, 654), (322, 664), (352, 676), (361, 706), (372, 690), (390, 680), (408, 670), (426, 668), (442, 676), (449, 700), (465, 727), (465, 592), (458, 604), (448, 622), (440, 640), (436, 646), (420, 640), (404, 634), (398, 650), (378, 651), (366, 658), (350, 660), (332, 652), (330, 640))
    g = plate(fr, 0.03, 0.13, 0.075)
    d.add("trim", both(g), wear={"to": None, "w": 0.018, "angle": 20, "least": 0.1})
    gm = T((465, 592), (453, 640), (465, 690), (477, 640))
    d.add("trim", relief(T((465, 586), (446, 642), (465, 700), (484, 642)), [(p[0], p[1], 0.17) for p in T((465, 598), (452, 642), (465, 688), (478, 642))], [(i, (i + 1) % 4) for i in range(4)], rim=0.1), wear=0.014)
    c = T((465, 641))
    d.add("glow", relief(gm, [(c[0], c[1], 0.21)], [(0, ("o", i)) for i in range(4)], rim=0.165), wear={"w": 0.012, "tone": (1.0, 1.0, 1.0), "angle": 12})
    d.add("grip", grip(0.62, 0.085, 5, 8).move(z=T((465, 660))[1]))
    # the string, its horn nocks, an arrow on it
    zs = T((0, 781))[1]
    ys = (465 - 122) / K
    d.add("steel", both(plate(T((92, 776), (110, 773), (126, 779), (126, 784), (112, 788), (102, 789)), 0.012, 0.05, 0.02)), wear={"to": "edge", "w": 0.01})
    d.pivot("String", (0, 0, zs))
    d.add("glow", lathe([(-ys, 0.014), (ys, 0.014)], 5).move(z=zs), pivot="String", tone=(1.0, 0.8, 0.85))
    # (the arrow: along -Z)
    d.pivot("Arrow", (0, 0, zs), rest=(-90, 0, 0))
    Ka = 210
    A = lambda x: (x - 742) / Ka  # (-Z ahead: the nock behind at the string)
    along = lambda g: Geo([[p[0], p[2], p[1]] for p in g.v], [q[::-1] for q in g.f], g.t).move(z=zs)
    ar = lathe([(A(310), 0.02), (A(620), 0.02)], 6) + lathe([(A(265), 0.02), (A(312), 0.02)], 6) + lathe([(A(690), 0.02), (A(745), 0.002)], 6)
    d.add("steel", along(lathe([(A(262), 0.022), (A(742), 0.022)], 6)), pivot="Arrow")
    d.add("trim", along(lathe([(A(280), 0.018), (A(298), 0.055), (A(309), 0.022)], 6) + lathe([(A(240), 0.018), (A(255), 0.04), (A(266), 0.018)], 6) + lathe([(A(608), 0.02), (A(616), 0.042), (A(634), 0.034), (A(640), 0.02)], 6)), pivot="Arrow", wear=0.008)
    hd = [(A(143), 0), (A(232), 0.115), (A(222), 0.055), (A(250), 0.03), (A(250), -0.03), (A(222), -0.055), (A(232), -0.115)]
    hd = relief(hd, [(A(225), 0, 0.035)], [(0, ("o", 0)), (0, ("o", 1)), (0, ("o", 6))], rim=0.006)
    fl = Geo()
    for i in range(3):
        o = [(A(634 + i * 34), 0.02), (A(652 + i * 36), 0.125), (A(676 + i * 38), 0.13), (A(662 + i * 34), 0.02)]
        fl += relief(o, [], [], rim=0.008) + relief(pm(o), [], [], rim=0.008)
    d.add("glow", along(hd), pivot="Arrow", wear={"w": 0.009, "tone": (1.0, 1.0, 1.0), "angle": 10}).add("glow", along(fl), pivot="Arrow", tone=0.62)
    tip = T((20, 823))
    d.point("EdgeTip", (0, *tip)).point("EdgeBase", (0, -tip[0], tip[1])).point("Tip", (0, 0, zs - 2.8)).point("Gem", (0.2, *c)).point("Core", (0, 0, zs))
    d.info["view"] = "bow"
    return d


NAMED = {"rift_fangs": rift_fangs, "kiln": kiln, "night_needle": night_needle, "sunder": sunder, "orbit": orbit, "eclipse": eclipse, "dawnbloom": dawnbloom, "seraph": seraph, "bastion": bastion, "iron_vow": iron_vow, "aegis": aegis, "redline": redline}
REFS = {"rift_fangs": ("W1", (30, 100, 660, 300)), "kiln": ("W1", (0, 640, 690, 880)), "night_needle": ("W4", (20, 90, 1060, 390)), "sunder": ("W4", (10, 550, 1100, 900)), "orbit": ("W2", (10, 130, 890, 460)),
        "redline": ("W2", (10, 560, 900, 910)), "dawnbloom": ("W3", (10, 90, 780, 440)), "bastion": ("W3", (70, 490, 700, 970)), "seraph": ("W5", (80, 80, 670, 470)), "eclipse": ("W5", (110, 540, 630, 960)), "iron_vow": ("W6", (0, 0, 980, 500)), "aegis": ("W6", (30, 550, 620, 990))}


VIEWS = {  # design space to the picture: x right, y up, z to the eye
    "side": np.array([[0, -1, 0], [0, 0, 1], [-1, 0, 0]], float),  # the tip to the left, the edge down
    "up": np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float),  # the tip up, the edge to the left
    "front": np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1]], float),
    "face": np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float),
    "bow": np.array([[0, -1, 0], [0, 0, -1], [1, 0, 0]], float),
    "faceup": np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float),
}


def shapes_of(d, M=None, at=(0, 0, 0), limb=None):
    M = VIEWS[d.info.get("view", "side")] if M is None else M
    out = []
    for (lb, grp, pv), g in d.groups.items():
        if limb and lb != limb:
            continue
        v = np.array(g.v) @ M.T + np.array(at)
        if limb is None and lb == "L" and d.info.get("pair"):
            v = np.array(g.v) @ (np.diag([-1, 1, -1]) @ M.T) + np.array([-1.9, 0, 0])
        elif limb is None and lb == "L" and not d.both:
            v = v + np.array([-2.9, 1.1, 0])
        f = g.f if np.linalg.det(M) > 0 else [q[::-1] for q in g.f]
        out.append((v, f, g.t, d.colours[grp], d.mats[grp]))
    return out


def look(ids, ref_dir, out, px=900, angles=((0, 0), (-35, 25))):
    from wk_quick import auto
    from wk_render import sheet as contact
    from PIL import Image

    tiles = []
    for id in ids:
        d = NAMED[id]().finish()
        ref = REFS.get(id)
        if ref and ref_dir:
            im = Image.open(os.path.join(ref_dir, ref[0] + ".png")).convert("RGB").crop(ref[1])
            tiles.append((im.resize((px, int(px * im.height / im.width)), Image.LANCZOS), id + " (the sheet)"))
        for az, el in angles:
            if d.info.get("flip") or id in ("night_needle", "sunder", "redline"):
                VIEWS["side"] = np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float)
            else:
                VIEWS["side"] = np.array([[0, -1, 0], [0, 0, 1], [-1, 0, 0]], float)
            tiles.append((auto(shapes_of(d), px, None, az, el), "%s: %d triangles, %d parts" % (id, d.tris(), len(d.groups))))
    cols = (1 if ref_dir else 0) + len(angles)
    contact(tiles, cols, px, max(t[0].height for t in tiles), out)
    print("wrote", out)


def everything():
    """every design the game uses: the named weapons, then each family's tiers"""
    import wk_families as F

    out = dict(NAMED)
    own = every()
    # (the second pack's are packed by themselves: pack more)
    out.update({k: v for k, v in own.items() if k not in MORE})
    tier = (1, 2, 3, 4, 4, 5)
    # (a family's own body only where a weapon hasn't its own yet)
    for fam, t in sorted({(x["family"], tier[x["grade"] - 1]) for x in weapon_list() if not x.get("kit") and x["id"] not in own}):
        if fam in F.FAMILY:
            fn = F.FAMILY[fam]

            def make(fn=fn, fam=fam, t=t):
                d = fn(t)
                if fam in F.BOTH:
                    d.both = True
                return d

            out["%s_%d" % (fam, t)] = make
    return out


def tiers(fams, out, px=300):
    """a sheet of families, one row each, the five tiers across (a made-up weapon's colours)"""
    import wk_families as F
    from wk_quick import auto
    from wk_render import sheet as contact

    pal = {1: ((150, 150, 158), (112, 84, 58), (120, 112, 104), (120, 175, 255)), 2: ((176, 182, 194), (84, 58, 44), (150, 140, 120), (255, 150, 70)), 3: ((188, 196, 212), (58, 46, 60), (196, 176, 128), (90, 200, 255)),
           4: ((206, 212, 226), (46, 40, 58), (230, 180, 90), (255, 110, 90)), 5: ((74, 70, 96), (40, 36, 52), (222, 190, 120), (170, 100, 255))}
    tiles = []
    for fam in fams:
        for t in range(1, 6):
            d = F.FAMILY[fam](t).finish()
            c = dict(zip(("blade", "grip", "trim", "glow"), pal[t]))
            for k, v in list(d.colours.items()):
                if isinstance(v, str):
                    b = c[v.rstrip("+-")]
                    d.colours[k] = tuple(x * 0.5 for x in b) if v[-1] == "-" else tuple(x + (255 - x) * 0.45 for x in b) if v[-1] == "+" else b
            M = VIEWS["front"] if d.info.get("view") == "front" else np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float) if d.info.get("view") in ("face", "faceup") else np.array([[0, 0.94, -0.34], [0, 0.34, 0.94], [1, 0, 0]], float) if d.info.get("view") == "bow" else np.array([[0, 0.8, -0.6], [0, 0.6, 0.8], [1, 0, 0]], float)
            tiles.append((auto(shapes_of(d, M), px, px, -28, 14), "%s %d: %d" % (fam, t, d.tris())))
    contact(tiles, 5, px, px, out)
    print("wrote", out)


def weapon_list():
    """every weapon in the game (tools/blender/wk_list.luau, run here when lune is on the PATH)"""
    import json
    import shutil
    import subprocess

    f = os.path.join(OUT, "weapon_list.json")
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
    if shutil.which("lune"):
        subprocess.run(["lune", "run", "tools/blender/wk_list.luau", os.path.relpath(f, root)], cwd=root, check=True)
    return json.load(open(f))


MORE = set()  # the ids of the second pack


def every():
    """each weapon's own maker (wk_each_*.py)"""
    import importlib

    import wk_each

    here = os.path.dirname(os.path.abspath(__file__))
    for k in "sabcdefm":
        if os.path.exists(os.path.join(here, "wk_each_%s.py" % k)):
            importlib.import_module("wk_each_%s" % k)
    was = set(wk_each.EACH)
    for k in "ghijklno":
        if os.path.exists(os.path.join(here, "wk_each_%s.py" % k)):
            importlib.import_module("wk_each_%s" % k)
    MORE.update(set(wk_each.EACH) - was)
    return wk_each.EACH


def clip_head(d, y0):
    """a design's right hand from y0 up (to frame it)"""
    q = Design(d.id, d.hold, d.both)
    q.info, q.colours, q.mats = d.info, d.colours, d.mats
    for (lb, g_, pv), g in d.groups.items():
        fs = [(f, t) for f, t in zip(g.f, g.t) if lb == "R" and max(g.v[i][1] for i in f) > y0]
        used = sorted({i for f, _ in fs for i in f})
        at = {i: k for k, i in enumerate(used)}
        if fs:
            q.groups[(lb, g_, pv)] = Geo([[g.v[i][0], max(y0, g.v[i][1]), g.v[i][2]] for i in used], [[at[i] for i in f] for f, _ in fs], [t for _, t in fs])
    return q


def each(which, out, px=330, cols=6):
    """a sheet of weapons as themselves, in their own colours: a grade's letter, or ids"""
    from wk_quick import auto, fit, paint, view
    from wk_render import sheet as contact

    E = every()
    L = weapon_list()
    if len(which) == 1 and which[0] in list("edcbas"):
        g = "edcbas".index(which[0]) + 1
        rows = [x for x in L if x["grade"] == g and not x.get("kit")]
    else:
        by = {x["id"]: x for x in L}
        rows = [by[i] for i in which]
    tiles = []
    for x in rows:
        if x["id"] not in E:
            continue
        try:
            d = E[x["id"]]().finish()
        except Exception as e:
            import traceback

            traceback.print_exc(limit=-3)
            print("!!", x["id"], e)
            continue
        c = dict(zip(("blade", "grip", "trim", "glow"), x["c"]))
        for k, v in list(d.colours.items()):
            if isinstance(v, str):
                b = c[v.rstrip("+-")]
                d.colours[k] = tuple(q * 0.5 for q in b) if v[-1] == "-" else tuple(q + (255 - q) * 0.45 for q in b) if v[-1] == "+" else b
        vw = d.info.get("view")
        M = VIEWS["front"] if vw == "front" else np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float) if vw in ("face", "faceup") else np.array([[0, 0.94, -0.34], [0, 0.34, 0.94], [1, 0, 0]], float) if vw == "bow" else np.array([[0, 0.8, -0.6], [0, 0.6, 0.8], [1, 0, 0]], float)
        if d.hold == "hang":
            M = M @ np.diag([1.0, -1.0, 1.0])
            M[:, 0] *= -1
        sh = shapes_of(d, M)
        ys = [p[1] for (lb, _, _), g in d.groups.items() if lb == "R" for p in g.v]
        if d.hold in ("pole", "maul") and max(ys) - min(ys) > 3.6:
            # (a pole's head, close; its whole length small in the corner)
            R = view(-22, 10)
            near = [(v, f, t, c_, m) for v, f, t, c_, m in shapes_of(clip_head(d, max(ys) - 2.5), M)]
            lo, hi = fit(near, R)
            sc = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.06
            im = paint(sh, px, px, sc, R.T @ ((lo + hi) / 2), R)
            im.paste(auto(sh, px * 3 // 10, px * 3 // 10, -22, 10), (px - px * 3 // 10, px - px * 3 // 10))
        else:
            im = auto(sh, px, px, -22, 10)
        tiles.append((im, "%s (%s) %d" % (x["name"][:30], x["family"], d.tris())))
    contact(tiles, cols, px, px, out)
    print("wrote", out, len(tiles))


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "look":
        ids = [x for x in a[1:] if x in NAMED] or list(NAMED)
        look(ids, os.environ.get("RAIDKIT"), os.environ.get("WK_OUT", os.path.join(OUT, "wk_look.png")), int(os.environ.get("WK_PX", "760")))
    elif a and a[0] == "pack":
        import wk_pack

        if a[1:2] == ["more"]:
            own = every()
            wk_pack.main({k: own[k] for k in own if k in MORE}, more=True)
        else:
            wk_pack.main(everything())
    elif a and a[0] == "tiers":
        tiers(a[1:], os.environ.get("WK_OUT", os.path.join(OUT, "wk_tiers.png")), int(os.environ.get("WK_PX", "300")))
    elif a and a[0] == "each":
        each(a[1:], os.environ.get("WK_OUT", os.path.join(OUT, "wk_each.png")), int(os.environ.get("WK_PX", "330")), int(os.environ.get("WK_COLS", "6")))

"""
THE SECOND PACK, second book: six more sets out of the Gates (Hunter/WearablesGate: the Old Diver, Somebody's
Garden, Strings Attached, the Last Shift, the Long Winter, the Lost Constellation). Made as p_more.py is.
"""
from p_more import *


def lath(a, b, w=0.05, t=0.03):
    """a flat strip of wood or iron from a to b"""
    return tube([V(*a), V(*b)], w, 4, flat=t / w)


def window(p, c, ax, r, ring_slot="brass", glass="glass", bolts=6):
    """a round window: a thick ring with bolts in it, and its glass"""
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
    e2 = np.cross(ax, e1)
    p.add(disc(c, r, 0.05, ax, 12), glass, flat=1.0)
    p.add(hoop(tuple(c + ax * 0.04), r * 1.05, tuple(ax), 0.045, 14, 5), ring_slot, flat=0.98)
    for k in range(bolts):
        a = 2 * math.pi * k / bolts
        p.add(ball(c + ax * 0.06 + (e1 * math.cos(a) + e2 * math.sin(a)) * r * 1.22, 0.03, n=5, m=3), ring_slot)


# ── THE OLD DIVER ─────────────────────────────────────────────────────────────
@x_("dive_helm", "head")
def _(p):
    """a copper diving helmet: a round of beaten metal, four windows, and a collar bolted down"""
    p.add(ring_rows([(0.92, 0.16), (0.90, 0.36, "e"), (0.76, 0.62), (0.50, 0.79), (0.14, 0.86), (-0.22, 0.83), (-0.46, 0.74), (-0.52, 0.72, "e"), (-0.52, 0.62)], bottom=False), "copper", flat=0.92)
    p.add(ring_rows([(-0.44, 0.76), (-0.44, 0.94, "e"), (-0.50, 1.02, "e"), (-0.60, 1.04), (-0.62, 0.98, "e"), (-0.62, 0.72, "e")], top=False, bottom=False), "brass", flat=0.94)
    for k in range(8):
        a = math.radians(22.5 + 45 * k)
        p.add(ball((0.97 * math.sin(a), -0.47, -0.97 * math.cos(a)), 0.055, n=6, m=4), "brass")
    window(p, (0, 0.10, -0.84), (0, 0.02, -1), 0.33, bolts=8)
    for s in (-1, 1):
        window(p, (s * 0.80, 0.14, -0.12), (s, 0.05, -0.1), 0.20)
    for x in (-0.13, 0.0, 0.13):
        p.add(tube(curve([(x, 0.40, -0.90), (x * 1.1, 0.12, -0.965), (x, -0.18, -0.89)], 3), 0.022, 4), "brass")
    p.add(tube([(0, 0.90, 0), (0, 1.00, 0), (0, 1.02, 0), (0, 1.10, 0)], 0.12, 8, radii=[0.7, 0.7, 1.05, 1.0]), "brass")
    p.add(tube(curve([(0.30, 0.34, 0.74), (0.34, 0.36, 1.00), (0.46, 0.10, 1.10), (0.50, -0.36, 1.00)], 4), 0.085, 7), "hose", flat=0.9)
    p.add(tube([(0.29, 0.34, 0.70), (0.31, 0.35, 0.84)], 0.12, 8), "brass")


@x_("air_tanks")
def _(p):
    """two bottles of air on the back, their hose coming over the shoulder"""
    z = 0.86
    for s in (-1, 1):
        p.add(tube([(s * 0.29, -0.86, z), (s * 0.29, -0.78, z), (s * 0.29, 0.48, z), (s * 0.29, 0.66, z), (s * 0.29, 0.74, z)], 0.27, 10, radii=[0.8, 1, 1, 0.72, 0.36]), "main", flat=0.92)
        p.add(tube([(s * 0.29, 0.10, z), (s * 0.29, 0.22, z)], 0.283, 10), "white", flat=1.0)
        p.add(tube([(s * 0.29, 0.72, z), (s * 0.29, 0.90, z)], 0.075, 7), "brass")
        p.add(hoop((s * 0.29, 0.94, z), 0.085, (0, 1, 0), 0.026, 9, 4), "red")
        for k in range(3):
            a = math.radians(120 * k + 20)
            p.add(tube([(s * 0.29, 0.94, z), (s * 0.29 + 0.085 * math.cos(a), 0.94, z + 0.085 * math.sin(a))], 0.018, 4), "red")
    for y in (-0.50, 0.36):
        p.add(box(0, y, z - 0.02, 1.16, 0.12, 0.52, 0.03), "leather", flat=0.9)
        p.add(on(limb_rows("torso", 0.62), buckle(0.18, 0.18), "b", 0, y, 0.0), "brass")
    p.add(tube(curve([(0.29, 0.86, z - 0.04), (0.10, 1.12, 0.62), (-0.40, 1.26, 0.30), (-0.62, 1.16, -0.10), (-0.56, 0.86, -0.56), (-0.36, 0.52, -0.66)], 4), 0.07, 7), "hose", flat=0.9)
    p.add(tube([(-0.36, 0.56, -0.66), (-0.36, 0.50, -0.68), (-0.36, 0.36, -0.68)], 0.10, 8, radii=[0.8, 1.05, 0.8]), "brass")
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.52, 0.36, 0.60), (s * 0.60, 1.04, 0.36), (s * 0.60, 1.09, -0.02), (s * 0.60, 0.96, -0.50), (s * 0.56, 0.2, -0.60), (s * 0.80, -0.50, -0.58)], 3), 0.06, 5, flat=0.8), "leather", flat=0.9)


@x_("dive_gloves", "arm")
def _(p):
    """canvas gauntlets clamped to a brass ring"""
    p.add(boxy(-0.40, -1.06, 0.585, 0.585, 0.15, 0.06), "main", flat=0.9)
    p.add(cuff(0.02, -0.40, 0.095, 0.045, b=0.03), "canvas", flat=0.84)
    p.add(band(-0.33, -0.49, 0.5, 0.5, 0.155, b=0.03), "brass", flat=0.95)
    for q, n in around("arm", -0.41, 0.16, 10, 0.12):
        p.add(ball(q + n * 0.02, 0.05, n=6, m=4), "copper")
    for y in (-0.62, -0.76, -0.90):  # (what grips under water: ribs over the back of it)
        p.add(band(y + 0.03, y - 0.03, 0.5, 0.5, 0.098, b=0.014), "canvas", flat=0.95)


@x_("lead_boots", "leg")
def _(p):
    """boots with a slab of lead under each: they go down, and they stay down"""
    up, so = boot_foot(-0.58, 0.10, 0.16)
    p.add(up, "leather", flat=0.94)
    p.add(box(0, -1.03, -0.10, 1.28, 0.24, 1.52, 0.05), "lead", flat=0.86)
    p.add(shaft(-0.16, -0.60, 0.105, 0.03), "canvas", flat=0.9)
    cap = ball((0, -0.80, -0.62), 0.36, 0.55, n=10, m=6, sz=0.75)
    p.add(cap, "brass", flat=0.95)
    for y in (-0.28, -0.48):
        p.add(band(y + 0.055, y - 0.055, 0.5, 0.5, 0.14, b=0.02), "leather", flat=0.86)
        p.add(on(limb_rows("leg", 0.15), buckle(0.16, 0.15), "f", 0, y, 0.0), "brass")
    for x in (-0.48, 0.48):
        p.add(ball((x, -1.0, -0.84), 0.05, n=6, m=4), "brass")


@x_("lead_heart")
def _(p):
    """the weight a diver wears on the chest: twenty-eight pounds, cast as a heart"""
    p.add(tube(vee(0.62, 0.50), 0.045, 5), "hose")
    o = [(0, -0.10), (0.20, 0.10), (0.30, 0.30), (0.26, 0.46), (0.13, 0.52), (0.0, 0.42), (-0.13, 0.52), (-0.26, 0.46), (-0.30, 0.30), (-0.20, 0.10)]
    S = FRONT(-0.60)
    p.add(sheet(ccw(o), S, t=0.13, b=0.045), "lead", flat=0.92)
    p.add(border(ccw([(x * 0.80, 0.045 + y * 0.80) for x, y in o]), S, w=0.03, t=0.02, b=0.006, off=0.128), "brass")
    for x, y in ((-0.17, 0.36), (0.17, 0.36), (0, 0.02)):
        p.add(ball((x, y, -0.735), 0.032, n=6, m=4), "brass")
    for a, b in (((-0.10, 0.30), (0.10, 0.30)), ((-0.10, 0.22), (0.10, 0.22)), ((-0.06, 0.14), (0.06, 0.14))):
        p.add(line([a, b], S, w=0.022, t=0.012, off=0.128), "copper")
    p.add(hoop((0, 0.56, -0.68), 0.07, (0, 0, 1), 0.026, 9, 4), "brass")


# ── SOMEBODY'S GARDEN ─────────────────────────────────────────────────────────
@x_("flower_pot", "head")
def _(p):
    """a clay pot worn as a hat, and what came up in it"""
    p.add(ring_rows([(0.86, 0.74), (0.84, 0.80, "e"), (0.68, 0.80, "e"), (0.66, 0.72), (0.24, 0.735), (0.22, 0.70, "e")], top=False, bottom=False), "clay", flat=0.92)
    p.add(ring_rows([(0.80, 0.02), (0.80, 0.70), (0.72, 0.745, "e")], bottom=False), "earth", flat=0.84)
    for k in range(9):
        a = math.radians(40 * k + 9)
        r = 0.20 + 0.34 * ((k * 5) % 9) / 9
        o = V(r * math.sin(a), 0.78, -r * math.cos(a))
        h = 0.30 + 0.09 * (k % 4)
        lean = V(math.sin(a) * 0.16, h, -math.cos(a) * 0.16)
        p.add(tube(curve([o, o + lean * 0.5 + V(0, 0.03, 0), o + lean], 2), 0.026, 5), "leaf")
        for s in (-1, 1):
            d = unit(V(math.cos(a) * s, 0.55, math.sin(a) * s))
            p.add(sheet(leaf2(0.075, 0.26), plane(tuple(o + lean * (0.30 + 0.14 * (s > 0))), tuple(unit(np.cross(d, V(0, 0, 1)))), tuple(d)), t=0.02, b=0.006, back=True), "leaf", flat=0.95)
        if k % 3 != 2:
            flower(p, o + lean + V(0, 0.03, 0), 0.115 if k % 3 == 0 else 0.09, (math.sin(a) * 0.6, 0.75, -math.cos(a) * 0.6 - 0.2), "bloom" if k % 2 == 0 else "bloom2", "gold", 6)
        else:
            p.add(ball(o + lean, 0.055, 1.4, n=6, m=4), "bloom")
    p.add(sheet(at([(-0.16, -0.10), (0.16, -0.10), (0.16, 0.10), (-0.16, 0.10)], 0, 0.46), FRONT(-0.735), t=0.03, b=0.008), "wood", flat=1.0)
    for y in (0.49, 0.43):
        p.add(line([(-0.10, y), (0.10, y)], FRONT(-0.765), w=0.016, t=0.008), "earth")


@x_("rose_trellis")
def _(p):
    """a garden trellis carried on the back, with a rose that has got as far as the top"""
    z = 0.72
    xs, ys = (-0.72, -0.36, 0.0, 0.36, 0.72), (-0.72, -0.30, 0.12, 0.54, 0.96)
    top = lambda x: 1.42 - 0.62 * (x / 0.72) ** 2
    for x in xs:
        p.add(box(x, (top(x) - 0.92) / 2, z, 0.07, top(x) + 0.92, 0.05, 0.012), "wood", flat=0.92)
    for y in ys:
        w = 1.58 if y < 0.8 else 1.30
        p.add(box(0, y, z + 0.045, w, 0.065, 0.045, 0.012), "wood", flat=0.98)
    A = curve([(-0.72, top(-0.72), z), (-0.40, 1.24, z), (0, 1.45, z), (0.40, 1.24, z), (0.72, top(0.72), z)], 3)
    p.add(tube(A, 0.045, 5), "wood")
    vines = (curve([(-0.62, -0.92, z + 0.10), (-0.30, -0.50, z + 0.12), (-0.60, -0.05, z + 0.10), (-0.10, 0.34, z + 0.13), (-0.40, 0.86, z + 0.10), (0.05, 1.40, z + 0.10)], 5),
             curve([(0.58, -0.92, z + 0.10), (0.66, -0.40, z + 0.12), (0.22, 0.0, z + 0.12), (0.62, 0.50, z + 0.10), (0.36, 1.12, z + 0.11)], 5))
    for j, P in enumerate(vines):
        p.add(tube(P, 0.032, 5), "leaf")
        for i in range(1, len(P) - 1, 2):
            q = V(*P[i])
            for s in (-1, 1):
                d = unit(V(s * (0.8 - 0.1 * (i % 3)), 0.35 * (1 if i % 4 else -1), 0.35))
                p.add(sheet(leaf2(0.075, 0.21), plane(tuple(q), tuple(unit(np.cross(d, V(0, 0, 1)))), tuple(d)), t=0.02, b=0.006, back=True), "leaf", flat=0.95 - 0.08 * (i % 2))
    for q, r, c in (((-0.30, -0.44, z + 0.17), 0.14, "bloom"), ((-0.12, 0.38, z + 0.18), 0.17, "bloom2"), ((0.24, 0.02, z + 0.17), 0.15, "bloom"), ((0.60, 0.54, z + 0.15), 0.13, "bloom2"), ((0.05, 1.42, z + 0.14), 0.18, "bloom"), ((-0.44, 0.84, z + 0.15), 0.12, "bloom")):
        rose(p, q, r, c)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.40, 0.54, z - 0.03), (s * 0.55, 1.05, 0.40), (s * 0.56, 1.09, 0.0), (s * 0.56, 0.98, -0.50), (s * 0.52, 0.3, -0.60), (s * 0.74, -0.45, -0.58)], 3), 0.045, 5), "cord")


def rose(p, c, r, slot, ax=(0, 0.15, 1)):
    """a rose: three rings of petals, each less open than the last"""
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
    e2 = np.cross(ax, e1)
    for lap, (n, open_, k, f) in enumerate(((5, 0.25, 1.0, 0.86), (4, 0.9, 0.78, 0.95), (3, 2.2, 0.56, 1.0))):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5 * lap) / n
            d = e1 * math.cos(a) + e2 * math.sin(a)
            p.add(sheet(leaf2(r * 0.62 * k, r * 1.0 * k, 0.6), plane(tuple(c + ax * 0.03 * lap), tuple(np.cross(d, ax)), tuple(unit(d + ax * open_))), t=0.022, b=0.007, back=True), slot, flat=f)
    p.add(ball(c + ax * r * 0.34, r * 0.26, n=6, m=4), slot, flat=0.8)


@x_("garden_gloves", "arm")
def _(p):
    """gardening gloves, green to the wrist, a trowel strapped up the outside"""
    p.add(boxy(-0.48, -1.05, 0.57, 0.57, 0.14, 0.05), "main", flat=0.92)
    p.add(boxy(-0.80, -1.065, 0.585, 0.585, 0.14, 0.05), "earth", flat=0.9)
    p.add(cuff(-0.18, -0.50, 0.085, 0.05, b=0.024), "cloth", flat=0.9)
    L = limb_rows("arm", 0.10)
    for a in ("f", "b", "r"):
        for x, y in ((-0.22, -0.30), (0.20, -0.40), (0.0, -0.27)):
            for k in range(4):
                p.add(sheet(at([(0.0, 0.0), (0.035, 0.03), (0, 0.065), (-0.035, 0.03)], x, y, 1, 90 * k), L.at(a), t=0.012, b=0.003), "bloom", flat=1.0)
    x = 0.655
    p.add(tube([(x, -0.02, 0), (x, -0.34, 0)], 0.055, 7), "wood")
    p.add(tube([(x, -0.34, 0), (x + 0.02, -0.46, 0)], 0.028, 5), "steel")
    p.add(sheet([(-0.10, 0.0), (0.10, 0.0), (0.11, -0.22), (0.0, -0.40), (-0.11, -0.22)], lambda u, v, off=0.0: V(x + 0.03 - 0.6 * u * u + off, -0.44 + v, -u), t=0.03, b=0.008, cu=[0.0], back=True), "steel", flat=0.95)
    for y in (-0.12, -0.27):
        p.add(tube([(x, y - 0.025, 0), (x, y + 0.025, 0)], 0.07, 7), "cord")


@x_("watering_can")
def _(p):
    """a small tin watering can at the hip, its rose to the front"""
    HIP(p, tube([(0, -0.40, -0.21), (0, -0.37, -0.21), (0, 0.0, -0.21), (0, 0.03, -0.21)], 0.20, 10, radii=[0.95, 1, 0.88, 0.80]), "main", 0.93)
    for y in (-0.34, -0.05):
        HIP(p, tube([(0, y - 0.014, -0.21), (0, y + 0.014, -0.21)], 0.21, 10, radii=[1.0 if y < -0.2 else 0.9] * 2), "band")
    HIP(p, tube(curve([(-0.16, -0.28, -0.21), (-0.34, -0.12, -0.24), (-0.46, 0.10, -0.27)], 3), 0.05, 6), "main")
    HIP(p, tube([(-0.445, 0.07, -0.265), (-0.50, 0.16, -0.285)], 0.10, 8, radii=[0.5, 1.0]), "band")
    HIP(p, tube(curve([(0.16, -0.30, -0.21), (0.38, -0.22, -0.21), (0.34, 0.06, -0.21), (0.10, 0.18, -0.21), (-0.12, 0.02, -0.21)], 3), 0.028, 5), "band")
    for q, r in (((-0.58, 0.05, -0.30), 0.032), ((-0.62, -0.10, -0.29), 0.038), ((-0.55, -0.20, -0.31), 0.030)):
        HIP(p, tube([V(*q) + V(0, 0.07, 0), V(*q), V(*q) - V(0, 0.03, 0)], r, 6, radii=[0.1, 1, 0.6]), "drop", 1.0)
    HIP(p, sheet(at([(0.055 * math.cos(t), 0.055 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 8, endpoint=False)], 0, -0.19), FRONT(-0.41), t=0.012, b=0.004), "gold")
    HIP(p, tube([(0, 0.18, -0.20), (0, 0.24, -0.06)], 0.03, 5), "cord")


@x_("ivy_wrist", "arm")
def _(p):
    """ivy that has gone three times round the arm and means to go on"""
    n = 46
    P = []
    for k in range(n):
        y = lerp(-0.78, 0.30, k / (n - 1))
        q, d = around("arm", y, 0.03, 16)[int(k * 1.05) % 16]
        P.append(q + d * 0.025)
    p.add(tube(P, 0.034, 5), "stem")
    for i in range(1, n - 1, 3):
        q = V(*P[i])
        d = unit(V(q[0], 0, q[2]))
        up = unit(V(0, 1 if (i // 3) % 2 == 0 else -0.8, 0) + np.cross(V(0, 1, 0), d) * 0.7)
        o = [(0, 0), (0.05, 0.02), (0.13, 0.01), (0.09, 0.10), (0.11, 0.18), (0.045, 0.17), (0, 0.27), (-0.045, 0.17), (-0.11, 0.18), (-0.09, 0.10), (-0.13, 0.01), (-0.05, 0.02)]
        p.add(sheet(o, plane(tuple(q + d * 0.045), tuple(unit(np.cross(up, d))), tuple(up)), t=0.02, b=0.005, back=True), "leaf", flat=1.0 - 0.1 * (i % 2))
    for i in (10, 25, 38):
        q = V(*P[i])
        flower(p, q + unit(V(q[0], 0, q[2])) * 0.09, 0.075, tuple(unit(V(q[0], 0.2, q[2]))), "bloom", "gold", 5)


# ── STRINGS ATTACHED ──────────────────────────────────────────────────────────
@x_("puppet_face", "head", ao=False)
def _(p):
    """the lower half of a puppet's face: a painted smile on a hinge"""
    up = [(-0.70, 0.06), (-0.44, -0.02), (-0.16, 0.0), (0.0, 0.06), (0.16, 0.0), (0.44, -0.02), (0.70, 0.06), (0.66, -0.17), (0.28, -0.20), (-0.28, -0.20), (-0.66, -0.17)]
    jaw = [(-0.27, -0.225), (0.27, -0.225), (0.24, -0.46), (0.12, -0.545), (-0.12, -0.545), (-0.24, -0.46)]
    side = [(0.31, -0.215), (0.66, -0.19), (0.52, -0.42), (0.28, -0.52)]
    p.add(sheet(ccw(up), face, t=0.05, b=0.016, off=0.03, cu=FU, back=True), "wood", flat=0.97)
    p.add(sheet(ccw(jaw), face, t=0.06, b=0.018, off=0.03, cu=[-0.12, 0.12], cv=[-0.4], back=True), "wood", flat=0.93)
    for s in (-1, 1):
        p.add(sheet(ccw([(s * u, v) for u, v in side]), face, t=0.05, b=0.014, off=0.03, cu=[s * 0.45], cv=[-0.4], back=True), "wood", flat=0.97)
        o = [(s * 0.42 + 0.085 * math.cos(t), -0.10 + 0.075 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
        p.add(sheet(o, face, t=0.012, b=0.003, off=0.078), "blush", flat=1.0)
        p.add(ball(face(s * 0.29, -0.22, 0.09), 0.032, n=6, m=4), "gold")
        p.add(line([(s * 0.20, -0.235), (s * 0.235, -0.36), (s * 0.20, -0.47)], face, w=0.014, t=0.01, off=0.088), "dark")
    p.add(sheet(ccw([(-0.20, -0.255), (-0.10, -0.275), (0, -0.265), (0.10, -0.275), (0.20, -0.255), (0.10, -0.335), (0, -0.35), (-0.10, -0.335)]), face, t=0.014, b=0.004, off=0.088, cu=[0.0]), "red", flat=1.0)
    p.add(line([(-0.20, -0.262), (-0.10, -0.297), (0, -0.302), (0.10, -0.297), (0.20, -0.262)], face, w=0.012, t=0.008, off=0.104), "dark")
    for s in (-1, 1):
        p.add(line([(s * 0.66, -0.05), (s * 0.90, 0.0), (s * 1.3, 0.02)], face, w=0.03, t=0.018, off=0.02, step=0.15), "red")


@x_("string_gloves", "arm")
def _(p):
    """black gloves with five rings, and five strings up to a wooden cross"""
    p.add(boxy(-0.50, -1.045, 0.562, 0.562, 0.13, 0.05), "main", flat=0.88)
    p.add(cuff(-0.24, -0.52, 0.08, 0.025, b=0.022), "red", flat=0.9)
    p.add(band(-0.24, -0.29, 0.5, 0.5, 0.10, b=0.012), "gold")
    o = V(0.96, 0.10, 0)
    p.add(box(o[0], o[1], 0, 0.075, 0.085, 1.02, 0.02), "wood", flat=0.98)
    p.add(box(o[0], o[1] + 0.03, -0.12, 0.62, 0.075, 0.085, 0.02), "wood", flat=0.94)
    p.add(box(o[0], o[1] + 0.02, 0.30, 0.40, 0.07, 0.08, 0.02), "wood", flat=0.94)
    for q, e in ((V(0.61, -0.80, -0.36), V(o[0], o[1] - 0.04, -0.48)), (V(0.61, -0.86, -0.14), V(o[0] - 0.28, o[1] - 0.02, -0.12)), (V(0.61, -0.86, 0.08), V(o[0] + 0.28, o[1] - 0.02, -0.12)), (V(0.61, -0.80, 0.30), V(o[0], o[1] - 0.04, 0.48)), (V(0.61, -0.62, 0.0), V(o[0] - 0.17, o[1] - 0.02, 0.30))):
        p.add(hoop(tuple(q), 0.055, (0, 1, 0.2), 0.02, 8, 4), "gold")
        p.add(tube([q, e], 0.011, 4), "string", flat=1.0)
    p.add(tube([(0.56, -0.30, 0), o], 0.03, 5), "gold")


@x_("small_theatre")
def _(p):
    """a puppet theatre on the back: its curtain is open, and somebody small is taking a bow"""
    z = 0.86
    p.add(box(0, -0.10, z, 1.30, 1.42, 0.46, 0.03), "dark", flat=0.8)
    f = z + 0.24
    for s in (-1, 1):
        p.add(box(s * 0.62, -0.10, f, 0.16, 1.46, 0.10, 0.025), "gold", flat=0.95)
        P = [(s * 0.55, 0.60), (s * 0.05, 0.60), (s * 0.22, 0.30), (s * 0.34, -0.06), (s * 0.42, -0.14), (s * 0.36, -0.40), (s * 0.40, -0.60), (s * 0.55, -0.60)]
        p.add(sheet(ccw(P), lambda u, v, off=0.0: V(u, v, f - 0.03 + 0.03 * math.sin(u * 34) + off), t=0.03, b=0.008, cu=[s * c for c in (0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5)], back=True), "red", flat=0.94)
        p.add(ball((s * 0.42, -0.14, f + 0.03), 0.055, n=6, m=4), "gold")
    p.add(box(0, -0.72, f + 0.05, 1.44, 0.14, 0.24, 0.03), "gold", flat=0.9)
    crown = [(-0.74, 0.60), (0.74, 0.60), (0.70, 0.76), (0.44, 0.80), (0.28, 0.96), (0.0, 1.12), (-0.28, 0.96), (-0.44, 0.80), (-0.70, 0.76)]
    p.add(sheet(ccw(crown), plane((0, 0, f - 0.02), (1, 0, 0), (0, 1, 0)), t=0.10, b=0.03, back=True), "gold", flat=0.97)
    p.add(sheet(at(star4(0.13, 0.15, 0.36), 0, 0.86), plane((0, 0, f + 0.08), (1, 0, 0), (0, 1, 0)), t=0.025), "red")
    # (the somebody: a ball for a head, a coat, two arms out)
    b = V(0.0, -0.30, f + 0.02)
    p.add(ball(b + V(0, 0.26, 0), 0.10, n=8, m=5), "wood", flat=1.0)
    p.add(tube([b + V(0, 0.17, 0), b + V(0, -0.12, 0)], 0.10, 7, radii=[0.55, 1.05]), "blue", flat=0.98)
    for s in (-1, 1):
        p.add(tube([b + V(s * 0.05, 0.12, 0), b + V(s * 0.21, 0.02, 0.02)], 0.032, 5), "blue")
        p.add(ball(b + V(s * 0.23, 0.0, 0.02), 0.035, n=6, m=4), "wood")
        p.add(tube([b + V(s * 0.05, -0.12, 0), b + V(s * 0.06, -0.30, 0)], 0.032, 5), "dark")
        p.add(tube([b + V(s * 0.22, 0.02, 0.02), V(s * 0.16, 0.60, f + 0.02)], 0.008, 4), "string", flat=1.0)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.52, 0.50, 0.62), (s * 0.58, 1.02, 0.40), (s * 0.60, 1.09, 0.0), (s * 0.60, 1.00, -0.50), (s * 0.60, 0.3, -0.61), (s * 0.70, -0.45, -0.59)], 3), 0.05, 5), "gold", flat=0.9)


@x_("stage_ruff")
def _(p):
    """a player's ruff: one long ribbon folded into a hundred loops round the neck"""
    n = 30
    for lap, (r0, r1, y, f) in enumerate(((0.44, 0.92, 1.12, 1.0), (0.44, 0.82, 1.24, 0.94))):
        def fn(u, v, r0=r0, r1=r1, y=y, lap=lap):
            a = 2 * math.pi * u
            r = lerp(r0, r1, v)
            wig = 0.075 * v * math.sin(n * a + lap * 2)
            return V(r * math.sin(a), y + wig - 0.05 * v, -r * 0.80 * math.cos(a))
        p.add(grid(fn, n * 4, 2, t=0.022, wrap=True), "white", flat=f)
        p.add(tube([fn(i / (n * 4), 1.0) for i in range(n * 4)], 0.014, 3, closed=True), "gold")
    p.add(tube(ring_path(0.46, 0.38, 1.18, 20), 0.05, 5, closed=True), "red")
    for s in (-1, 1):
        p.add(sheet(ccw([(0, 0), (s * 0.18, 0.09), (s * 0.18, -0.09)]), FRONT(-0.80, 0, 1.02), t=0.03, b=0.01), "red")
        p.add(tube(curve([(s * 0.02, 1.0, -0.80), (s * 0.08, 0.84, -0.74), (s * 0.12, 0.66, -0.66)], 2), 0.026, 4), "red")
    p.add(ball((0, 1.02, -0.83), 0.05, n=6, m=4), "gold")


@x_("curl_shoes", "leg")
def _(p):
    """a stage shoe with its toe curled right over, and a bell on it"""
    up, so = boot_foot(-0.62, 0.08, 0.14)
    p.add(up, "main", flat=0.95), p.add(so, "dark", flat=0.9)
    T = curve([(0, -0.86, -0.62), (0, -0.84, -0.92), (0, -0.60, -1.12), (0, -0.36, -1.02), (0, -0.34, -0.86)], 4)
    p.add(tube(T, 0.26, 8, radii=[1.25, 0.95, 0.6, 0.36, 0.2]), "main", flat=0.96)
    p.add(ball((0, -0.36, -0.80), 0.085, n=8, m=5), "gold")
    p.add(cuff(-0.36, -0.62, 0.09, 0.05, b=0.022), "red", flat=0.9)
    for k in range(9):
        a = math.radians(40 * k)
        q, n = around("leg", -0.60, 0.13, 9)[k]
        p.add(sheet(ccw([(-0.13, 0.03), (0.13, 0.03), (0, -0.20)]), plane(tuple(q), tuple(unit(np.cross(V(0, 1, 0), n))), (0, 1, 0)), t=0.025, b=0.008, back=True), "red" if k % 2 == 0 else "gold")


# ── THE LAST SHIFT ────────────────────────────────────────────────────────────
@x_("weld_visor", "head", ao=False)
def _(p):
    """a welder's shield: a blank of black iron with one slot of light in it"""
    S = lambda u, v, off=0.0: V((0.80 + off + 0.05 * (v < 0) * -v) * math.sin(u / 0.80), v, -(0.80 + off + 0.05 * (v < 0) * -v) * math.cos(u / 0.80))
    o = [(-0.92, 0.38), (-0.70, 0.52), (0.70, 0.52), (0.92, 0.38), (0.86, -0.30), (0.46, -0.66), (0.0, -0.76), (-0.46, -0.66), (-0.86, -0.30)]
    p.add(sheet(ccw(o), S, t=0.07, b=0.025, cu=FU, cv=[-0.45, -0.2, 0.0, 0.2, 0.4], back=True), "main", flat=0.94)
    slot = [(-0.42, 0.02), (0.42, 0.02), (0.42, 0.26), (-0.42, 0.26)]
    p.add(sheet(slot, S, t=0.05, b=0.012, off=0.062, cu=FU), "steel", flat=0.96)
    p.add(sheet([(-0.34, 0.075), (0.34, 0.075), (0.34, 0.205), (-0.34, 0.205)], S, t=0.02, b=0.005, off=0.108, cu=FU), "glow", flat=1.0)
    for s in (-1, 1):
        p.add(disc((s * 0.80, 0.36, -0.10), 0.13, 0.08, (s, 0, 0), 9), "steel")
        for v in (0.42, -0.14):
            p.add(ball(S(s * 0.70, v, 0.075), 0.035, n=6, m=4), "steel")
        p.add(line([(s * 0.20, -0.12), (s * 0.36, -0.40), (s * 0.24, -0.58)], S, w=0.02, t=0.012, off=0.068, cu=None) if False else line([(s * 0.20, -0.12), (s * 0.36, -0.40)], S, w=0.02, t=0.012, off=0.068), "burn")
    p.add(tube(ring_path(0.755, 0.755, 0.38, 22), 0.045, 5, closed=True), "leather")


@x_("tong_gloves", "arm")
def _(p):
    """a smith's gauntlets: thick hide, burnt at the ends, a pair of tongs down the side"""
    p.add(boxy(-0.42, -1.06, 0.59, 0.59, 0.15, 0.06), "leather", flat=0.9)
    p.add(cuff(0.04, -0.46, 0.10, 0.09, b=0.03), "leather", flat=0.82)
    p.add(boxy(-0.86, -1.075, 0.604, 0.604, 0.15, 0.06), "burn", flat=0.85)
    for q, n in around("arm", -0.90, 0.115, 11, 0.1):
        p.add(ball(q + n * 0.01, 0.035, n=5, m=3), "glow")
    for q, n in around("arm", -0.40, 0.20, 9, 0.2):
        p.add(ball(q, 0.04, n=6, m=4), "steel")
    x = 0.74
    for s in (-1, 1):
        p.add(tube(curve([(x, 0.34, s * 0.10), (x, 0.0, s * 0.055), (x, -0.22, -s * 0.03), (x, -0.42, -s * 0.12), (x, -0.62, -s * 0.09), (x, -0.74, -s * 0.01)], 3), 0.032, 5), "steel", flat=0.95)
    p.add(ball((x + 0.02, -0.16, 0), 0.055, n=6, m=4), "steel")
    p.add(band(-0.02, -0.12, 0.5, 0.5, 0.21, b=0.02), "burn")


@x_("smith_apron")
def _(p):
    """a smith's apron, scorched at the hem, with the hammer through its loop"""
    p.add(band(-0.50, -0.68, 1.0, 0.5, 0.12, b=0.022), "leather", flat=0.86)
    S = lambda u, v, off=0.0: V(u, v, -0.64 - 0.05 * math.cos(u * 1.5) - 0.02 * max(0.0, -0.9 - v) - off)
    q = [(-0.74, -0.56), (0.74, -0.56), (0.80, -1.20), (0.70, -1.66), (0.44, -1.58), (0.24, -1.74), (0.02, -1.60), (-0.22, -1.76), (-0.46, -1.62), (-0.72, -1.70), (-0.80, -1.20)]
    p.add(sheet(ccw(q), S, t=0.05, b=0.015, cu=[-0.5, -0.25, 0.0, 0.25, 0.5], cv=[-0.9, -1.2], back=True), "leather", flat=0.95)
    p.add(border(ccw([(x * 0.9, -0.06 + y * 0.93) for x, y in q]), S, w=0.022, t=0.012, b=0.004, off=0.05, cu=[-0.4, 0, 0.4]), "burn")
    p.add(sheet([(-0.34, -0.78), (0.10, -0.78), (0.10, -1.16), (-0.34, -1.16)], S, t=0.05, b=0.015, off=0.045, cu=[-0.12]), "leather", flat=0.86)
    p.add(tube([(-0.22, -0.66, -0.80), (-0.20, -1.0, -0.79)], 0.03, 5), "steel")
    p.add(tube([(-0.06, -0.60, -0.80), (-0.08, -1.0, -0.79)], 0.035, 5), "wood")
    L = limb_rows("torso", 0.16)
    m = Mesh()
    m.add(tube([(0, 0.16, -0.08), (0, -0.92, -0.10)], 0.05, 7))
    h = Mesh()
    h.add(box(0, 0.22, -0.09, 0.54, 0.24, 0.24, 0.04))
    h.add(tube([(0.26, 0.22, -0.09), (0.40, 0.22, -0.09)], 0.10, 7, radii=[1, 0.3]))
    p.add(on(L, m, "r", 0.0, -0.56), "wood")
    p.add(on(L, h, "r", 0.0, -0.56), "steel", flat=0.9)
    p.add(on(L, hoop((0, 0.02, -0.08), 0.10, (0, 1, 0), 0.03, 9, 4), "r", 0.0, -0.60), "burn")
    p.add(on(limb_rows("torso", 0.13), buckle(0.24, 0.22), "f", 0.5, -0.59, 0.01), "steel")


@x_("anvil_cuff", "arm")
def _(p):
    """an iron cuff with an anvil on it, big enough to be useful"""
    p.add(cuff(-0.14, -0.72, 0.09, 0.02, b=0.026), "leather", flat=0.86)
    for y in (-0.20, -0.66):
        p.add(band(y + 0.045, y - 0.045, 0.5, 0.5, 0.125, b=0.016), "main")
    x = 0.60
    p.add(box(x + 0.05, -0.44, 0, 0.12, 0.34, 0.46, 0.03), "main", flat=0.86)
    p.add(box(x + 0.15, -0.44, 0, 0.14, 0.20, 0.26, 0.03), "main", flat=0.92)
    p.add(box(x + 0.28, -0.44, 0.04, 0.15, 0.28, 0.58, 0.025), "steel", flat=0.95)
    p.add(tube([(x + 0.28, -0.44, -0.24), (x + 0.29, -0.44, -0.40), (x + 0.31, -0.44, -0.60)], 0.115, 7, radii=[1.0, 0.72, 0.1]), "steel", flat=0.95)
    p.add(sheet([(-0.10, -0.05), (0.10, -0.05), (0.10, 0.05), (-0.10, 0.05)], plane((x + 0.356, -0.44, 0.06), (0, 0, -1), (0, 1, 0)), t=0.015, b=0.004), "glow", flat=1.0)
    for a, b in ((0.06, 0.28), (-0.10, 0.22), (0.02, -0.26)):
        p.add(ball((x + 0.12 + abs(a), -0.44 + b, a), 0.028, n=5, m=3), "glow")


@x_("coal_basket")
def _(p):
    """an iron basket of coals on the back: they never went out, so why would you"""
    z = 0.88
    for k in range(12):
        a = 2 * math.pi * k / 12
        d = V(math.cos(a), 0, math.sin(a))
        p.add(tube([V(0, -0.62, z) + d * 0.32, V(0, -0.1, z) + d * 0.44, V(0, 0.42, z) + d * 0.54], 0.030, 5), "main", flat=0.95)
    for y, r in ((-0.62, 0.33), (-0.14, 0.45), (0.42, 0.56)):
        p.add(hoop((0, y, z), r, (0, 1, 0), 0.045, 18, 5), "main")
    p.add(tube([(0, -0.58, z), (0, 0.30, z)], 0.46, 10, radii=[0.62, 1.05]), "burn", flat=0.7)
    rng = np.random.RandomState(4)
    for k in range(17):
        a, r = 2.39996 * k, 0.44 * math.sqrt((k + 0.5) / 17)
        c = V(r * math.cos(a), 0.40 + 0.14 * (1 - r / 0.44) + 0.03 * rng.rand(), z + r * math.sin(a))
        p.add(gem((0, 0, 0), 0.13, 0.11, 0.12, 6).rot("y", 70 * k).rot("x", 40 * k).move(*c), "burn" if k % 3 else "glow", flat=1.0)
    for k in range(5):
        a = 2.39996 * k + 0.6
        c = V(0.24 * math.cos(a), 0.52, z + 0.24 * math.sin(a))
        h = 0.34 + 0.12 * (k % 3)
        p.add(tube(curve([c, c + V(0.05 * math.cos(a), h * 0.5, 0.04), c + V(-0.04, h, 0)], 3), 0.085, 6, radii=[0.6, 1, 0.65, 0.05]), "glow", flat=1.0)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.38, 0.34, 0.60), (s * 0.56, 1.02, 0.42), (s * 0.60, 1.09, 0.0), (s * 0.60, 1.00, -0.50), (s * 0.60, 0.4, -0.615), (s * 0.74, -0.35, -0.60)], 3), 0.058, 5, flat=0.9), "leather", flat=0.9)


# ── THE LONG WINTER ───────────────────────────────────────────────────────────
def icicle(a, b, r, n=6):
    a, b = V(*a), V(*b)
    return tube([a, lerp(a, b, 0.3), lerp(a, b, 0.7), b], r, n, radii=[1, 0.86, 0.45, 0.04])


@x_("ice_crown", "head")
def _(p):
    """a crown nobody made: thirteen spikes of old ice, the tallest at the back"""
    p.add(ring_rows([(0.38, 0.68), (0.36, 0.75, "e"), (0.20, 0.77, "e"), (0.16, 0.70, "e")], top=False, bottom=False), "ice", flat=0.9)
    for k in range(13):
        a = 2 * math.pi * k / 13
        h = 0.36 + 0.62 * (0.5 - 0.5 * math.cos(a)) + (0.12 if k % 2 == 0 else -0.06)
        d = V(math.sin(a), 0, -math.cos(a))
        o = d * 0.70 + V(0, 0.28, 0)
        m = gem((0, 0, 0), 0.125, h, 0.10, 6)
        tilt = d * (0.16 + 0.10 * (k % 3))
        up = unit(V(0, 1, 0) + tilt)
        e = unit(np.cross(up, V(-d[2], 0, d[0])))
        f = np.cross(e, up)
        p.add(m.map(lambda q, o=o, up=up, e=e, f=f, h=h: o + up * (q[1] + h * 0.62) + e * q[2] + f * q[0]), "ice" if k % 3 else "glow", flat=1.0)
    p.add(gem((0, 0.29, -0.79), 0.11, 0.15, 0.08, 6), "glow", flat=1.0)
    for k in range(9):
        a = 2 * math.pi * (k + 0.4) / 9
        p.add(icicle((0.75 * math.sin(a), 0.20, -0.75 * math.cos(a)), (0.77 * math.sin(a), 0.20 - 0.15 - 0.06 * (k % 3), -0.77 * math.cos(a)), 0.045, 5), "snow", flat=1.0)


@x_("frozen_wave")
def _(p):
    """a wave that broke over your back, once, and froze there"""
    z0 = 0.60
    def fn(u, v):
        x = lerp(-1.05, 1.05, u)
        c = math.sin(math.pi * u)
        h = lerp(-1.30, 0.55 + 0.75 * c, min(1.0, v / 0.75))
        k = max(0.0, (v - 0.55) / 0.45)
        curl = k * math.pi * 0.95
        r = 0.30 * (0.45 + 0.55 * c)
        y = (lerp(-1.30, 0.55 + 0.75 * c, v / 0.55) if v < 0.55 else 0.55 + 0.75 * c + r * math.sin(curl))
        zz = z0 + 0.10 + 0.34 * (1 - min(1.0, v / 0.55)) ** 1.6 + (r * (1 - math.cos(curl)) if v > 0.55 else 0.0) + 0.05 * math.sin(u * 17 + v * 4)
        return V(x * (1 - 0.18 * (1 - v)), y, zz)
    p.add(grid(fn, 18, 11, t=0.05), "ice", flat=0.94)
    for u in np.linspace(0.06, 0.94, 10):
        q = V(*fn(u, 1.0))
        p.add(icicle(q, q + V(0, -0.20 - 0.16 * math.sin(u * 23) ** 2, 0.02), 0.05, 5), "snow", flat=1.0)
    for u in (0.12, 0.28, 0.42, 0.58, 0.73, 0.88):
        p.add(tube([fn(u + 0.02 * math.sin(6 * k), k / 8) + V(0, 0, 0.035) for k in range(9)], 0.022, 4), "glow", flat=1.0)
    for k, (x, y, r) in enumerate(((-0.8, -1.32, 0.15), (-0.45, -1.36, 0.19), (0.0, -1.34, 0.22), (0.42, -1.36, 0.18), (0.80, -1.30, 0.14))):
        p.add(ball((x, y, z0 + 0.42), r, 0.75, n=8, m=5), "snow", flat=0.98)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.50, 0.70, 0.70), (s * 0.56, 1.06, 0.36), (s * 0.58, 1.10, 0.0), (s * 0.52, 1.00, -0.48), (s * 0.20, 0.80, -0.60)], 3), 0.06, 6, radii=[1.4, 1.2, 1, 0.8, 0.25]), "ice", flat=0.96)


@x_("snow_globe")
def _(p):
    """a whole winter in a glass ball: one house, two trees, and it's always just begun to snow"""
    p.add(tube(vee(0.56), 0.026, 5), "silver")
    c = V(0, 0.24, -0.86)
    p.add(tube([c + V(0, -0.40, 0), c + V(0, -0.36, 0), c + V(0, -0.24, 0), c + V(0, -0.20, 0)], 0.25, 10, radii=[1.0, 1.05, 0.9, 0.86]), "wood", flat=0.94)
    p.add(tube([c + V(0, -0.22, 0), c + V(0, -0.17, 0), c + V(0, -0.12, 0)], 0.22, 10, radii=[0.9, 0.95, 0.5]), "snow", flat=1.0)
    p.add(ball(c, 0.27, n=12, m=8), "glass", flat=1.0)
    p.add(box(c[0], c[1] - 0.09, c[2], 0.13, 0.11, 0.11, 0.01), "red")
    for s in (-1, 1):
        p.add(sheet([(-0.075, 0), (0.075, 0), (0.075, 0.10), (-0.075, 0.10)], plane(tuple(c + V(s * 0.085, -0.045, 0)), (0, 0, 1), (-s * 0.75, 0.66, 0)), t=0.02, b=0.005, back=True), "snow", flat=1.0)
        p.add(tube([c + V(s * 0.155, -0.15, 0.01), c + V(s * 0.155, 0.06, 0.01)], 0.06, 6, radii=[1.0, 0.05]), "green")
    p.add(box(c[0], c[1] - 0.09, c[2] - 0.058, 0.03, 0.04, 0.01, 0.002), "glow", flat=1.0)
    for q in ((-0.10, 0.12, -0.08), (0.04, 0.17, -0.04), (0.13, 0.08, -0.10), (-0.03, 0.06, -0.15), (0.09, -0.01, -0.16), (-0.15, 0.02, -0.09)):
        p.add(ball(c + V(*q), 0.016, n=5, m=3), "snow", flat=1.0)
    p.add(hoop(tuple(c + V(0, 0.30, 0.02)), 0.055, (1, 0, 0), 0.022, 8, 4), "silver")


@x_("ice_claws", "arm")
def _(p):
    """gloves of clear ice, grown a little past the end"""
    p.add(boxy(-0.44, -1.05, 0.572, 0.572, 0.12, 0.05), "ice", flat=0.92)
    p.add(band(-0.30, -0.50, 0.5, 0.5, 0.125, b=0.035), "snow", flat=0.98)
    for k in range(4):
        z = -0.39 + 0.26 * k
        p.add(gem((0, 0, 0), 0.10, 0.27, 0.10, 6).rot("z", 5).move(0.50, -1.14, z), "ice" if k % 2 else "glow", flat=1.0)
    for x, y, z, h, a in ((0.60, -0.44, -0.30, 0.34, 26), (0.63, -0.36, 0.0, 0.46, 20), (0.60, -0.44, 0.30, 0.34, 28)):
        p.add(gem((0, 0, 0), 0.09, h, 0.09, 6).move(0, h * 0.7, 0).rot("z", -a).move(x, y, z), "ice", flat=1.0)
    for q, n in around("arm", -0.50, 0.13, 10, 0.1):
        p.add(icicle(q, q + V(0, -0.15, 0) + n * 0.01, 0.038, 5), "snow", flat=1.0)


@x_("ice_skates", "leg")
def _(p):
    """white boots on long silver blades: the only one in the Gate who likes the floor"""
    up, so = boot_foot(-0.58, 0.09, 0.13)
    p.add(up, "main", flat=0.98), p.add(so, "silver", flat=0.9)
    p.add(shaft(-0.06, -0.60, 0.095, 0.03), "main", flat=0.92)
    fur_ring(p, [(q, n) for q, n in around("leg", -0.06, 0.12, 14)], "fur", L=0.20, rows=1, seed=6, h=0.05, flat=0.97)
    L = limb_rows("leg", 0.12)
    for y in (-0.24, -0.36, -0.48):
        for s in (-1, 1):
            p.add(line([(-0.11 * s, y - 0.045), (0.11 * s, y + 0.045)], L.at("f"), w=0.03, t=0.018), "blue")
    b = ccw([(-0.72, -1.13), (0.64, -1.13), (0.66, -1.20), (0.52, -1.25), (-0.66, -1.25), (-0.94, -1.16), (-0.98, -1.04), (-0.90, -1.04), (-0.86, -1.11)])
    p.add(sheet(b, plane((-0.03, 0, 0), (0, 0, 1), (0, 1, 0)), t=0.06, b=0.012, back=True), "silver", flat=1.0)
    for z in (-0.48, 0.0, 0.42):
        p.add(tube([(0, -1.0, z), (0, -1.15, z)], 0.055, 6, radii=[1.2, 0.8]), "silver")


# ── THE LOST CONSTELLATION ────────────────────────────────────────────────────
@x_("night_hat", "head")
def _(p):
    """a tall soft hat cut from the night: it bends at the top, and there are stars on it that weren't sewn"""
    def brim(u, v):
        a = 2 * math.pi * u
        r = lerp(0.70, 1.22, v)
        return V(r * math.sin(a), 0.32 - 0.10 * v ** 1.4 + 0.07 * math.sin(2 * a + 0.9) * v, -r * math.cos(a))
    p.add(grid(brim, 24, 3, t=-0.05, wrap=True), "main", flat=0.9)
    p.add(tube([brim(i / 24, 1.0) for i in range(24)], 0.032, 4, closed=True), "gold")
    C = curve([(0, 0.32, 0), (0, 0.80, 0.03), (0.04, 1.30, 0.14), (0.20, 1.66, 0.34), (0.50, 1.74, 0.56)], 5)
    n = len(C)
    R = [0.74 * (1 - (i / (n - 1)) ** 0.92) + 0.03 for i in range(n)]
    p.add(tube(C, 1.0, 14, radii=R), "main", flat=0.95)
    p.add(ring_rows([(0.50, 0.70), (0.48, 0.765, "e"), (0.36, 0.785, "e"), (0.33, 0.72, "e")], top=False, bottom=False), "gold", flat=0.94)
    p.add(sheet([(-0.13, -0.11), (0.13, -0.11), (0.13, 0.11), (-0.13, 0.11)], FRONT(-0.79, 0, 0.42), t=0.03, b=0.01), "gold")
    end = V(*C[-1])
    p.add(gem((0, 0, 0), 0.10, 0.16, 0.10, 6).move(*(end + V(0.06, -0.14, 0.05))), "star", flat=1.0)
    p.add(tube([end, end + V(0.06, -0.05, 0.05)], 0.02, 4), "gold")
    for k, (i, a, r) in enumerate(((3, -30, 0.085), (5, 25, 0.07), (8, -12, 0.095), (6, -75, 0.06), (4, 80, 0.075), (10, 40, 0.06), (12, -20, 0.05), (7, 150, 0.085), (4, 200, 0.07))):
        if i >= n:
            continue
        q, rr = V(*C[i]), R[i]
        t = math.radians(a)
        d = V(math.sin(t), 0.35, -math.cos(t))
        d = unit(d)
        o = q + V(d[0], 0, d[2]) * rr * 1.0 + V(0, 0.03, 0)
        e = unit(np.cross(V(0, 1, 0), d))
        p.add(sheet(star4(r, r * 1.25, 0.32), plane(tuple(o), tuple(e), tuple(np.cross(d, e))), t=0.03, b=0.006, back=True), "star", flat=1.0)


@x_("orrery")
def _(p):
    """a brass orrery behind the shoulders: three rings, a sun, and worlds that keep their own time"""
    c = V(0, 0.78, 1.02)
    p.add(tube([(0, -0.30, 0.56), (0, 0.10, 0.74), (0, 0.50, 0.96), tuple(c)], 0.05, 6), "gold")
    p.add(box(0, -0.30, 0.58, 0.50, 0.30, 0.10, 0.03), "gold", flat=0.9)
    p.add(ball(c, 0.19, n=12, m=8), "glow", flat=1.0)
    for r, ax, w in ((0.52, (0.25, 0.35, 1), 0.026), (0.86, (-0.35, 0.2, 1), 0.030), (1.20, (0.12, -0.28, 1), 0.034)):
        p.add(hoop(tuple(c), r, ax, w, 30, 5), "gold", flat=0.96)
    def on_ring(r, ax, a):
        ax = unit(V(*ax))
        e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
        e2 = np.cross(ax, e1)
        return c + (e1 * math.cos(a) + e2 * math.sin(a)) * r
    for r, ax, a, q, s in ((0.52, (0.25, 0.35, 1), 0.6, 0.085, "red"), (0.52, (0.25, 0.35, 1), 3.4, 0.06, "sand"), (0.86, (-0.35, 0.2, 1), 1.9, 0.12, "blue"), (0.86, (-0.35, 0.2, 1), 5.2, 0.075, "white"), (1.20, (0.12, -0.28, 1), 0.2, 0.14, "sand"), (1.20, (0.12, -0.28, 1), 2.6, 0.10, "green"), (1.20, (0.12, -0.28, 1), 4.4, 0.085, "blue")):
        o = on_ring(r, ax, a)
        p.add(ball(o, q, n=9, m=6), s, flat=0.98)
        if q == 0.14:
            p.add(hoop(tuple(o), q * 1.6, (0.4, 1, 0.3), 0.02, 14, 4), "gold")
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.add(gem((0, 0, 0), 0.03, 0.09, 0.03, 4).rot("z", 90 - math.degrees(a) - 0).move(*(c + V(math.cos(a), math.sin(a), 0) * 0.29)), "glow", flat=1.0)


@x_("ringed_ring", "arm")
def _(p):
    """a ring with a ring: the small planet turns if you leave it alone"""
    p.add(band(-0.83, -0.92, 0.485, 0.485, 0.05, b=0.02, inn=0.05), "gold")
    c = V(0.80, -0.875, 0)
    p.add(tube([(0.52, -0.875, 0), (0.64, -0.875, 0)], 0.09, 7, radii=[1.1, 0.7]), "gold")
    p.add(ball(c, 0.17, n=11, m=7), "main", flat=1.0)
    for y in (-0.05, 0.05):
        p.add(tube([c + V(0, y - 0.012, 0), c + V(0, y + 0.012, 0)], 0.166, 11), "sand")
    p.add(hoop(tuple(c), 0.29, (0.45, 1, 0.25), 0.032, 18, 4), "glow", flat=1.0)
    p.add(ball(c + V(0.12, 0.17, -0.22), 0.045, n=6, m=4), "white")


@x_("star_chart")
def _(p):
    """a case of charts at the hip, one half unrolled: the last page is missing a corner of the sky"""
    HIP(p, tube([(-0.36, 0.04, -0.17), (-0.32, 0.03, -0.17), (0.34, -0.15, -0.17), (0.38, -0.16, -0.17)], 0.115, 9, radii=[0.8, 1, 1, 0.8]), "leather", 0.92)
    for x, y in ((-0.33, 0.035), (0.0, -0.057), (0.34, -0.15)):
        HIP(p, tube([(x - 0.025, y + 0.007, -0.17), (x + 0.025, y - 0.007, -0.17)], 0.13, 9), "gold")
    S = lambda u, v, off=0.0: V(u, v - u * 0.27, -0.30 - 0.05 * math.sin(v * 5) - off)
    q = [(-0.26, -0.08), (0.26, -0.08), (0.27, -0.50), (0.14, -0.56), (0.10, -0.74), (-0.25, -0.76)]
    HIP(p, sheet(ccw(q), S, t=0.022, b=0.006, cv=[-0.2, -0.35, -0.5, -0.62], back=True), "paper", 0.98)
    st = [(-0.17, -0.20), (-0.06, -0.26), (0.05, -0.22), (0.14, -0.34), (0.02, -0.44), (-0.10, -0.40), (-0.16, -0.60)]
    for a, b in zip(st[:-1], st[1:]):
        HIP(p, line([a, b], S, w=0.010, t=0.008, off=0.022), "ink", 1.0)
    for u, v in st:
        HIP(p, sheet(at(star4(0.032, 0.032, 0.34), u, v), S, t=0.012, b=0.003, off=0.024), "star", 1.0)
    for x in (-0.18, 0.18):
        HIP(p, tube([(x, 0.02 - x * 0.27, -0.12), (x * 0.8, 0.22, -0.05)], 0.022, 4), "gold")


@x_("falling_stars", "head", ao=False)
def _(p):
    """a string of stars down each side of the hair, the last one still falling"""
    for s in (-1, 1):
        a = V(s * 0.70, 0.26, -0.18)
        P = curve([a, a + V(s * 0.06, -0.26, -0.03), a + V(s * 0.07, -0.58, 0.0), a + V(s * 0.10, -0.92, 0.05)], 4)
        p.add(tube(P, 0.010, 4), "gold")
        p.add(hoop(tuple(a), 0.05, (s, 0, 0), 0.018, 8, 4), "gold")
        for i, r in ((2, 0.075), (5, 0.10), (8, 0.07), (len(P) - 1, 0.13)):
            q = V(*P[min(i, len(P) - 1)])
            p.add(sheet(star4(r, r * 1.25, 0.34), plane(tuple(q + V(s * 0.02, 0, 0)), (0, 0, -s), (0, 1, 0)), t=0.035, b=0.008, back=True), "star", flat=1.0)
            p.add(sheet(star4(r * 0.8, r, 0.34), plane(tuple(q + V(0, 0, 0.0)), (s, 0, 0), (0, 1, 0)), t=0.03, b=0.006, back=True), "star", flat=0.96)

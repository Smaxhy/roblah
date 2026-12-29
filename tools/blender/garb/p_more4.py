"""
THE SECOND PACK, fourth book: body gear out of the Gates (Hunter/WearablesGate BODY): shoulders, arms, chest
rig and thigh, a model each. Made as p_more.py is; pads and bands ride the arm, thigh pieces the leg.
"""
from p_more3 import *
from p_rig import D, FR, side, strap

UPRIGHT = [math.radians(a) for a in range(0, 360, 30)]


def seg(a, b, r, n=8, **kw):
    return tube([V(*a), V(*b)], r, n, **kw)


def spin(axis, c, rows, n=12, **kw):
    """a turned thing along an axis: rows of (how far along, radius)"""
    ax, c = unit(V(*axis)), V(*c)
    top = max(r for _, r in rows)
    return tube([c + ax * y for y, _ in rows], top, n, radii=[max(0.03, r / top) for _, r in rows], **kw)


def links(P, r=0.05, k=0.016):
    """a chain along a path: every other link turned"""
    m = Mesh()
    P = [V(*q) for q in P]
    for i, (a, b) in enumerate(zip(P, P[1:])):
        d = unit(b - a)
        s = unit(np.cross(d, V(0, 0, 1) if i % 2 else V(0, 1, 0.01)))
        m.add(hoop(tuple((a + b) / 2), r, tuple(s), k, 7, 3))
    return m


# ── THE COOPER'S BARREL ───────────────────────────────────────────────────────
@x_("cooper_pads", "arm")
def _(p):
    """half a cask over each shoulder, its hoops still on"""
    c = V(-0.02, 0.46, 0)
    r = lambda z: 0.80 + 0.09 * (1 - (z / 0.62) ** 2)
    n = 7
    for k in range(n):
        a0, a1 = math.radians(lerp(112, -14, k / n) - 0.9), math.radians(lerp(112, -14, (k + 1) / n) + 0.9)

        def stave(u, v, a0=a0, a1=a1, k=k):
            a, z = lerp(a0, a1, u), lerp(-0.62, 0.62, v)
            q = r(z) + (0.012 if k % 2 else 0)
            return c + V(q * math.cos(a), q * math.sin(a), z)
        p.add(grid(stave, 2, 6, t=0.08), "wood" if k % 2 else "dark", flat=0.96)
    for z in (-0.46, 0.46, -0.16, 0.16):
        q = r(z) + 0.022
        p.add(tube([c + V(q * math.cos(a), q * math.sin(a), z) for a in np.radians(np.linspace(114, -16, 14))], 0.045, 4, flat=0.6), "iron", flat=0.95)
        p.add(ball(c + V((q + 0.03) * math.cos(0.35), (q + 0.03) * math.sin(0.35), z), 0.036, n=5, m=3), "iron")
    d = V(math.cos(0.85), math.sin(0.85), 0)  # (the bung)
    p.add(seg(c + d * 0.86, c + d * 1.02, 0.10, 8, radii=[0.8, 1.0]), "cork", flat=0.95)


@x_("cooper_band", "arm")
def _(p):
    """a small cask with no ends, just wide enough for an arm"""
    P = around("arm", 0.0, 0.10, 20)
    for k, (q, d) in enumerate(P):
        side_ = unit(np.cross(d, V(0, 1, 0)))
        p.add(sheet([(-0.115, -0.13), (0.115, -0.13), (0.115, 0.44), (-0.115, 0.44)], plane(tuple(q + d * 0.012 * (k % 2)), tuple(side_ * -1), (0, 1, 0)), t=0.06, b=0.012), "wood" if k % 2 else "dark", flat=0.97)
    for y in (0.35, -0.05):
        p.add(band(y + 0.045, y - 0.045, 0.5, 0.5, 0.20, b=0.012), "iron", flat=0.94)
        p.add(ball((0.71, y, -0.16), 0.035, n=5, m=3), "iron")
        p.add(ball((0.71, y, -0.28), 0.035, n=5, m=3), "iron")


@x_("cooper_rig")
def _(p):
    """the lid of the barrel worn as a breastplate, its mark burned in"""
    strap(p, -0.60, -0.96, -0.30)
    strap(p, 0.60, 0.96, -0.30)
    c, R = (0, 0.24), 0.62
    S = plane((0, 0, -D - 0.03), (-1, 0, 0), (0, 1, 0))
    ws = [-0.62, -0.36, -0.12, 0.13, 0.38, 0.62]
    for k in range(5):
        y0, y1 = ws[k] + 0.008, ws[k + 1] - 0.008
        half = lambda y: math.sqrt(max(0.0, R * R - y * y))
        L = [(-half(y), c[1] + y) for y in np.linspace(y0, y1, 5)]
        q = [(-u, v) for u, v in L] + L[::-1]
        p.add(sheet(ccw([a for i, a in enumerate(q) if i == 0 or abs(a[0] - q[i - 1][0]) + abs(a[1] - q[i - 1][1]) > 1e-4]), S, t=0.08 + 0.01 * (k % 2), b=0.014), "wood" if k % 2 else "dark", flat=0.97)
    p.add(hoop((0, c[1], -D - 0.07), R + 0.015, (0, 0, 1), 0.055, 26, 5), "iron", flat=0.96)
    # (this side up: an arrow over a line)
    p.add(line([(0, c[1] - 0.10), (0, c[1] + 0.12)], S, w=0.045, t=0.014, off=0.088), "brand")
    p.add(sheet(ccw([(-0.15, c[1] + 0.04), (0, c[1] + 0.23), (0.15, c[1] + 0.04)]), S, t=0.014, b=0.004, off=0.088), "brand")
    p.add(line([(-0.15, c[1] - 0.17), (0.15, c[1] - 0.17)], S, w=0.026, t=0.014, off=0.088), "brand")
    p.add(hoop((0, c[1], -D - 0.125), 0.30, (0, 0, 1), 0.016, 20, 3), "brand")
    for a in (45, 135, 225, 315):
        p.add(ball(((R + 0.015) * math.sin(math.radians(a)), c[1] + (R + 0.015) * math.cos(math.radians(a)), -D - 0.13), 0.042, n=6, m=4), "iron")


@x_("cooper_keg", "leg")
def _(p):
    """a keg on the hip with a tap that drips"""
    for y in (0.42, -0.06):
        p.add(band(y + 0.05, y - 0.05, 0.5, 0.5, 0.115, b=0.014), "leather", flat=0.9)
    c = (0.86, 0.18, 0)
    p.add(spin((0, 1, 0), c, [(-0.42, 0.22), (-0.40, 0.26), (-0.20, 0.31), (0, 0.33), (0.20, 0.31), (0.40, 0.26), (0.42, 0.22)], 12), "wood", flat=0.96)
    for y, r in ((-0.33, 0.29), (-0.15, 0.325), (0.15, 0.325), (0.33, 0.29)):
        p.add(hoop((c[0], c[1] + y, 0), r + 0.005, (0, 1, 0), 0.028, 14, 4), "iron")
    p.add(seg((c[0], 0.02, -0.30), (c[0], 0.02, -0.48), 0.045, 7), "brass")
    p.add(seg((c[0], 0.04, -0.46), (c[0], -0.10, -0.46), 0.035, 6), "brass")
    p.add(seg((c[0] - 0.09, 0.10, -0.44), (c[0] + 0.09, 0.10, -0.44), 0.024, 5).add(seg((c[0], 0.03, -0.44), (c[0], 0.10, -0.44), 0.024, 5)), "brass")
    p.add(ball((c[0], -0.19, -0.46), 0.040, 1.35, n=7, m=5), "glow", flat=1.0)


# ── THE EARLY BAKERY ──────────────────────────────────────────────────────────
@x_("loaf_pads", "arm")
def _(p):
    """a round loaf on each shoulder, still warm"""
    c = V(0.10, 0.98, 0)
    p.add(ball(c, 0.72, 0.62, n=16, m=9), "crust", flat=0.96)
    P = lambda a, b: c + V(0.72 * math.cos(b) * math.cos(a), 0.72 * 0.62 * math.sin(b), 0.72 * math.cos(b) * math.sin(a))
    for k, z in enumerate((-0.34, 0.0, 0.34)):  # (three cuts across the top, open and pale)
        L = []
        for x in np.linspace(-0.34, 0.46, 7):
            y = 0.62 * math.sqrt(max(0.02, 0.72 ** 2 - x * x - (z + 0.10 * x) ** 2))
            L.append(c + V(x, y, z + 0.10 * x))
        p.add(tube(L, 0.085, 6, radii=[0.15, 0.7, 1, 1, 1, 0.7, 0.15], flat=0.45), "crumb", flat=1.0)
        p.add(tube([q + V(0, 0.025, -0.075) for q in L[1:-1]], 0.028, 4, radii=[0.3, 1, 1, 1, 0.3]), "dark", flat=1.0)
    for k in range(14):  # (flour and seeds)
        a, b = 2.4 * k, 0.30 + 0.45 * ((k * 0.37) % 1)
        q = P(a, b)
        p.add(ball(q, 0.030, 0.7, n=5, m=3), "flour" if k % 3 else "dark")


@x_("plait_band", "arm")
def _(p):
    """a plaited loaf, baked round and worn above the elbow"""
    n = 60
    P = around("arm", 0.20, 0.15, n)
    for s in range(3):
        L = []
        for k, (q, d) in enumerate(P):
            t = 2 * math.pi * (k * 7 / n + s / 3)
            L.append(q + V(0, 0.135 * math.sin(t), 0) + d * (0.050 * math.sin(2 * t)))
        p.add(tube(L, 0.095, 6, closed=True), "crust" if s else "gloss", flat=0.98)
    for k in range(0, n, 3):
        q, d = P[k]
        p.add(ball(q + d * 0.125 + V(0, 0.10 * math.sin(k * 2.1), 0), 0.026, 1.3, n=5, m=3), "flour")


@x_("baker_rig")
def _(p):
    """a baker's bib with a rolling pin through its loops and a pretzel for a medal"""
    strap(p, -0.52, -0.96, -0.40, "red", 0.14)
    strap(p, 0.52, 0.96, -0.40, "red", 0.14)
    S = plane((0, 0, -D - 0.01), (-1, 0, 0), (0, 1, 0))
    q = [(-0.44, 0.80), (0.44, 0.80), (0.50, 0.40), (0.78, 0.22), (0.78, -0.62), (0.66, -0.74), (-0.66, -0.74), (-0.78, -0.62), (-0.78, 0.22), (-0.50, 0.40)]
    p.add(sheet(ccw(q), S, t=0.045, b=0.014), "cloth", flat=0.95)
    for x in (-0.40, -0.20, 0.0, 0.20, 0.40):  # (stripes at the foot)
        p.add(line([(x * 1.6, -0.50), (x * 1.6, -0.72)], S, w=0.035, t=0.010, off=0.045), "red")
    z = -D - 0.17
    p.add(seg((-0.50, 0.04, z), (0.50, 0.16, z), 0.115, 10), "wood", flat=0.98)
    for s in (-1, 1):
        a, b = V(s * 0.50, 0.10 + s * 0.06, z), V(s * 0.74, 0.10 + s * 0.09, z)
        p.add(tube([a, (a + b) / 2, b], 0.06, 7, radii=[0.6, 1.0, 0.8]), "wood")
        p.add(hoop((s * 0.34, 0.10 + s * 0.04, z), 0.135, (1, 0.12, 0), 0.026, 10, 4), "red")
    # (the pretzel)
    c = V(0, 0.52, -D - 0.10)
    L = curve([(-0.13, -0.13), (0.02, 0.0), (0.17, 0.11), (0.13, 0.22), (0.0, 0.15), (-0.13, 0.22), (-0.17, 0.11), (-0.02, 0.0), (0.13, -0.13)], 4)
    ring = curve([(-0.13, -0.13), (-0.22, -0.02), (-0.24, 0.12), (-0.13, 0.22)], 4), curve([(0.13, -0.13), (0.22, -0.02), (0.24, 0.12), (0.13, 0.22)], 4)
    lift = lambda W_: [c + V(u * 1.15, v * 1.0 - 0.04, -0.012 * math.sin(i * 0.9)) for i, (u, v) in enumerate(W_)]
    del L
    p.add(tube(lift(curve([(-0.02, -0.15), (-0.20, -0.10), (-0.25, 0.08), (-0.14, 0.20), (0.0, 0.08), (0.10, -0.06), (0.16, -0.16)], 4)), 0.045, 6), "gloss", flat=1.0)
    p.add(tube([q_ + V(0, 0, -0.03) for q_ in lift(curve([(0.02, -0.15), (0.20, -0.10), (0.25, 0.08), (0.14, 0.20), (0.0, 0.08), (-0.10, -0.06), (-0.16, -0.16)], 4))], 0.045, 6), "gloss", flat=1.0)
    del ring


@x_("flour_sack", "leg")
def _(p):
    """a small sack of flour and its scoop"""
    p.add(band(0.46, 0.34, 0.5, 0.5, 0.115, b=0.016), "leather", flat=0.9)
    c = V(0.84, 0.02, 0.02)
    p.add(tube([c + V(0, y, 0) for y in (-0.34, -0.31, -0.16, 0.04, 0.22, 0.32, 0.36, 0.42, 0.50)], 0.33, 11, radii=[0.55, 0.85, 1.0, 0.96, 0.72, 0.42, 0.34, 0.50, 0.62], flat=0.9), "cloth", flat=0.94)
    p.add(hoop(tuple(c + V(0, 0.345, 0)), 0.125, (0, 1, 0), 0.030, 10, 4), "red")
    S = plane((c[0] + 0.30, c[1] - 0.04, c[2]), (0, 0, -1), (0, 1, 0))
    p.add(line([(-0.09, 0.02), (0.0, 0.10), (0.09, 0.02), (0.0, -0.10)], S, w=0.018, t=0.012, off=0.0, closed=True), "red")
    p.add(tube([c + V(0.02, 0.40, -0.02), c + V(0.10, 0.74, -0.14)], 0.032, 6), "wood")
    p.add(tube([c + V(0.10, 0.74, -0.14), c + V(0.14, 0.90, -0.20)], 0.085, 8, radii=[0.7, 1.05], flat=0.6), "wood")
    p.add(ball(c + V(0, 0.50, 0), 0.15, 0.55, n=8, m=4), "flour")


# ── THE MAGPIE'S SHARE ────────────────────────────────────────────────────────
@x_("magpie_pads", "arm")
def _(p):
    """a folded wing over each shoulder: white above, black and blue below"""
    p.add(tube([(0.02, 1.06, -0.52), (0.10, 1.14, -0.30), (0.10, 1.17, 0.0), (0.08, 1.13, 0.30), (0.02, 1.04, 0.54)], 0.36, 9, radii=[0.45, 0.85, 1.0, 0.85, 0.4], flat=0.55), "black", flat=0.95)
    rows = (("sheen", 6, 0.62, 1.10, 0.60, 0.98, 0.46), ("black", 6, 0.60, 0.80, 0.64, 1.05, 0.42), ("white", 5, 0.52, 0.46, 0.66, 1.14, 0.42))
    for row, (slot, n, off, L, r, y, w) in enumerate(rows):
        for k in range(n):
            t = k / (n - 1)
            a = math.radians(lerp(-74, 80, t))
            d = V(math.cos(a), 0, math.sin(a))
            c = V(0, y - 0.05 * abs(2 * t - 1), 0) + d * r
            l = L * (0.62 + 0.52 * t)  # (longest behind)
            P = [c - d * 0.10, c + d * 0.10 + V(0, -l * 0.35, 0.05), c + d * 0.09 + V(0, -l, 0.22 * t + 0.05)]
            p.add(lock(P, w, 0.055, out=tuple(d), root=0.8, peak=0.5, point=0.35), slot, flat=0.95)
    q = V(0.77, 0.60, -0.14)  # (one of the rings it took, on a feather)
    p.add(hoop(tuple(q), 0.105, (0.25, 1, 0.1), 0.026, 12, 5), "gold")
    p.add(gem((0, 0, 0), 0.055, 0.055, 0.05, 6).rot("y", -90).move(q[0] + 0.12, q[1], q[2]), "gem", flat=1.0)


@x_("magpie_band", "arm")
def _(p):
    """four rings nobody misses, and a key somebody does, on one black cord"""
    p.add(band(0.30, 0.20, 0.5, 0.5, 0.11, b=0.03), "black", flat=0.9)
    P = around("arm", 0.25, 0.155, 24)
    for k in range(0, 24, 3):
        q, d = P[k]
        t = np.cross(d, V(0, 1, 0))
        slot = ("gold", "silver")[(k // 3) % 2]
        p.add(hoop(tuple(q), 0.135, tuple(t), 0.026, 12, 4), slot)
        if k % 2 == 0:
            p.add(ball(q + d * 0.15, 0.055, n=6, m=4), "gem" if k % 4 == 0 else "blue", flat=1.0)
    x = 0.72
    p.add(hoop((x, 0.02, 0.06), 0.095, (1, 0, 0), 0.026, 10, 4).add(seg((x, -0.07, 0.06), (x, -0.44, 0.06), 0.026, 5)), "gold")
    for y, w in ((-0.42, 0.12), (-0.33, 0.08)):
        p.add(box(x, y, 0.06 - w / 2, 0.04, 0.05, w, 0.008), "gold")


@x_("magpie_rig")
def _(p):
    """everything that shone, hung on one chain"""
    strap(p, -0.60, 0.96, -0.46, "black", 0.15)
    z = -D - 0.05
    C = curve([(0.62, 0.92, z), (0.44, 0.56, z - 0.02), (0.06, 0.30, z - 0.04), (-0.36, 0.34, z - 0.03), (-0.66, 0.66, z)], 5)
    p.add(links(C, 0.060, 0.018), "silver")
    # (a watch that stopped, a spoon, an earring, a bell, a coin with a hole)
    c = V(0.06, 0.02, z - 0.04)
    p.add(disc(tuple(c), 0.185, 0.06, (0, 0, -1), 14), "gold", flat=0.98)
    p.add(disc(tuple(c + V(0, 0, -0.06)), 0.145, 0.015, (0, 0, -1), 14), "white")
    p.add(seg(c + V(0, 0, -0.082), c + V(-0.08, 0.06, -0.082), 0.012, 4).add(seg(c + V(0, 0, -0.082), c + V(0.02, 0.11, -0.082), 0.012, 4)), "black")
    p.add(hoop(tuple(c + V(0, 0.225, 0)), 0.050, (0.2, 0, 1), 0.016, 8, 4), "gold")
    c = V(-0.30, 0.10, z - 0.02)  # (the spoon)
    p.add(seg(c + V(0, 0.22, 0), c + V(-0.02, -0.14, 0), 0.022, 5), "silver")
    p.add(ball(c + V(-0.025, -0.24, 0), 0.085, 1.35, n=8, m=5, sz=0.35), "silver", flat=1.0)
    c = V(0.42, 0.28, z - 0.01)  # (the earring)
    p.add(seg(c + V(0, 0.16, 0), c + V(0, 0.02, 0), 0.014, 4), "gold")
    p.add(shard(tuple(c + V(0, -0.10, 0)), 0.07, 0.14, 0.06), "blue", flat=1.0)
    c = V(-0.58, 0.38, z - 0.01)  # (the bell)
    p.add(spin((0, -1, 0), c + V(0, 0.12, 0), [(0, 0.02), (0.03, 0.055), (0.12, 0.075), (0.18, 0.105), (0.20, 0.10)], 9), "gold", flat=0.98)
    p.add(ball(c + V(0, -0.10, 0), 0.032, n=6, m=4), "silver")
    p.add(hoop((0.66, 0.56, z - 0.02), 0.075, (0, 0, 1), 0.035, 12, 4), "gold")


@x_("magpie_nest", "leg")
def _(p):
    """a nest on the thigh with three things in it that aren't eggs"""
    p.add(band(0.36, 0.26, 0.5, 0.5, 0.11, b=0.016), "black", flat=0.9)
    c = V(0.80, 0.16, 0)
    rnd = np.random.RandomState(5)
    for k in range(26):
        a, l = rnd.uniform(0, 2 * math.pi), rnd.uniform(0.7, 1.2)
        y = lerp(-0.16, 0.12, (k % 9) / 8)
        r = lerp(0.20, 0.36, (k % 9) / 8)
        L = [c + V(r * math.cos(a + t) * 0.95, y + 0.03 * math.sin(k + 3 * t), r * math.sin(a + t) * 1.15) for t in np.linspace(-l, l, 5)]
        p.add(tube(L, 0.028, 4, radii=[0.4, 1, 1, 1, 0.4]), "twig" if k % 3 else "straw", flat=0.95)
    p.add(ball(c + V(0, -0.08, 0), 0.26, 0.45, n=9, m=5), "twig", flat=0.9)
    p.add(ball(c + V(0.05, 0.12, -0.14), 0.105, 1.2, n=8, m=6), "blue", flat=1.0)
    p.add(ball(c + V(0.08, 0.12, 0.13), 0.105, 1.2, n=8, m=6), "silver", flat=1.0)
    p.add(disc(tuple(c + V(-0.06, 0.17, 0.0)), 0.115, 0.035, (0.5, 0.8, 0.1), 12), "gold")


# ── THE BULL'S YOKE ───────────────────────────────────────────────────────────
@x_("bull_pads", "arm")
def _(p):
    """a horn on each shoulder, out of a shaggy hide"""
    p.add(tube([(0.0, 1.16, 0.0), (0.0, 1.08, 0.0), (0.0, 0.94, 0.0)], 0.80, 12, radii=[0.45, 0.80, 0.86]), "leather", flat=0.95)
    for row, (n, r, y, L, w) in enumerate(((9, 0.60, 0.96, 0.52, 0.30), (8, 0.46, 1.10, 0.42, 0.28))):
        for k in range(n):
            a = math.radians(lerp(-104, 104, k / (n - 1)))
            d = V(math.cos(a), 0, math.sin(a))
            c = V(0, y, 0) + d * r
            l = L * (1 + 0.22 * math.sin(k * 2.7 + row))
            p.add(lock([c - d * 0.10, c + d * 0.13 + V(0, -l * 0.4, 0), c + d * 0.10 + V(0, -l, 0.05 * math.sin(k * 1.9))], w, 0.10, out=tuple(d), root=0.8, peak=0.4, point=0.9), "fur", flat=0.92)
    H_ = curve([(0.34, 1.04, 0.02), (0.72, 1.12, 0.02), (1.06, 1.26, -0.08), (1.24, 1.56, -0.28), (1.20, 1.88, -0.50)], 5)
    m = len(H_)
    R = [lerp(1.0, 0.10, (i / (m - 1)) ** 1.25) for i in range(m)]
    k = m - 6
    p.add(tube(H_[:k + 1], 0.20, 10, radii=R[:k + 1]), "horn", flat=0.97)
    p.add(tube(H_[k:], 0.215, 10, radii=R[k:]), "gold", flat=1.0)
    for i in (3, 5, 7, 9):  # (its rings of growth)
        p.add(hoop(tuple(H_[i]), 0.20 * R[i] + 0.004, tuple(unit(V(*H_[i + 1]) - V(*H_[i - 1]))), 0.018, 11, 4), "dark")
    p.add(hoop(tuple(H_[1]), 0.215, tuple(unit(V(*H_[2]) - V(*H_[0]))), 0.045, 12, 5), "gold")


@x_("bull_band", "arm")
def _(p):
    """a red band and the ring that nobody ever led him by"""
    p.add(band(0.42, 0.10, 0.5, 0.5, 0.10, b=0.024), "red", flat=0.92)
    for y in (0.40, 0.12):
        p.add(band(y + 0.03, y - 0.03, 0.5, 0.5, 0.125, b=0.01), "gold")
    p.add(ball((0.66, 0.26, 0), 0.10, n=8, m=5, sz=1.0), "gold", flat=0.98)
    a = np.radians(np.linspace(-62, 242, 20))
    p.add(tube([(0.74 + 0.05 * math.sin(t), 0.02 + 0.24 * -math.sin(t) * -1, 0.24 * math.cos(t)) for t in a], 0.045, 7, radii=[0.8] + [1] * 18 + [0.8]), "gold", flat=1.0)
    for t in (a[0], a[-1]):
        p.add(ball((0.74 + 0.05 * math.sin(t), 0.02 + 0.24 * math.sin(t), 0.24 * math.cos(t)), 0.062, n=6, m=4), "gold")


@x_("bull_yoke")
def _(p):
    """the yoke itself, still on, and the bell that said where he was"""
    strap(p, -0.62, -0.96, -0.20)
    strap(p, 0.62, 0.96, -0.20)
    z = -D - 0.14
    B = curve([(-1.06, 0.74, z + 0.14), (-0.80, 0.86, z), (-0.40, 0.74, z), (0, 0.64, z), (0.40, 0.74, z), (0.80, 0.86, z), (1.06, 0.74, z + 0.14)], 4)
    p.add(tube(B, 0.155, 9, radii=[0.62] + [0.9] * 3 + [1.05] * 5 + [1.0] * (len(B) - 18) + [1.05] * 5 + [0.9] * 3 + [0.62]), "wood", flat=0.95)
    for x, y in ((-0.60, 0.80), (0.60, 0.80)):
        p.add(hoop((x, y, z), 0.165, (1, 0.25 if x < 0 else -0.25, 0), 0.04, 12, 5), "iron")
    for x in (-0.24, 0.24):
        p.add(hoop((x, 0.68, z), 0.17, (1, 0, 0), 0.03, 12, 4), "iron")
    # (the bell)
    c = V(0, 0.44, z + 0.01)
    p.add(tube(curve([(-0.10, 0.60, z), (-0.10, 0.46, z), (0.10, 0.46, z), (0.10, 0.60, z)], 3), 0.030, 5), "leather")
    p.add(tube([c + V(0, -0.02, 0), c + V(0, -0.06, 0), c + V(0, -0.34, 0), c + V(0, -0.40, 0)], 0.26, 4, radii=[0.45, 0.66, 1.0, 1.06], flat=0.72, up=(0, 0, 1)), "gold", flat=0.94)
    p.add(ball(c + V(0, -0.44, 0), 0.065, n=7, m=5), "iron")
    p.add(line([(-0.16, 0.12), (0.16, 0.12)], plane((0, 0, z - 0.155), (-1, 0, 0), (0, 1, 0)), w=0.020, t=0.02), "red")


@x_("bull_hoof", "leg")
def _(p):
    """a split hoof over the knee, hair and all"""
    p.add(band(0.30, 0.18, 0.5, 0.5, 0.11, b=0.016), "leather", flat=0.9)
    for s in (-1, 1):
        q = [(0.025 * s, 0.24), (0.30 * s, 0.20), (0.36 * s, -0.10), (0.30 * s, -0.34), (0.15 * s, -0.40), (0.04 * s, -0.30)]
        p.add(sheet(ccw(q), plane((0, 0, -0.58), (-1, 0, 0), (0, 1, 0)), t=0.16, b=0.05), "horn_dark", flat=0.94)
        p.add(line([(0.33 * s, -0.12), (0.05 * s, -0.10)], plane((0, 0, -0.74), (-1, 0, 0), (0, 1, 0)), w=0.014, t=0.012), "horn")
    for k in range(7):
        x = lerp(-0.42, 0.42, k / 6)
        l = 0.30 + 0.07 * math.sin(k * 2.3)
        d = V(0.5 * x, 0, -1)
        c = V(x, 0.34, -0.56)
        p.add(lock([c, c + d * 0.17 + V(0, -l * 0.4, 0), c + d * 0.15 + V(0.02 * math.sin(k), -l, 0)], 0.19, 0.08, out=(0, 0, -1), root=0.8, peak=0.4, point=0.9), "fur", flat=0.93)
    for z in (-0.18, 0.12):
        p.add(ball((0.64, 0.24, z), 0.045, n=6, m=4), "gold")


# ── THE OCTOPUS THAT STAYED ───────────────────────────────────────────────────
def arm_of(p, C, r=0.11, n=7, suck=None, slot="main"):
    """one of its arms along a path, thinner and thinner, pale cups along `suck` (which way they face)"""
    C = [V(*q) for q in curve(C, 4)]
    m = len(C)
    p.add(tube(C, r, n, radii=[lerp(1.0, 0.16, (i / (m - 1)) ** 1.1) for i in range(m)]), slot, flat=0.98)
    if suck is not None:
        for i in range(1, m - 2, 2):
            k = r * lerp(1.0, 0.16, (i / (m - 1)) ** 1.1)
            d = unit(suck(C[i]) if callable(suck) else V(*suck))
            p.add(ball(C[i] + d * k * 0.86, k * 0.46, n=6, m=3), "under")


@x_("octopus_pads", "arm")
def _(p):
    """an octopus on each shoulder, holding on"""
    c = V(0.06, 1.34, 0.10)
    p.add(tube([c + V(0, -0.34, -0.10), c + V(0, -0.22, -0.08), c + V(0, -0.02, 0.0), c + V(0, 0.20, 0.10), c + V(0, 0.36, 0.22), c + V(0, 0.42, 0.30)], 0.36, 11, radii=[1.0, 0.82, 0.90, 1.0, 0.72, 0.2]), "main", flat=0.98)
    for s in (-1, 1):
        q = c + V(s * 0.20, -0.06, -0.28)
        eye(p, q, 0.095, (s * 0.35, 0.10, -1), "eye", "dark")
        p.add(ball(q + V(0, 0.07, 0.02), 0.095, 0.55, n=7, m=4), "main")
    for k, (x, y, z, r) in enumerate(((0.10, 0.22, -0.10, 0.05), (-0.12, 0.30, -0.02, 0.04), (0.24, 0.12, 0.12, 0.045), (0.04, 0.38, 0.06, 0.035))):
        p.add(ball(c + V(x, y, z), r, n=6, m=3), "under")
    out = lambda q: V(q[0], 0, q[2]) + V(0, 0.2, 0)
    arm_of(p, [(0.22, 1.06, -0.20), (0.52, 1.04, -0.42), (0.66, 0.74, -0.50), (0.68, 0.42, -0.40), (0.72, 0.34, -0.20), (0.74, 0.46, -0.12)], 0.115, suck=out)
    arm_of(p, [(0.30, 1.06, 0.0), (0.62, 1.02, 0.0), (0.74, 0.66, 0.04), (0.70, 0.24, 0.10), (0.74, 0.06, 0.24), (0.78, 0.16, 0.36), (0.74, 0.28, 0.30)], 0.125, suck=out)
    arm_of(p, [(0.22, 1.06, 0.26), (0.50, 1.00, 0.46), (0.62, 0.66, 0.56), (0.54, 0.40, 0.62), (0.40, 0.36, 0.66)], 0.115, suck=out)
    arm_of(p, [(0.0, 1.06, -0.26), (0.10, 1.04, -0.56), (0.20, 0.76, -0.64), (0.10, 0.52, -0.62), (-0.04, 0.54, -0.60)], 0.10, suck=out)
    arm_of(p, [(0.0, 1.06, 0.30), (0.06, 1.02, 0.58), (0.0, 0.70, 0.64), (-0.14, 0.62, 0.62)], 0.10, suck=out)


@x_("octopus_band", "arm")
def _(p):
    """one long arm, twice round yours"""
    n = 54
    P0, P1 = around("arm", 0.0, 0.10, 24), None
    C = []
    for i in range(n):
        t = i / (n - 1)
        k = t * 2.15 * 24
        a, b = P0[int(k) % 24], P0[(int(k) + 1) % 24]
        f = k - int(k)
        q, d = a[0] * (1 - f) + b[0] * f, unit(a[1] * (1 - f) + b[1] * f)
        C.append((q + d * 0.02 + V(0, lerp(0.52, -0.18, t), 0), d))
    R = [lerp(1.0, 0.28, (i / (n - 1)) ** 1.2) for i in range(n)]
    p.add(tube([q for q, _ in C], 0.115, 7, radii=R), "main", flat=0.98)
    q, d = C[-1]
    s = np.cross(V(0, 1, 0), d)
    s = s if s @ (C[-1][0] - C[-3][0]) > 0 else -s
    p.add(tube(curve([q, q + s * 0.12 + d * 0.06, q + s * 0.17 + d * 0.16 + V(0, 0.10, 0), q + s * 0.08 + d * 0.18 + V(0, 0.18, 0), q + d * 0.16 + V(0, 0.11, 0)], 4), 0.036, 6, radii=None), "main")
    for i in range(1, n - 3, 2):
        q, d = C[i]
        p.add(ball(q + d * 0.115 * R[i] * 0.62 + V(0, -0.115 * R[i] * 0.66, 0), 0.050 * R[i] + 0.006, n=6, m=3), "under")


@x_("octopus_rig")
def _(p):
    """a great bottle of ink on two straps, and somebody inside who has put an arm out"""
    strap(p, -0.60, -0.96, -0.36)
    strap(p, 0.60, 0.96, -0.36)
    c = V(0, 0.16, -D - 0.26)
    p.add(ball(c, 0.34, 0.92, n=14, m=8), "glass", flat=1.0)
    p.add(ball(c + V(0, -0.05, 0), 0.29, 0.78, n=12, m=7), "ink", flat=1.0)
    p.add(tube([c + V(0, 0.27, 0), c + V(0, 0.33, 0), c + V(0, 0.44, 0), c + V(0, 0.45, 0), c + V(0, 0.51, 0)], 0.17, 10, radii=[1.0, 0.72, 0.70, 1.0, 1.0]), "glass", flat=1.0)
    p.add(hoop(tuple(c + V(0, 0.33, 0)), 0.135, (0, 1, 0), 0.030, 12, 4), "brass")
    p.add(hoop(tuple(c), 0.345, (0, 1, 0), 0.028, 18, 4), "brass")
    for s in (-1, 1):
        p.add(tube([c + V(s * 0.34, 0, 0.02), V(s * 0.62, 0.30, -D - 0.05), V(s * 0.66, 0.46, -D - 0.03)], 0.030, 5), "brass")
    arm_of(p, [c + V(0.02, 0.40, 0), c + V(0.0, 0.66, -0.02), c + V(-0.16, 0.78, -0.05), c + V(-0.34, 0.68, -0.05), c + V(-0.36, 0.50, -0.06), c + V(-0.25, 0.46, -0.06)], 0.085, 7, suck=(0, 0, -1))
    eye(p, c + V(0.05, -0.02, -0.25), 0.085, (0.1, 0, -1), "eye", "dark")


@x_("octopus_shell", "leg")
def _(p):
    """the shell it moved out of"""
    p.add(band(0.40, 0.29, 0.5, 0.5, 0.115, b=0.016), "leather", flat=0.9)
    c = V(0.70, 0.10, 0.02)
    L, R = [], []
    for i in range(34):
        t = i / 33
        a = math.radians(70 - 760 * t)
        r = 0.30 * (1 - t) ** 1.0 + 0.012
        L.append(c + V(0.06 + 0.16 * t, r * math.sin(a), -r * math.cos(a)))
        R.append(max(0.05, (1 - t) ** 0.9))
    p.add(tube(L, 0.175, 10, radii=R), "shell", flat=0.97)
    for i in range(1, 26, 3):
        p.add(hoop(tuple(L[i]), 0.175 * R[i] + 0.004, tuple(unit(L[i + 1] - L[i - 1])), 0.016, 10, 3), "stripe")
    p.add(hoop(tuple(L[0]), 0.175, tuple(unit(L[1] - L[0])), 0.032, 12, 4), "under")
    p.add(ball(L[0] - unit(L[1] - L[0]) * 0.03, 0.085, n=8, m=5), "pearl", flat=1.0)


# ── DESERT IN FLOWER ──────────────────────────────────────────────────────────
def spines(p, q, d, l=0.13, slot="spine"):
    """a little star of needles out of a bump"""
    q, d = V(*q), unit(V(*d))
    e1 = unit(np.cross(d, V(0.2, 1, 0.1)))
    e2 = np.cross(d, e1)
    m = Mesh()
    for k in range(3):
        a = 2 * math.pi * k / 3
        m.add(tube([q, q + d * l + (e1 * math.cos(a) + e2 * math.sin(a)) * l * 0.55], 0.014, 3, radii=[1, 0.2]))
    p.add(m, slot)


def ribbed(p, c, r, sy, n=9, slot="green", dents=True, sz=1.0):
    """a round cactus: ribs, and needles along them"""
    c = V(*c)

    def f(u, v):
        a = 2 * math.pi * u
        b = lerp(math.pi / 2 - 0.05, -math.pi / 2 + 0.2, v)
        q = r * (1 + 0.075 * math.cos(n * a))
        return c + V(q * math.cos(b) * math.cos(a), r * sy * math.sin(b), q * math.cos(b) * math.sin(a) * sz)
    p.add(grid(f, n * 4, 8, t=-0.04, wrap=True), slot, flat=0.97)
    for k in range(n):
        a = 2 * math.pi * k / n
        for v in (0.18, 0.40, 0.62):
            q = f(k / n, v)
            spines(p, q, unit(q - c), 0.11)


@x_("cactus_pads", "arm", ao=False)
def _(p):
    """a round cactus on each shoulder with a flower open on it"""
    c = V(0.12, 1.06, 0)
    p.add(tube([(0.0, 1.10, 0), (0.0, 1.02, 0), (0.0, 0.92, 0)], 0.76, 12, radii=[0.6, 0.92, 0.95]), "leather", flat=0.95)
    ribbed(p, c, 0.56, 0.86, 9)
    ribbed(p, (0.50, 0.78, -0.34), 0.25, 0.95, 7, "young")
    q, up = c + V(0.05, 0.47, 0.02), unit(V(0.15, 1, -0.10))
    for ring_, (n, L, w, h) in enumerate(((8, 0.36, 0.13, 0.10), (6, 0.24, 0.10, 0.18))):
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * ring_) / n
            d = V(math.cos(a), 0, math.sin(a))
            p.add(lock([q, q + d * L * 0.55 + up * h, q + d * L + up * (h + 0.10)], w * 2, 0.035, out=tuple(up), root=0.4, peak=0.6, point=0.8), "bloom" if ring_ == 0 else "inner", flat=1.0)
    p.add(ball(q + up * 0.10, 0.085, n=8, m=5), "gold", flat=1.0)


@x_("cactus_band", "arm", ao=False)
def _(p):
    """a twig of thorns, tied round twice, and it flowered"""
    P = around("arm", 0.16, 0.11, 24)
    for s in (0, 1):
        L = [q + V(0, 0.13 * math.sin(2 * math.pi * k / 24 * 2 + s * math.pi) + 0.02, 0) + d * 0.03 * math.cos(2 * math.pi * k / 24 * 2 + s * math.pi) for k, (q, d) in enumerate(P)]
        p.add(tube(L, 0.055, 6, closed=True), "twig" if s else "green", flat=0.96)
        for k in range(s, 24, 2):
            q, d = P[k]
            z = V(0, 0.14 if (k // 2) % 2 else -0.10, 0)
            p.add(tube([L[k], L[k] + d * 0.17 + z], 0.030, 4, radii=[1, 0.1]), "spine")
    for z, y, r in ((-0.18, 0.24, 0.13), (0.14, 0.02, 0.10)):
        c = V(0.70, y, z)
        for k in range(5):
            a = 2 * math.pi * k / 5
            d = V(0, math.cos(a), math.sin(a))
            p.add(lock([c, c + d * r * 0.7 + V(0.05, 0, 0), c + d * r * 1.3 + V(0.09, 0, 0)], r * 0.95, 0.03, out=(1, 0, 0), root=0.5, peak=0.6, point=0.7), "bloom", flat=1.0)
        p.add(ball(c + V(0.05, 0, 0), r * 0.42, n=7, m=4), "gold")


@x_("cactus_rig")
def _(p):
    """a water gourd on a woven strap, and three sharp darts beside it"""
    strap(p, -0.60, 0.96, -0.48, "weave", 0.24)
    S = FR
    for k in range(9):  # (the weave: small steps in two colours)
        t = 0.06 + k * 0.105
        x, y = -0.60 + 1.56 * t, 1.02 - 1.50 * t
        p.add(box(x, y, -D - 0.045, 0.10, 0.10, 0.02, 0.006).rot("z", 0), "red" if k % 2 else "sand")
    c = V(-0.44, -0.16, -D - 0.16)
    p.add(tube([c + V(0, y, 0) for y in (-0.30, -0.27, -0.12, 0.04, 0.15, 0.25, 0.34, 0.42, 0.46)], 0.27, 11, radii=[0.35, 0.72, 1.0, 0.86, 0.50, 0.58, 0.50, 0.28, 0.26]), "gourd", flat=0.97)
    p.add(tube([c + V(0, 0.45, 0), c + V(0, 0.54, 0)], 0.075, 7), "twig")
    p.add(hoop(tuple(c + V(0, 0.155, 0)), 0.15, (0, 1, 0), 0.026, 10, 4), "red")
    p.add(tube(curve([c + V(-0.13, 0.16, 0), V(-0.72, 0.42, -D - 0.06), V(-0.64, 0.92, -D - 0.02)], 4), 0.026, 5), "leather")
    for k in range(3):
        x = 0.36 + 0.13 * k
        a, b = V(x, 0.34, -D - 0.09), V(x + 0.08, 0.80, -D - 0.09)
        p.add(seg(a, b, 0.026, 5), "twig")
        p.add(tube([b, b + (b - a) * 0.34], 0.05, 4, radii=[1, 0.05]), "spine", flat=1.0)
        for s in (-1, 1):
            p.add(sheet([(0, 0), (0.07, -0.07), (0.07, -0.20), (0, -0.12)] if s > 0 else [(0, 0), (0, -0.12), (-0.07, -0.20), (-0.07, -0.07)], plane(tuple(a + V(0, 0.12, 0)), (-1, 0, 0), (0, 1, 0)), t=0.014, b=0.003, back=True), "bloom")
    p.add(box(0.50, 0.42, -D - 0.07, 0.44, 0.10, 0.10, 0.02), "leather")


@x_("cactus_pot", "leg", ao=False)
def _(p):
    """a very small cactus in a very small pot, strapped to the leg"""
    p.add(band(0.30, 0.18, 0.5, 0.5, 0.115, b=0.016), "leather", flat=0.9)
    c = V(0.82, -0.02, 0)
    p.add(tube([c + V(0, y, 0) for y in (-0.24, -0.22, 0.10, 0.11, 0.22, 0.23)], 0.27, 10, radii=[0.60, 0.66, 0.90, 1.06, 1.08, 0.9]), "pot", flat=0.96)
    p.add(hoop(tuple(c + V(0, 0.02, 0)), 0.225, (0, 1, 0), 0.022, 12, 4), "sand")
    ribbed(p, c + V(0, 0.42, 0), 0.20, 1.30, 7, "green")
    ribbed(p, c + V(0.0, 0.46, -0.24), 0.10, 1.15, 5, "young")
    q = c + V(0, 0.68, 0)
    for k in range(5):
        a = 2 * math.pi * k / 5
        d = V(math.cos(a), 0, math.sin(a))
        p.add(lock([q, q + d * 0.09 + V(0, 0.06, 0), q + d * 0.17 + V(0, 0.10, 0)], 0.13, 0.03, out=(0, 1, 0), root=0.5, peak=0.6, point=0.7), "bloom", flat=1.0)
    p.add(ball(q + V(0, 0.05, 0), 0.05, n=6, m=4), "gold")


# ── LANTERNS ON THE WATER ─────────────────────────────────────────────────────
def lotus(p, c, r, rows=((8, 1.0, 0.16, 0.36), (7, 0.72, 0.36, 0.34), (5, 0.42, 0.52, 0.28)), slot="petal", tip="tip", up=(0, 1, 0)):
    """an open lotus with a light in it"""
    c, up = V(*c), unit(V(*up))
    e1 = unit(np.cross(up, V(0.3, 0.1, 1)))
    e2 = np.cross(up, e1)
    for i, (n, R, h, w) in enumerate(rows):
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * (i % 2)) / n
            d = e1 * math.cos(a) + e2 * math.sin(a)
            p.add(lock([c + d * r * 0.12, c + d * r * R * 0.62 + up * r * h * 0.45, c + d * r * R + up * r * h * 1.5], r * w * 1.7, 0.05 * r + 0.012, out=tuple(up), root=0.45, peak=0.55, point=0.9), tip if i == 1 else slot, flat=1.0)
    p.add(tube([c + up * r * y for y in (0.10, 0.24, 0.42, 0.62, 0.80)], r * 0.22, 8, radii=[0.8, 1.0, 0.8, 0.45, 0.08]), "glow", flat=1.0)


@x_("lantern_pads", "arm", ao=False)
def _(p):
    """a lit paper lotus afloat on each shoulder, on a leaf"""
    c = V(0.10, 1.10, 0)
    L = [(0.74 * math.cos(a) * (1 + 0.04 * math.sin(6 * a)), 0.74 * math.sin(a) * (1 + 0.04 * math.sin(6 * a))) for a in np.radians(np.linspace(22, 338, 22))] + [(0.10, 0.0)]

    def S(u, v, off=0.0):
        r = math.hypot(u, v)
        return c + V(u, 0.05 - 0.30 * max(0.0, r - 0.45) ** 1.3 + off, -v)
    p.add(sheet(ccw(L), S, t=0.05, b=0.015, step=0.2, cu=[-0.4, 0, 0.4], cv=[-0.4, 0, 0.4], back=True), "leaf", flat=0.95)
    for a in (60, 110, 160, 210, 260, 310):
        t = math.radians(a)
        p.add(tube([S(0.12 * math.cos(t), 0.12 * math.sin(t), 0.055), S(0.42 * math.cos(t), 0.42 * math.sin(t), 0.06), S(0.68 * math.cos(t), 0.68 * math.sin(t), 0.055)], 0.018, 4), "vein")
    lotus(p, c + V(0, 0.10, 0), 0.56)


@x_("lantern_band", "arm")
def _(p):
    """a wet ribbon, a knot, and a small bell for finding the shore"""
    p.add(band(0.36, 0.12, 0.5, 0.5, 0.10, b=0.03, tilt=0.06), "ribbon", flat=0.88)
    for y in (0.35, 0.13):
        p.add(band(y + 0.02, y - 0.02, 0.5, 0.5, 0.118, b=0.008, tilt=0.06), "gold")
    c = V(0.67, 0.24, 0)
    for s in (-1, 1):
        L = curve([c, c + V(0.06, 0.13, s * 0.16), c + V(0.07, 0.04, s * 0.33), c + V(0.05, -0.09, s * 0.18), c], 4)
        p.add(tube(L, 0.055, 5, flat=0.45, up=(1, 0, 0)), "ribbon", flat=0.92)
        P = [c + V(0.02, -0.02, s * 0.04), c + V(0.10, -0.34, s * 0.12), c + V(0.06, -0.68 - 0.10 * s, s * 0.20)]
        p.add(lock(P, 0.17, 0.035, out=(1, 0, 0), root=0.5, peak=0.85, point=0.25), "ribbon", flat=0.9)
    p.add(ball(c + V(0.05, 0, 0), 0.075, n=8, m=5), "gold")
    b = c + V(0.12, -0.14, 0)
    p.add(tube([b + V(0, y, 0) for y in (0.04, 0.0, -0.05, -0.15, -0.20, -0.21)], 0.115, 9, radii=[0.15, 0.5, 0.72, 0.86, 1.08, 1.0]), "gold", flat=0.98)
    p.add(ball(b + V(0, -0.24, 0), 0.036, n=6, m=4), "glow", flat=1.0)


@x_("lantern_rig")
def _(p):
    """a paper boat with a candle in it, sailing across a sash of water"""
    strap(p, 0.58, -0.96, -0.36, "ribbon", 0.22)
    z = -D - 0.05
    S = plane((0, 0, z + 0.02), (-1, 0, 0), (0, 1, 0))
    for i, y in enumerate((-0.10, -0.24, -0.38)):  # (three waves)
        W_ = [(x, y + 0.055 * math.sin(x * 9 + i * 1.7)) for x in np.linspace(-0.62 + 0.10 * i, 0.62 - 0.10 * i, 13)]
        p.add(line(W_, S, w=0.045 - 0.006 * i, t=0.040, taper=[0.3] + [1] * 11 + [0.3], step=None), "wave", flat=1.0)
    c = V(0, 0.14, z - 0.10)
    # (the boat: two folded sides and a peak)
    for k in (-1, 1):
        q = [(-0.44, 0.16), (-0.24, -0.16), (0.24, -0.16), (0.44, 0.16), (0.16, 0.02), (0, 0.10), (-0.16, 0.02)]
        p.add(sheet(ccw(q), plane(tuple(c + V(0, 0, 0.07 * k)), (-1, 0, 0), (0, 1, 0.42 * -k)), t=0.022, b=0.006, back=True), "paper" if k < 0 else "fold", flat=1.0)
    p.add(sheet(ccw([(-0.17, 0.0), (0.17, 0.0), (0, 0.34)]), plane(tuple(c + V(0, 0.0, 0.0)), (-1, 0, 0), (0, 1, 0)), t=0.03, b=0.008, back=True), "fold", flat=1.0)
    p.add(tube([c + V(0, 0.05, -0.12), c + V(0, 0.20, -0.12)], 0.045, 7), "paper")
    p.add(tube([c + V(0, y, -0.12) for y in (0.20, 0.25, 0.31, 0.38, 0.45)], 0.060, 7, radii=[0.5, 1.0, 0.8, 0.4, 0.05]), "glow", flat=1.0)


@x_("lantern_leg", "leg")
def _(p):
    """a paper lantern hung at the thigh"""
    p.add(band(0.42, 0.32, 0.5, 0.5, 0.11, b=0.02), "ribbon", flat=0.9)
    c = V(0.86, 0.02, 0)
    p.add(tube(curve([(0.62, 0.38, 0), (0.78, 0.46, 0), (0.86, 0.38, 0)], 3), 0.024, 5), "gold")
    n = 6
    rows = [(0.30, 0.10), (0.27, 0.17), (0.18, 0.255), (0.09, 0.27), (0.0, 0.285), (-0.09, 0.27), (-0.18, 0.255), (-0.27, 0.17), (-0.30, 0.10)]
    P = []
    for i, (y, r) in enumerate(rows):
        P.append((y, r))
    p.add(spin((0, -1, 0), c, [(-y, r) for y, r in P], 12), "glowpaper", flat=0.92)
    for y, r in ((0.18, 0.262), (0.0, 0.292), (-0.18, 0.262)):
        p.add(hoop(tuple(c + V(0, y, 0)), r, (0, 1, 0), 0.012, 14, 3), "gold")
    for y in (0.32, -0.32):
        p.add(seg(c + V(0, y - 0.035, 0), c + V(0, y + 0.035, 0), 0.115, 9), "gold")
    p.add(tube([c + V(0, -0.35, 0), c + V(0, -0.46, 0), c + V(0.01, -0.66, 0)], 0.055, 6, radii=[0.5, 1.0, 0.7]), "ribbon")
    del n


@x_("lantern_aura", sway="hang", ao=False)
def _(p):
    """seven lit lotuses drifting in a half ring behind the shoulders"""
    for k, a in enumerate((-78, -52, -26, 0, 26, 52, 78)):
        t = math.radians(a)
        c = V(1.78 * math.sin(t), 0.20 + 1.52 * math.cos(t) + 0.06 * (k % 2), 1.02 + 0.10 * abs(math.sin(t)))
        r = 0.42 - 0.03 * abs(k - 3)
        lotus(p, c, r, rows=((7, 1.0, 0.16, 0.36), (5, 0.62, 0.42, 0.34)))
        p.add(tube([c + V(0, -0.10 - 0.05 * j, 0) for j in range(4)], 0.020, 4, radii=[1, 0.7, 0.4, 0.1]), "glow", flat=1.0)


# ── SEVEN YEARS ───────────────────────────────────────────────────────────────
def splinter(p, c, u, v, pts, t=0.045, slot="mirror", rim="frame", k=0.0):
    """a piece of looking-glass: its face, a bright bevel along it"""
    S = plane(tuple(V(*c)), u, v)
    q = ccw(pts)
    p.add(sheet(q, S, t=t, b=t * 0.35, back=True), slot, flat=1.0)
    i = max(range(len(q)), key=lambda j: math.hypot(q[j][0] - q[j - 1][0], q[j][1] - q[j - 1][1]))
    a, b = q[i - 1], q[i]
    m = ((a[0] + b[0]) / 2 * 0.72 + k, (a[1] + b[1]) / 2 * 0.72)
    p.add(line([(a[0] * 0.8, a[1] * 0.8), m, (b[0] * 0.8, b[1] * 0.8)], S, w=0.014, t=0.006, off=t), rim, flat=1.0)


SHARDS = ([(-0.16, -0.20), (0.14, -0.26), (0.20, 0.10), (0.02, 0.52), (-0.14, 0.16)], [(-0.20, -0.10), (0.02, -0.24), (0.18, -0.02), (0.10, 0.36), (-0.10, 0.44)], [(-0.12, -0.16), (0.18, -0.14), (0.10, 0.40), (-0.16, 0.22)])


@x_("mirror_pads", "arm")
def _(p):
    """a mirror's frame corner on each shoulder, and what was in it standing up on end"""
    # (the corner of a carved frame, bent over the shoulder)
    for z in (-0.44, 0.44):
        p.add(tube(curve([(-0.10, 1.12, z), (0.34, 1.13, z), (0.60, 1.00, z), (0.66, 0.62, z), (0.64, 0.40, z * 0.96)], 4), 0.085, 7), "frame", flat=0.94)
        p.add(ball((0.62, 1.03, z), 0.12, n=8, m=5), "frame", flat=0.96)
    for x, y in ((0.02, 1.13), (0.65, 0.50)):
        p.add(seg((x, y, -0.46), (x, y, 0.46), 0.07, 7), "frame", flat=0.95)
    p.add(tube([(0.0, 1.08, 0), (0.0, 1.00, 0), (0.0, 0.90, 0)], 0.70, 4, radii=[0.9, 1.0, 1.0]).rot("y", 0), "cloth", flat=0.95)
    for i, (x, y, z, tilt, yaw, s) in enumerate(((0.40, 1.18, -0.30, -26, 10, 1.0), (0.52, 1.10, 0.02, -44, -8, 1.25), (0.34, 1.20, 0.30, -20, -22, 1.05), (0.66, 0.82, -0.18, -78, 12, 0.85), (0.66, 0.80, 0.24, -84, -14, 0.95))):
        a = math.radians(tilt)
        v = V(-math.sin(a), math.cos(a), 0.10 * math.sin(i))
        n = V(math.cos(a), math.sin(a), math.sin(math.radians(yaw)))
        u = unit(np.cross(v, n))
        splinter(p, (x, y, z), tuple(u), tuple(v), [(q[0] * s, q[1] * s + 0.12) for q in SHARDS[i % 3]])


@x_("mirror_band", "arm")
def _(p):
    """a silver band set all round with bits of glass"""
    p.add(band(0.10, 0.02, 0.5, 0.5, 0.11, b=0.014), "frame", flat=0.94)
    p.add(band(0.46, 0.38, 0.5, 0.5, 0.11, b=0.014), "frame", flat=0.94)
    P = around("arm", 0.24, 0.095, 14)
    for k, (q, d) in enumerate(P):
        u = np.cross(V(0, 1, 0), d)
        s = 0.92 if k % 2 else 1.08
        pts = [(-0.10 * s, -0.15), (0.09 * s, -0.17), (0.12 * s, 0.05), (0.02, 0.18), (-0.09 * s, 0.11)] if k % 3 else [(-0.11 * s, -0.10), (0.03, -0.18), (0.11 * s, -0.08), (0.08 * s, 0.17), (-0.07 * s, 0.16)]
        p.add(sheet(ccw(pts), plane(tuple(q), tuple(u), tuple(V(0, 1, 0) + d * 0.10 * math.sin(k * 2.2))), t=0.055, b=0.018), "mirror" if k % 2 else "sky", flat=1.0)


@x_("mirror_rig")
def _(p):
    """an oval looking-glass, broken from the middle, on two dark straps"""
    strap(p, -0.60, -0.96, -0.34, "cloth", 0.15)
    strap(p, 0.60, 0.96, -0.34, "cloth", 0.15)
    cy, A_, B_ = 0.20, 0.44, 0.60
    S = plane((0, cy, -D - 0.06), (-1, 0, 0), (0, 1, 0))
    n = 9
    m = (0.06, 0.09)
    rim = lambda a, k=1.0: (A_ * k * math.sin(a), B_ * k * math.cos(a))
    cuts = [2 * math.pi * k / n + 0.14 * math.sin(k * 2.4) for k in range(n)]
    for k in range(n):
        if k == 4:
            continue  # (one piece is gone; you can see the back of the glass)
        a0, a1 = cuts[k] + 0.035, cuts[(k + 1) % n] - 0.035 + (2 * math.pi if k == n - 1 else 0)
        q = [(m[0] + 0.03 * math.sin((a0 + a1) / 2), m[1] + 0.03 * math.cos((a0 + a1) / 2)), rim(a0, 0.95), rim((a0 + a1) / 2, 0.96), rim(a1, 0.95)]
        T_ = plane((0, cy, -D - 0.055 - 0.018 * (k % 3)), (-1, 0, 0.05 * math.sin(k * 1.7)), (0, 1, 0.05 * math.cos(k * 2.3)))
        p.add(sheet(ccw(q), T_, t=0.030, b=0.010), "mirror" if k % 2 else "sky", flat=1.0)
    p.add(sheet([rim(a) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)][::-1], plane((0, cy, -D - 0.01), (-1, 0, 0), (0, 1, 0)), t=0.03, b=0.008), "back", flat=0.95)
    L = [V(-u, cy + v, -D - 0.09) for u, v in (rim(a, 1.06) for a in np.linspace(0, 2 * math.pi, 26, endpoint=False))]
    p.add(tube(L, 0.066, 6, closed=True), "frame", flat=0.95)
    for k in range(8):
        a = 2 * math.pi * k / 8
        u, v = rim(a, 1.12)
        p.add(ball((-u, cy + v, -D - 0.10), 0.075 if k % 2 == 0 else 0.05, n=7, m=4), "frame", flat=0.97)
    del S


@x_("mirror_leg", "leg")
def _(p):
    """three long splinters in a wrapped sheath"""
    for y in (0.30, 0.02):
        p.add(band(y + 0.06, y - 0.06, 0.5, 0.5, 0.115, b=0.02), "cloth", flat=0.9)
    for z, y, l, t, sl in ((-0.27, 0.12, 0.60, 10, "mirror"), (0.0, 0.20, 0.78, -4, "sky"), (0.27, 0.10, 0.56, -14, "mirror")):
        a = math.radians(t)
        q = [(-0.095, 0.30), (0.10, 0.34), (0.11, -0.05), (0.02, 0.34 - l * 1.25), (-0.09, 0.0)]
        p.add(sheet(ccw(q), plane((0.68, y, z), (0, math.sin(a), -math.cos(a)), (0.02, math.cos(a), math.sin(a))), t=0.06, b=0.022, back=True), sl, flat=1.0)
        c = V(0.71, y + 0.30, z)
        p.add(tube([c + V(0, 0.0, 0), c + V(0.0, 0.24, -0.24 * math.sin(a))], 0.055, 6), "wrap")
        p.add(ball(c + V(0, 0.27, -0.27 * math.sin(a)), 0.055, n=6, m=4), "frame")


@x_("mirror_aura", sway="hang")
def _(p):
    """seven pieces of one mirror behind you, a year each, not quite in their places"""
    c = V(0, 0.70, 1.06)
    n = 7
    for k in range(n):
        a = math.radians(lerp(-104, 104, k / (n - 1)))
        d = V(math.sin(a), math.cos(a), 0)
        u = V(math.cos(a), -math.sin(a), 0.16 * math.sin(k * 1.9))
        r = 1.08 + 0.12 * (k % 2)
        s = 1.35 if k == 3 else 1.12 - 0.05 * abs(k - 3)
        q = [(x * s, y * s * 1.35) for x, y in SHARDS[k % 3]]
        o = c + d * r + V(0, 0, 0.08 * math.sin(k * 2.1))
        for f in (1, -1):
            splinter(p, o, tuple(u * f), tuple(d + V(0, 0, 0.10 * math.cos(k))), q if f > 0 else [(-x, y) for x, y in q], 0.030, "mirror" if k % 2 else "sky")
        p.add(shard(tuple(c + d * (r - 0.46) + V(0, 0, 0.04)), 0.045, 0.09, 0.03, -math.degrees(a)), "glow", flat=1.0)


# ── THE BLACKBOARD ────────────────────────────────────────────────────────────
def book(p, c, turn, w=0.62, h=0.46, t=0.15, cover="red", lean=0.0):
    """a shut book lying on its side: cover, pages, a ribbon"""
    c = V(*c)
    m = box(0, t / 2 + 0.012, 0, w, 0.035, h, 0.012).add(box(0, -t / 2 - 0.012, 0, w, 0.035, h, 0.012)).add(box(-w / 2 + 0.018, 0, 0, 0.036, t, h, 0.012))
    p.add(m.rot("y", turn).rot("z", lean).move(*c), cover, flat=0.97)
    p.add(box(0.012, 0, 0, w - 0.06, t, h - 0.05, 0.006).rot("y", turn).rot("z", lean).move(*c), "paper", flat=1.0)


@x_("school_pads", "arm")
def _(p):
    """a pile of schoolbooks on each shoulder, and an apple"""
    p.add(tube([(0.0, 1.10, 0), (0.0, 1.04, 0), (0.0, 0.90, 0)], 0.74, 4, radii=[0.86, 0.98, 1.0]).rot("y", 0), "strap", flat=0.95)
    book(p, (0.10, 1.20, 0.0), 6, 0.98, 1.02, 0.15, "red")
    book(p, (0.08, 1.40, 0.02), -14, 0.86, 0.88, 0.12, "blue")
    book(p, (0.12, 1.57, -0.02), 20, 0.70, 0.74, 0.10, "green")
    for z in (-0.20, 0.24):  # (the strap that keeps them there)
        p.add(tube(curve([(-0.44, 1.02, z), (-0.40, 1.60, z), (0.10, 1.68, z), (0.60, 1.60, z), (0.63, 1.00, z), (0.60, 0.62, z)], 3), 0.030, 4), "strap")
    c = V(0.12, 1.80, 0.02)
    p.add(tube([c + V(0, y, 0) for y in (0.05, 0.10, 0.08, 0.0, -0.09, -0.13, -0.11)], 0.155, 10, radii=[0.12, 0.45, 0.85, 1.0, 0.8, 0.45, 0.1]), "apple", flat=1.0)
    p.add(seg(c + V(0, 0.05, 0), c + V(0.03, 0.17, 0), 0.014, 4), "strap")
    p.add(sheet(leaf2(0.045, 0.14), plane(tuple(c + V(0.02, 0.13, 0)), (0, 0.4, -1), (0.9, 0.5, 0)), t=0.014, b=0.004, back=True), "green")


@x_("school_band", "arm")
def _(p):
    """a ruler folded round the arm, corner by corner"""
    P = [(-0.60, -0.60), (0.60, -0.60), (0.60, 0.60), (-0.60, 0.60)]
    for k in range(4):
        (x0, z0), (x1, z1) = P[k], P[(k + 1) % 4]
        m = V((x0 + x1) / 2, 0.22, (z0 + z1) / 2)
        o = unit(V(m[0], 0, m[2]))
        along = unit(V(x1 - x0, 0, z1 - z0))
        L = 1.30
        S = plane(tuple(m - o * 0.03), tuple(-along), (0, 1, 0)) if np.cross(-along, V(0, 1, 0)) @ o > 0 else plane(tuple(m - o * 0.03), tuple(along), (0, 1, 0))
        p.add(sheet([(-L / 2, -0.12 + 0.02 * (k % 2)), (L / 2, -0.12 + 0.02 * (k % 2)), (L / 2, 0.12 + 0.02 * (k % 2)), (-L / 2, 0.12 + 0.02 * (k % 2))], S, t=0.05 + 0.012 * (k % 2), b=0.012), "ruler", flat=0.98)
        for i in range(9):
            u = -0.52 + 0.13 * i
            p.add(line([(u, 0.12), (u, 0.02 if i % 4 == 0 else 0.07)], S, w=0.010, t=0.006, off=0.062), "ink")
        p.add(ball((x0 * 1.04, 0.22, z0 * 1.04), 0.055, 0.8, n=7, m=4), "brass")


@x_("school_rig")
def _(p):
    """a slate on a string with a sum on it, and the sum is right"""
    strap(p, -0.46, -0.96, -0.40, "strap", 0.12)
    strap(p, 0.46, 0.96, -0.40, "strap", 0.12)
    c = V(0, 0.18, -D - 0.05)
    S = plane(tuple(c), (-1, 0, 0), (0, 1, 0))
    p.add(sheet([(-0.58, -0.40), (0.58, -0.40), (0.58, 0.42), (-0.58, 0.42)], S, t=0.05, b=0.01), "slate", flat=0.95)
    for a, b in (((-0.62, 0.43), (0.62, 0.43)), ((-0.62, -0.41), (0.62, -0.41)), ((-0.60, 0.46), (-0.60, -0.44)), ((0.60, 0.46), (0.60, -0.44))):
        p.add(line([a, b], S, w=0.055, t=0.095, b=0.015), "wood")
    T = lambda pts: p.add(line(pts, S, w=0.020, t=0.010, off=0.050), "chalk")
    T([(-0.44, 0.22), (-0.36, 0.28), (-0.36, 0.04)])  # 1
    T([(-0.24, 0.16), (-0.08, 0.16)])  # +
    T([(-0.16, 0.24), (-0.16, 0.08)])
    T([(0.08, 0.22), (0.16, 0.28), (0.16, 0.04)])  # 1
    T([(0.28, 0.20), (0.46, 0.20)])  # =
    T([(0.28, 0.10), (0.46, 0.10)])
    T([(-0.14, -0.10), (-0.04, -0.04), (0.08, -0.08), (0.06, -0.18), (-0.14, -0.30), (0.10, -0.30)])  # 2
    a = np.linspace(0.3, 2 * math.pi + 0.1, 15)
    T([(-0.02 + 0.26 * math.sin(t), -0.17 + 0.19 * math.cos(t)) for t in a])  # (well done: a ring round it)
    q = V(0.50, -0.28, -D - 0.16)
    p.add(seg(q + V(-0.10, 0, 0), q + V(0.10, 0.03, 0), 0.040, 7), "chalk", flat=1.0)
    p.add(box(-0.38, -0.27, -D - 0.16, 0.26, 0.11, 0.10, 0.02), "wood", flat=0.96)
    p.add(box(-0.38, -0.335, -D - 0.16, 0.26, 0.05, 0.11, 0.012), "strap", flat=0.95)


@x_("school_leg", "leg")
def _(p):
    """three pencils and a brush, sharpened, in a tin"""
    p.add(band(0.36, 0.24, 0.5, 0.5, 0.115, b=0.016), "strap", flat=0.9)
    c = V(0.80, 0.02, 0)
    p.add(spin((0, 1, 0), c, [(-0.36, 0.20), (-0.35, 0.22), (0.18, 0.22), (0.20, 0.24), (0.22, 0.22)], 12), "blue", flat=0.96)
    for y in (-0.26, 0.10):
        p.add(hoop(tuple(c + V(0, y, 0)), 0.225, (0, 1, 0), 0.016, 12, 4), "brass")
    for k, (x, z, h, sl, t) in enumerate(((-0.07, -0.11, 0.62, "ruler", -7), (0.09, -0.02, 0.76, "red", 4), (-0.04, 0.11, 0.56, "green", 9))):
        a = c + V(x, 0.10, z)
        d = unit(V(0.05 * k, 1, math.sin(math.radians(t))))
        p.add(seg(a, a + d * h * 0.72, 0.060, 6), sl, flat=0.98)
        p.add(tube([a + d * h * 0.72, a + d * (h * 0.72 + 0.13)], 0.060, 6, radii=[1.0, 0.25]), "wood", flat=1.0)
        p.add(tube([a + d * (h * 0.72 + 0.12), a + d * (h * 0.72 + 0.17)], 0.020, 5, radii=[1.0, 0.1]), "ink")


# ── THE BRASS BAND ────────────────────────────────────────────────────────────
def drum(p, c, ax, r, h, skin="skin", shell="red", n=16, cords=8):
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.13, 0.2, 1)))
    e2 = np.cross(ax, e1)
    p.add(seg(c - ax * h / 2, c + ax * h / 2, r, n), shell, flat=0.96)
    for s in (-1, 1):
        p.add(seg(c + ax * s * (h / 2 - 0.002), c + ax * s * (h / 2 + 0.03), r * 0.93, n), skin, flat=1.0)
        p.add(hoop(tuple(c + ax * s * h / 2), r * 1.02, tuple(ax), 0.040, n, 5), "brass", flat=0.97)
    pt = lambda a, s: c + (e1 * math.cos(a) + e2 * math.sin(a)) * r * 1.035 + ax * s * h * 0.44
    for k in range(cords):  # (the zigzag cord)
        a, b, d = (2 * math.pi * (k + f) / cords for f in (0, 0.5, 1))
        p.add(tube([pt(a, -1), pt(b, 1), pt(d, -1)], 0.018, 4), "cord", flat=1.0)


@x_("band_pads", "arm")
def _(p):
    """a small drum on each shoulder with its sticks crossed on top"""
    p.add(tube([(0.0, 1.10, 0), (0.0, 1.02, 0), (0.0, 0.88, 0)], 0.76, 12, radii=[0.6, 0.90, 0.92]), "navy", flat=0.95)
    for k in range(11):  # (a fringe, as on a parade coat)
        a = math.radians(lerp(-88, 88, k / 10))
        d = V(math.cos(a), 0, math.sin(a))
        p.add(tube([V(0, 0.92, 0) + d * 0.70, V(0, 0.68, 0) + d * 0.74], 0.040, 5, radii=[1, 0.8]), "gold", flat=0.95)
    p.add(hoop((0, 0.93, 0), 0.70, (0, 1, 0), 0.045, 20, 5), "gold")
    drum(p, (0.10, 1.32, 0), (0.12, 1, 0), 0.46, 0.38)
    for s in (-1, 1):
        a, b = V(0.10 - 0.34, 1.60, s * 0.26), V(0.10 + 0.34, 1.55, -s * 0.26)
        p.add(tube([a, b], 0.026, 5), "wood")
        p.add(ball(tuple(a), 0.055, 1.0, n=6, m=4), "wood", flat=1.0)


@x_("band_cymbal", "arm")
def _(p):
    """a cymbal strapped to the arm"""
    for y in (0.34, 0.04):
        p.add(band(y + 0.05, y - 0.05, 0.5, 0.5, 0.11, b=0.016), "navy", flat=0.9)
    p.add(spin((1, 0, 0), (0.62, 0.18, 0), [(0.0, 0.50), (0.02, 0.51), (0.035, 0.50), (0.06, 0.34), (0.085, 0.17), (0.13, 0.13), (0.16, 0.04)], 20), "brass", flat=0.98)
    for r, x in ((0.42, 0.671), (0.30, 0.692)):
        p.add(hoop((x, 0.18, 0), r, (1, 0, 0), 0.009, 20, 3), "gold")
    p.add(ball((0.80, 0.18, 0), 0.05, n=6, m=4), "red")
    p.add(tube(curve([(0.80, 0.16, 0), (0.86, 0.02, 0.05), (0.80, -0.20, 0.08)], 3), 0.022, 4), "red")
    p.add(tube([(0.80, -0.18, 0.08), (0.80, -0.22, 0.08), (0.79, -0.38, 0.09)], 0.055, 6, radii=[0.4, 0.9, 1.0]), "red")


@x_("band_drum")
def _(p):
    """the big drum, worn in front, where everyone can hear it"""
    strap(p, -0.60, -0.96, -0.36, "white", 0.17)
    strap(p, 0.60, 0.96, -0.36, "white", 0.17)
    c = V(0, 0.10, -D - 0.30)
    drum(p, tuple(c), (0, 0, 1), 0.60, 0.44, "skin", "navy", 22, 10)
    S = plane(tuple(c + V(0, 0, -0.255)), (-1, 0, 0), (0, 1, 0))
    p.add(sheet(ccw([(0.30 * math.sin(a) * (1 if k % 2 == 0 else 0.45), 0.30 * math.cos(a) * (1 if k % 2 == 0 else 0.45)) for k, a in enumerate(np.radians(np.arange(0, 360, 36)))]), S, t=0.014, b=0.004), "gold", flat=1.0)
    p.add(hoop(tuple(c + V(0, 0, -0.258)), 0.42, (0, 0, 1), 0.014, 24, 3), "gold")
    for s in (-1, 1):
        p.add(tube([V(s * 0.56, 0.44, -D - 0.10), V(s * 0.70, 0.66, -D - 0.03)], 0.035, 5), "brass")


@x_("band_horn", "leg")
def _(p):
    """a small bugle hooked to the belt of one leg"""
    p.add(band(0.42, 0.32, 0.5, 0.5, 0.115, b=0.016), "navy", flat=0.9)
    x = 0.74
    L = curve([(x, 0.62, -0.30), (x, 0.52, -0.12), (x, 0.26, 0.22), (x, 0.02, 0.26), (x, -0.10, 0.06), (x, 0.02, -0.18), (x, 0.26, -0.14), (x + 0.06, 0.24, 0.12), (x + 0.10, -0.02, 0.34), (x + 0.12, -0.28, 0.48)], 5)
    n = len(L)
    p.add(tube(L, 0.24, 9, radii=[0.17 if i < n * 0.55 else lerp(0.17, 1.0, ((i / (n - 1) - 0.55) / 0.45) ** 2.6) for i in range(n)]), "brass", flat=0.98)
    d = unit(V(*L[-1]) - V(*L[-2]))
    p.add(hoop(tuple(L[-1]), 0.24, tuple(d), 0.024, 14, 4), "gold")
    p.add(disc(tuple(V(*L[-1]) - d * 0.03), 0.215, 0.02, tuple(d), 12), "dark")
    p.add(tube([V(*L[0]), V(*L[0]) + V(0, 0.05, -0.08)], 0.065, 8, radii=[0.6, 1.0]), "gold")
    p.add(tube(curve([(x, 0.40, 0.02), (x + 0.05, 0.16, -0.24), (x + 0.02, -0.12, -0.30)], 3), 0.020, 4), "red")
    p.add(tube([(x + 0.02, -0.10, -0.30), (x + 0.02, -0.14, -0.30), (x + 0.02, -0.30, -0.31)], 0.05, 6, radii=[0.4, 0.9, 1.0]), "red")


# ── SLOW AND CERTAIN ──────────────────────────────────────────────────────────
def shell_(p, c, rx, ry, rz, slot="shell", line_="seam", n=6, up=(0, 1, 0), fwd=(0, 0, -1)):
    """a tortoise's back: a dome of raised plates, each with its own middle"""
    c, u = V(*c), unit(V(*up))
    f = unit(V(*fwd))
    s = np.cross(u, f)
    at_ = lambda a, b, k=1.0: c + (s * rx * math.sin(a) * math.cos(b) + f * rz * math.cos(a) * math.cos(b)) * k + u * ry * math.sin(b) * k

    def plate(a0, a1, b0, b1, slot_):
        P = [(a0, b0), (a1, b0), (a1, (b0 + b1) / 2), (a1, b1), (a0, b1), (a0, (b0 + b1) / 2)]
        m = Mesh()
        mid = at_((a0 + a1) / 2, (b0 + b1) / 2, 1.13)
        low = [m.vert(at_(a, b, 1.0)) for a, b in P]
        k1 = [m.vert(at_(lerp((a0 + a1) / 2, a, 0.84), lerp((b0 + b1) / 2, b, 0.80), 1.075)) for a, b in P]
        t = m.vert(mid)
        for i in range(6):
            j = (i + 1) % 6
            m.face((low[i], low[j], k1[j], k1[i]), "e")
            m.face((k1[i], k1[j], t), "f")
        # (its back, so that it shows from below too)
        m.face(tuple(low[::-1]), "f")
        p.add(m, slot_, flat=0.97)
    for k in range(n):
        plate(2 * math.pi * k / n + 0.03, 2 * math.pi * (k + 1) / n - 0.03, 0.10, 0.78, slot if k % 2 else "shell2")
    for k in range(3):
        plate(2 * math.pi * k / 3 + 0.05, 2 * math.pi * (k + 1) / 3 - 0.05, 0.82, 1.50, "shell2" if k % 2 else slot)
    p.add(tube([at_(a, 0.0, 1.03) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)], 0.075, 6, closed=True), line_, flat=0.96)
    p.add(tube([at_(a, -0.02, 0.98) + u * y for a, y in ((0, 0),)] + [at_(math.pi, -0.02, 0.98)], 0.02, 4), line_)


@x_("tortoise_pads", "arm")
def _(p):
    """a small tortoise on each shoulder, in no hurry to get off"""
    c = V(0.10, 0.98, 0)
    shell_(p, c, 0.66, 0.50, 0.70)
    p.add(tube([c + V(0, y, 0) for y in (0.04, -0.05, -0.10)], 0.62, 14, radii=[1, 1, 0.9]), "belly", flat=0.95)
    h = c + V(-0.05, 0.12, -0.86)
    p.add(tube([c + V(-0.03, 0.02, -0.56), c + V(-0.04, 0.06, -0.72), h], 0.13, 8, radii=[1.0, 0.9, 1.0]), "skin", flat=0.97)
    p.add(ball(h, 0.17, 0.85, n=9, m=6, sz=1.15), "skin", flat=0.98)
    for s in (-1, 1):
        eye(p, h + V(s * 0.115, 0.05, -0.09), 0.045, (s, 0.1, -0.7), "eye", "dark")
        for z in (-0.42, 0.40):  # (feet holding on)
            q = c + V(0.40 * (1 if s > 0 else -0.6), -0.04, z)
            p.add(tube([q, q + V(0.12 * s, -0.12, 0.05 * (1 if z > 0 else -1)), q + V(0.16 * s, -0.24, 0.06 * (1 if z > 0 else -1))], 0.115, 7, radii=[0.9, 1.0, 0.8]), "skin", flat=0.97)
    p.add(tube([c + V(0, 0.0, 0.66), c + V(0.02, -0.03, 0.80), c + V(0.05, -0.08, 0.90)], 0.06, 6, radii=[1, 0.6, 0.1]), "skin")


@x_("tortoise_band", "arm")
def _(p):
    """a ring of shell plates laced with grass"""
    P = around("arm", 0.20, 0.085, 12)
    for k, (q, d) in enumerate(P):
        u = np.cross(V(0, 1, 0), d)
        S = plane(tuple(q), tuple(u), (0, 1, 0))
        h = [(0.19 * math.sin(a), 0.21 * math.cos(a)) for a in np.radians(np.arange(0, 360, 60))]
        p.add(sheet(ccw(h), S, t=0.07, b=0.035), "shell" if k % 2 else "shell2", flat=0.96)
        p.add(sheet(ccw([(x * 0.45, y * 0.45) for x, y in h]), S, t=0.022, b=0.010, off=0.068), "seam", flat=1.0)
    for y in (0.40, 0.0):
        p.add(band(y + 0.022, y - 0.022, 0.5, 0.5, 0.135, b=0.01), "grass")


@x_("tortoise_rig")
def _(p):
    """the under side of a shell, which has never been scratched"""
    strap(p, -0.62, -0.96, -0.24)
    strap(p, 0.62, 0.96, -0.24)
    S = plane((0, 0, -D - 0.03), (-1, 0, 0), (0, 1, 0))
    rows = ((0.80, 0.50, 0.34, 0.44), (0.47, 0.20, 0.52, 0.60), (0.17, -0.12, 0.60, 0.56), (-0.15, -0.44, 0.52, 0.32))
    for i, (y1, y0, w1, w0) in enumerate(rows):
        for s in (-1, 1):
            q = [(s * 0.022, y1 - 0.02), (s * w1, y1 - 0.02 - 0.03 * (i == 0)), (s * (w0 + 0.02), y0 + 0.04), (s * (w0 - 0.10), y0), (s * 0.022, y0 + 0.01)]
            p.add(sheet(ccw(q), S, t=0.10, b=0.040), "belly" if (i + (s > 0)) % 2 else "belly2", flat=0.96)
    P_ = [(0.30, 0.86), (0.60, 0.56), (0.70, 0.12), (0.56, -0.32), (0.22, -0.52), (-0.22, -0.52), (-0.56, -0.32), (-0.70, 0.12), (-0.60, 0.56), (-0.30, 0.86)]
    p.add(tube([V(-u, v, -D - 0.055) for u, v in curve([*P_, P_[0]], 3)[:-1]], 0.060, 6, closed=True), "seam", flat=0.96)


@x_("tortoise_leg", "leg")
def _(p):
    """a leg of scales with four blunt claws"""
    p.add(band(0.46, 0.36, 0.5, 0.5, 0.115, b=0.016), "grass", flat=0.9)
    S = side(0.565)
    F_ = plane((0, 0, -0.565), (-1, 0, 0), (0, 1, 0))
    for S_ in (S, F_):
        for r, y in enumerate((0.30, 0.10, -0.10)):
            for k in range(4):
                u = -0.36 + 0.24 * k + (0.06 if r % 2 else -0.0)
                if abs(u) > 0.44:
                    continue
                h = [(u + 0.135 * math.sin(a), y + 0.135 * math.cos(a)) for a in np.radians(np.arange(0, 360, 60))]
                p.add(sheet(ccw(h), S_, t=0.065, b=0.030), "skin" if (k + r) % 2 else "skin2", flat=0.96)
    for k in range(4):
        x = -0.33 + 0.22 * k
        p.add(lock([V(x, -0.20, -0.57), V(x, -0.30, -0.70), V(x, -0.42, -0.72)], 0.15, 0.09, out=(0, 0.2, -1), root=0.9, peak=0.3, point=0.6), "belly", flat=1.0)

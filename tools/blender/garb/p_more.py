"""
THE SECOND PACK, first book: what's worn from Hunter/WearablesGate. Each piece here is one thing and nobody
else's look; its colours are its own (WearablesGate's `paint`). Made and packed apart from the rest:

    tools/blender/run.sh garb/make.py --more [names...]       -> Hunter/GarbPack/More.luau, MoreGarb.., MoreFar..

Where things sit: the torso is 2 x 2 x 1 (its front at z = -0.5), an arm or a leg 1 x 2 x 1 (the right one, +X
outside), the head round, 0.625 across from its middle. No hands, no nose, no ears. What sits on a shoulder rides
the torso (it doesn't swing with the arm).
"""
from parts import *
from piece import piece
from p_lines import beads, shard, hoop
from p_hats import ring_rows, on_head, SD, CUA
from p_head import face
from p_jewels import vee, HIP, HL

FU = [-0.75, -0.6, -0.45, -0.3, -0.15, 0, 0.15, 0.3, 0.45, 0.6, 0.75]


def x_(name, limb="torso", **kw):
    kw.setdefault("group", "x_" + name)
    return piece("x_" + name, limb, **kw)


def ball(c, r, sy=1.0, n=8, m=5, sz=1.0):
    """a round thing (an egg with sy, sz)"""
    c = V(*c)
    P = [c + V(0, r * sy * -math.cos(math.pi * k / m), 0) for k in range(m + 1)]
    R = [max(0.06, math.sin(math.pi * k / m)) for k in range(m + 1)]
    return tube(P, r, n, radii=R).map(lambda p: V(p[0], p[1], c[2] + (p[2] - c[2]) * sz))


def disc(c, r, t=0.04, ax=(0, 0, -1), n=12, b=0.012):
    """a coin or a lens, its face along ax"""
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
    e2 = np.cross(ax, e1)
    return sheet([(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)], lambda u, v, off=0.0: c + e1 * u + e2 * v + ax * off, t=t, b=b)


def leaf2(w, h, k=0.45):
    return [(0, 0), (w * 0.62, h * k * 0.5), (w, h * k), (w * 0.55, h * 0.78), (0, h), (-w * 0.55, h * 0.78), (-w, h * k), (-w * 0.62, h * k * 0.5)]


def around(limb, y, off, n, r0=0.0):
    """points right round a limb, with their way out"""
    L = limb_rows(limb, off)
    a, d, q = L.around(y)
    total = 4 * a + 4 * d + 4 * q
    out = []
    for k in range(n):
        s = r0 + total * k / n
        out.append((V(*L.at("f")(s, y, 0.0)), unit(V(*L.at("f")(s, y, 0.1)) - V(*L.at("f")(s, y, 0.0)))))
    return out


# ── THE BEEKEEPER'S SUNDAY ────────────────────────────────────────────────────
@x_("bee_hat", "head")
def _(p):
    """a wide straw hat, and a net let down all round but the face"""
    p.add(ring_rows([(0.94, 0.22), (0.92, 0.44), (0.82, 0.55, "e"), (0.46, 0.70), (0.42, 0.72)], bottom=False), "straw", flat=0.92)

    def brim(u, v):
        a = 2 * math.pi * u
        r = lerp(0.70, 1.28, v)
        return V(r * math.sin(a), 0.44 - 0.15 * v ** 1.6 + 0.045 * math.sin(3 * a + 0.6) * v, -r * math.cos(a))

    p.add(grid(brim, 24, 3, t=-0.05, wrap=True), "straw", flat=0.95)
    for v in (0.36, 0.68, 1.0):
        p.add(tube([brim(i / 24, v) + V(0, 0.012, 0) for i in range(24)], 0.02 if v < 1 else 0.035, 4, closed=True), "band" if v == 1.0 else "straw", flat=1.0)
    p.add(ring_rows([(0.60, 0.66), (0.60, 0.70, "e"), (0.46, 0.755), (0.45, 0.70, "e")], top=False, bottom=False), "band", flat=0.92)

    def net(u, v):
        a = math.radians(lerp(52, 308, u))
        r = lerp(1.14, 0.92, v ** 0.7) + 0.03 * math.sin(14 * a) * (0.3 + v)
        return V(r * math.sin(a), lerp(0.32, -0.66, v), -r * math.cos(a) * 0.96)

    p.add(grid(net, 26, 4, t=0.015), "net", flat=1.0)
    p.add(tube([net(i / 26, 1.0) for i in range(27)], 0.028, 4), "band")
    for s in (0.0, 1.0):
        p.add(tube([net(s, k / 4) for k in range(5)], 0.02, 4), "band")
    for a, y in ((-34, 0.58), (150, 0.52)):  # (a bee that likes the band)
        q = V(0.76 * math.sin(math.radians(a)), y, -0.76 * math.cos(math.radians(a)))
        bee(p, q, 0.075, a)


def bee(p, c, r=0.08, turn=0.0, up=0.0):
    """a small round bee, looking along -X turned by `turn`"""
    c = V(*c)
    put = lambda m: m.rot("z", up).rot("y", -turn).move(*c)
    for k, (x, q) in enumerate(((-0.75, 0.78), (-0.25, 1.0), (0.3, 0.96), (0.8, 0.66))):
        p.add(put(tube([(r * (x - 0.28), 0, 0), (r * (x + 0.28), 0, 0)], r * q, 7)), "honey" if k % 2 == 0 else "dark", flat=0.95)
    p.add(put(ball((-r * 1.25, 0.01, 0), r * 0.62, n=6, m=4)), "dark")
    for s in (-1, 1):
        w = sheet(at(leaf2(r * 0.55, r * 1.7), 0, 0), plane((r * 0.1, r * 0.75, s * r * 0.25), (1, 0, 0), (0.25, 0.75, s * 0.9)), t=0.012, b=0.003, back=True)
        p.add(put(w), "net", flat=1.0)


@x_("smoker")
def _(p):
    """a bee smoker on the hip: a tin with a spout, and its bellows"""
    HIP(p, tube([(0, -0.36, -0.20), (0, -0.33, -0.20), (0, 0.02, -0.20), (0, 0.05, -0.20)], 0.17, 9, radii=[0.92, 1, 1, 0.92]), "tin", 0.92)
    for y in (-0.30, -0.04):
        HIP(p, tube([(0, y - 0.018, -0.20), (0, y + 0.018, -0.20)], 0.185, 9), "band")
    HIP(p, tube(curve([(0, 0.05, -0.20), (0, 0.16, -0.21), (-0.04, 0.25, -0.26), (-0.12, 0.30, -0.35)], 3), 0.155, 8, radii=[1, 0.72, 0.5, 0.42]), "tin", 0.96)
    HIP(p, hoop((-0.12, 0.30, -0.35), 0.065, (-0.75, 0.35, -0.75), 0.018, 8, 4), "band")
    for k in range(4):  # (the bellows' folds)
        HIP(p, box(0.215 + 0.042 * k, -0.14, -0.20, 0.034, 0.36 - 0.02 * (k % 2), 0.28 - 0.03 * (k % 2), 0.01), "band" if k in (0, 3) else "leather")
    for q in ((-0.18, 0.40, -0.42), (-0.12, 0.54, -0.40), (-0.21, 0.68, -0.36)):
        HIP(p, ball(q, 0.05 + 0.02 * (q[1] - 0.4) / 0.28, n=7, m=4), "smoke", 1.0)
    HIP(p, hoop((0.0, 0.16, -0.07), 0.07, (0, 0, 1), 0.02, 8, 4), "leather")


@x_("bee_gloves", "arm")
def _(p):
    p.add(boxy(-0.44, -1.045, 0.565, 0.565, 0.13, 0.05), "main", flat=0.9)
    p.add(cuff(-0.10, -0.48, 0.085, 0.045, b=0.024), "main", flat=0.84)
    for y in (-0.16, -0.44):
        p.add(band(y + 0.03, y - 0.03, 0.5, 0.5, 0.115 + (0.02 if y < -0.3 else 0), b=0.012), "band")
    L = limb_rows("arm", 0.075)
    for x, y in ((0, 0), (0.105, 0.06), (-0.105, 0.06), (0, 0.12), (0.105, -0.06), (-0.105, -0.06), (0, -0.12)):  # (a comb of seven, on the back of the hand)
        p.add(sheet(at([(0.055 * math.cos(math.radians(30 + 60 * k)), 0.055 * math.sin(math.radians(30 + 60 * k))) for k in range(6)], x, -0.74 + y), L.at("r"), t=0.035, b=0.012), "honey", flat=0.98)


@x_("hive_box")
def _(p):
    """a small hive on the back: three boxes, a roof, a doorway and those who live there"""
    z = 0.86
    for k, y in enumerate((-0.42, -0.02, 0.38)):
        p.add(box(0, y, z, 0.98, 0.37, 0.56, 0.03), "wood", flat=0.9)
        p.add(box(0, y + 0.18, z, 1.03, 0.045, 0.61, 0.014), "band")
        for s in (-1, 1):
            p.add(box(s * 0.505, y, z, 0.03, 0.08, 0.24, 0.012), "dark")
    p.add(sheet([(-0.60, 0.56), (0.60, 0.56), (0.56, 0.68), (0.0, 0.90), (-0.56, 0.68)], plane((0, 0, z - 0.36), (-1, 0, 0), (0, 1, 0)), t=0.05, b=0.015), "roof", flat=0.9)
    for s in (-1, 1):
        p.add(sheet([(0, -0.37), (0.66, -0.37), (0.66, 0.37), (0, 0.37)] if s > 0 else [(0, -0.37), (-0.66, -0.37), (-0.66, 0.37), (0, 0.37)], lambda u, v, off=0.0, s=s: V(u, 0.93 - abs(u) * 0.42 + off, z + v), t=0.055, b=0.018, back=True), "roof", flat=0.94)
    p.add(box(0, -0.52, z + 0.285, 0.44, 0.075, 0.02, 0.006), "dark")
    p.add(box(0, -0.60, z + 0.34, 0.56, 0.035, 0.16, 0.01), "band")
    for s in (-1, 1):  # (the straps over the shoulders)
        p.add(tube(curve([(s * 0.56, 0.42, 0.60), (s * 0.58, 1.02, 0.42), (s * 0.60, 1.09, 0.0), (s * 0.60, 1.00, -0.50), (s * 0.60, 0.4, -0.615), (s * 0.66, -0.35, -0.60)], 3), 0.052, 5, flat=1.0), "leather", flat=0.9)
    bee(p, (0.24, -0.46, z + 0.40), 0.085, 20)
    bee(p, (-0.62, 0.42, z + 0.24), 0.085, 200)
    bee(p, (0.44, 1.04, z - 0.05), 0.085, -40, 14)


@x_("honey_jar")
def _(p):
    """a jar of the good honey on a cord"""
    zc = -0.745
    p.add(tube(vee(0.52), 0.024, 5), "leather")
    p.add(tube([(0, 0.02, zc), (0, 0.06, zc), (0, 0.32, zc), (0, 0.39, zc)], 0.165, 9, radii=[0.86, 1, 1, 0.72]), "honey", flat=0.98)
    p.add(tube([(0, 0.38, zc), (0, 0.47, zc)], 0.145, 9), "roof", flat=0.94)
    p.add(sheet([(-0.10, 0.12), (0.10, 0.12), (0.10, 0.27), (-0.10, 0.27)], FRONT(zc - 0.155), t=0.02, b=0.006), "label", flat=1.0)
    p.add(sheet(at([(0.045 * math.cos(math.radians(30 + 60 * k)), 0.045 * math.sin(math.radians(30 + 60 * k))) for k in range(6)], 0, 0.195), FRONT(zc - 0.176), t=0.012, b=0.004), "honey")
    p.add(tube([(0.10, 0.44, zc - 0.05), (0.20, 0.62, zc - 0.07)], 0.02, 4), "leather")
    p.add(tube([(0.19, 0.60, zc - 0.07), (0.205, 0.63, zc - 0.07), (0.235, 0.685, zc - 0.075), (0.25, 0.71, zc - 0.075)], 0.05, 6, radii=[0.6, 1, 1, 0.6]), "leather")


# ── THE NIGHT POST ────────────────────────────────────────────────────────────
@x_("post_cap", "head")
def _(p):
    """a carrier's cap: a soft round top, a short stiff peak, a winged letter for a badge"""
    p.add(ring_rows([(0.86, 0.26), (0.85, 0.56), (0.76, 0.735, "e"), (0.56, 0.755), (0.40, 0.72)], bottom=False), "main", flat=0.9)
    p.add(ring_rows([(0.42, 0.68), (0.42, 0.735, "e"), (0.40, 0.75, "e"), (0.23, 0.755), (0.22, 0.70, "e")], top=False, bottom=False), "band", flat=0.9)
    p.add(tube(ring_path(0.757, 0.757, 0.41, 24), 0.018, 4, closed=True), "gold")
    p.add(sheet([(-0.60, 0.0), (0.60, 0.0), (0.48, 0.28), (0.0, 0.38), (-0.48, 0.28)], lambda u, v, off=0.0: V(u, 0.27 - v * 0.30 - 0.10 * (u / 0.6) ** 2 + off, -math.sqrt(max(0.02, 0.72 ** 2 - u * u)) - v), t=0.05, b=0.018, cu=5, back=True), "dark", flat=0.95)
    S = FRONT(-0.765, 0, 0.555)
    p.add(sheet([(-0.10, -0.065), (0.10, -0.065), (0.10, 0.065), (-0.10, 0.065)], S, t=0.035, b=0.01), "white", flat=1.0)
    p.add(line([(-0.09, 0.055), (0, -0.015), (0.09, 0.055)], S, w=0.018, t=0.012, off=0.034), "gold")
    for s in (-1, 1):
        for k in range(3):
            p.add(sheet(at(leaf2(0.032, 0.20 - 0.035 * k), s * 0.11, 0.035 - 0.045 * k, 1, s * (62 + 16 * k)), S, t=0.03, b=0.01, off=-0.02 + 0.0), "gold")


@x_("letter_bag")
def _(p):
    """a satchel worn behind: letters stand out of it, one tied with ribbon"""
    z = 0.80
    p.add(box(0, -0.26, z, 1.16, 0.86, 0.42, 0.07), "leather", flat=0.86)
    p.add(sheet([(-0.60, 0.20), (0.60, 0.20), (0.60, -0.20), (0.36, -0.42), (-0.36, -0.42), (-0.60, -0.20)], plane((0, 0, z + 0.21), (1, 0, 0), (0, 1, 0)), t=0.05, b=0.02), "main", flat=0.95)
    p.add(border([(-0.60, 0.20), (0.60, 0.20), (0.60, -0.20), (0.36, -0.42), (-0.36, -0.42), (-0.60, -0.20)], plane((0, 0, z + 0.255), (1, 0, 0), (0, 1, 0)), w=0.045, t=0.022, b=0.008), "gold")
    p.add(gem((0, 0, 0), 0.10, 0.10, 0.06, 8).rot("y", 180).move(0, -0.24, z + 0.27), "wax", flat=1.0)
    for x, y, r, k in ((-0.42, 0.34, 10, 0), (-0.20, 0.42, -6, 1), (0.05, 0.36, 5, 0), (0.28, 0.44, -10, 1), (0.44, 0.32, 14, 0)):
        c = Mesh()
        c.add(box(0, 0, 0, 0.34, 0.44, 0.035, 0.008))
        p.add(c.rot("z", r).move(x, y, z - 0.08 + 0.09 * k), "white", flat=0.98)
        d = box(0.09, 0.13, 0.022, 0.085, 0.10, 0.012, 0.003)
        p.add(d.rot("z", r).move(x, y, z - 0.08 + 0.09 * k), "wax")
    P = curve([(0.60, 0.06, z - 0.12), (0.78, 0.70, 0.52), (0.70, 1.07, 0.10), (0.60, 1.03, -0.50), (0.0, 0.10, -0.60), (-0.74, -0.42, -0.60), (-1.05, -0.50, -0.2), (-1.05, -0.46, 0.40), (-0.60, -0.30, z - 0.12)], 4)
    p.add(tube(P, 0.062, 5, flat=0.7), "leather", flat=0.9)
    p.add(buckle(0.20, 0.20).rot("z", 40).move(0.02, 0.12, -0.655), "gold")


@x_("post_horn")
def _(p):
    """a coiled brass horn at the hip"""
    HIP(p, hoop((0, -0.08, -0.12), 0.18, (0, 0, 1), 0.042, 16, 6), "brass", 0.96)
    HIP(p, hoop((0, -0.08, -0.20), 0.165, (0, 0, 1), 0.036, 16, 6), "brass", 0.96)
    HIP(p, tube(curve([(-0.17, -0.10, -0.14), (-0.20, -0.30, -0.15), (-0.04, -0.44, -0.16), (0.20, -0.46, -0.18), (0.36, -0.42, -0.20)], 3), 0.042, 7, radii=[1, 1, 1.15, 2.0, 3.6]), "brass", 0.96)
    HIP(p, tube(curve([(0.17, -0.06, -0.14), (0.16, 0.14, -0.14), (0.02, 0.24, -0.15)], 3), 0.034, 6, radii=[1, 0.8, 1.2]), "brass")
    HIP(p, tube([(-0.02, 0.10, -0.24), (0.02, 0.02, -0.25), (-0.02, -0.12, -0.25)], 0.045, 5), "cord")
    k, t = tassel((-0.02, -0.12, -0.25), 0.34, 0.055, 0.045)
    HIP(p, k, "cord"), HIP(p, t, "cord", 0.92)


@x_("stamp_cuff", "arm")
def _(p):
    """a cuff of postmarks: a wheel of dates on the outside, stamps stuck round it"""
    p.add(cuff(-0.18, -0.68, 0.085, 0.02, b=0.022), "main", flat=0.86)
    for y in (-0.21, -0.655):
        p.add(band(y + 0.03, y - 0.03, 0.5, 0.5, 0.115 + (0.012 if y < -0.4 else 0), b=0.012), "gold")
    p.add(disc((0.60, -0.43, 0), 0.19, 0.07, (1, 0, 0), 14), "gold")
    p.add(disc((0.665, -0.43, 0), 0.145, 0.02, (1, 0, 0), 14), "white", flat=1.0)
    L = limb_rows("arm", 0.17)
    for y in (-0.36, -0.43, -0.50):
        p.add(line([(-0.09, y), (0.09, y)], L.at("r"), w=0.02, t=0.012, off=0.015), "dark")
    F = limb_rows("arm", 0.105)
    for a, x, y, r, c in (("f", -0.16, -0.36, 8, "wax"), ("f", 0.17, -0.50, -10, "blue"), ("b", 0.12, -0.38, 6, "blue"), ("b", -0.17, -0.50, -8, "wax")):
        q = at([(-0.10, -0.12), (0.10, -0.12), (0.10, 0.12), (-0.10, 0.12)], x, y, 1, r)
        p.add(sheet(q, F.at(a), t=0.02, b=0.005), "white", flat=1.0)
        p.add(sheet(at([(-0.07, -0.09), (0.07, -0.09), (0.07, 0.09), (-0.07, 0.09)], x, y, 1, r), F.at(a), t=0.012, b=0.003, off=0.018), c)


@x_("post_boots", "leg")
def _(p):
    """paper wings folded on a carrier's boots"""
    p.add(band(-0.20, -0.40, 0.5, 0.5, 0.125, b=0.022), "main", flat=0.9)
    p.add(band(-0.225, -0.265, 0.5, 0.5, 0.142, b=0.01), "gold")
    for s, z0 in ((1, 0.02), (-1, 0.02)):
        for k in range(4):
            a = math.radians(18 + 21 * k)
            d = V(0.10, math.cos(a), math.sin(a))
            c = V(0.64 if s > 0 else -0.60, -0.34 + 0.02 * k, z0)
            if s < 0:
                continue  # (on the outside only: the other foot would tread on it)
            L_ = 0.62 - 0.07 * k
            p.add(sheet([(0, 0), (0.10, L_ * 0.45), (0.055, L_ * 0.86), (0, L_), (-0.075, L_ * 0.80), (-0.09, L_ * 0.4)], plane(tuple(c + V(0.012 * (3 - k), 0, 0)), tuple(unit(np.cross(V(1, 0, 0), d))), tuple(d)), t=0.03, b=0.008, back=True), "white", flat=1.0 - 0.05 * k)
    p.add(gem((0, 0, 0), 0.10, 0.10, 0.06, 6).rot("y", -90).move(0.67, -0.31, 0.0), "wax")


# ── STORMGLASS ────────────────────────────────────────────────────────────────
@x_("vane_crown", "head")
def _(p):
    """a band with a weathervane over it: an arrow, four letters' arms and three cups that catch the wind"""
    p.add(ring_rows([(0.36, 0.66), (0.36, 0.71, "e"), (0.33, 0.725, "e"), (0.24, 0.725), (0.21, 0.71, "e"), (0.21, 0.66, "e")], top=False, bottom=False), "copper", flat=0.92)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.add(tube(curve([(0.70 * math.sin(a), 0.32, -0.70 * math.cos(a)), (0.62 * math.sin(a), 0.70, -0.62 * math.cos(a)), (0.10 * math.sin(a), 0.98, -0.10 * math.cos(a)), (0, 1.02, 0)], 3), 0.032, 5), "copper", flat=0.95)
    p.add(gem((0, 0.29, -0.71), 0.10, 0.12, 0.07, turn=0), "glow", flat=1.0)
    p.add(tube([(0, 0.98, 0), (0, 1.62, 0)], 0.028, 6), "steel")
    p.add(ball((0, 1.05, 0), 0.075), "copper")
    p.add(ball((0, 1.64, 0), 0.055), "glow")
    q = Mesh()
    q.add(tube([(-0.40, 0, 0), (0.36, 0, 0)], 0.024, 5))
    q.add(sheet([(-0.40, 0.13), (-0.40, -0.13), (-0.66, 0)], plane((0, 0, 0.018), (1, 0, 0), (0, 1, 0)), t=0.036, b=0.01, back=True))
    q.add(sheet([(0.24, 0), (0.34, 0.15), (0.60, 0.17), (0.50, 0), (0.60, -0.17), (0.34, -0.15)], plane((0, 0, 0.018), (1, 0, 0), (0, 1, 0)), t=0.036, b=0.01, back=True))
    p.add(q.rot("y", 62).move(0, 1.42, 0), "steel", flat=0.95)
    for k in range(3):
        a = math.radians(120 * k + 25)
        d = V(math.cos(a), 0, math.sin(a))
        e = V(-d[2], 0, d[0])
        p.add(tube([V(0, 1.22, 0), V(0, 1.22, 0) + d * 0.34], 0.018, 4), "steel")
        c = V(0, 1.22, 0) + d * 0.36
        p.add(tube([c - e * 0.06, c, c + e * 0.07], 0.10, 7, radii=[0.35, 0.85, 1.0]), "copper")


@x_("barometer")
def _(p):
    """a glass for the weather, worn on the chest: its hand is always on Stormy"""
    c = V(0, 0.36, -0.64)
    p.add(beads(vee(0.52), 0.03, 17), "copper")
    p.add(disc(c, 0.24, 0.07, n=14), "copper")
    p.add(disc(c + V(0, 0, -0.065), 0.195, 0.02, n=14), "white", flat=1.0)
    for k in range(7):
        a = math.radians(-120 + 40 * k)
        o = c + V(-math.sin(a) * 0.165, math.cos(a) * 0.165, -0.088)
        p.add(box(0, 0, 0, 0.016, 0.045, 0.012, 0.003).rot("z", math.degrees(a)).move(*o), "dark")
    p.add(tube([c + V(0.02, -0.04, -0.097), c + V(-0.11, 0.115, -0.097)], 0.013, 4), "red")
    p.add(ball(c + V(0, 0, -0.095), 0.028, n=6, m=4), "copper")
    p.add(ball(c + V(0, 0.27, -0.02), 0.05, n=7, m=4), "copper")
    for k in range(3):
        a = math.radians(-30 + 30 * k)
        p.add(shard(tuple(c + V(math.sin(a) * 0.31, -math.cos(a) * 0.31, -0.02)), 0.035, 0.075, 0.03, math.degrees(-a)), "glow")


@x_("rain_cloud")
def _(p):
    """a small cloud that follows at the shoulder, with its own weather under it"""
    c = V(1.06, 1.52, 0.62)
    for x, y, z, r in ((0, 0, 0, 0.27), (-0.27, -0.05, 0.03, 0.20), (0.28, -0.04, 0.0, 0.21), (-0.12, 0.15, -0.04, 0.19), (0.13, 0.17, 0.04, 0.20), (0.04, -0.06, -0.17, 0.19), (-0.02, -0.05, 0.18, 0.19)):
        p.add(ball(c + V(x, y, z), r, 0.86, n=8, m=5), "cloud", flat=0.97)
    p.add(sheet([(0.04, 0.16), (-0.11, -0.04), (-0.02, -0.04), (-0.09, -0.26), (0.11, 0.02), (0.02, 0.02), (0.12, 0.16)], plane(tuple(c + V(0.0, -0.32, -0.02)), (-1, 0, 0), (0, 1, 0)), t=0.05, b=0.012, back=True), "glow", flat=1.0)
    for x, y, z in ((-0.26, -0.34, 0.06), (0.24, -0.32, -0.08), (-0.13, -0.48, -0.10), (0.27, -0.52, 0.09)):
        p.add(tube([c + V(x, y + 0.075, z), c + V(x, y, z), c + V(x, y - 0.04, z)], 0.030, 6, radii=[0.1, 0.9, 0.6]), "rain", flat=1.0)


@x_("rod_gloves", "arm")
def _(p):
    """gloves with copper rods down them: what comes in at the top goes out at the end"""
    p.add(boxy(-0.46, -1.045, 0.565, 0.565, 0.13, 0.05), "main", flat=0.9)
    p.add(cuff(-0.14, -0.50, 0.09, 0.02, b=0.024), "main", flat=0.82)
    for y in (-0.19, -0.46):
        p.add(band(y + 0.03, y - 0.03, 0.5, 0.5, 0.125, b=0.012), "copper")
    for x, z in ((0.63, -0.22), (0.63, 0.22), (0.63, 0.0)):
        p.add(tube([(x, 0.02 if z == 0 else -0.08, z), (x, -0.98, z)], 0.035, 6), "copper", flat=0.95)
        p.add(ball((x, 0.05 if z == 0 else -0.06, z), 0.065, n=7, m=4), "steel")
        for y in (-0.56, -0.78):
            p.add(tube([(x, y - 0.025, z), (x, y + 0.025, z)], 0.055, 6), "steel")
    p.add(tube([(0.68, -0.30, 0.0), (0.68, -0.66, 0.0)], 0.030, 5), "glow", flat=1.0)


@x_("galoshes", "leg")
def _(p):
    """tall rubber boots, a size too big, with a turned-down top"""
    up, so = boot_foot(-0.58, 0.10, 0.14)
    p.add(up, "main", flat=0.96), p.add(so, "dark", flat=0.9)
    p.add(shaft(-0.12, -0.60, 0.105, 0.03), "main", flat=0.9)
    p.add(band(-0.08, -0.24, 0.5, 0.5, 0.155, b=0.03), "band", flat=0.94)
    p.add(tube([(0.63, -0.12, 0.10), (0.70, -0.02, 0.10), (0.70, -0.02, -0.10), (0.63, -0.12, -0.10)], 0.028, 5), "band")
    for x, z in ((0.05, -0.70), (0.42, -0.62)):
        p.add(ball((x, -0.80, z), 0.05, 0.5, n=6, m=4), "band")


# ── ONE BY ONE ────────────────────────────────────────────────────────────────
@x_("paper_crown", "head")
def _(p):
    """yesterday's paper, folded into a crown"""
    S = lambda u, v, off=0.0: V((0.80 + off - 0.03 * v) * math.sin(u / 0.80), v, -(0.80 + off - 0.03 * v) * math.cos(u / 0.80))
    H = math.pi * 0.80
    n = 7
    q = [(-H, 0.16), (H, 0.16)]
    top = []
    for k in range(n):
        a, b = H - 2 * H * k / n, H - 2 * H * (k + 1) / n
        top += [(a, 0.44), ((a + b) / 2, 0.80 + (0.07 if k == n // 2 else 0))]
    q += [(H, 0.44)] + top[1:] + [(-H, 0.44)]
    cu = [H - 2 * H * k / (2 * n) for k in range(1, 2 * n)]
    p.add(sheet(q, S, t=0.03, b=0.008, cu=cu, back=True), "paper", flat=0.97)
    p.add(sheet([(-H, 0.15), (H, 0.15), (H, 0.30), (-H, 0.30)], S, t=0.018, b=0.005, off=0.028, cu=cu), "paper", flat=0.90)
    for k in range(-6, 7):
        if k % 3 == 0:
            p.add(sheet([(k * 0.30 - 0.11, 0.34), (k * 0.30 + 0.11, 0.34), (k * 0.30 + 0.11, 0.46), (k * 0.30 - 0.11, 0.46)], S, t=0.008, b=0.002, off=0.03, cu=[k * 0.30]), "ink", flat=1.0)
        else:
            for j in range(3):
                p.add(line([(k * 0.30 - 0.11, 0.35 + 0.045 * j), (k * 0.30 + 0.11, 0.35 + 0.045 * j)], S, w=0.014, t=0.006, b=0.002, off=0.03), "ink", flat=1.0)


@x_("leaf_mask", "head", ao=False)
def _(p):
    """one big leaf with two holes in it"""
    q = [(-0.92, 0.10), (-0.66, 0.27), (-0.30, 0.30), (0.0, 0.40), (0.30, 0.30), (0.66, 0.27), (0.92, 0.10), (0.70, -0.13), (0.40, -0.20), (0.16, -0.14), (0.0, -0.24), (-0.16, -0.14), (-0.40, -0.20), (-0.70, -0.13)]
    for s in (-1, 1):
        half = [(0, 0.40), (0.30, 0.30), (0.66, 0.27), (0.94, 0.10), (0.70, -0.13), (0.42, -0.20), (0.42, -0.10), (0.44, 0.02), (0.38, 0.13), (0.24, 0.15), (0.13, 0.07), (0.12, -0.04), (0.20, -0.11), (0.40, -0.12), (0.41, -0.20), (0.16, -0.15), (0, -0.24)]
        p.add(sheet([(s * u, v) for u, v in half], face, t=0.035, b=0.012, off=0.03, cu=[s * c for c in (0.15, 0.3, 0.45, 0.6, 0.75)], back=True), "main", flat=0.94)
        for a, b in (((0.02, 0.22), (0.34, 0.24)), ((0.44, 0.18), (0.78, 0.13)), ((0.46, -0.06), (0.66, -0.05))):
            p.add(line([(s * a[0], a[1]), (s * b[0], b[1])], face, w=0.018, t=0.014, off=0.062, step=0.12), "vein")
    p.add(line([(0, 0.38), (0, -0.22)], face, w=0.028, t=0.02, off=0.062, step=0.12), "vein")
    p.add(tube(curve([(0, 0.38, -0.66), (0.03, 0.50, -0.70), (0.10, 0.58, -0.68)], 2), 0.022, 5), "vein")


@x_("cherries", "head", ao=False)
def _(p):
    """a pair of cherries over each side of the face"""
    for s in (-1, 1):
        a = V(s * 0.665, 0.16, -0.30)
        for dz, ln in ((-0.06, 0.28), (0.09, 0.36)):
            b = a + V(s * 0.05, -ln, dz)
            p.add(tube(curve([a, a + V(s * 0.04, -ln * 0.5, dz * 0.4), b], 3), 0.014, 4), "stem")
            p.add(ball(b + V(0, -0.055, 0), 0.085, n=8, m=5), "main", flat=1.0)
            p.add(ball(b + V(s * 0.05, -0.02, -0.035), 0.02, n=5, m=3), "white")
        p.add(sheet(at(leaf2(0.06, 0.20), 0, 0), plane(tuple(a), (0, 0.3, s * 1), (s * 0.35, 0.5, -0.6)), t=0.018, b=0.005, back=True), "leaf")


@x_("rope_wrist", "arm")
def _(p):
    """a hawser wound round the wrist and tied off with a proper knot"""
    for k in range(4):
        y = -0.36 - 0.095 * k
        P = [q + n * 0.045 + V(0, 0.012 * math.sin(i * 1.7), 0) for i, (q, n) in enumerate(around("arm", y, 0.045, 18))]
        p.add(tube(P, 0.052, 6, closed=True), "main", flat=0.94)
    o = V(0, -0.50, -0.64)
    p.add(tube(curve([o + V(-0.16, 0.10, 0.02), o + V(0.0, -0.10, -0.08), o + V(0.16, 0.08, -0.03), o + V(0.0, 0.14, -0.10), o + V(-0.15, -0.06, -0.03), o + V(0.02, -0.13, 0.0)], 4), 0.05, 6), "main", flat=1.0)
    for x in (-0.10, 0.10):
        p.add(tube(curve([o + V(x * 0.6, -0.12, -0.03), o + V(x, -0.26, -0.05), o + V(x * 1.4, -0.36, -0.02)], 3), 0.045, 6), "main")
        p.add(tube([o + V(x * 1.32, -0.33, -0.025), o + V(x * 1.42, -0.38, -0.02)], 0.055, 6), "band")


@x_("cook_belt")
def _(p):
    """a cook's belt: a small pan, a ladle and a string of garlic"""
    p.add(band(-0.52, -0.72, 1.0, 0.5, 0.125, b=0.024), "leather", flat=0.88)
    L = limb_rows("torso", 0.14)
    p.add(on(L, buckle(0.24, 0.24), "f", 0, -0.62, 0.01), "steel")
    pan = Mesh()
    pan.add(tube([(0, -0.42, -0.03), (0, -0.42, -0.09), (0, -0.42, -0.13)], 0.22, 12, radii=[0.82, 0.96, 1.0]))
    pan.add(box(0, -0.10, -0.06, 0.07, 0.26, 0.035, 0.012))
    p.add(on(L, pan.copy(), "f", -0.62, -0.62), "steel", flat=0.8)
    p.add(on(L, disc((0, -0.42, -0.135), 0.17, 0.01, n=12), "f", -0.62, -0.62), "dark")
    lad = tube(curve([(0, 0.02, -0.04), (0, -0.30, -0.05), (0, -0.44, -0.04)], 2), 0.024, 5)
    lad.add(tube([(0, -0.47, -0.02), (0, -0.50, -0.08), (0, -0.50, -0.15)], 0.095, 8, radii=[0.4, 0.95, 1.05]))
    p.add(on(L, lad, "f", 0.44, -0.62), "steel")
    for k, (x, y) in enumerate(((0.72, -0.10), (0.82, -0.20), (0.66, -0.26), (0.77, -0.36), (0.70, -0.48))):
        p.add(on(L, ball((0, y, -0.06), 0.075, 0.9, n=7, m=4), "f", x, -0.62), "white", flat=1.0)
    p.add(on(L, tube([(0, 0.02, -0.04), (0.02, -0.5, -0.02)], 0.02, 4), "f", 0.73, -0.62), "straw")


@x_("kite")
def _(p):
    """a festival kite carried flat on the back, its tail trailing"""
    z = 0.68
    S = lambda u, v, off=0.0: V(u, v, z + 0.10 * (1 - abs(u) / 0.95) + off)
    T, R, B, Lf = (0, 1.42), (0.92, 0.52), (0, -0.95), (-0.92, 0.52)
    M_ = (0, 0.52)
    for tri, c in (((T, R, M_), "main"), ((Lf, T, M_), "white"), ((B, Lf, M_), "main"), ((R, B, M_), "white")):
        p.add(sheet(ccw(list(tri)), S, t=0.03, b=0.008, back=True), c, flat=0.95)
    p.add(line([T, B], S, w=0.045, t=0.035, off=0.028, step=None), "wood")
    p.add(line([(-0.90, 0.52), (0, 0.525), (0.90, 0.52)], S, w=0.045, t=0.035, off=0.03, step=None), "wood")
    p.add(border(ccw([T, R, B, Lf]), S, w=0.035, t=0.02, b=0.006, off=0.028, cu=[0.0]), "gold")
    P = curve([(0, -0.95, z + 0.08), (0.10, -1.20, z + 0.16), (-0.08, -1.48, z + 0.22), (0.08, -1.76, z + 0.24)], 4)
    p.add(tube(P, 0.014, 4), "wood")
    for i, c in ((3, "gold"), (6, "main"), (9, "gold")):
        q = V(*P[i])
        for s in (-1, 1):
            p.add(sheet([(0, 0.02), (s * 0.15, 0.085), (s * 0.15, -0.085), (0, -0.02)], plane(tuple(q), (1, 0, 0), (0, 1, 0)), t=0.025, b=0.006, back=True), c)


@x_("snail")
def _(p):
    """a snail on the shoulder, in no hurry"""
    o = V(-0.86, 1.05, -0.06)
    p.add(tube(curve([o + V(-0.02, 0.05, 0.34), o + V(0, 0.06, 0.10), o + V(0, 0.07, -0.18), o + V(0, 0.17, -0.34), o + V(0, 0.27, -0.38)], 3), 0.085, 7, radii=[0.25, 0.9, 1.05, 0.95, 0.85]), "main", flat=0.95)
    c = o + V(0, 0.28, 0.04)
    P, R = [], []
    for k in range(22):
        a = math.radians(-70 + 31 * k)
        r = 0.235 * (1 - k / 24) ** 1.1
        P.append(c + V(0.004 * k, r * math.sin(a), r * math.cos(a)))
        R.append(max(0.18, 1.05 * (1 - k / 25)))
    p.add(tube(P, 0.115, 7, radii=R), "shell", flat=0.95)
    for s in (-1, 1):
        p.add(ball(c + V(s * 0.10, 0.0, 0.0), 0.10, n=8, m=4), "shell", flat=0.86)
        t = o + V(s * 0.045, 0.31, -0.40)
        p.add(tube([t, t + V(s * 0.05, 0.16, -0.05)], 0.018, 4), "main")
        p.add(ball(t + V(s * 0.052, 0.175, -0.054), 0.035, n=6, m=4), "dark")


@x_("tin_bird")
def _(p):
    """a wind-up bird on the shoulder: brass feathers and a key in its back"""
    o = V(0.98, 1.08, -0.02)
    p.add(ball(o + V(0, 0.27, 0.03), 0.20, 0.95, n=9, m=6, sz=1.18), "main", flat=0.95)
    p.add(ball(o + V(0, 0.54, -0.12), 0.135, n=8, m=5), "main", flat=0.98)
    p.add(tube([o + V(0, 0.53, -0.23), o + V(0, 0.51, -0.36)], 0.05, 5, radii=[1, 0.1]), "gold")
    for s in (-1, 1):
        p.add(disc(o + V(s * 0.115, 0.57, -0.165), 0.045, 0.03, (s, 0.1, -0.5), 8), "gold")
        p.add(disc(o + V(s * 0.142, 0.573, -0.178), 0.024, 0.014, (s, 0.1, -0.5), 7), "dark")
        for k in range(3):
            p.add(sheet(at(leaf2(0.085, 0.36 - 0.05 * k), 0, 0), plane(tuple(o + V(s * (0.20 - 0.004 * k), 0.36 - 0.07 * k, -0.08 + 0.03 * k)), (0, 1, 0.3), (s * 0.05, -0.32, 1)), t=0.028, b=0.008, back=True), "gold" if k == 1 else "main", flat=0.95)
        p.add(tube([o + V(s * 0.07, 0.10, 0.0), o + V(s * 0.07, -0.02, -0.02)], 0.022, 5), "gold")
        for d in (-0.05, 0.0, 0.05):
            p.add(tube([o + V(s * 0.07, -0.02, -0.02), o + V(s * 0.07 + d, -0.035, -0.12)], 0.016, 4), "gold")
    for d in (-14, 0, 14):
        p.add(sheet(at(leaf2(0.06, 0.34), 0, 0, 1, d), plane(tuple(o + V(0, 0.27, 0.22)), (1, 0, 0), (0, 0.25, 1)), t=0.025, b=0.008, back=True), "main" if d else "gold", flat=0.92)
    k = o + V(0, 0.44, 0.13)
    p.add(tube([k, k + V(0, 0.13, 0.09)], 0.022, 5), "steel")
    for s in (-1, 1):
        p.add(hoop(tuple(k + V(s * 0.065, 0.175, 0.12)), 0.055, (0, -0.55, 0.8), 0.02, 9, 4), "steel")


@x_("candle_crown", "head")
def _(p):
    """a ring of candles that nobody has ever seen lit, or put out"""
    p.add(ring_rows([(0.36, 0.66), (0.36, 0.71, "e"), (0.34, 0.735, "e"), (0.22, 0.735), (0.20, 0.71, "e"), (0.20, 0.66, "e")], top=False, bottom=False), "gold", flat=0.92)
    for k in range(9):
        a = math.radians(40 * k)
        s, c = math.sin(a), -math.cos(a)
        h = (0.34, 0.22, 0.27)[k % 3] + (0.08 if k == 0 else 0)
        o = V(s * 0.74, 0.35, c * 0.74)
        p.add(tube([o + V(0, -0.02, 0), o + V(0, 0.05, 0)], 0.10, 7, radii=[0.6, 1.05]), "gold")
        p.add(tube([o + V(0, 0.03, 0), o + V(0, h, 0)], 0.062, 7), "white", flat=1.0)
        p.add(tube([o + V(s * 0.05, h, c * 0.05), o + V(s * 0.062, h - 0.10, c * 0.062)], 0.022, 4), "white")
        p.add(tube([o + V(0, h, 0), o + V(0, h + 0.05, 0), o + V(0, h + 0.10, 0), o + V(0, h + 0.19, 0)], 0.05, 6, radii=[0.4, 1, 0.75, 0.05]), "flame", flat=1.0)
    p.add(gem((0, 0.28, -0.735), 0.075, 0.075, 0.05, 6), "flame")


@x_("key_ring")
def _(p):
    """a great ring of keys at the hip: every door but one"""
    HIP(p, hoop((0, -0.02, -0.12), 0.20, (0, 0.1, 1), 0.026, 14, 5), "steel")
    HIP(p, box(0, 0.20, -0.06, 0.12, 0.14, 0.08, 0.02), "leather")
    for x, L_, c, t in ((-0.17, 0.42, "gold", -16), (-0.08, 0.54, "steel", -6), (0.02, 0.46, "copper", 3), (0.11, 0.56, "gold", 9), (0.18, 0.40, "steel", 19)):
        m = Mesh()
        m.add(hoop((0, -0.07, 0), 0.055, (0, 0, 1), 0.02, 9, 4))
        m.add(tube([(0, -0.12, 0), (0, -L_, 0)], 0.022, 5))
        for y in (0.02, 0.09):
            m.add(box(0.045, -L_ + y, 0, 0.08, 0.035, 0.03, 0.008))
        y0 = -0.02 - math.sqrt(max(0, 0.2 ** 2 - x * x))
        HIP(p, m.rot("z", t).move(x, y0 + 0.07, -0.13 - 0.03 * (x > 0)), c, 0.95)


@x_("bell_anklets", "leg")
def _(p):
    """six little bells round each ankle"""
    p.add(band(-0.44, -0.54, 0.5, 0.5, 0.125, b=0.02), "cord", flat=0.92)
    for q, n in around("leg", -0.55, 0.13, 8, 0.0):
        c = q + n * 0.03
        p.add(ball(c + V(0, -0.055, 0), 0.068, n=7, m=5), "main", flat=1.0)
        p.add(tube([c + V(0, -0.055, 0) + n * 0.055, c + V(0, -0.115, 0) + n * 0.03], 0.014, 4), "dark")


@x_("ring_house", "arm")
def _(p):
    """a ring with a house on it: there's a light on inside"""
    p.add(band(-0.84, -0.94, 0.485, 0.485, 0.045, b=0.022, inn=0.05), "main")
    c = V(0.54, -0.885, 0)
    p.add(box(c[0] + 0.02, c[1], 0, 0.10, 0.20, 0.30, 0.02), "main")
    m = Mesh()
    m.add(box(0.15, 0, 0, 0.17, 0.20, 0.22, 0.012))
    p.add(m.copy().move(*c), "wall", flat=0.98)
    p.add(sheet([(-0.15, 0), (0.15, 0), (0, 0.15)], plane(tuple(c + V(0.055, 0.10, 0)), (0, 0, 1), (0, 1, 0)), t=0.0101, b=0.003), "wall")
    for s in (-1, 1):
        p.add(sheet([(-0.01, -0.20), (0.24, -0.20), (0.24, 0.0), (-0.01, 0.0)], plane(tuple(c + V(0.045, 0.265, 0)), (1, 0, 0), (0, 0.7, -s * 0.72)), t=0.03, b=0.008, back=True), "roof", flat=0.95)
    p.add(box(0.238, 0.02, -0.045, 0.012, 0.075, 0.06, 0.003).move(*c), "glow", flat=1.0)
    p.add(box(0.238, -0.045, 0.055, 0.012, 0.11, 0.06, 0.003).move(*c), "door")
    p.add(box(0.15, 0.25, 0.07, 0.05, 0.12, 0.05, 0.01).move(*c), "door")


@x_("moon_mask", "head", ao=False)
def _(p):
    """half the moon, worn over half the face"""
    P = [(0.66 * math.sin(t), 0.55 * math.cos(t)) for t in np.linspace(0.10, math.pi - 0.10, 13)]
    inner = [(0.05, -0.50), (0.17, -0.34), (0.10, -0.20), (0.16, -0.10), (0.05, -0.02), (0.08, 0.16), (0.16, 0.34), (0.07, 0.50)]
    eye = [(0.36, -0.06), (0.24, -0.05), (0.15, 0.02), (0.23, 0.10), (0.36, 0.11), (0.46, 0.03)]
    # (in two halves round the eye's hole)
    up = [(0.07, 0.52)] + [q for q in P if q[1] > 0.03][1:] + [(0.66, 0.02), (0.46, 0.03), (0.36, 0.11), (0.23, 0.10), (0.15, 0.02), (0.06, 0.02), (0.08, 0.16), (0.15, 0.34)]
    lo = [(0.06, 0.02), (0.15, 0.02), (0.24, -0.05), (0.36, -0.06), (0.46, 0.03), (0.66, 0.02)] + [q for q in P if q[1] < -0.03] + [(0.05, -0.50), (0.17, -0.34), (0.10, -0.20), (0.16, -0.10)]
    for q in (up, lo):
        p.add(sheet(ccw(q), face, t=0.05, b=0.018, off=0.03, cu=FU, cv=[-0.4, -0.2, 0.2, 0.4], back=True), "main", flat=0.97)
    p.add(border(ccw(eye), face, w=0.03, t=0.02, b=0.006, off=0.078, cu=FU), "glow")
    for u, v, r in ((0.44, 0.30, 0.075), (0.26, 0.38, 0.045), (0.50, -0.20, 0.06), (0.28, -0.36, 0.05), (0.38, -0.44, 0.03)):
        o = [(u + r * math.cos(t), v + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9, endpoint=False)]
        p.add(border(o, face, w=0.02, t=0.014, b=0.004, off=0.078, cu=FU), "dim")
    p.add(line([(-0.94, 0.16), (-0.5, 0.20), (0.08, 0.22)], face, w=0.028, t=0.02, off=0.02, step=0.15), "band")
    for k, (u, v) in enumerate(((-0.60, 0.20), (-0.36, 0.21))):
        p.add(sheet(at(star4(0.055, 0.055, 0.3), u, v), face, t=0.02, off=0.04), "glow")


@x_("antler_crown", "head")
def _(p):
    """living wood that grew into a crown, and flowers in spring whatever the month"""
    p.add(tube([V(q[0], q[1] + 0.02 * math.sin(i * 2.2), q[2]) for i, q in enumerate(ring_path(0.715, 0.715, 0.29, 20))], 0.055, 6, closed=True), "main", flat=0.92)
    p.add(tube([V(q[0], q[1] + 0.045 * math.sin(i * 1.9 + 1), q[2]) for i, q in enumerate(ring_path(0.735, 0.735, 0.33, 18))], 0.035, 5, closed=True), "main", flat=0.98)
    for s in (-1, 1):
        A = curve([(s * 0.52, 0.32, -0.50), (s * 0.74, 0.66, -0.46), (s * 0.92, 1.00, -0.20), (s * 0.86, 1.42, 0.02)], 4)
        p.add(tube(A, 0.07, 6, radii=[1.1, 0.9, 0.65, 0.12]), "main", flat=0.94)
        for i, d, L_ in ((3, V(s * 0.1, 0.8, -0.65), 0.34), (6, V(s * 0.9, 0.55, -0.1), 0.36), (9, V(-s * 0.35, 0.75, 0.55), 0.30)):
            c = V(*A[i])
            d = unit(d)
            p.add(tube([c, c + d * L_ * 0.55 + V(0, 0.02, 0), c + d * L_ + V(0, 0.07, 0)], 0.045, 5, radii=[1, 0.7, 0.12]), "main", flat=0.96)
            flower(p, c + d * L_ * 0.62 + V(0, 0.05, -0.03), 0.075, (s * 0.5, 0.6, -0.8))
        for a in (150, 215, 300):
            q = math.radians(a * s)
            c = V(0.76 * math.sin(q), 0.33, -0.76 * math.cos(q))
            p.add(sheet(leaf2(0.055, 0.20), plane(tuple(c), (math.cos(q), 0, math.sin(q)), tuple(unit(V(math.sin(q) * 0.5, 0.8, -math.cos(q) * 0.5)))), t=0.02, b=0.006, back=True), "leaf")
        flower(p, (s * 0.30, 0.33, -0.70), 0.085, (s * 0.4, 0.2, -0.9))
    flower(p, (0, 0.38, -0.77), 0.115, (0, 0.25, -1))


def flower(p, c, r=0.09, ax=(0, 0, -1), slot="bloom", eye="gold", n=5):
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
    e2 = np.cross(ax, e1)
    for k in range(n):
        a = 2 * math.pi * k / n
        d = e1 * math.cos(a) + e2 * math.sin(a)
        p.add(sheet(leaf2(r * 0.52, r * 1.15, 0.6), plane(tuple(c), tuple(np.cross(d, ax)), tuple(unit(d + ax * 0.3))), t=0.018, b=0.005, back=True), slot, flat=1.0)
    p.add(ball(c + ax * r * 0.22, r * 0.32, n=6, m=4), eye)


@x_("moth_wings")
def _(p):
    """a moth's four wings, folded low like a cloak"""
    for s in (-1, 1):
        for up, poly, tilt, z in ((1, [(0.05, 0.55), (0.52, 1.10), (1.18, 1.30), (1.44, 1.02), (1.30, 0.55), (0.86, 0.12), (0.30, -0.05), (0.05, 0.10)], 0.0, 0.66), (0, [(0.05, 0.16), (0.55, 0.12), (1.02, -0.12), (1.10, -0.62), (0.80, -1.12), (0.52, -1.00), (0.40, -1.28), (0.22, -0.85), (0.05, -0.30)], 0.0, 0.74)):
            S = lambda u, v, off=0.0, s=s, z=z: V(s * u, v, z + 0.36 * (max(0.0, u) / 1.4) ** 1.4 + off)
            q = ccw([(u, v) for u, v in poly])
            p.add(sheet(q, S, t=0.03, b=0.008, cu=[0.3, 0.6, 0.9, 1.2], cv=[-0.7, -0.3, 0.3, 0.7], back=True), "main", flat=0.94)
            p.add(border(q, S, w=0.055, t=0.018, b=0.005, off=0.029, cu=[0.3, 0.6, 0.9, 1.2]), "edge", flat=1.0)
            e = (1.00, 0.78) if up else (0.72, -0.52)
            r = 0.17 if up else 0.13
            p.add(sheet([(e[0] + r * math.cos(t), e[1] + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)], S, t=0.012, b=0.003, off=0.03, cu=[0.9]), "edge")
            p.add(sheet([(e[0] + r * 0.6 * math.cos(t), e[1] + r * 0.6 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9, endpoint=False)], S, t=0.012, b=0.003, off=0.042, cu=[0.9]), "glow", flat=1.0)
            for a in ((0.45, 0.72), (0.62, 0.45), (0.40, 0.28)) if up else ((0.40, -0.10), (0.45, -0.60)):
                p.add(line([(0.08, 0.2 if up else 0.0), a], S, w=0.02, t=0.012, off=0.029, step=0.25), "edge")
    fur_ring(p, [(V(math.sin(a) * 0.30, 0.62 + 0.30 * math.cos(a), 0.66), V(math.sin(a), math.cos(a), 0.9)) for a in np.linspace(0, 2 * math.pi, 9, endpoint=False)], "fur", L=0.34, rows=2, seed=4, h=0.08, flat=0.95)
    p.add(ball((0, 0.62, 0.70), 0.22, 1.5, n=8, m=5, sz=0.6), "fur")


@x_("mittens", "arm")
def _(p):
    """thick knitted mittens on a string, so they can't be lost"""
    p.add(boxy(-0.52, -1.06, 0.585, 0.585, 0.17, 0.08), "main", flat=0.92)
    p.add(band(-0.26, -0.54, 0.5, 0.5, 0.105, b=0.03), "band", flat=0.9)
    for k in range(20):
        q, n = around("arm", -0.40, 0.10, 20)[k]
        p.add(tube([q + V(0, 0.115, 0) + n * 0.01, q + V(0, -0.115, 0) + n * 0.01], 0.022, 4), "band", flat=1.0)
    L = limb_rows("arm", 0.085)
    for a in ("r", "f", "b"):
        for x, y in ((0, 0.12), (-0.12, 0), (0.12, 0), (0, -0.12), (0, 0)):
            p.add(sheet(at([(0, 0.055), (0.055, 0), (0, -0.055), (-0.055, 0)], x, -0.79 + y), L.at(a), t=0.018, b=0.005), "white", flat=1.0)
    p.add(ball((-0.10, -0.78, -0.64), 0.13, 1.25, n=8, m=5), "main", flat=0.98)


@x_("star_belt")
def _(p):
    """a belt with a small sky going round it: five worlds on a wire"""
    p.add(band(-0.54, -0.72, 1.0, 0.5, 0.125, b=0.024), "main", flat=0.9)
    p.add(band(-0.61, -0.65, 1.0, 0.5, 0.14, b=0.01), "gold")
    P = [(1.42 * math.sin(a), -0.62 + 0.13 * math.sin(a + 0.6), -0.98 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 34, endpoint=False)]
    p.add(tube(P, 0.016, 4, closed=True), "gold")
    for i, r, c in ((2, 0.105, "red"), (9, 0.075, "blue"), (15, 0.13, "sand"), (22, 0.085, "green"), (28, 0.10, "white")):
        q = V(*P[i])
        p.add(ball(q, r, n=9, m=6), c, flat=0.98)
        if c == "sand":
            p.add(hoop(tuple(q), r * 1.6, (0.3, 1, 0.25), 0.02, 14, 4), "gold")
    p.add(on(limb_rows("torso", 0.14), sheet(at(star4(0.20, 0.20, 0.36), 0, 0), FRONT(0), t=0.06, b=0.02), "f", 0, -0.63), "gold", flat=1.0)
    p.add(on(limb_rows("torso", 0.14), gem((0, 0, -0.06), 0.07, 0.07, 0.05, 6), "f", 0, -0.63), "glow")

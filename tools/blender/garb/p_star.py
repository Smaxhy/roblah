"""
THE S RANKS' SIGNATURES: one shape of its own for each of the 18 S sets (Hunter/GarbSets SIGN), so
an S rank is known by its outline alone. Each has its shoulders and what stands at its back; they
take the place of the shared pauldrons and of the line's third shape. Slots as p_lines'.
"""
from parts import *
from piece import piece
from p_armor import BIG, ROUND, CU, lames
from p_lines import cloth, hoop, shard, leaf, blade


def s_(name, limb, **kw):
    kw.setdefault("group", "s_" + name)
    return piece("s_" + name, limb, **kw)


def ball(c, r, sy=1.0, n=8):
    """a round lump"""
    P = [(c[0], c[1] + r * sy * math.cos(a), c[2]) for a in np.linspace(0.12, math.pi - 0.12, 6)]
    return tube(P, r, n, radii=[max(0.12, math.sin(a)) for a in np.linspace(0.12, math.pi - 0.12, 6)])


def disc(c, n, r, t=0.06, k=20, b=0.02):
    """a coin facing n"""
    n = unit(V(*n))
    x = unit(np.cross(V(0, 1, 0.01), n))
    N = plane(V(*c), x, np.cross(n, x))
    return sheet([(r * math.cos(a), r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, k, endpoint=False)], N, t=t, b=b, back=True)


def crescent(r, off=0.36, n=12):
    """a moon's outline, its horns up and to the right"""
    A = np.radians(np.linspace(62, 388, n))
    out = [(r * math.cos(a), r * math.sin(a)) for a in A]
    c = V(off * r * math.cos(math.radians(45)), off * r * math.sin(math.radians(45)))
    p0, p1 = V(*out[-1]), V(*out[0])
    k = np.linalg.norm(p0 - c)
    a1, a2 = math.atan2(*(p0 - c)[::-1]), math.atan2(*(p1 - c)[::-1])
    while a2 > a1:
        a2 -= 2 * math.pi
    for a in np.linspace(a1, a2, n)[1:-1]:
        out.append(tuple(c + V(math.cos(a), math.sin(a)) * k))
    return out


def feather(p, c, d, face, L, w, slot, t=0.045, vein=None, flat=0.9, tip=0.75):
    """one broad flat feather from c along d; face: which way its front looks"""
    d = unit(V(*d))
    x = unit(np.cross(d, V(*face)))
    N = plane(V(*c), x, d)
    q = [(-w * 0.42, 0), (w * 0.42, 0), (w, L * 0.42), (w * 0.86, L * tip), (w * 0.12, L), (-w * 0.55, L * (tip + 0.06)), (-w * 0.9, L * 0.42)]
    p.add(sheet(q, N, t=t, b=0.02, back=True, puff=0.025), slot, flat=flat)
    if vein:
        p.add(line([(0, L * 0.06), (0, L * 0.9)], N, w=0.016, t=0.022, off=t, step=None, taper=[1, 0.4]), vein)


def eave(p, y0, x0, x1, hz, rise, lift, slot="armor", rim="trim", t=0.09):
    """a roof plate over the shoulder, its outer edge and its corners swept up"""
    S = free(lambda u, v: (lerp(x0, x1, v), y0 + rise * max(0.0, v) ** 2.2 + lift * abs(u / hz) ** 3 * (0.4 + 0.6 * v) - 0.12 * v * (1 - v), -u))
    q = [(-hz * 0.72, 0), (hz * 0.72, 0), (hz, 1), (hz * 0.5, 0.93), (0, 0.90), (-hz * 0.5, 0.93), (-hz, 1)]
    cu, cv = [-hz * 0.62, -hz * 0.3, 0.0, hz * 0.3, hz * 0.62], [0.35, 0.68]
    p.add(sheet(q, S, t=t, b=0.03, cu=cu, cv=cv, back=True), slot, flat=0.9)
    p.add(line([(-hz * 0.97, 0.93), (-hz * 0.5, 0.88), (0, 0.85), (hz * 0.5, 0.88), (hz * 0.97, 0.93)], S, w=0.055, t=0.035, off=t - 0.004, step=None), rim, flat=0.95)
    p.add(line([(-hz * 0.97, 0.965), (-hz * 0.5, 0.905), (0, 0.875), (hz * 0.5, 0.905), (hz * 0.97, 0.965)], S, w=0.03, t=0.09, off=0.0, step=None), rim, flat=0.8)


# ══ FIGHTER ═══════════════════════════════════════════════════════════════════
@s_("gate_sh", "arm")
def _(p):
    """a gatehouse for a shoulder: two roofs, their corners swept up"""
    p.add(boxy(1.22, 0.22, 0.64, 0.62, 0.14, 0.05), "dark", flat=0.8)
    S = limb_rows("arm", 0.14).at("r")
    for u in (-0.34, 0.0, 0.34):
        for y in (0.42,):
            p.add(on(limb_rows("arm", 0.14), gem((0, 0, 0), 0.06, 0.06, 0.05, 8), "r", u, y), "trim")
    p.add(line([(-0.5, 0.58), (0.5, 0.58)], S, w=0.022, t=0.02, step=None), "glow")
    eave(p, 0.72, 0.30, 1.02, 0.80, 0.10, 0.20)
    eave(p, 1.14, -0.10, 0.92, 0.68, 0.18, 0.22)
    p.add(tube([(-0.16, 1.22, -0.50), (-0.16, 1.25, 0.0), (-0.16, 1.22, 0.50)], 0.10, 6), "trim", flat=0.9)


@s_("gate_back", "torso")
def _(p):
    """the Red Gate itself, small, at the back"""
    for s in (-1, 1):
        p.add(loft([Row(2.10, 0.13, 0.13, 0.04, s * 0.92, 0.98), Row(1.0, 0.145, 0.145, 0.04, s * 0.96, 0.98), Row(-0.35, 0.17, 0.17, 0.04, s * 1.02, 0.98)]), "armor", flat=0.88)
        for y in (2.0, 0.55, -0.22):
            p.add(boxy(y + 0.09, y - 0.09, 0.19, 0.19, 0.05, 0.025).move(s * (0.925 + 0.045 * (2.1 - y)), 0, 0.98), "trim", flat=0.92)
        p.add(tube([(s * 0.55, 0.45, 0.56), (s * 0.98, 0.55, 0.96)], 0.075, 6), "metal")

    def beam(y, w, h, d, up, slot, z=0.98):
        P = [(x, y + up * abs(x / w) ** 2.4) for x in np.linspace(-w, w, 9)]
        q = [(x, yy + h) for x, yy in P] + [(x * 0.965, yy - h) for x, yy in P[::-1]]
        p.add(sheet(q, plane((0, 0, z + d), (-1, 0, 0), (0, 1, 0)), t=d * 2, b=0.03, back=True, cu=[x for x, _ in P[1:-1]]), slot, flat=0.9)

    beam(1.62, 1.12, 0.075, 0.09, 0.0, "armor")
    beam(2.24, 1.62, 0.11, 0.16, 0.24, "armor")
    beam(2.39, 1.74, 0.055, 0.20, 0.27, "trim")
    p.add(sheet(at(star4(0.17, 0.27, 0.3), 0, 1.93), plane((0, 0, 0.90), (1, 0, 0), (0, 1, 0)), t=0.05, b=0.02), "trim")
    p.add(line([(-0.80, 1.50), (0.80, 1.50)], plane((0, 0, 0.90), (1, 0, 0), (0, 1, 0)), w=0.022, t=0.03, step=None), "glow")


@s_("moon_sh", "arm")
def _(p):
    """a shoulder of two crescents, one within the other"""
    lames(p, BIG, [(0.60, 0.16, 0.04, 0.0)], 1.4, "armor", "trim", 0.055)
    p.add(dome_cap(BIG, 1.16, 0.14, 0.05), "armor", flat=0.9)
    for r, x, slot, t in ((0.80, 0.74, "armor", 0.09), (0.52, 0.83, "trim", 0.06)):
        N = plane((x, 0.80, 0.0), unit(V(0.0, 0, -1)), unit(V(-0.16, 1, 0)))
        q = [(-a, b) for a, b in crescent(r)]
        p.add(sheet(q, N, t=t, b=0.03, back=True), slot, flat=0.9)
        if r > 0.6:
            p.add(border(q, N, w=0.035, t=0.022, b=0.008, off=t - 0.004), "trim")
    p.add(gem((0, 0, 0), 0.13, 0.13, 0.09, 8).rot("y", -90).move(0.86, 0.86, -0.05), "glow")


@s_("moon_back", "torso")
def _(p):
    """a red moon at the back, thin and tall"""
    N = plane((0.10, 1.02, 0.92), (1, 0, 0), (0, 1, 0))
    q = [(-x, y) for x, y in crescent(1.34, off=0.30, n=16)][::-1]
    p.add(sheet(q, N, t=0.10, b=0.035, back=True), "armor", flat=0.88)
    p.add(border(q, N, w=0.05, t=0.03, b=0.012, off=0.095), "trim")
    M = plane((0.10, 1.02, 0.92), (-1, 0, 0), (0, 1, 0))
    c = [(-x, y) for x, y in q][::-1]
    p.add(border(c, M, w=0.06, t=0.03, b=0.012, off=0.0), "glow")
    p.add(tube([(0.0, 0.30, 0.56), (0.05, 0.0, 0.92)], 0.10, 6), "metal")
    S = free(lambda u, v: (0.16 + 0.55 * v + u, -0.18 - 1.5 * max(0.0, v) ** 1.1, 0.98 + 0.14 * v + 0.05 * math.sin(v * 7)))
    cloth(p, [(-0.17, 0), (0.17, 0), (0.24, 1.0), (0.0, 0.9), (-0.22, 1.05)], S, "trim", None, cv=5)
    T = free(lambda u, v: (-0.05 - 0.28 * v + u, -0.18 - 1.25 * max(0.0, v) ** 1.1, 1.0 + 0.10 * v + 0.05 * math.sin(v * 7 + 1)))
    cloth(p, [(-0.15, 0), (0.15, 0), (0.20, 1.0), (0.0, 0.88), (-0.2, 1.02)], T, "trim", None, cv=5)


def wolf(p, k=1.0, x0=0.10, y0=1.14, slot="fur"):
    """a wolf's head looking out over the shoulder: brow, cheeks, muzzle, ears, jaw"""
    o = V(x0, y0, 0)
    q = lambda m: m.scale(k, k, k).move(*o)
    p.add(q(boxy(0.34, -0.26, 0.42, 0.40, 0.17, 0.10, rows=[(0.55, 0.04, 0.06)])), slot, flat=0.84)
    p.add(q(loft([Row(0.20, 0.10, 0.17, 0.06, 0.40), Row(0.12, 0.34, 0.21, 0.07, 0.56), Row(-0.06, 0.40, 0.20, 0.07, 0.60), Row(-0.13, 0.36, 0.16, 0.06, 0.58)])), slot, flat=0.95)
    p.add(q(loft([Row(-0.15, 0.30, 0.13, 0.05, 0.50), Row(-0.24, 0.24, 0.11, 0.05, 0.46)])), "dark")
    p.add(q(box(0.98, 0.07, 0, 0.11, 0.12, 0.17, 0.035)), "dark")
    for z in (-1, 1):
        p.add(q(sheet([(0, 0), (0.30, -0.02), (0.13, 0.46)], plane((0.10, 0.27, z * 0.27 - 0.05), unit(V(0.45, 0, -z * 0.55)), (0, 1, 0)), t=0.10, b=0.035, back=True)), slot, flat=0.9)
        p.add(q(sheet([(0.18, 0.13), (0.44, 0.02), (0.40, 0.13), (0.24, 0.21)], plane((0, 0, z * 0.29), (1, 0, 0), (0, 1, 0)), t=0.10, b=0.02, back=True)), "dark")
        p.add(q(gem((0, 0, 0), 0.075, 0.042, 0.05, 6, turn=0).rot("y", -90 - z * 28).move(0.42, 0.09, z * 0.27)), "glow")
        for x, L in ((0.86, 0.17), (0.70, 0.12)):
            p.add(q(lock([(x, -0.10, z * 0.14), (x + 0.01, -0.10 - L * 0.6, z * 0.14), (x - 0.01, -0.10 - L, z * 0.13)], 0.075, 0.05, out=(0, 0, z), root=1, peak=0.05)), "bone")


@s_("wolf_sh", "arm")
def _(p):
    wolf(p, 1.10, 0.04, 1.12)
    fur_ring(p, [((o[0] * 0.56, 0.92, o[1] * 0.56), (o[0], 0, o[1])) for o in [(math.sin(a), -math.cos(a)) for a in np.radians(np.arange(15, 375, 30))]], "fur", L=0.62, h=0.09, rows=2, step=0.5)


@s_("wolf_back", "torso")
def _(p):
    """a black mane stood up behind the head, and the tail"""
    for row, (n, L, r, y, w) in enumerate(((9, 0.95, 0.72, 0.92, 0.30), (8, 0.68, 0.80, 0.86, 0.30), (9, 0.60, 0.88, 0.80, 0.26))):
        for i in range(n):
            a = math.radians(lerp(68, 292, (i + 0.5 * (row % 2)) / (n - 1 + 0.5 * (row % 2))))
            k = 1 - abs(math.degrees(a) - 180) / 112
            o = V(math.sin(a), 0, -math.cos(a) * 0.82)
            c = V(0, y, 0.02) + o * r
            up = L * (0.40 + 0.75 * max(0, k))
            q = [c - V(0, 0.15, 0), c + V(0, up * 0.5, 0) + o * 0.10, c + V(0, up, 0) + o * (0.26 + 0.10 * row)]
            p.add(lock(q, w, 0.10, out=tuple(o), root=0.9, peak=0.35, point=0.6), "fur", flat=0.80 + 0.07 * row)
    P = curve([(0, -0.50, 0.70), (0.10, -1.10, 1.12), (0.02, -1.80, 1.30), (-0.16, -2.35, 1.20)], 4)
    p.add(tube(P, 0.27, 8, radii=[0.4, 0.75, 1.0, 1.05, 0.8, 0.05]), "fur", flat=0.86)


# ══ MAGE ══════════════════════════════════════════════════════════════════════
@s_("star_sh", "arm")
def _(p):
    """a bowl of night with a tall star on it, a small world going round the arm"""
    p.add(loft([Row(1.42, 0.14, 0.14, 0.12, 0.02), Row(1.34, 0.40, 0.40, 0.26, 0.03), Row(1.12, 0.62, 0.60, 0.30, 0.06), Row(0.80, 0.74, 0.70, 0.30, 0.10), Row(0.66, 0.76, 0.72, 0.30, 0.12)], bottom=False, hem=(0.06, 0.2)), "main", flat=0.94)
    p.add(loft([Row(0.76, 0.76, 0.72, 0.30, 0.11), Row(0.76, 0.81, 0.77, 0.32, 0.11, kind="e"), Row(0.60, 0.83, 0.79, 0.32, 0.13), Row(0.60, 0.76, 0.72, 0.30, 0.13, kind="e")], top=False, bottom=False), "trim", flat=0.95)
    N = plane((0.86, 0.98, 0), unit(V(0, 0, -1)), unit(V(-0.30, 1, 0)))
    p.add(sheet(star4(0.34, 0.60, 0.2), N, t=0.08, b=0.05, back=True), "glow", flat=0.95)
    p.add(sheet(at(star4(0.20, 0.20, 0.3), deg=45), N, t=0.05, b=0.02, off=0.02), "trim")
    c, ax = V(0.02, 0.10, 0), unit(V(0.30, 1, 0.12))
    p.add(hoop(c, 0.86, ax, 0.028, 22), "trim")
    e = unit(np.cross(ax, V(0.3, 1, 0.2)))
    p.add(ball(c + unit(np.cross(ax, V(0.9, 0, 0.7))) * 0.86 * -1, 0.13), "glow", flat=0.92)


@s_("star_back", "torso")
def _(p):
    """an orrery: two rings tilted across each other, worlds on them, a star at the top"""
    c = V(0, 1.28, 1.08)
    A = (unit(V(0.50, 0.30, 1)), 1.42), (unit(V(-0.42, 0.42, 1)), 1.10)
    for (ax, r), slot in zip(A, ("trim", "trim")):
        p.add(hoop(c, r, ax, 0.042, 30), slot, flat=0.95)

    def on_ring(k, deg):
        ax, r = A[k]
        e1 = unit(np.cross(ax, V(0, 0, 1)))
        e2 = np.cross(ax, e1)
        a = math.radians(deg)
        return c + (e1 * math.cos(a) + e2 * math.sin(a)) * r

    for k, deg, r, slot in ((0, 20, 0.20, "metal"), (0, 118, 0.12, "glow"), (0, 200, 0.16, "armor"), (0, 292, 0.10, "metal"), (1, 60, 0.13, "armor"), (1, 160, 0.17, "glow"), (1, 262, 0.12, "metal")):
        q = on_ring(k, deg)
        p.add(ball(q, r), slot, flat=0.92)
        if r > 0.19:
            p.add(hoop(q, r * 1.55, (0.4, 1, 0.3), 0.025, 14, 4), "trim")
    N = plane((0, 2.78, 1.10), (1, 0, 0), (0, 1, 0))
    q = [(0.42 * f * math.sin(a), 0.42 * f * math.cos(a) * (1.35 if i % 4 == 0 else 1)) for i, a in enumerate(np.linspace(0, 2 * math.pi, 16, endpoint=False)) for f in [1.0 if i % 4 == 0 else 0.55 if i % 2 == 0 else 0.26]]
    p.add(sheet(q, N, t=0.09, b=0.05, back=True), "glow", flat=0.95)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.42, 0.40, 0.58), (s * 0.62, 0.62, 1.02), (s * 0.50, 0.30, 1.16)], 3), 0.06, 6), "metal")


@s_("phoenix_sh", "arm")
def _(p):
    """a wing folded over the shoulder: broad flame feathers, each row paler"""
    p.add(dome_cap(BIG, 1.20, 0.14, 0.05), "metal", flat=0.92)
    S = BIG.at("r")
    for k, (y, n, L, slot) in enumerate(((0.74, 5, 0.86, "armor"), (0.98, 4, 0.74, "trim"), (1.20, 5, 0.58, "metal"))):
        for i in range(n):
            u = (i - (n - 1) / 2) * (0.46 if n == 5 else 0.52)
            w = 0.27
            q = [(u - w * 0.6, y), (u + w * 0.6, y), (u + w, y - L * 0.45), (u + w * 0.72 + 0.06, y - L * 0.8), (u + 0.12, y - L), (u - w * 0.7, y - L * 0.78), (u - w, y - L * 0.42)]
            q = [(max(-1.5, min(1.5, a)), b) for a, b in q]
            p.add(sheet(q, S, t=0.06, b=0.028, off=0.05 * k + 0.012 * (i % 2), cu=CU, cv=[0.3, 0.8], puff=0.02), slot, flat=0.90)
            p.add(line([(u, y - 0.05), (u + 0.05, y - L * 0.86)], S, w=0.014, t=0.018, off=0.05 * k + 0.07, step=0.3), "glow" if k == 1 else "dark", flat=0.8)


@s_("phoenix_back", "torso")
def _(p):
    """the phoenix's own wings, open, and its three long tail feathers"""
    for s in (-1, 1):
        P = curve([(s * 0.20, 0.40, 0.66), (s * 0.70, 1.10, 0.92), (s * 1.25, 1.55, 0.98), (s * 1.85, 1.62, 0.92)], 4)
        p.add(tube(P, 0.12, 6, radii=[1, 1.1, 0.9, 0.5]), "metal", flat=0.9)
        for lay, (n, L0_, L1, w, slot, z) in enumerate(((7, 1.35, 1.75, 0.20, "armor", 0.05), (6, 0.90, 1.15, 0.19, "trim", 0.0), (5, 0.50, 0.70, 0.17, "glow", -0.05))):
            for i in range(n):
                t = (i + 0.4 * lay) / (n - 1 + 0.4 * lay)
                c = V(*P[int(t * (len(P) - 1))])
                a = math.radians(lerp(166, 62, t ** 0.9))
                d = V(s * math.sin(a), math.cos(a) * 1.0, 0.10)
                L = lerp(L0_, L1, math.sin(math.pi * (0.15 + 0.7 * t)))
                q = [c + V(0, 0, z), c + d * L * 0.5 + V(0, 0, z + 0.04), c + d * L * 0.85 + V(0, 0.05, z), c + d * L + V(s * 0.04, 0.16, z)]
                p.add(lock(q, w * 1.9, 0.075, out=(0, 0, -1), root=0.55, peak=0.55, point=0.6), slot, flat=0.84 + 0.05 * lay)
    for x, L in ((0, 2.15), (-0.26, 1.75), (0.26, 1.75)):
        q = [V(x * 0.6, -0.45, 0.74), V(x * 1.1, -0.45 - L * 0.5, 0.98), V(x * 1.8, -0.45 - L, 1.02)]
        p.add(lock(curve(q, 3), 0.26, 0.07, out=(0, 0, 1), root=0.4, peak=0.8, point=0.7), "armor", flat=0.9)
        p.add(gem((0, 0, 0), 0.09, 0.13, 0.05, 8).rot("y", 180).move(*(q[2] + V(0, 0.42, 0.06))), "glow")


def ruyi(w, h):
    """a cloud-headed lobe hanging from y = 0 to -h"""
    c = [(0.44, 0), (0.50, -0.24), (0.86, -0.22), (1.0, -0.46), (0.82, -0.68), (0.52, -0.66), (0.34, -0.86), (0, -1.0)]
    q = [(x * w, y * h) for x, y in c]
    return q + [(-x, y) for x, y in q[:-1][::-1]]


@s_("cloud_sh", "arm")
def _(p):
    """a white shoulder carved in cloud scrolls, a cloud's lobe hung over it"""
    lames(p, BIG, [(0.62, 0.30, 0.10, 0.0), (1.28, 0.72, 0.52, 0.06)], 1.45, "white", "metal", 0.055)
    p.add(dome_cap(BIG, 1.24, 0.12, 0.10), "white", flat=0.97)
    for a, s in (("f", 1),):
        for q in scroll("cloud"):
            p.add(sheet(at(q, -0.04 * s, 0.96, 0.62, flip=s < 0), BIG.at(a), t=0.03, b=0.012, off=0.10), "metal")
    for z in (-1, 1):
        p.add(tube(curve([(0.02, 1.38, z * 0.10), (0.10, 1.52, z * 0.30), (0.26, 1.50, z * 0.46), (0.34, 1.38, z * 0.42), (0.26, 1.34, z * 0.32)], 4), 0.055, 6, radii=[0.6, 1.1, 1.2, 0.9, 0.5]), "metal")
    S = limb_rows("arm", 0.20, ((1.0, 0.02), (-0.2, 0.0))).at("r")
    q = at(ruyi(0.60, 0.95), 0, 0.78)
    p.add(sheet(q, S, t=0.06, b=0.022, cu=[-0.42, 0, 0.42], back=True), "main", flat=0.94)
    p.add(border(q, S, w=0.05, t=0.03, b=0.01, off=0.055, cu=[-0.42, 0, 0.42]), "trim")
    p.add(sheet(at(ruyi(0.26, 0.42), 0, 0.56), S, t=0.03, b=0.012, off=0.055), "metal")
    p.add(gem((0, 0, 0), 0.07, 0.10, 0.05, 8).rot("y", -90).move(0.80, 0.24, 0), "glow")


@s_("cloud_back", "torso")
def _(p):
    """a cloud collar before and behind, and a long ribbon that floats over the head"""
    ML = Limb([(1.0, 1.13, 0.66, 0.2), (0.0, 1.24, 0.80, 0.24)])
    for a in "fb":
        S = ML.at(a)
        cu = sorted([c for c in S.corners(0.6) if abs(c) < 0.95] + [0.0])
        q = at(ruyi(0.92, 0.95), 0, 0.98)
        p.add(sheet(q, S, t=0.06, b=0.022, cu=cu, cv=[0.6], back=True), "main", flat=0.94)
        p.add(border(q, S, w=0.055, t=0.03, b=0.012, off=0.055, cu=cu, cv=[0.6]), "trim")
        p.add(sheet(at(ruyi(0.42, 0.46), 0, 0.66), S, t=0.03, b=0.012, off=0.055), "metal")
    m, rim = stand_collar(0.26, 0.62, 0.74, gap=24, t=0.07, dip=0.03)
    p.add(m, "main")
    p.add(crest_line(rim, 0.032, 5), "trim")
    P = curve([(1.70, -1.55, 0.95), (1.30, -0.80, 0.98), (1.42, 0.10, 0.92), (1.62, 1.05, 0.90), (1.10, 2.05, 0.98), (0.0, 2.50, 1.02), (-1.10, 2.05, 0.98), (-1.62, 1.05, 0.90), (-1.42, 0.10, 0.92), (-1.30, -0.80, 0.98), (-1.70, -1.55, 0.95)], 3)
    n = len(P)

    def S(u, v):
        x = v * (n - 1)
        i = min(n - 2, max(0, int(x)))
        q = V(*P[i]) * (1 - x + i) + V(*P[i + 1]) * (x - i)
        return q + V(0, 0, u) + V(0, 0.05 * math.sin(v * 30) + u * 0.25, 0)
    q = [(-0.17, 0.0), (0.0, 0.035), (0.17, 0.0), (0.17, 1.0), (0.0, 0.965), (-0.17, 1.0)]
    p.add(sheet(q, free(S), t=0.03, b=0.01, cv=n - 2, back=True), "mint", flat=0.95)
    for s in (-1, 1):
        p.add(tube([(s * 0.86, 0.70, 0.62), (s * 1.50, 0.62, 0.90)], 0.05, 5), "metal")


# ══ ASSASSIN ══════════════════════════════════════════════════════════════════
@s_("night_sh", "arm")
def _(p):
    """one great hooked blade standing off each shoulder"""
    lames(p, BIG, [(0.56, 0.14, -0.02, 0.0), (0.92, 0.50, 0.34, 0.03)], 1.4, "armor", "trim", 0.055, rw=0.02)
    p.add(dome_cap(BIG, 1.12, 0.12, 0.05), "armor", flat=0.86)
    P = [(0.22, 0.90, 0.02), (0.74, 1.22, 0.08), (0.98, 1.72, 0.20), (0.80, 2.24, 0.34)]
    p.add(lock(curve(P, 3), 0.62, 0.17, out=(1, 0.2, 0), root=1.0, peak=0.10, point=0.5), "main", flat=0.92)
    Q = [V(*a) + V(0.10, 0.02, 0) for a in P[:3]] + [V(0.88, 2.06, 0.30)]
    p.add(lock(curve(Q, 3), 0.15, 0.06, out=(1, 0.2, 0), root=0.6, peak=0.4, point=0.5), "glow")


@s_("night_wings", "torso")
def _(p):
    """the wings of a night moth: long dark vanes, torn below, a light along the bones"""
    for s in (-1, 1):
        o = V(s * 0.20, 0.55, 0.66)
        top = [V(s * 0.95, 1.75, 0.95), V(s * 1.75, 2.35, 1.00), V(s * 2.55, 2.20, 0.90)]
        P = [V(*q) for q in curve([o, top[0], top[1], top[2]], 4)]
        p.add(tube(P, 0.085, 6, radii=[1.2, 1, 0.8, 0.2]), "armor", flat=0.95)
        ends = [V(s * 2.62, 1.05, 0.92), V(s * 2.15, 0.15, 0.98), V(s * 1.50, -0.55, 1.00), V(s * 0.78, -0.95, 0.94)]
        roots = [P[-1], P[9], P[7], P[5]]
        for i, (a, b) in enumerate(zip(roots, ends)):
            m = (a + b) / 2 + V(s * 0.12, 0.05, 0.10)
            p.add(tube([a, m, b, b + (b - m) * 0.24], 0.045, 5, radii=[1, 0.85, 0.5, 0.05]), "glow" if i else "armor")
        pan = [(P[-1], ends[0]), (P[9], ends[1]), (P[7], ends[2]), (P[5], ends[3]), (o, V(s * 0.24, -0.70, 0.76))]
        for (a0, b0), (a1, b1) in zip(pan, pan[1:]):
            S = free(lambda u, v, a0=a0, b0=b0, a1=a1, b1=b1: (a0 * (1 - v) + b0 * v) * (1 - u) + (a1 * (1 - v) + b1 * v) * u + V(0, 0, 0.12 * math.sin(math.pi * u) * v))
            q = [(0.0, 0.0), (0.0, 1.0), (0.22, 0.84), (0.36, 0.92), (0.55, 0.74), (0.72, 0.90), (0.86, 0.82), (1.0, 1.0), (1.0, 0.0)]
            p.add(sheet(q, S, t=0.025, b=0.008, cu=[0.5], cv=[0.4, 0.74], back=True), "main", flat=0.86)


@s_("fox_sh", "arm")
def _(p):
    """a fox mask for a shoulder"""
    lames(p, BIG, [(0.52, 0.12, 0.0, 0.0)], 1.4, "armor", "trim", 0.055)
    p.add(dome_cap(BIG, 1.10, 0.10, 0.05), "armor", flat=0.88)
    N = plane((0.70, 0.86, 0), unit(V(0, 0, -1)), unit(V(-0.34, 1, 0)))
    q = [(0.0, -0.62), (0.20, -0.44), (0.42, -0.08), (0.56, 0.22), (0.60, 0.92), (0.26, 0.46), (0.0, 0.42), (-0.26, 0.46), (-0.60, 0.92), (-0.56, 0.22), (-0.42, -0.08), (-0.20, -0.44)]
    p.add(sheet(q, N, t=0.10, b=0.05, puff=0.12, back=True, cu=[0.0], cv=[0.0]), "white", flat=0.96)
    for s in (-1, 1):
        p.add(sheet([(s * 0.12, 0.02), (s * 0.40, 0.20), (s * 0.20, 0.16)], N, t=0.03, b=0.008, off=0.17), "dark")
        p.add(sheet([(s * 0.36, 0.34), (s * 0.54, 0.76), (s * 0.50, 0.30)], N, t=0.03, b=0.01, off=0.09), "trim")
        p.add(line([(s * 0.10, -0.10), (s * 0.30, -0.02), (s * 0.40, 0.04)], N, w=0.028, t=0.025, off=0.15, taper=[0.2, 1, 0.3]), "trim")
        p.add(sheet([(s * 0.03, 0.30), (s * 0.10, 0.20), (s * 0.05, 0.08)], N, t=0.02, b=0.006, off=0.21), "trim")
    p.add(gem((0, 0, 0), 0.05, 0.04, 0.05, 6).rot("y", -90).move(1.0, 0.36, 0), "dark")


@s_("fox_back", "torso")
def _(p):
    """nine tails, spread like a fan, their tips burning"""
    for i in range(9):
        a = math.radians(-104 + 26 * i)
        d = V(math.sin(a), math.cos(a), 0)
        bend = V(math.cos(a), -math.sin(a), 0) * (0.20 if i < 4 else -0.20 if i > 4 else 0)
        L = 2.05 if i % 2 == 0 else 1.75
        z = 0.08 * (i % 2)
        P = curve([V(0, -0.35, 0.66) + d * 0.10, V(0, -0.35, 0.98 + z) + d * L * 0.40 + bend * -0.6, V(0, -0.35, 1.10 + z) + d * L * 0.78 + bend * 0.2, V(0, -0.35, 1.02 + z) + d * L + bend * 1.3], 4)
        n = len(P)
        cut = int(n * 0.68)
        R = [float(np.interp(j / (n - 1), [0, 0.25, 0.62, 0.85, 1], [0.32, 0.72, 1.08, 0.80, 0.04])) for j in range(n)]
        p.add(tube(P[: cut + 1], 0.20, 7, radii=R[: cut + 1]), "main" if i % 2 else "armor", flat=0.88)
        p.add(tube(P[cut - 0:], 0.205, 7, radii=[R[cut] * 1.1] + R[cut + 1:]), "trim", flat=0.95)


@s_("eclipse_sh", "arm")
def _(p):
    """a black sun for a shoulder, a thin light round one side of it"""
    p.add(boxy(1.18, 0.50, 0.62, 0.60, 0.12, 0.07), "armor", flat=0.85)
    p.add(boxy(0.42, 0.10, 0.60, 0.58, 0.12, 0.05), "armor", flat=0.82)
    n = unit(V(1, 0.42, -0.10))
    c = V(0.62, 1.02, 0)
    p.add(disc(c, n, 0.80, 0.10, 24, 0.03), "dark", flat=1.0)
    x = unit(np.cross(V(0, 1, 0.01), n))
    y = np.cross(n, x)
    A = np.radians(np.linspace(20, 250, 16))
    A2 = np.linspace(0, math.pi, 16)
    out = [((0.80 + 0.17 * math.sin(b)) * math.cos(a), (0.80 + 0.17 * math.sin(b)) * math.sin(a)) for a, b in zip(A, A2)]
    inn = [(0.76 * math.cos(a), 0.76 * math.sin(a)) for a in A[::-1]]
    p.add(sheet(out + inn, plane(c - n * 0.02, x, y), t=0.07, b=0.015, back=True), "glow", flat=0.98)
    p.add(tube([c + n * 0.10 + (x * math.cos(a) + y * math.sin(a)) * 0.62 for a in np.linspace(0, 2 * math.pi, 18, endpoint=False)], 0.018, 4, closed=True), "armor")
    p.add(tube([V(0.30, 0.95, 0), c], 0.24, 8), "armor", flat=0.8)


@s_("eclipse_sh2", "arm")
def _(p):
    """the other shoulder: three plain slabs, stepped"""
    for k, (y1, y0, w, x) in enumerate(((1.34, 1.02, 0.52, 0.04), (1.02, 0.66, 0.64, 0.10), (0.66, 0.30, 0.60, 0.06))):
        p.add(boxy(y1, y0 + 0.03, w, w - 0.02, 0.10, 0.06).move(x), "armor", flat=0.86)
    S = limb_rows("arm", 0.25).at("r")
    p.add(line([(-0.40, 0.84), (0.40, 0.84)], S, w=0.022, t=0.03, step=None), "glow")


# ══ TANKER ════════════════════════════════════════════════════════════════════
@s_("titan_sh", "arm")
def _(p):
    """three heavy hoods of gold, dark steel in the gaps between, a sun's face on the front"""
    p.add(boxy(1.30, 0.02, 0.66, 0.63, 0.18, 0.05), "second", flat=0.62)
    for k, (y1, y0, w, d, x) in enumerate(((1.62, 1.16, 0.58, 0.60, 0.02), (1.20, 0.68, 0.80, 0.76, 0.10), (0.70, 0.16, 0.84, 0.80, 0.14))):
        p.add(loft([Row(y1, w * 0.62, d * 0.62, 0.2, x), Row(y1 - 0.09, w * 0.9, d * 0.9, 0.24, x, kind="e"), Row(lerp(y1, y0, 0.5), w, d, 0.26, x), Row(y0 + 0.03, w + 0.05, d + 0.05, 0.26, x + 0.01), Row(y0, w + 0.03, d + 0.03, 0.26, x + 0.01, kind="e")], bottom=False, hem=(0.07, 0.10)), "armor", flat=0.88)
        p.add(loft([Row(y0 + 0.09, w + 0.045, d + 0.045, 0.26, x + 0.01), Row(y0 + 0.09, w + 0.085, d + 0.085, 0.27, x + 0.01, kind="e"), Row(y0 + 0.01, w + 0.09, d + 0.09, 0.27, x + 0.01), Row(y0 + 0.01, w + 0.03, d + 0.03, 0.26, x + 0.01, kind="e")], top=False, bottom=False), "trim", flat=0.92)
    P = [(0.0, 1.62, 0.0), (0.46, 1.56, 0.0), (0.86, 1.18, 0.0), (1.02, 0.62, 0.0)]
    p.add(lock(curve(P, 3), 0.20, 0.20, out=(0.7, 0.7, 0), root=0.7, peak=0.4, point=0.4), "trim", flat=0.92)
    for z in (-1, 1):
        N = plane((0.12, 0.92, z * 0.80), (z * -1, 0, 0), (0, 1, 0)) if z > 0 else plane((0.12, 0.92, z * 0.80), (1, 0, 0), (0, 1, 0))
        q = [(0.30 * f * math.cos(a), 0.30 * f * math.sin(a)) for i, a in enumerate(np.linspace(0, 2 * math.pi, 20, endpoint=False)) for f in [1.0 if i % 2 == 0 else 0.7]]
        p.add(sheet(q, N, t=0.05, b=0.02, back=False), "second", flat=0.95)
        p.add(sheet([(0.16 * math.cos(a), 0.16 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 10, endpoint=False)], N, t=0.05, b=0.03, off=0.045), "trim")


@s_("titan_arm", "arm")
def _(p):
    """a titan's forearm: half as thick again as a man's"""
    p.add(boxy(0.10, -0.98, 0.66, 0.66, 0.14, 0.05), "second", flat=0.60)
    p.add(boxy(0.08, -0.34, 0.80, 0.78, 0.18, 0.09, rows=[(0.5, 0.03, 0.03)]), "armor", flat=0.88)
    p.add(boxy(-0.42, -0.84, 0.77, 0.75, 0.18, 0.08), "armor", flat=0.88)
    for y in (-0.38, -0.88):
        p.add(band(y + 0.05, y - 0.05, 0.5, 0.5, 0.30, b=0.02, r=0.18), "trim", flat=0.9)
    p.add(boxy(-0.90, -1.05, 0.70, 0.68, 0.14, 0.05), "armor", flat=0.84)
    N = plane((0.82, -0.16, 0), (0, 0, -1), (0, 1, 0))
    p.add(sheet([(-0.30, 0.14), (0.30, 0.14), (0.36, -0.10), (0.0, -0.66), (-0.36, -0.10)], N, t=0.10, b=0.045), "trim", flat=0.92)
    p.add(sheet([(-0.15, 0.04), (0.15, 0.04), (0.17, -0.08), (0.0, -0.40), (-0.17, -0.08)], N, t=0.04, b=0.02, off=0.095), "glow")


@s_("wall_sh", "arm")
def _(p):
    """a tower of a shoulder: courses of stone, battlements, slits with fire behind"""
    p.add(boxy(1.40, 0.16, 0.74, 0.70, 0.09, 0.045), "armor", flat=0.84)
    p.add(boxy(1.50, 1.28, 0.84, 0.80, 0.10, 0.05), "armor", flat=0.90)
    p.add(boxy(0.26, 0.10, 0.80, 0.76, 0.10, 0.04), "trim", flat=0.86)
    for x, z in [(a, b) for a in (-0.62, 0.0, 0.62) for b in (-0.60, 0.60)] + [(0.66, 0.0), (-0.62, 0.0)]:
        p.add(boxy(1.80, 1.46, 0.175, 0.165, 0.04, 0.035).move(x, 0, z), "armor", flat=0.94)
    L = limb_rows("arm", 0.24)
    for a, hw in (("r", 0.62), ("f", 0.62), ("b", 0.62)):
        S = L.at(a)
        for k, y in enumerate((1.02, 0.76, 0.50)):
            p.add(line([(-hw, y), (hw, y)], S, w=0.014, t=0.008, off=-0.038 if a != "r" else 0.0, step=None), "dark", flat=0.7)
        if a != "b":
            p.add(sheet([(-0.055, 0.56), (0.055, 0.56), (0.055, 1.02), (0, 1.12), (-0.055, 1.02)], S, t=0.03, b=0.01, off=-0.03 if a != "r" else 0.0), "glow")
            p.add(border([(-0.12, 0.49), (0.12, 0.49), (0.12, 1.06), (0, 1.21), (-0.12, 1.06)], S, w=0.055, t=0.045, b=0.016, off=-0.03 if a != "r" else 0.0), "trim")


@s_("wall_back", "torso")
def _(p):
    """a length of wall carried behind, a brazier in its gate"""
    p.add(boxy(1.62, -0.52, 1.26, 0.18, 0.05, 0.045).move(0, 0, 0.90), "armor", flat=0.84)
    p.add(boxy(1.76, 1.50, 1.36, 0.26, 0.06, 0.05).move(0, 0, 0.90), "armor", flat=0.9)
    for x in (-1.14, -0.57, 0.0, 0.57, 1.14):
        p.add(boxy(2.12, 1.72, 0.19, 0.23, 0.04, 0.04).move(x, 0, 0.90), "armor", flat=0.95)
    N = plane((0, 0, 1.08), (1, 0, 0), (0, 1, 0))
    for k, y in enumerate((1.18, 0.84, 0.50, 0.16, -0.18)):
        p.add(line([(-1.2, y), (1.2, y)], N, w=0.016, t=0.010, step=None), "dark", flat=0.7)
        for x in np.arange(-0.9 + 0.3 * (k % 2), 1.2, 0.6):
            if abs(x) > 0.5:
                p.add(line([(x, y), (x, y + 0.34)], N, w=0.014, t=0.010, step=None), "dark", flat=0.7)
    arch = [(-0.40, -0.44)] + [(0.40 * math.cos(a), 0.50 + 0.42 * math.sin(a)) for a in np.linspace(math.pi, 0, 8)] + [(0.40, -0.44)]
    p.add(sheet(arch, N, t=0.03, b=0.01), "dark")
    p.add(border(arch, N, w=0.11, t=0.08, b=0.03, open_=None), "trim", flat=0.9)
    p.add(sheet(at(spear(0.17, 0.42), 0, 0.16), N, t=0.06, b=0.03, off=0.02), "glow")
    for s in (-1, 1):
        p.add(boxy(1.12, -0.30, 0.10, 0.20, 0.04, 0.03).move(s * 0.74, 0, 0.66), "leather")


@s_("banner_sh", "arm")
def _(p):
    """a general's great shoulder board: five rows of laced plates, hung out from a gold cap"""
    p.add(dome_cap(BIG, 1.18, 0.16, 0.06), "metal", flat=0.92)
    p.add(tube([(0.66, 1.16, -0.66), (0.74, 1.20, 0.0), (0.66, 1.16, 0.66)], 0.09, 6), "metal")
    for k in range(5):
        y = 1.12 - 0.27 * k
        x = 0.76 + 0.045 * k
        N = lambda u, v, off=0.0, x=x: V(x - 0.16 * (u / 0.7) ** 2 + 0.10 * (1.1 - v) * 0.4 + off, v, -u)
        hw = 0.66 + 0.02 * k
        q = [(-hw, y), (hw, y), (hw + 0.01, y - 0.25), (-hw - 0.01, y - 0.25)]
        p.add(sheet(q, N, t=0.07, b=0.025, back=True, cu=[-0.4, 0, 0.4]), "armor", flat=0.88)
        p.add(sheet([(-hw - 0.01, y - 0.19), (hw + 0.01, y - 0.19), (hw + 0.01, y - 0.26), (-hw - 0.01, y - 0.26)], N, t=0.03, b=0.01, off=0.065, cu=[-0.4, 0, 0.4]), "metal", flat=0.92)
        for u in (-0.44, -0.22, 0.0, 0.22, 0.44):
            p.add(sheet([(u - 0.035, y - 0.02), (u + 0.035, y - 0.02), (u + 0.035, y - 0.19), (u - 0.035, y - 0.19)], N, t=0.022, b=0.006, off=0.065), "trim", flat=0.95)
    for z in (-0.5, 0.5):
        k, t = tassel((1.02, -0.16, z), 0.42, 0.055, 0.045)
        p.add(k, "trim")
        p.add(t, "trim")


@s_("banner_back", "torso")
def _(p):
    """four war flags spread behind the shoulders"""
    p.add(boxy(0.45, -0.25, 0.46, 0.13, 0.05, 0.04).move(0, 0, 0.76), "leather", flat=0.86)
    for i, (s, deg, L) in enumerate(((-1, 50, 2.35), (1, 50, 2.35), (-1, 17, 2.75), (1, 17, 2.75))):
        a = math.radians(deg)
        d = V(s * math.sin(a), math.cos(a), 0.10)
        d = unit(d)
        z = 0.86 + 0.10 * (i // 2)
        c = V(s * 0.24, 0.0, z)
        e = c + d * L
        p.add(tube([c - d * 0.2, e], 0.045, 6), "wood")
        p.add(lock([e, e + d * 0.16, e + d * 0.40], 0.17, 0.07, out=(0, 0, 1), root=0.6, peak=0.4), "metal")
        p.add(ball(e, 0.075, n=6), "metal")
        side = unit(V(s * math.cos(a), -math.sin(a), 0))
        S = free(lambda u, v, c=c, d=d, side=side, L=L: c + d * (L - 0.10 - v) + side * (u + 0.03) + V(0, -0.10 * u * u, 0.07 * math.sin(u * 5 + v * 2)))
        q = [(0, 0), (0.30, 0.16), (1.02, 0.36), (0.78, 0.62), (0.92, 0.96), (0.40, 1.10), (0, 1.30)]
        p.add(sheet(q, S, t=0.03, b=0.01, cu=[0.35, 0.7], cv=[0.65], back=True), "main", flat=0.92)
        p.add(border(q, S, w=0.075, t=0.018, b=0.006, off=0.027, cu=[0.35, 0.7], cv=[0.65]), "metal")
        M = lambda u, v, off=0.0, S=S: S(u, v, -off)
        p.add(sheet(at(star4(0.17, 0.24, 0.3), 0.36, 0.64), S, t=0.02, b=0.006, off=0.027), "metal")


# ══ RANGER ════════════════════════════════════════════════════════════════════
@s_("starfall_sh", "arm")
def _(p):
    """a shoulder like an open flower: gilded leaves laid outward from the neck"""
    p.add(dome_cap(ROUND, 1.16, 0.12, 0.05), "main", flat=0.9)
    lames(p, ROUND, [(0.62, 0.24, 0.12, 0.0)], 1.35, "main", "trim", 0.05, rw=0.025)
    for lay, (y, L, w, n, dy) in enumerate(((0.92, 0.92, 0.32, 5, -0.55), (1.14, 0.72, 0.27, 4, -0.18))):
        for i in range(n):
            a = math.radians(lerp(-78, 78, (i + 0.0) / (n - 1)))
            d = unit(V(math.cos(a), dy, -math.sin(a)))
            c = V(0.16 + 0.20 * math.cos(a), y, -0.30 * math.sin(a))
            x = unit(np.cross(d, V(0, 1, 0)))
            nrm = np.cross(x, d)
            if nrm[1] < 0:
                x = -x
            N0 = plane(c, x, d)
            N = lambda u, v, off=0.0, N0=N0, L=L: N0(u, v, off) + V(0, -0.22 * (v / L) ** 2, 0)
            q = leaf(w, L)
            p.add(sheet(q, N, t=0.06, b=0.026, back=True, puff=0.05, cu=[0.0], cv=[L * 0.5]), "armor" if lay == 0 else "metal", flat=0.88)
            p.add(line([(0, 0.05), (0, L * 0.90)], N, w=0.02, t=0.03, off=0.095, taper=[1, 0.6, 0.2], step=0.3), "glow" if lay else "main", flat=0.9)


@s_("starfall_back", "torso")
def _(p):
    """a star that has just landed on the shoulder, its long tails still in the air"""
    c = V(-0.92, 1.12, 0.86)
    N = plane(c, (1, 0, 0), (0, 1, 0))
    M = plane(c + V(0, 0, 0.02), (-1, 0, 0), (0, 1, 0))
    q = [(0.62 * f * math.sin(a), 0.62 * f * math.cos(a)) for i, a in enumerate(np.linspace(0, 2 * math.pi, 16, endpoint=False)) for f in [1.0 if i % 4 == 0 else 0.62 if i % 2 == 0 else 0.30]]
    for S in (N, M):
        p.add(sheet(q, S, t=0.10, b=0.07), "metal", flat=0.95)
    p.add(gem(tuple(c + V(0, 0, -0.10)), 0.17, 0.17, 0.10, 8), "glow")
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.10, 8).rot("y", 180).move(*(c + V(0, 0, 0.12))), "glow")
    for i, (deg, L, bend, w, slot) in enumerate(((12, 1.75, 0.55, 0.22, "metal"), (30, 2.25, 0.45, 0.26, "trim"), (48, 2.55, 0.30, 0.28, "metal"), (66, 2.20, 0.12, 0.24, "trim"), (84, 1.65, 0.0, 0.20, "metal"))):
        a = math.radians(deg)
        d = V(math.sin(a), math.cos(a), 0.05)
        o = V(math.cos(a), -math.sin(a), 0)
        P = [c + d * 0.25 + V(0, 0, 0.05), c + d * L * 0.5 + o * -bend * 0.5 + V(0, 0, 0.16 + 0.03 * i), c + d * L + o * -bend * 0.1 + V(0, 0, 0.12)]
        p.add(lock(curve(P, 4), w, 0.07, out=(0, 0, 1), root=0.8, peak=0.25, point=0.5), slot, flat=0.94)
        e = V(*P[-1])
        p.add(sheet(at(star4(0.11, 0.18, 0.3), deg=-deg), plane(e, (1, 0, 0), (0, 1, 0)), t=0.04, b=0.02, back=True), "glow")
    p.add(tube([(-0.62, 0.80, 0.56), tuple(c)], 0.09, 6), "leather")


@s_("dragon_sh", "arm")
def _(p):
    """a young dragon's head on the shoulder, its horns swept back"""
    q = lambda m: m.move(0.06, 1.10, 0)
    p.add(q(boxy(0.30, -0.42, 0.50, 0.46, 0.18, 0.09, rows=[(0.5, 0.06, 0.06)])), "armor", flat=0.84)
    p.add(q(loft([Row(0.24, 0.12, 0.20, 0.06, 0.44), Row(0.14, 0.38, 0.26, 0.08, 0.64), Row(-0.02, 0.50, 0.25, 0.08, 0.74), Row(-0.10, 0.48, 0.22, 0.07, 0.74)])), "armor", flat=0.95)
    p.add(q(loft([Row(-0.17, 0.42, 0.20, 0.06, 0.66), Row(-0.31, 0.34, 0.16, 0.06, 0.58)])), "armor", flat=0.80)
    p.add(q(box(0.66, -0.135, 0, 0.62, 0.07, 0.30, 0.01)), "dark")
    for z in (-1, 1):
        P = curve([(0.02, 0.24, z * 0.26), (-0.16, 0.62, z * 0.46), (-0.20, 0.98, z * 0.74), (0.02, 1.26, z * 0.90)], 3)
        p.add(q(tube(P, 0.115, 7, radii=[1.15, 1, 0.65, 0.05])), "bone", flat=0.9)
        p.add(q(tube(curve([(0.10, 0.0, z * 0.46), (-0.02, 0.10, z * 0.76), (0.06, 0.32, z * 0.94)], 3), 0.075, 6, radii=[1, 0.7, 0.05])), "bone", flat=0.9)
        p.add(q(sheet([(0.22, 0.14), (0.54, 0.04), (0.50, 0.18), (0.26, 0.28)], plane((0, 0, z * 0.33), (1, 0, 0), (0, 1, 0)), t=0.12, b=0.03, back=True)), "metal", flat=0.92)
        p.add(q(gem((0, 0, 0), 0.085, 0.05, 0.05, 6, turn=0).rot("y", -90 - z * 24).move(0.52, 0.09, z * 0.30)), "glow")
        p.add(q(gem((0, 0, 0), 0.035, 0.03, 0.03, 6).rot("y", -90).move(1.235, 0.06, z * 0.10)), "dark")
        for x in (0.62, 0.82, 1.02):
            p.add(q(lock([(x, -0.07, z * 0.20), (x, -0.14, z * 0.205), (x - 0.01, -0.21, z * 0.20)], 0.075, 0.05, out=(0, 0, z), root=1, peak=0.05)), "bone")
    lames(p, BIG, [(0.62, 0.18, 0.02, 0.0)], 1.4, "armor", "trim", 0.055)


@s_("dragon_sh2", "arm")
def _(p):
    """the other shoulder: rows of the beast's own scales, a ridge of them down the middle"""
    p.add(dome_cap(BIG, 1.18, 0.14, 0.05), "armor", flat=0.88)
    S = BIG.at("r")
    for k in range(4):
        y = 1.20 - 0.28 * k
        n = 5 - (k % 2)
        for i in range(n):
            u = (i - (n - 1) / 2) * 0.46
            q = [(u - 0.22, y), (u + 0.22, y), (u + 0.24, y - 0.22), (u, y - 0.48), (u - 0.24, y - 0.22)]
            p.add(sheet([(max(-1.5, min(1.5, a)), b) for a, b in q], S, t=0.06, b=0.03, off=0.022 * (3 - k) + 0.008 * (i % 2), cu=CU, puff=0.02), "armor" if (i + k) % 2 else "trim", flat=0.88)
    for y, x, L in ((1.22, 0.30, 0.34), (1.0, 0.70, 0.36), (0.66, 0.84, 0.30), (0.34, 0.84, 0.24)):
        p.add(lock([(x - 0.06, y, 0), (x + L * 0.5, y + L * 0.45, 0), (x + L * 0.6, y + L * 1.05, 0.02)], 0.20, 0.12, out=(0, 0, 1), root=1, peak=0.05), "bone", flat=0.9)


@s_("dragon_back", "torso")
def _(p):
    """a dragon's wing worn for a cape, and its spine to the ground"""
    joint = V(-0.55, 1.42, 0.86)
    tip = [V(-1.75, 1.30, 1.00), V(-2.05, 0.10, 1.05), V(-1.55, -1.10, 1.08), V(-0.80, -1.75, 1.04), V(0.10, -1.70, 0.96)]
    o = V(-0.05, 0.50, 0.66)
    p.add(tube(curve([o, joint], 2), 0.13, 7, radii=[1.1, 0.95]), "armor", flat=0.92)
    p.add(lock([joint, joint + V(-0.05, 0.22, 0.02), joint + V(0.02, 0.52, 0.0)], 0.17, 0.12, out=(0, 0, 1), root=1, peak=0.05), "bone")
    for i, e in enumerate(tip):
        m = (joint + e) / 2 + V(-0.10 + 0.03 * i, 0.10, 0.12)
        p.add(tube(curve([joint, m, e], 3), 0.07, 6, radii=[1.1, 0.8, 0.5, 0.12]), "armor", flat=0.95)
    P = tip + [o + V(0.10, -0.2, 0)]
    for a, b in zip(P, P[1:]):
        S = free(lambda u, v, a=a, b=b: (joint * (1 - v) + a * v) * (1 - u) + (joint * (1 - v) + b * v) * u + V(0, 0, 0.12 * math.sin(math.pi * u) * v))
        p.add(sheet([(0, 0.10), (0, 0.98), (0.25, 0.86), (0.5, 0.80), (0.75, 0.86), (1, 0.98), (1, 0.10)], S, t=0.03, b=0.01, cu=[0.5], cv=[0.5], back=True), "second", flat=0.84)
    for k in range(9):
        y = 0.80 - 0.30 * k
        z = 0.66 + 0.10 * min(k, 5)
        s = 1 - 0.07 * k
        p.add(boxy(y + 0.15, y - 0.13, 0.19 * s, 0.13 * s, 0.05, 0.03).move(0.32, 0, z + 0.05), "bone", flat=0.9)
        p.add(lock([(0.32, y + 0.05, z + 0.12), (0.32, y - 0.02, z + 0.12 + 0.22 * s), (0.32, y - 0.20, z + 0.12 + 0.34 * s)], 0.13 * s, 0.10, out=(0, 1, 0), root=1, peak=0.05), "bone", flat=0.95)


@s_("falcon_sh", "arm")
def _(p):
    """a falcon's head in steel, its beak over the arm"""
    p.add(loft([Row(1.56, 0.20, 0.20, 0.14, 0.04), Row(1.44, 0.46, 0.44, 0.22, 0.08), Row(1.14, 0.64, 0.60, 0.26, 0.12), Row(0.80, 0.70, 0.64, 0.26, 0.10), Row(0.60, 0.68, 0.62, 0.24, 0.08)], bottom=False, hem=(0.05, 0.15)), "armor", flat=0.92)
    P = [(0.54, 1.30, 0), (0.98, 1.22, 0), (1.18, 0.96, 0), (1.10, 0.62, 0)]
    p.add(lock(curve(P, 3), 0.50, 0.26, out=(0.6, 0.8, 0), root=0.9, peak=0.1, point=0.7), "metal", flat=0.95)
    for z in (-1, 1):
        N = plane((0, 0, z * 0.52), (1, 0, 0), (0, 1, 0))
        p.add(sheet([(0.10, 1.20), (0.62, 1.12), (0.80, 1.20), (0.40, 1.34), (0.06, 1.36)], N, t=0.14, b=0.03, back=True), "trim", flat=0.95)
        p.add(gem((0, 0, 0), 0.09, 0.06, 0.05, 6, turn=0).rot("y", -90 - z * 62).move(0.52, 1.10, z * 0.60), "glow")
        for k in range(3):
            c = V(0.02 - 0.10 * k, 0.98 - 0.16 * k, z * (0.60 + 0.02 * k))
            feather(p, c, (-0.10, -1, 0.05 * z), (0, 0, z), 0.62, 0.17, "armor" if k % 2 else "main", 0.045)
    for i in range(4):
        feather(p, (0.74, 0.78, -0.36 + 0.24 * i), (0.12, -1, 0), (1, 0, 0), 0.66 - 0.05 * abs(i - 1.5), 0.16, "main" if i % 2 else "armor", 0.05, "trim")


@s_("falcon_back", "torso")
def _(p):
    """steel pinions folded down the back, long as a coat"""
    p.add(boxy(0.86, 0.10, 0.34, 0.15, 0.06, 0.05).move(0, 0, 0.74), "armor", flat=0.86)
    p.add(line([(0, 0.20), (0, 0.76)], plane((0, 0, 0.90), (1, 0, 0), (0, 1, 0)), w=0.035, t=0.03, step=None), "glow")
    for s in (-1, 1):
        j = V(s * 1.02, 1.36, 0.92)
        p.add(tube(curve([(s * 0.22, 0.62, 0.78), (s * 0.70, 1.20, 0.90), tuple(j), (s * 1.34, 0.92, 0.94)], 3), 0.13, 6, radii=[1, 1, 1.15, 0.5]), "armor", flat=0.92)
        for i in range(6):
            t = i / 5
            c = V(s * lerp(1.28, 0.36, t), lerp(1.12, 0.82, t), 0.86 + 0.035 * i)
            d = V(s * lerp(0.30, -0.02, t), -1, 0.10)
            feather(p, c, d, (0, 0, 1), lerp(1.75, 2.75, t ** 0.8), 0.20, "armor" if i % 2 else "main", 0.05, "trim", tip=0.86)
        for i in range(4):
            t = i / 3
            c = V(s * lerp(1.26, 0.46, t), lerp(1.24, 1.02, t), 1.06 + 0.02 * i)
            feather(p, c, V(s * lerp(0.30, 0.0, t), -1, 0.06), (0, 0, 1), lerp(0.75, 1.10, t), 0.19, "metal", 0.045)


# ══ HEALER ════════════════════════════════════════════════════════════════════
@s_("dawn_sh", "arm")
def _(p):
    """a shell of white and gold, ribbed like the first light"""
    lames(p, BIG, [(0.52, 0.12, 0.0, 0.0)], 1.4, "white", "metal", 0.055)
    for lay, (o, R, slot, z) in enumerate((((0.10, 1.30), 0.98, "white", 0.0), ((0.10, 1.30), 0.62, "metal", 0.07))):
        n = 7 if lay == 0 else 5
        for i in range(n):
            a0, a1 = [math.radians(lerp(-86, 86, (i + k) / n)) for k in (0.0, 1.0)]
            am = (a0 + a1) / 2

            def S(u, v, off=0.0, a0=a0, a1=a1):
                a = lerp(a0, a1, u)
                r = R * v
                y = o[1] + 0.10 - 0.72 * (max(0.0, v) ** 1.9) * R + z
                n_ = V(math.cos(a) * 0.55, 0.8, -math.sin(a) * 0.55)
                return V(o[0] - 0.20 + math.cos(a) * r * 0.98, y, -math.sin(a) * r * 0.84) + n_ * (off + 0.05 * math.sin(math.pi * u) * v)
            q = [(0.0, 0.14), (1.0, 0.14), (1.0, 0.92), (0.75, 0.99), (0.5, 1.03), (0.25, 0.99), (0.0, 0.92)]
            p.add(sheet(q, S, t=0.06, b=0.022, cu=[0.5], cv=[0.4, 0.7], back=True), slot, flat=0.95 if i % 2 else 0.86)
    p.add(gem((0, 0, 0), 0.12, 0.12, 0.10, 8).rot("x", 90).move(-0.02, 1.50, 0), "glow")


@s_("dawn_back", "torso")
def _(p):
    """the sun half risen over the shoulders"""
    c = V(0, 0.92, 0.98)
    N = plane(c, (1, 0, 0), (0, 1, 0))
    B = plane(c + V(0, 0, 0.0), (-1, 0, 0), (0, 1, 0))
    arc = lambda r, a0=-94, a1=94, n=15: [(r * math.sin(math.radians(a)), r * math.cos(math.radians(a))) for a in np.linspace(a0, a1, n)]
    ring = arc(1.30) + arc(1.08)[::-1]
    p.add(sheet(ring, N, t=0.07, b=0.025, back=True), "metal", flat=0.92)
    p.add(sheet(arc(1.02) + arc(0.95)[::-1], N, t=0.05, b=0.015, back=True), "glow")
    for i in range(13):
        a = math.radians(-90 + 15 * i)
        d = V(math.sin(a), math.cos(a))
        o = V(d[1], -d[0])
        L = (1.05, 0.52, 0.74, 0.52)[i % 4] if i % 4 else 1.05
        w = 0.15 if i % 2 == 0 else 0.10
        q = [tuple(d * 1.24 - o * w), tuple(d * (1.24 + L * 0.35) - o * w * 0.8), tuple(d * (1.24 + L)), tuple(d * (1.24 + L * 0.35) + o * w * 0.8), tuple(d * 1.24 + o * w)]
        p.add(sheet(q, N, t=0.06, b=0.03, back=True), "metal" if i % 2 == 0 else "glow", flat=0.94)
    p.add(boxy(0.99, 0.85, 1.48, 0.09, 0.05, 0.03).move(0, 0, 0.98), "metal", flat=0.92)
    for k, (w, y) in enumerate(((1.24, 0.74), (0.92, 0.62))):
        p.add(boxy(y + 0.04, y - 0.035, w, 0.07, 0.03, 0.02).move(0, 0, 0.98), "white", flat=0.95)
    for s in (-1, 1):
        p.add(tube([(s * 0.50, 0.50, 0.56), (s * 0.56, 0.86, 0.96)], 0.07, 6), "metal")


@s_("life_sh", "arm")
def _(p):
    """a clean rounded shell, a seam of light, a cross"""
    p.add(loft([Row(1.40, 0.30, 0.30, 0.2, 0.0), Row(1.32, 0.52, 0.50, 0.26, 0.02, kind="e"), Row(1.02, 0.72, 0.68, 0.30, 0.08), Row(0.62, 0.76, 0.71, 0.30, 0.10), Row(0.46, 0.72, 0.68, 0.28, 0.08, kind="e")], bottom=False, hem=(0.06, 0.15)), "white", flat=0.95)
    p.add(loft([Row(0.44, 0.66, 0.63, 0.24, 0.05), Row(0.40, 0.70, 0.66, 0.24, 0.05, kind="e"), Row(0.12, 0.68, 0.64, 0.22, 0.04), Row(0.09, 0.64, 0.60, 0.22, 0.04, kind="e")], top=False, bottom=False), "armor", flat=0.88)
    p.add(loft([Row(0.60, 0.755, 0.705, 0.3, 0.10), Row(0.60, 0.785, 0.735, 0.3, 0.10, kind="e"), Row(0.54, 0.785, 0.735, 0.3, 0.10), Row(0.54, 0.74, 0.69, 0.3, 0.10, kind="e")], top=False, bottom=False), "glow")
    N = plane((0.80, 0.96, 0), (0, 0, -1), unit(V(-0.16, 1, 0)))
    c = [(-0.08, 0.26), (0.08, 0.26), (0.08, 0.08), (0.26, 0.08), (0.26, -0.08), (0.08, -0.08), (0.08, -0.26), (-0.08, -0.26), (-0.08, -0.08), (-0.26, -0.08), (-0.26, 0.08), (-0.08, 0.08)]
    p.add(sheet(c, N, t=0.05, b=0.02), "trim", flat=0.98)


@s_("life_back", "torso")
def _(p):
    """two spirals of living light standing out of a white pack"""
    p.add(boxy(0.86, -0.50, 0.56, 0.22, 0.12, 0.07).move(0, 0, 0.80), "white", flat=0.92)
    p.add(boxy(0.56, -0.30, 0.34, 0.06, 0.08, 0.04).move(0, 0, 1.04), "armor", flat=0.9)
    p.add(gem((0, 0, 0), 0.17, 0.21, 0.08, 8).rot("y", 180).move(0, 0.16, 1.09), "glow")
    for s in (-1, 1):
        o, d = V(s * 0.42, 0.72, 0.84), unit(V(s * 0.62, 1, 0.05))
        x = unit(np.cross(d, V(0, 0, 1)))
        z = np.cross(d, x)
        L, R = 1.95, 0.24
        at_ = lambda t, ph: o + d * L * t + (x * math.cos(t * 9.5 + ph) + z * math.sin(t * 9.5 + ph)) * R * (1 - 0.35 * t)
        for ph, slot in ((0, "glow"), (math.pi, "trim")):
            p.add(tube([at_(t, ph) for t in np.linspace(0, 1, 20)], 0.055, 5, radii=[1, 1, 0.9, 0.5]), slot, flat=0.95)
        for t in np.linspace(0.06, 0.92, 9):
            p.add(tube([at_(t, 0), at_(t, math.pi)], 0.028, 4), "white")
        p.add(tube([o - d * 0.12, o + d * 0.06], 0.30, 8), "armor", flat=0.9)


@s_("lotus_sh", "arm")
def _(p):
    """a lotus open round the shoulder, its petals cupped upward"""
    p.add(band(0.70, 0.44, 0.5, 0.5, 0.13, b=0.05), "metal", flat=0.92)
    p.add(dome_cap(ROUND, 1.02, 0.16, 0.0), "main", flat=0.9)
    for lay, (n, L, w, lean, slot) in enumerate(((5, 0.80, 0.36, 0.62, "mint"), (6, 0.98, 0.36, 0.30, "white"))):
        for i in range(n):
            a = math.radians(lerp(-105, 105, i / (n - 1)))
            o = V(math.cos(a), 0, -math.sin(a))
            c = V(0.04, 0.58, 0) + o * 0.58
            x = unit(np.cross(V(0, 1, 0), o))

            def S(u, v, off=0.0, c=c, o=o, x=x, L=L, lean=lean):
                k = v / L
                return c + x * u + V(0, 1, 0) * (v * 0.86) + o * (lean * (k - 0.75 * k * k * k) + 0.30 * (u / 0.36) ** 2 * -0.5 + off)
            q = [(-w * 0.45, 0), (w * 0.45, 0), (w, L * 0.42), (w * 0.72, L * 0.74), (0, L), (-w * 0.72, L * 0.74), (-w, L * 0.42)]
            p.add(sheet(q, S, t=0.05, b=0.02, cu=[-w * 0.5, 0.0, w * 0.5], cv=[L * 0.35, L * 0.7], back=True), slot, flat=0.95)


@s_("lotus_back", "torso")
def _(p):
    """a lotus opening behind: two rings of great petals"""
    o = V(0, 0.10, 0.80)
    for lay, (A, L, w, slot, z, bow) in enumerate((((-96, -64, -32, 0, 32, 64, 96), 2.05, 0.46, "mint", 0.16, 0.22), ((-80, -48, -16, 16, 48, 80), 1.62, 0.42, "white", 0.02, 0.14))):
        for deg in A:
            a = math.radians(deg)
            d = V(math.sin(a), math.cos(a), 0)
            x = V(math.cos(a), -math.sin(a), 0)
            L_ = L * (1 - 0.12 * abs(deg) / 96)

            def S(u, v, off=0.0, d=d, x=x, L_=L_, z=z, bow=bow):
                k = v / L_
                return o + d * v + x * u + V(0, 0, z + bow * math.sin(math.pi * k) - 0.35 * (abs(u) / 0.45) ** 2 * 0.5 * math.sin(math.pi * min(1, k + 0.1)) - off)
            q = [(-w * 0.3, 0.2), (w * 0.3, 0.2), (w * 0.92, L_ * 0.48), (w * 0.80, L_ * 0.70), (0, L_), (-w * 0.80, L_ * 0.70), (-w * 0.92, L_ * 0.48)]
            p.add(sheet(q, S, t=0.05, b=0.02, cu=[-w * 0.5, 0.0, w * 0.5], cv=[L_ * 0.35, L_ * 0.65], back=True), slot, flat=0.94)
            p.add(line([(0, L_ * 0.35), (0, L_ * 0.93)], S, w=0.018, t=0.02, off=0.05, step=0.35, taper=[0.6, 1, 0.3]), "metal")
    p.add(disc(o + V(0, 0, 0.36), (0, 0, 1), 0.36, 0.12, 12, 0.05), "metal")
    p.add(gem((0, 0, 0), 0.17, 0.17, 0.10, 8).rot("y", 180).move(*(o + V(0, 0, 0.50))), "glow")

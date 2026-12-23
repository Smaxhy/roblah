"""
THE ARMOURS THE GEAR PAGE EQUIPS (Games/BitLeveling/Gear.luau): each shows on the body, over the
look's own clothes, with a shape of its own.
"""
from parts import *
from piece import piece
from p_armor import CH, BK, CV, plates, FRONT_CUT, BACK_CUT, lames, BIG, ROUND, CU
from p_sable_tor import cells


def g_(name, limb, **kw):
    kw.setdefault("group", "g_" + name)
    return piece("g_" + name, limb, **kw)


def tuft_ring(p, centres, slot="main", w=0.34, h=0.12, L=0.30, seed=1, flat=0.88):
    """tufts of fur: (centre, outward) pairs"""
    rng = np.random.RandomState(seed)
    for c, o in centres:
        c, o = V(*c), unit(V(*o))
        d = V(0, -1, 0) if abs(o[1]) < 0.7 else V(0, 0, 1)
        p.add(lock(curve([c - o * 0.06 - d * L * 0.4, c + o * 0.10 - d * L * 0.1, c + o * 0.10 + d * L * 0.4, c + o * 0.02 + d * L + V(rng.uniform(-0.06, 0.06), 0, 0)], 2), w, h, out=lambda q, o=o: o, root=0.7, peak=0.4), slot, flat=flat)


# ── Ice Bear Hide Coat: the bear's head on one shoulder, its hide hanging ─────
@g_("bear_coat", "torso")
def _(p):
    L = limb_rows("torso", 0.07)
    p.add(jacket(L, [(0.24, 1.0), (0.26, 0.2), (0.34, -1.0)], t=0.08), "main", flat=0.86)
    p.add(yoke(w=1.12, d=0.63, y=0.985, t=0.07, front=0.24), "main", flat=0.9)
    F = L.at("f")
    C = [(F(s * 0.32, y, 0.09), (s * 0.4, 0, -1)) for y in np.arange(0.85, -1.0, -0.24) for s in (-1, 1)]
    tuft_ring(p, C, "fur", 0.26, 0.10, 0.22, 3)
    C = [((math.sin(a) * 0.86, 1.06, -math.cos(a) * 0.62), (math.sin(a), 0.5, -math.cos(a))) for a in np.radians(np.arange(30, 331, 20))]
    tuft_ring(p, C, "fur", 0.40, 0.16, 0.34, 4)
    for y in (0.45, 0.0, -0.42):
        p.add(line([(-0.34, y), (0.34, y)], limb_rows("torso", 0.14).at("f"), w=0.04, t=0.03), "leather")
        p.add(on(L, lock([(-0.10, 0, -0.10), (0, 0.02, -0.13), (0.14, -0.02, -0.09)], 0.09, 0.05, out=(0, 0, -1), root=0.6, peak=0.4), "f", 0, y), "bone")


@g_("bear_head", "arm")
def _(p):
    """the bear's skull and hide over one shoulder"""
    p.add(boxy(1.42, 0.84, 0.62, 0.62, 0.22, 0.12, rows=[(0.5, 0.04, 0.04)]), "main", flat=0.86)
    # its muzzle out to the side, brow, ears, teeth
    p.add(boxy(1.24, 0.92, 0.26, 0.24, 0.10, 0.06).move(0.72), "main", flat=0.96)
    p.add(boxy(1.20, 1.08, 0.08, 0.10, 0.05, 0.03).move(0.99), "dark")
    for z in (-1, 1):
        p.add(boxy(1.62, 1.34, 0.13, 0.12, 0.07, 0.05).move(0.0, 0, z * 0.42), "main", flat=0.95)
        p.add(gem((0, 0, 0), 0.07, 0.05, 0.04, 6).rot("y", 90).move(0.64, 1.26, z * 0.27).scale(1, 1, 1), "glow")
        for k in range(3):
            p.add(lock([(0.60 + 0.14 * k, 0.94, z * 0.20), (0.62 + 0.14 * k, 0.86, z * 0.21), (0.62 + 0.14 * k, 0.74 + 0.03 * k, z * 0.19)], 0.09, 0.04, out=(0, 0, z), root=1, peak=0.05), "bone")
    C = [((o[0] * 0.63, 0.90, o[1] * 0.63), (o[0], 0, o[1])) for o in [(math.sin(a), -math.cos(a)) for a in np.radians(np.arange(0, 360, 26))] if o[0] < 0.75]
    tuft_ring(p, C, "main", 0.34, 0.12, 0.36, 7)


@g_("bear_sleeve", "arm")
def _(p):
    p.add(sleeve(-0.60, 0.08, rows=[(0.3, 0.02), (0.0, 0.03)]), "main", flat=0.84)
    C = [((o[0] * 0.60 / max(abs(o[0]), abs(o[1])), -0.42, o[1] * 0.60 / max(abs(o[0]), abs(o[1]))), (o[0], 0, o[1])) for o in [(math.sin(a), -math.cos(a)) for a in np.radians(np.arange(0, 360, 26))]]
    tuft_ring(p, C, "fur", 0.32, 0.11, 0.28, 8)


@g_("bear_skirt", "leg")
def _(p):
    SK = Skirt([(1.5, 1.10, 0.64), (1.05, 1.10, 0.65), (0.2, 1.24, 0.80)])
    poly = SK.poly([(0.30, 1.06), (0.42, 0.40)], [(0.28, 0.32), (0.5, 0.24), (0.76, 0.28)], [(0.02, 1.06), (0.05, 0.30)])
    p.add(sheet(poly, SK.S, t=0.07, b=0.02, cu=SK.cut(0.7), cv=2, back=True), "main", flat=0.84)
    C = []
    for t in np.linspace(0.27, 0.96, 9):
        q = SK.S(*SK.k(t, 0.36), 0.07)
        C.append((q, (q[0] + 0.5, 0, q[2])))
    tuft_ring(p, C, "fur", 0.32, 0.11, 0.28, 9)


# ── Golem-Plate: rough slabs of living stone, light in the seams ──────────────
@g_("golem_chest", "torso")
def _(p):
    rng = np.random.RandomState(5)
    for a, L in (("f", CH), ("b", BK)):
        S = L.at(a)
        cu = sorted([c for c in S.corners(0.4) if abs(c) < 1.05] + [0.0])
        p.add(sheet([(-1.04, 0.98), (1.04, 0.98), (1.04, -0.50), (-1.04, -0.50)], S, t=0.03, b=0.01, cu=cu, cv=CV), "glow", flat=0.8)
        seeds = [(-0.78, 0.72), (-0.30, 0.76), (0.22, 0.70), (0.76, 0.74), (-0.82, 0.20), (-0.36, 0.26), (0.10, 0.18), (0.56, 0.26), (0.90, 0.10), (-0.60, -0.26), (-0.05, -0.28), (0.52, -0.26)]
        for q in cells([(-1.06, -0.52), (1.06, 1.0)], seeds):
            q = inset(ccw(q), 0.026)
            if len(q) > 2 and area(q) > 0.02:
                p.add(sheet(q, S, t=0.11 + rng.uniform(0, 0.07), b=0.045, cu=cu, cv=CV, puff=0.02), "main", flat=rng.choice([0.80, 0.90, 1.0]))
    p.add(loft([Row(1.10, 0.82, 0.40, 0.12), Row(1.03, 1.08, 0.64, 0.14, kind="e"), Row(0.92, 1.10, 0.66, 0.14)], bottom=False), "main", flat=0.9)


@g_("golem_shoulder", "arm")
def _(p):
    rng = np.random.RandomState(8)
    for (x, y, z, sx, sy, sz, r) in ((0.05, 1.10, 0.0, 1.30, 0.52, 1.28, 6), (0.34, 1.42, -0.18, 0.66, 0.44, 0.62, -12), (-0.14, 1.40, 0.28, 0.56, 0.36, 0.54, 14), (0.30, 0.66, 0.0, 1.0, 0.40, 1.16, -4)):
        p.add(box(0, 0, 0, sx, sy, sz, 0.10).rot("z", r).rot("y", rng.uniform(-10, 10)).move(x, y, z), "main", flat=rng.choice([0.84, 0.95]))
    p.add(box(0.12, 0.86, 0, 1.20, 0.07, 1.18, 0.02), "glow")
    for z in (-0.40, 0.40):
        p.add(lock([(0.46, 1.36, z), (0.62, 1.58, z), (0.70, 1.86, z * 0.9)], 0.26, 0.12, out=(1, 0, 0), root=1, peak=0.05, point=0.4), "main")


@g_("golem_fist", "arm")
def _(p):
    p.add(boxy(-0.12, -0.60, 0.64, 0.64, 0.12, 0.07), "main", flat=0.86)
    p.add(boxy(-0.64, -1.06, 0.66, 0.66, 0.13, 0.08), "main", flat=0.94)
    p.add(box(0, -0.62, 0, 1.20, 0.06, 1.20, 0.02), "glow")
    for z in (-0.36, 0.0, 0.36):
        p.add(box(0.66, -0.86, z, 0.14, 0.26, 0.28, 0.045), "main", flat=1.0)


@g_("golem_leg", "leg")
def _(p):
    p.add(boxy(0.16, -0.34, 0.60, 0.61, 0.12, 0.07).move(0, 0, -0.03), "main", flat=0.86)
    p.add(box(0, -0.37, 0, 1.14, 0.06, 1.16, 0.02), "glow")
    p.add(boxy(-0.40, -0.80, 0.58, 0.60, 0.12, 0.06).move(0, 0, -0.02), "main", flat=0.93)
    p.add(box(0, 0.02, -0.63, 0.56, 0.40, 0.22, 0.07).rot("z", 5), "main", flat=1.0)


# ── Good Winter Jacket ────────────────────────────────────────────────────────
@g_("winter", "torso")
def _(p):
    R = [Row(1.04, 0.92, 0.46, 0.18), Row(0.98, 1.08, 0.60, 0.2, kind="e")]
    for k in range(5):
        y = 0.86 - k * 0.36
        R += [Row(y + 0.04, 1.08, 0.60, 0.2, kind="e"), Row(y - 0.08, 1.15, 0.69, 0.22), Row(y - 0.22, 1.15, 0.69, 0.22), Row(y - 0.32, 1.08, 0.60, 0.2, kind="e")]
    p.add(loft(R), "main", flat=0.9)
    L = Limb([(1.0, 1.10, 0.62, 0.2), (0.8, 1.13, 0.67, 0.22), (-0.95, 1.13, 0.67, 0.22)])
    p.add(line([(0, 0.92), (0, -0.92)], L.at("f"), w=0.05, t=0.04), "trim")
    for s in (-1, 1):
        p.add(line([(s * 0.44, -0.22), (s * 0.74, -0.50)], L.at("f"), w=0.035, t=0.03, off=0.01), "trim")
    m, rim = stand_collar(0.26, 0.62, 0.70, gap=12, t=0.10, back=0.06)
    p.add(m, "main", flat=0.96)
    C = [((math.sin(a) * 0.76, 1.10 + 0.12 * (1 - math.cos(a)), -math.cos(a) * 0.62), (math.sin(a), 0.4, -math.cos(a))) for a in np.radians(np.arange(40, 321, 24))]
    tuft_ring(p, C, "fur", 0.34, 0.13, 0.24, 2)


# ── Reinforced Field Coat: plates sewn over a long coat ───────────────────────
@g_("field_plates", "torso")
def _(p):
    L = limb_rows("torso", 0.14)
    F, B = L.at("f"), L.at("b")
    for s in (-1, 1):
        for y, h in ((0.60, 0.36), (0.18, 0.36)):
            p.add(sheet([(s * 0.44, y + h / 2), (s * 0.90, y + h / 2), (s * 0.92, y - h / 2 + 0.06), (s * 0.80, y - h / 2), (s * 0.44, y - h / 2)], F, t=0.055, b=0.024), "metal", flat=0.88)
            for x in (0.50, 0.84):
                p.add(on(L, gem((0, 0, 0), 0.026, 0.026, 0.02, 6), "f", s * x, y + h * 0.34, 0.05), "trim")
    for k in range(4):
        y = 0.72 - k * 0.32
        p.add(sheet([(-0.34, y + 0.13), (0.34, y + 0.13), (0.38, y - 0.02), (0.0, y - 0.18), (-0.38, y - 0.02)], B, t=0.055, b=0.024, off=0.006 * (4 - k)), "metal", flat=0.88)
    for y in (-0.10, -0.62):
        p.add(band(y + 0.05, y - 0.05, 1.0, 0.5, 0.15), "leather", flat=0.9)
        p.add(on(L, buckle(0.2, 0.17, 0.05, 0.036), "f", 0.16, y, 0.02), "trim")


@g_("field_shoulder", "arm")
def _(p):
    L = limb_rows("arm", 0.09)
    for k in range(3):
        y = 0.94 - k * 0.26
        p.add(sheet([(-0.46, y), (0.46, y), (0.48, y - 0.22), (0.0, y - 0.31), (-0.48, y - 0.22)], L.at("r"), t=0.06, b=0.025, off=0.012 * (3 - k)), "metal", flat=0.88)


# ── Mana-Weave Robe: crystal thread, a floating yoke of shards ────────────────
@g_("weave_top", "torso")
def _(p):
    L = limb_rows("torso", 0.115)
    for a in "fb":
        S = L.at(a)
        for k in range(5):
            y = 0.70 - k * 0.32
            p.add(line([(-0.88, y + 0.10), (-0.44, y - 0.06), (0.0, y + 0.10), (0.44, y - 0.06), (0.88, y + 0.10)], S, w=0.012, t=0.014), "glow")
        for x, y in ((-0.44, 0.30), (0.44, 0.30), (0.0, 0.46), (0.0, -0.18)):
            p.add(on(L, gem((0, 0, 0), 0.055, 0.09, 0.045, turn=0), a, x, y, 0.005), "glow")
    for i, a in enumerate(np.linspace(38, 322, 11)):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        o = V(s * 1.10, 1.18 + 0.10 * (i % 2), -c * 0.86)
        p.add(gem((0, 0, 0), 0.08, 0.20 + 0.05 * (i % 2), 0.06, turn=0).add(gem((0, 0, 0), 0.08, 0.20 + 0.05 * (i % 2), 0.06, turn=0).rot("y", 180)).rot("y", -a).move(*o), "glow")


# ── Nightsilk Coat: a high webbed collar, spider legs over the shoulders ──────
@g_("night_collar", "torso")
def _(p):
    m, rim = stand_collar(0.46, 0.60, 1.06, gap=44, t=0.05, back=0.34, dip=0.16, dz=0.74, sq=2.2, nu=12)
    p.add(m, "main", flat=0.85)
    p.add(crest_line(rim, 0.028, 5), "trim")
    for q in range(1, 12, 2):
        a = V(*rim[q])
        b = a * V(0.60, 1, 0.60) + V(0, -0.44, 0)
        p.add(tube([a, (a + b) / 2 * V(1.03, 1, 1.03), b], 0.016, 4), "trim")
    L = limb_rows("torso", 0.12)
    B = L.at("b")
    for r in (0.18, 0.34, 0.50):
        p.add(line([(r * math.sin(t) * 1.25, 0.30 + r * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 8, endpoint=False)], B, w=0.010, t=0.012, closed=True, step=None), "trim")
    for t in np.linspace(0, 2 * math.pi, 8, endpoint=False):
        p.add(line([(0, 0.30), (0.62 * math.sin(t) * 1.25, 0.30 + 0.62 * math.cos(t))], B, w=0.010, t=0.012), "trim")
    p.add(on(L, gem((0, 0, 0), 0.09, 0.13, 0.07, turn=0), "f", 0, 0.78, 0.02), "glow")


@g_("night_legs", "torso")
def _(p):
    """four jointed blades arching from the back"""
    for s in (-1, 1):
        for (y, up, out, L) in ((0.70, 0.95, 0.90, 1.0), (0.30, 0.20, 1.20, 0.9)):
            a = V(s * 0.22, y, 0.62)
            b = V(s * (0.22 + out), y + up, 0.86)
            c = V(s * (0.30 + out * 1.30), y + up * 0.35 - 0.12, 0.20)
            p.add(tube(curve([a, (a + b) / 2 + V(0, 0.10, 0.06), b], 3), 0.075, 5, radii=[1, 0.7, 0.8]), "main", flat=0.9)
            p.add(lock(curve([b, (b + c) / 2 + V(s * 0.12, 0.10, 0), c], 3), 0.17, 0.07, out=(s, 0.2, 0), root=0.8, peak=0.15, point=0.5), "trim")
            p.add(gem((0, 0, 0), 0.08, 0.08, 0.06, 6).move(*(b + V(0, 0, -0.02))), "glow")


# ── Wyvern-Scale Mail: overlapping scales, a crest of spines ──────────────────
@g_("wyvern_spines", "torso")
def _(p):
    B = limb_rows("torso", 0.10).at("b")
    for k in range(6):
        y = 0.92 - k * 0.30
        o = B(0, y, 0.0)
        p.add(lock(curve([o, o + V(0, 0.12, 0.16), o + V(0, 0.16 + 0.04 * (k < 3), 0.38 - 0.03 * k)], 3), 0.26, 0.05, out=(1, 0, 0), root=1, peak=0.05, point=0.5), "trim", flat=0.95)
    for s in (-1, 1):
        for k in range(4):
            a = math.radians(60 + k * 34)
            c = V(s * math.sin(a) * 0.72, 1.05, -math.cos(a) * 0.60)
            d = unit(V(s * math.sin(a), 0.75, -math.cos(a) * 0.9))
            p.add(sheet([(-0.17, 0), (0.17, 0), (0.12, 0.30), (0, 0.46), (-0.12, 0.30)], plane(c, unit(np.cross(d, V(0, 1, 0)) * -1), d), t=0.04, b=0.015, back=True), "main", flat=0.9)


@g_("wyvern_shoulder", "arm")
def _(p):
    S = BIG.at("r")
    for k in range(5):
        y = 1.18 - k * 0.22
        n = 5 - (k % 2)
        for i in range(n):
            u = (i - (n - 1) / 2) * 0.52
            p.add(sheet([(u - 0.27, y), (u - 0.25, y - 0.18), (u, y - 0.36), (u + 0.25, y - 0.18), (u + 0.27, y)], S, t=0.05, b=0.03, off=0.01 * (5 - k), cu=CU, cv=[1.12]), "main", flat=[0.84, 0.96][(i + k) % 2])
    p.add(dome_cap(BIG, 1.22, 0.10, 0.08), "main", flat=0.9)
    for z in (-0.30, 0.0, 0.30):
        p.add(lock(curve([(0.30, 1.22, z), (0.50, 1.46, z * 1.1), (0.46, 1.80, z * 1.1), (0.28, 2.02, z)], 3), 0.20, 0.08, out=(1, 0.3, 0), root=0.9, peak=0.15, point=0.6), "trim")


# ── Wyrmbone Plate: a rib cage, a great jaw on the shoulders ──────────────────
@g_("bone_ribs", "torso")
def _(p):
    p.add(shirt(0.05, rows=[(0.0, 0.0)]), "dark", flat=0.7)
    for k in range(5):
        y = 0.72 - k * 0.26
        w = [1.0, 1.02, 0.98, 0.88, 0.74][k]
        for s in (-1, 1):
            P = [(s * 0.07, y + 0.02, -0.70), (s * 0.44 * w, y + 0.12, -0.74), (s * 0.90 * w, y + 0.10, -0.60), (s * 1.12 * w, y + 0.06, -0.10), (s * 1.10 * w, y + 0.02, 0.34), (s * 0.70 * w, y, 0.66), (s * 0.12, y + 0.02, 0.70)]
            p.add(tube(curve(P, 3), 0.095 - 0.006 * k, 6, radii=[0.7, 1.1, 1.05, 1, 1, 0.9, 0.7], flat=0.75), "main", flat=0.9)
    p.add(sheet([(0, -0.52), (0.13, -0.22), (0.17, 0.56), (0.10, 0.92), (-0.10, 0.92), (-0.17, 0.56), (-0.13, -0.22)], FRONT(-0.68), t=0.13, b=0.05), "main", flat=0.96)
    for k in range(6):
        p.add(box(0, 0.86 - k * 0.28, 0.72, 0.24, 0.22, 0.20, 0.05), "main", flat=0.95)
        p.add(lock([(0, 0.88 - k * 0.28, 0.78), (0, 0.94 - k * 0.28, 0.96), (0, 0.92 - k * 0.28, 1.12)], 0.12, 0.05, out=(0, 1, 0), root=1, peak=0.05), "main")
    p.add(gem((0, 0.42, -0.79), 0.12, 0.17, 0.08, turn=0), "glow")


@g_("bone_jaw", "arm")
def _(p):
    """a dragon's jaw for a shoulder: teeth down, horns up"""
    p.add(boxy(1.40, 0.92, 0.66, 0.66, 0.22, 0.12, rows=[(0.45, 0.06, 0.05)]), "main", flat=0.9)
    p.add(boxy(1.10, 0.84, 0.18, 0.60, 0.08, 0.05).move(0.66), "main", flat=0.98)
    for z in np.linspace(-0.50, 0.50, 5):
        p.add(lock([(0.74, 0.88, z), (0.79, 0.74, z), (0.74, 0.50 + 0.10 * abs(z), z)], 0.17, 0.07, out=(1, 0, 0), root=1, peak=0.05, point=0.6), "main", flat=1.0)
    for z in (-1, 1):
        P = curve([(0.10, 1.32, z * 0.40), (0.36, 1.60, z * 0.52), (0.40, 1.98, z * 0.50), (0.10, 2.30, z * 0.38)], 4)
        p.add(tube(P, 0.13, 7, radii=[1, 0.9, 0.62, 0.05]), "main", flat=0.9)
        p.add(gem((0, 0, 0), 0.10, 0.08, 0.05, 6).rot("y", 90).move(0.72, 1.20, z * 0.30), "glow")


@g_("bone_arm", "arm")
def _(p):
    p.add(cuff(-0.04, -0.78, 0.075, 0.02, b=0.022), "dark", flat=0.8)
    L = limb_rows("arm", 0.10)
    for y in (-0.14, -0.38, -0.62):
        p.add(band(y + 0.07, y - 0.07, 0.5, 0.5, 0.135, b=0.045), "main", flat=0.92)
    for y in (-0.10, -0.36, -0.60):
        p.add(lock(curve([(0.62, y, 0.10), (0.80, y + 0.10, 0.14), (0.88, y + 0.30, 0.16)], 3), 0.17, 0.07, out=(1, 0, 0), root=1, peak=0.05, point=0.6), "main")


@g_("bone_leg", "leg")
def _(p):
    p.add(shaft(-0.02, -0.64, 0.07, 0.02), "dark", flat=0.8)
    L = limb_rows("leg", 0.09)
    p.add(sheet([(-0.34, 0.16), (-0.14, 0.34), (0.14, 0.34), (0.34, 0.16), (0.22, -0.08), (0.13, -0.56), (-0.13, -0.56), (-0.22, -0.08)], L.at("f"), t=0.10, b=0.05, puff=0.03), "main", flat=0.94)
    for y in (-0.12, -0.36):
        p.add(band(y + 0.06, y - 0.06, 0.5, 0.5, 0.12, b=0.04), "main", flat=0.92)


# ── Raid Captain's Harness: command plate, medals, a half cape's clasp ────────
@g_("captain_chest", "torso")
def _(p):
    plates(p, FRONT_CUT, BACK_CUT, "main", 0.06, "trim", 0.06, 0.84, 0.045)
    S = CH.at("f")
    for s in (-1, 1):
        p.add(sheet([(s * 0.10, 0.72), (s * 0.42, 0.88), (s * 0.94, 0.84), (s * 0.94, 0.44), (s * 0.12, 0.26)], S, t=0.065, b=0.028, off=0.05, cv=[0.6]), "main", flat=0.96)
    for k, (x, y) in enumerate(((-0.40, 0.66), (-0.60, 0.68), (-0.80, 0.68))):
        p.add(on(CH, box(0, 0.06, -0.02, 0.13, 0.12, 0.03, 0.008), "f", x, y, 0.11), "second" if k % 2 else "trim")
        p.add(on(CH, gem((0, -0.06, 0), 0.07, 0.07, 0.04, 8), "f", x, y, 0.115), "trim")
    p.add(on(CH, sheet([(0.0, -0.26), (0.10, -0.06), (0.32, 0.0), (0.12, 0.08), (0.0, 0.30), (-0.12, 0.08), (-0.32, 0.0), (-0.10, -0.06)], FRONT(0), t=0.05, b=0.024, puff=0.02), "f", 0.0, 0.10, 0.06), "trim")
    # the aiguillette: a cord swagged from the shoulder
    for d in (0.0, 0.10):
        P = [S(0.86, 0.90, 0.13), S(0.60, 0.40 - d, 0.17), S(0.24, 0.30 - d, 0.17), S(0.04, 0.70, 0.14)]
        p.add(tube(curve(P, 4), 0.026, 5), "trim")


@g_("captain_shoulder", "arm")
def _(p):
    lames(p, BIG, [(0.62, 0.14, 0.0, 0.0), (1.28, 0.54, 0.38, 0.05)], 1.48, "main", "trim", 0.06, 0.06, 0.88, 0.04)
    p.add(dome_cap(BIG, 1.24, 0.12, 0.09), "main", flat=0.96)
    for z in np.linspace(-0.52, 0.52, 9):
        p.add(tube([(0.72, 0.56, z), (0.80, 0.46, z), (0.78, 0.22, z)], 0.045, 5, radii=[0.8, 1, 1]), "trim")
    S = BIG.at("r")
    for x in (-0.24, 0.0, 0.24):
        p.add(sheet(at(star4(0.10, 0.10, 0.42), x, 0.92), S, t=0.05, b=0.022, off=0.105), "trim")

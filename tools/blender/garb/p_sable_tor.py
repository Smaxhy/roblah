"""SABLE (fighter): a black quilted coat piped in gold, volcanic pauldrons with gold horns, ivory
split skirts. TOR (tank): navy plate framed in gold, a lion on the chest, a blue tabard."""
from parts import *
from piece import piece

# ── SABLE ─────────────────────────────────────────────────────────────────────
G = "sable"
TL = limb_rows("torso", 0.05)
AL = limb_rows("arm", 0.055)


def blade_sigil(s=1.0):
    """a tall pointed star with hooked arms"""
    body = [(0, -0.36), (0.05, -0.10), (0.15, -0.02), (0.05, 0.07), (0, 0.40), (-0.05, 0.07), (-0.15, -0.02), (-0.05, -0.10)]
    out = [body]
    for f in (False, True):
        out.append(at([(0.06, 0.10), (0.15, 0.20), (0.14, 0.36), (0.075, 0.24)], flip=f))
        out.append(at([(0.06, -0.12), (0.14, -0.18), (0.13, -0.34), (0.07, -0.24)], flip=f))
    return [ccw([(x * s, y * s) for x, y in q]) for q in out]


@piece("sable_coat", "torso", G)
def _(p):
    p.add(shirt(0.05, 1.02, -1.0, rows=[(0.2, 0.0), (-0.25, -0.015), (-0.6, 0.01)]), "main", flat=0.74)
    F, B, R, I = [TL.at(a) for a in "fbrl"]
    for S in (F, B):
        p.add(quilt(S, -0.86, 0.86, 0.08, 0.92, 0.25), "main", flat=1.0)
    for S in (R, I):
        p.add(quilt(S, -0.36, 0.36, 0.08, 0.92, 0.25), "main", flat=1.0)
    # gold piping: from the collar down the front, with small points on it
    for s in (-1, 1):
        p.add(line([(s * 0.30, 0.95), (s * 0.44, 0.72), (s * 0.50, 0.40), (s * 0.50, 0.08)], F, w=0.02, t=0.03), "gold")
        p.add(line([(s * 0.80, 0.98), (s * 0.60, 0.80), (s * 0.45, 0.70)], F, w=0.018, t=0.026), "gold")
        for y in (0.72, 0.42):
            p.add(on(TL, gem((0, 0, 0), 0.055, 0.075, 0.045), "f", s * (0.44 if y > 0.6 else 0.50), y, 0.012), "gold")
        p.add(line([(s * 0.34, 0.95), (s * 0.62, 0.72), (s * 0.78, 0.10)], B, w=0.018, t=0.026), "gold")
    p.add(line([(0, 0.92), (0, 0.10)], F, w=0.03, t=0.018), "main", flat=0.9)
    m, rim = stand_collar(0.22, 0.54, 0.70, gap=20, dip=0.04, back=0.05)
    p.add(m, "main", flat=0.8)
    p.add(crest_line(rim, 0.032, 5), "gold")
    for s in (-1, 1):
        p.add(tube([rim[0 if s < 0 else -1], V(s * 0.19, 1.02, -0.56), V(s * 0.12, 0.92, -0.58)], 0.028, 5), "gold")


@piece("sable_sash", "torso", G)
def _(p):
    p.add(band(0.10, -0.40, 1.0, 0.5, 0.085, b=0.03), "main", flat=0.85)
    p.add(band(-0.06, -0.24, 1.0, 0.5, 0.115, b=0.02), "main", flat=1.0)
    L = limb_rows("torso", 0.10)
    F = L.at("f")
    # the knotted clasp: two gold diamonds and hooks, and the tongue that hangs from it
    p.add(sheet([(-0.10, -0.10), (0.10, -0.10), (0.13, -0.62), (0.0, -0.80), (-0.13, -0.62)], F, t=0.07, b=0.02), "main", flat=0.9)
    p.add(border([(-0.10, -0.52), (0.10, -0.52), (0.135, -0.62), (0.0, -0.84), (-0.135, -0.62)], F, w=0.04, t=0.03, off=0.07), "gold")
    p.add(on(L, gem((0, 0, 0), 0.15, 0.16, 0.11, tint=None, turn=0), "f", 0.10, -0.12, 0.05), "gold")
    p.add(on(L, gem((0, 0, 0), 0.12, 0.13, 0.09, turn=0), "f", -0.13, -0.14, 0.05), "gold")
    for s in (-1, 1):
        p.add(line([(s * 0.17, -0.10), (s * 0.30, -0.03), (s * 0.40, -0.10)], F, w=0.03, t=0.05, off=0.02, taper=[1, 1, 0.3]), "gold")
        p.add(on(L, box(0, 0, -0.02, 0.035, 0.12, 0.05, 0.01), "f", s * 0.62, -0.15, 0.02), "gold")
    p.add(on(L, gem((0, 0, 0), 0.12, 0.14, 0.09, turn=0), "b", 0.0, -0.14, 0.03), "gold")


@piece("sable_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.62, 0.055, rows=[(0.1, 0.0), (-0.18, 0.02), (-0.2, 0.0, 0.0, "e")]), "main", flat=0.78)
    for a in "fbrl":
        p.add(quilt(AL.at(a), -0.38, 0.38, -0.14, 0.60, 0.22), "main", flat=1.0)
    p.add(cuff(-0.20, -0.64, 0.085, 0.03), "main", flat=0.82)
    b = band(-0.22, -0.38, 0.5, 0.5, 0.13, b=0.035)
    p.add(b, "gold")
    L = limb_rows("arm", 0.13)
    p.add(sheet([(-0.16, -0.22), (0.16, -0.22), (0.16, -0.38), (0.0, -0.52), (-0.16, -0.38)], L.at("r"), t=0.05, b=0.02), "gold")


def cells(poly, seeds):
    """a region broken into the cells nearest each seed (its outline convex-ish: clipped to its box)"""
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    out = []
    for i, a in enumerate(seeds):
        q = [(min(xs), min(ys)), (max(xs), min(ys)), (max(xs), max(ys)), (min(xs), max(ys))]
        for k, b in enumerate(seeds):
            if k == i or not q:
                continue
            m, d = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), (b[0] - a[0], b[1] - a[1])
            f = lambda p: (p[0] - m[0]) * d[0] + (p[1] - m[1]) * d[1]
            r = []
            for p0, p1 in zip(q, q[1:] + q[:1]):
                f0, f1 = f(p0), f(p1)
                if f0 <= 0:
                    r.append(p0)
                if (f0 < 0) != (f1 < 0):
                    t = f0 / (f0 - f1)
                    r.append((p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t))
            q = r
        out.append(q)
    return out


@piece("sable_pauldron", "arm", G)
def _(p):
    """one great raised plate of cooling rock, leaning up to the neck; thin fire in its cracks"""
    SH = shoulder_shell([(0.16, 0.59, 0.62, 0.22, 0, 0.03), (0.55, 0.67, 0.70, 0.26, 0, 0.03), (0.95, 0.68, 0.72, 0.30, 0, -0.01), (1.28, 0.59, 0.63, 0.30, 0, -0.10), (1.55, 0.44, 0.46, 0.26, 0, -0.24), (1.72, 0.26, 0.28, 0.2, 0, -0.34)])
    S = SH.at("r")
    cu = [-1.6, -1.3, -1.0, -0.72, -0.46, -0.2, 0, 0.2, 0.46, 0.72, 1.0, 1.3, 1.6]
    cv = [0.35, 0.55, 0.75, 0.95, 1.12, 1.28, 1.42, 1.55]
    R = lambda y: _reach(SH, y)
    edge = lambda q: [(max(-R(y), min(R(y), u)), y) for u, y in q]
    poly = edge([(-1.75, 0.66), (-1.20, 0.44), (-0.70, 0.30), (0.0, 0.12), (0.70, 0.30), (1.20, 0.44), (1.75, 0.66), (1.75, 1.0), (1.45, 1.30), (1.0, 1.55), (0.62, 1.72), (-0.62, 1.72), (-1.0, 1.55), (-1.45, 1.30), (-1.75, 1.0)])
    p.add(sheet(poly, S, t=0.05, b=0.015, cu=cu, cv=cv), "rock", flat=0.45, edge=0.6)
    p.add(dome_cap(SH, 1.68, 0.08, 0.03), "rock", flat=0.9)
    rng = np.random.RandomState(12)
    seeds = [(-1.42, 0.80), (-1.05, 0.62), (-1.12, 1.02), (-0.72, 0.84), (-0.52, 0.46), (-0.62, 1.20), (-0.22, 0.98), (-0.14, 0.52), (0.18, 0.76), (0.14, 1.22), (0.52, 0.50), (0.56, 0.98), (0.88, 0.72), (0.86, 1.22), (1.18, 0.98), (1.42, 0.78), (1.20, 0.60), (-0.10, 1.50), (0.45, 1.48), (-0.55, 1.50)]
    C = cells([(-1.62, 0.20), (1.62, 1.66)], seeds)
    for k, q in enumerate(C):
        q = [(u, max(0.44 + 0.0 * u, y) if abs(u) > 1.05 else max(0.34 - (0.36 - abs(u)) * 0.35 if abs(u) < 0.36 else 0.36, y)) for u, y in q]
        q = edge(q)
        ok = [q[0]]
        for a in q[1:]:
            if math.hypot(a[0] - ok[-1][0], a[1] - ok[-1][1]) > 0.02:
                ok.append(a)
        if math.hypot(ok[0][0] - ok[-1][0], ok[0][1] - ok[-1][1]) < 0.02:
            ok.pop()
        if len(ok) < 3 or abs(area(ok)) < 0.02:
            continue
        ok = inset(ccw(ok), 0.022)
        if len(ok) < 3 or area(ok) < 0.01:
            continue
        p.add(sheet(ok, S, t=0.045 + rng.uniform(0, 0.03), b=0.026, off=0.045, cu=cu, cv=cv, puff=0.012), "rock", flat=rng.choice([0.80, 0.92, 1.02]))
    # fire along some of the cracks: thin, brightest in the middle of the plate
    hot = {(0, 1), (1, 3), (3, 4), (2, 3), (3, 6), (4, 7), (6, 8), (7, 8), (8, 11), (8, 10), (11, 12), (11, 14), (12, 16), (12, 15), (9, 11), (6, 9), (5, 6)}
    for a, b in hot:
        sh = [v for v in C[a] if any(math.hypot(v[0] - w[0], v[1] - w[1]) < 1e-3 for w in C[b])]
        if len(sh) >= 2:
            v, w = sh[0], sh[1]
            p.add(line(edge([v, w]), S, w=0.034, t=0.045, off=0.045, step=0.2, cu=cu), "lava")
    p.add(border(poly, S, w=0.08, t=0.06, b=0.022, off=0.045, cu=cu, cv=cv), "gold", flat=0.84)
    for z in (-1, 1):
        # the peak by the neck, the hook at the outside, the barb under
        p.add(lock(curve([(-0.30, 1.16, z * 0.66), (-0.42, 1.52, z * 0.58), (-0.46, 1.84, z * 0.44), (-0.38, 2.12, z * 0.28)], 4), 0.24, 0.09, out=(0, 0, z), root=0.8, peak=0.2, point=0.7), "gold")
        p.add(lock(curve([(0.56, 0.76, z * 0.62), (0.76, 0.96, z * 0.56), (0.84, 1.20, z * 0.48), (0.80, 1.44, z * 0.40)], 4), 0.20, 0.08, out=(0.5, 0, z), root=0.8, peak=0.2, point=0.7), "gold")
        p.add(lock(curve([(0.50, 0.40, z * 0.70), (0.66, 0.22, z * 0.66), (0.77, -0.02, z * 0.58)], 4), 0.18, 0.07, out=(0.4, 0, z), root=0.9, peak=0.15, point=0.7), "gold")
    p.add(lock(curve([(0.68, 0.40, 0), (0.79, 0.14, 0), (0.77, -0.12, 0)], 4), 0.24, 0.08, out=(1, 0, 0), root=0.9, peak=0.15, point=0.7), "gold")


SK = Skirt([(1.5, 1.07, 0.60), (1.05, 1.08, 0.63), (0.3, 1.19, 0.77), (-0.7, 1.34, 0.94)])


@piece("sable_hip", "leg", G, sway="tail")
def _(p):
    """the quilted hip guard: gold-edged, pointed"""
    S = SK.S
    poly = SK.poly([(0.16, 1.04), (0.34, 0.62)], [(0.24, 0.40), (0.36, 0.52), (0.5, 0.18), (0.64, 0.52), (0.76, 0.40)], [(0.16, 1.04), (0.34, 0.62)])
    cu = SK.cut(0.8)
    p.add(sheet(poly, S, t=0.05, b=0.015, off=0.05, cu=cu, cv=[0.7], back=True), "main", flat=0.78)
    p.add(quilt(S, -0.42, 0.42, 0.55, 1.0, 0.22, off=0.10), "main", flat=1.0)
    p.add(border(poly, S, w=0.045, t=0.03, b=0.01, off=0.09, cu=cu, cv=[0.7]), "gold")


def ivory(p, side):
    """a long pointed ivory panel before (or behind) the leg"""
    S = SK.L.at(side)
    k = 1 if side == "f" else -1
    e = lambda s, y: (k * s, y)
    poly = ccw([e(0.06, 1.02), e(0.84, 1.02), e(1.36, -0.52), e(0.82, -0.98), e(0.26, -0.70)])
    cv = [0.6, 0.2, -0.2, -0.5]
    p.add(sheet(poly, S, t=0.045, b=0.012, off=0.015, cv=cv, back=True), "cloth", flat=0.93)
    p.add(border(poly, S, w=0.05, t=0.022, b=0.008, off=0.055, cv=cv), "gold")
    c = e(0.70, -0.05)
    for q in blade_sigil(1.25):
        p.add(sheet(at(q, *c), S, t=0.012, b=0.004, off=0.058), "mark")


piece("sable_skirt_front", "leg", G, sway="tail")(lambda p: ivory(p, "f"))
piece("sable_skirt_back", "leg", G, sway="tail")(lambda p: ivory(p, "b"))


@piece("sable_side", "leg", G, sway="tail")
def _(p):
    S = SK.S
    poly = ccw([(-0.42, 1.02), (0.42, 1.02), (0.72, -0.42), (0.0, -0.84), (-0.72, -0.42)])
    p.add(sheet(poly, S, t=0.04, b=0.012, off=-0.03, cv=3, back=True), "cloth", flat=0.88)
    p.add(border(poly, S, w=0.05, t=0.02, b=0.008, off=0.01, cv=3), "gold")


@piece("sable_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.40, 0.03, rows=[(0.4, 0.0), (-0.05, 0.02), (-0.10, 0.0, 0.0, "e"), (-0.3, 0.05)]), "main", flat=0.8)


def strapped_boot(p, main="main", sole="sole", straps=((-0.20, -0.36), (-0.44, -0.60)), toe=0.12):
    p.add(shaft(-0.14, -0.64, 0.06, 0.03), main, flat=0.8)
    for a, b in straps:
        p.add(band(a, b, 0.5, 0.5, 0.095, b=0.022), main, flat=0.95)
    up, so = boot_foot(-0.60, 0.055, toe, sole=0.15)
    p.add(up, main, flat=0.8)
    p.add(so, sole)
    # a stitched toe cap
    p.add(loft([Row(-0.70, 0.40, 0.20, 0.1, 0, -0.48 - toe * 0.5), Row(-0.74, 0.50, 0.24, 0.12, 0, -0.44 - toe * 0.5, kind="e"), Row(-0.86, 0.585, 0.30, 0.13, 0, -0.40 - toe * 0.5)], bottom=False), main, flat=0.95)


@piece("sable_boot", "leg", G)
def _(p):
    strapped_boot(p)


# ── TOR ───────────────────────────────────────────────────────────────────────
G = "tor"
PL = limb_rows("torso", 0.10)
AR = limb_rows("arm", 0.09)


@piece("tor_cuirass", "torso", G)
def _(p):
    p.add(shirt(0.045, 1.0, -1.0), "under", flat=0.8)
    # the breastplate, wide at the chest, cut to a point over the belt
    F, B = PL.at("f"), PL.at("b")
    chest = [(-1.02, 0.96), (1.02, 0.96), (1.02, 0.30), (0.88, -0.10), (0.62, -0.30), (0.0, -0.44), (-0.62, -0.30), (-0.88, -0.10), (-1.02, 0.30)]
    cu = [c for c in F.corners(0.4) if abs(c) < 1.02] + [0.0]
    L = Limb([(1.0, 1.06, 0.60, 0.16), (0.55, 1.07, 0.70, 0.18), (0.1, 1.05, 0.66, 0.16), (-0.5, 1.03, 0.58, 0.14)])
    S = L.at("f")
    p.add(sheet(chest, S, t=0.06, b=0.02, cu=sorted(set(cu)), cv=[0.72, 0.42, 0.1]), "main", flat=0.86)
    sh = [(-0.70, 0.96), (-0.34, 0.96), (0.0, 0.88), (0.34, 0.96), (0.70, 0.96), (0.88, 0.66), (0.78, 0.40), (0.74, -0.14), (0.0, -0.44), (-0.74, -0.14), (-0.78, 0.40), (-0.88, 0.66)]
    p.add(sheet(sh, S, t=0.05, b=0.015, off=0.05, cv=[0.72, 0.42, 0.1]), "blue", flat=0.95)
    p.add(border(sh, S, w=0.095, t=0.07, b=0.028, off=0.07, cv=[0.72, 0.42, 0.1]), "gold", flat=0.86)
    for q, slot, off, t in lion(1.36):
        p.add(sheet(at(q, 0.0, 0.32), S, t=t, b=0.008, off=0.10 + off, cv=[0.42]), slot, flat=0.95)
    # the backplate: a chevron collar piece over it
    LB = Limb([(1.0, 1.06, 0.60, 0.16), (0.5, 1.07, 0.64, 0.16), (-0.5, 1.03, 0.58, 0.14)])
    Sb = LB.at("b")
    p.add(sheet([(-1.02, 0.96), (1.02, 0.96), (1.02, 0.20), (0.50, -0.22), (0.0, -0.34), (-0.50, -0.22), (-1.02, 0.20)], Sb, t=0.05, b=0.02, cu=[c for c in Sb.corners(0.4) if abs(c) < 1.02], cv=[0.5]), "main", flat=0.86)
    p.add(line([(-0.98, 0.12), (-0.50, -0.20), (-0.22, -0.20), (0.0, -0.32), (0.22, -0.20), (0.50, -0.20), (0.98, 0.12)], Sb, w=0.05, t=0.035, off=0.05, b=0.016), "gold", flat=0.86)
    p.add(line([(-0.98, 0.86), (-0.30, 0.76), (0.0, 0.58), (0.30, 0.76), (0.98, 0.86)], Sb, w=0.05, t=0.035, off=0.05, b=0.016), "gold", flat=0.86)
    # under the arms: the plates' side straps, and the top closed over
    p.add(loft([Row(1.04, 0.90, 0.46, 0.14), Row(0.985, 1.05, 0.60, 0.16, kind="e"), Row(0.9, 1.06, 0.61, 0.16)], bottom=False), "main", flat=0.9)


@piece("tor_gorget", "torso", G, fit="neck")
def _(p):
    m, rim = stand_collar(0.17, 0.60, 0.76, gap=16, t=0.06, dip=0.06, back=0.05, dz=0.80)
    p.add(m, "main", flat=0.9)
    p.add(crest_line(rim, 0.045, 5), "gold", flat=0.9)
    p.add(tube([V(*rim[0]), V(0.06, 0.92, -0.62), V(*rim[-1])], 0.045, 5), "gold")


def lion(s=1.0):
    """a lion's head, front on: its mane, face, and what's cut into it"""
    mane = [(0.0, 0.36), (0.09, 0.30), (0.20, 0.36), (0.22, 0.26), (0.34, 0.24), (0.30, 0.13), (0.40, 0.03), (0.30, -0.03), (0.33, -0.16), (0.22, -0.16), (0.20, -0.28), (0.10, -0.26), (0.0, -0.42)]
    mane = mane + [(-x, y) for x, y in mane[-2:0:-1]]
    face = [(0.0, 0.18), (0.10, 0.22), (0.17, 0.16), (0.15, 0.04), (0.10, -0.12), (0.06, -0.20), (0.0, -0.22)]
    face = face + [(-x, y) for x, y in face[-2:0:-1]]
    out = [(mane, "gold", 0.0, 0.025), (face, "gold", 0.02, 0.028)]
    cuts = []
    for f in (False, True):
        cuts.append(at([(0.035, 0.05), (0.115, 0.095), (0.10, 0.045), (0.05, 0.025)], flip=f))
        cuts.append(at([(0.17, 0.27), (0.21, 0.13), (0.24, 0.00), (0.255, 0.01), (0.235, 0.15), (0.19, 0.28)], flip=f))
        cuts.append(at([(0.15, 0.0), (0.17, -0.12), (0.13, -0.22), (0.145, -0.23), (0.19, -0.12), (0.17, 0.01)], flip=f))
    cuts.append([(-0.05, -0.06), (0.05, -0.06), (0.0, -0.115)])
    cuts.append([(-0.07, -0.155), (0.0, -0.13), (0.07, -0.155), (0.0, -0.165)])
    out += [(c, "blue", 0.046, 0.006) for c in cuts]
    return [([(x * s, y * s) for x, y in q], slot, off, t) for q, slot, off, t in out]


@piece("tor_belt", "torso", G)
def _(p):
    p.add(band(-0.40, -0.78, 1.0, 0.5, 0.085, b=0.03), "leather", flat=0.85)
    L = limb_rows("torso", 0.085)
    hexa = [(-0.13, -0.42), (0.13, -0.42), (0.19, -0.56), (0.13, -0.78), (0.0, -0.90), (-0.13, -0.78), (-0.19, -0.56)]
    p.add(sheet(hexa, L.at("f"), t=0.10, b=0.05), "gold", flat=0.92)
    p.add(sheet(hexa, L.at("b"), t=0.07, b=0.04), "gold", flat=0.92)


@piece("tor_pauldron", "arm", G)
def _(p):
    """three squared plates stacked up the shoulder, each rimmed in gold"""

    def slab(y1, y0, w1, w0, cx, slope=0.0, top=True, r=0.11):
        tilt = lambda q: V(q[0], q[1] - slope * (q[0] + 0.3), q[2])
        p.add(loft([Row(y1, w1 - 0.05, w1 - 0.07, r, cx), Row(y1 - 0.05, w1, w1 - 0.02, r, cx, kind="e"), Row(y0, w0, w0 - 0.02, r, cx), Row(y0, w0 - 0.09, w0 - 0.11, r, cx, kind="e")], top=top, bottom=False).map(tilt), "main", flat=0.88)
        g = 0.105
        p.add(loft([Row(y0 + g, w0 + 0.0, w0 - 0.02, r, cx), Row(y0 + g, w0 + 0.03, w0 + 0.01, r, cx, kind="e"), Row(y0 + g - 0.03, w0 + 0.055, w0 + 0.035, r, cx, kind="e"), Row(y0 + 0.02, w0 + 0.055, w0 + 0.035, r, cx), Row(y0 - 0.015, w0 + 0.03, w0 + 0.01, r, cx, kind="e"), Row(y0 - 0.015, w0 - 0.08, w0 - 0.10, r, cx, kind="e")], top=False, bottom=False).map(tilt), "gold", flat=0.84)

    slab(0.52, 0.10, 0.59, 0.61, 0.0, 0.02)
    slab(0.98, 0.46, 0.61, 0.66, 0.0, 0.06)
    slab(1.40, 0.90, 0.52, 0.64, -0.04, 0.16)
    # the raised guard by the neck
    p.add(boxy(1.60, 1.02, 0.17, 0.56, 0.07, 0.045).move(-0.47), "main", flat=0.92)
    for z in (-0.565, 0.565):
        q = [(-0.655, 1.04), (-0.655, 1.60), (-0.285, 1.60), (-0.285, 1.04)]
        N = plane((0, 0, z - 0.03 * np.sign(z)), (-np.sign(z), 0, 0), (0, 1, 0))
        p.add(border([(-np.sign(z) * x, y) for x, y in q], N, w=0.075, t=0.07, b=0.022), "gold", flat=0.86)
    p.add(boxy(1.66, 1.55, 0.205, 0.60, 0.06, 0.03).move(-0.47), "gold", flat=0.9)
    # the spearhead crest, on the outside
    L = limb_rows("arm", 0.27)
    crest = [(0.0, 0.46), (0.10, 0.70), (0.36, 0.82), (0.15, 0.90), (0.0, 1.12), (-0.15, 0.90), (-0.36, 0.82), (-0.10, 0.70)]
    L = limb_rows("arm", 0.20)
    p.add(sheet(crest, L.at("r"), t=0.07, b=0.035, off=-0.02, puff=0.05), "gold")
    for a, s in (("f", -1), ("b", 1)):
        p.add(sheet([(x * 0.5 + s * 0.0, y * 0.62 + 0.20) for x, y in crest], limb_rows("arm", 0.215).at(a), t=0.05, b=0.025, off=0.0), "gold")


def _reach(L, y):
    a, d, q = L.around(y)
    return 2 * a * 0.5 + a + q + d - 0.02


@piece("tor_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.86, 0.04, rows=[(0.0, 0.0)]), "under", flat=0.85)
    p.add(boxy(-0.80, -1.02, 0.55, 0.55, 0.1, 0.06), "under", flat=0.95)


@piece("tor_bracer", "arm", G)
def _(p):
    """solid plate to the wrist, a ridge down it, gold at both ends"""
    p.add(cuff(0.02, -0.86, 0.095, 0.03, b=0.03), "main", flat=0.84)
    L = Limb([(0.02, 0.595, 0.595, 0.14), (-0.86, 0.625, 0.625, 0.14)])
    for y0, y1 in ((0.03, -0.11), (-0.74, -0.89)):
        p.add(band(y0, y1, 0.5, 0.5, 0.15, b=0.035), "gold", flat=0.86)
    for a in "rfb":
        S = L.at(a)
        w = 0.40 if a == "r" else 0.36
        q = [(-w, -0.20), (0.0, -0.13), (w, -0.20), (w * 0.86, -0.58), (0.0, -0.70), (-w * 0.86, -0.58)]
        p.add(sheet(q, S, t=0.06, b=0.03, puff=0.02), "main", flat=0.95)
        p.add(line([(0.0, -0.18), (0.0, -0.64)], S, w=0.035, t=0.03, off=0.06, b=0.016), "main", flat=1.0)


TS = Skirt([(1.5, 1.07, 0.61), (1.05, 1.08, 0.64), (0.2, 1.15, 0.75)])


@piece("tor_tasset", "leg", G)
def _(p):
    S = TS.S
    cu = TS.cut(0.7)
    for k, (y, off) in enumerate(((0.62, 0.05), (0.34, 0.02))):
        poly = TS.poly([(0.24, 1.10), (0.30, y + 0.06)], [(0.22, y), (0.40, y + 0.02), (0.5, y - 0.12), (0.60, y + 0.02), (0.78, y)], [(0.24, 1.10), (0.30, y + 0.06)])
        p.add(sheet(poly, S, t=0.06, b=0.02, off=off, cu=cu, cv=[0.8], back=True), "main", flat=0.86)
        p.add(border(poly, S, w=0.075, t=0.045, b=0.018, off=off + 0.045, cu=cu, cv=[0.8]), "gold", flat=0.86)


def tabard(p, side):
    """half of the blue tabard (its other half is on the other leg)"""
    S = TS.S
    e = (lambda s, y: TS.f(s, y)) if side == "f" else (lambda s, y: TS.b(s, y))
    S2 = Skirt([(1.5, 1.08, 0.66), (1.05, 1.10, 0.70), (0.0, 1.20, 0.80), (-0.2, 1.22, 0.82)])
    e = (lambda s, y: S2.f(s, y)) if side == "f" else (lambda s, y: S2.b(s, y))
    poly = [e(0.0, 1.06), e(0.30, 1.06), e(0.36, 0.22), e(0.0, -0.10)]
    turn = ccw(poly)
    skip = [k for k in range(4) if {turn[k], turn[(k + 1) % 4]} == {tuple(map(float, poly[0])), tuple(map(float, poly[3]))}]
    p.add(sheet(poly, S2.S, t=0.05, b=0.012, cv=3, back=True), "blue", flat=0.95)
    p.add(border(poly, S2.S, w=0.08, t=0.045, b=0.018, off=0.035, cv=3, open_=skip), "gold", flat=0.86)


piece("tor_tabard_front", "leg", G, sway="tail")(lambda p: tabard(p, "f"))
piece("tor_tabard_back", "leg", G, sway="tail")(lambda p: tabard(p, "b"))


@piece("tor_greave", "leg", G)
def _(p):
    p.add(trousers(-0.5, 0.02), "under", flat=0.85)
    p.add(shaft(0.02, -0.66, 0.075, 0.03, b=0.03), "main", flat=0.86)
    L = limb_rows("leg", 0.10)
    crown = lambda s: [(s * 0.46, 0.14), (s * 0.46, 0.0), (s * 0.30, -0.02), (s * 0.24, -0.14), (s * 0.12, -0.02), (0.0, -0.02)]
    for a in "frbl":
        S = L.at(a)
        kp = [(-0.48, 0.15), (0.48, 0.15), (0.48, 0.0), (0.34, 0.0), (0.26, -0.15), (0.18, 0.0), (-0.18, 0.0), (-0.26, -0.15), (-0.34, 0.0), (-0.48, 0.0)] if a in "fr" else [(-0.48, 0.12), (0.48, 0.12), (0.48, -0.02), (-0.48, -0.02)]
        p.add(sheet(kp, S, t=0.06, b=0.026), "gold", flat=0.9)
        q = [(-0.50, -0.46), (-0.26, -0.46), (0.0, -0.56), (0.26, -0.46), (0.50, -0.46)]
        p.add(line(q, S, w=0.055, t=0.05, b=0.022, step=None), "gold", flat=0.86)
    up, so = boot_foot(-0.58, 0.075, 0.14, sole=0.13)
    p.add(up, "main", flat=0.86)
    p.add(so, "main", flat=0.7)
    T = lambda u, v, off=0.0: V(-u, -0.68 - 0.14 * v + off * 0.5, -0.52 - 0.20 * v - off)
    p.add(sheet([(-0.40, 1.0), (-0.44, 0.2), (-0.20, -0.30), (0.20, -0.30), (0.44, 0.2), (0.40, 1.0)], T, t=0.05, b=0.02), "main", flat=0.95)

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


@piece("sable_pauldron", "arm", G)
def _(p):
    SH = shoulder_shell([(0.10, 0.60, 0.60, 0.22, 0, 0.05), (0.55, 0.70, 0.68, 0.26, 0, 0.06), (0.90, 0.68, 0.66, 0.30, 0, 0.03), (1.15, 0.55, 0.54, 0.30, 0, -0.02), (1.36, 0.34, 0.34, 0.26, 0, -0.10)])
    S = SH.at("r")
    low = [(-1.62, 0.62), (-1.10, 0.40), (-0.72, 0.30), (-0.30, 0.18), (0.0, 0.02), (0.30, 0.18), (0.72, 0.30), (1.10, 0.40), (1.62, 0.62)]
    poly = low + [(1.70, 0.95), (1.25, 1.18), (0.95, 1.36), (-0.95, 1.36), (-1.25, 1.18), (-1.70, 0.95)]
    cu = [-1.3, -0.92, -0.66, -0.42, 0, 0.42, 0.66, 0.92, 1.3]
    p.add(sheet(poly, S, t=0.07, b=0.02, cu=cu, cv=[0.45, 0.72, 0.98, 1.18]), "rock", flat=0.85)
    p.add(dome_cap(SH, 1.33, 0.12, 0.05), "rock", flat=0.9)
    # broken facets of cooled rock standing up off it
    rng = np.random.RandomState(4)
    for c, r in (((-0.9, 0.86), 0.24), ((-0.45, 0.60), 0.24), ((-1.25, 0.70), 0.17), ((0.05, 0.86), 0.26), ((0.55, 0.62), 0.24), ((0.95, 0.88), 0.24), ((-0.35, 1.05), 0.17), ((0.45, 1.05), 0.17), ((0.0, 0.40), 0.17), ((1.28, 0.68), 0.16)):
        a0 = rng.uniform(0, 60)
        q = [(c[0] + r * rng.uniform(0.75, 1.1) * math.cos(math.radians(a0 + 60 * k)), c[1] + r * 0.72 * rng.uniform(0.75, 1.1) * math.sin(math.radians(a0 + 60 * k))) for k in range(6)]
        p.add(sheet(q, S, t=0.045, b=0.03, off=0.06), "rock", flat=rng.choice([0.8, 0.95, 1.08]))
    # the glowing cracks
    for pts in ([(-1.40, 0.62), (-1.12, 0.72), (-1.02, 0.60), (-0.72, 0.74), (-0.60, 0.92), (-0.30, 0.86), (-0.12, 0.64)], [(-1.10, 0.72), (-1.06, 0.98)], [(-0.72, 0.74), (-0.66, 0.50), (-0.80, 0.36)], [(-0.30, 0.86), (-0.20, 1.10), (-0.05, 1.22)], [(-0.12, 0.64), (0.20, 0.60), (0.32, 0.80), (0.66, 0.88), (0.80, 0.70), (1.10, 0.62)], [(0.20, 0.60), (0.22, 0.34)], [(0.66, 0.88), (0.72, 1.12)], [(1.10, 0.62), (1.24, 0.84)]):
        n = len(pts)
        p.add(line(pts, S, w=0.045, t=0.085, off=0.045, step=0.2, taper=[0.35] + [1] * max(1, n - 2) + [0.3], cu=cu), "lava")
    # the gold rim: heavy along the lower edge, rising into horns
    p.add(border(poly, S, w=0.085, t=0.055, b=0.02, off=0.05, cu=cu, open_=None, cv=[0.45, 0.72, 0.98, 1.18]), "gold")
    out = lambda q: V(q[0], 0.1, q[2])
    for z in (-1, 1):
        # the tall horn by the neck, the hook at the outside, the point under
        p.add(lock(curve([(-0.40, 0.98, z * 0.58), (-0.44, 1.36, z * 0.60), (-0.36, 1.66, z * 0.50), (-0.20, 1.98, z * 0.34)], 4), 0.26, 0.09, out=(0, 0, z), root=0.8, peak=0.2, point=0.6), "gold")
        p.add(lock(curve([(0.62, 0.62, z * 0.58), (0.84, 0.86, z * 0.52), (0.92, 1.12, z * 0.44), (0.86, 1.36, z * 0.36)], 4), 0.20, 0.08, out=(0.5, 0, z), root=0.8, peak=0.2, point=0.6), "gold")
        p.add(lock(curve([(0.52, 0.28, z * 0.66), (0.72, 0.12, z * 0.62), (0.84, -0.12, z * 0.54)], 4), 0.18, 0.07, out=(0.4, 0, z), root=0.9, peak=0.15, point=0.6), "gold")
    p.add(lock(curve([(0.78, 0.44, 0), (0.90, 0.14, 0), (0.86, -0.16, 0)], 4), 0.24, 0.08, out=(1, 0, 0), root=0.9, peak=0.15, point=0.7), "gold")


SK = Skirt([(1.5, 1.07, 0.60), (1.05, 1.09, 0.63), (0.3, 1.28, 0.80), (-0.7, 1.52, 1.00)])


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
    poly = ccw([e(0.06, 1.02), e(0.62, 1.02), e(1.02, -0.36), e(0.52, -0.58), e(0.14, -0.40)])
    cv = [0.6, 0.2, -0.2]
    p.add(sheet(poly, S, t=0.045, b=0.012, off=0.015, cv=cv, back=True), "cloth", flat=0.93)
    p.add(border(poly, S, w=0.05, t=0.022, b=0.008, off=0.055, cv=cv), "gold")
    c = e(0.50, 0.12)
    for q in blade_sigil(0.88):
        p.add(sheet(at(q, *c), S, t=0.012, b=0.004, off=0.058), "mark")


piece("sable_skirt_front", "leg", G, sway="tail")(lambda p: ivory(p, "f"))
piece("sable_skirt_back", "leg", G, sway="tail")(lambda p: ivory(p, "b"))


@piece("sable_side", "leg", G, sway="tail")
def _(p):
    S = SK.S
    poly = ccw([(-0.36, 1.02), (0.36, 1.02), (0.52, -0.16), (0.0, -0.46), (-0.52, -0.16)])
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
    sh = [(-0.60, 0.90), (-0.30, 0.90), (0.0, 0.82), (0.30, 0.90), (0.60, 0.90), (0.74, 0.62), (0.66, 0.40), (0.62, -0.12), (0.0, -0.36), (-0.62, -0.12), (-0.66, 0.40), (-0.74, 0.62)]
    p.add(sheet(sh, S, t=0.05, b=0.015, off=0.05, cv=[0.72, 0.42, 0.1]), "blue", flat=0.95)
    p.add(border(sh, S, w=0.095, t=0.07, b=0.028, off=0.07, cv=[0.72, 0.42, 0.1]), "gold", flat=0.86)
    for q, slot, off, t in lion(1.12):
        p.add(sheet(at(q, 0.0, 0.31), S, t=t, b=0.008, off=0.10 + off, cv=[0.42]), slot, flat=0.95)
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
    SH = shoulder_shell([(0.05, 0.62, 0.61, 0.16, 0, 0.03), (0.45, 0.70, 0.67, 0.18, 0, 0.05), (0.85, 0.71, 0.68, 0.22, 0, 0.04), (1.12, 0.62, 0.60, 0.22, 0, -0.01), (1.27, 0.46, 0.46, 0.18, 0, -0.06)])
    S = SH.at("r")
    cu = [-1.35, -0.95, -0.70, -0.48, 0, 0.48, 0.70, 0.95, 1.35]
    cv = [0.45, 0.85, 1.12]
    # the lower lame, then the great plate over it
    low = [(-1.60, 0.42), (-1.60, 0.10), (-0.75, 0.10), (0.0, 0.0), (0.75, 0.10), (1.60, 0.10), (1.60, 0.42)]
    p.add(sheet(low, S, t=0.05, b=0.016, off=-0.03, cu=cu, cv=[0.3]), "main", flat=0.8)
    p.add(line([(-1.58, 0.135), (-0.75, 0.135), (0.0, 0.035), (0.75, 0.135), (1.58, 0.135)], S, w=0.05, t=0.04, off=0.01, b=0.018, cu=cu), "gold", flat=0.86)
    top = [(-1.78, 0.60), (-1.12, 0.60), (-0.98, 0.34), (-0.40, 0.34), (0.0, 0.22), (0.40, 0.34), (0.98, 0.34), (1.12, 0.60), (1.78, 0.60), (1.70, 1.27), (-1.70, 1.27)]
    # (its top edge runs right round the shrinking crown: kept inside what the crown is wide)
    top = [(max(-_reach(SH, y), min(_reach(SH, y), u)), y) for u, y in top]
    p.add(sheet(top, S, t=0.075, b=0.022, off=0.01, cu=cu, cv=cv), "main", flat=0.86)
    p.add(border(top, S, w=0.095, t=0.05, b=0.022, off=0.06, cu=cu, cv=cv, open_=[k for k, (a, b) in enumerate(zip(ccw(top), ccw(top)[1:] + ccw(top)[:1])) if a[1] > 1.2 and b[1] > 1.2]), "gold", flat=0.86)
    p.add(dome_cap(SH, 1.24, 0.09, 0.05), "main", flat=0.95)
    # the raised guard by the neck: a tall gold-edged plate
    fin = [(-0.60, 0.58), (-0.60, 1.40), (-0.34, 1.54), (-0.06, 1.40), (0.06, 1.02), (-0.16, 0.58)]
    D = 0.74
    for z in (-1, 1):
        N = plane((0, 0, z * D), (z * -1, 0, 0), (0, 1, 0))
        q = [(-z * x, y) for x, y in fin]
        p.add(sheet(q, N, t=0.04, b=0.018, off=-0.05), "main", flat=0.92)
        p.add(border(q, N, w=0.10, t=0.075, b=0.026, off=-0.05), "gold", flat=0.86)
    # (its body between the two faces, gold along the crest)
    for a, b_ in zip(fin, fin[1:] + fin[:1]):
        m = Mesh()
        i = [m.vert((a[0], a[1], -D + 0.03)), m.vert((b_[0], b_[1], -D + 0.03)), m.vert((b_[0], b_[1], D - 0.03)), m.vert((a[0], a[1], D - 0.03))]
        c = V(-0.25, 1.0, 0)
        n = np.cross(m.v[1] - m.v[0], m.v[2] - m.v[0])
        m.face(tuple(i) if n @ (m.v[0] - c) > 0 else tuple(i[::-1]), "f")
        p.parts.append((m, "main", 0.92, 1.0))
    for x0, y0, x1, y1 in ((-0.60, 1.38, -0.34, 1.54), (-0.34, 1.54, -0.06, 1.40)):
        p.add(tube([(lerp(x0, x1, 0.5), lerp(y0, y1, 0.5) - 0.01, -D), (lerp(x0, x1, 0.5), lerp(y0, y1, 0.5) - 0.01, D)], 0.055, 6), "gold", flat=0.9)
    # the spearhead crest
    for a, u0 in (("r", 0.0),):
        crest = [(0.0, 0.50), (0.09, 0.72), (0.32, 0.84), (0.13, 0.90), (0.0, 1.06), (-0.13, 0.90), (-0.32, 0.84), (-0.09, 0.72)]
        p.add(sheet([(x * 0.95 + u0, y) for x, y in crest], S, t=0.07, b=0.035, off=0.07, puff=0.05), "gold")


def _reach(L, y):
    a, d, q = L.around(y)
    return 2 * a * 0.5 + a + q + d - 0.02


@piece("tor_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.86, 0.04, rows=[(0.0, 0.0)]), "under", flat=0.85)
    p.add(boxy(-0.80, -1.02, 0.55, 0.55, 0.1, 0.06), "under", flat=0.95)


@piece("tor_bracer", "arm", G)
def _(p):
    p.add(cuff(0.02, -0.84, 0.09, 0.03, b=0.03), "main", flat=0.86)
    L = Limb([(0.02, 0.59, 0.59, 0.14), (-0.84, 0.62, 0.62, 0.14)])
    for y0, y1 in ((0.03, -0.09), (-0.73, -0.87)):
        p.add(band(y0, y1, 0.5, 0.5, 0.145, b=0.035), "gold", flat=0.86)
    for a in "rfb":
        S = L.at(a)
        k = [(-0.44, -0.10), (-0.30, -0.10), (-0.16, -0.26), (-0.16, -0.58), (-0.30, -0.74), (-0.44, -0.74)]
        for s in (1, -1):
            p.add(line([(s * u, y) for u, y in k], S, w=0.04, t=0.045, off=0.01, b=0.02, step=None), "gold", flat=0.86)


TS = Skirt([(1.5, 1.08, 0.61), (1.05, 1.10, 0.64), (0.2, 1.24, 0.76)])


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

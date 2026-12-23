"""ROOK (sword): a torn burgundy mantle and scarf, crossed belts, steel bracers. REDLINE (ranger, our
own, to go with the Redline bow): a black hooded half-cloak lined in crimson, one thorned silver
shoulder on the bow arm, feathered crimson tails."""
from parts import *
from piece import piece

# ── ROOK ──────────────────────────────────────────────────────────────────────
G = "rook"
TL = limb_rows("torso", 0.045)
ML = Limb([(1.02, 1.09, 0.60, 0.18), (0.55, 1.12, 0.66, 0.2), (-0.3, 1.14, 0.70, 0.22)])
AL = limb_rows("arm", 0.05)


@piece("rook_shirt", "torso", G)
def _(p):
    p.add(shirt(0.04, rows=[(0.2, 0.0), (-0.3, -0.01)]), "main", flat=0.8)
    F = TL.at("f")
    p.add(line([(0.0, 0.9), (0.02, -0.9)], F, w=0.05, t=0.02), "main", flat=0.95)
    for s in (-1, 1):
        p.add(sheet([(s * 0.10, 0.35), (s * 0.48, 0.12), (s * 0.44, -0.10), (s * 0.12, 0.08)], F, t=0.02, b=0.01), "main", flat=0.95)
        p.add(line([(s * 0.86, 0.1), (s * 0.80, -0.96)], F, w=0.012, t=0.012), "main", flat=1.0)


@piece("rook_mantle", "torso", G)
def _(p):
    S = ML.at("f")
    B = ML.at("b")
    # the front: short over the sword arm, falling to a torn point on the other side (u: + is the
    # character's right, which is the viewer's left)
    low = torn([(1.05, 0.55), (0.62, 0.42), (0.18, 0.12)], 3, 0.05, 2)[:-1] + torn([(0.18, 0.12), (-0.38, -0.28), (-0.62, -0.50)], 5, 0.07, 3)[:-1] + torn([(-0.62, -0.50), (-0.80, -0.10), (-1.05, 0.08)], 8, 0.06, 3)
    poly = [(-1.05, 1.0), (1.05, 1.0)] + low
    cu = sorted([c for c in S.corners(0.5) if abs(c) < 1.06] + [-0.4, 0.4])
    fold = lambda u, v, off=0.0: S(u, v, off + 0.035 * math.sin(u * 5.2 + v * 4.0) * max(0, 1 - v))
    p.add(sheet(poly, fold, t=0.05, b=0.016, cu=cu, cv=[0.6, 0.2], back=True, step=0.3), "cloth", flat=0.82)
    mark = [(-0.50, 0.40)]
    p.add(sheet(at(star4(0.18, 0.31, 0.16), -0.56, 0.42, 1, 8), fold, t=0.014, b=0.004, off=0.048), "ivory")
    p.add(sheet(at(star4(0.05, 0.09, 0.3), -0.56, 0.42, 1, 8), fold, t=0.010, b=0.003, off=0.060), "cloth")
    p.add(line([(0.10, 0.22), (-0.30, -0.06), (-0.55, -0.26), (-0.66, -0.20), (-0.86, 0.10), (-1.02, 0.18)], fold, w=0.028, t=0.014, off=0.046, taper=[0.2, 1, 1, 0.8, 1, 0.5]), "ivory")
    lowb = torn([(1.05, 0.10), (0.55, 0.0), (0.05, -0.52)], 11, 0.07, 3)[:-1] + torn([(0.05, -0.52), (-0.40, -0.10), (-1.05, 0.36)], 13, 0.07, 4)
    poly = [(-1.05, 1.0), (1.05, 1.0)] + lowb
    foldb = lambda u, v, off=0.0: B(u, v, off + 0.035 * math.sin(u * 4.7 + v * 3.0 + 1) * max(0, 1 - v))
    p.add(sheet(poly, foldb, t=0.05, b=0.016, cu=sorted([c for c in B.corners(0.5) if abs(c) < 1.06] + [-0.4, 0.4]), cv=[0.6, 0.2], back=True, step=0.3), "cloth", flat=0.82)
    p.add(sheet(at(star4(0.20, 0.34, 0.16), 0.52, 0.42, 1, -8), foldb, t=0.014, b=0.004, off=0.048), "ivory")
    p.add(line([(1.0, 0.26), (0.60, 0.16), (0.22, -0.18), (0.02, -0.34), (-0.10, -0.24)], foldb, w=0.028, t=0.014, off=0.046, taper=[0.5, 1, 1, 1, 0.2]), "ivory")
    # over the shoulders' tops
    p.add(loft([Row(1.13, 0.80, 0.42, 0.2), Row(1.10, 1.06, 0.58, 0.2, kind="e"), Row(0.98, 1.13, 0.65, 0.2)], bottom=False), "cloth", flat=0.9)


@piece("rook_scarf", "torso", G, fit="neck")
def _(p):
    """rolls of scarf round the neck, higher behind"""
    for k, (y, rx, rz, r, tilt, ph) in enumerate(((1.02, 0.70, 0.58, 0.15, 0.10, 0.0), (1.17, 0.62, 0.53, 0.13, 0.16, 0.9), (1.08, 0.78, 0.66, 0.11, 0.20, 2.0))):
        P = []
        for i in range(18):
            a = 2 * math.pi * i / 18
            P.append((rx * math.sin(a), y + tilt * -math.cos(a) * 0.6 + 0.03 * math.sin(3 * a + ph) - 0.05 * max(0, math.cos(a)), -rz * math.cos(a) - 0.02))
        p.add(tube(P, r, 7, closed=True, flat=1.0, kind="f", radii=None), "cloth", flat=[0.9, 1.0, 0.82][k])


@piece("rook_straps", "torso", G)
def _(p):
    L = limb_rows("torso", 0.075)
    LO = limb_rows("torso", 0.17)
    F, B = LO.at("f"), LO.at("b")
    # over the right shoulder, down across
    for S, s in ((F, 1), (B, -1)):
        p.add(line([(s * 0.78, 1.0), (s * 0.60, 0.62), (s * 0.40, 0.20), (s * 0.20, -0.04)], S, w=0.085, t=0.04, off=-0.03), "leather", flat=0.88)
    for u, v in ((0.69, 0.80), (0.45, 0.30)):
        p.add(on(LO, buckle(0.24, 0.20, 0.05, 0.04), "f", u, v, 0.01, deg=-62), "steel")
    # two belts: one level, one slung to the hip
    p.add(band(-0.14, -0.32, 1.0, 0.5, 0.08), "leather", flat=0.88)
    p.add(band(-0.52, -0.72, 1.0, 0.5, 0.095, tilt=0.0).map(lambda q: q + V(0, q[0] * -0.17 - 0.0, 0)), "leather", flat=0.95)
    p.add(on(L, buckle(0.22, 0.24, 0.05, 0.045), "f", 0.12, -0.23, 0.02), "steel")
    p.add(on(L, buckle(0.30, 0.30, 0.06, 0.055), "f", -0.22, -0.40 - 0.02, 0.03), "steel")
    p.add(on(L, buckle(0.24, 0.22, 0.05, 0.045), "f", 0.66, -0.74, 0.03), "steel")
    p.add(on(L, buckle(0.20, 0.22, 0.05, 0.04), "b", 0.5, -0.23, 0.02), "steel")
    for x in (-0.6, -0.75, 0.40):
        p.add(on(L, gem((0, 0, 0), 0.03, 0.03, 0.02, 6), "f", x, -0.23, 0.01), "steel")


@piece("rook_pouch", "torso", G)
def _(p):
    L = limb_rows("torso", 0.10)
    for anchor, u, v, w, h in (("f", -0.66, -0.66, 0.44, 0.46), ("b", 0.62, -0.62, 0.40, 0.44)):
        b, f, c = pouch(w, h, 0.22, 0.55)
        for m, sl, k in ((b, "leather", 0.75), (f, "leather", 0.95), (c, "steel", 0.95)):
            p.add(on(L, m, anchor, u, v, 0.0), sl, flat=k)
        p.add(on(L, box(-w * 0.3, 0.02, -0.12, 0.05, h + 0.05, 0.26, 0.01), anchor, u, v, 0.0), "leather", flat=0.6)
        p.add(on(L, box(w * 0.3, 0.02, -0.12, 0.05, h + 0.05, 0.26, 0.01), anchor, u, v, 0.0), "leather", flat=0.6)


@piece("rook_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.80, 0.045, rows=[(0.3, 0.0), (0.1, 0.02), (0.05, 0.0, 0.0, "e")]), "main", flat=0.8)


@piece("rook_flap", "arm", G)
def _(p):
    """the mantle over the arm: torn, and it lifts with it"""
    L = Limb([(1.04, 0.575, 0.60, 0.16), (0.5, 0.62, 0.64, 0.18), (0.1, 0.65, 0.67, 0.18)])
    S = L.at("r")
    a, d, q = L.around(0.5)
    e = a + q + d + 0.35
    low = torn([(-e, 0.46), (-0.9, 0.34), (-0.3, 0.22), (0.3, 0.26), (0.9, 0.34), (e, 0.46)], 21, 0.12, 3)
    poly = low + [(e, 1.0), (-e, 1.0)]
    cu = sorted([c for c in S.corners(0.5)] + [0.0])
    p.add(sheet(poly, S, t=0.05, b=0.016, cu=cu, back=True), "cloth", flat=0.82)
    p.add(loft([Row(1.13, 0.44, 0.46, 0.16), Row(1.09, 0.57, 0.60, 0.18, kind="e"), Row(0.96, 0.63, 0.65, 0.18)], bottom=False), "cloth", flat=0.92)
    for u, dy in ((-0.2, 0.0), (0.24, 0.05)):
        p.add(line([(u, 0.95), (u * 1.3, 0.6), (u * 1.2, 0.35 + dy)], S, w=0.05, t=0.03, off=0.035, taper=[0.2, 1, 0.3]), "cloth", flat=0.95)


@piece("rook_bracer", "arm", G)
def _(p):
    p.add(cuff(0.12, -0.78, 0.075, 0.02, b=0.025), "steel", flat=0.84)
    L = Limb([(0.12, 0.575, 0.575, 0.13), (-0.78, 0.60, 0.60, 0.13)])
    p.add(band(0.16, 0.02, 0.5, 0.5, 0.125, b=0.035), "steel", flat=0.95)
    p.add(band(-0.60, -0.70, 0.5, 0.5, 0.135, b=0.03), "steel", flat=0.95)
    S = L.at("r")
    a, d, q = L.around(0)
    e = d + q
    cu = S.corners(0)
    # the elbow's winged plate and its star
    wing = [(-0.98, 0.10), (-0.62, 0.02), (-0.34, 0.20), (0.0, 0.34), (0.34, 0.20), (0.62, 0.02), (0.98, 0.10), (0.78, -0.16), (0.42, -0.24), (0.0, -0.40), (-0.42, -0.24), (-0.78, -0.16)]
    p.add(sheet(wing, S, t=0.07, b=0.03, off=0.03, cu=cu), "steel", flat=0.9)
    p.add(sheet(at(star4(0.30, 0.26, 0.24), 0, 0.0), S, t=0.03, b=0.028, off=0.09, puff=0.05), "steel", flat=1.0)
    for a in "fb":
        p.add(on(L, box(0, 0, -0.03, 0.10, 0.12, 0.06, 0.015), a, 0.0, -0.44, 0.01), "leather", flat=0.9)
        p.add(sheet([(-0.34, -0.52), (0.34, -0.52), (0.38, -0.28), (-0.38, -0.24)], L.at(a), t=0.03, b=0.014), "steel", flat=0.95)


RS = Skirt([(1.5, 1.07, 0.60), (1.05, 1.08, 0.61), (0.2, 1.22, 0.74)])


def rag(p, side):
    S = RS.S
    e = (lambda s, y: RS.f(s, y)) if side == "f" else (lambda s, y: RS.b(s, y))
    poly = ccw([e(0.10, 1.06), e(0.96, 1.06), e(1.18, 0.42), e(0.80, 0.52), e(0.50, 0.12), e(0.30, 0.34), e(0.16, 0.26)])
    cu = RS.cut(0.6)
    p.add(sheet(poly, S, t=0.045, b=0.014, cu=cu, cv=[0.7], back=True), "cloth", flat=0.82)
    p.add(border(poly, S, w=0.045, t=0.018, b=0.006, off=0.042, cu=cu, cv=[0.7]), "ivory", flat=0.95)


piece("rook_skirt_front", "leg", G, sway="tail")(lambda p: rag(p, "f"))
piece("rook_skirt_back", "leg", G, sway="tail")(lambda p: rag(p, "b"))


@piece("rook_side", "leg", G, sway="tail")
def _(p):
    low = torn([(-0.50, 0.36), (0.0, 0.10), (0.50, 0.40)], 31, 0.10, 3)
    p.add(sheet(low + [(0.40, 1.06), (-0.40, 1.06)], RS.S, t=0.04, b=0.012, off=-0.03, back=True), "cloth", flat=0.7)


@piece("rook_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.36, 0.035, rows=[(0.35, 0.01), (0.12, 0.05), (0.04, 0.07), (0.0, 0.03, 0.03, "e"), (-0.2, 0.03)]), "main", flat=0.8)
    L = limb_rows("leg", 0.05)
    for a in "fr":
        p.add(sheet([(-0.34, 0.10), (0.34, 0.10), (0.36, 0.42), (-0.36, 0.42)], L.at(a), t=0.03, b=0.014), "main", flat=0.92)


@piece("rook_boot", "leg", G)
def _(p):
    p.add(shaft(-0.06, -0.62, 0.06, 0.04), "main", flat=0.78)
    for a, b, o in ((-0.10, -0.24, 0.10), (-0.30, -0.44, 0.095), (-0.50, -0.62, 0.09)):
        p.add(band(a, b, 0.5, 0.5, o, b=0.025), "main", flat=0.95)
    up, so = boot_foot(-0.58, 0.06, 0.12, sole=0.15)
    p.add(up, "main", flat=0.8)
    p.add(so, "sole")
    p.add(loft([Row(-0.68, 0.40, 0.22, 0.1, 0, -0.50), Row(-0.72, 0.50, 0.26, 0.12, 0, -0.46, kind="e"), Row(-0.85, 0.585, 0.31, 0.13, 0, -0.42)], bottom=False), "main", flat=0.98)


# ── REDLINE (the ranger) ──────────────────────────────────────────────────────
G = "redline"
JL = limb_rows("torso", 0.055, [(1.0,), (-0.2, -0.01), (-1.0, 0.02)])


def feather(w, h):
    return [(0, 0), (w * 0.8, h * 0.18), (w, h * 0.5), (w * 0.72, h * 0.58), (w * 0.8, h * 0.72), (w * 0.4, h * 0.82), (0, h), (-w * 0.5, h * 0.80), (-w, h * 0.5), (-w * 0.8, h * 0.18)]


@piece("redline_jacket", "torso", G)
def _(p):
    p.add(shirt(0.055, rows=[(0.2, 0.0), (-0.3, -0.015)]), "main", flat=0.78)
    F, B = JL.at("f"), JL.at("b")
    # wrapped across: the overlap's edge in crimson, silver points along it
    p.add(sheet([(-0.92, 0.96), (0.30, 0.96), (0.10, 0.40), (-0.34, -0.25), (-0.92, -0.25)], F, t=0.045, b=0.015), "main", flat=0.92)
    p.add(line([(0.29, 0.95), (0.09, 0.40), (-0.35, -0.25)], F, w=0.028, t=0.026, off=0.035), "red", flat=0.95)
    for t in (0.22, 0.5, 0.78):
        q = lerp(V(0.17, 0.62), V(-0.30, -0.16), t)
        p.add(on(JL, gem((0, 0, 0), 0.05, 0.07, 0.04, turn=0), "f", q[0], q[1], 0.05), "silver")
    p.add(line([(-0.62, 0.86), (-0.50, 0.40), (-0.74, 0.05)], F, w=0.014, t=0.014, off=0.045), "glow")
    p.add(line([(0.62, 0.80), (0.46, 0.30), (0.70, -0.10)], F, w=0.014, t=0.014), "glow")
    p.add(sheet(at(spear(0.12, 0.42, 0.35), 0, 0.30), B, t=0.03, b=0.014), "main", flat=1.0)
    p.add(line([(0, 0.62), (0, 0.0)], B, w=0.02, t=0.012, off=0.03, taper=[0.2, 1, 0.2]), "glow")
    for s in (-1, 1):
        p.add(line([(s * 0.75, 0.75), (s * 0.35, 0.30), (s * 0.50, -0.20)], B, w=0.014, t=0.014), "glow")
    m, rim = stand_collar(0.32, 0.48, 0.55, gap=22, t=0.055, dip=0.06)
    p.add(m, "main", flat=0.9)
    p.add(crest_line(rim, 0.022, 5), "red")


@piece("redline_hood", "torso", G, fit="neck")
def _(p):
    m, rim, fn = hood_down(front=40, rim_y=1.34, rim_r=(0.86, 0.66), full=1.04, tip=0.16, sag=0.46, chest=0.72, nu=22, t=0.05)
    p.add(m, "main", flat=0.8)
    p.add(crest_line([V(*q) + V(0, 0.012, 0) for q in rim], 0.034, 6), "red")


@piece("redline_cape", "torso", G, sway="cape")
def _(p):
    """a short cloak off the drawing shoulder, split into long feather points"""
    def S(u, v, off=0.0):
        k = v / 2.3
        x = 0.30 + u * (1 + 0.30 * k) + 0.10 * k
        z = 0.66 + 0.10 * k + 0.05 * math.sin(u * 7) * k + 0.06 * (1 - ((u) / 0.85) ** 2)
        return V(x, 0.92 - v, z + off)

    low = [(0.80, 0.0), (0.82, 1.50), (0.62, 1.95), (0.50, 1.60), (0.34, 2.20), (0.18, 1.70), (-0.02, 2.05), (-0.16, 1.45), (-0.36, 1.66), (-0.50, 1.05), (-0.62, 0.0)]
    cu = [-0.3, 0.0, 0.3, 0.6]
    p.add(sheet(low, S, t=0.05, b=0.014, cu=cu, cv=[0.5, 1.0, 1.5], back=True), "main", flat=0.8)
    p.add(border(low, S, w=0.04, t=0.02, b=0.007, off=0.046, cu=cu, cv=[0.5, 1.0, 1.5], open_=None), "red", flat=0.95)
    for a, b in (((0.62, 0.2), (0.60, 1.7)), ((0.30, 0.2), (0.34, 1.95)), ((-0.05, 0.2), (0.0, 1.75))):
        p.add(line([a, b], S, w=0.012, t=0.014, off=0.046), "main", flat=1.0)


@piece("redline_belt", "torso", G)
def _(p):
    p.add(band(-0.42, -0.70, 1.0, 0.5, 0.08, b=0.025), "red", flat=0.85)
    p.add(band(-0.50, -0.62, 1.0, 0.5, 0.115), "leather", flat=0.95)
    L = limb_rows("torso", 0.10)
    p.add(on(L, sheet(spear(0.17, 0.22, 0.2), FRONT(0), t=0.07, b=0.03), "f", 0.0, -0.56, 0.02), "silver")
    p.add(on(L, gem((0, 0, 0), 0.07, 0.10, 0.05, turn=0), "f", 0.0, -0.56, 0.09), "glow")
    # the quiver's strap across the chest
    LO = limb_rows("torso", 0.115)
    for S, s in ((LO.at("f"), 1), (LO.at("b"), -1)):
        p.add(line([(s * -0.72, 1.0), (s * -0.25, 0.35), (s * 0.42, -0.45)], S, w=0.07, t=0.04), "leather", flat=0.9)
    p.add(on(LO, buckle(0.22, 0.2, 0.05, 0.04), "f", -0.22, 0.31, 0.03, deg=42), "silver")
    for u in (0.62, -0.62):
        b, f, c = pouch(0.26, 0.30, 0.16)
        for m, sl, k in ((b, "leather", 0.8), (f, "leather", 1.0), (c, "silver", 0.95)):
            p.add(on(L, m, "f", u, -0.66, 0.0), sl, flat=k)


@piece("redline_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.72, 0.05, rows=[(0.35, 0.0), (0.05, 0.02), (0.0, 0.0, 0.0, "e")]), "main", flat=0.8)
    L = limb_rows("arm", 0.055)
    for a in "frb":
        p.add(line([(-0.44, 0.30), (0.0, 0.20), (0.44, 0.30)], L.at(a), w=0.018, t=0.016, step=None), "red")


@piece("redline_bracer", "arm", G)
def _(p):
    """a long archer's guard, laced, with silver thorns"""
    p.add(cuff(-0.02, -0.80, 0.075, 0.015), "leather", flat=0.85)
    L = limb_rows("arm", 0.085)
    for y in (-0.10, -0.42, -0.72):
        p.add(band(y + 0.05, y - 0.05, 0.5, 0.5, 0.115), "main", flat=0.95)
    S = L.at("r")
    p.add(sheet([(-0.30, 0.02), (0.0, 0.20), (0.30, 0.02), (0.24, -0.62), (0.0, -0.86), (-0.24, -0.62)], S, t=0.07, b=0.03, off=0.02), "silver", flat=0.88)
    p.add(line([(0.0, 0.08), (0.0, -0.70)], S, w=0.035, t=0.02, off=0.085, taper=[0.2, 1, 1, 0.2]), "glow")
    for z in (-0.18, 0.18):
        p.add(lock(curve([(0.62, -0.02, z), (0.76, 0.16, z), (0.80, 0.36, z * 0.8)], 4), 0.13, 0.05, out=(1, 0, 0), peak=0.15, point=0.5), "silver")


@piece("redline_spaulder", "arm", G)
def _(p):
    """the bow arm's shoulder: three silver lames and their thorns"""
    SH = shoulder_shell([(0.15, 0.62, 0.62, 0.2, 0, 0.03), (0.55, 0.68, 0.66, 0.24, 0, 0.04), (0.92, 0.66, 0.64, 0.28, 0, 0.02), (1.16, 0.50, 0.50, 0.28, 0, -0.04), (1.30, 0.32, 0.32, 0.24, 0, -0.10)])
    S = SH.at("r")
    cu = [-1.2, -0.9, -0.62, -0.38, 0, 0.38, 0.62, 0.9, 1.2]
    for k, (y1, y0, tip, off, w) in enumerate(((0.62, 0.30, 0.10, 0.0, 1.45), (0.92, 0.58, 0.40, 0.03, 1.4), (1.30, 0.86, 0.70, 0.06, 1.25))):
        poly = [(-w, y1), (-w, y0 + 0.10), (-0.62, y0), (0.0, tip), (0.62, y0), (w, y0 + 0.10), (w, y1)]
        poly = [(max(-_reach(SH, y), min(_reach(SH, y), u)), y) for u, y in poly]
        p.add(sheet(poly, S, t=0.06, b=0.024, off=off, cu=cu, cv=[0.9, 1.1]), "main" if k == 1 else "silver", flat=0.86)
        if k == 1:
            p.add(line([(-0.62, y0 + 0.05), (0.0, tip + 0.06), (0.62, y0 + 0.05)], S, w=0.02, t=0.016, off=off + 0.055, cu=cu), "glow")
    p.add(sheet([(-0.31, -0.31), (0.31, -0.31), (0.31, 0.31), (-0.31, 0.31)], plane((-0.10, 1.33, 0), (1, 0, 0), (0, 0, -1)), t=0.05, b=0.03), "silver", flat=0.95)
    for z in (-0.34, 0.0, 0.34):
        p.add(lock(curve([(0.40, 1.05, z), (0.66, 1.26, z * 1.05), (0.72, 1.58, z * 0.9)], 4), 0.20, 0.08, out=(1, 0, 0), peak=0.15, point=0.5), "silver")
    p.add(on(SH, sheet(spear(0.10, 0.20, 0.2), FRONT(0), t=0.05, b=0.025), "r", 0.0, 0.92, 0.12), "glow")


def _reach(L, y):
    a, d, q = L.around(y)
    return a + a + q + d - 0.02


@piece("redline_tails", "leg", G, sway="tail")
def _(p):
    """crimson fletching hung from the belt at the hip and behind"""
    S = Skirt([(1.5, 1.09, 0.62), (1.05, 1.11, 0.64), (-0.4, 1.36, 0.88)])
    for c, y1, h, w, sl in ((S.f(0.80, 1.0), 1.02, 0.95, 0.20, "red"), (S.k(0.5, 1.0), 1.02, 1.30, 0.24, "main"), (S.b(0.66, 1.0), 1.02, 1.50, 0.24, "red"), (S.b(0.22, 1.0), 1.02, 1.15, 0.20, "main"), (S.k(0.36, 1.0), 1.03, 0.8, 0.17, "main")):
        poly = [(c[0] * 1.02 + x, y1 - y) for x, y in feather(w, h)]
        o = 0.05 if sl == "red" else 0.0
        p.add(sheet(poly, S.S, t=0.045, b=0.016, off=o, cv=3, cu=[c[0] * 1.02], back=True), sl, flat=0.85)
        p.add(line([(c[0] * 1.02, y1 - 0.05), (c[0] * 1.02, y1 - h * 0.92)], S.S, w=0.02, t=0.02, off=o + 0.04, taper=[1, 1, 0.3]), "silver" if sl == "red" else "red", flat=0.9)


@piece("redline_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.2, 0.03, rows=[(0.3, 0.0), (0.05, 0.02)]), "main", flat=0.8)
    L = limb_rows("leg", 0.05)
    p.add(band(0.52, 0.42, 0.5, 0.5, 0.06), "leather", flat=0.95)
    p.add(band(0.32, 0.22, 0.5, 0.5, 0.06), "leather", flat=0.95)


@piece("redline_boot", "leg", G)
def _(p):
    p.add(shaft(0.10, -0.66, 0.06, 0.05), "main", flat=0.8)
    L = limb_rows("leg", 0.10)
    S = L.at("f")
    p.add(sheet([(-0.34, -0.02), (-0.22, 0.10), (0.0, 0.34), (0.22, 0.10), (0.34, -0.02), (0.20, -0.44), (0.0, -0.58), (-0.20, -0.44)], S, t=0.07, b=0.03, off=0.0), "silver", flat=0.88)
    p.add(line([(0.0, 0.16), (0.0, -0.44)], S, w=0.03, t=0.018, off=0.065, taper=[0.2, 1, 1, 0.2]), "glow")
    for y in (-0.20, -0.46):
        p.add(band(y + 0.06, y - 0.06, 0.5, 0.5, 0.095), "leather", flat=0.95)
    up, so = boot_foot(-0.62, 0.06, 0.12, sole=0.14)
    p.add(up, "main", flat=0.8)
    p.add(so, "sole")
    p.add(line([(-0.40, -0.80), (0.40, -0.80)], limb_rows("leg", 0.15).at("f"), w=0.02, t=0.02, step=None), "red")

"""
EACH CLASS LINE'S OWN SHAPES (Looks.GEAR_LINES): three signature pieces a line, one for a beginner
(E, D), one for a proven Hunter (C, B), one for the best (A, S), worn with the ones before it: so a
line is told by its outline, and an S rank from an E across the street. Hunter/GarbSets LINES puts
them on. Slots: main (the top's cloth), trim, armor, metal, leather, glow, fur, bone.
"""
from parts import *
from piece import piece
from p_armor import CH, BIG, ROUND, CU, lames, _reach
from p_gear import tuft_ring

L0 = limb_rows("torso", 0.115)
B0 = L0.at("b")
F0 = L0.at("f")


def l_(name, limb, **kw):
    kw.setdefault("group", "l_" + name)
    return piece("l_" + name, limb, **kw)


def blade(p, path, w, h, out, slot="metal", flat=0.92, **kw):
    kw.setdefault("root", 0.85)
    kw.setdefault("peak", 0.2)
    kw.setdefault("point", 0.7)
    p.add(lock(curve(path, 3), w, h, out=out, **kw), slot, flat=flat)


def cloth(p, poly, S, slot="main", trim="trim", w=0.04, cu=None, cv=3, flat=0.86, t=0.045):
    p.add(sheet(poly, S, t=t, b=0.013, cu=cu, cv=cv, back=True), slot, flat=flat)
    if trim:
        p.add(border(poly, S, w=w, t=0.02, b=0.007, off=t - 0.004, cu=cu, cv=cv), trim, flat=0.95)


def hoop(c, r, ax=(0, 0, 1), k=0.03, n=20, m=5):
    c, ax = V(*c), unit(V(*ax))
    e1 = unit(np.cross(ax, V(0.3, 1, 0.2)))
    e2 = np.cross(ax, e1)
    return tube([c + (e1 * math.cos(t) + e2 * math.sin(t)) * r for t in np.linspace(0, 2 * math.pi, n, endpoint=False)], k, m, closed=True)


def shard(c, w, h, d=0.05, tilt=0.0):
    g = gem((0, 0, 0), w, h, d, turn=0)
    return g.add(gem((0, 0, 0), w, h, d, turn=0).rot("y", 180)).rot("z", tilt).move(*c)


def beads(path, r, n):
    m = Mesh()
    P = np.array(curve(path, 6))
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    for t in np.linspace(0, d[-1], n):
        c = [np.interp(t, d, P[:, k]) for k in range(3)]
        m.add(tube([(c[0], c[1] + r * k, c[2]) for k in (0.98, 0.45, -0.45, -0.98)], r, 6, radii=[0.4, 0.95, 0.95, 0.4]))
    return m


# ══ FIGHTER ═══════════════════════════════════════════════════════════════════
@l_("knight1", "leg", sway="tail")
def _(p):
    S = Skirt([(1.5, 1.10, 0.67), (1.05, 1.12, 0.70), (-0.3, 1.26, 0.86)])
    for a, k in (("f", 1), ("b", -1)):
        q = [(0.0, 1.06), (k * 0.50, 1.06), (k * 0.54, 0.12), (k * 0.27, -0.06), (0.0, 0.12)]
        cloth(p, q, S.L.at(a), "main", "trim", 0.05)


@l_("knight2", "arm")
def _(p):
    """a heater shield strapped over the shoulder"""
    N = plane((0.80, 0.0, 0.0), (0, 0, -1), (0, 1, 0))
    q = [(-0.62, 1.22), (0.0, 1.32), (0.62, 1.22), (0.62, 0.52), (0.36, 0.0), (0.0, -0.28), (-0.36, 0.0), (-0.62, 0.52)]
    p.add(sheet(q, N, t=0.09, b=0.03, puff=0.07, back=True), "main", flat=0.92)
    p.add(border(q, N, w=0.09, t=0.06, b=0.024, off=0.07), "metal", flat=0.9)
    p.add(sheet(at(star4(0.30, 0.46, 0.2), 0, 0.56), N, t=0.05, b=0.02, off=0.13), "trim")
    p.add(band(0.86, 0.72, 0.5, 0.5, 0.10), "leather")


@l_("knight3", "torso", sway=None)
def _(p):
    """two lances with split pennons behind the shoulders"""
    for s in (-1, 1):
        a, b = V(s * 0.30, -0.5, 0.72), V(s * 1.05, 2.35, 0.86)
        p.add(tube([a, b], 0.045, 6), "leather")
        d = unit(b - a)
        blade(p, [b, b + d * 0.16, b + d * 0.46], 0.18, 0.06, (0, 0, 1), "metal", root=1, peak=0.1)
        p.add(hoop(b, 0.075, d, 0.03, 8, 5), "metal")
        S = free(lambda u, v, s=s, b=b: (b[0] - s * 0.03 + s * u + v * -s * 0.25, b[1] - 0.12 - v - 0.10 * math.sin(u * 5), b[2] + 0.04 + 0.05 * math.sin(u * 6)))
        cloth(p, [(0, 0), (0.95, 0.10), (0.62, 0.30), (0.95, 0.52), (0, 0.62)], S, "main", "trim", 0.04, cu=4)


@l_("duelist1", "torso")
def _(p):
    """a haori worn off one shoulder: it hangs from the other in deep folds, before and behind, its
    thick collar rolled back across the chest and down the side"""
    S = Limb([(1.0, 1.10, 0.63, 0.2), (0.3, 1.13, 0.69, 0.22), (-1.0, 1.20, 0.80, 0.25)])

    def hung(side, k):
        A = S.at(side)

        def fn(u, v, off=0.0):
            # (gathered at the shoulder, the folds open toward the hem and lean with the cloth)
            d = (1.0 - v) / 2.0
            w = 0.5 + 0.5 * math.sin((u * k + 0.28 * d) * 15.0)
            return A(u, v, off + 0.02 + (0.012 + 0.085 * d) * w)
        return fn
    F, B = hung("f", -1), hung("b", 1)
    cu = lambda a, b: list(np.arange(a, b, 0.105))
    F_ = [(-1.12, 0.98), (-0.62, 1.0), (-0.40, 0.62), (-0.34, 0.10), (-0.46, -0.52), (-0.66, -1.0), (-0.90, -1.06), (-1.12, -1.02)]
    p.add(sheet(F_, F, t=0.06, b=0.018, cu=cu(-1.05, -0.36), cv=5, back=True), "main", flat=0.86)
    B_ = [(1.12, 0.98), (0.10, 1.0), (-0.28, 0.66), (-0.40, 0.10), (-0.22, -0.52), (0.06, -0.98), (0.55, -1.06), (1.12, -1.02)]
    p.add(sheet(B_, B, t=0.06, b=0.018, cu=cu(-0.34, 1.08), cv=5, back=True), "main", flat=0.86)
    # over the shoulder, and the roll of the collar
    p.add(box(-0.80, 1.03, 0.02, 0.62, 0.11, 1.34, 0.05), "main", flat=0.92)
    A, Z = S.at("f"), S.at("b")
    roll = [A(-0.58, 1.0, 0.09), A(-0.36, 0.60, 0.13), A(-0.30, 0.10, 0.14), A(-0.42, -0.52, 0.15), A(-0.62, -0.98, 0.15)]
    p.add(tube(curve([tuple(q) for q in roll], 4), 0.085, 7, radii=[0.8, 1.1, 1.15, 1.05, 0.7]), "trim", flat=0.94)
    p.add(tube(curve([(-0.54, 1.08, -0.60), (-0.50, 1.15, 0.0), (-0.36, 1.10, 0.56), tuple(Z(0.0, 0.92, 0.11)), tuple(Z(-0.30, 0.62, 0.13)), tuple(Z(-0.41, 0.10, 0.14))], 4), 0.085, 7, radii=[0.8, 1.1, 1.1, 1.0, 0.7]), "trim", flat=0.94)
    # its hem, turned up in the other colour
    for side, q in ((F, [(-1.10, -0.97), (-0.90, -1.01), (-0.68, -0.95)]), (B, [(1.10, -0.97), (0.55, -1.01), (0.08, -0.93)])):
        a, b = min(q)[0], max(q)[0]
        p.add(line(q, side, w=0.09, t=0.022, off=0.056, cu=cu(a + 0.03, b)), "trim", flat=0.95)
    # the cord that holds it, over the bare shoulder
    p.add(tube(curve([(-0.40, 0.66, -0.80), (0.10, 0.52, -0.72), (0.62, 0.24, -0.68), (0.98, -0.02, -0.52)], 3), 0.036, 6), "trim")
    p.add(gem((0, 0, 0), 0.08, 0.08, 0.07, 8).move(*A(-0.35, 0.60, 0.24)), "trim")
    p.add(tube(curve([(-0.40, 0.56, 0.84), (0.10, 0.50, 0.76), (0.70, 0.20, 0.70), (0.98, -0.02, 0.52)], 3), 0.036, 6), "trim")


@l_("duelist2", "arm")
def _(p):
    """a long hanging sleeve, slit open"""
    p.add(loft([Row(1.05, 0.52, 0.52, 0.12), Row(1.0, 0.60, 0.60, 0.14, kind="e"), Row(0.2, 0.62, 0.66, 0.15), Row(-0.86, 0.70, 0.94, 0.16), Row(-0.90, 0.67, 0.91, 0.16, kind="e")], bottom=False, hem=(0.045, 0.5)), "main", flat=0.86)
    p.add(loft([Row(-0.72, 0.66, 0.88, 0.16), Row(-0.72, 0.70, 0.92, 0.16, kind="e"), Row(-0.74, 0.715, 0.945, 0.16, kind="e"), Row(-0.90, 0.73, 0.975, 0.16), Row(-0.92, 0.70, 0.95, 0.16, kind="e"), Row(-0.92, 0.62, 0.86, 0.16, kind="e")], top=False, bottom=False), "trim", flat=0.95)
    L = Limb([(1.0, 0.60, 0.60, 0.14), (0.2, 0.62, 0.66, 0.15), (-0.9, 0.70, 0.94, 0.16)])
    p.add(sheet(at(star4(0.20, 0.30, 0.25), 0, 0.34), L.at("r"), t=0.02, b=0.007), "trim")


@l_("duelist3", "torso", sway="ribbon")
def _(p):
    """a great knotted sash behind, its ends down to the ankles"""
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.10 + u * 0.85), -0.42 + (v - 0.5) * (0.24 + 0.62 * u) + 0.20 * u, 0.70 + 0.20 * math.sin(math.pi * u)))
        cloth(p, [(0, 0), (1, 0), (1.08, 0.5), (1, 1), (0, 1)], S, "trim", "metal", 0.035, cu=3, cv=[0.5])
        T = free(lambda u, v, s=s: (s * (0.16 + 0.22 * v) + u, -0.50 - v, 0.72 + 0.16 * v + 0.05 * math.sin(v * 4)))
        cloth(p, [(-0.20, 0), (0.20, 0), (0.27, 2.0), (0.0, 1.78), (-0.27, 2.0)], T, "trim", "metal", 0.035, cv=5)
    p.add(box(0, -0.42, 0.80, 0.26, 0.36, 0.20, 0.06), "trim", flat=0.95)


@l_("raider1", "arm")
def _(p):
    lames(p, ROUND, [(1.24, 0.52, 0.42, 0.02)], 1.3, "leather", None, 0.06)
    tuft_ring(p, [((o[0] * 0.60, 1.10, o[1] * 0.60), (o[0], 0.6, o[1])) for o in [(math.sin(a), -math.cos(a)) for a in np.radians(np.arange(0, 360, 30))]], "fur", 0.40, 0.15, 0.36, 5)
    for u in (-0.45, 0.0, 0.45):
        o = ROUND.at("r")(u, 0.58, 0.08)
        blade(p, [o, o + V(0.05, -0.12, 0), o + V(0.0, -0.32, 0)], 0.12, 0.05, (1, 0, 0), "bone", root=1, peak=0.05)


@l_("raider2", "torso")
def _(p):
    """a beast's skull on the belt, a chain across, a bone collar"""
    p.add(on(L0, boxy(0.20, -0.20, 0.25, 0.10, 0.10, 0.05).move(0, 0, -0.10), "f", 0, -0.62), "bone", flat=0.95)
    for s in (-1, 1):
        p.add(on(L0, box(s * 0.11, 0.03, -0.21, 0.10, 0.09, 0.03, 0.02), "f", 0, -0.62), "dark")
        o = F0(s * 0.22, -0.54, 0.12)
        blade(p, [o, o + V(s * 0.22, 0.04, -0.03), o + V(s * 0.36, 0.26, -0.04)], 0.15, 0.06, (0, 0, -1), "bone", root=1, peak=0.1)
        for k in range(3):
            o = F0(s * (0.36 + 0.17 * k), 0.92 - 0.05 * k, 0.06)
            blade(p, [o, o + V(0, -0.12, -0.05), o + V(-s * 0.03, -0.36 + 0.05 * k, -0.04)], 0.13, 0.06, (0, 0, -1), "bone", root=0.9, peak=0.1)
    P = [F0(x, y, 0.09) for x, y in ((-0.80, 0.70), (-0.40, 0.28), (0.10, 0.04), (0.60, -0.10), (0.92, -0.10))]
    p.add(beads([tuple(q) for q in P], 0.062, 14), "metal")


@l_("raider3", "arm")
def _(p):
    """a horned skull for a shoulder"""
    p.add(boxy(1.44, 0.86, 0.60, 0.56, 0.24, 0.12, rows=[(0.5, 0.05, 0.04)]), "bone", flat=0.9)
    p.add(boxy(1.12, 0.62, 0.26, 0.30, 0.10, 0.06).move(0.60), "bone", flat=0.97)
    for z in (-1, 1):
        p.add(box(0.63, 1.16, z * 0.27, 0.10, 0.16, 0.20, 0.04), "dark")
        p.add(gem((0, 0, 0), 0.06, 0.05, 0.04, 6).rot("y", 90).move(0.69, 1.16, z * 0.27), "glow")
        P = curve([(0.10, 1.26, z * 0.52), (0.34, 1.46, z * 0.86), (0.48, 1.86, z * 0.94), (0.30, 2.24, z * 0.72)], 4)
        p.add(tube(P, 0.14, 7, radii=[1, 0.92, 0.64, 0.05]), "bone", flat=0.88)


# ══ MAGE ══════════════════════════════════════════════════════════════════════
@l_("arcanist1", "torso")
def _(p):
    for k, (y, x) in enumerate(((-0.58, 0.05), (-0.36, -0.05))):
        for a, b, r, sl in ((-0.62, 0.62, 0.13, "paper"), (-0.70, -0.60, 0.155, "leather"), (0.60, 0.70, 0.155, "leather"), (-0.12, 0.12, 0.145, "trim")):
            p.add(tube([(x + a, y, 0.78), (x + b, y, 0.78)], r, 8), sl, flat=0.9)


@l_("arcanist2", "torso")
def _(p):
    """a tall winged collar and a pointed shawl"""
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.50 + 0.40 * v + 0.20 * u), 0.92 + v * (0.85 - 0.25 * u), -0.42 + 1.0 * u + 0.10 * v))
        cloth(p, [(0, 0), (1, 0), (1.0, 0.72), (0.42, 1.0), (0.0, 0.66)], S, "main", "trim", 0.05, cu=[0.33, 0.66], cv=[0.5])
    ML = Limb([(1.0, 1.12, 0.64, 0.2), (0.0, 1.22, 0.78, 0.24)])
    for a in "fb":
        q = [(-1.04, 0.99), (1.04, 0.99), (1.02, 0.42), (0.62, 0.62), (0.36, 0.16), (0.0, 0.50), (-0.36, 0.16), (-0.62, 0.62), (-1.02, 0.42)]
        S = ML.at(a)
        cloth(p, q, S, "main", "trim", 0.035, cu=[c for c in S.corners(0.5) if abs(c) < 1.04], cv=[0.7])
    p.add(on(limb_rows("torso", 0.2), gem((0, 0, 0), 0.12, 0.16, 0.08, turn=0), "f", 0, 0.80), "glow")


@l_("arcanist3", "torso")
def _(p):
    """a wheel of runes turning behind the back"""
    c = V(0, 0.72, 1.02)
    p.add(hoop(c, 1.18, k=0.035, n=28), "glow")
    p.add(hoop(c, 0.94, k=0.022, n=24, m=4), "trim")
    for i in range(12):
        a = 2 * math.pi * i / 12
        q = c + V(math.sin(a), math.cos(a), 0) * 1.06
        p.add(shard(q, 0.05, 0.10, 0.03, -math.degrees(a)), "glow" if i % 3 else "trim")
        if i % 3 == 0:
            blade(p, [c + V(math.sin(a), math.cos(a), 0) * 1.16, c + V(math.sin(a), math.cos(a), 0) * 1.34, c + V(math.sin(a), math.cos(a), 0) * 1.62], 0.22, 0.05, (0, 0, 1), "trim", root=1, peak=0.1)


@l_("spellblade1", "torso", sway="cape")
def _(p):
    def S(u, v, off=0.0):
        return V(-0.62 + u * (1 + 0.2 * v), 1.02 - v, 0.68 + 0.08 * v + 0.04 * math.cos(u * 14) + off)
    cloth(p, [(-0.52, 0), (0.50, 0), (0.46, 1.10), (0.0, 1.42), (-0.52, 1.30)], S, cu=[-0.3, -0.1, 0.1, 0.3])


@l_("spellblade2", "arm")
def _(p):
    """a shoulder of mana crystal"""
    lames(p, BIG, [(0.62, 0.20, 0.06, 0.0)], 1.4, "armor", "trim", 0.055)
    for (x, y, z, dx, dy, dz, L, w) in ((0.10, 1.02, -0.26, 0.35, 1.0, -0.2, 0.90, 0.32), (0.28, 0.96, 0.10, 0.75, 0.9, 0.05, 0.95, 0.34), (0.08, 1.02, 0.34, 0.30, 1.0, 0.45, 0.70, 0.28), (0.46, 0.82, -0.20, 1.0, 0.45, -0.25, 0.66, 0.26), (0.44, 0.80, 0.30, 1.0, 0.4, 0.4, 0.56, 0.24)):
        c, d = V(x, y, z), unit(V(dx, dy, dz))
        blade(p, [c - d * 0.1, c + d * L * 0.5, c + d * L], w, w * 0.4, (1, 0, 0.3), "glow", root=0.8, peak=0.35, point=0.2, flat=0.9)


@l_("spellblade3", "torso")
def _(p):
    """four blades of light in a fan behind"""
    for s in (-1, 1):
        for a, L in ((24, 1.75), (58, 1.45)):
            d = V(s * math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
            n = V(d[1], -d[0], 0)
            c = V(0, 0.35, 0.92) + d * 0.62
            q = [c, c + d * L * 0.55, c + d * L]
            p.add(lock(q, 0.24, 0.05, out=(0, 0, 1), root=0.75, peak=0.5, point=0.5), "glow", flat=0.95)
            p.add(tube([c - n * 0.24, c + n * 0.24], 0.05, 5), "trim")
            p.add(tube([c, c - d * 0.32], 0.045, 5), "metal")


@l_("sage1", "torso")
def _(p):
    P = [(math.sin(a) * 0.74, 1.02 - 0.62 * max(0, math.cos(a)) ** 1.5, -math.cos(a) * 0.62 - 0.10 * max(0, math.cos(a))) for a in np.linspace(-math.pi, math.pi, 13)]
    p.add(beads(P, 0.095, 24), "wood", flat=0.95)
    p.add(tube([(0, 0.32, -0.76), (0, 0.10, -0.76)], 0.035, 5), "trim")
    p.add(shard((0, 0.02, -0.77), 0.09, 0.14, 0.06), "glow")


@l_("sage2", "arm")
def _(p):
    """paper talismans hung from the sleeve"""
    L = limb_rows("arm", 0.12)
    p.add(band(0.10, -0.02, 0.5, 0.5, 0.13), "trim")
    for a, u in (("r", -0.32), ("r", 0.0), ("r", 0.32), ("f", 0.1), ("b", 0.0)):
        S = L.at(a)
        T = lambda x, y, off=0.0, S=S, u=u: S(u + x, y, off + 0.05 * (0.04 - y) * 1.2)
        p.add(sheet([(-0.11, 0.02), (0.11, 0.02), (0.11, -0.72), (-0.11, -0.72)], T, t=0.018, b=0.005, cv=2, back=True), "paper", flat=0.95)
        for y in (-0.14, -0.30, -0.46):
            p.add(line([(-0.05, y), (0.0, y - 0.06), (0.05, y)], T, w=0.014, t=0.008, off=0.018), "trim")


@l_("sage3", "torso")
def _(p):
    """a scholar's tall back frame: scrolls and an arc of floating pages"""
    for i in range(9):
        a = math.radians(-76 + 19 * i)
        c = V(math.sin(a) * 1.42, 0.55 + math.cos(a) * 1.30, 0.92)
        m = sheet([(-0.13, -0.24), (0.13, -0.24), (0.13, 0.24), (-0.13, 0.24)], plane((0, 0, 0), (1, 0, 0), (0, 1, 0)), t=0.022, b=0.006, back=True)
        m.rot("z", -math.degrees(a)).move(*c)
        p.add(m, "paper", flat=0.98)
        g = sheet(at(star4(0.07, 0.13, 0.25), 0, 0), plane((0, 0, 0), (1, 0, 0), (0, 1, 0)), t=0.012, b=0.004, off=0.022)
        p.add(g.rot("z", -math.degrees(a)).move(*c), "glow")


# ══ ASSASSIN ══════════════════════════════════════════════════════════════════
@l_("shadow1", "torso")
def _(p):
    for k, (y, r, t) in enumerate(((1.03, 0.74, 0.13), (1.16, 0.68, 0.11))):
        P = [(math.sin(a) * r, y + 0.04 * math.sin(3 * a + k), -math.cos(a) * r * 0.82) for a in np.linspace(0, 2 * math.pi, 14, endpoint=False)]
        p.add(tube(P, t, 6, closed=True, flat=0.85), "trim", flat=0.9)
    p.add(box(0.36, 1.0, 0.66, 0.22, 0.24, 0.18, 0.06), "trim")


@l_("shadow_tail", "torso", sway="cape")
def _(p):
    for x, L, z in ((0.26, 1.7, 0.72), (0.46, 1.35, 0.76)):
        S = free(lambda u, v, x=x, z=z: (x + u + 0.10 * v, 1.0 - v, z + 0.22 * v + 0.06 * math.sin(v * 4)))
        cloth(p, [(-0.13, 0), (0.13, 0), (0.20, L), (0.02, L - 0.22), (-0.18, L + 0.05)], S, "trim", None, cv=4)


@l_("shadow2", "arm")
def _(p):
    """dark feathers of steel down one shoulder"""
    p.add(dome_cap(BIG, 1.18, 0.12, 0.04), "armor", flat=0.9)
    S = BIG.at("r")
    for k in range(4):
        y = 1.18 - k * 0.27
        n = 5 - (k % 2)
        for i in range(n):
            u = (i - (n - 1) / 2) * 0.42
            q = [(u - 0.19, y), (u - 0.20, y - 0.24), (u + 0.02, y - 0.56 - 0.05 * k), (u + 0.20, y - 0.20), (u + 0.19, y)]
            p.add(sheet(q, S, t=0.045, b=0.022, off=0.018 * (4 - k), cu=CU), "armor" if (i + k) % 2 else "main", flat=0.9)
    p.add(line([(-1.0, 1.10), (-0.5, 1.0), (0, 0.92), (0.5, 1.0), (1.0, 1.10)], S, w=0.02, t=0.03, off=0.11, cu=CU), "glow")


@l_("shadow3", "torso", sway="cape")
def _(p):
    """two long torn wings of cloth"""
    for s in (-1, 1):
        S = free(lambda u, v, s=s: (s * (0.22 + u * (0.62 + 0.55 * v)), 1.08 - v * 1.0 + 0.55 * u * (1 - v * 0.45), 0.72 + 0.35 * u + 0.12 * v))
        q = [(0, 0), (0.55, -0.10), (1.05, -0.32), (1.0, 0.55), (1.18, 1.15), (0.80, 1.05), (0.86, 1.90), (0.50, 1.55), (0.44, 2.45), (0.20, 1.85), (0.0, 2.20)]
        cloth(p, q, S, "main", "glow", 0.022, cu=[0.33, 0.66], cv=[0.5, 1.0, 1.5])


@l_("phantom1", "torso")
def _(p):
    ML = Limb([(1.0, 1.12, 0.63, 0.2), (-0.3, 1.22, 0.76, 0.24)])
    for a, sd in (("f", 3), ("b", 9)):
        S = ML.at(a)
        low = torn([(1.05, 0.45), (0.5, 0.18), (0.0, -0.12), (-0.5, 0.14), (-1.05, 0.40)], sd, 0.18, 3)
        cloth(p, [(-1.05, 0.99), (1.05, 0.99)] + low, S, "main", None, cu=[c for c in S.corners(0.5) if abs(c) < 1.05] + [0.0], cv=[0.6])


@l_("phantom2", "arm")
def _(p):
    """a forearm bound in chain, hooked blades along it"""
    L = limb_rows("arm", 0.11)
    P = []
    for i in range(34):
        t = i / 33
        P.append(tuple(L.point(t * 3 * 3.9, 0.02 - 0.72 * t, 0.04)))
    p.add(beads(P, 0.062, 34), "metal")
    for y in (-0.06, -0.34, -0.62):
        o = L.at("r")(0, y, 0.03)
        blade(p, [o, o + V(0.20, 0.05, 0), o + V(0.36, 0.32, 0)], 0.20, 0.06, (0, 0, 1), "metal", root=1, peak=0.1)


@l_("phantom3", "torso")
def _(p):
    """a jagged crown of a collar, cold light inside it"""
    for i, a in enumerate(np.arange(40, 321, 20)):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        k = 1 - abs(a - 180) / 180
        b = V(s * 0.78, 0.96, -c * 0.62)
        up = 0.45 + 0.75 * k + 0.18 * (i % 2)
        o = V(s, 0, -c * 0.8)
        blade(p, [b, b + V(0, up * 0.5, 0) + o * 0.22, b + V(0, up, 0) + o * 0.18], 0.34, 0.06, tuple(o), "armor", root=0.9, peak=0.2, point=0.4)
        if i % 2:
            blade(p, [b - o * 0.06, b + V(0, up * 0.36, 0) + o * 0.08, b + V(0, up * 0.8, 0) + o * 0.06], 0.16, 0.05, tuple(-o), "glow", root=0.8, peak=0.3, point=0.4)


@l_("agent1", "torso")
def _(p):
    for s in (-1, 1):
        for a in "fb":
            p.add(line([(s * 0.44, 1.0), (s * 0.60, 0.45), (s * 0.94, 0.10)], L0.at(a), w=0.05, t=0.03), "leather")
        p.add(box(s * 0.44, 1.05, 0, 0.11, 0.05, 1.22, 0.015), "leather")
    p.add(on(L0, box(0, 0, -0.07, 0.22, 0.42, 0.14, 0.03), "f", 0.72, 0.18, deg=10), "leather", flat=0.8)
    p.add(on(L0, box(0, 0.16, -0.06, 0.12, 0.24, 0.10, 0.025), "f", 0.72, 0.36, deg=10), "metal")
    p.add(on(L0, box(0, 0, -0.045, 0.15, 0.26, 0.09, 0.02), "f", -0.58, 0.60), "dark")
    p.add(tube([F0(-0.52, 0.72, 0.06), F0(-0.50, 0.98, 0.05), V(-0.44, 1.14, -0.40)], 0.02, 5), "dark")


@l_("agent2", "arm")
def _(p):
    L = limb_rows("arm", 0.10)
    q = [(-0.44, 1.02), (0.44, 1.02), (0.50, 0.72), (0.34, 0.12), (-0.34, 0.12), (-0.50, 0.72)]
    p.add(sheet(q, L.at("r"), t=0.10, b=0.04), "armor", flat=0.9)
    p.add(sheet([(x * 0.66, 0.58 + (y - 0.58) * 0.62) for x, y in q], L.at("r"), t=0.035, b=0.016, off=0.095), "main", flat=0.95)
    p.add(line([(-0.24, 0.80), (0.24, 0.80)], L.at("r"), w=0.022, t=0.02, off=0.13), "glow")
    p.add(line([(-0.24, 0.36), (0.24, 0.36)], L.at("r"), w=0.022, t=0.02, off=0.13), "glow")
    p.add(boxy(1.14, 0.98, 0.54, 0.54, 0.14, 0.05), "armor", flat=0.95)


@l_("agent3", "torso")
def _(p):
    """a slim flight pack, two folded fins"""
    p.add(boxy(0.86, -0.42, 0.46, 0.16, 0.08, 0.05).move(0, 0, 0.78), "armor", flat=0.86)
    p.add(sheet([(-0.24, -0.20), (0.24, -0.20), (0.30, 0.40), (0.0, 0.64), (-0.30, 0.40)], plane((0, 0, 0.93), (1, 0, 0), (0, 1, 0)), t=0.05, b=0.025), "main", flat=0.95)
    p.add(line([(0, -0.10), (0, 0.46)], plane((0, 0, 0.98), (1, 0, 0), (0, 1, 0)), w=0.03, t=0.02), "glow")
    for s in (-1, 1):
        q = [(0.0, 0.0), (0.72, 0.86), (0.95, 1.40), (0.66, 0.40), (0.42, -0.62), (0.0, -0.34)]
        N = plane((s * 0.42, 0.25, 0.82), unit(V(s, 0, 0.35)), (0, 1, 0))
        p.add(sheet(q, N, t=0.06, b=0.02, back=True), "armor", flat=0.92)
        p.add(border(q, N, w=0.035, t=0.02, b=0.008, off=0.055), "glow")
        p.add(tube([(s * 0.26, -0.44, 0.80), (s * 0.26, -0.66, 0.84)], 0.11, 7, radii=[0.8, 1.1]), "metal")


# ══ TANKER ════════════════════════════════════════════════════════════════════
@l_("bulwark1", "arm")
def _(p):
    N = plane((0.74, 0.46, 0.0), (0, 0, -1), (0, 1, 0))
    o = [(0.52 * math.cos(t), 0.52 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
    p.add(sheet(o, N, t=0.08, b=0.03, puff=0.09, back=True), "wood", flat=0.9)
    p.add(border(o, N, w=0.08, t=0.05, b=0.02, off=0.06), "metal", flat=0.9)
    p.add(gem((0, 0, 0), 0.15, 0.15, 0.12, 8).rot("y", 90).scale(-1).move(0.90, 0.46, 0), "metal")
    p.add(band(0.52, 0.40, 0.5, 0.5, 0.09), "leather")


@l_("bulwark2", "torso")
def _(p):
    """hooped plates round the belly, a door of a belt"""
    for k in range(3):
        y = 0.0 - k * 0.22
        w = 0.17 + 0.02 * k
        p.add(band(y, y - 0.20, 1.0, 0.5, w, b=0.05), "armor", flat=0.88)
        p.add(band(y - 0.15, y - 0.20, 1.0, 0.5, w + 0.02, b=0.012), "trim", flat=0.92)
    p.add(on(limb_rows("torso", 0.19), boxy(0.26, -0.30, 0.34, 0.09, 0.05, 0.04).move(0, 0, -0.06), "f", 0, -0.58), "trim", flat=0.92)
    p.add(on(limb_rows("torso", 0.28), gem((0, 0, 0), 0.15, 0.17, 0.08, turn=0), "f", 0, -0.60), "glow")


@l_("bulwark3", "arm")
def _(p):
    """a tower shield's half standing on each shoulder"""
    N = plane((0.78, 0.0, 0.0), unit(V(0, 0, -1)), unit(V(-0.10, 1, 0)))
    q = [(-0.72, 0.10), (-0.80, 1.44), (-0.44, 1.86), (0.0, 2.02), (0.44, 1.86), (0.80, 1.44), (0.72, 0.10), (0.0, -0.22)]
    p.add(sheet(q, N, t=0.13, b=0.045, puff=0.06, back=True), "armor", flat=0.88)
    p.add(border(q, N, w=0.12, t=0.07, b=0.03, off=0.11, back=False), "trim", flat=0.88)
    p.add(sheet([(0, 0.30), (0.20, 0.80), (0.24, 1.26), (0, 1.66), (-0.24, 1.26), (-0.20, 0.80)], N, t=0.06, b=0.03, off=0.16), "trim", flat=0.95)
    p.add(line([(0, 0.52), (0, 1.44)], N, w=0.04, t=0.03, off=0.215, taper=[0.2, 1, 0.2]), "glow")
    p.add(boxy(1.36, 0.92, 0.62, 0.60, 0.14, 0.08).move(-0.02), "armor", flat=0.9)


@l_("riot1", "torso")
def _(p):
    for y in (0.30, -0.42):
        p.add(band(y + 0.07, y - 0.07, 1.0, 0.5, 0.165, b=0.02), "glow", flat=0.95)
    for s in (-1, 1):
        p.add(on(limb_rows("torso", 0.16), box(0, 0, -0.03, 0.44, 0.16, 0.06, 0.02), "b", s * 0.0, 0.62), "trim") if s == 1 else None


@l_("riot2", "arm")
def _(p):
    """square padded plates: shoulder, elbow, forearm"""
    p.add(boxy(1.24, 0.60, 0.66, 0.64, 0.14, 0.08), "armor", flat=0.88)
    p.add(boxy(0.54, 0.24, 0.62, 0.60, 0.12, 0.06), "armor", flat=0.82)
    L = limb_rows("arm", 0.10)
    p.add(sheet([(-0.42, 0.06), (0.42, 0.06), (0.46, -0.10), (0.38, -0.78), (-0.38, -0.78), (-0.46, -0.10)], L.at("r"), t=0.12, b=0.045), "armor", flat=0.92)
    for y in (-0.22, -0.40, -0.58):
        p.add(line([(-0.24, y), (0.24, y)], L.at("r"), w=0.03, t=0.03, off=0.115), "dark", flat=0.7)
    p.add(line([(-0.34, 0.90), (0.34, 0.90)], limb_rows("arm", 0.165).at("r"), w=0.05, t=0.025), "trim")


@l_("riot3", "torso")
def _(p):
    """a barrier generator: coils on the back, a guard round the neck"""
    p.add(boxy(0.90, -0.60, 0.66, 0.22, 0.10, 0.06).move(0, 0, 0.82), "armor", flat=0.84)
    for s in (-1, 1):
        for k in range(4):
            p.add(tube([(s * 0.42, 1.36 - k * 0.36, 0.90), (s * 0.42, 1.20 - k * 0.36, 0.90)], 0.24, 8), "metal" if k % 2 else "dark", flat=0.88)
            p.add(tube([(s * 0.42, 1.20 - k * 0.36, 0.90), (s * 0.42, 1.02 - k * 0.36, 0.90)], 0.17, 8), "glow")
        p.add(tube(curve([(s * 0.62, 0.70, 0.86), (s * 0.95, 1.12, 0.40), (s * 0.80, 0.96, -0.55)], 3), 0.06, 6), "dark")
    m, rim = stand_collar(0.36, 0.76, 0.86, gap=38, t=0.10, back=0.10, dz=0.86)
    p.add(m, "armor", flat=0.92)
    p.add(crest_line(rim, 0.035, 5), "glow")


@l_("general1", "torso")
def _(p):
    L = limb_rows("torso", 0.125)
    for a, s in (("f", 1), ("b", -1)):
        p.add(line([(s * -0.72, 1.0), (s * 0.05, 0.10), (s * 0.92, -0.70)], L.at(a), w=0.12, t=0.035), "trim", flat=0.92)
        for d in (-0.075, 0.075):
            p.add(line([(s * (-0.72 + d), 1.0), (s * (0.05 + d), 0.10 + d), (s * (0.92), -0.70 + d * 1.3)], L.at(a), w=0.014, t=0.012, off=0.032), "metal")
    for k in range(3):
        o = 0.44 + 0.0 * k
        p.add(on(L, box(0, 0.09, -0.02, 0.12, 0.12, 0.03, 0.01), "f", -0.36 - 0.17 * k, 0.56), "glow" if k == 1 else "trim")
        p.add(on(L, gem((0, -0.05, 0), 0.065, 0.065, 0.04, 8), "f", -0.36 - 0.17 * k, 0.56, 0.01), "metal")


@l_("general2", "arm")
def _(p):
    p.add(sheet([(-0.50, -0.42), (0.50, -0.46), (0.80, 0.0), (0.50, 0.46), (-0.50, 0.42)], plane((0, 1.10, 0), (1, 0, 0), (0, 0, -1)), t=0.12, b=0.045), "main", flat=0.95)
    p.add(border([(-0.50, -0.42), (0.50, -0.46), (0.80, 0.0), (0.50, 0.46), (-0.50, 0.42)], plane((0, 1.21, 0), (1, 0, 0), (0, 0, -1)), w=0.08, t=0.035, b=0.014), "metal")
    for a in np.linspace(-68, 68, 11):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        o = V(0.30 + 0.46 * c, 1.12, 0.60 * s)
        p.add(tube([o, o + V(0.07 * c, -0.10, 0.07 * s), o + V(0.06 * c, -0.44, 0.06 * s)], 0.055, 5, radii=[0.8, 1, 1]), "metal", flat=0.9)
    p.add(sheet(at(star4(0.18, 0.18, 0.42), 0.12, 0), plane((0, 1.24, 0), (1, 0, 0), (0, 0, -1)), t=0.05, b=0.022), "metal")


@l_("general3", "torso", sway=None)
def _(p):
    """a greatcoat thrown over the shoulders, its sleeves hanging empty"""
    m, rim = stand_collar(0.40, 0.74, 1.0, gap=48, t=0.08, back=0.12, dip=0.10, dz=0.80)
    p.add(m, "main", flat=0.9)
    p.add(crest_line(rim, 0.04, 5), "metal")
    for s in (-1, 1):
        P = [(s * 0.86, 1.14, 0.30), (s * 1.20, 0.96, 0.62), (s * 1.34, 0.20, 0.86), (s * 1.36, -0.70, 0.94)]
        p.add(tube(curve(P, 3), 0.27, 8, radii=[0.8, 1, 1, 1.12], flat=0.7), "main", flat=0.84)
        p.add(tube([(s * 1.36, -0.52, 0.93), (s * 1.365, -0.78, 0.95)], 0.33, 8, flat=0.75), "trim", flat=0.92)
        for y in (-0.58, -0.70):
            p.add(tube([(s * 1.36, y, 0.93), (s * 1.36, y - 0.03, 0.93)], 0.345, 8, flat=0.75), "metal")
        S = plane((s * 0.60, 0.70, -0.68), (-1, 0, 0), (0, 1, 0))


# ══ RANGER ════════════════════════════════════════════════════════════════════
@l_("pathfinder1", "torso")
def _(p):
    p.add(tube([(-0.80, 0.86, 0.78), (0.80, 0.86, 0.78)], 0.17, 8), "main", flat=0.88)
    for x in (-0.46, 0.46):
        p.add(tube([(x - 0.05, 0.86, 0.78), (x + 0.05, 0.86, 0.78)], 0.195, 8), "leather")
        for a in "f":
            p.add(line([(x, 1.0), (x * 1.3, 0.2), (x * 1.6, -0.30)], L0.at(a), w=0.05, t=0.03), "leather")
    P = [V(0.62, -0.42, 0.72) + V(math.cos(t) * 0.17, math.sin(t) * 0.20, 0.03 * math.sin(t * 3)) for t in np.linspace(0, 6 * math.pi, 34)]
    p.add(tube(P, 0.03, 5), "paper")


def leaf(w, h):
    return [(0, 0), (w * 0.8, h * 0.28), (w, h * 0.52), (w * 0.6, h * 0.80), (0, h), (-w * 0.6, h * 0.80), (-w, h * 0.52), (-w * 0.8, h * 0.28)]


@l_("pathfinder2", "arm")
def _(p):
    """a shoulder of layered leaves"""
    S = ROUND.at("r")
    p.add(dome_cap(ROUND, 1.18, 0.12, 0.05), "main", flat=0.9)
    for k in range(3):
        y = 1.16 - k * 0.30
        for i in range(4 + (k % 2)):
            u = (i - (3 + (k % 2)) / 2) * 0.50
            q = [(u + x, y - yy) for x, yy in leaf(0.25, 0.58)]
            p.add(sheet(q, S, t=0.045, b=0.022, off=0.025 * (3 - k), cu=CU, puff=0.02), "main" if (i + k) % 2 else "trim", flat=0.88)
            p.add(line([(u, y - 0.06), (u, y - 0.50)], S, w=0.013, t=0.016, off=0.025 * (3 - k) + 0.05), "metal")


@l_("pathfinder3", "torso")
def _(p):
    """a mantle of great leaves opening like wings"""
    for s in (-1, 1):
        for i, (a, L, w) in enumerate(((22, 1.25, 0.30), (50, 1.50, 0.34), (80, 1.45, 0.34), (110, 1.25, 0.32), (140, 1.15, 0.30))):
            d = V(s * math.sin(math.radians(a)), math.cos(math.radians(a)), 0.18)
            d = unit(d)
            n = unit(np.cross(d, V(0, 0, 1)))
            c = V(s * 0.24, 0.62, 0.74 + 0.03 * i)
            N = plane(c, n * -s, d)
            q = leaf(w, L)
            p.add(sheet(q, N, t=0.05, b=0.022, back=True, puff=0.04, cu=[0.0]), "main" if i % 2 else "trim", flat=0.9)
            p.add(line([(0, 0.05), (0, L * 0.92)], N, w=0.022, t=0.035, off=0.05, taper=[1, 0.6, 0.2]), "glow")


@l_("beast1", "torso")
def _(p):
    tuft_ring(p, [((math.sin(a) * 0.74, 1.05, -math.cos(a) * 0.60), (math.sin(a), 0.5, -math.cos(a))) for a in np.radians(np.arange(36, 325, 24))], "fur", 0.36, 0.14, 0.28, 6)
    P = [(math.sin(a) * 0.62, 0.98 - 0.42 * max(0, math.cos(a)), -math.cos(a) * 0.60 - 0.06) for a in np.linspace(-1.35, 1.35, 9)]
    p.add(tube(P, 0.022, 5), "leather")
    for i in range(1, 8):
        c = V(*P[i])
        blade(p, [c, c + V(0, -0.10, -0.05), c + V(0.02, -0.28 - 0.06 * (i % 2), -0.03)], 0.10, 0.05, (0, 0, -1), "bone", root=1, peak=0.1)


@l_("beast2", "arm")
def _(p):
    """a wolf's head and pelt over the shoulder"""
    p.add(boxy(1.40, 0.88, 0.50, 0.46, 0.18, 0.11, rows=[(0.5, 0.05, 0.05)]).move(0.08), "fur", flat=0.86)
    p.add(boxy(1.18, 0.92, 0.30, 0.19, 0.08, 0.05).move(0.72), "fur", flat=0.95)
    p.add(box(1.00, 1.12, 0, 0.10, 0.12, 0.16, 0.03), "dark")
    for z in (-1, 1):
        blade(p, [(0.10, 1.34, z * 0.30), (0.06, 1.54, z * 0.34), (0.02, 1.76, z * 0.36)], 0.26, 0.09, (1, 0, 0), "fur", root=1, peak=0.1, point=0.4)
        p.add(gem((0, 0, 0), 0.055, 0.045, 0.03, 4).rot("y", 90).move(0.56, 1.25, z * 0.22), "glow")
        blade(p, [(0.90, 0.95, z * 0.13), (0.92, 0.86, z * 0.13), (0.90, 0.74, z * 0.12)], 0.07, 0.03, (1, 0, 0), "bone", root=1, peak=0.05)
    tuft_ring(p, [((o[0] * 0.60, 0.84, o[1] * 0.60), (o[0], 0, o[1])) for o in [(math.sin(a), -math.cos(a)) for a in np.radians(np.arange(0, 360, 28))]], "fur", 0.34, 0.12, 0.44, 3)


@l_("beast3", "torso")
def _(p):
    """a great rack of antlers behind, trophies hung from it"""
    for s in (-1, 1):
        P = curve([(s * 0.16, 0.60, 0.72), (s * 0.70, 1.20, 0.92), (s * 1.20, 1.80, 0.90), (s * 1.30, 2.50, 0.70)], 5)
        p.add(tube(P, 0.10, 7, radii=[1.1, 1, 0.75, 0.15]), "bone", flat=0.9)
        for t, d in ((0.30, (0.2, 1.0, 0.1)), (0.52, (0.9, 0.5, 0.2)), (0.70, (-0.4, 1.0, 0)), (0.84, (0.9, 0.5, -0.1))):
            c = V(*P[int(t * (len(P) - 1))])
            d = unit(V(s * d[0], d[1], d[2]))
            p.add(tube([c, c + d * 0.26, c + d * 0.56 + V(0, 0.06, 0)], 0.07, 6, radii=[1, 0.75, 0.05]), "bone", flat=0.92)
        c = V(*P[8])
        p.add(tube([c, c + V(0, -0.40, 0.02)], 0.016, 4), "leather")
        p.add(shard(c + V(0, -0.54, 0.02), 0.08, 0.15, 0.05), "glow")
    p.add(boxy(0.86, 0.36, 0.34, 0.14, 0.08, 0.05).move(0, 0, 0.74), "leather", flat=0.86)


@l_("sharp1", "torso")
def _(p):
    L = limb_rows("torso", 0.11)
    for a, s in (("f", 1), ("b", -1)):
        p.add(line([(s * 0.72, 1.0), (s * -0.05, 0.10), (s * -0.92, -0.66)], L.at(a), w=0.085, t=0.035), "leather", flat=0.86)
    for k in range(8):
        t = 0.10 + 0.105 * k
        x, y = (lerp(0.72, -0.05, t / 0.5), lerp(1.0, 0.10, t / 0.5)) if t < 0.5 else (lerp(-0.05, -0.92, (t - 0.5) / 0.5), lerp(0.10, -0.66, (t - 0.5) / 0.5))
        m = tube([(0, -0.11, -0.05), (0, 0.06, -0.05), (0, 0.13, -0.05)], 0.038, 6, radii=[1, 1, 0.25])
        p.add(on(L, m, "f", x, y, 0.03, deg=-50), "metal")


@l_("sharp2", "torso")
def _(p):
    """a storm collar over a short shoulder cape"""
    m, rim = stand_collar(0.42, 0.66, 0.86, gap=26, t=0.08, back=0.04, dip=0.04, dz=0.82)
    p.add(m, "main", flat=0.88)
    p.add(crest_line(rim, 0.032, 5), "trim")
    ML = Limb([(1.0, 1.12, 0.64, 0.2), (0.1, 1.20, 0.76, 0.24)])
    for a in "fb":
        S = ML.at(a)
        q = [(-1.05, 0.99), (1.05, 0.99), (1.08, 0.36), (0.0, 0.24), (-1.08, 0.36)] if a == "b" else [(-1.05, 0.99), (-0.20, 0.99), (-0.34, 0.30), (-1.08, 0.36)]
        cloth(p, q, S, cu=[c for c in S.corners(0.5) if abs(c) < 1.08], cv=[0.65])
        if a == "f":
            cloth(p, [(-x, y) for x, y in q], S, cu=[c for c in S.corners(0.5) if abs(c) < 1.08], cv=[0.65])
    for s in (-1, 1):
        p.add(on(limb_rows("torso", 0.2), buckle(0.2, 0.17, 0.05, 0.036), "f", s * 0.20, 0.80), "metal")


@l_("sharp3", "arm")
def _(p):
    """a braced shoulder: recoil plate, a turning lens, a bolt rack"""
    p.add(boxy(1.30, 0.42, 0.68, 0.64, 0.16, 0.09), "armor", flat=0.86)
    p.add(boxy(1.02, 0.60, 0.72, 0.68, 0.16, 0.05), "trim", flat=0.88)
    p.add(tube([(0.10, 1.52, -0.56), (0.10, 1.52, 0.30)], 0.17, 8), "metal", flat=0.88)
    p.add(tube([(0.10, 1.52, -0.66), (0.10, 1.52, -0.54)], 0.22, 8), "trim")
    p.add(tube([(0.10, 1.52, -0.69), (0.10, 1.52, -0.655)], 0.16, 8), "glow")
    for k in range(4):
        z = -0.42 + k * 0.28
        p.add(tube([(0.78, 0.40, z), (0.78, 1.00, z), (0.78, 1.18, z)], 0.055, 6, radii=[1, 1, 0.2]), "metal")
    p.add(box(0.78, 0.58, 0, 0.18, 0.16, 1.16, 0.03), "leather")


# ══ HEALER ════════════════════════════════════════════════════════════════════
@l_("cleric1", "torso")
def _(p):
    P = [(math.sin(a) * 0.70, 1.0 - 0.72 * max(0, math.cos(a)) ** 1.6, -math.cos(a) * 0.60 - 0.12 * max(0, math.cos(a))) for a in np.linspace(-math.pi * 0.9, math.pi * 0.9, 15)]
    p.add(tube(P, 0.03, 5), "metal")
    q = [(0.22 * (1 if k % 2 == 0 else 0.62) * math.sin(math.pi * k / 8), 0.22 * (1 if k % 2 == 0 else 0.62) * math.cos(math.pi * k / 8)) for k in range(16)]
    p.add(sheet([(x, y + 0.16) for x, y in q], FRONT(-0.74), t=0.05, b=0.02), "metal")
    p.add(gem((0, 0.16, -0.785), 0.09, 0.09, 0.05, 8), "glow")


@l_("cleric2", "torso")
def _(p):
    """a stiff pelerine to a point, before and behind"""
    ML = Limb([(1.0, 1.13, 0.66, 0.2), (-0.4, 1.28, 0.84, 0.24)])
    for a in "fb":
        S = ML.at(a)
        q = [(-1.06, 0.99), (1.06, 0.99), (1.14, 0.46), (0.60, 0.20), (0.0, -0.42), (-0.60, 0.20), (-1.14, 0.46)]
        cu = sorted([c for c in S.corners(0.5) if abs(c) < 1.12] + [0.0])
        cloth(p, q, S, "white", "metal", 0.055, cu=cu, cv=[0.6, 0.2], t=0.055)
        p.add(sheet(at([(-0.06, 0.30), (0.06, 0.30), (0.06, 0.10), (0.20, 0.10), (0.20, -0.02), (0.06, -0.02), (0.06, -0.34), (-0.06, -0.34), (-0.06, -0.02), (-0.20, -0.02), (-0.20, 0.10), (-0.06, 0.10)], 0, 0.40), S, t=0.03, b=0.012, off=0.052), "metal")
    p.add(loft([Row(1.14, 0.84, 0.44, 0.2), Row(1.09, 1.10, 0.64, 0.2, kind="e"), Row(0.97, 1.16, 0.70, 0.2)], bottom=False), "white", flat=0.95)


@l_("cleric3", "torso")
def _(p):
    """a sun standing behind the head"""
    c = V(0, 1.55, 0.86)
    p.add(hoop(c, 0.86, k=0.055, n=26), "metal")
    p.add(hoop(c, 0.70, k=0.022, n=22, m=4), "glow")
    for i in range(16):
        a = 2 * math.pi * i / 16
        if abs(math.degrees(a) - 180) < 30:
            continue
        d = V(math.sin(a), math.cos(a), 0)
        L = 0.62 if i % 2 == 0 else 0.34
        blade(p, [c + d * 0.86, c + d * (0.86 + L * 0.5), c + d * (0.86 + L)], 0.22 if i % 2 == 0 else 0.15, 0.05, (0, 0, 1), "metal" if i % 2 == 0 else "glow", root=1, peak=0.1, point=0.5)
    for s in (-1, 1):
        p.add(tube([(s * 0.30, 0.60, 0.68), (s * 0.40, 0.84, 0.86)], 0.05, 5), "metal")


@l_("medic1", "torso")
def _(p):
    for a, s in (("f", 1), ("b", -1)):
        p.add(line([(s * -0.66, 1.0), (s * 0.10, 0.10), (s * 0.88, -0.56)], L0.at(a), w=0.055, t=0.03), "leather", flat=0.9)
    b = boxy(0.24, -0.30, 0.34, 0.15, 0.07, 0.05).move(0, 0, -0.17)
    p.add(on(L0, b, "f", 0.74, -0.62), "white", flat=0.92)
    c = [(-0.045, 0.14), (0.045, 0.14), (0.045, 0.045), (0.14, 0.045), (0.14, -0.045), (0.045, -0.045), (0.045, -0.14), (-0.045, -0.14), (-0.045, -0.045), (-0.14, -0.045), (-0.14, 0.045), (-0.045, 0.045)]
    p.add(on(L0, sheet(c, FRONT(-0.32), t=0.025, b=0.01), "f", 0.74, -0.65), "trim")


@l_("medic2", "torso")
def _(p):
    """a field pack: a cross, rolled blankets, a drip line"""
    p.add(boxy(0.80, -0.62, 0.62, 0.24, 0.10, 0.06).move(0, 0, 0.84), "white", flat=0.9)
    p.add(boxy(0.30, -0.56, 0.42, 0.08, 0.06, 0.04).move(0, 0, 1.12), "main", flat=0.92)
    c = [(-0.08, 0.26), (0.08, 0.26), (0.08, 0.08), (0.26, 0.08), (0.26, -0.08), (0.08, -0.08), (0.08, -0.26), (-0.08, -0.26), (-0.08, -0.08), (-0.26, -0.08), (-0.26, 0.08), (-0.08, 0.08)]
    p.add(sheet([(x, y - 0.12) for x, y in c], plane((0, 0, 1.20), (1, 0, 0), (0, 1, 0)), t=0.03, b=0.012), "trim")
    p.add(tube([(-0.62, 0.96, 0.84), (0.62, 0.96, 0.84)], 0.17, 8), "main", flat=0.88)
    for s in (-1, 1):
        p.add(tube([(s * 0.72, -0.42, 0.84), (s * 0.72, 0.10, 0.84), (s * 0.72, 0.18, 0.84)], 0.10, 7, radii=[1, 1, 0.5]), "glow", flat=0.9)
        p.add(line([(s * 0.46, 1.0), (s * 0.60, 0.20), (s * 0.80, -0.30)], F0, w=0.055, t=0.03), "leather")


@l_("medic3", "torso")
def _(p):
    """a crystal tank of light on the back, its lines run to the shoulders"""
    p.add(tube([(0, 0.20, 1.24), (0, 1.66, 1.10)], 0.34, 8), "glow", flat=0.8)
    for t in (0.0, 0.5, 1.0):
        c = V(0, lerp(0.20, 1.66, t), lerp(1.24, 1.10, t))
        p.add(tube([c + V(0, -0.08, 0.005), c + V(0, 0.08, -0.005)], 0.41, 8), "metal", flat=0.9)
    p.add(tube([(0, 1.74, 1.09), (0, 1.96, 1.07)], 0.26, 8, radii=[1, 0.35]), "metal")
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.30, 1.40, 1.10), (s * 0.90, 1.74, 0.80), (s * 1.10, 1.22, 0.20), (s * 0.90, 0.92, -0.50)], 4), 0.055, 6), "trim")
        p.add(gem((s * 0.86, 0.86, -0.62), 0.15, 0.15, 0.09, 8), "metal")
        p.add(gem((s * 0.86, 0.86, -0.69), 0.08, 0.08, 0.05, 8), "glow")


@l_("monk1", "torso")
def _(p):
    P = [(math.sin(a) * 0.82, 1.0 - 0.95 * max(0, math.cos(a)) ** 1.3, -math.cos(a) * 0.66 - 0.10 * max(0, math.cos(a))) for a in np.linspace(-math.pi, math.pi, 17)]
    p.add(beads(P, 0.135, 22), "wood", flat=0.95)


@l_("monk2", "arm")
def _(p):
    """rope wound up the arm, a knotted cloth at the shoulder"""
    L = limb_rows("arm", 0.07)
    P = [tuple(L.point(t * 5 * 3.8, 0.10 - 0.86 * t, 0.045)) for t in np.linspace(0, 1, 56)]
    p.add(tube(P, 0.05, 5), "paper", flat=0.92)
    p.add(band(0.86, 0.52, 0.5, 0.5, 0.11, b=0.05), "trim", flat=0.88)
    p.add(box(0.66, 0.70, 0, 0.18, 0.24, 0.26, 0.06), "trim")
    for z in (-0.12, 0.12):
        S = free(lambda u, v, z=z: (0.70 + 0.06 * v, 0.62 - v, z * (1 + 1.6 * v) + u))
        cloth(p, [(-0.10, 0), (0.10, 0), (0.15, 0.62), (0, 0.52), (-0.15, 0.66)], S, "trim", None, cv=2)


@l_("monk3", "torso")
def _(p):
    """a great wheel on the back, eight spokes and ribbons of light"""
    c = V(0, 0.80, 0.94)
    p.add(hoop(c, 1.05, k=0.085, n=24, m=6), "metal")
    p.add(hoop(c, 0.42, k=0.06, n=14, m=6), "metal")
    for i in range(8):
        a = math.pi * i / 4 + math.pi / 8
        d = V(math.sin(a), math.cos(a), 0)
        p.add(tube([c + d * 0.42, c + d * 0.74, c + d * 1.05], 0.055, 6, radii=[0.8, 1.2, 0.8]), "metal", flat=0.92)
        p.add(shard(c + d * 1.26, 0.09, 0.19, 0.06, -math.degrees(a)), "glow")
    p.add(gem((0, 0, 0), 0.22, 0.22, 0.12, 8).rot("y", 180).move(*(c + V(0, 0, 0.03))), "glow")

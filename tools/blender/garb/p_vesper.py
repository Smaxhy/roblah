"""VESPER (assassin): a cropped hooded jacket over a high-necked shirt, cyan piping, long cyan
ribbons from the belt, white shin guards."""
from parts import *
from piece import piece

G = "vesper"
JL = limb_rows("torso", COAT, [(1.0,), (-0.34, 0.02), (-1.0, 0.0)])
WL = limb_rows("torso", SHIRT)
AL = limb_rows("arm", 0.06, [(1.0,), (0.2, 0.0), (-0.12, 0.04), (-0.7, 0.03)])
LL = limb_rows("leg", 0.03)
STAR = star4(0.07, 0.13, 0.2)


def sigil(s=1.0):
    """the winged blade mark"""
    out = [[(0, -0.17), (0.035, -0.02), (0, 0.19), (-0.035, -0.02)]]
    for f in (False, True):
        out.append(at([(0.05, -0.06), (0.125, 0.0), (0.105, 0.14), (0.07, 0.03), (0.05, 0.03)], flip=f))
    return [ccw([(x * s, y * s) for x, y in q]) for q in out]


@piece("vesper_shirt", "torso", G)
def _(p):
    p.add(shirt(SHIRT, 1.0, -1.0, rows=[(0.3, 0.0), (-0.36, -0.01), (-0.42, 0.012, 0.012, "e"), (-0.8, 0.0)]), "main")
    # (its high ribbed neck)
    for k in range(3):
        y = 0.98 + k * 0.075
        p.add(loft([Row(y + 0.075, 0.41, 0.40, 0.3), Row(y + 0.06, 0.45, 0.44, 0.33, kind="e"), Row(y, 0.47, 0.46, 0.34)], seg=3, bottom=False), "main")
    F = WL.at("f")
    for x in (-0.12, 0.12):
        p.add(line([(x, 0.85), (x, 0.2), (x * 1.6, -0.34)], F, w=0.012, t=0.012), "main", flat=1.0)
    p.add(line([(-0.2, -0.05), (0, -0.16), (0.2, -0.05)], F, w=0.014, t=0.012), "main", flat=1.0)


@piece("vesper_jacket", "torso", G)
def _(p):
    edge = [(0.30, 1.0), (0.33, 0.2), (0.38, -0.30)]
    p.add(jacket(JL, edge, t=0.05), "main")
    p.add(yoke(w=1.10, d=0.61, y=0.985, t=0.06, front=0.30), "main")
    S = JL.at("b")
    # (a cropped hem band, and the bands' lines)
    f = lambda s, y: (round_from_front(JL, s, y), y)
    hem = [(0.375, -0.30), (1.2, -0.30)]
    F = JL.at("f")
    o = 0.05
    for s in (-1, 1):
        # the zip down each front edge, and its pull
        p.add(line([(s * 0.335, 0.92), (s * 0.355, 0.2), (s * 0.405, -0.28)], F, w=0.022, t=0.03, off=o - 0.01), "metal")
        for y in np.linspace(0.85, -0.25, 13):
            p.add(on(JL, box(0, 0, -0.012, 0.05, 0.022, 0.024, 0.006), "f", s * lerp(0.345, 0.40, (0.85 - y) / 1.1), y, o + 0.012), "main")
        # silver piping: the angled pocket line
        p.add(line([(s * 0.46, -0.06), (s * 0.50, 0.12), (s * 0.80, 0.30), (s * 0.84, 0.52)], F, w=0.017, t=0.02, off=o), "metal")
        # quilting seams
        p.add(line([(s * 0.48, 0.62), (s * 0.90, 0.72)], F, w=0.012, t=0.012, off=o), "main", flat=1.0)
        # cyan along the hem
        p.add(line([(s * 0.47, -0.255), (s * 0.62, -0.255), (s * 0.86, -0.215)], F, w=0.02, t=0.02, off=o), "glow")
    for q in sigil(1.05):
        p.add(sheet(at(q, -0.62, 0.52), F, t=0.022, b=0.006, off=o), "glow")
    # the back: a yoke seam, waist gathers in silver
    for s in (-1, 1):
        p.add(line([(s * 0.28, -0.26), (s * 0.40, -0.12), (s * 0.70, -0.08), (s * 0.78, 0.04)], S, w=0.016, t=0.018, off=o), "metal")
        p.add(line([(s * 0.95, 0.1), (s * 0.5, -0.02), (s * 0.35, 0.15)], S, w=0.012, t=0.012, off=o), "main", flat=1.0)
    p.add(line([(-0.86, -0.27), (0.86, -0.27)], S, w=0.012, t=0.014, off=o), "main", flat=1.0)


@piece("vesper_hood", "torso", G, fit="neck")
def _(p):
    m, rim, fn = hood_down(front=33, rim_y=1.50, rim_r=(1.0, 0.72), full=1.06, tip=0.20, chest=0.86, nu=22, t=0.05)
    p.add(m, "main")
    p.add(crest_line([V(*q) + V(0, 0.018, 0) for q in rim], r=0.036, n=6), "glow")
    # (a cyan line inside the rim, as the lining shows)
    p.add(sheet([(u, v) for u, v in [(0.02, 0.0), (0.98, 0.0), (0.98, 0.3), (0.02, 0.3)]], lambda u, v, off=0.0: fn(u, 0.17 + v * 0.38) + V(0, 0.012 + off, 0), t=0.012, b=0.003, cu=[i / 22 for i in range(1, 22)]), "glow")
    # the mark down its back: two wings and a point
    S = lambda u, v, off=0.0: _back(fn, u, v, off)
    for s in (-1, 1):
        p.add(line([(s * 0.21, 0.80), (s * 0.15, 0.88), (s * 0.07, 0.95), (s * 0.02, 1.10), (0, 1.24)], S, w=0.026, t=0.02, step=0.04, taper=[0.35, 1, 1, 0.9, 0.3]), "glow")
        p.add(line([(s * 0.26, 0.93), (s * 0.18, 1.0), (s * 0.10, 1.06)], S, w=0.018, t=0.02, step=0.04, taper=[0.3, 1, 0.4]), "glow")
    # buckled straps at its front ends
    L = limb_rows("torso", COAT + 0.05)
    for s in (-1, 1):
        for y, ln in ((0.93, 0.16), (0.76, 0.12)):
            pass
        p.add(on(L, box(0, 0, -0.03, 0.13, 0.30, 0.06, 0.015), "f", s * 0.42, 0.80, 0.0), "main")
        p.add(on(L, buckle(0.19, 0.17, 0.05, 0.036), "f", s * 0.42, 0.83, 0.055), "metal")


def _back(fn, u, v, off):
    """down the back of the hood: u across (studs-ish), v from the rim down"""
    a = 0.5 + u * 0.42
    q = fn(a, min(0.999, 0.3 + (v - 0.7) * 1.05))
    e = 1e-2
    du = fn(a + e, min(0.999, 0.3 + (v - 0.7) * 1.05)) - fn(a - e, min(0.999, 0.3 + (v - 0.7) * 1.05))
    dv = fn(a, min(0.999, 0.31 + (v - 0.7) * 1.05)) - fn(a, 0.29 + (v - 0.7) * 1.05)
    n = unit(np.cross(du, dv))
    if n[2] < 0:
        n = -n
    return q + n * (0.004 + off)


@piece("vesper_belt", "torso", G)
def _(p):
    p.add(band(-0.52, -0.80, 1.0, 0.5, 0.075), "main")
    p.add(band(-0.60, -0.70, 1.0, 0.5, 0.10, b=0.012), "main", flat=0.95)
    L = limb_rows("torso", 0.10)
    for a in ("f", "b"):
        for s in (-1, 1):
            p.add(on(L, box(0, -0.06, -0.02, 0.15, 0.32, 0.05, 0.014), a, s * 0.42, -0.70), "main")
            p.add(on(L, buckle(0.22, 0.2, 0.05, 0.04), a, s * 0.42, -0.66, 0.035), "metal")


@piece("vesper_sleeve", "arm", G)
def _(p):
    p.add(sleeve(-0.70, 0.06, rows=[(0.42, 0.0), (0.12, 0.012), (0.08, -0.004, -0.004, "e"), (-0.16, 0.035), (-0.20, 0.05, 0.05, "e"), (-0.45, 0.045)]), "main")
    # the cyan line right round, stepping up over the outside
    z = [(-0.06, -0.52), (-0.06, -0.24), (0.10, -0.12), (0.10, 0.12), (-0.06, 0.24), (-0.06, 0.52)]
    for a in ("f", "r", "b", "l"):
        S = AL.at(a)
        path = [(u, v - 0.05) for v, u in z]
        p.add(line(path, S, w=0.03, t=0.026, off=0.004, step=None, ends=False), "glow")
    # a strap and plate on the outside
    S = AL.at("r")
    p.add(line([(-0.56, 0.36), (0.56, 0.36)], S, w=0.05, t=0.03), "main", flat=1.0)
    p.add(sheet([(-0.17, 0.27), (0.17, 0.27), (0.2, 0.36), (0.17, 0.45), (-0.17, 0.45), (-0.2, 0.36)], S, t=0.06, b=0.018), "metal")
    p.add(sheet([(-0.30, 0.52), (0.30, 0.52), (0.38, 0.62), (0.30, 0.86), (-0.30, 0.86), (-0.38, 0.62)], S, t=0.03, b=0.014), "main", flat=0.9)
    for a in ("f", "b"):
        S = AL.at(a)
        q = 1 if a == "f" else -1
        p.add(line([(q * -0.40, 0.62), (q * 0.05, 0.50), (q * 0.40, 0.12)], S, w=0.012, t=0.014), "main", flat=1.0)
        p.add(line([(q * -0.40, 0.05), (q * 0.0, 0.26), (q * 0.40, 0.30)], S, w=0.012, t=0.014), "main", flat=1.0)
        p.add(line([(-0.38, -0.36), (0.38, -0.44)], S, w=0.012, t=0.014, off=0.02), "main", flat=1.0)


@piece("vesper_trousers", "leg", G)
def _(p):
    p.add(trousers(-0.34, 0.035, rows=[(0.55, 0.01), (0.2, 0.03), (0.15, 0.012, 0.012, "e"), (-0.12, 0.04), (-0.17, 0.02, 0.02, "e")]), "main")
    F, S = LL.at("f"), LL.at("r")
    p.add(line([(-0.36, 0.72), (0.02, 0.42), (0.10, 0.02), (0.40, -0.10)], F, w=0.014, t=0.02, off=0.008), "main", flat=1.0)
    p.add(line([(-0.30, 0.1), (0.05, -0.05)], F, w=0.012, t=0.02, off=0.012), "main", flat=1.0)
    p.add(sheet([(-0.24, 0.15), (0.24, 0.15), (0.24, 0.52), (-0.24, 0.52)], S, t=0.05, b=0.018, off=0.01), "main", flat=0.9)


def flap(p, slot, x0, x1, z, L, side, wide=0.12):
    pass


@piece("vesper_flap", "leg", G, sway="tail")
def _(p):
    """the dark pointed tail over the hip"""
    S = lambda u, v, off=0.0: V(0.60 + off + 0.13 * v, 1.06 - v, -u)
    poly = [(-0.54, 0.0), (0.54, 0.0), (0.56, 0.42), (0.22, 0.62), (0.04, 0.98), (-0.20, 0.66), (-0.56, 0.42)]
    p.add(sheet(poly, S, t=0.045, b=0.014, back=True), "main")
    p.add(border(poly, S, w=0.045, t=0.018, b=0.006, off=0.045), "main", flat=1.0)


def ribbon(p, side):
    f = -1 if side == "f" else 1
    # u across, v down; leaning out to the side as it falls
    S = free(lambda u, v: (0.02 + u + 0.20 * v, 1.10 - v, f * (0.62 + 0.10 * v + 0.05 * math.sin(v * 3.2))))
    w0, w1 = 0.10, 0.165
    poly = [(-w0, 0.0), (w0, 0.0), (w1, 1.12), (0.0, 1.52), (-w1, 1.12)]
    p.add(sheet(poly, S, t=0.03, b=0.01, cv=4, back=True), "glow2")
    p.add(border(poly, S, w=0.028, t=0.012, b=0.004, off=0.03, cv=4), "glow2", flat=1.0, edge=1.0)
    p.add(sheet(at(spear(0.085, 0.17, 0.0), 0, 1.20), S, t=0.012, b=0.004, off=0.03), "glow2", flat=0.42, edge=0.5)
    p.add(sheet(at(star4(0.06, 0.13, 0.22), 0, 1.20), S, t=0.01, b=0.003, off=0.041), "white", flat=1.0)


@piece("vesper_ribbon_front", "leg", G, sway="ribbon")
def _(p):
    ribbon(p, "f")


@piece("vesper_ribbon_back", "leg", G, sway="ribbon")
def _(p):
    ribbon(p, "b")


@piece("vesper_boot", "leg", G)
def _(p):
    p.add(shaft(-0.18, -0.66, 0.05, 0.02), "main")
    # white guards: shin, calf, the wrapped side
    F, B, R, I = [limb_rows("leg", 0.075).at(a) for a in "fbrl"]
    shin = [(-0.44, -0.58), (0.44, -0.58), (0.47, -0.10), (0.20, -0.06), (0.0, -0.13), (-0.20, -0.06), (-0.47, -0.10)]
    p.add(sheet(shin, F, t=0.05, b=0.02), "white")
    p.add(line([(-0.40, -0.26), (-0.12, -0.24), (0.0, -0.36), (0.12, -0.24), (0.40, -0.26)], F, w=0.016, t=0.02, off=0.045, step=None), "main", flat=1.0)
    p.add(sheet([(-0.30, -0.56), (0.30, -0.56), (0.24, -0.42), (-0.24, -0.42)], F, t=0.03, b=0.014, off=0.045), "white", flat=0.9)
    for S in (B, R, I):
        p.add(sheet([(-0.40, -0.60), (0.40, -0.60), (0.42, -0.36), (-0.42, -0.40)], S, t=0.045, b=0.016), "white")
        p.add(sheet([(-0.42, -0.34), (0.42, -0.30), (0.44, -0.08), (-0.44, -0.08)], S, t=0.045, b=0.016), "white")
    up, so = boot_foot(-0.60, 0.05, 0.12, sole=0.15)
    p.add(up, "main")
    p.add(so, "sole")
    # the toe plate
    T = lambda u, v, off=0.0: V(-u, -0.70 - 0.13 * v + off * 0.5, -0.50 - 0.20 * v - off)
    p.add(sheet([(-0.36, 1.02), (-0.40, 0.2), (-0.26, -0.25), (0.26, -0.25), (0.40, 0.2), (0.36, 1.02)], T, t=0.045, b=0.018), "white")

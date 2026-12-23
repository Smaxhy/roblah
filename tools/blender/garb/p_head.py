"""On the head: beards (in the hair's colour), and the raid sets' hair pieces."""
from parts import *
from piece import piece

R0, Q = 0.625, 2 / 0.45


def rad(y):
    return R0 * max(0.0, 1 - min(1, abs(y) / R0) ** Q) ** (1 / Q)


def face(u, v, off=0.0):
    """the round head's skin: u studs round from the face's middle toward +X, v the height"""
    r = rad(max(-0.60, min(0.60, v))) + off
    a = u / R0
    return V(r * math.sin(a), v, -r * math.cos(a))


CU = [-0.9, -0.72, -0.54, -0.36, -0.18, 0.0, 0.18, 0.36, 0.54, 0.72, 0.9]
CV = [-0.52, -0.42, -0.2]


def halves(p, poly, t=0.05, flat=0.86, b=0.02, puff=0.0):
    for s in (1, -1):
        p.add(sheet([(s * u, v) for u, v in poly], face, t=t, b=b, cu=CU, cv=CV, puff=puff), "main", flat=flat)


def tufts(p, rows, w=0.13, h=0.06, L=0.14):
    """short pointed locks along the jaw"""
    for u, v in rows:
        for s in ((1, -1) if u else (1,)):
            a, b, c = face(s * u, v + L * 0.6, 0.035), face(s * u * 1.0, v, 0.06), face(s * u * 0.92, max(-0.60, v - L * 0.5), 0.03) + V(0, -max(0, 0.60 - v - L * 0.5 - 0.55) - 0.03, 0)
            p.add(lock(curve([tuple(a), tuple(b), tuple(c)], 3), w, h, out=lambda q: unit(V(q[0], -0.2, q[2])), root=0.6, peak=0.45), "main", flat=0.92)


@piece("beard_full", "head", ao=False)
def _(p):
    halves(p, [(0.0, -0.105), (0.13, -0.115), (0.30, -0.19), (0.52, -0.16), (0.68, 0.02), (0.90, 0.06), (0.92, -0.24), (0.74, -0.48), (0.40, -0.585), (0.0, -0.60), (0.0, -0.335), (0.13, -0.325), (0.185, -0.255), (0.12, -0.175), (0.0, -0.165)], t=0.055)
    p.add(loft([Row(-0.50, 0.40, 0.18, 0.12, 0, -0.42), Row(-0.60, 0.38, 0.17, 0.12, 0, -0.43), Row(-0.67, 0.26, 0.10, 0.09, 0, -0.42, kind="e")]), "main", flat=0.78)


@piece("beard_boxed", "head", ao=False)
def _(p):
    halves(p, [(0.0, -0.115), (0.13, -0.125), (0.26, -0.20), (0.50, -0.30), (0.76, -0.12), (0.84, 0.10), (0.94, 0.10), (0.92, -0.20), (0.70, -0.46), (0.36, -0.575), (0.0, -0.59), (0.0, -0.345), (0.13, -0.335), (0.185, -0.255), (0.12, -0.175), (0.0, -0.165)], t=0.022, b=0.012)


@piece("beard_goatee", "head", ao=False)
def _(p):
    halves(p, [(0.0, -0.115), (0.13, -0.125), (0.25, -0.20), (0.27, -0.40), (0.16, -0.56), (0.0, -0.60), (0.0, -0.335), (0.12, -0.325), (0.18, -0.25), (0.12, -0.175), (0.0, -0.165)], t=0.045)
    tufts(p, [(0.0, -0.56), (0.13, -0.53)], 0.15, 0.07, 0.16)


@piece("beard_moustache", "head", ao=False)
def _(p):
    halves(p, [(0.0, -0.09), (0.11, -0.085), (0.24, -0.14), (0.36, -0.235), (0.40, -0.30), (0.27, -0.25), (0.13, -0.185), (0.0, -0.165)], t=0.06, b=0.025)


@piece("beard_chops", "head", ao=False)
def _(p):
    halves(p, [(0.0, -0.36), (0.20, -0.36), (0.34, -0.28), (0.56, -0.26), (0.74, 0.0), (0.92, 0.04), (0.94, -0.22), (0.74, -0.46), (0.40, -0.575), (0.0, -0.59)], t=0.045)
    tufts(p, [(0.0, -0.54), (0.17, -0.53), (0.34, -0.51), (0.52, -0.46), (0.68, -0.38), (0.82, -0.24)], 0.17, 0.06, 0.15)


@piece("lyra_pins", "head")
def _(p):
    """a gold lotus and mint ribbons at each bun"""
    for s in (1, -1):
        o = V(s * 0.44, 0.62, -0.26)
        q = Mesh()
        for k, (x, tilt, h, w) in enumerate(((0, 0, 0.26, 0.08), (0.06, 36, 0.23, 0.07), (-0.06, -36, 0.23, 0.07), (0.08, 72, 0.20, 0.06), (-0.08, -72, 0.20, 0.06))):
            petal = curve([(0, -0.01), (w, h * 0.45), (0, h), (-w, h * 0.45)], 3, closed=True)
            q.add(sheet(at(petal, x * 0.4, 0, 1.0, -tilt), FRONT(0.01 * k), t=0.04, b=0.016, puff=0.015))
        q.rot("z", s * -28).rot("y", s * 24)
        p.add(q.map(lambda v: v + o), "gold")
        for d, ln in ((0.02, 0.44), (0.13, 0.36)):
            S = free(lambda u, v, d=d: (s * (0.56 + d + v * 0.22) + u, 0.60 - v, -0.16 + d * 0.8 + 0.05 * math.sin(v * 9)))
            poly = [(-0.05, 0), (0.05, 0), (0.065, ln * 0.9), (0.0, ln * 0.78), (-0.065, ln)]
            p.add(sheet(poly, S, t=0.022, b=0.008, cv=2, back=True), "mint")


@piece("sable_rings", "head")
def _(p):
    """gold on the plait: a crown at the tie, a cuff and a point at its end"""
    for c, r, ax in (((0, 0.60, 0.52), 0.235, (0, 0.6, 0.8)), ((0, -0.62, 0.90), 0.215, (0, 1, -0.05)), ((0, -1.86, 0.82), 0.145, (0, 1, 0))):
        c, ax = V(*c), unit(V(*ax))
        e1 = unit(np.cross(ax, V(0.3, 0.2, 1)))
        e2 = np.cross(ax, e1)
        for d in (-0.035, 0.035):
            p.add(tube([c + ax * d + (e1 * math.cos(t) + e2 * math.sin(t)) * r for t in np.linspace(0, 2 * math.pi, 12, endpoint=False)], 0.042, 5, closed=True), "gold")
    p.add(gem((0, 0, 0), 0.10, 0.15, 0.06, turn=0).rot("y", 180).move(0, -1.90, 0.98), "gold")

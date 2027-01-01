"""
THE LATE BOOK, its second page (garb/make.py --late): what THE SYSTEM lost when it came apart.
"""
from parts import *
from p_more import x_


def _blocks(p, c, r, gaps, n, w, h, t, slot, tilt=(0, 0), jit=0.0):
    """a ring of stone blocks standing behind the shoulders, its middle at c: n of them, some gone (gaps), each
    bevelled and a little out of true; its face looks back"""
    for i in range(n):
        if i in gaps:
            continue
        a = 360.0 * i / n
        k = math.sin(i * 12.9898) * 43758.5453
        k = (k - math.floor(k) - 0.5) * 2
        m = box(0, 0, 0, w, h, t, min(w, h, t) * 0.22)
        m = m.rot("z", k * 5 * jit).move(0, r + 0.05 * k * jit, 0.05 * k * jit).rot("z", a).rot("x", tilt[0]).rot("y", tilt[1]).move(*c)
        p.add(m, slot, flat=0.92)


@x_("bn_ring")
def _(p):
    """a ring of black stone as wide as your arms, broken in two places; a steel one inside it that leans the other way"""
    c = V(0, 0.80, 1.06)
    r = 1.62
    _blocks(p, c, r, (4, 5, 13), 18, 0.50, 0.30, 0.17, "stone", (6, 0), 1.0)
    # (a rail of steel on its inner side, and the marks in every block, lit)
    for a0, a1 in ((-76, 70), (110, 250)):
        P = []
        for k in range(15):
            a = math.radians(a0 + (a1 - a0) * k / 14)
            P.append((-(r - 0.19) * math.sin(a), (r - 0.19) * math.cos(a), 0.0))
        m = tube(P, 0.045, 5).rot("x", 6).move(*c)
        p.add(m, "metal", flat=0.95)
    for i in range(18):
        if i in (4, 5, 13):
            continue
        L = (0.20, 0.11, 0.24)[i % 3]
        for s in (1, -1):
            p.add(box(0, r, s * 0.092, L, 0.035, 0.02, 0).rot("z", 20 * i).rot("x", 6).move(*c), "glow")
    # (crumbs in the gaps: they never fell)
    for a, q, dr in ((72, 0.075, 0.02), (82, 0.10, -0.05), (93, 0.06, 0.06), (103, 0.085, 0.0), (252, 0.07, 0.03), (262, 0.10, -0.03), (270, 0.05, 0.05)):
        b = math.radians(a)
        p.add(gem((0, 0, 0), q, q * 1.3, q, 5).rot("z", a * 3).move(-(r + dr) * math.sin(b), (r + dr) * math.cos(b), 0).rot("x", 6).move(*c), "stone", flat=0.92)
    # (the one inside)
    _blocks(p, c + V(0, 0, 0.05), 1.02, (2, 9, 10), 14, 0.36, 0.10, 0.12, "metal", (-14, 22), 0.5)
    for a in (40, 170, 300):
        b = math.radians(a)
        p.add(gem((0, 0, 0), 0.07, 0.11, 0.07, 6).move(-1.02 * math.sin(b), 1.02 * math.cos(b), 0).rot("x", -14).rot("y", 22).move(*(c + V(0, 0, 0.05))), "violet", flat=1.0)
    # (and what it all turns round)
    p.add(gem((0, 0, 0), 0.13, 0.22, 0.13, 8).move(*(c + V(0, 0, 0.05))), "glow", flat=1.0)

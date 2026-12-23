"""
HELMS, HOODS AND HATS that cover the hair (the ones worn over hair, circlets and crowns, keep the
older pieces that R6Rig fits to each haircut). They sit over a close-cropped head: 0.66 round.
Slots: main, trim, metal, leather, glow, dark.
"""
from parts import *
from piece import piece

HR = 0.70  # a helm's inner skin


def h_(name, **kw):
    kw.setdefault("group", "h_" + name)
    return piece("h_" + name, "head", **kw)


def ring_rows(rows, **kw):
    """a round lathe: (y, radius[, depth radius][, kind])"""
    out = []
    for a in rows:
        d = a[2] if len(a) > 2 and not isinstance(a[2], str) else a[1]
        k = a[-1] if isinstance(a[-1], str) else "f"
        out.append(Row(a[0], a[1], d, 0.98 * min(a[1], d), kind=k))
    return loft(out, seg=4, **kw)


def round_S(prof):
    """S(u, v) round the head: u studs from the face's middle toward +X, v the height; prof: rows of
    (y, radius)"""
    def S(u, v, off=0.0):
        r = float(keys(prof, v)[0]) + off
        a = u / HR
        return V(r * math.sin(a), v, -r * math.cos(a))
    return S


DOME = [(-0.70, 0.74), (-0.1, 0.735), (0.25, 0.73), (0.48, 0.66), (0.66, 0.50), (0.78, 0.28), (0.83, 0.06)]
SD = round_S(DOME)
CUA = [k * 0.22 for k in range(-9, 10)]


def dome(p, y0=0.16, slot="main", flat=0.86):
    rows = [(y, r) for y, r in reversed(DOME) if y > y0]
    p.add(ring_rows([(0.84, 0.02)] + rows + [(y0, 0.735), (y0, 0.70, "e")], bottom=False), slot, flat=flat)


def wrap(p, poly, slot="main", t=0.05, flat=0.86, rim=None, w=0.04, off=0.0, both=False):
    for s in ((1, -1) if both else (1,)):
        q = [(s * u, v) for u, v in poly]
        p.add(sheet(q, SD, t=t, b=0.018, off=off, cu=CUA, cv=[-0.3, 0.0, 0.25, 0.45], back=True), slot, flat=flat)
        if rim:
            p.add(border(q, SD, w=w, t=0.025, b=0.009, off=off + t - 0.004, cu=CUA, cv=[-0.3, 0.0, 0.25, 0.45]), rim, flat=0.92)


BACKH = math.pi * HR  # (half way round)


@h_("half")
def _(p):
    """an open helm: a ridged dome, a brow band, cheeks and a neck guard"""
    dome(p, 0.20)
    wrap(p, [(-BACKH, 0.30), (BACKH, 0.30), (BACKH, 0.10), (-BACKH, 0.10)], "trim", 0.055, 0.9)
    wrap(p, [(0.62, 0.16), (1.30, 0.16), (1.34, -0.30), (1.00, -0.52), (0.80, -0.44), (0.66, -0.10)], "main", 0.05, 0.86, "trim", both=True)
    wrap(p, [(1.30, 0.14), (BACKH, 0.14), (BACKH, -0.56), (1.42, -0.50)], "main", 0.06, 0.82, "trim", both=True)
    P = [(0, float(y), -float(r) - 0.02) for y, r in DOME[2:]] + [(0, 0.86, 0.0)] + [(0, float(y), float(r) + 0.02) for y, r in reversed(DOME[2:])]
    p.add(tube(P, 0.05, 5, flat=0.8), "trim", flat=0.95)
    p.add(sheet([(-0.07, 0.24), (0.07, 0.24), (0.05, -0.12), (0, -0.17), (-0.05, -0.12)], SD, t=0.06, b=0.022, off=0.03), "trim", flat=0.95)


@h_("full")
def _(p):
    """a closed helm: a pointed visor with a slit, breaths, a riveted brow"""
    dome(p, 0.20)
    wrap(p, [(0.98, 0.20), (BACKH, 0.20), (BACKH, -0.62), (1.10, -0.62)], "main", 0.05, 0.82, both=True)

    def F(u, v, off=0.0):
        # (the visor comes to a keel)
        k = max(0.0, 1 - abs(u) / 0.75)
        q = SD(u, v, off)
        return q + V(0, 0, -0.16 * k * (1 - 0.5 * max(0, v)))

    cu = [-0.8, -0.6, -0.4, -0.2, 0, 0.2, 0.4, 0.6, 0.8]
    vis = [(-1.06, 0.24), (1.06, 0.24), (1.06, 0.10), (0.86, 0.02), (0.72, -0.50), (0.0, -0.70), (-0.72, -0.50), (-0.86, 0.02), (-1.06, 0.10)]
    p.add(sheet(vis, F, t=0.07, b=0.024, cu=cu, cv=[-0.3, 0.0], back=True), "main", flat=0.9)
    p.add(border(vis, F, w=0.045, t=0.03, b=0.01, off=0.064, cu=cu, cv=[-0.3, 0.0]), "trim", flat=0.92)
    for s in (-1, 1):
        p.add(sheet([(s * 0.06, 0.07), (s * 0.62, 0.11), (s * 0.60, 0.00), (s * 0.06, -0.04)], F, t=0.012, b=0.003, off=0.072, cu=cu), "dark", flat=0.3)
        for i in range(3):
            for j in range(2):
                p.add(sheet([(s * (0.16 + i * 0.13) + x, -0.22 - j * 0.13 - i * 0.01 + y) for x, y in ((-0.02, -0.04), (0.02, -0.04), (0.02, 0.04), (-0.02, 0.04))], F, t=0.010, b=0.003, off=0.072), "dark", flat=0.3)
        p.add(on_head(gem((0, 0, 0), 0.08, 0.08, 0.05, 8), s * 0.98, 0.12, 0.06), "trim")
    P = [(0, float(y), -float(r) - 0.02) for y, r in DOME[2:]] + [(0, 0.86, 0.0)] + [(0, float(y), float(r) + 0.02) for y, r in reversed(DOME[1:])]
    p.add(tube(P, 0.055, 5, flat=0.8), "trim", flat=0.95)


@h_("slits")
def _(p):
    """light behind a visor's slit"""
    for s in (-1, 1):
        def F(u, v, off=0.0):
            k = max(0.0, 1 - abs(u) / 0.75)
            return SD(u, v, off) + V(0, 0, -0.16 * k * (1 - 0.5 * max(0, v)))
        p.add(sheet([(s * 0.12, 0.05), (s * 0.54, 0.085), (s * 0.52, 0.025), (s * 0.12, -0.01)], F, t=0.012, b=0.003, off=0.082), "glow")


def on_head(m, u, v, off=0.0):
    o = SD(u, v, off)
    n = unit(V(o[0], 0, o[2]))
    x = np.cross(V(0, 1, 0), n)
    return m.map(lambda q: o + x * q[0] + V(0, 1, 0) * q[1] - n * q[2])


@h_("crest")
def _(p):
    """a plume along the helm's ridge"""
    for i in range(9):
        t = i / 8
        a = math.radians(lerp(-46, 118, t))
        c = V(0, math.cos(a) * 0.80, math.sin(a) * 0.76)
        d = unit(c + V(0, 0.15, 0.25))
        for x in (-0.05, 0.05):
            p.add(lock(curve([c, c + d * 0.26 + V(x, 0, 0.02), c + d * 0.42 + V(x * 1.4, -0.02, 0.20), c + d * 0.40 + V(x, -0.14, 0.40)], 2), 0.24, 0.10, out=(math.copysign(1, x), 0, 0), root=0.8, peak=0.35, point=0.8), "main", flat=0.9)
    p.add(tube([(0, math.cos(math.radians(a)) * 0.82, math.sin(math.radians(a)) * 0.78) for a in range(-50, 125, 20)], 0.05, 5), "trim")


@h_("wings")
def _(p):
    for s in (1, -1):
        for i in range(5):
            b = V(s * 0.74, 0.12 - i * 0.055, 0.02 + i * 0.05)
            L = 0.86 - i * 0.12
            d = unit(V(s * (0.30 + i * 0.06), 1.0 - i * 0.20, 0.55 + i * 0.14))
            p.add(lock(curve([b, b + V(s * 0.12, 0.10, 0.06), b + d * L * 0.6 + V(s * 0.10, 0, 0), b + d * L], 3), 0.22, 0.05, out=(s, 0, 0), root=0.6, peak=0.45, point=0.8), "main", flat=0.93 - 0.03 * i)
        p.add(on_head(gem((0, 0, 0), 0.13, 0.13, 0.08, 6), s * 1.12, 0.06, 0.05), "trim")


@h_("horns")
def _(p):
    for s in (1, -1):
        P = curve([(s * 0.60, 0.34, -0.10), (s * 0.94, 0.44, -0.10), (s * 1.10, 0.76, -0.16), (s * 0.98, 1.12, -0.26)], 4)
        p.add(tube(P, 0.15, 8, radii=[1, 0.92, 0.7, 0.42, 0.04]), "main", flat=0.9)
        for t in (0.12, 0.26, 0.40):
            i = int(t * (len(P) - 1))
            c, d = V(*P[i]), unit(V(*P[i + 1]) - V(*P[i]))
            r = 0.15 * float(np.interp(t, [0, 0.25, 0.5, 0.75, 1], [1, 0.92, 0.7, 0.42, 0.04])) + 0.02
            e1 = unit(np.cross(d, V(0, 0, 1)))
            e2 = np.cross(d, e1)
            p.add(tube([c + (e1 * math.cos(a) + e2 * math.sin(a)) * r for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)], 0.022, 4, closed=True), "trim")


@h_("spikes")
def _(p):
    for a in (-55, -20, 15, 50, 85):
        c = V(0, math.cos(math.radians(a)) * 0.80, math.sin(math.radians(a)) * 0.74)
        d = unit(c)
        p.add(lock([c, c + d * 0.2, c + d * (0.48 if a < 60 else 0.36)], 0.17, 0.085, out=(1, 0, 0), root=1, peak=0.05, point=0.2), "main")
    for s in (1, -1):
        for u, v in ((0.75, 0.38), (1.45, 0.38)):
            q = SD(s * u, v, 0)
            d = unit(q * V(1, 0.6, 1))
            p.add(lock([q, q + d * 0.16, q + d * 0.36], 0.15, 0.08, out=(0, 1, 0), root=1, peak=0.05, point=0.2), "main")


@h_("kabuto")
def _(p):
    """a lamellar helm: a ribbed bowl, stepped neck plates turned back at the front, a crescent"""
    dome(p, 0.22)
    for k in range(10):
        a = math.radians(36 * k)
        p.add(tube([(math.sin(a) * r * 1.01, y, -math.cos(a) * r * 1.01) for y, r in [(float(y), float(r)) for y, r in DOME[2:]]], 0.022, 4), "trim", flat=0.95)
    p.add(sheet([(-0.62, 0.30), (0.62, 0.30), (0.52, 0.16), (-0.52, 0.16)], lambda u, v, off=0.0: V(u, 0.20 + (v - 0.23) * 0.6, -0.78 - 0.12 * (1 - (u / 0.62) ** 2) - (0.30 - v) * 0.6 - off), t=0.05, b=0.018, cu=3, back=True), "main", flat=0.9)
    for k in range(3):
        R_ = [(-0.7, 0.80 + k * 0.075), (0.3, 0.76 + k * 0.075)]
        S = round_S(R_)
        y1 = 0.18 - k * 0.20
        p.add(sheet([(0.86, y1), (BACKH, y1), (BACKH, y1 - 0.24), (0.92, y1 - 0.24)], S, t=0.05, b=0.016, cu=CUA, back=True), "main", flat=0.86)
        p.add(sheet([(-0.86, y1), (-BACKH, y1), (-BACKH, y1 - 0.24), (-0.92, y1 - 0.24)], S, t=0.05, b=0.016, cu=CUA, back=True), "main", flat=0.86)
        for s in (1, -1):
            p.add(line([(s * 0.90, y1 - 0.21), (s * (BACKH - 0.01), y1 - 0.21)], S, w=0.025, t=0.02, off=0.046, cu=CUA), "trim")
    for s in (1, -1):
        p.add(lock(curve([(s * 0.04, 0.36, -0.80), (s * 0.34, 0.50, -0.80), (s * 0.52, 0.80, -0.76), (s * 0.46, 1.14, -0.72)], 4), 0.17, 0.05, out=(0, 0, -1), root=0.9, peak=0.2, point=0.7), "metal")
    p.add(gem((0, 0.36, -0.78), 0.11, 0.11, 0.08, 8), "metal")


@h_("visor")
def _(p):
    """a raid helmet: a hard shell, side rails, a wide lit visor"""
    dome(p, 0.18)
    wrap(p, [(0.80, 0.22), (BACKH, 0.22), (BACKH, -0.34), (1.30, -0.40), (0.96, -0.10)], "main", 0.055, 0.84, both=True)
    wrap(p, [(-1.0, 0.24), (1.0, 0.24), (0.98, 0.14), (-0.98, 0.14)], "trim", 0.075, 0.9)
    p.add(sheet([(-0.92, 0.14), (0.92, 0.14), (0.80, -0.16), (0.24, -0.20), (0.0, -0.12), (-0.24, -0.20), (-0.80, -0.16)], SD, t=0.045, b=0.018, off=0.015, cu=CUA), "glow", flat=0.8)
    for s in (1, -1):
        p.add(on_head(box(0, 0, -0.05, 0.26, 0.30, 0.10, 0.03), s * 1.25, 0.05, 0.05), "trim", flat=0.86)
    p.add(tube([(0.80, -0.05, -0.1), (0.72, -0.42, -0.42), (0.30, -0.46, -0.66)], 0.03, 5), "dark")


@h_("hood")
def _(p):
    """a hood up: a deep soft peak, its cloth falling to the shoulders"""

    def fn(u, v):
        a = lerp(-1.0, 1.0, u)  # round the face's opening, from one side of the chin to the other
        A = a * math.radians(128)
        k = v
        # the section's size and place, from the rim to the back
        rx = lerp(0.74, 0.80, min(1, k * 2)) if k < 0.55 else lerp(0.80, 0.02, ((k - 0.55) / 0.45) ** 1.6)
        ry = lerp(0.92, 0.90, k) if k < 0.55 else lerp(0.90, 0.02, ((k - 0.55) / 0.45) ** 1.6)
        z = lerp(-0.84, 0.80, k ** 0.85) + 0.16 * abs(a) ** 2 * (1 - k)
        x = rx * math.sin(A)
        y = ry * math.cos(A) * (1.0 if abs(A) < math.pi / 2 else 1.15) + 0.02
        # a point at the front's top, and a ridge
        y += 0.10 * max(0, 1 - abs(a) * 3.0) * (1 - k)
        z -= 0.10 * max(0, 1 - abs(a) * 2.2) * (1 - k)
        return V(x, max(y, -0.74), z)

    p.add(grid(fn, 18, 9, t=0.06), "main", flat=0.84)
    p.add(tube([fn(i / 18, 0.0) for i in range(19)], 0.045, 5), "trim", flat=0.94)
    for k in (0.35, 0.7):
        p.add(tube([fn(i / 18, k) * V(1.01, 1.01, 1) for i in range(2, 17)], 0.022, 4), "main", flat=0.97)


@h_("hood_drape", )
def _(p):
    """its cloth over the shoulders"""
    def fn(u, v):
        a = lerp(34, 326, u)
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        r = lerp(0.70, 1.02, v ** 0.8)
        return V(s * r * 1.05, lerp(-0.50, -0.80, v) - 0.05 * abs(c) * v, -c * r * 0.80 + 0.02)
    p.add(grid(fn, 18, 3, t=0.05), "main", flat=0.84)
    p.add(tube([fn(i / 18, 1.0) for i in range(19)], 0.03, 5), "trim", flat=0.94)


@h_("mask")
def _(p):
    """a cloth or a plate over the nose and mouth"""
    q = [(-0.80, 0.0), (0.0, 0.03), (0.80, 0.0), (0.74, -0.42), (0.36, -0.58), (0.0, -0.60), (-0.36, -0.58), (-0.74, -0.42)]
    S = lambda u, v, off=0.0: (lambda r: V(r * math.sin(u / HR), v, -r * math.cos(u / HR) - 0.07 * max(0, 1 - abs(u) / 0.4)))(0.665 - 0.10 * max(0, -v - 0.40) + off)
    p.add(sheet(q, S, t=0.04, b=0.014, cu=CUA, cv=[-0.2, -0.4]), "main", flat=0.88)
    p.add(line([(-0.78, -0.03), (0.0, 0.0), (0.78, -0.03)], S, w=0.022, t=0.018, off=0.036, cu=CUA), "trim")
    p.add(line([(0.0, -0.02), (0.0, -0.56)], S, w=0.016, t=0.014, off=0.036), "main", flat=1.0)


@h_("cap")
def _(p):
    """an officer's cap: a stiff crown, a band, a glossy peak, a badge"""
    p.add(ring_rows([(0.70, 0.30), (0.72, 0.70, 0.72), (0.66, 0.88, 0.90, "e"), (0.58, 0.86, 0.88, "e"), (0.36, 0.72)], bottom=False), "main", flat=0.9)
    p.add(ring_rows([(0.38, 0.70), (0.38, 0.735, "e"), (0.36, 0.745, "e"), (0.18, 0.745), (0.17, 0.70, "e")], top=False, bottom=False), "trim", flat=0.9)
    p.add(sheet([(-0.60, 0.0), (0.60, 0.0), (0.46, 0.30), (0.0, 0.42), (-0.46, 0.30)], lambda u, v, off=0.0: V(u, 0.20 - v * 0.42 - 0.10 * (u / 0.6) ** 2 + off, -math.sqrt(max(0.02, 0.72 ** 2 - u * u)) * (1 if v < 0.01 else 1) - v), t=0.05, b=0.018, cu=5, back=True), "dark", flat=0.9)
    p.add(gem((0, 0.46, -0.86), 0.12, 0.13, 0.06, 6), "metal")


@h_("hard")
def _(p):
    p.add(ring_rows([(0.80, 0.05), (0.78, 0.34), (0.66, 0.60), (0.44, 0.735), (0.20, 0.755), (0.18, 0.70, "e")], bottom=False), "main", flat=0.92)
    p.add(ring_rows([(0.24, 0.74), (0.23, 0.90, 0.98, "e"), (0.20, 0.92, 1.0, "e"), (0.17, 0.90, 0.98, "e"), (0.17, 0.72)], top=False, bottom=False), "main", flat=0.95)
    for x in (-0.16, 0.0, 0.16):
        p.add(tube([(x, 0.42, -0.72), (x, 0.70, -0.52), (x, 0.82, 0.0), (x, 0.70, 0.52), (x, 0.42, 0.72)], 0.05, 5), "main", flat=1.0)
    p.add(box(0, 0.42, -0.80, 0.24, 0.18, 0.14, 0.03), "dark")
    p.add(gem((0, 0.42, -0.86), 0.085, 0.07, 0.04, 8), "glow")


@h_("bucket")
def _(p):
    p.add(ring_rows([(0.80, 0.30), (0.80, 0.58), (0.74, 0.65, "e"), (0.26, 0.735), (0.24, 0.735)], bottom=False), "main", flat=0.9)
    p.add(ring_rows([(0.30, 0.70), (0.28, 0.76, "e"), (0.0, 1.02), (-0.04, 1.03, "e"), (-0.05, 0.99, "e"), (0.20, 0.72)], top=False, bottom=False), "main", flat=0.9)
    for y, r in ((0.17, 0.86), (0.07, 0.945)):
        p.add(tube(ring_path(r, r, y + 0.02, 24), 0.012, 4, closed=True), "trim")
    p.add(ring_rows([(0.38, 0.70), (0.38, 0.735, "e"), (0.36, 0.745, "e"), (0.26, 0.755), (0.25, 0.70, "e")], top=False, bottom=False), "trim", flat=0.9)


@h_("fur")
def _(p):
    p.add(ring_rows([(0.84, 0.20), (0.82, 0.55), (0.70, 0.70, "e"), (0.40, 0.74)], bottom=False), "main", flat=0.88)
    rng = np.random.RandomState(3)
    for k, (y, r, n) in enumerate(((0.42, 0.72, 16), (0.24, 0.74, 17))):
        for i in range(n):
            a = 2 * math.pi * (i + k * 0.5) / n
            o = V(math.sin(a), 0, -math.cos(a))
            c = o * r + V(0, y, 0)
            p.add(lock(curve([c - o * 0.05 + V(0, 0.10, 0), c + o * 0.10 + V(0, 0.05, 0), c + o * 0.12 + V(0, -0.08, 0), c + o * 0.04 + V(rng.uniform(-0.05, 0.05), -0.22, 0)], 2), 0.32, 0.12, out=lambda q, o=o: o + V(0, 0.4, 0), root=0.7, peak=0.4), "trim", flat=0.9)
    for s in (1, -1):
        p.add(sheet([(s * 0.86, 0.20), (s * 1.44, 0.20), (s * 1.38, -0.40), (s * 1.12, -0.52), (s * 0.92, -0.38)], SD, t=0.08, b=0.03, cu=CUA, cv=[-0.2], back=True), "trim", flat=0.86)


@h_("feather")
def _(p):
    """a long feather and its pin at the hat's side"""
    P = curve([(0.70, 0.36, -0.20), (0.82, 0.72, -0.02), (0.80, 1.10, 0.30), (0.62, 1.26, 0.72)], 4)
    p.add(lock(P, 0.30, 0.035, out=(1, 0.2, -0.3), root=0.3, peak=0.5, point=0.9), "main", flat=0.92)
    p.add(tube(P, 0.018, 4, radii=[1, 0.3]), "trim")
    p.add(gem((0.735, 0.36, -0.22), 0.07, 0.07, 0.05, 6).rot("y", 0), "metal")


@h_("tricorn")
def _(p):
    """a hunter's cap: a soft crown, a folded brim to a point"""
    p.add(ring_rows([(0.84, 0.10), (0.80, 0.46), (0.62, 0.66), (0.26, 0.73)], bottom=False), "main", flat=0.88)

    def fn(u, v):
        a = 2 * math.pi * u
        r = lerp(0.73, 0.98 + 0.26 * max(0, math.cos(a)) ** 4, v)
        return V(r * math.sin(a), 0.24 + v * (0.26 * abs(math.sin(a)) ** 1.5 - 0.02), -r * math.cos(a))

    p.add(grid(fn, 22, 2, t=-0.045, wrap=True), "main", flat=0.92)
    p.add(tube([fn(i / 22, 1.0) for i in range(22)], 0.024, 4, closed=True), "trim")
    p.add(ring_rows([(0.40, 0.70), (0.40, 0.735, "e"), (0.28, 0.75), (0.27, 0.70, "e")], top=False, bottom=False), "trim", flat=0.9)

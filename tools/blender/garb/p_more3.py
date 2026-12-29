"""
THE SECOND PACK, third book: single pieces out of the Gates (Hunter/WearablesGate PIECES), one of a kind each.
Made as p_more.py is.
"""
from p_more2 import *


def star_(p, c, r, ax, slot, t=0.03):
    d = unit(V(*ax))
    e = unit(np.cross(V(0, 1, 0.02), d))
    p.add(sheet(star4(r, r * 1.25, 0.32), plane(tuple(V(*c)), tuple(e), tuple(np.cross(d, e))), t=t, b=t * 0.25, back=True), slot, flat=1.0)


def eye(p, c, r, ax, slot="eye", pupil="dark"):
    c, ax = V(*c), unit(V(*ax))
    p.add(ball(c, r, n=8, m=5), slot, flat=1.0)
    p.add(disc(tuple(c + ax * r * 0.80), r * 0.62, r * 0.4, tuple(ax), 8, 0.004), pupil)


# ── ON THE HEAD ───────────────────────────────────────────────────────────────
@x_("bucket", "head")
def _(p):
    """a bucket, upside down, with two holes knocked in it"""
    p.add(ring_rows([(0.88, 0.60), (0.90, 0.64, "e"), (0.86, 0.66, "e"), (-0.30, 0.83), (-0.36, 0.86, "e"), (-0.44, 0.86, "e"), (-0.44, 0.80, "e")], bottom=False), "main", flat=0.94)
    for y, r in ((0.60, 0.70), (-0.12, 0.81)):
        p.add(tube(ring_path(r, r, y, 22), 0.028, 5, closed=True), "band")
    S = lambda u, v, off=0.0: V((0.765 - 0.13 * v + off) * math.sin(u / 0.76), v, -(0.765 - 0.13 * v + off) * math.cos(u / 0.76))
    for s in (-1, 1):
        o = [(s * 0.27 + 0.145 * math.cos(t), 0.10 + 0.105 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 9, endpoint=False)]
        p.add(sheet(ccw(o), S, t=0.02, b=0.004, off=0.004, cu=[s * 0.27]), "dark", flat=1.0)
        p.add(border(ccw(o), S, w=0.03, t=0.018, b=0.004, off=0.018), "band")
        p.add(disc((s * 0.83, -0.20, 0), 0.075, 0.05, (s, 0, 0), 9), "band")
    H = [V(0.86 * math.cos(a), -0.20 - 0.40 * math.sin(a), -0.92 * math.sin(a)) for a in np.linspace(0, math.pi, 17)]
    p.add(tube(H, 0.026, 5), "band")
    p.add(tube([H[7], H[8], H[9]], 0.055, 7), "wood")
    o = [(-0.60, 0.62), (-0.44, 0.66), (-0.38, 0.40), (-0.44, 0.10), (-0.52, 0.30)]
    p.add(sheet(ccw(o), S, t=0.008, b=0.002, off=0.004, cu=[-0.5]), "rust", flat=1.0)


@x_("rook_helm", "head")
def _(p):
    """the rook of a chess set, with a slit to see through"""
    p.add(ring_rows([(0.86, 0.80), (0.84, 0.88, "e"), (0.60, 0.88), (0.54, 0.80, "e"), (0.42, 0.72), (0.10, 0.715), (-0.22, 0.75), (-0.32, 0.84, "e"), (-0.42, 0.88), (-0.52, 0.86, "e"), (-0.52, 0.78, "e")], bottom=False), "main", flat=0.94)
    for k in range(7):
        a = 2 * math.pi * (k + 0.5) / 7
        S = lambda u, v, off=0.0, a=a: V((0.70 + off) * math.sin(a + u / 0.84), v, -(0.70 + off) * math.cos(a + u / 0.84))
        p.add(sheet([(-0.21, 0.80), (0.21, 0.80), (0.21, 1.12), (-0.21, 1.12)], S, t=0.185, b=0.03, cu=[-0.1, 0, 0.1], back=True), "main", flat=0.96)
    S = lambda u, v, off=0.0: V((0.72 + off) * math.sin(u / 0.72), v, -(0.72 + off) * math.cos(u / 0.72))
    p.add(sheet([(-0.42, 0.03), (0.42, 0.03), (0.42, 0.17), (-0.42, 0.17)], S, t=0.012, b=0.003, off=0.006, cu=FU), "dark", flat=1.0)
    p.add(sheet([(-0.055, -0.20), (0.055, -0.20), (0.055, 0.035), (-0.055, 0.035)], S, t=0.012, b=0.003, off=0.018), "dark", flat=1.0)
    for y, r in ((0.50, 0.785), (-0.27, 0.80)):
        p.add(tube(ring_path(r, r, y, 22), 0.032, 5, closed=True), "gold")


@x_("hawk_hood", "head")
def _(p):
    """a hood of hawk's feathers, the beak over your brow and eyes of its own"""
    def hood(u, v):
        a = math.radians(lerp(62, 298, u))
        r = 0.715 + 0.05 * v
        return V(r * math.sin(a), lerp(0.40, -0.52, v), -r * math.cos(a))
    p.add(grid(hood, 18, 4, t=-0.05), "main", flat=0.86)
    p.add(ring_rows([(0.80, 0.18), (0.76, 0.38), (0.64, 0.58), (0.46, 0.705), (0.34, 0.745), (0.30, 0.70, "e")], bottom=False), "main", flat=0.92)
    for lap, (y, n, w, h, sl) in enumerate(((0.40, 11, 0.15, 0.36, "dark"), (0.10, 11, 0.15, 0.36, "main"), (-0.20, 12, 0.15, 0.40, "dark"))):
        for k in range(n):
            a = math.radians(lerp(66, 294, (k + 0.5 * (lap % 2)) / (n - 1)))
            if a > math.radians(296):
                continue
            d = V(math.sin(a), 0, -math.cos(a))
            o = d * (0.765 + 0.02 * lap) + V(0, y, 0)
            p.add(sheet(leaf2(w, h, 0.55), plane(tuple(o), tuple(unit(np.cross(V(0, 1, 0), d))), tuple(unit(V(0, -1, 0) + d * 0.16))), t=0.024, b=0.007, back=True), sl if k % 3 else "white", flat=0.95)
    for k in range(9):  # (feathers of the crown, swept back)
        a = math.radians(-64 + 16 * k)
        o = V(0.52 * math.sin(a), 0.70 - 0.10 * abs(math.sin(a)), -0.30 * math.cos(a) + 0.05)
        d = unit(V(math.sin(a) * 0.4, 0.42, 1))
        p.add(sheet(leaf2(0.12, 0.52 - 0.03 * abs(k - 4)), plane(tuple(o), tuple(unit(np.cross(d, V(0, 1, 0)))), tuple(d)), t=0.026, b=0.008, back=True), "dark" if k % 2 else "main", flat=0.98)
    B = curve([(0, 0.52, -0.66), (0, 0.50, -0.92), (0, 0.38, -1.10), (0, 0.18, -1.12)], 3)
    p.add(tube(B, 0.18, 8, radii=[lerp(1.15, 0.05, (i / (len(B) - 1)) ** 1.4) for i in range(len(B))]), "beak", flat=0.98)
    for s in (-1, 1):
        eye(p, (s * 0.31, 0.50, -0.66), 0.105, (s * 0.42, 0.05, -1))
        p.add(sheet(leaf2(0.075, 0.42, 0.5), plane((s * 0.10, 0.60, -0.76), (0, 0.6, -0.8), (s, 0.22, 0.45)), t=0.04, b=0.012, back=True), "dark", flat=0.9)


# ── AT THE FACE AND THE EARS ─────────────────────────────────────────────────
@x_("lenses", "head", ao=False)
def _(p):
    """a mender's three lenses on a band: one down over the eye, two swung up"""
    p.add(tube(ring_path(0.70, 0.70, 0.30, 24), 0.06, 5, closed=True, flat=0.7), "leather", flat=0.9)
    p.add(disc((0.26, 0.31, -0.70), 0.13, 0.08, (0.34, 0, -1), 10), "brass")
    c = V(0.27, 0.05, -0.80)
    p.add(hoop(tuple(c), 0.19, (0.25, 0, -1), 0.036, 16, 5), "brass")
    p.add(disc(tuple(c), 0.17, 0.02, (0.25, 0, -1), 12), "glass", flat=1.0)
    p.add(tube([(0.27, 0.30, -0.74), (0.28, 0.23, -0.79)], 0.035, 5), "brass")
    for x, y, r, sl, ax in ((0.58, 0.52, 0.155, "red", (0.65, 0.35, -1)), (0.10, 0.66, 0.135, "green", (0.05, 0.5, -1))):
        o = V(x, y, -0.62)
        p.add(hoop(tuple(o), r, ax, 0.03, 14, 5), "brass")
        p.add(disc(tuple(o), r - 0.015, 0.02, ax, 12), sl, flat=1.0)
        p.add(tube([(0.30, 0.33, -0.76), tuple(o + V((0.30 - x) * 0.45, (0.33 - y) * 0.6, -0.03))], 0.026, 5), "brass")
    for s in (-1, 1):
        p.add(ball((s * 0.70, 0.30, 0), 0.055, n=6, m=4), "brass")


@x_("pegs", "head", ao=False)
def _(p):
    """three clothes-pegs, clipped along the hair"""
    for x, y, z, a, c in ((0.60, 0.44, -0.34, -18, "red"), (0.69, 0.26, -0.20, -6, "wood"), (0.72, 0.06, -0.06, 6, "blue")):
        for s in (-1, 1):
            m = box(0, -0.02, s * 0.034, 0.085, 0.40, 0.045, 0.012)
            m.add(box(0, -0.20, s * 0.026, 0.085, 0.06, 0.05, 0.010))
            p.add(m.rot("x", 5 * s).rot("z", a - 14).move(x + 0.05, y, z), c, flat=0.98)
        k = Mesh()
        k.add(tube([(-0.055, 0.0, 0), (0.055, 0.0, 0)], 0.045, 7))
        p.add(k.rot("z", a - 14).move(x + 0.05, y + 0.02, z), "steel")


@x_("ear_trumpets", "head", ao=False)
def _(p):
    """two brass ear trumpets, for hearing round corners"""
    for s in (-1, 1):
        C = [np.array(c) for c in curve([(s * 0.60, 0.02, -0.02), (s * 0.80, 0.04, 0.04), (s * 0.98, 0.16, 0.06), (s * 1.10, 0.42, -0.02), (s * 1.14, 0.66, -0.16)], 4)]
        n = len(C)
        p.add(tube(C, 0.30, 11, radii=[0.18 + 0.82 * (i / (n - 1)) ** 3.2 for i in range(n)], caps=True), "brass", flat=0.95)
        t = unit(C[-1] - C[-2])
        p.add(hoop(tuple(C[-1]), 0.30, tuple(t), 0.03, 16, 5), "brass", flat=1.0)
        p.add(disc(tuple(C[-1]), 0.27, 0.02, tuple(t), 12), "dark", flat=0.9)
        p.add(tube([C[6] - t * 0.03, C[6] + t * 0.03], 0.085, 8), "dark")
    P = [V(0.665 * math.sin(a), 0.665 * math.cos(a) + 0.02, 0.02) for a in np.linspace(-1.5, 1.5, 15)]
    p.add(tube(P, 0.034, 5), "brass")


@x_("fountain_drops", "head", ao=False)
def _(p):
    """two drops of a fountain, each about to fall off the one above"""
    for s in (-1, 1):
        a = V(s * 0.71, 0.02, 0.0)
        p.add(ball(tuple(a), 0.06, n=8, m=5), "silver")
        y = -0.06
        for k, r in enumerate((0.055, 0.078, 0.115)):
            c = a + V(s * 0.03, y - r * 1.4, 0)
            p.add(tube([c + V(0, r * 1.7, 0), c + V(0, r * 0.7, 0), c, c - V(0, r * 0.72, 0), c - V(0, r, 0)], r, 8, radii=[0.06, 0.62, 1.0, 0.66, 0.1]), "drop", flat=1.0)
            p.add(ball(tuple(c + V(s * r * 0.55, r * 0.15, -r * 0.6)), r * 0.24, n=5, m=3), "white", flat=1.0)
            y -= r * 3.1
        p.add(hoop(tuple(a + V(s * 0.03, y + 0.05, 0)), 0.10, (0, 1, 0), 0.016, 12, 4), "silver")
        p.add(hoop(tuple(a + V(s * 0.03, y - 0.02, 0)), 0.16, (0, 1, 0), 0.012, 14, 4), "silver")


# ── ON THE SHOULDER ──────────────────────────────────────────────────────────
@x_("frog")
def _(p):
    """a fat green frog, half asleep on the left shoulder"""
    o = V(-0.88, 1.04, -0.05)
    p.add(ball(o + V(0, 0.20, 0.04), 0.26, 0.78, n=11, m=7, sz=1.12), "main", flat=0.96)
    p.add(ball(o + V(0, 0.16, -0.06), 0.235, 0.66, n=10, m=6, sz=1.0), "belly", flat=0.98)
    p.add(ball(o + V(0, 0.36, -0.13), 0.215, 0.62, n=10, m=6, sz=1.0), "main", flat=1.0)
    p.add(tube(curve([o + V(-0.19, 0.34, -0.22), o + V(-0.10, 0.315, -0.325), o + V(0.10, 0.315, -0.325), o + V(0.19, 0.34, -0.22)], 3), 0.014, 4), "dark")
    for s in (-1, 1):
        c = o + V(s * 0.125, 0.48, -0.16)
        p.add(ball(c, 0.082, n=8, m=5), "main", flat=0.97)
        p.add(disc(tuple(c + V(s * 0.02, -0.004, -0.062)), 0.052, 0.022, (s * 0.35, 0.05, -1), 9), "eye", flat=1.0)
        p.add(sheet([(-0.04, -0.012), (0.04, -0.012), (0.04, 0.012), (-0.04, 0.012)], plane(tuple(c + V(s * 0.027, -0.012, -0.090)), (-1, 0, -s * 0.35), (0, 1, 0)), t=0.012, b=0.002, back=True), "dark")
        # (the folded back leg, and the front one with its toes)
        p.add(ball(o + V(s * 0.24, 0.14, 0.14), 0.13, 0.85, n=8, m=5, sz=1.25), "main", flat=0.9)
        p.add(tube([o + V(s * 0.27, 0.06, 0.02), o + V(s * 0.27, 0.02, -0.16)], 0.045, 6), "main")
        p.add(tube([o + V(s * 0.15, 0.20, -0.20), o + V(s * 0.17, 0.04, -0.27)], 0.042, 6), "main")
        for d in (-0.05, 0.0, 0.05):
            for q in (o + V(s * 0.17, 0.018, -0.27), o + V(s * 0.27, 0.018, -0.16)):
                p.add(tube([q, q + V(d, -0.004, -0.09)], 0.017, 4), "main")
                p.add(ball(q + V(d, 0.0, -0.095), 0.024, n=5, m=3), "belly")
    for x, y, z in ((0.10, 0.36, 0.10), (-0.08, 0.38, 0.05), (0.0, 0.36, 0.20)):
        p.add(ball(o + V(x, y, z), 0.028, n=5, m=3), "belly")


@x_("owl")
def _(p):
    """an owl on the right shoulder, looking wherever you aren't"""
    o = V(0.94, 1.02, 0.0)
    p.add(ball(o + V(0, 0.32, 0.02), 0.25, 1.32, n=11, m=8, sz=0.95), "main", flat=0.94)
    p.add(ball(o + V(0, 0.28, -0.07), 0.20, 1.25, n=9, m=6, sz=0.92), "face", flat=0.94)
    h = o + V(0, 0.74, -0.03)
    p.add(ball(h, 0.245, 0.86, n=11, m=7), "main", flat=0.98)
    for s in (-1, 1):
        ax = unit(V(s * 0.34, 0.0, -1))
        p.add(disc(tuple(h + V(s * 0.105, 0.0, -0.165)), 0.125, 0.045, tuple(ax), 12), "face", flat=1.0)
        p.add(disc(tuple(h + V(s * 0.105, 0.005, -0.165) + ax * 0.04), 0.075, 0.025, tuple(ax), 10), "eye", flat=1.0)
        p.add(disc(tuple(h + V(s * 0.105, 0.005, -0.165) + ax * 0.062), 0.040, 0.016, tuple(ax), 8), "dark", flat=1.0)
        p.add(sheet(leaf2(0.065, 0.22), plane(tuple(h + V(s * 0.11, 0.13, -0.08)), (1, 0, 0), (s * 0.55, 1, 0.1)), t=0.05, b=0.014, back=True), "wing", flat=0.95)
        for k in range(5):
            p.add(sheet(leaf2(0.10, 0.44 - 0.04 * k), plane(tuple(o + V(s * (0.225 + 0.008 * k), 0.54 - 0.07 * k, -0.10 + 0.05 * k)), (0, 0.2, 1), (-s * 0.05, -1, 0.32)), t=0.03, b=0.009, back=True), "wing" if k % 2 == 0 else "main", flat=0.95)
        for d in (-0.05, 0.0, 0.05):
            p.add(tube([o + V(s * 0.09, 0.02, -0.08), o + V(s * 0.09 + d, 0.0, -0.20)], 0.024, 5), "eye")
    p.add(tube([h + V(0, 0.0, -0.225), h + V(0, -0.05, -0.29), h + V(0, -0.12, -0.27)], 0.045, 6, radii=[1, 0.8, 0.08]), "eye")
    for d in (-16, 0, 16):
        p.add(sheet(at(leaf2(0.085, 0.36), 0, 0, 1, d), plane(tuple(o + V(0, 0.16, 0.18)), (1, 0, 0), (0, -0.72, 0.7)), t=0.028, b=0.008, back=True), "wing", flat=0.92)
    for y, n in ((0.40, 3), (0.28, 4), (0.16, 3)):
        for k in range(n):
            x = (k - (n - 1) / 2) * 0.085
            p.add(sheet([(-0.03, 0.02), (0.03, 0.02), (0, -0.045)], FRONT(o[2] - 0.262 + 0.9 * x * x + 0.5 * (y - 0.28) ** 2, o[0] + x, o[1] + y), t=0.018, b=0.004), "wing", flat=1.0)


@x_("ember_newt")
def _(p):
    """a small red salamander, lying across the collar with its tail alight"""
    B = curve([(0.98, 1.10, -0.50), (0.94, 1.12, -0.30), (0.80, 1.12, 0.02), (0.90, 1.11, 0.30), (0.62, 1.12, 0.50), (0.26, 1.14, 0.60), (0.06, 1.30, 0.66), (0.10, 1.52, 0.68)], 4)
    n = len(B)
    k_ = [0.62, 0.92, 1.0, 1.04, 1.06, 0.95, 0.72, 0.5, 0.35, 0.12]
    p.add(tube(B, 0.125, 8, radii=[float(np.interp(i / (n - 1), np.linspace(0, 1, len(k_)), k_)) for i in range(n)]), "main", flat=0.96)
    h = V(0.99, 1.13, -0.58)
    p.add(ball(h, 0.135, 0.72, n=10, m=6, sz=1.35), "main", flat=1.0)
    for s in (-1, 1):
        eye(p, h + V(s * 0.085, 0.065, -0.03), 0.040, (s, 0.4, -0.5), "glow")
        for i in (4, 12):
            q = V(*B[i])
            t = unit(V(*B[i + 1]) - V(*B[i - 1]))
            sd = unit(np.cross(V(0, 1, 0), t)) * s
            a, b = q + sd * 0.10 - V(0, 0.02, 0), q + sd * 0.24 - V(0, 0.075, 0) + t * -0.05
            p.add(tube([a, (a + b) / 2 + V(0, 0.03, 0), b], 0.040, 5), "main")
            for d in (-0.5, 0.0, 0.5):
                p.add(tube([b, b + unit(sd - t * 0.8 + t * d) * 0.075], 0.015, 4), "dark")
    for i in range(1, n - 6, 2):
        q = V(*B[i])
        p.add(gem((0, 0, 0), 0.032, 0.05, 0.03, 4).move(*(q + V(0, 0.125 * (1.0 - 0.45 * i / n), 0))), "glow" if i % 4 == 1 else "dark", flat=1.0)
    e = V(*B[-1])
    for dx, hgt, r, sl in ((0, 0.40, 0.095, "glow"), (0.07, 0.26, 0.06, "main"), (-0.07, 0.28, 0.06, "glow")):
        p.add(tube(curve([e + V(dx * 0.4, -0.10, 0), e + V(dx * 1.4, hgt * 0.4, 0.02), e + V(dx * 0.6, hgt, 0)], 3), r, 6, radii=[0.4, 0.95, 1.05, 0.9, 0.6, 0.3, 0.05]), sl, flat=1.0)


# ── ON THE BACK ───────────────────────────────────────────────────────────────
@x_("lamp_pole")
def _(p):
    """a night nurse's lamp on a bent pole: it hangs over you and shows the way"""
    p.add(box(0.42, -0.20, 0.60, 0.26, 0.90, 0.10, 0.03), "leather", flat=0.9)
    C = curve([(0.42, -0.95, 0.70), (0.42, 0.2, 0.72), (0.42, 1.30, 0.70), (0.41, 2.60, 0.60), (0.26, 3.18, 0.20), (-0.05, 3.28, -0.44), (-0.16, 3.18, -0.98)], 5)
    p.add(tube(C, 0.055, 7), "wood", flat=0.95)
    for y in (-0.45, 0.12):
        p.add(tube([(0.42, y - 0.05, 0.70), (0.42, y + 0.05, 0.71)], 0.085, 8), "iron")
    e = V(-0.16, 3.18, -0.98)
    p.add(hoop(tuple(e + V(0, -0.07, 0)), 0.065, (1, 0, 0), 0.02, 9, 4), "iron")
    c = e + V(0, -0.50, 0)
    p.add(tube([c + V(0, 0.34, 0), c + V(0, 0.30, 0), c + V(0, 0.18, 0), c + V(0, 0.15, 0)], 0.21, 6, radii=[0.18, 0.5, 1.05, 0.95]), "iron", flat=0.95)
    p.add(tube([c + V(0, -0.16, 0), c + V(0, -0.20, 0), c + V(0, -0.25, 0)], 0.20, 6, radii=[0.95, 1.05, 0.7]), "iron", flat=0.9)
    p.add(tube([c + V(0, 0.15, 0), c + V(0, -0.16, 0)], 0.165, 6), "glass", flat=1.0)
    p.add(tube(curve([c + V(0, -0.14, 0), c + V(0, -0.02, 0), c + V(0, 0.12, 0)], 3), 0.085, 7, radii=[0.6, 0.95, 1.0, 0.8, 0.5, 0.25, 0.05]), "glow", flat=1.0)
    for k in range(6):
        a = 2 * math.pi * k / 6
        d = V(math.cos(a), 0, math.sin(a)) * 0.185
        p.add(tube([c + d + V(0, 0.16, 0), c + d + V(0, -0.17, 0)], 0.016, 4), "iron")
    # (a nurse's band tied to the pole, and the strap that carries it)
    p.add(sheet(ccw([(0, 0), (0.30, -0.05), (0.26, -0.42), (0.13, -0.34), (0.0, -0.44)]), plane((0.44, 1.02, 0.74), (0.9, 0, 0.42), (0, 1, 0)), t=0.025, b=0.007, back=True), "cloth", flat=0.96)
    for w, h in ((0.03, 0.09), (0.09, 0.03)):
        p.add(sheet([(-w, -h), (w, -h), (w, h), (-w, h)], plane((0.575, 0.84, 0.798), (0.9, 0, 0.42), (0, 1, 0)), t=0.045, b=0.005, back=True), "red")
    p.add(tube(curve([(0.42, 0.20, 0.62), (0.56, 1.04, 0.34), (0.54, 1.09, 0.0), (0.44, 0.98, -0.50), (-0.10, 0.05, -0.60), (-0.74, -0.80, -0.56), (-1.06, -0.86, -0.10), (-0.90, -0.80, 0.54), (0.10, -0.40, 0.62)], 3), 0.055, 5, flat=0.8), "leather", flat=0.9)


@x_("curtain_cape")
def _(p):
    """a stage curtain worn as a cape, its rail still on it"""
    rail = curve([(-1.20, 1.10, 0.62), (-0.6, 1.12, 0.68), (0, 1.13, 0.71), (0.6, 1.12, 0.68), (1.20, 1.10, 0.62)], 4)
    p.add(tube(rail, 0.045, 6), "brass")
    for e in (rail[0], rail[-1]):
        p.add(ball(tuple(e), 0.10, n=8, m=5), "brass")

    def cloth(u, v):
        x = lerp(-1.02, 1.02, u) * (1 + 0.10 * v)
        z = 0.61 + 0.16 * v + 0.10 * (1 - (2 * u - 1) ** 2) + 0.055 * math.sin(u * math.pi * 16) * (0.6 + 0.4 * v)
        return V(x, lerp(1.08, -2.05, v), z - 0.05 * abs(2 * u - 1) ** 3)
    p.add(grid(cloth, 48, 5, t=-0.045), "cloth", flat=0.95)
    for i in range(1, 16, 2):
        u = i / 16
        k = min(range(len(rail)), key=lambda j: abs(rail[j][0] - cloth(u, 0)[0]))
        p.add(hoop((cloth(u, 0)[0], rail[k][1], rail[k][2]), 0.075, (1, 0, 0), 0.018, 8, 4), "brass")
    for v, r in ((0.94, 0.03), (0.90, 0.016)):
        p.add(tube([cloth(i / 48, v) + V(0, 0, 0.055) for i in range(49)], r, 4), "gold")
    for i in range(0, 25):
        q = cloth(i / 24, 1.0)
        p.add(tube([q + V(0, 0.03, 0.02), q + V(0, -0.13, 0.03)], 0.036, 4, radii=[0.8, 1.0]), "gold")
    for s in (-1, 1):  # (held at the collar with its own rope)
        p.add(tube(curve([(s * 0.90, 1.12, 0.62), (s * 0.84, 1.13, 0.30), (s * 0.72, 1.12, -0.10), (s * 0.44, 0.98, -0.52), (0.0, 0.72, -0.60)], 3), 0.045, 5), "gold")
        p.add(tube([(s * 0.07, 0.72, -0.62), (s * 0.10, 0.52, -0.61)], 0.03, 5), "gold")
        p.add(tube([(s * 0.10, 0.54, -0.61), (s * 0.11, 0.34, -0.60)], 0.065, 7, radii=[0.7, 1.1]), "gold", flat=0.95)


@x_("spare_arms")
def _(p):
    """two wooden arms off a tailor's dummy, bolted to a plate on the back"""
    p.add(box(0, 0.10, 0.62, 0.92, 0.86, 0.12, 0.05), "leather", flat=0.9)
    p.add(disc((0, 0.10, 0.67), 0.20, 0.06, (0, 0, 1), 12), "steel")
    for x in (-0.36, 0.36):
        for y in (-0.24, 0.44):
            p.add(ball((x, y, 0.69), 0.045, n=6, m=4), "steel")
    for a, b, c in (((0.30, 0.36, 0.70), (1.06, 0.98, 0.98), (1.42, 1.72, 0.62)), ((-0.30, -0.12, 0.70), (-1.18, 0.02, 1.02), (-1.62, -0.58, 0.70))):
        a, b, c = V(*a), V(*b), V(*c)
        p.add(ball(tuple(a), 0.15, n=9, m=6), "joint")
        p.add(tube([a, lerp(a, b, 0.2), lerp(a, b, 0.55), lerp(a, b, 0.85), b], 0.155, 9, radii=[0.75, 1.0, 1.08, 0.85, 0.7]), "wood", flat=0.96)
        p.add(ball(tuple(b), 0.135, n=9, m=6), "joint")
        p.add(tube([b, lerp(b, c, 0.18), lerp(b, c, 0.5), lerp(b, c, 0.85), c], 0.145, 9, radii=[0.7, 1.0, 1.05, 0.75, 0.62]), "wood", flat=0.98)
        p.add(ball(tuple(c), 0.10, n=8, m=5), "joint")
        d = unit(c - b)  # (what a dummy has at the end: a smooth round block, no fingers)
        p.add(tube([c + d * 0.02, c + d * 0.12, c + d * 0.30, c + d * 0.38], 0.15, 8, radii=[0.6, 1.0, 1.0, 0.55]), "wood", flat=1.0)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.40, 0.44, 0.60), (s * 0.54, 1.02, 0.36), (s * 0.58, 1.09, 0.0), (s * 0.56, 1.00, -0.50), (s * 0.54, 0.3, -0.60), (s * 0.80, -0.50, -0.58)], 3), 0.06, 5, flat=0.8), "leather", flat=0.9)


@x_("dragonfly")
def _(p):
    """four long clear wings and a jeweled tail, worn straight out like the real thing"""
    P = curve([(0, 0.86, 0.62), (0, 0.50, 0.78), (0, 0.0, 0.80), (0, -0.60, 0.84), (0, -1.30, 0.98), (0, -1.80, 1.14)], 3)
    n = len(P)
    k_ = [0.7, 1.25, 1.3, 0.72, 0.56, 0.50, 0.45, 0.25]
    R = [float(np.interp(i / (n - 1), np.linspace(0, 1, len(k_)), k_)) for i in range(n)]
    p.add(tube(P, 0.15, 9, radii=R), "main", flat=0.96)
    for i in range(6, n - 1):
        t = unit(V(*P[i + 1]) - V(*P[i - 1]))
        p.add(hoop(tuple(P[i]), R[i] * 0.15 + 0.006, tuple(t), 0.02, 9, 4), "glow", flat=1.0)
    for s in (-1, 1):
        p.add(ball((s * 0.13, 0.98, 0.64), 0.13, n=9, m=6), "glow", flat=1.0)
        for (y, l, w, up, sweep) in ((0.62, 1.95, 0.27, 0.34, 0.26), (0.36, 1.75, 0.31, -0.06, 0.30)):
            o = V(s * 0.10, y, 0.80)
            d = unit(V(s, up, sweep))
            e = unit(np.cross(d, V(0, 0.25, 1))) * (-1 if s > 0 else 1)
            N_ = unit(np.cross(d, e))
            N_ = N_ if N_[2] > 0 else -N_
            S = lambda u, v, off=0.0, o=o, d=d, e=e, N_=N_: o + d * u + e * v + N_ * (off + 0.05 * math.sin(u * 1.6))
            q = [(0, -0.03), (0.30, -w * 0.40), (l * 0.55, -w * 0.92), (l * 0.85, -w * 0.82), (l, -w * 0.25), (l * 0.98, w * 0.20), (l * 0.75, w * 0.34), (l * 0.35, w * 0.26), (0, 0.05)]
            cu = [l * 0.2, l * 0.4, l * 0.6, l * 0.8]
            p.add(sheet(ccw(q), S, t=0.016, b=0.004, cu=cu, back=True), "wing", flat=1.0)
            p.add(border(ccw(q), S, w=0.028, t=0.024, b=0.004, off=-0.004, cu=cu, back=True), "vein", flat=1.0)
            p.add(line([(0.05, 0.0), (l * 0.5, -w * 0.12), (l * 0.94, -w * 0.10)], S, w=0.020, t=0.022, off=-0.003, step=0.3), "vein")
            for k in range(1, 6):
                u = l * k / 6.4
                p.add(line([(u, -w * 0.10), (u + 0.10, -w * (0.35 + 0.55 * math.sin(math.pi * k / 7)))], S, w=0.012, t=0.020, off=-0.002), "vein")
                p.add(line([(u, -w * 0.10), (u + 0.08, w * 0.24)], S, w=0.012, t=0.020, off=-0.002), "vein")
            p.add(sheet([(l * 0.84, w * 0.13), (l * 0.93, w * 0.13), (l * 0.93, w * 0.26), (l * 0.84, w * 0.27)], S, t=0.034, b=0.006, off=-0.008, back=True), "glow", flat=1.0)
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.16, 0.66, 0.62), (s * 0.52, 1.04, 0.34), (s * 0.54, 1.09, 0.0), (s * 0.48, 0.98, -0.50), (0.0, 0.42, -0.60)], 3), 0.040, 5), "vein")
    p.add(gem((0, 0.42, -0.60), 0.10, 0.10, 0.06, 6), "glow", flat=1.0)


@x_("door")
def _(p):
    """a whole front door on the back, in its frame, a light on behind the glass"""
    z = 0.80
    W_, H0, H1 = 0.62, -1.62, 1.10
    for s in (-1, 1):
        p.add(box(s * (W_ + 0.09), (H0 + H1) / 2, z, 0.17, H1 - H0 + 0.10, 0.26, 0.03), "frame", flat=0.95)
    p.add(box(0, H1 + 0.12, z, 2 * W_ + 0.50, 0.20, 0.32, 0.03), "frame", flat=0.98)
    p.add(box(0, H1 + 0.25, z, 2 * W_ + 0.62, 0.08, 0.38, 0.02), "frame", flat=1.0)
    p.add(box(0, H0 - 0.02, z + 0.02, 2 * W_ + 0.40, 0.12, 0.36, 0.03), "frame", flat=0.9)
    p.add(box(0, (H0 + H1) / 2, z, 2 * W_ + 0.02, H1 - H0, 0.15, 0.015), "wood", flat=0.95)
    f = z + 0.075
    S = plane((0, 0, f), (1, 0, 0), (0, 1, 0))
    for x in (-0.30, 0.30):
        for y0, y1 in ((-1.46, -0.72), (-0.58, 0.28)):
            q = [(x - 0.22, y0), (x + 0.22, y0), (x + 0.22, y1), (x - 0.22, y1)]
            p.add(sheet(q, S, t=0.03, b=0.025), "panel", flat=0.95)
            p.add(border(q, S, w=0.035, t=0.045, b=0.01), "wood", flat=1.0)
    fan = [(0.48 * math.cos(a), 0.46 + 0.50 * math.sin(a)) for a in np.linspace(0, math.pi, 11)]
    p.add(sheet(ccw(fan), S, t=0.02, b=0.005), "glow", flat=1.0)
    p.add(border(ccw(fan), S, w=0.05, t=0.05, b=0.012), "frame")
    for a in (45, 90, 135):
        t = math.radians(a)
        p.add(line([(0, 0.46), (0.46 * math.cos(t), 0.46 + 0.48 * math.sin(t))], S, w=0.026, t=0.036, off=0.004), "frame")
    p.add(ball((0.50, -0.20, f + 0.085), 0.070, n=9, m=6), "brass", flat=1.0)
    p.add(disc((0.50, -0.20, f), 0.085, 0.03, (0, 0, 1), 10), "brass")
    p.add(hoop((0, 0.30, f + 0.07), 0.085, (0, 0.2, 1), 0.022, 12, 5), "brass")
    p.add(ball((0, 0.385, f + 0.05), 0.045, n=6, m=4), "brass")
    p.add(sheet([(-0.17, -0.035), (0.17, -0.035), (0.17, 0.035), (-0.17, 0.035)], plane((0, -0.65, f), (1, 0, 0), (0, 1, 0)), t=0.03, b=0.006), "brass")
    for y in (-1.2, 0.0, 0.85):
        p.add(tube([(-W_, y - 0.09, f + 0.03), (-W_, y + 0.09, f + 0.03)], 0.030, 6), "brass")
    for s in (-1, 1):
        p.add(tube(curve([(s * 0.52, 0.50, 0.68), (s * 0.58, 1.04, 0.40), (s * 0.60, 1.09, 0.0), (s * 0.60, 1.00, -0.50), (s * 0.58, 0.3, -0.61), (s * 0.84, -0.50, -0.58)], 3), 0.07, 5, flat=0.8), "leather", flat=0.9)


@x_("swan")
def _(p):
    """a swan asleep round the neck: her neck laid over yours, her wings down your back"""
    N = curve([(0.30, 0.62, 0.66), (0.62, 1.06, 0.50), (0.90, 1.18, 0.06), (0.74, 1.17, -0.46), (0.28, 1.08, -0.74), (-0.22, 0.96, -0.76), (-0.52, 0.80, -0.68)], 5)
    n = len(N)
    p.add(tube(N, 0.17, 9, radii=[lerp(1.15, 0.62, i / (n - 1)) for i in range(n)]), "white", flat=1.0)
    h = V(-0.60, 0.74, -0.68)
    p.add(ball(h, 0.15, 0.86, n=10, m=6), "white", flat=1.0)
    p.add(tube([h + V(-0.10, -0.03, -0.02), h + V(-0.20, -0.08, -0.03), h + V(-0.34, -0.16, -0.03)], 0.075, 7, radii=[1.05, 0.95, 0.35]), "beak", flat=1.0)
    p.add(ball(h + V(-0.10, 0.01, -0.01), 0.075, 0.9, n=7, m=4), "dark")
    p.add(tube(curve([h + V(-0.055, 0.05, -0.135), h + V(-0.02, 0.03, -0.148), h + V(0.02, 0.045, -0.145)], 2), 0.012, 4), "dark")
    # (her body, a long drop from the root of the neck to the tail)
    p.add(tube(curve([(0.34, 0.74, 0.62), (0.12, 0.42, 0.70), (0.0, -0.10, 0.74), (0.0, -0.62, 0.72), (0.0, -0.98, 0.66)], 4), 0.40, 12, flat=0.55, radii=[lerp(0.45, 1.0, min(1, i / 5)) * (1 if i < 9 else lerp(1.0, 0.34, (i - 9) / 7)) for i in range(17)]), "white", flat=1.0)
    for d in (-24, 0, 24):  # (the tail)
        p.add(sheet(at(ccw([(-0.07, 0), (0.07, 0), (0.13, 0.34), (0.09, 0.52), (0, 0.58), (-0.09, 0.52), (-0.13, 0.34)]), 0, 0, 1, d), plane((0, -0.80, 0.70 + (0 if d else 0.05)), (-1, 0, 0), (0, -1, 0.20)), t=0.05, b=0.015, back=True), "shade" if d else "white", flat=1.0)
    # (two folded wings: three rows of round feathers each, every row over the one below it)
    for s in (-1, 1):
        for lap, (n, long, z, top, wide, slot) in enumerate(((8, 1.95, 0.70, 0.66, 1.04, "shade"), (7, 1.28, 0.78, 0.74, 1.02, "white"), (5, 0.74, 0.86, 0.80, 0.96, "shade"))):
            def wing(u, v, n=n, long=long, z=z, top=top, wide=wide):
                # u: from the spine out to the edge; v: down. (the outer feathers are the longest, the wing's own shape)
                f = u * n - math.floor(min(u * n, n - 1e-6))
                tip = 1 - (2 * f - 1) ** 2
                arch = math.sin(math.pi * min(1, u * 1.15 + 0.12))
                l = long * (0.62 + 0.38 * math.sin(math.pi * (0.22 + 0.52 * u))) + 0.15 * tip - 0.15
                y = top + 0.16 * arch - 0.34 * u ** 3 - l * v
                x = 0.05 + wide * u * (1 - 0.30 * v * (1 - u)) + 0.10 * v * u
                return V(s * x, y, z + 0.10 * arch * (1 - v * 0.7) + 0.035 * tip * (0.3 + 0.7 * v) - 0.13 * u ** 2)
            p.add(grid(wing if s > 0 else (lambda u, v, w=wing: w(1 - u, v)), n * 4, 4, t=-0.05), slot, flat=0.98)


# ── HANDS, WRISTS, A RING ────────────────────────────────────────────────────
@x_("oven_gloves", "arm")
def _(p):
    """quilted oven gloves with a heart on each"""
    p.add(boxy(-0.30, -1.08, 0.60, 0.60, 0.20, 0.09, rows=[(0.5, 0.02, 0.02)]), "main", flat=0.94)
    p.add(cuff(-0.20, -0.44, 0.115, 0.02, b=0.03), "band", flat=0.96)
    p.add(ball((-0.40, -0.72, -0.62), 0.16, 1.4, n=9, m=6), "main", flat=0.94)
    L = limb_rows("arm", 0.115)
    for a in ("r", "f", "b"):
        S = L.at(a)
        for k in (-1, 0, 1):
            p.add(line([(k * 0.30 - 0.16, -0.52), (k * 0.30 + 0.16, -0.98)], S, w=0.016, t=0.012), "band")
            p.add(line([(k * 0.30 + 0.16, -0.52), (k * 0.30 - 0.16, -0.98)], S, w=0.016, t=0.012), "band")
    h = [(0, -0.16), (0.13, -0.03), (0.155, 0.07), (0.10, 0.125), (0.04, 0.115), (0, 0.06), (-0.04, 0.115), (-0.10, 0.125), (-0.155, 0.07), (-0.13, -0.03)]
    for a in ("r", "f"):
        p.add(sheet(ccw(at(h, 0, -0.73, 1.25)), L.at(a), t=0.035, b=0.012, off=0.008), "heart", flat=1.0)
    p.add(tube(curve([(0.62, -0.22, 0.0), (0.72, -0.10, 0.06), (0.66, 0.02, 0.0), (0.62, -0.18, -0.04)], 3), 0.022, 4), "band")


@x_("star_stones", "arm")
def _(p):
    """two fallen stones, worn: cracked black rock with the heat still in it"""
    rng = np.random.RandomState(11)
    p.add(boxy(-0.46, -1.08, 0.60, 0.60, 0.12, 0.05), "glow", flat=1.0)
    k = lambda s=0.05: (rng.rand() - 0.5) * s
    for face_ in ("f", "b", "r", "l"):
        S = limb_rows("arm", 0.10).at(face_)
        for i, (x0, x1) in enumerate(((-0.52, -0.05), (0.0, 0.52))):
            for j, (y0, y1) in enumerate(((-0.46, -0.74), (-0.79, -1.09))):
                q = [(x0 + 0.02 + k(), y1 + 0.02 + k()), (x1 - 0.01 + k(), y1 + 0.01 + k()), (x1 - 0.02 + k(), y0 - 0.02 + k()), ((x0 + x1) / 2 + k(0.12), y0 + k()), (x0 + 0.02 + k(), y0 - 0.02 + k())]
                p.add(sheet(ccw(q), S, t=0.09 + 0.05 * rng.rand(), b=0.045, puff=0.03, back=True), "stone" if (i + j) % 2 else "dark", flat=0.96)
    p.add(cuff(-0.18, -0.50, 0.10, 0.09, b=0.03), "dark", flat=0.86)
    for q, n in around("arm", -0.24, 0.17, 9, 0.1):
        h = 0.10 + 0.09 * rng.rand()
        p.add(gem((0, 0, 0), 0.09, h + 0.06, 0.09, 5).rot("y", 60 * rng.rand()).move(*(q + V(0, h * 0.4, 0))), "stone" if rng.rand() > 0.4 else "dark", flat=0.98)
    for q in ((0.78, -0.70, -0.26), (0.80, -0.92, 0.16), (0.76, -0.58, 0.24)):
        p.add(gem((0, 0, 0), 0.11, 0.13, 0.11, 5).rot("z", 30).move(*q), "dark", flat=0.98)
    for q, r in (((0.98, -0.34, -0.30), 0.06), ((1.04, -0.58, 0.20), 0.075), ((0.94, -0.14, 0.16), 0.045)):  # (small ones that still go round it)
        p.add(gem((0, 0, 0), r, r * 1.2, r, 5).rot("x", 40).move(*q), "stone", flat=1.0)
        p.add(gem((0, 0, 0), r * 0.5, r * 0.6, r * 1.15, 5).move(*q), "glow", flat=1.0)


@x_("bamboo_wrist", "arm")
def _(p):
    """guards of split green bamboo, tied on with red cord"""
    for q, n in around("arm", -0.40, 0.075, 16):
        h = 0.36 + 0.05 * math.sin(q[0] * 9 + q[2] * 5)
        p.add(tube([q + V(0, h, 0), q + V(0, 0.06, 0)], 0.115, 6), "main", flat=0.96)
        p.add(tube([q + V(0, 0.05, 0), q - V(0, h, 0)], 0.115, 6), "main", flat=0.90)
        p.add(tube([q + V(0, 0.085, 0), q + V(0, 0.055, 0), q + V(0, 0.025, 0)], 0.128, 6, radii=[0.9, 1.0, 0.9]), "node")
    for y in (-0.16, -0.62):
        for d in (-0.035, 0.035):
            p.add(tube([q + n * 0.10 + V(0, d, 0) for q, n in around("arm", y, 0.085, 24)], 0.026, 4, closed=True), "cord")
        p.add(sheet(leaf2(0.055, 0.22), plane((0.70, y, -0.03), (0, 0.35, 1), (0.15, -1, 0.2)), t=0.02, b=0.005, back=True), "cord")


@x_("clock_wrist", "arm")
def _(p):
    """the face of a tower clock on the wrist, its two hands long enough to cut with"""
    p.add(cuff(-0.16, -0.70, 0.085, 0.02, b=0.026), "leather", flat=0.88)
    for y in (-0.24, -0.62):
        p.add(band(y + 0.035, y - 0.035, 0.5, 0.5, 0.115, b=0.014), "gold")
    c = V(0.62, -0.43, 0)
    p.add(disc(tuple(c), 0.40, 0.10, (1, 0, 0), 20), "gold", flat=0.95)
    p.add(disc(tuple(c + V(0.095, 0, 0)), 0.33, 0.02, (1, 0, 0), 18), "white", flat=1.0)
    f = c + V(0.115, 0, 0)
    for k in range(12):
        a = 2 * math.pi * k / 12
        L = 0.075 if k % 3 == 0 else 0.045
        d = V(0, math.cos(a), math.sin(a))
        p.add(tube([f + d * 0.30, f + d * (0.30 - L)], 0.016 if k % 3 == 0 else 0.010, 4), "dark")
    for a, L, w in ((math.radians(-52), 0.96, 0.055), (math.radians(150), 0.62, 0.07)):
        d = V(0, math.cos(a), math.sin(a))
        e = V(0, -math.sin(a), math.cos(a))
        q = [(-w * 0.5, -0.12), (w * 0.5, -0.12), (w * 0.55, L * 0.52), (w * 1.6, L * 0.62), (0, L), (-w * 1.6, L * 0.62), (-w * 0.55, L * 0.52)]
        p.add(sheet(ccw(q), plane(tuple(f + V(0.03 + (0.03 if L > 0.8 else 0), 0, 0)), tuple(e), tuple(d)), t=0.03, b=0.010, back=True), "steel" if L > 0.8 else "dark", flat=1.0)
    p.add(ball(tuple(f + V(0.075, 0, 0)), 0.055, n=8, m=5), "gold")
    p.add(tube([c + V(0.05, 0.38, 0), c + V(0.05, 0.50, 0)], 0.06, 7, radii=[0.7, 1.1]), "gold")


@x_("lily_wrist", "arm")
def _(p):
    """an open lily at the wrist, with a light where the pollen should be"""
    n = 26
    P = []
    for k in range(n):
        q, d = around("arm", lerp(-0.66, -0.18, k / (n - 1)), 0.03, 16)[int(k * 1.25) % 16]
        P.append(q + d * 0.03)
    p.add(tube(P, 0.036, 5), "leaf")
    c, ax = V(0.66, -0.40, 0), unit(V(1, 0.24, -0.1))
    e1 = unit(np.cross(ax, V(0.13, 1, 0.21)))
    e2 = np.cross(ax, e1)
    for lap, (cnt, L, w, op, sl) in enumerate(((6, 0.62, 0.17, 0.30, "petal"), (6, 0.52, 0.15, 0.85, "petal"), (5, 0.34, 0.10, 1.7, "inner"))):
        for i in range(cnt):
            a = 2 * math.pi * (i + 0.5 * lap) / cnt
            d = e1 * math.cos(a) + e2 * math.sin(a)
            up = unit(d + ax * op)
            o = c + ax * 0.03 * lap
            X_ = unit(np.cross(d, ax))
            N_ = np.cross(X_, up)
            S = lambda u, v, off=0.0, o=o, X_=X_, up=up, N_=N_, L=L: o + X_ * u + up * v + N_ * off - ax * 0.16 * (max(0.0, v) / L) ** 2.2 * L
            p.add(sheet(leaf2(w, L, 0.5), S, t=0.026, b=0.008, cv=[L * 0.35, L * 0.65], back=True), sl, flat=1.0 - 0.05 * lap)
    p.add(ball(tuple(c + ax * 0.14), 0.085, n=8, m=5), "glow", flat=1.0)
    for k in range(6):
        a = 2 * math.pi * k / 6
        d = e1 * math.cos(a) + e2 * math.sin(a)
        p.add(tube([c + ax * 0.12, c + ax * 0.32 + d * 0.13], 0.012, 4), "glow")
        p.add(ball(tuple(c + ax * 0.33 + d * 0.135), 0.028, n=5, m=3), "glow", flat=1.0)
    for s in (-1, 1):
        d = unit(V(0.25, -0.15, s))
        p.add(sheet(leaf2(0.16, 0.50), plane((0.60, -0.46, s * 0.10), (0, 1, 0.1), tuple(d)), t=0.024, b=0.007, back=True), "leaf", flat=0.96)


@x_("ring_compass", "arm")
def _(p):
    """a ring with a ship's compass in it, lid open"""
    p.add(band(-0.83, -0.93, 0.485, 0.485, 0.05, b=0.02, inn=0.05), "brass")
    c = V(0.58, -0.88, 0)
    p.add(disc(tuple(c), 0.21, 0.10, (1, 0, 0), 14), "brass", flat=0.95)
    p.add(disc(tuple(c + V(0.095, 0, 0)), 0.165, 0.015, (1, 0, 0), 14), "white", flat=1.0)
    f = c + V(0.12, 0, 0)
    for s, sl in ((1, "red"), (-1, "dark")):
        d = V(0, 0.82, 0.57) * s
        e = unit(np.cross(V(1, 0, 0), d))
        p.add(sheet(ccw([(-0.035, 0), (0.035, 0), (0, 0.145)]), plane(tuple(f), tuple(e), tuple(d)), t=0.018, b=0.004, back=True), sl, flat=1.0)
    p.add(ball(tuple(f + V(0.01, 0, 0)), 0.024, n=6, m=4), "brass")
    l = c + V(0.12, 0.27, 0)
    p.add(disc(tuple(l), 0.20, 0.035, (0.62, 0.42, 0), 14), "brass", flat=0.98)
    star_(p, l + V(0.62, 0.42, 0) * 0.055, 0.10, (0.62, 0.42, 0), "white", 0.015)


# ── ROUND THE NECK, AT THE BELT ──────────────────────────────────────────────
@x_("reed_pipes")
def _(p):
    """five reeds tied in a row, on a red cord"""
    p.add(tube(vee(0.52), 0.030, 5), "cord")
    for k in range(5):
        x = -0.24 + 0.12 * k
        L = 0.62 - 0.085 * k
        p.add(tube([(x, 0.40, -0.66), (x, 0.40 - L, -0.66)], 0.066, 8), "main", flat=0.98 - 0.04 * (k % 2))
        p.add(tube([(x, 0.43, -0.66), (x, 0.405, -0.66)], 0.050, 8), "dark")
        p.add(tube([(x, 0.40 - L * 0.62, -0.66), (x, 0.40 - L * 0.62 - 0.03, -0.66)], 0.074, 8), "tip")
    for y in (0.24, 0.13):
        for d in (-0.02, 0.02):
            p.add(tube([(-0.32, y + d - 0.012, -0.665), (-0.30, y + d, -0.735), (0.30, y + d + 0.03, -0.735), (0.32, y + d + 0.02, -0.665)], 0.020, 4), "cord")
    p.add(tube([(0.30, 0.13, -0.73), (0.36, -0.02, -0.68), (0.33, -0.16, -0.66)], 0.018, 4), "cord")
    p.add(sheet(leaf2(0.055, 0.22), plane((0.33, -0.14, -0.66), (1, 0, 0), (0.1, -1, 0)), t=0.02, b=0.005, back=True), "tip")


@x_("floats")
def _(p):
    """a fisherman's net round the hips with four floats in it, and one fish made of tin"""
    A = limb_rows("torso", 0.13)
    n = 32
    R_ = {}

    def pt(k, y):
        if y not in R_:
            R_[y] = around("torso", y, 0.13, n)
        return R_[y][k % n][0]
    wav = lambda k: 0.05 * math.sin(k * 2 * math.pi * 4 / n)
    for y, r in ((-0.50, 0.040), (-0.96, 0.024)):
        p.add(tube([pt(k, y) + V(0, wav(k) if y < -0.8 else 0, 0) for k in range(n)], r, 5, closed=True), "net")
    for k in range(0, n):
        p.add(tube([pt(k, -0.50), pt(k + 1, -0.66), pt(k, -0.82), pt(k + 1, -0.96) + V(0, wav(k + 1), 0)], 0.013, 3), "net")
        p.add(tube([pt(k + 1, -0.50), pt(k, -0.66), pt(k + 1, -0.82), pt(k, -0.96) + V(0, wav(k), 0)], 0.013, 3), "net")
    HIP(p, ball((0.02, -0.02, -0.20), 0.175, n=10, m=7), "red", 1.0)
    HIP(p, tube([(0.02, -0.055, -0.20), (0.02, 0.015, -0.20)], 0.180, 10), "white", 1.0)
    HIP(p, tube([(0.02, 0.14, -0.20), (0.02, 0.21, -0.17)], 0.045, 6), "cork")
    L = limb_rows("torso", 0.20)
    for f, x, y, r, sl in (("f", -0.52, -0.80, 0.13, "red"), ("r", 0.10, -0.74, 0.14, "white"), ("b", -0.40, -0.74, 0.14, "red")):
        c = V(*L.at(f)(x, y, 0.02))
        p.add(ball(tuple(c), r, n=9, m=6), sl, flat=1.0)
        p.add(tube([c - V(0, 0.03, 0), c + V(0, 0.03, 0)], r * 1.03, 9), "white" if sl == "red" else "red", flat=1.0)
        p.add(tube([c + V(0, r * 0.9, 0), c + V(0, r * 1.25, 0)], 0.035, 5), "cork")
    S = L.at("f")
    fsh = [(-0.22, 0.0), (-0.14, 0.07), (0.0, 0.10), (0.14, 0.055), (0.20, 0.015), (0.31, 0.10), (0.28, 0.0), (0.31, -0.10), (0.20, -0.015), (0.14, -0.055), (0.0, -0.09), (-0.14, -0.06)]
    p.add(sheet(ccw(at(fsh, 0.10, -0.86, 1.1, -14)), S, t=0.05, b=0.015, off=-0.02, cu=[0.0, 0.1, 0.2], back=True), "fish", flat=1.0)
    p.add(ball(tuple(V(*S(-0.06, -0.80, 0.035))), 0.022, n=5, m=3), "dark")


@x_("teapot")
def _(p):
    """a blue and white teapot at the hip, still hot"""
    c = V(0, -0.14, -0.24)
    HIP(p, tube([c + V(0, -0.24, 0), c + V(0, -0.21, 0), c + V(0, -0.10, 0), c + V(0, 0.04, 0), c + V(0, 0.15, 0), c + V(0, 0.18, 0)], 0.235, 11, radii=[0.55, 0.62, 0.98, 1.0, 0.62, 0.55]), "main", 0.98)
    HIP(p, tube([c + V(0, 0.18, 0), c + V(0, 0.23, 0), c + V(0, 0.25, 0)], 0.14, 9, radii=[1.05, 0.7, 0.3]), "main", 1.0)
    HIP(p, ball(tuple(c + V(0, 0.28, 0)), 0.042, n=7, m=5), "gold")
    for y, r in ((-0.04, 0.244), (-0.17, 0.200), (0.10, 0.195)):
        HIP(p, tube([c + V(0, y - 0.012, 0), c + V(0, y + 0.012, 0)], r, 11), "blue", 1.0)
    for a in (-0.9, -0.3, 0.3, 0.9):
        q = c + V(0.232 * math.sin(a), 0.035, -0.232 * math.cos(a))
        d = unit(V(math.sin(a), 0.1, -math.cos(a)))
        HIP(p, sheet(star4(0.045, 0.045, 0.4), plane(tuple(q), tuple(unit(np.cross(V(0, 1, 0), d))), (0, 1, 0)), t=0.012, b=0.003, back=True), "blue", 1.0)
    HIP(p, tube(curve([c + V(-0.20, -0.08, 0), c + V(-0.34, -0.02, -0.02), c + V(-0.38, 0.12, -0.03), c + V(-0.47, 0.18, -0.04)], 3), 0.060, 7, radii=[1.3, 1.2, 1.05, 0.95, 0.85, 0.78, 0.7, 0.65, 0.62, 0.6]), "main", 0.98)
    HIP(p, tube(curve([c + V(0.20, 0.08, 0), c + V(0.38, 0.12, 0), c + V(0.38, -0.12, 0), c + V(0.20, -0.14, 0)], 3), 0.030, 6), "gold")
    for x, y, r in ((-0.50, 0.28, 0.035), (-0.47, 0.38, 0.05), (-0.53, 0.50, 0.065)):
        HIP(p, ball(tuple(c + V(x, y, -0.05)), r, n=7, m=5), "steam", 1.0)
    HIP(p, tube([c + V(0.0, 0.17, 0.06), (0, 0.26, -0.03)], 0.028, 5), "cord")


# ── ON THE FEET ───────────────────────────────────────────────────────────────
@x_("socks", "leg")
def _(p):
    """two thick lucky socks in stripes, worn outside the shoes because that's how they work"""
    for k in range(6):
        y1 = -0.12 - 0.135 * k
        p.add(band(y1, y1 - 0.135, 0.5, 0.5, 0.085 + 0.012 * (k % 2), b=0.022), ("a", "b", "c")[k % 3], flat=0.98)
    up, so = boot_foot(-0.86, 0.10, 0.10)
    p.add(up, "a", flat=0.96), p.add(so, "b", flat=0.9)
    p.add(cuff(-0.02, -0.16, 0.12, 0.03, b=0.035), "b", flat=0.98)
    p.add(ball((0, -0.84, -0.64), 0.40, 0.42, n=11, m=6, sz=0.62), "c", flat=1.0)
    p.add(ball((0, -0.84, 0.50), 0.36, 0.42, n=9, m=5, sz=0.42), "c", flat=0.96)
    p.add(ball((0.66, -0.12, 0.0), 0.10, n=8, m=6), "a", flat=1.0)
    p.add(ball((0.68, -0.32, 0.05), 0.085, n=8, m=6), "b", flat=1.0)
    p.add(tube([(0.62, -0.08, 0), (0.66, -0.20, 0.02), (0.67, -0.28, 0.05)], 0.018, 4), "c")


@x_("stone_feet", "leg")
def _(p):
    """the feet of a statue, sandals and all: solid stone up to the ankle"""
    up, so = boot_foot(-0.52, 0.10, 0.17)
    p.add(up, "stone", flat=0.95), p.add(so, "dark", flat=0.9)
    for x in (-0.36, -0.12, 0.12, 0.36):  # (its toes are carved)
        p.add(box(x, -0.92, -0.78, 0.20, 0.20, 0.22, 0.05), "stone", flat=1.0)
    for y in (-0.60, -0.74):
        p.add(band(y + 0.04, y - 0.04, 0.5, 0.5, 0.135, b=0.016), "dark", flat=0.95)
    p.add(tube([(0, -0.62, -0.64), (0, -0.80, -0.76), (0, -0.92, -0.92)], 0.055, 5), "dark")
    for q, n in around("leg", -0.52, 0.10, 11, 0.15):
        h = 0.05 + 0.12 * abs(math.sin(q[0] * 7 + q[2] * 4))
        p.add(gem((0, 0, 0), 0.11, h + 0.05, 0.10, 5).rot("y", 40 * q[0]).move(*(q - n * 0.02 + V(0, h * 0.5, 0))), "stone", flat=0.92)
    for x, y, z, r in ((0.60, -0.86, -0.20, 0.10), (0.58, -0.96, 0.24, 0.13), (-0.40, -0.90, -0.60, 0.09), (0.30, -0.66, -0.62, 0.075)):
        p.add(ball((x, y, z), r, 0.6, n=7, m=4), "moss", flat=0.98)
    p.add(disc((0, -0.62, -0.645), 0.085, 0.04, (0, 0.1, -1), 9), "gold")


@x_("hare_feet", "leg")
def _(p):
    """the long soft feet of a hare: they don't make a sound, and then they aren't there"""
    p.add(box(0, -0.92, -0.38, 0.98, 0.24, 2.10, 0.11), "main", flat=0.97)
    p.add(ball((0, -0.86, -1.20), 0.50, 0.44, n=12, m=6, sz=0.82), "fur", flat=1.0)
    p.add(ball((0, -0.84, 0.36), 0.54, 0.52, n=11, m=6, sz=0.90), "fur", flat=0.96)
    p.add(shaft(-0.34, -0.86, 0.085, 0.03), "main", flat=0.96)
    fur_ring(p, [(q, n) for q, n in around("leg", -0.34, 0.11, 14)], "fur", L=0.24, rows=2, seed=3, h=0.07, flat=0.98)
    for x in (-0.18, 0.18):
        p.add(tube(curve([(x, -0.66, -1.24), (x * 1.05, -0.76, -1.52), (x, -0.96, -1.60)], 3), 0.024, 4), "pad")
    for x in (-0.30, 0.0, 0.30):
        p.add(ball((x, -1.02, -1.30 - 0.08 * (x == 0)), 0.115, 0.4, n=7, m=4), "pad")
    p.add(ball((0, -1.03, -0.62), 0.26, 0.24, n=9, m=4), "pad")
    p.add(tube([q + n * 0.03 for q, n in around("leg", -0.58, 0.11, 20)], 0.032, 5, closed=True), "cord")
    for s in (-1, 1):
        p.add(sheet(leaf2(0.075, 0.24), plane((0.0, -0.58, -0.66), (0, 1, 0), (s, 0.30, -0.1)), t=0.03, b=0.01, back=True), "cord")
        p.add(tube([(0, -0.58, -0.65), (s * 0.10, -0.76, -0.68)], 0.022, 4), "cord")

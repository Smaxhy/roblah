"""
PIECES OF THEIR OWN for options that used to share another's: two more hoods, the painted capes, the
kinds of glove, a tactical skirt's kit, a sabaton's toe.
"""
from parts import *
from piece import piece


# ── hoods ─────────────────────────────────────────────────────────────────────
def hood(peak=0.0, deep=0.0, low=0.0):
    """peak: how high its point stands at the back; deep: how far the rim comes out over the face"""
    def fn(u, v):
        a = lerp(-1.0, 1.0, u)
        A = a * math.radians(128)
        k = v
        t = max(0.0, (k - 0.55) / 0.45)
        # (it closes behind on a seam from the crown down to the nape, not on a point)
        rx = lerp(0.74, 0.80, min(1, k * 2)) if k < 0.55 else lerp(0.80, -0.03, t ** 1.7)
        ry = lerp(0.92, 0.90, k) if k < 0.55 else lerp(0.90, 0.74, t)
        z = lerp(-0.84 - deep, 0.80, k ** 0.85) + 0.16 * abs(a) ** 2 * (1 - k)
        x = rx * math.sin(A)
        c = math.cos(A)
        y = ry * c * (1.0 if c > 0 else 1.15) + 0.02 - low * (1 - k)
        z -= 0.26 * t * abs(c) ** 2.2
        y += 0.10 * max(0, 1 - abs(a) * 3.0) * (1 - k)
        z -= 0.10 * max(0, 1 - abs(a) * 2.2) * (1 - k)
        # the point: drawn up and back
        up = max(0.0, c) ** 1.5
        y += peak * up * t ** 1.3
        z += 0.62 * peak * up * t ** 1.4
        return V(x, max(y, -0.74), z)
    return fn


@piece("h_peak", "head")
def _(p):
    fn = hood(peak=0.7)
    p.add(grid(fn, 18, 12, t=0.06), "main", flat=0.84)
    p.add(tube([fn(i / 18, 0.0) for i in range(19)], 0.05, 5), "trim", flat=0.94)
    # a seam over the top to the point, and a band where the point begins
    p.add(tube([fn(0.5, k / 10) * V(1, 1.012, 1) for k in range(10)], 0.026, 4), "trim", flat=0.92)
    p.add(tube([fn(i / 18, 0.62) * V(1.02, 1.01, 1.01) for i in range(3, 16)], 0.032, 5), "trim", flat=0.92)
    # two long tails down the front
    for s in (-1, 1):
        S = lambda u, v, off=0.0, s=s: V(s * (0.60 + u), v, -0.62 - 0.10 * (0.7 + v) - off)
        q = [(-0.10, -0.55), (0.10, -0.55), (0.13, -1.45), (0.0, -1.62), (-0.13, -1.45)]
        p.add(sheet(q, S, t=0.045, b=0.014, back=True), "main", flat=0.9)
        p.add(border(q, S, w=0.03, t=0.02, b=0.006, off=0.03), "trim", flat=0.95)


@piece("h_cowl", "head")
def _(p):
    fn = hood(deep=0.26, low=0.10)
    p.add(grid(fn, 18, 10, t=0.07), "main", flat=0.82)
    p.add(tube([fn(i / 18, 0.0) for i in range(19)], 0.062, 6), "main", flat=1.0)
    p.add(tube([fn(i / 18, 0.10) * V(1.05, 1.04, 1) for i in range(19)], 0.024, 4), "trim", flat=0.94)
    for k in (0.28, 0.48, 0.70):
        p.add(tube([fn(i / 18, k) * V(1.015, 1.015, 1) for i in range(2, 17)], 0.030, 5), "main", flat=0.97)
    # heavy folds round the neck, one over the other
    for j, (r0, r1, y0, y1) in enumerate([(0.72, 0.98, -0.44, -0.66), (0.80, 1.10, -0.58, -0.88)]):
        def ro(u, v, r0=r0, r1=r1, y0=y0, y1=y1):
            a = lerp(16, 344, u)
            s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
            r = lerp(r0, r1, v ** 0.7) + 0.03 * math.cos(u * math.pi * 10) * v
            return V(s * r * 1.05, lerp(y0, y1, v) - 0.05 * abs(c) * v, -c * r * 0.80 + 0.02)
        p.add(grid(ro, 16, 2, t=0.05), "main", flat=0.80 + 0.08 * j)
        p.add(tube([ro(i / 16, 1.0) for i in range(17)], 0.030, 5), "trim" if j else "main", flat=0.94)


# ── capes with something on them (in the cape's own colour slots plus a glow, so it all swings as one) ──
def painted(name, y1, w0, w1, marks, fold=0.06, low=None):
    @piece(name, "torso", name, sway="cape")
    def _(p):
        n = 5

        def S(u, v, off=0.0):
            k = max(0.0, v / y1)
            w = lerp(w0, w1, k ** 0.8)
            z = 0.70 + 0.16 * k + fold * math.cos(u * math.pi * n) * (0.35 + 0.65 * k) - 0.10 * abs(u) ** 2 * (1 - k * 0.5)
            return V(u * w, 1.02 - v, z + off)

        poly = [(-1.0, 0.0), (1.0, 0.0)] + (low or [(1.0, y1 - 0.02), (0.0, y1 + 0.05), (-1.0, y1 - 0.02)])
        cu = [(i + 1) / 10 * 2 - 1 for i in range(9)]
        cv = [y1 * t for t in (0.25, 0.5, 0.75)]
        p.add(sheet(poly, S, t=0.05, b=0.014, cu=cu, cv=cv, back=True), "main", flat=0.88)
        p.add(border(poly, S, w=0.05, t=0.02, b=0.007, off=0.046, cu=cu, cv=cv, open_=None), "trim", flat=0.95)
        # (each colour hangs from the cape's own top, so they swing about one line)
        p.add(box(0, 1.00, 0.66, 0.30, 0.04, 0.03, 0.008), "glow", flat=0.9)
        for q, slot in marks(y1):
            p.add(sheet(ccw(q), S, t=0.022, b=0.007, off=0.048, cu=cu, back=True), slot, flat=0.98)
            # (and through on the lining's side, off the legs)


def runes(y1):
    out = []
    # a hem of angular marks, a row of small ones over it, a tall one up the middle
    for i in range(7):
        u = -0.84 + i * 0.28
        y = y1 - 0.34
        s = 1 if i % 2 else -1
        for q in ([(-0.09, 0.15), (-0.045, 0.15), (-0.045, -0.15), (-0.09, -0.15)], [(-0.045, 0.02), (0.08, 0.13), (0.08, 0.07), (-0.045, -0.04)], [(-0.045, -0.05), (0.06, -0.14), (0.06, -0.09), (-0.045, 0.0)]):
            out.append(([(u + x * s * 0.9, y + v) for x, v in q], "glow"))
    out.append(([(-0.97, y1 - 0.60), (0.97, y1 - 0.60), (0.97, y1 - 0.56), (-0.97, y1 - 0.56)], "trim"))
    for q in (at(spear(0.10, 0.34, 0.2), 0, y1 * 0.45), at(spear(0.05, 0.14, 0.1), -0.22, y1 * 0.45), at(spear(0.05, 0.14, 0.1), 0.22, y1 * 0.45)):
        out.append((q, "glow"))
    return out


def stars(y1):
    out = []
    for u, v, s in [(0.0, 0.95, 0.30), (-0.52, 0.70, 0.12), (0.55, 1.25, 0.14), (-0.34, 1.62, 0.16), (0.24, 1.90, 0.11), (-0.68, 2.20, 0.13), (0.62, 2.45, 0.17), (-0.10, 2.60, 0.13), (-0.46, 3.00, 0.10), (0.34, 3.12, 0.10), (0.02, 1.45, 0.08), (0.74, 0.62, 0.08)]:
        out.append((at(star4(s * 0.62, s), u, v), "glow"))
    # the lines of a constellation
    L = [(-0.52, 0.70), (0.0, 0.95), (0.55, 1.25), (0.24, 1.90), (-0.34, 1.62), (-0.68, 2.20)]
    for (a, b), (c, d) in zip(L, L[1:]):
        k = math.hypot(c - a, d - b)
        x, y = (c - a) / k, (d - b) / k
        g = 0.16
        out.append((ribbon2([(a + x * g, b + y * g), (c - x * g, d - y * g)], 0.012), "trim"))
    return out


def sun(y1):
    out = []
    c = 1.15
    n = 16
    out.append(([(0.24 * math.cos(i / n * 2 * math.pi), c + 0.28 * math.sin(i / n * 2 * math.pi)) for i in range(n)], "glow"))
    for i in range(12):
        a = i / 12 * 360
        L = 0.62 if i % 2 == 0 else 0.46
        r = math.radians(a)
        q = [(-0.045, 0.34), (0.045, 0.34), (0.0, L)]
        out.append(([(x * math.cos(r) - y * math.sin(r) * 0.86, c + x * math.sin(r) + y * math.cos(r)) for x, y in q], "trim"))
    # the sea under it: three rising bands of flame along the hem
    for j in range(5):
        u = -0.72 + j * 0.36
        out.append(([(u - 0.13, y1 - 0.16), (u, y1 - 0.62), (u + 0.13, y1 - 0.16), (u, y1 - 0.26)], "trim"))
    return out


painted("w_cape_rune", 2.35, 0.92, 1.22, runes)
painted("w_cape_star", 3.55, 0.95, 1.40, stars, low=[(1.0, 3.30), (0.5, 3.50), (0.0, 3.66), (-0.5, 3.50), (-1.0, 3.30)])
painted("w_cape_sun", 3.55, 0.95, 1.40, sun)


# ── what makes one glove not another (over w_glove) ───────────────────────────
@piece("w_glove_work", "arm", "w_glove_work")
def _(p):
    p.add(cuff(-0.36, -0.68, 0.10, -0.03, b=0.03), "main", flat=0.9)
    p.add(band(-0.66, -0.74, 0.5, 0.5, 0.085, b=0.02), "leather", flat=0.95)
    F = limb_rows("arm", 0.03)
    p.add(sheet([(-0.40, -0.76), (0.40, -0.76), (0.40, -0.92), (-0.40, -0.92)], F.at("f"), t=0.05, b=0.02), "leather", flat=0.92)
    p.add(sheet([(-0.36, -0.76), (0.36, -0.76), (0.32, -0.96), (-0.32, -0.96)], F.at("r"), t=0.045, b=0.02), "leather", flat=0.96)
    for x in (-0.22, 0.0, 0.22):
        p.add(line([(x, -0.40), (x, -0.62)], limb_rows("arm", 0.105).at("r"), w=0.02, t=0.012), "leather", flat=0.8)


@piece("w_glove_strap", "arm", "w_glove_strap")
def _(p):
    p.add(band(-0.60, -0.74, 0.5, 0.5, 0.08, b=0.024, tilt=0.06), "main", flat=0.9)
    p.add(on(limb_rows("arm", 0.085), buckle(0.17, 0.17, 0.04, 0.03), "r", 0.0, -0.67), "metal")
    F = limb_rows("arm", 0.03)
    for x in (-0.27, -0.09, 0.09, 0.27):
        p.add(on(F, box(0, 0, -0.02, 0.12, 0.10, 0.06, 0.02), "f", x, -0.84), "main", flat=0.96)


@piece("w_glove_lace", "arm", "w_glove_lace")
def _(p):
    def ro(u, v):
        a = u * 2 * math.pi
        r = 0.56 + 0.10 * v + 0.035 * math.cos(a * 12) * v
        c, s = math.cos(a), math.sin(a)
        q = 1 / max(abs(c), abs(s)) ** 0.75
        return V(c * r * q, lerp(-0.62, -0.42, v), s * r * q)
    p.add(grid(ro, 48, 2, t=0.03), "main", flat=0.94)
    p.add(band(-0.60, -0.68, 0.5, 0.5, 0.075, b=0.02), "trim", flat=0.95)
    for a in "fr":
        p.add(on(limb_rows("arm", 0.03), gem((0, 0, 0), 0.09, 0.09, 0.05, n=6), a, 0.0, -0.82), "metal")


@piece("w_glove_roll", "arm", "w_glove_roll")
def _(p):
    p.add(sleeve(-0.60, 0.015, rows=[], top=-0.34), "main", flat=0.92)
    p.add(tube(ring_path(0.545, 0.545, -0.34, 24, sq=5.0), 0.035, 6, closed=True), "main", flat=0.98)


@piece("w_glove_ward", "arm", "w_glove_ward")
def _(p):
    """a healer's: a cross on the back of the hand, a ribbon's bow at the wrist"""
    F = limb_rows("arm", 0.035)
    for a in "fr":
        for q in ([(-0.045, 0.16), (0.045, 0.16), (0.045, -0.16), (-0.045, -0.16)], [(-0.16, 0.045), (0.16, 0.045), (0.16, -0.045), (-0.16, -0.045)]):
            p.add(sheet(ccw(at(q, 0, -0.84)), F.at(a), t=0.035, b=0.012), "glow", flat=0.98)


@piece("w_claw_edge", "arm", "w_claw_edge")
def _(p):
    """shade claws: a second, longer row and a hooked blade off the forearm"""
    S = limb_rows("arm", 0.07)
    for k, y in enumerate((-0.10, -0.32, -0.54)):
        q = [(0.0, 0.10), (0.34 - k * 0.05, 0.30), (0.10, -0.06), (-0.04, -0.10)]
        m = sheet(ccw(q), lambda u, v, off=0.0, y=y: V(0.54 + u, y + v, off - 0.02), t=0.06, b=0.024, back=True)
        p.add(m, "glow" if k == 0 else "main", flat=0.92)
    p.add(band(0.02, -0.06, 0.5, 0.5, 0.07), "main", flat=0.86)


# ── a tactical skirt's kit, a sabaton's toe ───────────────────────────────────
@piece("w_skirt_kit", "leg", "w_skirt_kit")
def _(p):
    L = limb_rows("leg", 0.20)
    b, f, c = pouch(0.36, 0.38, 0.17)
    for m, sl, k in ((b, "main", 0.8), (f, "main", 1.0), (c, "metal", 1.0)):
        p.add(on(L, m, "r", 0.02, 0.62), sl, flat=k)
    p.add(line([(-0.16, 0.98), (-0.16, 0.76)], L.at("r"), w=0.05, t=0.03), "leather", flat=0.9)
    p.add(line([(0.20, 0.98), (0.20, 0.76)], L.at("r"), w=0.05, t=0.03), "leather", flat=0.9)
    # a second strap low on the thigh, with a knife's sheath
    p.add(band(0.10, -0.02, 0.5, 0.5, 0.055), "leather", flat=0.92)
    K = limb_rows("leg", 0.07)
    p.add(sheet([(-0.08, 0.26), (0.08, 0.26), (0.08, -0.16), (0.0, -0.28), (-0.08, -0.16)], K.at("f"), t=0.07, b=0.02), "leather", flat=0.86)
    p.add(sheet([(-0.05, 0.44), (0.05, 0.44), (0.05, 0.26), (-0.05, 0.26)], K.at("f"), t=0.06, b=0.02), "metal", flat=0.9)


@piece("a_sabaton", "leg", "a_sabaton")
def _(p):
    """overlapping plates down the foot to a point"""
    for k in range(3):
        y1 = -0.56 - k * 0.11
        w, d = 0.635 + k * 0.012, 0.30
        z = -0.42 - k * 0.055
        p.add(loft([Row(y1, w - 0.12, d - 0.10, 0.10, 0, z), Row(y1 - 0.03, w - 0.02, d - 0.01, 0.12, 0, z, kind="e"), Row(y1 - 0.16, w, d, 0.12, 0, z - 0.01), Row(y1 - 0.18, w - 0.03, d - 0.03, 0.12, 0, z - 0.01, kind="e")], bottom=False), "main", flat=0.88 + 0.05 * k)
    p.add(gem((0, -0.86, -0.90), 0.22, 0.18, 0.34, n=4), "main", flat=0.95)
    for a in "rl":
        p.add(on(limb_rows("leg", 0.12), gem((0, 0, 0), 0.11, 0.11, 0.07, n=6), a, 0.0, -0.72), "trim")


# ── chests that had no shape of their own: the plate carriers and the General's lamellar ──────
from p_armor import CH, BK, CV, TS, BIG, lames, ROUND


@piece("a_carrier", "torso", group="a_carrier")
def _(p):
    """a raid carrier: hard plates front and back in a webbed cover, magazine pouches, a radio, a
    lit strip, the padded straps over the shoulders and the band round the ribs"""
    F = [(-0.74, 0.74), (-0.56, 0.92), (0.56, 0.92), (0.74, 0.74), (0.80, 0.30), (0.80, -0.50), (-0.80, -0.50), (-0.80, 0.30)]
    L = limb_rows("torso", 0.09)
    p.add(band(0.22, -0.46, 1.0, 0.5, 0.085, b=0.025), "second", flat=0.8)
    for s in (-1, 1):
        for y in (0.12, -0.12, -0.36):
            p.add(line([(-0.42, y), (0.42, y)], L.at("r" if s > 0 else "l"), w=0.05, t=0.02, off=0.0), "leather", flat=0.9)
    for a in "fb":
        S = L.at(a)
        p.add(sheet(F, S, t=0.13, b=0.045), "main", flat=0.88)
        for y in (0.04, -0.12, -0.28) if a == "f" else (0.34, 0.16, -0.02, -0.20):
            p.add(line([(-0.76, y), (0.76, y)], S, w=0.055, t=0.018, off=0.122), "leather", flat=0.9)
            for x in np.linspace(-0.60, 0.60, 5):
                p.add(line([(x, y + 0.03), (x, y - 0.03)], S, w=0.02, t=0.014, off=0.136), "main", flat=0.8)
        for s in (-1, 1):
            p.add(line([(s * 0.50, 0.84), (s * 0.50, 1.02)], S, w=0.24, t=0.06, off=0.03), "second", flat=0.92)
            p.add(on(L, box(0, 0, -0.02, 0.20, 0.09, 0.05, 0.018), a, s * 0.50, 0.80, 0.12), "metal")
    for s in (-1, 1):
        p.add(box(s * 0.50, 1.06, 0, 0.30, 0.10, 1.22, 0.035), "second", flat=0.92)
    L2 = limb_rows("torso", 0.21)
    for x in (-0.50, 0.0, 0.50):
        b, f, c = pouch(0.40, 0.46, 0.14)
        for m, sl, k in ((b, "main", 0.82), (f, "main", 1.0)):
            p.add(on(L2, m, "f", x, -0.32), sl, flat=k)
    p.add(line([(-0.62, 0.58), (0.10, 0.58)], L.at("f"), w=0.09, t=0.03, off=0.125, b=0.01), "trim")
    p.add(on(L2, box(0, 0, -0.05, 0.20, 0.34, 0.12, 0.03), "f", 0.50, 0.42), "dark")
    p.add(on(L2, box(0, 0, -0.02, 0.10, 0.05, 0.05, 0.01), "f", 0.50, 0.48, 0.09), "glow")
    p.add(tube(curve([(0.44, 0.56, -0.86), (0.42, 0.80, -0.84), (0.46, 0.98, -0.74)], 2), 0.018, 5), "dark")
    p.add(on(limb_rows("torso", 0.22), box(0, 0, -0.10, 0.96, 0.44, 0.22, 0.06), "b", 0, -0.24), "main", flat=0.92)
    p.add(tube(curve([(-0.18, 0.80, 0.72), (-0.16, 0.90, 0.80), (0.16, 0.90, 0.80), (0.18, 0.80, 0.72)], 2), 0.032, 6), "leather")


@piece("a_carrier_slim", "torso", group="a_carrier_slim")
def _(p):
    """the Agent's: a slim cut-away plate, two lines of light down it, a high guard at the neck and
    a cross-draw harness behind"""
    L = limb_rows("torso", 0.075)
    F = [(-0.62, 0.86), (-0.30, 0.96), (0.0, 0.70), (0.30, 0.96), (0.62, 0.86), (0.90, 0.36), (0.66, -0.10), (0.40, -0.52), (0.0, -0.66), (-0.40, -0.52), (-0.66, -0.10), (-0.90, 0.36)]
    S = L.at("f")
    p.add(sheet(F, S, t=0.10, b=0.05, puff=0.02), "main", flat=0.92)
    for s in (-1, 1):
        q = [(s * 0.16, 0.60), (s * 0.52, 0.72), (s * 0.74, 0.36), (s * 0.40, 0.10), (s * 0.14, 0.22)]
        p.add(sheet(q, S, t=0.06, b=0.03, off=0.085), "second", flat=1.0)
        p.add(line([(s * 0.10, 0.52), (s * 0.10, 0.10), (s * 0.34, -0.16), (s * 0.30, -0.44)], S, w=0.035, t=0.022, off=0.095, b=0.008), "glow")
        p.add(line([(s * 0.66, -0.08), (s * 1.0, -0.14)], S, w=0.10, t=0.04), "leather")
        p.add(line([(s * 0.46, 0.88), (s * 0.52, 1.02)], S, w=0.20, t=0.06), "main", flat=0.9)
        p.add(box(s * 0.52, 1.05, 0, 0.24, 0.08, 1.18, 0.03), "main", flat=0.9)
        for y in (-0.08, -0.26):
            p.add(line([(s * 0.12, y), (s * 0.50, y + 0.05)], S, w=0.02, t=0.016, off=0.092), "second", flat=0.8)
    p.add(band(-0.05, -0.20, 1.0, 0.5, 0.072, b=0.02), "leather", flat=0.85)
    B = L.at("b")
    p.add(line([(-0.52, 1.0), (0.62, -0.10)], B, w=0.14, t=0.045), "leather")
    p.add(line([(0.52, 1.0), (-0.62, -0.10)], B, w=0.14, t=0.055), "leather")
    hexa = [(0.24 * math.sin(a), 0.44 + 0.24 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)]
    p.add(sheet(hexa, B, t=0.10, b=0.035, off=0.03), "second", flat=1.0)
    p.add(line([(-0.09, 0.44), (0.09, 0.44)], B, w=0.05, t=0.02, off=0.128), "glow")


@piece("a_lamellar", "torso", group="a_lamellar")
def _(p):
    """a general's coat of plates: rows of upright plates laced over one another, a mirror disc on
    the chest"""
    for L, a in ((CH, "f"), (BK, "b")):
        S = L.at(a)
        for k in range(4):
            y = 0.92 - k * 0.38
            for i in range(5):
                x = -0.80 + i * 0.40
                q = [(x - 0.19, y - 0.42), (x + 0.19, y - 0.42), (x + 0.19, y - 0.04), (x + 0.10, y + 0.04), (x - 0.10, y + 0.04), (x - 0.19, y - 0.04)]
                p.add(sheet(q, S, t=0.045, b=0.018, off=0.008 * k), "main", flat=(0.84, 0.95)[(i + k) % 2])
            p.add(line([(-1.02, y - 0.11), (1.02, y - 0.11)], S, w=0.05, t=0.02, off=0.045 + 0.008 * k, cu=[-0.6, 0, 0.6]), "trim")
    p.add(band(0.86, -0.66, 1.0, 0.5, 0.05, b=0.02), "second", flat=0.8)
    for s in (-1, 1):
        p.add(box(s * 0.62, 1.04, 0, 0.40, 0.09, 1.22, 0.03), "second", flat=0.95)
    o = [(0.27 * math.sin(t), 0.44 + 0.27 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 14, endpoint=False)]
    S = CH.at("f")
    p.add(sheet(o, S, t=0.06, b=0.03, off=0.06, puff=0.03), "metal", flat=1.0)
    p.add(border(o, S, w=0.05, t=0.03, b=0.012, off=0.115), "trim")


@piece("a_tasset_lamellar", "leg", group="a_tasset_lamellar")
def _(p):
    """its skirt: three rows of the same plates over the thigh"""
    S = TS.S
    for k in range(3):
        y = 1.06 - k * 0.26
        for i in range(6):
            t0, t1 = 0.08 + i * 0.14, 0.08 + (i + 1) * 0.14 - 0.012
            q = ccw([TS.k(t0, y), TS.k(t1, y), TS.k(t1, y - 0.30), TS.k(t0, y - 0.30)])
            p.add(sheet(q, S, t=0.04, b=0.014, off=0.008 * k, back=True), "main", flat=(0.84, 0.95)[(i + k) % 2])
        q = ccw([TS.k(0.08, y - 0.10), TS.k(0.92, y - 0.10), TS.k(0.92, y - 0.145), TS.k(0.08, y - 0.145)])
        p.add(sheet(q, S, t=0.02, b=0.007, off=0.04 + 0.008 * k, cu=TS.cut(0.8, 2)), "trim")


@piece("a_elbow", "arm", group="a_elbow")
def _(p):
    """a guard strapped on over the elbow"""
    L = limb_rows("arm", 0.075)
    S = L.at("b")
    q = [(-0.30, 0.10), (0.0, 0.28), (0.30, 0.10), (0.24, -0.12), (0.0, -0.24), (-0.24, -0.12)]
    p.add(band(0.09, -0.03, 0.5, 0.5, 0.07), "leather", flat=0.85)
    p.add(sheet(q, S, t=0.09, b=0.04, puff=0.03), "main", flat=0.95)
    p.add(border(q, S, w=0.035, t=0.02, b=0.008, off=0.082), "trim")


# ── jewels ────────────────────────────────────────────────────────────────────
@piece("j_crest", "torso", group="j_crest")
def _(p):
    """a guild's crest: a small tower shield, barred and gemmed"""
    from p_jewels import C0
    s = [(-0.17, 0.22), (0.17, 0.22), (0.18, -0.10), (0.0, -0.26), (-0.18, -0.10)]
    p.add(sheet(s, C0(), t=0.06, b=0.025), "main")
    p.add(line([(0, 0.18), (0, -0.20)], C0(), w=0.05, t=0.03, off=0.055), "gold")
    p.add(line([(-0.14, 0.06), (0.14, 0.06)], C0(), w=0.05, t=0.03, off=0.055), "gold")
    p.add(on_c0(gem((0, 0, 0), 0.055, 0.055, 0.045, 6)), "gem", flat=1.0)


def on_c0(m):
    from p_jewels import C0
    o = C0()(0.0, 0.06, 0.075)
    return m.move(*o)


@piece("j_bastion", "arm", group="j_bastion")
def _(p):
    """a huge plate for the shield side: three lames and a tall guard at the neck"""
    lames(p, BIG, [(0.40, -0.06, -0.20, -0.01), (0.80, 0.30, 0.14, 0.04), (1.28, 0.66, 0.50, 0.09)], 1.5, "main", "gold", 0.06, 0.04)
    p.add(dome_cap(BIG, 1.24, 0.12, 0.13), "main", flat=0.95)
    p.add(sheet([(-0.44, 1.18), (0.44, 1.18), (0.36, 1.62), (0.0, 1.74), (-0.36, 1.62)], plane((-0.36, 0, 0), (0, 0, -1), (0, 1, 0)), t=0.10, b=0.04, back=True), "main", flat=0.98)
    p.add(gem((0, 0, 0), 0.13, 0.15, 0.08, turn=0).rot("y", -90).move(0.86, 0.90, 0), "gem")


@piece("a_rune_chest", "torso", group="a_rune_chest")
def _(p):
    """a robe's lit marks: a star and a line of sigils down each side of the breast"""
    L = limb_rows("torso", 0.115)
    S = L.at("f")
    for s in (-1, 1):
        p.add(sheet(at(star4(0.09, 0.15, 0.25), s * 0.66, 0.62), S, t=0.03, b=0.01), "glow")
        for i, y in enumerate((0.34, 0.12, -0.10)):
            p.add(line([(s * (0.60 - 0.02 * i), y + 0.05), (s * (0.72 - 0.02 * i), y), (s * (0.60 - 0.02 * i), y - 0.05)], S, w=0.03, t=0.028), "glow")
    p.add(sheet(at(star4(0.14, 0.24, 0.25), 0, 0.42), L.at("b"), t=0.03, b=0.01), "glow")

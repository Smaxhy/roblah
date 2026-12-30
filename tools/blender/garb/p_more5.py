"""
THE SECOND PACK, fifth book: what Kettlehorn gives (Games/BitLeveling/KettlehornArc; Hunter/WearablesGate, the set
"lowharbor" and the small things its people hand you). Black glass out of the lava, copper that lay in the sea, and
a fire inside that breathes. Made as p_more.py is.
"""
from p_more4 import *


def splinter(p, o, h, w=0.09, lean=(0, 0, 0), slot="glass", d=None):
    """a splinter of black glass standing on `o`, leaning: a gem drawn long, its foot in what it grew on"""
    m = gem((0, h * 0.42, 0), w, h * 0.62, d or w * 0.7, 5)
    ax, ay, az = (math.radians(a) for a in lean)

    def put(q):
        x, y, z = q
        y, z = y * math.cos(ax) - z * math.sin(ax), y * math.sin(ax) + z * math.cos(ax)
        x, y = x * math.cos(az) - y * math.sin(az), x * math.sin(az) + y * math.cos(az)
        return V(o[0] + x, o[1] + y, o[2] + z)

    p.add(m.map(put), slot, flat=0.86)


# ── THE SET: LOWHARBOR'S LAST SHIFT CAME UP IN THIS ───────────────────────────
@x_("glass_crest", "head")
def _(p):
    """a bent door hinge for a crown, and what the lava left standing on it: tall over the brow, lower to the back"""
    p.add(ring_rows([(0.40, 0.655), (0.41, 0.72, "e"), (0.37, 0.75, "e"), (0.23, 0.75), (0.20, 0.72, "e"), (0.20, 0.655, "e")], top=False, bottom=False), "copper", flat=0.9)
    for k in range(10):
        a = math.radians(36 * k + 18)
        p.add(ball((0.75 * math.sin(a), 0.30, -0.75 * math.cos(a)), 0.045, n=6, m=4), "green")
    for k in range(9):
        q = k - 4
        a = math.radians(24 * q)
        s, c = math.sin(a), -math.cos(a)
        h = (0.74, 0.44, 0.56, 0.32, 0.22)[abs(q)]
        o = (0.71 * s, 0.30, 0.71 * c)
        splinter(p, o, h, 0.15 if q == 0 else 0.115, (-9 + 5 * abs(q) * 0.5, 0, -7 * q))
        if abs(q) in (0, 2):
            p.add(gem((0.755 * s, 0.36, 0.755 * c), 0.05, 0.09, 0.035, 5), "glow", flat=1.0)
    for s in (-1, 1):  # (two that grew backward)
        splinter(p, (s * 0.60, 0.30, 0.38), 0.30, 0.09, (38, 0, -s * 24))


@x_("glass_gloves", "arm")
def _(p):
    """a diver's gloves the lava splashed: copper plates down the outside, black glass where the knuckles would be"""
    p.add(boxy(-0.46, -1.045, 0.565, 0.565, 0.13, 0.05), "main", flat=0.9)
    p.add(cuff(-0.10, -0.50, 0.09, 0.03, b=0.024), "main", flat=0.82)
    p.add(band(-0.08, -0.17, 0.5, 0.5, 0.135, b=0.016), "copper", flat=0.86)
    p.add(band(-0.45, -0.53, 0.5, 0.5, 0.125, b=0.014), "copper", flat=0.86)
    for k, (y, h) in enumerate(((-0.27, 0.13), (-0.42, 0.12), (-0.64, 0.16), (-0.84, 0.16))):
        p.add(sheet([(-0.30, -h * 0.5), (0.30, -h * 0.5), (0.34, h * 0.4), (0.0, h * 0.8), (-0.34, h * 0.4)], lambda u, v, off=0.0, y=y: V(0.60 + off + 0.012 * k, y + v, u), t=0.05, b=0.016), "copper" if k % 2 == 0 else "glass", flat=0.86)
    for k in range(3):
        splinter(p, (0.61, -0.36 - 0.2 * k, 0.0), 0.30 - 0.05 * k, 0.10, (0, 0, -52))
    for z in (-0.26, 0.0, 0.26):
        p.add(gem((z * 0.9, -0.88, -0.60), 0.085, 0.10, 0.10, 5), "glass", flat=0.9)
    p.add(tube([(0.655, -0.52, -0.20), (0.67, -0.70, -0.08), (0.655, -0.80, 0.12), (0.655, -0.98, 0.18)], 0.02, 5, radii=[0.4, 1, 1, 0.3]), "glow", flat=1.0)


@x_("crust_boots", "leg")
def _(p):
    """boots for walking on a crust that breaks: wide black plates under them, and what is under the plates shows in the gaps"""
    up, so = boot_foot(-0.58, 0.10, 0.16)
    p.add(up, "main", flat=0.92)
    p.add(shaft(-0.10, -0.60, 0.105, 0.03), "main", flat=0.9)
    p.add(box(0, -1.045, -0.10, 1.20, 0.10, 1.44, 0.03), "glow", flat=1.0)
    for x, z, w, d in ((-0.33, -0.52, 0.58, 0.62), (0.34, -0.56, 0.62, 0.54), (-0.36, 0.10, 0.54, 0.54), (0.28, 0.06, 0.70, 0.60), (-0.02, 0.50, 1.08, 0.30)):
        p.add(box(x, -1.05, z, w, 0.20, d, 0.045), "rock", flat=0.88)
    p.add(band(-0.08, -0.18, 0.5, 0.5, 0.145, b=0.018), "copper", flat=0.86)
    p.add(band(-0.44, -0.52, 0.5, 0.5, 0.14, b=0.016), "copper", flat=0.86)
    p.add(sheet([(-0.26, -0.30), (0.26, -0.30), (0.32, 0.02), (0.16, 0.26), (0.0, 0.36), (-0.16, 0.26), (-0.32, 0.02)], lambda u, v, off=0.0: V(u, -0.34 + v, -0.625 - off - 0.05 * (1 - (u / 0.32) ** 2)), t=0.05, b=0.018), "glass", flat=0.86)
    for k, (z, h) in enumerate(((0.30, 0.26), (0.10, 0.20))):
        splinter(p, (0.60, -0.30, z), h, 0.09, (22, 0, -34))
    p.add(gem((0, -0.36, -0.70), 0.06, 0.09, 0.03, 5), "glow", flat=1.0)


@x_("cinder_mantle")
def _(p):
    """a cloak of felt burned black at the hem and never put out: it glows in the holes, and a collar of glass stands behind it"""
    def cloth(u, v):
        x = lerp(-1.0, 1.0, u) * (1 + 0.16 * v)
        z = 0.60 + 0.17 * v + 0.11 * (1 - (2 * u - 1) ** 2) + 0.05 * math.sin(u * math.pi * 9) * (0.35 + 0.65 * v)
        # (its hem: burned away in tongues, no two alike)
        low = -1.78 + 0.20 * math.sin(u * 17.0) + 0.13 * math.sin(u * 41.0 + 1.3) - 0.16 * abs(2 * u - 1)
        return V(x, lerp(1.06, low, v), z - 0.05 * abs(2 * u - 1) ** 3)

    p.add(grid(cloth, 40, 6, t=-0.05), "main", flat=0.95)
    # (what still burns: along the hem, and in lines that run up from it)
    p.add(tube([cloth(i / 40, 0.985) + V(0, 0, 0.012) for i in range(41)], 0.032, 5), "glow", flat=1.0)
    rng = np.random.RandomState(4)
    for i in range(9):
        u = (i + 0.5 + rng.uniform(-0.25, 0.25)) / 9
        top = rng.uniform(0.52, 0.80)
        P = [cloth(min(0.99, max(0.01, u + 0.012 * math.sin(k * 2.1 + i))), lerp(0.97, top, k / 5)) + V(0, 0, 0.03) for k in range(6)]
        p.add(tube(P, 0.022, 4, radii=[1.2, 1, 0.9, 0.7, 0.5, 0.1]), "glow" if i % 3 else "ash", flat=1.0)
    for i in range(26):  # (flakes of ash that stay on it)
        q = cloth(rng.uniform(0.04, 0.96), rng.uniform(0.15, 0.93)) + V(0, 0, 0.035)
        p.add(gem(tuple(q), 0.03 + 0.02 * rng.rand(), 0.045, 0.02, 4), "ash", flat=1.0)
    # (the collar: seven splinters in a copper rail)
    rail = curve([(-1.10, 1.06, 0.40), (-0.70, 1.12, 0.60), (0, 1.15, 0.68), (0.70, 1.12, 0.60), (1.10, 1.06, 0.40)], 4)
    p.add(tube(rail, 0.06, 6), "copper")
    for q, h in ((-0.92, 0.30), (-0.64, 0.42), (-0.33, 0.52), (0.0, 0.60), (0.33, 0.52), (0.64, 0.42), (0.92, 0.30)):
        z = 0.66 - 0.24 * q * q
        splinter(p, (q, 1.12, z), h, 0.17, (16, 0, -q * 22), d=0.07)
    for e in (rail[0], rail[-1]):
        p.add(ball(tuple(e), 0.095, n=8, m=5), "green")
    for s in (-1, 1):
        p.add(tube(curve([(s * 1.06, 1.06, 0.42), (s * 0.92, 1.12, 0.05), (s * 0.66, 1.10, -0.32), (s * 0.34, 0.94, -0.56), (0.0, 0.80, -0.61)], 3), 0.04, 5), "copper")
    p.add(gem((0, 0.76, -0.66), 0.12, 0.16, 0.07, 6), "glass", flat=0.9)
    p.add(gem((0, 0.76, -0.70), 0.055, 0.08, 0.05, 5), "glow", flat=1.0)


@x_("tap_belt")
def _(p):
    """a belt off a pump: a valve wheel for a buckle, a wrench, and a jar with a little lava in it that doesn't mind"""
    p.add(band(-0.50, -0.72, 1.0, 0.5, 0.125, b=0.024), "main", flat=0.88)
    L = limb_rows("torso", 0.14)
    w = Mesh()
    w.add(hoop((0, 0, -0.07), 0.20, (0, 0, 1), 0.04, 14, 5))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        w.add(tube([(0, 0, -0.07), (0.19 * math.cos(a), 0.19 * math.sin(a), -0.07)], 0.026, 5))
    w.add(ball((0, 0, -0.08), 0.065, n=7, m=4))
    p.add(on(L, w, "f", 0, -0.61, 0.01), "copper")
    t = tube([(0, -0.02, -0.05), (0, -0.46, -0.06)], 0.035, 6)
    t.add(tube([(0.075, -0.62, -0.06), (0.10, -0.52, -0.06), (0, -0.45, -0.06), (-0.10, -0.52, -0.06), (-0.075, -0.62, -0.06)], 0.04, 6))
    p.add(on(L, t, "f", -0.60, -0.60, 0.0, 6), "steel")
    j = lambda y0, y1, r, **kw: tube([(0, y0, -0.12), (0, lerp(y0, y1, 0.2), -0.12), (0, lerp(y0, y1, 0.8), -0.12), (0, y1, -0.12)], r, 8, **kw)
    p.add(on(L, j(-0.38, -0.08, 0.135, radii=[0.8, 1, 1, 0.7]), "f", 0.58, -0.62), "jar", flat=0.98)
    p.add(on(L, j(-0.35, -0.20, 0.108, radii=[0.8, 1, 1, 0.9]), "f", 0.58, -0.62), "glow", flat=1.0)
    p.add(on(L, tube([(0, -0.09, -0.12), (0, 0.02, -0.12)], 0.115, 8), "f", 0.58, -0.62), "copper")
    for u in (-0.30, 0.30):
        p.add(on(L, box(0, 0, -0.03, 0.09, 0.26, 0.05, 0.012), "f", u, -0.61), "copper")


# ── WHAT ITS PEOPLE HAND YOU ──────────────────────────────────────────────────
@x_("kettle_pebble")
def _(p):
    """a black pebble on a wet cord, with one crack in it, and it's warm in there"""
    p.add(tube(vee(0.40), 0.026, 5), "cord")
    c = (0.0, 0.10, -0.66)
    p.add(ball(c, 0.185, 1.12, n=9, m=6, sz=0.62), "rock", flat=0.9)
    P = [(-0.06, 0.24, -0.755), (0.02, 0.17, -0.785), (-0.03, 0.09, -0.792), (0.05, 0.01, -0.778), (0.03, -0.05, -0.75)]
    p.add(tube(P, 0.022, 5, radii=[0.3, 1, 1.1, 0.9, 0.2]), "glow", flat=1.0)
    p.add(tube([(0.02, 0.17, -0.785), (0.09, 0.19, -0.755)], 0.015, 4, radii=[1, 0.2]), "glow", flat=1.0)
    for y in (0.26, 0.32):
        p.add(hoop((0, y, -0.655), 0.06, (0, 1, 0), 0.022, 8, 4), "cord")
    for x in (-0.15, 0.15):
        p.add(tube([(x, 0.40, -0.565), (x * 1.02, 0.47, -0.565)], 0.045, 6), "copper")


@x_("drummer_band", "arm")
def _(p):
    """a band off a door that stood in the sea three hundred years: copper gone green, four drums cut in it, one of them lit"""
    p.add(band(-0.30, -0.60, 0.5, 0.5, 0.11, b=0.026), "copper", flat=0.9)
    for y in (-0.31, -0.59):
        p.add(band(y + 0.035, y - 0.035, 0.5, 0.5, 0.14, b=0.014), "green", flat=0.86)
    for k, (q, n) in enumerate(around("arm", -0.45, 0.12, 12)):
        if k % 3 == 0:
            p.add(disc(tuple(q), 0.115, 0.035, tuple(n), 10, 0.01), "green")
            p.add(disc(tuple(q + n * 0.02), 0.075, 0.03, tuple(n), 9, 0.008), "glow" if k == 0 or k == 6 else "skin", flat=1.0)
        else:
            p.add(ball(tuple(q), 0.035, n=6, m=4), "green")


@x_("two_spoons")
def _(p):
    """two spoons through a leather loop. One's for soup"""
    L = limb_rows("torso", 0.10)
    p.add(band(-0.60, -0.72, 1.0, 0.5, 0.10, b=0.02), "leather", flat=0.86)
    p.add(on(L, box(0, 0.0, -0.05, 0.34, 0.17, 0.06, 0.02), "f", 0.52, -0.64), "leather", flat=0.86)
    for k, (u, deg, slot) in enumerate(((0.45, 9, "steel"), (0.60, -7, "wood"))):
        s = tube([(0, 0.34, -0.05), (0, 0.05, -0.065), (0, -0.20, -0.055)], 0.026, 5, radii=[1.25, 0.8, 0.9])
        s.add(ball((0, -0.32, -0.05), 0.105, 1.35, n=9, m=6, sz=0.42))
        p.add(on(L, s, "f", u, -0.62, 0.05, deg), slot, flat=0.94)
        p.add(on(L, ball((0, -0.33, -0.088), 0.068, 1.3, n=8, m=4, sz=0.2), "f", u, -0.62, 0.05, deg), "bowl", flat=1.0)
    p.add(on(L, tube([(-0.14, 0.03, -0.09), (0.14, -0.02, -0.10)], 0.02, 4), "f", 0.52, -0.64), "copper")

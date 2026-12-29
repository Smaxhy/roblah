"""
WHAT'S WORN (Hunter/Accessories): pendants, brooches, bracers, rings, belts, charms, spaulders and
what floats behind, each kind modelled, in its own colour. Slots: main (its colour), gem (its glow,
or a brighter main), gold, leather, dark, white. The chest's pieces hang at z = -0.60 and are moved
out to whatever is worn under them.
"""
from parts import *
from piece import piece
from p_lines import beads, shard, hoop
from p_gear import tuft_ring

Z = -0.60


def j_(name, limb="torso", **kw):
    kw.setdefault("group", "j_" + name)
    return piece("j_" + name, limb, **kw)


def vee(y=0.42, x=0.40, z=Z):
    return curve([(-x, 1.02, z + 0.12), (-x * 0.62, 0.80, z - 0.02), (-0.05, y + 0.14, z - 0.05), (0.05, y + 0.14, z - 0.05), (x * 0.62, 0.80, z - 0.02), (x, 1.02, z + 0.12)], 2)


# ── neck ──────────────────────────────────────────────────────────────────────
@j_("cord")
def _(p):
    p.add(tube(vee(), 0.024, 5), "leather")


@j_("links")
def _(p):
    P = vee()
    p.add(beads(P, 0.032, 17), "main")


@j_("heavy")
def _(p):
    p.add(beads(vee(0.40, 0.46), 0.062, 15), "main")


@j_("amulet")
def _(p):
    o = [(0.20 * math.sin(t), 0.40 + 0.20 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
    p.add(sheet(o, FRONT(Z - 0.03), t=0.06, b=0.022), "main")
    p.add(gem((0, 0.40, Z - 0.09), 0.115, 0.115, 0.075, 8), "gem", flat=1.0)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        p.add(gem((0.19 * math.sin(a), 0.40 + 0.19 * math.cos(a), Z - 0.075), 0.035, 0.035, 0.03, 6), "gold")


@j_("fang")
def _(p):
    p.add(lock(curve([(0, 0.58, Z - 0.06), (0.03, 0.40, Z - 0.09), (0.0, 0.20, Z - 0.08), (-0.07, 0.06, Z - 0.05)], 2), 0.17, 0.08, out=(0, 0, -1), root=1, peak=0.05, point=0.7), "main")
    p.add(tube([(0, 0.60, Z - 0.06), (0, 0.50, Z - 0.07)], 0.10, 7), "gold")
    p.add(gem((0, 0.55, Z - 0.16), 0.04, 0.04, 0.03, 6), "gem")


@j_("talisman")
def _(p):
    p.add(sheet([(-0.13, 0.54), (0.13, 0.54), (0.13, 0.12), (0, 0.05), (-0.13, 0.12)], FRONT(Z - 0.03), t=0.045, b=0.016), "main", flat=0.96)
    p.add(sheet(at(star4(0.08, 0.15, 0.2), 0, 0.33), FRONT(Z - 0.075), t=0.02), "gem")
    k, t = tassel((0, 0.08, Z - 0.05), 0.26, 0.045, 0.035)
    p.add(k, "gold"), p.add(t, "gem", flat=0.9)


@j_("holy")
def _(p):
    q = [((0.24 if k % 2 == 0 else 0.115) * math.sin(math.pi * k / 8), 0.40 + (0.24 if k % 2 == 0 else 0.115) * math.cos(math.pi * k / 8)) for k in range(16)]
    p.add(sheet(q, FRONT(Z - 0.03), t=0.05, b=0.018), "main")
    p.add(gem((0, 0.40, Z - 0.085), 0.09, 0.09, 0.06, 8), "gem", flat=1.0)


@j_("token")
def _(p):
    p.add(sheet([(-0.12, 0.54), (0.12, 0.54), (0.15, 0.30), (0, 0.18), (-0.15, 0.30)], FRONT(Z - 0.03), t=0.06, b=0.022), "main")
    p.add(sheet(at(spear(0.05, 0.11), 0, 0.37), FRONT(Z - 0.09), t=0.02), "gem")


@j_("coin")
def _(p):
    o = [(0.17 * math.sin(t), 0.40 + 0.17 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
    p.add(sheet(o, FRONT(Z - 0.03), t=0.045, b=0.016), "main")
    p.add(border(o, FRONT(Z - 0.075), w=0.03, t=0.022, b=0.008), "main", flat=1.0)
    p.add(sheet([(-0.04, 0.36), (0.04, 0.36), (0.04, 0.44), (-0.04, 0.44)], FRONT(Z - 0.075), t=0.012), "dark")


@j_("key")
def _(p):
    p.add(hoop((0, 0.48, Z - 0.07), 0.085, k=0.03, n=10), "main")
    p.add(tube([(0, 0.40, Z - 0.07), (0, 0.06, Z - 0.07)], 0.032, 6), "main")
    for y in (0.10, 0.18):
        p.add(box(0.065, y, Z - 0.07, 0.10, 0.045, 0.045, 0.01), "main")
    p.add(gem((0, 0.48, Z - 0.09), 0.045, 0.045, 0.03, 6), "gem")


@j_("crystal")
def _(p):
    p.add(shard((0, 0.32, Z - 0.09), 0.10, 0.24, 0.09), "gem", flat=0.95)
    p.add(tube([(0, 0.60, Z - 0.07), (0, 0.46, Z - 0.08)], 0.075, 6, radii=[0.4, 1]), "main")


@j_("locket")
def _(p):
    h = [(0, 0.20), (0.17, 0.36), (0.17, 0.48), (0.09, 0.54), (0, 0.49), (-0.09, 0.54), (-0.17, 0.48), (-0.17, 0.36)]
    p.add(sheet(h, FRONT(Z - 0.03), t=0.08, b=0.034, puff=0.02), "main")
    p.add(gem((0, 0.39, Z - 0.12), 0.045, 0.045, 0.03, 6), "gem")


@j_("torc", fit="neck")
def _(p):
    P = [(0.70 * math.sin(a), 1.07, -0.60 * math.cos(a)) for a in np.radians(np.linspace(16, 344, 17))]
    p.add(tube(P, 0.085, 7, radii=[1.1, 0.9, 1, 1, 0.9, 1.1]), "main")
    for q in (P[0], P[-1]):
        p.add(gem(tuple(V(*q) + V(0, 0, -0.02)), 0.12, 0.12, 0.10, 8), "gem", flat=1.0)


@j_("choker", fit="neck")
def _(p):
    p.add(tube([(0.66 * math.sin(a), 1.05, -0.57 * math.cos(a)) for a in np.linspace(0, 2 * math.pi, 16, endpoint=False)], 0.055, 6, closed=True), "main")
    p.add(shard((0, 1.0, -0.65), 0.07, 0.10, 0.05), "gem")


# ── chest ─────────────────────────────────────────────────────────────────────
C0 = lambda x=0.0, y=0.0: FRONT(Z - 0.02, x - 0.50, y + 0.62)


@j_("brooch")
def _(p):
    p.add(sheet(spear(0.20, 0.16, 0.1), C0(), t=0.05, b=0.02), "main")
    p.add(gem((-0.50, 0.62, Z - 0.085), 0.09, 0.07, 0.05, 6), "gem", flat=1.0)


@j_("badge")
def _(p):
    s = [(-0.15, 0.15), (0, 0.20), (0.15, 0.15), (0.14, -0.06), (0, -0.20), (-0.14, -0.06)]
    p.add(sheet(s, C0(), t=0.05, b=0.02), "main")
    p.add(border(s, C0(), w=0.035, t=0.075, b=0.012), "gold")
    p.add(sheet(at(star4(0.07, 0.10, 0.35)), C0(), t=0.02, off=0.05), "gem")


@j_("ribbon")
def _(p):
    for s in (-1, 1):
        p.add(sheet([(0, 0.03), (s * 0.17, 0.11), (s * 0.18, -0.07), (0, -0.03)], C0(), t=0.05, b=0.02), "main")
        p.add(sheet([(0, 0), (s * 0.12, -0.30), (s * 0.03, -0.26)], C0(), t=0.035, b=0.012), "main", flat=0.88)
    p.add(gem((-0.50, 0.62, Z - 0.07), 0.045, 0.05, 0.04, 6), "gem")


@j_("leaf")
def _(p):
    for d in (-32, 0, 32):
        p.add(sheet(at([(0, -0.02), (0.07, 0.10), (0, 0.26), (-0.07, 0.10)], 0, -0.06, 1, d), C0(), t=0.04, b=0.016), "main")
    p.add(gem((-0.50, 0.56, Z - 0.075), 0.045, 0.045, 0.035, 6), "gem")


@j_("sun")
def _(p):
    q = [((0.22 if k % 2 == 0 else 0.12) * math.sin(math.pi * k / 8), (0.22 if k % 2 == 0 else 0.12) * math.cos(math.pi * k / 8)) for k in range(16)]
    p.add(sheet(q, C0(), t=0.045, b=0.018), "main")
    p.add(gem((-0.50, 0.62, Z - 0.08), 0.08, 0.08, 0.05, 8), "gem", flat=1.0)


@j_("medal")
def _(p):
    p.add(sheet([(-0.10, 0.16), (0.10, 0.16), (0.10, 0.0), (0, -0.05), (-0.10, 0.0)], C0(), t=0.035, b=0.012), "gem", flat=0.85)
    p.add(gem((-0.50, 0.50, Z - 0.04), 0.115, 0.115, 0.06, 8), "main")


# ── shoulder ──────────────────────────────────────────────────────────────────
@j_("spaulder", "arm")
def _(p):
    from p_armor import ROUND, lames
    lames(p, ROUND, [(0.70, 0.32, 0.20, 0.03), (1.24, 0.58, 0.46, 0.07)], 1.4, "main", "gold", 0.055, 0.035)
    p.add(dome_cap(ROUND, 1.20, 0.10, 0.12), "main", flat=0.95)
    p.add(gem((0, 0, 0), 0.10, 0.12, 0.07, turn=0).rot("y", -90).move(0.80, 0.86, 0), "gem")


@j_("fur")
def _(p):
    tuft_ring(p, [((math.sin(a) * 0.86, 1.06, -math.cos(a) * 0.64), (math.sin(a), 0.5, -math.cos(a))) for a in np.radians(np.arange(30, 331, 24))], "main", 0.46, 0.17, 0.36, 4)
    p.add(gem((0, 0.92, -0.70), 0.11, 0.13, 0.07, turn=0), "gem")


# ── wrists and hands ──────────────────────────────────────────────────────────
@j_("bracer", "arm")
def _(p):
    p.add(cuff(-0.18, -0.70, 0.10, 0.015, b=0.022), "main", flat=0.86)
    for y in (-0.21, -0.67):
        p.add(band(y + 0.035, y - 0.035, 0.5, 0.5, 0.13, b=0.012), "gold")
    p.add(gem((0, 0, 0), 0.10, 0.14, 0.06, turn=0).rot("y", -90).move(0.625, -0.44, 0), "gem")
    p.add(gem((0, 0, 0), 0.09, 0.13, 0.05, turn=0).move(0, -0.44, -0.62), "gem")


@j_("vambrace", "arm")
def _(p):
    p.add(cuff(-0.06, -0.76, 0.10, 0.02, b=0.026), "main", flat=0.86)
    L = limb_rows("arm", 0.115)
    q = [(-0.30, -0.12), (0.0, 0.10), (0.30, -0.12), (0.22, -0.56), (0.0, -0.74), (-0.22, -0.56)]
    p.add(sheet(q, L.at("r"), t=0.06, b=0.028), "main", flat=1.0)
    p.add(line([(0, -0.04), (0, -0.62)], L.at("r"), w=0.03, t=0.03, off=0.055), "gem")
    p.add(band(-0.08, -0.15, 0.5, 0.5, 0.135, b=0.014), "gold")


@j_("bracelet", "arm")
def _(p):
    for y in (-0.50, -0.62):
        p.add(band(y + 0.035, y - 0.035, 0.5, 0.5, 0.115, b=0.02), "main")
    p.add(gem((0, 0, 0), 0.08, 0.08, 0.05, 6).move(0, -0.56, -0.61), "gem")
    p.add(gem((0, 0, 0), 0.08, 0.08, 0.05, 6).rot("y", -90).move(0.61, -0.56, 0), "gem")


@j_("beads", "arm")
def _(p):
    L = limb_rows("arm", 0.06)
    P = [tuple(L.point(s, -0.56, 0.05)) for s in np.linspace(0, 3.95, 17)]
    p.add(beads(P, 0.075, 20), "main")
    k, t = tassel((0.62, -0.60, 0), 0.30, 0.05, 0.04)
    p.add(k, "gold"), p.add(t, "gem", flat=0.9)


@j_("wrap", "arm")
def _(p):
    for k in range(4):
        y = -0.28 - k * 0.12
        p.add(band(y + 0.05, y - 0.07, 0.5, 0.5, 0.085 + 0.008 * (k % 2), b=0.016, tilt=0.12 if k % 2 else -0.10), "main", flat=0.92)


@j_("ring", "arm")
def _(p):
    p.add(band(-0.84, -0.93, 0.485, 0.485, 0.045, b=0.022, inn=0.05), "main")
    p.add(gem((0, 0, 0), 0.10, 0.10, 0.08, 6).move(0, -0.885, -0.535), "gem", flat=1.0)
    p.add(sheet([(-0.11, -0.80), (0.11, -0.80), (0.13, -0.885), (0.11, -0.97), (-0.11, -0.97), (-0.13, -0.885)], FRONT(-0.52), t=0.03, b=0.012), "main")


@j_("signet", "arm")
def _(p):
    p.add(band(-0.83, -0.94, 0.485, 0.485, 0.045, b=0.024, inn=0.05), "main")
    p.add(sheet([(-0.15, -0.77), (0.15, -0.77), (0.17, -0.885), (0.12, -1.0), (-0.12, -1.0), (-0.17, -0.885)], FRONT(-0.52), t=0.06, b=0.022), "main")
    p.add(sheet(at(star4(0.08, 0.08, 0.3), 0, -0.885), FRONT(-0.58), t=0.018), "gem")


# ── the waist ─────────────────────────────────────────────────────────────────
@j_("belt")
def _(p):
    p.add(band(-0.50, -0.78, 1.0, 0.5, 0.13, b=0.028), "main", flat=0.86)
    for y in (-0.53, -0.75):
        p.add(band(y + 0.02, y - 0.02, 1.0, 0.5, 0.145, b=0.008), "gold")
    L = limb_rows("torso", 0.14)
    p.add(sheet([(-0.20, -0.50), (0.20, -0.50), (0.26, -0.64), (0.14, -0.84), (0, -0.90), (-0.14, -0.84), (-0.26, -0.64)], L.at("f"), t=0.07, b=0.03), "gold")
    p.add(on(L, gem((0, 0, 0), 0.10, 0.11, 0.06, turn=0), "f", 0, -0.66, 0.065), "gem", flat=1.0)


@j_("knives")
def _(p):
    p.add(band(-0.54, -0.72, 1.0, 0.5, 0.125, b=0.022), "leather", flat=0.86)
    L = limb_rows("torso", 0.14)
    for a in "fb":
        for x in (-0.72, -0.48, 0.48, 0.72):
            p.add(on(L, box(0, -0.10, -0.03, 0.11, 0.26, 0.06, 0.016), a, x, -0.70), "leather", flat=1.0)
            p.add(on(L, box(0, 0.13, -0.035, 0.05, 0.17, 0.05, 0.012), a, x, -0.70), "dark")
            p.add(on(L, gem((0, 0.23, -0.03), 0.04, 0.04, 0.03, 6), a, x, -0.70), "gem")


@j_("sash")
def _(p):
    p.add(band(-0.38, -0.76, 1.0, 0.5, 0.125, b=0.03), "main", flat=0.86)
    for y in (-0.50, -0.64):
        p.add(band(y + 0.02, y - 0.02, 1.0, 0.5, 0.138, b=0.008), "main", flat=1.0)
    L = limb_rows("torso", 0.14)
    p.add(on(L, box(0, 0, -0.06, 0.18, 0.22, 0.12, 0.035), "f", 0.44, -0.57), "gold")
    for d, ln in ((-0.05, 0.62), (0.07, 0.46)):
        p.add(sheet([(0.44 + d - 0.08, -0.64), (0.44 + d + 0.08, -0.64), (0.44 + d * 2.4 + 0.11, -0.64 - ln), (0.44 + d * 2.4 - 0.11, -0.64 - ln)], L.at("f"), t=0.04, b=0.014, off=0.01, back=True), "main", flat=0.92)


@j_("waistchain")
def _(p):
    L = limb_rows("torso", 0.115)
    p.add(beads([tuple(L.point(s, -0.60 - 0.10 * abs(math.sin(s * 1.07)), 0.05)) for s in np.linspace(0, 5.95, 30)], 0.055, 38), "main")
    p.add(on(L, gem((0, 0, 0), 0.09, 0.13, 0.06, turn=0), "f", 0, -0.66, 0.09), "gem")


# (at the left hip)
HL = limb_rows("torso", 0.12)
HIP = lambda p, m, slot, flat=0.9, x=-0.72, y=-0.74: p.add(on(HL, m, "f", x, y, 0.0), slot, flat=flat)


@j_("pouch")
def _(p):
    b, f, c = pouch(0.38, 0.40, 0.20)
    HIP(p, b, "main", 0.8), HIP(p, f, "main", 1.0), HIP(p, c, "gem")


@j_("charm")
def _(p):
    HIP(p, tube([(0, 0.20, -0.04), (0, 0.02, -0.06)], 0.02, 5), "leather")
    HIP(p, shard((0, -0.12, -0.08), 0.10, 0.17, 0.07), "gem")
    HIP(p, tube([(0, 0.06, -0.06), (0, -0.02, -0.07)], 0.06, 6), "main")


@j_("tassel")
def _(p):
    k, t = tassel((0, 0.16, -0.07), 0.62, 0.085, 0.07)
    HIP(p, k, "gold"), HIP(p, t, "main", 0.92)
    HIP(p, flower_knot(0.085, 0.032).move(0, 0.18, -0.05), "main")


@j_("book")
def _(p):
    HIP(p, box(0, -0.08, -0.12, 0.40, 0.50, 0.20, 0.025), "main", 0.88)
    HIP(p, box(0.03, -0.08, -0.12, 0.38, 0.44, 0.14, 0.012), "white", 1.0)
    HIP(p, sheet(at(star4(0.12, 0.17, 0.25), 0, -0.08), FRONT(-0.22), t=0.02), "gem")
    for x, y in ((-0.17, 0.13), (0.17, 0.13), (-0.17, -0.29), (0.17, -0.29)):
        HIP(p, box(x, y, -0.125, 0.09, 0.09, 0.225, 0.018), "gold")


@j_("vial")
def _(p):
    for x, h in ((-0.12, 0.0), (0.12, -0.04)):
        HIP(p, tube([(x, h - 0.22, -0.10), (x, h - 0.16, -0.10), (x, h + 0.02, -0.10), (x, h + 0.08, -0.10)], 0.085, 7, radii=[0.8, 1.1, 1.1, 0.5]), "gem", 0.95)
        HIP(p, tube([(x, h + 0.07, -0.10), (x, h + 0.15, -0.10)], 0.05, 6), "leather")
    HIP(p, box(0, -0.06, -0.10, 0.46, 0.08, 0.20, 0.02), "leather")


@j_("censer")
def _(p):
    HIP(p, tube([(0, 0.20, -0.08), (0, -0.08, -0.10)], 0.018, 5), "gold")
    HIP(p, tube([(0, -0.44, -0.12), (0, -0.36, -0.12), (0, -0.24, -0.12), (0, -0.14, -0.12), (0, -0.06, -0.12)], 0.15, 8, radii=[0.4, 0.95, 1.1, 0.75, 0.15]), "main")
    HIP(p, band(-0.23, -0.29, 0.09, 0.09, 0.08, b=0.012, r=0.08, inn=0.03).move(0, 0, -0.12), "gem")


@j_("licence")
def _(p):
    HIP(p, box(0, -0.10, -0.05, 0.30, 0.42, 0.05, 0.016), "main", 0.95)
    HIP(p, box(0.0, 0.0, -0.08, 0.20, 0.14, 0.02, 0.006), "white")
    HIP(p, box(0, -0.20, -0.08, 0.22, 0.03, 0.02, 0.005), "gem")
    HIP(p, tube([(0, 0.22, -0.04), (0, 0.10, -0.05)], 0.025, 5), "leather")


@j_("dagger")
def _(p):
    HIP(p, sheet([(-0.07, 0.04), (0.07, 0.04), (0.06, -0.36), (0, -0.50), (-0.06, -0.36)], FRONT(-0.03), t=0.09, b=0.035), "leather", 0.86)
    HIP(p, box(0, 0.06, -0.08, 0.26, 0.06, 0.10, 0.018), "gold")
    HIP(p, box(0, 0.19, -0.08, 0.07, 0.20, 0.07, 0.018), "main")
    HIP(p, gem((0, 0.31, -0.07), 0.06, 0.06, 0.05, 6), "gem")


@j_("lantern")
def _(p):
    HIP(p, tube([(0, -0.40, -0.16), (0, -0.14, -0.16)], 0.12, 6), "gem", 0.95)
    for y in (-0.42, -0.12):
        HIP(p, tube([(0, y - 0.03, -0.16), (0, y + 0.03, -0.16)], 0.17, 6), "main")
    HIP(p, tube([(0, -0.09, -0.16), (0, 0.02, -0.16)], 0.14, 6, radii=[1, 0.25]), "main")
    HIP(p, hoop((0, 0.07, -0.16), 0.06, k=0.018, n=8, m=4), "main")
    for a in range(4):
        x, z = 0.13 * math.cos(a * math.pi / 2 + 0.78), 0.13 * math.sin(a * math.pi / 2 + 0.78)
        HIP(p, tube([(x, -0.40, -0.16 + z), (x, -0.13, -0.16 + z)], 0.02, 4), "main")


@j_("quiver")
def _(p):
    HIP(p, tube([(0.02, -0.55, -0.12), (0, 0.20, -0.12)], 0.14, 7, radii=[0.85, 1.05]), "main", 0.86)
    HIP(p, tube([(0, 0.12, -0.12), (0, 0.22, -0.12)], 0.16, 7), "gold")
    for x, z in ((-0.06, -0.08), (0.06, -0.10), (0.0, -0.18)):
        HIP(p, tube([(x, 0.18, z), (x, 0.44, z)], 0.018, 4), "leather")
        HIP(p, box(x, 0.42, z, 0.09, 0.16, 0.02, 0.006), "gem")


# ── the face ──────────────────────────────────────────────────────────────────
from p_head import face  # noqa: E402

FU = [-0.75, -0.6, -0.45, -0.3, -0.15, 0, 0.15, 0.3, 0.45, 0.6, 0.75]


@j_("domino", "head", ao=False)
def _(p):
    q = [(-0.80, 0.14), (-0.40, 0.22), (0.0, 0.13), (0.40, 0.22), (0.80, 0.14), (0.72, -0.08), (0.40, -0.17), (0.12, -0.09), (0.0, -0.02), (-0.12, -0.09), (-0.40, -0.17), (-0.72, -0.08)]
    p.add(sheet(q, face, t=0.035, b=0.014, cu=FU, off=0.03), "main", flat=0.9)
    p.add(border(q, face, w=0.03, t=0.016, b=0.005, off=0.063, cu=FU), "gold")
    for s in (-1, 1):
        p.add(sheet([(s * 0.13, 0.04), (s * 0.24, 0.12), (s * 0.40, 0.07), (s * 0.30, -0.05), (s * 0.18, -0.05)], face, t=0.012, off=0.068, cu=FU), "gem")


@j_("goggles", "head", ao=False)
def _(p):
    for s in (-1, 1):
        o = [(s * 0.23 + 0.19 * math.cos(t), 0.03 + 0.17 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 10, endpoint=False)]
        p.add(border(o, face, w=0.05, t=0.12, b=0.02, off=0.03, cu=FU), "main")
        p.add(sheet(inset(ccw(o), 0.045), face, t=0.05, b=0.02, off=0.06, puff=0.02, cu=FU), "gem", flat=0.95)
    p.add(sheet([(-0.07, 0.07), (0.07, 0.07), (0.07, 0.0), (-0.07, 0.0)], face, t=0.07, b=0.02, off=0.03), "main")
    for s in (-1, 1):
        p.add(sheet([(s * 0.42, 0.10), (s * 1.2, 0.12), (s * 1.2, -0.02), (s * 0.42, -0.04)], face, t=0.03, b=0.01, off=0.03, cu=[c * s for c in (0.6, 0.8, 1.0)]), "leather")


@j_("visor", "head", ao=False)
def _(p):
    q = [(-0.95, 0.14), (0.95, 0.14), (0.90, -0.02), (0.55, -0.12), (0.10, -0.09), (0.0, -0.03), (-0.10, -0.09), (-0.55, -0.12), (-0.90, -0.02)]
    p.add(sheet(q, face, t=0.05, b=0.018, off=0.035, cu=FU + [-0.9, 0.9]), "gem", flat=0.9)
    p.add(line([(-0.95, 0.15), (0.95, 0.15)], face, w=0.035, t=0.075, off=0.03, step=0.16), "main")
    for s in (-1, 1):
        p.add(sheet([(s * 0.86, 0.18), (s * 1.10, 0.18), (s * 1.06, -0.08), (s * 0.90, -0.08)], face, t=0.08, b=0.025, off=0.03), "main")


# ── afloat behind the shoulders ───────────────────────────────────────────────
@j_("f_crystal")
def _(p):
    for x, y, h, t in ((0.95, 1.30, 0.34, -12), (1.20, 0.92, 0.22, -30), (0.72, 1.62, 0.20, 8)):
        p.add(shard((x, y, 0.95), h * 0.42, h, h * 0.36, t), "gem", flat=0.92)
    p.add(hoop((0.95, 1.30, 0.95), 0.24, (0.2, 1, 0.1), 0.022, 12, 4), "gold")


@j_("f_orbs")
def _(p):
    for x, y, r in ((-0.98, 1.30, 0.19), (0.98, 1.30, 0.19), (0.0, 1.85, 0.15)):
        p.add(tube([(x, y - r, 0.92), (x, y - r * 0.6, 0.92), (x, y, 0.92), (x, y + r * 0.6, 0.92), (x, y + r, 0.92)], r, 8, radii=[0.15, 0.82, 1, 0.82, 0.15]), "gem", flat=0.92)
        p.add(hoop((x, y, 0.92), r * 1.45, (0.3, 1, 0.2), 0.02, 12, 4), "gold")


@j_("f_rune")
def _(p):
    """a floating rune stone by the right shoulder: a solid six-sided slab, a gold rim, a lit mark"""
    c = V(1.12, 1.42, 0.80)
    hexa = [(0.34 * math.sin(math.pi * k / 3), 0.40 * math.cos(math.pi * k / 3)) for k in range(6)]
    for s in (1, -1):
        S = plane(tuple(c), (-s, 0, 0), (0, 1, 0))
        p.add(sheet(hexa, S, t=0.07, b=0.03), "main", flat=0.62)
        p.add(border(hexa, S, w=0.07, t=0.035, b=0.012, off=0.065), "gold")
        p.add(sheet(at(star4(0.15, 0.22, 0.26), 0, 0), S, t=0.03, b=0.012, off=0.068), "gem")
    for k in (-1, 1):
        p.add(shard(c + V(0, k * 0.58, 0), 0.045, 0.08, 0.045), "gem")


@j_("f_blades")
def _(p):
    for s in (-1, 1):
        for a, L in ((28, 0.95), (62, 0.75)):
            d = V(s * math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
            c = V(s * 0.30, 0.75, 0.92) + d * 0.35
            p.add(lock([c, c + d * L * 0.5, c + d * L], 0.17, 0.045, out=(0, 0, 1), root=0.8, peak=0.4, point=0.5), "gem", flat=0.95)
            p.add(gem((0, 0, 0), 0.07, 0.07, 0.05, 6).move(*c), "gold")


@j_("f_feather")
def _(p):
    for s in (-1, 1):
        for i, (a, L) in enumerate(((34, 0.85), (58, 1.0), (84, 0.85))):
            d = unit(V(s * math.sin(math.radians(a)), math.cos(math.radians(a)), 0.15))
            c = V(s * 0.34, 0.72 - 0.12 * i, 0.86)
            p.add(lock([c, c + d * L * 0.35 + V(0, 0.05, 0), c + d * L * 0.7 + V(0, 0.03, 0), c + d * L], 0.22, 0.03, out=(0, 0, 1), root=0.3, peak=0.5, point=0.9), "main", flat=0.93)
            p.add(tube([c, c + d * L * 0.9], 0.016, 4), "gem")


@j_("f_orb")
def _(p):
    x, y, r = 1.0, 1.35, 0.28
    p.add(tube([(x, y - r, 0.92), (x, y - r * 0.6, 0.92), (x, y, 0.92), (x, y + r * 0.6, 0.92), (x, y + r, 0.92)], r, 8, radii=[0.15, 0.82, 1, 0.82, 0.15]), "gem", flat=0.9)
    p.add(hoop((x, y, 0.92), r * 1.40, (0.4, 1, 0.2), 0.026, 14, 4), "gold")
    p.add(hoop((x, y, 0.92), r * 1.62, (-0.5, 1, 0.5), 0.02, 14, 4), "main")

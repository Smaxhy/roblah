"""THE MONARCHS' FORMS, one to eight (mk_fam_forms.py has the body, the parts and the six classes; nine to eighteen are in
mk_fam_forms3.py). Each is known by its outline alone. rank 1 = S+, 2 = SS+, 3 = SSS+: each step puts more of it on."""
from mk_core import *  # noqa: F401,F403
from mk_core import A
from mk_kinds import design
from mk_fam_forms import *  # noqa: F401,F403
from mk_fam_forms import sn, cs, two


def zig(slot, at, d, L, w, face=(0, 0, 1), t=0.05, edge=None):
    """a bolt: three kinked lengths of one plate"""
    v = unit(d)
    f = unit(A(face) - v * float(A(face) @ v))
    h = w / 2
    o = [(-h * 0.5, 0), (h, 0), (h * 0.5, L * 0.36), (h * 1.6, L * 0.34), (h * 0.7, L * 0.68), (h * 1.5, L * 0.66), (0, L), (-h * 0.2, L * 0.72), (-h, L * 0.74), (-h * 0.5, L * 0.42), (-h * 1.4, L * 0.44)]
    return plate(slot, o, at=at, u=np.cross(v, f), v=v, t=t, edge=edge, edge_w=min(0.07, w * 0.16))


def chain(slot, pts, n, r=0.15):
    """links along a line, each turned to the last"""
    P = resample([A(p) for p in pts], n + 1)
    g = G()
    for i in range(n):
        d = unit(P[i + 1] - P[i])
        side = unit(np.cross(d, (0, 1, 0.01)))
        g = g + ring(slot, (P[i] + P[i + 1]) / 2, r, r * 0.30, n=8, axis=side if i % 2 else unit(np.cross(d, side)), m=4)
    return g


def legs(m, **o):
    m.pair("Leg", greave(**o))


@design("form_edges")
def _(k):
    # (wings made of swords, a crown of them, one along each forearm; at the last step they hang in a wheel)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.2, 1.25), steel=(196, 208, 228), steel2=(120, 134, 168))
    breast(m, core=0.22)
    m.pair("Arm", pauldron(r=0.86, n=3, high=0.50, tilt=22, k=2.2) + join([blade("steel", (1.62 + 0.16 * i, 4.22 - 0.18 * i, 0), (0.62 + 0.2 * i, 1, 0.1), 1.05 - 0.14 * i, 0.30, edge="trim", face=(0, 0, 1)) for i in range(3)]) + gauntlet(flare=0.78))
    m.pair("Arm", blade("steel", (2.22, 2.2, -0.05), (0.10, 1.0, 0.42), 2.3, 0.42, edge="glow", ridge="steel2", face=(1, 0, 0)))
    legs(m, knee="spike")
    two(m, "Body", skirt("steel2", n=3, L=0.86))
    m.pair("Wing", fan("steel", (0.36, 3.66, 0.68), 8, 14, 136, 2.5, 4.1, 0.46, "sword", edge="trim", ridge="glow", sweep=0.34, peak=0.36, out=0.30))
    m.pair("Wing", fan("steel2", (0.40, 3.62, 0.90), 6, 34, 124, 1.5, 2.1, 0.36, "sword", edge="steel", sweep=0.30, peak=0.4, out=0.25), rank=2)
    m.pair("Tail", join([blade("steel2", (0.30 + 0.32 * i, 2.62, 0.62), (0.12 * i, -1, 0.34), 2.0 - 0.3 * i, 0.38, edge="trim") for i in range(3)]))
    m.add("Head", crown("steel", n=9, h=0.86, r=0.63, style="point", tall=0.5))
    for i in range(10):
        a = 36 * i + 18
        d = A((sn(a), cs(a), 0))
        m.add("Halo", blade("steel", A((0, 4.2, 1.25)) + d * 2.0, d, 1.7 if i % 2 else 1.3, 0.34, edge="glow", ridge="trim"), rank=3)
    m.add("Halo", ring("glow", (0, 4.2, 1.25), 1.86, 0.045, n=36, axis=(0, 0, 1), w=0.07), rank=3)
    return m


@design("form_anvil")
def _(k):
    # (two anvils for shoulders, a furnace in the chest, a chain over it, stacks on the back)
    m = suit(k, iron=(74, 72, 80), iron2=(48, 46, 54), hot=(255, 170, 80))
    breast(m, plate_="iron", core=0.36, kind="orb", low=2.2)
    m.add("Body", join([block("iron2", (x, 3.36, -0.98), (0.07, 0.62, 0.07), 0.01) for x in (-0.18, 0, 0.18)]))
    g = block("iron", (1.72, 4.42, 0), (1.70, 0.52, 1.36), 0.08) + block("iron2", (1.70, 4.02, 0), (1.10, 0.50, 0.96), 0.12) + block("iron", (1.70, 3.72, 0), (1.44, 0.24, 1.24), 0.06)
    g = g + horn("iron", [(2.5, 4.46, 0), (2.95, 4.50, 0), (3.36, 4.62, 0)], 0.36, 0.06, n=8, flat=0.62) + line("glow", (1.10, 4.70, -0.40), (2.40, 4.70, -0.40), r=0.05) + line("glow", (1.10, 4.70, 0.40), (2.40, 4.70, 0.40), r=0.05)
    m.pair("Arm", g + gauntlet("iron", fat=0.18, flare=1.02, top=3.04, lines=3) + block("trim", (1.5, 2.12, 0), (1.52, 0.30, 1.52), 0.08))
    legs(m, plate_="iron", knee="round", fat=0.12)
    m.pair("Leg", block("iron2", (0.53, 1.30, -0.86), (0.72, 0.62, 0.30), 0.08) + line("glow", (0.30, 1.30, -1.04), (0.76, 1.30, -1.04), r=0.04))
    two(m, "Body", skirt("iron2", n=3, L=0.9, w=0.6))
    m.add("Body", chain("trim", [(0.98, 3.98, -0.66), (0.5, 3.1, -1.0), (-0.3, 2.6, -0.96), (-1.0, 2.36, -0.66)], 11, 0.17))
    for x, h, r in ((0.52, 5.9, 0.26), (-0.52, 5.4, 0.26)):
        m.add("Back", lathe("iron", [(0, r + 0.08), (0.3, r), (h - 3.3, r), (h - 3.2, r + 0.09), (h - 3.0, r + 0.09), (h - 3.0, r - 0.06)], n=9, at=(x, 3.0, 0.98)) + lathe("glow", [(0, r - 0.05), (0.03, r - 0.05)], n=9, at=(x, h - 0.02, 0.98)), rank=2)
    m.add("Head", shell("iron", 0, 0.04, [(4.92, 0.76, 0.76), (5.16, 0.80, 0.80), (5.28, 0.76, 0.76)], sq=0.4, lip=0.1) + block("trim", (0, 5.12, -0.80), (0.34, 0.34, 0.12), 0.04) + gem("glow", (0, 5.12, -0.90), 0.16, 0.22))
    m.add("Head", both(spike("iron", (0.58, 5.24, 0), (0.92, 6.0, -0.06), 0.18, n=4)) + spike("iron", (0, 5.26, -0.4), (0, 6.2, -0.36), 0.20, n=4), rank=3)
    m.pair("Arm", join([spike("hot", (1.3 + 0.5 * i, 4.66, 0), (1.34 + 0.56 * i, 5.25 - 0.12 * i, 0), 0.15, n=5) for i in range(3)]), rank=3)
    return m


@design("form_wilds")
def _(k):
    # (a beast's skull over the brow, a mane down the back, claws; a stag's horns at the last step)
    m = suit(k, tails=True, fur=(120, 78, 46), fur2=(84, 52, 32), bone=(236, 226, 200), claw=(248, 240, 218))
    breast(m, plate_="fur2", core=0.2, lines=False)
    m.add("Body", ruff("fur", (0, 3.96, 0.06), 0.96, 0.72, (0, 1, 0), 22, 0.95, 0.44, spread=1.1, axis=(0, 1, 0), droop=0.55, seed=3, rows=2))
    m.add("Back", join([tuft("fur" if i % 2 else "fur2", (0, 4.0 - 0.32 * i, 0.62), (0, 0.55, 1), 1.15 - 0.08 * i, 0.74, droop=0.5) for i in range(5)]))
    m.add("Body", join([horn("bone", [(s * 0.30, 3.30 - 0.32 * i, -0.80), (s * 0.72, 3.36 - 0.32 * i, -0.86), (s * 1.02, 3.20 - 0.32 * i, -0.56)], 0.09, 0.03, n=5) for i in range(3) for s in (-1, 1)]))
    claws = join([horn("claw", [(1.5 + 0.02 + 0.44 * (i - 1), 2.0, -0.52), (1.5 + 0.48 * (i - 1), 1.62, -0.86), (1.5 + 0.44 * (i - 1), 1.16, -0.98)], 0.13, 0.015, n=5, tip="glow") for i in range(3)])
    m.pair("Arm", ruff("fur", (1.62, 3.98, 0), 0.62, 0.52, (0.5, 0.8, 0), 14, 0.9, 0.42, spread=1.0, axis=(0.3, 1, 0), droop=0.6, seed=5, rows=2) + gauntlet("fur2", "bone", flare=0.80) + claws)
    m.pair("Arm", horn("bone", [(1.7, 4.2, -0.1), (2.3, 4.7, -0.1), (2.5, 5.3, -0.36)], 0.2, 0.02, n=6, rings=0.12) + horn("bone", [(1.9, 4.0, 0.2), (2.6, 4.2, 0.2), (2.95, 4.66, 0.0)], 0.16, 0.02, n=6, rings=0.12), rank=2)
    legs(m, plate_="fur2", trim="bone", knee="spike")
    m.pair("Leg", ruff("fur", (0.53, 1.26, 0), 0.56, 0.60, (0, 1, 0), 12, 0.5, 0.36, spread=0.9, axis=(0, 1, 0), droop=0.9, seed=7))
    m.pair("Tail", tail("fur", 0.0, 0.95, 1.9, rag=0.5, flare=0.30, seed=4, rows=4))
    # the skull: brow, sockets, a row of fangs over the eyes
    h = plate("bone", [(-0.66, 5.02), (-0.40, 4.90), (0, 5.00), (0.40, 4.90), (0.66, 5.02), (0.60, 5.44), (0.26, 5.66), (-0.26, 5.66), (-0.60, 5.44)], at=(0, 0, -0.66), u=(-1, 0, 0), t=0.10, crown=0.16, bend=22)
    h = h + both(blob("dark", (0.30, 5.26, -0.86), (0.13, 0.10, 0.06), seg=(5, 8)) + blob("glow", (0.30, 5.26, -0.91), (0.06, 0.05, 0.03), seg=(4, 6)))
    h = h + join([spike("claw", (x, 4.98, -0.80), (x * 1.04, 4.72, -0.84), 0.07, n=4) for x in (-0.5, -0.3, 0.3, 0.5)]) + tuft("fur", (0, 5.5, 0.1), (0, 0.7, 1), 1.3, 0.9, droop=0.5) + both(tuft("fur2", (0.42, 5.4, 0.2), (0.4, 0.5, 1), 1.1, 0.6, droop=0.5))
    m.add("Head", h + both(horn("bone", [(0.50, 5.44, -0.3), (0.96, 5.80, -0.24), (1.06, 6.36, -0.50)], 0.17, 0.02, n=6, rings=0.14, tip="glow")))
    m.add("Head", both(horn("bone", [(0.98, 5.86, -0.26), (1.60, 6.24, -0.08), (1.86, 6.98, -0.2)], 0.14, 0.02, n=6, tip="glow") + horn("bone", [(1.52, 6.20, -0.1), (2.08, 6.24, 0.0), (2.44, 6.62, -0.1)], 0.10, 0.02, n=5, tip="glow")), rank=3)
    return m


@design("form_codex")
def _(k):
    # (an open book for wings, its pages turning; a wheel of runes; long robes)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.9, 1.35), page=(244, 236, 214), page2=(214, 200, 168), ink=(96, 72, 168))
    breast(m, kind="orb", core=0.26)
    m.pair("Arm", pauldron(r=0.82, n=2, high=0.46, k=2.2) + gauntlet(flare=0.98, top=3.10) + plate("page", [(-0.50, 0), (0.50, 0), (0.50, 0.72), (-0.50, 0.72)], at=(2.18, 4.10, 0), u=(0, 0, 1), v=unit((0.35, 1, 0)), t=0.04, edge="trim", edge_w=0.07) + gem("glow", (2.30, 4.46, 0), 0.24, 0.34, 0.1, R=rotm("y", 90)))
    legs(m, knee="round")
    two(m, "Body", skirt("cloth", n=2, L=1.15, w=0.62))
    m.add("Body", collar("plate", h=1.15, n=7, lean=22))
    # (a leaf = a page with writing on it)
    def leaf(a, L, w, dz, slot):
        d = A((sn(a), cs(a), 0.24))
        at = A((0.42, 3.70, 0.70 + dz)) + d * 0.35
        g = blade(slot, at, d, L, w, "page", edge="trim", t=0.03)
        f = unit(A((0, 0, 1)) - unit(d) * float(A((0, 0, 1)) @ unit(d)))
        sd = np.cross(unit(d), f)
        for q in range(4):
            o = at + unit(d) * L * (0.26 + 0.17 * q)
            for s in (-1, 1):
                g = g + line("glow" if q % 2 else "ink", *(o + sd * w * x + f * 0.06 * s for x in (-0.30, 0.30 - 0.12 * (q % 3))), r=0.026)
        return g
    m.pair("Wing", join([leaf(24 + 19 * i, 3.1 - 0.16 * i, 0.98, 0.05 * i, "page" if i % 2 == 0 else "page2") for i in range(5)]))
    m.pair("Wing", join([leaf(118 + 18 * i, 1.9 - 0.2 * i, 0.8, 0.1 + 0.05 * i, "page2" if i % 2 == 0 else "page") for i in range(3)]), rank=2)
    m.pair("Tail", tail("cloth", 0.02, 1.0, 2.4, rag=0.14, trim="trim", flare=0.22, seed=2, rows=4))
    m.add("Halo", ring("trim", (0, 4.9, 1.35), 1.20, 0.06, n=30, axis=(0, 0, 1), w=0.12) + ring("glow", (0, 4.9, 1.35), 1.44, 0.04, n=30, axis=(0, 0, 1), w=0.06))
    for i in range(8):
        a = 45 * i
        d = A((sn(a), cs(a), 0))
        m.add("Halo", gem("glow", A((0, 4.9, 1.35)) + d * 1.72, 0.26, 0.42, 0.12, n=4 if i % 2 else 6), rank=1)
    m.add("Halo", ring("trim", (0, 4.9, 1.35), 2.04, 0.05, n=36, axis=(0, 0, 1), w=0.09) + join([blade("page", A((0, 4.9, 1.35)) + A((sn(60 * i), cs(60 * i), 0)) * 2.12, (sn(60 * i), cs(60 * i), 0), 0.72, 0.52, "page", edge="glow", t=0.03) for i in range(6)]), rank=3)
    m.add("Head", crown("trim", n=6, style="gem", h=0.62, back=False))
    return m


@design("form_storm")
def _(k):
    # (wings of forked lightning, a broken ring of cloud iron, a storm coat blown sideways)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.5, 1.2), bolt=(214, 226, 255), cloud=(92, 104, 158))
    breast(m, core=0.22)
    m.pair("Arm", pauldron(r=0.84, n=3, high=0.52, tilt=26) + zig("bolt", (1.9, 4.2, 0), (0.75, 1, 0), 1.7, 0.30, edge="glow") + zig("bolt", (2.05, 3.96, 0.1), (1, 0.35, 0.1), 1.2, 0.24, edge="glow") + gauntlet(flare=0.86, lines=3))
    legs(m, knee="point")
    m.pair("Leg", zig("bolt", (0.98, 0.5, 0.2), (0.35, 1, 0.5), 1.2, 0.22, face=(1, 0, 0)))
    two(m, "Body", skirt("plate", n=3, L=0.8))
    W = G()
    for i, (a, L) in enumerate(((22, 3.4), (46, 4.2), (72, 3.8), (100, 3.0), (128, 2.4))):
        d = A((sn(a), cs(a), 0.32))
        W = W + zig("bolt" if i % 2 == 0 else "glow", A((0.40, 3.66, 0.70 + 0.05 * i)) + d * 0.2, d, L, 0.40, edge="cloud" if i % 2 == 0 else None)
    m.pair("Wing", W)
    m.pair("Wing", join([zig("cloud", (0.5, 3.6, 1.0), (sn(a), cs(a), 0.5), 2.1, 0.34, edge="glow") for a in (34, 64, 96)]), rank=2)
    m.pair("Tail", tail("cloth", 0.0, 0.9, 2.3, rag=0.45, trim="trim", flare=0.42, seed=11, rows=4))
    for a0, r, sl in ((20, 1.5, "trim"), (140, 1.5, "trim"), (260, 1.5, "trim")):
        m.add("Halo", ring(sl, (0, 4.5, 1.2), r, 0.09, n=10, axis=(0, 0, 1), w=0.20, arc=(a0, a0 + 86)))
    for i in range(3):
        a = 120 * i + 60
        d = A((sn(a), cs(a), 0))
        m.add("Halo", zig("glow", A((0, 4.5, 1.2)) + d * 1.5, d, 1.7, 0.34), rank=2)
    m.add("Halo", ring("cloud", (0, 4.5, 1.2), 2.3, 0.05, n=34, axis=(0, 0, 1), w=0.10) + join([gem("bolt", A((sn(40 * i) * 2.3, 4.5 + cs(40 * i) * 2.3, 1.2)), 0.2, 0.44) for i in range(9)]), rank=3)
    m.add("Head", crown("trim", n=5, h=0.5, style="point", back=False) + both(zig("bolt", (0.60, 5.2, 0), (0.55, 1, 0.15), 1.5, 0.28, edge="glow")))
    return m


@design("form_furnace")
def _(k):
    # (a walking stove: grates in the chest and shoulders, fire for wings and hair)
    m = suit(k, wings=True, iron=(58, 48, 50), fire=(255, 122, 40), fire2=(255, 196, 92))
    breast(m, plate_="iron", core=0.40, kind="orb", low=2.24, lines=False)
    m.add("Body", ring("trim", (0, 3.36, -0.90), 0.52, 0.07, n=14, axis=(0, 0, 1), w=0.16) + join([block("iron", (0, 3.12 + 0.24 * i, -1.04), (0.92, 0.08, 0.08), 0.02) for i in range(3)]))
    def vent(x):
        g = pauldron("iron", r=0.98, n=2, high=0.80, deep=0.92, tilt=8, k=3.2, x=1.64)
        for i in range(3):
            g = g + block("fire2", (1.72 + 0.03 * i, 4.06 + 0.17 * i, -0.86 + 0.06 * i), (0.86 - 0.14 * i, 0.08, 0.12), 0.02)
        return g + join([blade("fire" if i % 2 else "fire2", (1.40 + 0.26 * i, 4.44, 0.0), (0.2 * i - 0.1, 1, 0.22), 1.05 + 0.2 * (i % 2), 0.42, "flame", face=(0, 0, 1)) for i in range(3)])
    m.pair("Arm", vent(1) + gauntlet("iron", fat=0.14, flare=0.98, lines=4) + join([line("glow", (1.5 + 0.8 * sn(a), 3.02, 0.76 * cs(a)), (1.5 + 0.62 * sn(a), 2.3, 0.62 * cs(a)), r=0.03) for a in (150, 180, 210)]))
    legs(m, plate_="iron", knee="round", fat=0.10)
    m.pair("Leg", join([blade("fire", (0.53 + 0.3 * i, 0.12, 0.5), (0.3 * i, 1, 0.8), 0.8, 0.3, "flame") for i in (-1, 0, 1)]))
    two(m, "Body", skirt("iron", n=3, L=0.8, w=0.6))
    m.pair("Wing", fan("fire", (0.40, 3.6, 0.74), 7, 10, 130, 2.3, 3.7, 0.74, "flame", sweep=0.36, peak=0.3, alt="fire2", ridge="fire2"))
    m.pair("Wing", fan("fire2", (0.36, 3.6, 0.96), 5, 26, 112, 1.3, 1.9, 0.5, "flame", sweep=0.4, peak=0.35, alt="fire"), rank=2)
    m.add("Head", crown("iron", "fire", n=9, h=1.05, style="flame", tall=0.35))
    m.add("Head", crown("iron", "fire2", n=7, h=1.7, r=0.46, y=5.6, style="flame", tall=0.2), rank=3)
    m.add("Back", lathe("iron", [(0, 0.40), (0.2, 0.52), (1.5, 0.52), (1.8, 0.36)], n=10, at=(0, 2.5, 1.02)) + join([ring("trim", (0, y, 1.02), 0.54, 0.05, n=12, w=0.10) for y in (2.8, 3.4, 4.0)]) + block("glow", (0, 3.1, 1.54), (0.46, 0.36, 0.06), 0.02), rank=1)
    return m


@design("form_veil")
def _(k):
    # (a hood with nobody in it but two lights, torn cloaks that never settle, a thin moon behind)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.9, 1.3), veil=(62, 54, 88), veil2=(104, 92, 146), moon=(224, 214, 255))
    breast(m, core=0.18, lines=False)
    m.pair("Arm", tail("veil", 0.98, 2.16, 2.3, y=4.06, z=-0.46, rag=0.5, flare=0.18, seed=3, rows=4) + tail("veil2", 0.98, 2.2, 2.0, y=4.10, z=0.50, rag=0.5, flare=0.30, seed=7, rows=4) + blob("veil", (1.52, 4.00, 0), (0.78, 0.34, 0.72), seg=(5, 11), k=2.4) + gauntlet("deep", flare=0.70))
    m.pair("Arm", join([limb("moon", [(1.5 + 0.3 * i, 2.0, -0.4), (1.5 + 0.34 * i, 1.6, -0.66), (1.5 + 0.30 * i, 1.16, -0.72)], [0.08, 0.02], n=4, box=0.1) for i in (-1, 0, 1)]))
    legs(m, plate_="deep", knee="point")
    m.pair("Wing", fan("veil", (0.30, 3.9, 0.70), 6, 50, 158, 2.9, 3.9, 0.92, "flame", sweep=0.42, peak=0.4, alt="veil2"))
    m.pair("Wing", fan("veil2", (0.34, 3.8, 1.0), 4, 24, 84, 2.2, 3.0, 0.7, "flame", sweep=0.5, peak=0.5, ridge="glow"), rank=2)
    m.pair("Tail", tail("veil", 0.0, 1.02, 2.5, rag=0.6, flare=0.36, seed=5, rows=5))
    h = shell("veil", 0, 0.10, [(3.92, 1.02, 0.84), (4.30, 0.86, 0.82), (4.80, 0.80, 0.80), (5.24, 0.72, 0.72)], sq=0.3, lip=0.1)
    # (the hood is open in front: a shell with a wedge out would show through, so a dark face plate and a brow)
    h = blob("veil", (0, 4.86, 0.16), (0.88, 0.86, 0.84), seg=(8, 14), k=2.2) + horn("veil", [(0, 5.5, 0.1), (0, 5.95, 0.45), (0, 5.95, 1.0)], 0.46, 0.05, n=8)
    h = h + plate("dark", [(-0.44, 4.22), (0.44, 4.22), (0.54, 4.76), (0.32, 5.22), (0, 5.36), (-0.32, 5.22), (-0.54, 4.76)], at=(0, 0, -0.70), u=(-1, 0, 0), t=0.03, edge="veil2", edge_w=0.10, crown=0.02)
    h = h + both(plate("glow", [(0.10, 4.70), (0.36, 4.80), (0.34, 4.88), (0.12, 4.80)], at=(0, 0, -0.80), u=(-1, 0, 0), t=0.03))
    m.add("Head", h)
    m.add("Head", both(horn("moon", [(0.62, 5.2, 0), (1.05, 5.7, 0.06), (1.0, 6.4, -0.1)], 0.12, 0.02, n=6, tip="glow")), rank=2)
    # (the moon: a sickle, open at the top right)
    n = 26
    P, R = [], []
    for i in range(n + 1):
        t = i / n
        a = 62 + 276 * t
        P.append((sn(a) * 1.75, 4.9 + cs(a) * 1.75, 1.3))
        R.append(0.03 + 0.30 * sin(pi * t) ** 0.8)
    m.add("Halo", limb("moon", P, R, n=6, sq=0.5, ref=(0, 0, 1), cap=(0.1, 0.1), box=0.3), rank=1)
    m.add("Halo", join([gem("glow", (0.55 + 0.42 * i, 5.75 - 0.5 * i, 1.3), 0.16, 0.34) for i in range(3)]), rank=3)
    return m


@design("form_venoms")
def _(k):
    # (four serpents rise from the back; scales, a cobra's hood behind the head)
    m = suit(k, wings=True, tails=True, scale=(70, 104, 50), scale2=(108, 146, 66), belly=(206, 204, 138), fang=(250, 246, 226))
    breast(m, plate_="scale", core=0.2, kind="orb")
    m.pair("Arm", join([pauldron("scale", r=0.80, n=4, high=0.50, tilt=22, drop=0.22, k=2.2)]) + gauntlet("scale", flare=0.82) + limb("scale2", [(2.16, 2.2, -0.3), (2.3, 2.6, 0.5), (1.6, 2.8, 0.86), (0.86, 2.96, 0.3)], [0.10, 0.12, 0.10, 0.05], n=6, box=0.2))
    m.pair("Arm", join([spike("fang", (1.5 + 0.34 * i, 2.02, -0.55), (1.5 + 0.3 * i, 1.32, -0.86), 0.09, n=5) for i in (-1, 1)]))
    legs(m, plate_="scale", knee="point")
    two(m, "Body", skirt("scale2", n=3, L=0.8))

    def snake(pts, r, big=1.0):
        P = [A(p) for p in pts]
        g = limb("scale", P, [r * 1.1, r * 1.15, r, r * 0.86, r * 0.8], n=8, sq=0.2, box=0.4)
        g = g + limb("belly", [p + A((0, -0.02, -r * 0.42)) for p in P], [r * 0.7, r * 0.75, r * 0.66, r * 0.56, r * 0.5], n=6, box=0)
        at, d = P[-1], unit(P[-1] - P[-2])
        d = unit(d + A((0, -0.5, -1.1)))
        R = basis(d)  # y along the head
        head = blob("scale", (0, 0.24, 0), (0.30, 0.42, 0.20), seg=(5, 9), k=2.3) + blob("scale2", (0, 0.10, 0.10), (0.34, 0.26, 0.12), seg=(4, 9), k=2.2)
        head = head + join([spike("fang", (s * 0.12, 0.52, -0.08), (s * 0.12, 0.50, -0.34), 0.05, n=4) + blob("glow", (s * 0.20, 0.30, 0.14), (0.07, 0.07, 0.05), seg=(4, 6)) for s in (-1, 1)])
        return g + head.scale(big).turn(R).move(at)
    m.pair("Wing", snake([(0.34, 3.4, 0.62), (0.9, 3.5, 1.4), (1.7, 4.4, 1.5), (1.9, 5.4, 1.0), (1.7, 5.9, 0.4)], 0.22, 1.25))
    m.pair("Wing", snake([(0.34, 3.0, 0.62), (1.2, 2.7, 1.3), (2.3, 3.2, 1.4), (2.9, 4.1, 0.9), (2.8, 4.6, 0.3)], 0.19, 1.05), rank=2)
    m.pair("Tail", tail("cloth", 0.02, 0.9, 2.0, rag=0.4, trim="trim", flare=0.26, seed=12, rows=4))
    o = [(0, 3.9), (0.70, 4.2), (1.22, 5.0), (1.10, 5.8), (0.56, 6.24), (0, 6.36), (-0.56, 6.24), (-1.10, 5.8), (-1.22, 5.0), (-0.70, 4.2)]
    m.add("Back", plate("scale", o, at=(0, 0, 0.92), t=0.06, edge="scale2", edge_w=0.14, crown=-0.12) + both(ring("glow", (0.55, 5.3, 0.80), 0.22, 0.05, n=10, axis=(0, 0, 1)) + blob("glow", (0.55, 5.3, 0.80), (0.09, 0.12, 0.05), seg=(4, 6))), rank=1)
    m.add("Head", crown("trim", n=5, h=0.5, back=False) + both(spike("fang", (0.62, 4.9, -0.3), (0.74, 4.2, -0.62), 0.09, n=5)))
    m.add("Back", snake([(0, 3.6, 0.8), (0, 4.6, 1.5), (0, 5.8, 1.5), (0, 6.6, 0.9), (0, 6.9, 0.3)], 0.27, 1.6), rank=3)
    return m

"""THE MONARCHS' FORMS, nine to eighteen (mk_fam_forms.py has the body, the parts and the six classes)."""
from mk_core import *  # noqa: F401,F403
from mk_core import A
from mk_fam_forms import *  # noqa: F401,F403
from mk_fam_forms import design, sn, cs, two
from mk_fam_forms2 import zig, chain, legs


def disc(c, a, r):
    """a point of a wheel that stands behind the head"""
    return A((c[0] + sn(a) * r, c[1] + cs(a) * r, c[2]))


@design("form_winter")
def _(k):
    # (wings of clear ice, a crown of icicles, a scarf frozen as it blew)
    m = suit(k, wings=True, tails=True, ice=(176, 226, 250), ice2=(118, 186, 230), snow=(246, 251, 255))
    breast(m, core=0.24)
    m.pair("Arm", pauldron(r=0.80, n=2, high=0.44, k=2.2) + crystals("ice", (1.72, 4.12, 0), (0.5, 1, 0), 7, 1.25, 0.40, spread=0.55, seed=4, tip="snow") + gauntlet(flare=0.80) + crystals("ice2", (2.14, 2.7, 0), (1, 0.55, 0.3), 4, 0.8, 0.26, spread=0.4, seed=9, tip="snow"))
    m.pair("Arm", shell("snow", 1.5, 0, [(3.04, 0.86, 0.82), (3.14, 0.92, 0.88), (3.26, 0.82, 0.78)], sq=0.4, lip=0.1))
    legs(m, knee="spike")
    m.pair("Leg", crystals("ice", (0.9, 1.1, 0.2), (0.7, 1, 0.5), 3, 0.7, 0.24, spread=0.3, seed=6))
    m.pair("Wing", fan("ice", (0.38, 3.66, 0.70), 6, 14, 128, 2.4, 4.0, 0.78, "shard", edge="snow", ridge="glow", sweep=0.30, peak=0.32, alt="ice2", t=0.07))
    m.pair("Wing", fan("ice2", (0.36, 3.6, 0.95), 5, 30, 116, 1.3, 2.0, 0.5, "shard", edge="snow", sweep=0.34, peak=0.4, t=0.06), rank=2)
    m.add("Body", shell("snow", 0, 0.02, [(3.80, 0.96, 0.76), (4.04, 0.92, 0.76), (4.24, 0.78, 0.70)], sq=0.3, lip=0.12))
    m.joints["TailR"]["at"], m.joints["TailL"]["at"] = A((0.3, 3.9, 0.7)), A((-0.3, 3.9, 0.7))
    m.add("TailR", limb("snow", [(0.4, 4.0, 0.6), (0.9, 3.9, 1.3), (1.5, 3.5, 1.7), (2.3, 3.4, 1.8), (2.9, 3.0, 2.1)], [0.30, 0.34, 0.30, 0.24, 0.05], n=5, sq=0.3) + join([spike("ice", (x, y, z), (x + 0.05, y - 0.7, z), 0.11, n=5) for x, y, z in ((0.95, 3.7, 1.3), (1.5, 3.3, 1.7), (2.2, 3.25, 1.8))]))
    m.add("TailL", tail("cloth", -0.96, 0.96, 2.2, rag=0.3, trim="snow", flare=0.22, y=2.62, z=0.62, seed=2, rows=4))
    m.add("Head", crown("ice", n=9, h=0.95, style="gem", tall=0.5))
    m.add("Head", join([spike("ice", A((sn(a) * 0.62, 5.6, -cs(a) * 0.62)), A((sn(a) * 0.98, 6.95 - 0.5 * abs(a) / 120, -cs(a) * 0.9)), 0.15, n=5) for a in range(-120, 121, 40)]), rank=3)
    return m


@design("form_mountain")
def _(k):
    # (a hill that got up: one shoulder a cliff with crystals in it, the other a boulder)
    m = suit(k, rockA=(128, 112, 94), rockB=(98, 86, 74), moss=(96, 122, 66), amber=(255, 190, 96))
    breast(m, plate_="rockB", core=0.32, kind="orb", low=2.16)
    m.add("Body", rock("rockA", (0.62, 3.0, -0.78), (0.36, 0.40, 0.22), seed=2) + rock("rockA", (-0.66, 3.02, -0.76), (0.34, 0.36, 0.22), seed=5) + rock("rockA", (0, 2.5, -0.78), (0.44, 0.30, 0.20), seed=7))
    big = rock("rockA", (1.78, 4.28, 0.02), (1.20, 0.86, 1.02), seed=3, jag=0.18) + rock("rockB", (2.38, 4.92, 0.12), (0.62, 0.80, 0.60), seed=8, jag=0.2) + rock("rockA", (1.40, 5.04, 0.22), (0.50, 0.66, 0.50), seed=11, jag=0.2)
    big = big + blob("moss", (1.70, 5.02, 0.1), (0.70, 0.20, 0.62), seg=(4, 9), k=2.6, jag=0.16) + crystals("amber", (2.1, 5.0, -0.3), (0.55, 1, -0.2), 7, 1.55, 0.36, spread=0.6, seed=6, tip="glow")
    m.add("ArmR", big)
    m.add("ArmL", rock("rockB", (-1.72, 4.10, 0), (0.98, 0.66, 0.86), seed=14, jag=0.14) + blob("moss", (-1.70, 4.62, 0.06), (0.66, 0.16, 0.56), seg=(4, 9), k=2.6, jag=0.16))
    fist = shell("rockB", 1.5, 0, [(1.92, 0.66, 0.66), (2.2, 0.80, 0.80), (2.7, 0.78, 0.78), (3.0, 0.92, 0.88)], sq=0.55, n=9) + rock("rockA", (1.5, 2.16, -0.70), (0.62, 0.34, 0.26), seed=4) + rock("rockA", (2.24, 2.5, 0), (0.26, 0.48, 0.56), seed=9)
    m.pair("Arm", fist + line("glow", (2.46, 2.2, -0.2), (2.50, 2.8, 0.1), r=0.05) + line("glow", (1.2, 2.94, -0.86), (1.6, 2.3, -0.88), r=0.045))
    m.pair("Leg", shell("rockB", 0.53, 0, [(0.02, 0.58, 0.72), (0.3, 0.60, 0.70), (0.9, 0.55, 0.62), (1.35, 0.60, 0.72)], sq=0.55, n=9) + rock("rockA", (0.53, 1.30, -0.66), (0.36, 0.38, 0.24), seed=3) + rock("rockA", (0.53, 0.18, -0.66), (0.46, 0.20, 0.30), seed=6) + line("glow", (0.40, 0.4, -0.72), (0.62, 1.0, -0.72), r=0.04))
    two(m, "Body", join([rock("rockA", (sn(a) * 1.08, 1.98, -cs(a) * 0.72), (0.28, 0.42, 0.18), seed=a) for a in (50, 92, 132)]))
    m.add("Back", rock("rockA", (0, 3.9, 0.92), (0.92, 0.80, 0.46), seed=21, jag=0.18) + crystals("amber", (0, 4.3, 1.0), (0, 1, 0.55), 6, 1.7, 0.36, spread=0.5, seed=12, tip="glow"), rank=2)
    m.add("Head", both(horn("rockB", [(0.56, 5.05, -0.1), (1.02, 5.44, -0.1), (1.12, 6.02, -0.34), (0.92, 6.44, -0.62)], 0.24, 0.05, n=6, rings=0.18)) + rock("rockA", (0, 5.24, -0.42), (0.58, 0.24, 0.34), seed=17) + gem("glow", (0, 5.22, -0.80), 0.2, 0.3))
    m.add("ArmL", crystals("amber", (-1.8, 4.5, 0), (-0.5, 1, 0), 7, 1.5, 0.34, spread=0.6, seed=19, tip="glow"), rank=3)
    m.add("Head", crystals("amber", (0, 5.34, 0.0), (0, 1, 0.1), 7, 1.3, 0.28, spread=0.5, seed=23, tip="glow"), rank=3)
    return m


@design("form_bastion")
def _(k):
    # (white walls with gold on them; four great shields stand in the air behind)
    m = suit(k, wheel=(0, 3.7, 1.5), white=(244, 238, 224), white2=(214, 204, 184), blue=(70, 98, 160))
    breast(m, plate_="white", core=0.28, low=2.24)
    g = pauldron("white", r=1.04, n=4, high=0.72, deep=0.94, tilt=10, drop=0.29, x=1.68, y=3.96, k=3.2)
    g = g + plate("white2", [(-0.72, 0), (0.72, 0), (0.80, 0.95), (0.36, 1.10), (0, 1.45), (-0.36, 1.10), (-0.80, 0.95)], at=(1.30, 4.10, 0), u=(0, 0, 1), v=unit((-0.14, 1, 0)), t=0.09, edge="trim", edge_w=0.12)
    m.pair("Arm", g + gauntlet("white", fat=0.12, flare=1.0, top=3.06, lines=3))
    legs(m, plate_="white", knee="point", fat=0.06)
    two(m, "Body", skirt("white", n=3, L=0.95, w=0.64))
    m.add("Body", tail("blue", -0.42, 0.42, 1.7, y=2.2, z=-0.74, rag=0.0, flare=0.04, trim="trim", seed=1) if False else plate("blue", [(-0.36, 2.2), (0.36, 2.2), (0.34, 0.9), (0, 0.62), (-0.34, 0.9)], at=(0, 0, -0.82), u=(-1, 0, 0), t=0.03, edge="trim", edge_w=0.08))

    def shield(at, tilt, big):
        o = [(-0.62, 1.0), (0, 1.24), (0.62, 1.0), (0.70, 0.1), (0.42, -0.86), (0, -1.40), (-0.42, -0.86), (-0.70, 0.1)]
        s = plate("white", o, t=0.09, edge="trim", edge_w=0.14, crown=0.16, u=(-1, 0, 0)) + plate("blue", [(x * 0.46, y * 0.46) for x, y in o], at=(0, 0, -0.20), t=0.04, edge="trim", edge_w=0.05, u=(-1, 0, 0)) + gem("glow", (0, 0, -0.30), 0.30, 0.44, 0.14)
        s = s + plate("white2", o, at=(0, 0, 0.10), t=0.03) + line("glow", (0, 0.9, 0.2), (0, -1.0, 0.2), r=0.05)
        return s.scale(big).turn(rotm("z", tilt)).move(A(at))
    m.add("Halo", shield((1.95, 5.1, 1.5), -28, 1.25) + shield((-1.95, 5.1, 1.5), 28, 1.25))
    m.add("Halo", shield((2.5, 2.5, 1.5), -66, 1.05) + shield((-2.5, 2.5, 1.5), 66, 1.05), rank=2)
    m.add("Halo", shield((0, 6.7, 1.6), 0, 1.35), rank=3)
    h = shell("white", 0, 0.04, [(4.84, 0.76, 0.76), (5.06, 0.80, 0.80), (5.26, 0.74, 0.74)], sq=0.3, lip=0.1) + shell("trim", 0, 0.04, [(4.78, 0.79, 0.79), (4.88, 0.82, 0.82)], sq=0.3, lip=0.1)
    h = h + both(plate("white", [(0, 4.12), (0.42, 4.26), (0.46, 4.84), (0, 4.90)], at=(0.74, 0, -0.44), u=(0, 0, 1), t=0.05, edge="trim", edge_w=0.05)) + both(blade("trim", (0.74, 5.0, 0.1), (0.35, 1, 0.45), 1.15, 0.46, "feather", face=(1, 0, 0)))
    m.add("Head", h + crown("trim", n=5, h=0.5, y=5.34, r=0.66, back=False))
    return m


@design("form_tide")
def _(k):
    # (two breaking waves for wings, shells on the shoulders, a trident for a crown)
    m = suit(k, wings=True, tails=True, wave=(46, 128, 170), wave2=(96, 190, 216), foam=(240, 252, 255), shellc=(238, 214, 188), coral=(232, 118, 104))
    breast(m, core=0.26, kind="orb")

    def conch(x, y, z, r):
        g = G()
        for i in range(5):
            a = -62 + 31 * i
            g = g + limb("shellc", [(x, y, z), (x + sn(a) * r * 0.62, y + 0.30 * r, z - cs(a) * r * 0.62), (x + sn(a) * r, y - 0.10 * r, z - cs(a) * r)], [0.10, 0.24, 0.12], n=5, box=0.3)
        return g
    dome = pauldron("wave", r=0.82, n=3, high=0.54, tilt=18, k=2.2)
    ribs = join([limb("shellc", [(1.10, 4.30, 0), (1.62 + 0.1 * abs(i), 4.62 - 0.06 * abs(i), 0.24 * i), (2.36, 4.06, 0.44 * i)], [0.10, 0.17, 0.07], n=5, box=0.3) for i in (-2, -1, 0, 1, 2)])
    m.pair("Arm", dome + ribs + gauntlet("wave", flare=0.90) + blade("shellc", (2.24, 2.2, 0.1), (0.4, 1, 0.75), 1.5, 0.62, "feather", edge="glow", face=(1, 0, 0)))
    legs(m, plate_="wave", knee="point")
    m.pair("Leg", blade("wave2", (1.02, 0.5, 0.25), (0.45, 1, 0.8), 1.1, 0.5, "feather", edge="foam", face=(1, 0, 0)))
    two(m, "Body", skirt("wave", n=3, L=0.8))
    # a wave: ribs of water that rise, bend over at the top and break in foam
    W = G()
    for i in range(6):
        t = i / 5
        x = 0.42 + 0.12 * i
        out = 0.5 + 2.3 * t
        top = 6.7 - 2.6 * t
        pts = [(x, 3.3 - 0.3 * t, 0.7), (x + out * 0.55, 3.5 - 0.2 * t, 1.3), (x + out, (3.6 + top) / 2 - 0.1, 1.5), (x + out * 1.06, top, 1.15), (x + out * 0.92, top + 0.22, 0.5), (x + out * 0.80, top - 0.12, 0.0)]
        W = W + limb("wave" if i % 2 == 0 else "wave2", pts, [0.16, 0.34, 0.40, 0.34, 0.24, 0.10], n=6, sq=0.2, ref=(0, 0, 1), box=0.5)
        W = W + join([blob("foam", (pts[-1][0] + dx, pts[-1][1] + dy, pts[-1][2] + dz), (0.19, 0.16, 0.18), seg=(4, 7), k=2.0) for dx, dy, dz in ((0, 0, 0), (0.12, 0.14, 0.26), (-0.10, -0.12, -0.12))])
    m.pair("Wing", W)
    m.pair("Wing", join([gem("foam", (1.2 + 0.7 * i, 6.6 - 0.8 * i, 0.2), 0.18, 0.42, n=6) for i in range(4)]), rank=2)
    m.pair("Tail", tail("wave", 0.02, 1.0, 2.4, rag=0.3, trim="foam", flare=0.30, seed=8, rows=4))
    m.add("Body", collar("wave2", trim="foam", h=0.95, n=7, lean=26))
    t = ring("trim", (0, 5.5, 0), 0.64, 0.06, n=18, w=0.16) + limb("trim", [(0, 5.5, -0.62), (0, 6.8, -0.72)], [0.09, 0.07], n=5) + spike("trim", (0, 6.6, -0.72), (0, 7.25, -0.76), 0.16, n=4)
    t = t + both(limb("trim", [(0, 5.95, -0.66), (0.40, 6.05, -0.64), (0.46, 6.55, -0.66)], [0.07, 0.08, 0.06], n=5) + spike("trim", (0.46, 6.45, -0.66), (0.44, 7.0, -0.70), 0.13, n=4)) + gem("glow", (0, 5.62, -0.78), 0.26, 0.40, 0.14)
    m.add("Head", t + both(blade("coral", (0.62, 4.8, 0.05), (1, 0.5, 0.5), 0.85, 0.5, "feather", face=(0, 0, 1))))
    m.add("Back", ring("glow", (0, 4.6, 1.55), 2.1, 0.06, n=34, axis=(0, 0, 1), w=0.10) + join([blob("foam", disc((0, 4.6, 1.55), 30 * i, 2.1), (0.13, 0.13, 0.13), seg=(4, 6)) for i in range(12)]), rank=3)
    return m


@design("form_horizon")
def _(k):
    # (a great bow for a wheel, arrows standing in a fan on one side, half a cape on the other)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.2, 1.3), wood=(120, 84, 54), feather=(236, 244, 226), leaf=(62, 122, 88))
    breast(m, core=0.2)
    m.add("ArmL", (pauldron(r=0.92, n=4, high=0.58, tilt=18) + gauntlet(flare=0.88, lines=3) + blade("steel", (2.2, 2.3, 0), (0.24, 1, 0.42), 1.5, 0.36, edge="glow", face=(1, 0, 0))).mirror())
    m.slots["steel"] = (206, 214, 196)
    m.add("ArmR", pauldron(r=0.72, n=2, high=0.42) + gauntlet(flare=0.74))
    m.add("ArmL", tail("leaf", -2.3, -0.92, 2.7, y=4.0, z=0.56, rag=0.22, trim="trim", flare=0.22, seed=4, rows=5) + tail("leaf", -2.3, -1.0, 1.5, y=4.04, z=-0.52, rag=0.22, trim="trim", flare=0.08, seed=6, rows=3))
    legs(m, knee="point")
    two(m, "Body", skirt("leaf", n=3, L=0.85))
    # (each arrow: shaft, head, three vanes)
    def arrow(at, d, L, big=1.0):
        v = unit(d)
        e = A(at) + v * L
        sd = unit(np.cross(v, (0, 0, 1)))
        g = limb("wood", [at, e], 0.055 * big, n=5, box=0.3) + blade("trim", e - v * 0.05, v, 0.62 * big, 0.34 * big, "shard", edge="glow", t=0.05)
        return g + join([blade("feather", A(at) + v * 0.10, unit(v * 0.8 - q), 0.55 * big, 0.26 * big, "feather", t=0.02, face=(0, 0, 1)) for q in (sd * 0.6, sd * -0.6)])
    m.pair("Wing", join([arrow(A((0.35, 3.5, 0.75 + 0.05 * i)) + A((sn(a), cs(a), 0.2)) * 0.5, (sn(a), cs(a), 0.2), 2.9 - 0.12 * i, 1.35) for i, a in enumerate((16, 36, 56, 76, 98))]))
    m.pair("Wing", join([arrow(A((0.35, 3.4, 1.05)) + A((sn(a), cs(a), 0.3)) * 0.3, (sn(a), cs(a), 0.3), 1.5, 1.0) for a in (26, 48, 70, 118, 138)]), rank=2)
    m.pair("Tail", tail("cloth", 0.02, 0.9, 1.9, rag=0.3, trim="trim", flare=0.24, seed=8))
    # (the bow: two curved limbs, tips turned back, and the string of light)
    c = (0, 4.2, 1.3)
    up = [disc(c, a, r) for a, r in ((-90, 1.5), (-66, 1.85), (-40, 2.25), (-16, 2.75), (-6, 3.2))]
    lo = [p * A((1, -1, 1)) + A((0, 8.4, 0)) for p in up]
    b = limb("wood", up, [0.17, 0.19, 0.15, 0.10, 0.05], n=6, box=0.3) + limb("wood", lo, [0.17, 0.19, 0.15, 0.10, 0.05], n=6, box=0.3) + limb("glow", [up[-1], lo[-1]], 0.035, n=4, box=0.1)
    m.add("Halo", b.turn(rotm("z", -52), at=A(c)), rank=1)
    m.add("Halo", ring("glow", c, 2.5, 0.05, n=36, axis=(0, 0, 1), w=0.08) + join([blade("trim", disc(c, 30 * i, 2.5), disc((0, 0, 0), 30 * i, 1), 0.5, 0.22, "shard", edge="glow") for i in range(12)]), rank=3)
    m.add("Head", crown("trim", n=5, h=0.5, back=False) + both(blade("feather", (0.60, 5.1, 0.1), (0.40, 1, 0.75), 1.7, 0.42, "feather", face=(1, 0, 0)) + blade("leaf", (0.66, 5.0, 0.2), (0.7, 0.8, 0.8), 1.2, 0.36, "feather", face=(1, 0, 0))))
    return m


@design("form_sky")
def _(k):
    # (the largest wings in the game, a hawk's helm, talons on the greaves)
    m = suit(k, wings=True, tails=True, quill=(250, 252, 255), quill2=(176, 208, 228), quill3=(122, 160, 190), beak=(236, 196, 104))
    breast(m, core=0.24)
    m.pair("Arm", pauldron(r=0.84, n=3, high=0.54, tilt=20) + join([blade("quill" if i % 2 == 0 else "quill2", (1.66 + 0.14 * i, 4.14 - 0.14 * i, 0.10), (1, 0.55 - 0.3 * i, 0.3), 1.35 - 0.1 * i, 0.44, "feather", edge="quill3", face=(0, 0.4, 1)) for i in range(4)]) + gauntlet(flare=0.80))
    legs(m, knee="point")
    m.pair("Leg", join([horn("beak", [(0.53 + 0.26 * i, 0.22, -0.72), (0.53 + 0.32 * i, 0.30, -1.06), (0.53 + 0.34 * i, 0.06, -1.24)], 0.11, 0.02, n=5) for i in (-1, 0, 1)]))
    two(m, "Body", skirt("plate", n=3, L=0.8))
    m.pair("Wing", fan("quill", (0.40, 3.72, 0.72), 10, 12, 148, 2.6, 5.0, 0.62, "feather", edge="quill2", sweep=0.30, peak=0.34, out=0.45, ridge="quill3"))
    m.pair("Wing", fan("quill2", (0.40, 3.70, 0.95), 8, 22, 136, 1.6, 2.9, 0.52, "feather", edge="quill", sweep=0.30, peak=0.36, out=0.30))
    m.pair("Wing", limb("trim", [(0.34, 3.5, 0.70), (0.9, 4.3, 0.95), (1.7, 5.3, 1.05), (2.3, 5.7, 1.10)], [0.17, 0.16, 0.12, 0.05], n=6, box=0.3))
    m.pair("Wing", fan("glow", (0.44, 3.66, 1.10), 5, 34, 118, 1.2, 1.8, 0.30, "feather", sweep=0.3, peak=0.4, out=0.2), rank=2)
    m.joints["TailR"]["at"], m.joints["TailL"]["at"] = A((0.3, 2.5, 0.6)), A((-0.3, 2.5, 0.6))
    m.pair("Tail", join([blade("quill" if i % 2 else "quill2", (0.12 + 0.22 * i, 2.5, 0.64), (0.10 + 0.16 * i, -1, 0.42), 1.9 - 0.14 * i, 0.42, "feather", edge="quill3") for i in range(4)]))
    h = blob("plate", (0, 5.02, 0.06), (0.76, 0.56, 0.78), seg=(6, 12), k=2.3, flat=-0.2) + horn("beak", [(0, 5.14, -0.66), (0, 5.10, -1.04), (0, 4.82, -1.24)], 0.26, 0.03, n=6) + both(gem("glow", (0.36, 5.12, -0.66), 0.22, 0.16, 0.12))
    h = h + both(join([blade("quill", (0.62, 5.10 + 0.12 * i, 0.10), (0.42 - 0.1 * i, 0.55 + 0.35 * i, 1), 1.25 + 0.22 * i, 0.40, "feather", edge="quill2", face=(1, 0, 0)) for i in range(3)]))
    m.add("Head", h)
    m.add("Back", ring("glow", (0, 5.9, 1.25), 1.0, 0.07, n=28, axis=(0.0, 0.35, 1), w=0.11) + ring("trim", (0, 5.9, 1.25), 1.24, 0.05, n=28, axis=(0.0, 0.35, 1), w=0.09), rank=3)
    return m


@design("form_host")
def _(k):
    # (a general: two battle standards on the back, a red cape, a plume)
    m = suit(k, wings=True, tails=True, red=(168, 34, 36), red2=(112, 22, 28), wood=(96, 66, 44), plume=(214, 48, 44))
    breast(m, core=0.26)
    m.pair("Arm", pauldron(r=0.94, n=4, high=0.62, deep=0.86, tilt=14) + horn("trim", [(1.4, 4.42, -0.5), (1.9, 4.8, -0.62), (2.5, 4.72, -0.5), (2.8, 4.4, -0.3)], 0.14, 0.03, n=6) + gauntlet(flare=0.90, lines=3))
    legs(m, knee="spike")
    two(m, "Body", skirt("plate", n=3, L=0.95, w=0.58))
    m.joints["TailR"]["at"], m.joints["TailL"]["at"] = A((0.45, 3.9, 0.66)), A((-0.45, 3.9, 0.66))
    m.pair("Tail", tail("red", 0.0, 1.10, 3.7, y=3.92, z=0.70, rag=0.10, trim="trim", flare=0.26, seed=3, rows=6))
    m.add("Body", both(blob("trim", (0.86, 3.96, 0.50), (0.24, 0.24, 0.16), seg=(5, 9))) + ruff("red2", (0, 4.02, 0.06), 0.86, 0.66, (0, 1, 0), 16, 0.5, 0.36, spread=1.0, axis=(0, 1, 0), droop=0.4, seed=3))
    s = limb("wood", [(0.50, 2.4, 0.95), (1.62, 7.3, 1.25)], 0.08, n=6, box=0.4) + blade("trim", (1.62, 7.25, 1.25), (0.23, 1, 0.06), 0.85, 0.42, "shard", edge="glow") + limb("trim", [(1.50, 6.9, 1.24), (2.95, 6.66, 1.34)], 0.06, n=5, box=0.3)
    s = s + cloth("red", [(1.56, 6.84, 1.27), (2.90, 6.62, 1.36)], 2.7, flare=0.10, rag=0.24, out=(0, 0, 1), n=5, trim="trim", seed=5, rows=5) + gem("trim", (2.18, 5.75, 1.20), 0.60, 0.80, 0.10) + gem("glow", (2.18, 5.75, 1.14), 0.30, 0.44, 0.10)
    m.pair("Wing", s)
    m.pair("Wing", limb("wood", [(0.52, 2.2, 1.05), (2.9, 5.1, 1.35)], 0.07, n=6, box=0.4) + blade("trim", (2.86, 5.06, 1.35), (0.82, 1, 0.1), 0.8, 0.36, "shard", edge="glow") + limb("wood", [(0.52, 1.9, 1.05), (3.3, 3.7, 1.35)], 0.07, n=6, box=0.4) + blade("trim", (3.26, 3.67, 1.35), (1.5, 1, 0.1), 0.8, 0.36, "shard", edge="glow"), rank=2)
    h = shell("plate", 0, 0.04, [(4.86, 0.76, 0.76), (5.08, 0.80, 0.80), (5.30, 0.72, 0.72)], sq=0.3, lip=0.1) + shell("trim", 0, 0.04, [(4.80, 0.79, 0.79), (4.90, 0.82, 0.82)], sq=0.3, lip=0.1) + both(plate("plate", [(0, 4.12), (0.40, 4.26), (0.46, 4.84), (0, 4.90)], at=(0.74, 0, -0.44), u=(0, 0, 1), t=0.05, edge="trim", edge_w=0.05))
    crest = join([blade("plume" if i % 2 == 0 else "red2", (0, 5.34, -0.44 + 0.17 * i), (0, 1, -0.55 + 0.26 * i), 0.95 + 0.10 * i, 0.44, "feather", face=(1, 0, 0), t=0.07) for i in range(7)])
    m.add("Head", h + limb("trim", [(0, 5.32, -0.62), (0, 5.50, 0), (0, 5.24, 0.74)], 0.08, n=5) + crest + gem("glow", (0, 5.10, -0.82), 0.22, 0.32))
    m.add("Back", join([zig("glow", (0, 5.2, 1.4), (sn(a), cs(a), 0), 0.01, 0.01) for a in ()]) + ring("trim", (0, 4.4, 1.5), 1.9, 0.07, n=30, axis=(0, 0, 1), w=0.14) + join([blade("trim", disc((0, 4.4, 1.5), 24 * i, 1.96), disc((0, 0, 0), 24 * i, 1), 0.8 if i % 3 == 0 else 0.42, 0.26, edge="glow") for i in range(15)]), rank=3)
    return m


@design("form_bloom")
def _(k):
    # (petals for wings, branches for a crown, a skirt of leaves, vines round the arms)
    m = suit(k, wings=True, tails=True, petal=(255, 158, 196), petal2=(255, 206, 222), leaf=(78, 142, 66), leaf2=(122, 178, 84), bark=(120, 88, 60), pollen=(255, 226, 128))
    breast(m, core=0.22, kind="orb")

    def flower(at, r, d, n=5):
        v = unit(d)
        R = basis(v)
        g = join([blade("petal" if i % 2 == 0 else "petal2", (0, 0.04, 0), A((sn(360 / n * i), 0.42, cs(360 / n * i))), r, r * 0.86, "petal", face=(0, 1, 0), t=0.03, box=0.3) for i in range(n)])
        return (g + blob("pollen", (0, r * 0.18, 0), (r * 0.24, r * 0.20, r * 0.24), seg=(4, 7))).turn(R).move(A(at))
    m.pair("Arm", join([blade("leaf" if i % 2 == 0 else "leaf2", (1.50 + 0.06 * i, 4.34 - 0.16 * i, 0), A((1, 0.10 - 0.22 * i, 0)), 1.15 - 0.06 * i, 0.96, "petal", edge="leaf2", face=(0, 1, 0), t=0.05) for i in range(4)]) + blob("leaf", (1.52, 4.02, 0), (0.78, 0.40, 0.74), seg=(5, 11), k=2.3) + flower((1.56, 4.40, 0), 0.62, (0.25, 1, -0.2)) + gauntlet("plate", flare=0.80))
    m.pair("Arm", limb("bark", [(2.1, 2.1, -0.3), (2.3, 2.4, 0.4), (1.6, 2.6, 0.80), (0.8, 2.8, 0.3), (1.0, 3.0, -0.6), (1.9, 3.2, -0.7), (2.3, 3.5, 0)], 0.09, n=5, box=0.2) + join([blade("leaf2", p, d, 0.42, 0.26, "petal", box=0.2) for p, d in (((2.3, 2.4, 0.4), (1, 0.6, 0.6)), ((0.8, 2.8, 0.3), (-0.6, 0.6, 0.8)), ((1.9, 3.2, -0.7), (0.4, 0.8, -1)))]))
    legs(m, knee="round")
    m.pair("Leg", flower((0.53, 1.34, -0.78), 0.34, (0, 0.2, -1)))
    two(m, "Body", join([blade("leaf" if i % 2 == 0 else "leaf2", (sn(a) * 1.06, 2.22, -cs(a) * 0.66), A((sn(a) * 0.5, -1, -cs(a) * 0.5)), 1.25, 0.62, "petal", edge="leaf2", face=(sn(a), 0, -cs(a))) for i, a in enumerate((34, 66, 98, 130))]))
    m.pair("Wing", fan("petal", (0.36, 3.66, 0.72), 5, 22, 138, 2.7, 3.8, 1.35, "petal", edge="petal2", sweep=0.36, peak=0.3, ridge="glow", dz=0.07))
    m.pair("Wing", fan("petal2", (0.36, 3.62, 1.05), 4, 40, 124, 1.5, 2.1, 0.92, "petal", edge="petal", sweep=0.40, peak=0.4, dz=0.06), rank=2)
    m.pair("Tail", tail("leaf", 0.02, 0.95, 2.1, rag=0.45, trim="leaf2", flare=0.24, seed=8, rows=4))
    b = both(limb("bark", [(0.50, 5.0, 0), (0.90, 5.5, 0.1), (1.0, 6.2, 0.0), (1.4, 6.8, -0.1)], [0.14, 0.12, 0.08, 0.03], n=5, box=0.3) + limb("bark", [(0.92, 5.6, 0.1), (1.5, 5.8, 0.1), (1.9, 6.3, 0.0)], [0.10, 0.07, 0.03], n=5, box=0.2) + limb("bark", [(0.98, 6.0, 0), (0.6, 6.4, 0.05), (0.62, 6.9, 0)], [0.07, 0.05, 0.02], n=5, box=0.2))
    m.add("Head", b + both(flower((1.9, 6.3, 0), 0.34, (0.6, 1, -0.4)) + flower((0.98, 5.75, -0.06), 0.36, (0.1, 0.5, -1))) + ring("leaf", (0, 5.42, 0), 0.64, 0.09, n=16, w=0.18) + flower((0, 5.46, -0.70), 0.40, (0, 0.3, -1)))
    m.add("Head", both(flower((1.42, 6.86, -0.1), 0.46, (0.3, 1, -0.3)) + flower((0.62, 6.95, 0), 0.38, (-0.1, 1, -0.3))), rank=3)
    m.add("Back", join([blade("petal" if i % 2 else "petal2", disc((0, 4.5, 1.6), 30 * i, 0.9), disc((0, 0, 0), 30 * i, 1), 1.5, 0.86, "petal", edge="glow") for i in range(12)]) + blob("pollen", (0, 4.5, 1.6), (0.7, 0.7, 0.2), seg=(5, 12)), rank=3)
    return m


@design("form_dawn")
def _(k):
    # (a rising sun behind the head, clean linen, sleeves of light)
    m = suit(k, wings=True, tails=True, wheel=(0, 5.0, 1.25), linen=(252, 246, 228), linen2=(238, 218, 168), sun=(255, 208, 96), rose=(255, 168, 128))
    breast(m, plate_="linen2", core=0.30, kind="orb")
    m.pair("Arm", pauldron("linen", r=0.86, n=3, high=0.58, tilt=14, k=2.2) + gauntlet("linen2", flare=0.86) + tail("linen", 1.0, 2.10, 2.3, y=3.4, z=0.52, rag=0.10, flare=0.42, trim="trim", seed=3, rows=4) + gem("glow", (1.62, 4.62, 0), 0.30, 0.50, n=6))
    legs(m, plate_="linen2", knee="round")
    two(m, "Body", skirt("linen", n=2, L=1.25, w=0.68))
    m.add("Body", plate("linen", [(-0.40, 2.2), (0.40, 2.2), (0.42, 0.7), (0, 0.45), (-0.42, 0.7)], at=(0, 0, -0.80), u=(-1, 0, 0), t=0.03, edge="trim", edge_w=0.08) + line("glow", (0, 2.0, -0.86), (0, 0.9, -0.86)))
    m.pair("Tail", tail("linen", 0.02, 1.02, 2.5, rag=0.06, trim="trim", flare=0.24, seed=9, rows=4))
    # (rays, not feathers: long and thin, and between them short ones the color of morning)
    m.pair("Wing", fan("sun", (0.36, 3.7, 0.76), 7, 24, 132, 2.3, 3.7, 0.30, "sword", edge="linen", sweep=0.26, peak=0.35, out=0.35) + fan("rose", (0.36, 3.7, 0.84), 6, 33, 123, 1.5, 2.3, 0.34, "sword", sweep=0.26, peak=0.35, out=0.3))
    c = (0, 5.0, 1.25)
    m.add("Halo", lathe("sun", [(-0.05, 0.94), (0.05, 0.94)], n=26, R=rotm("x", 90), at=c) + ring("trim", c, 1.04, 0.09, n=30, axis=(0, 0, 1), w=0.16))
    for i in range(16):
        L = 1.35 if i % 4 == 0 else 0.92 if i % 2 == 0 else 0.55
        m.add("Halo", blade("trim" if i % 2 == 0 else "sun", disc(c, 22.5 * i, 1.12), disc((0, 0, 0), 22.5 * i, 1), L, 0.34 if i % 2 == 0 else 0.22, "sword", ridge="glow" if i % 2 == 0 else None))
    m.add("Halo", ring("rose", c, 2.0, 0.05, n=36, axis=(0, 0, 1), w=0.10) + join([gem("sun", disc(c, 22.5 * i + 11.25, 2.0), 0.18, 0.30) for i in range(16)]), rank=2)
    m.add("Halo", ring("trim", c, 2.75, 0.06, n=40, axis=(0, 0, 1), w=0.12) + join([blade("sun", disc(c, 15 * i, 2.8), disc((0, 0, 0), 15 * i, 1), 0.62 if i % 2 else 0.34, 0.20, "flame") for i in range(24)]), rank=3)
    m.add("Head", crown("trim", n=9, h=0.55, style="point", tall=0.4))
    return m


@design("form_choir")
def _(k):
    # (the pipes of an organ rise behind, bells hang from the shoulders and the belt, robes to the ground)
    m = suit(k, wings=True, tails=True, wheel=(0, 5.1, 1.2), pipe=(232, 204, 136), pipe2=(188, 154, 92), silk=(150, 96, 150), silk2=(236, 206, 230))
    breast(m, core=0.24)

    def bell(at, r):
        x, y, z = at
        return lathe("trim", [(0, r * 0.28), (-0.3 * r, r * 0.62), (-1.0 * r, r * 0.78), (-1.5 * r, r * 1.05), (-1.62 * r, r * 1.10)], n=10, at=at) + blob("glow", (x, y - 1.66 * r, z), (r * 0.30, r * 0.30, r * 0.30), seg=(4, 7)) + ring("trim", (x, y + 0.12 * r, z), r * 0.22, 0.04, n=8, axis=(0, 0, 1))
    m.pair("Arm", pauldron(r=0.90, n=3, high=0.58, tilt=14, k=2.2) + bell((2.42, 3.62, 0), 0.34) + bell((1.98, 3.50, -0.74), 0.26) + gauntlet(flare=0.98, top=3.10) + tail("silk", 1.0, 2.06, 1.7, y=3.0, z=0.56, rag=0.0, flare=0.40, trim="trim", seed=3, rows=3))
    legs(m, knee="round")
    two(m, "Body", skirt("silk", n=2, L=1.3, w=0.7) + bell((1.16, 2.10, -0.3), 0.26))
    m.add("Body", collar("silk2", h=1.05, n=7, lean=22))

    def pipe(x, y0, y1, r, z):
        return lathe("pipe", [(0, r * 0.35), (0.35, r), (y1 - y0, r), (y1 - y0, r * 0.7)], n=9, at=(x, y0, z)) + ring("pipe2", (x, y1 - 0.02, z), r * 1.06, 0.05, n=10, w=0.12) + ring("pipe2", (x, y0 + 0.5, z), r * 1.04, 0.04, n=10, w=0.09) + block("dark", (x, y0 + 0.78, z - r), (r * 0.9, 0.16, 0.06), 0.02) + block("glow", (x, y0 + 0.66, z - r), (r * 0.8, 0.05, 0.08), 0.01)
    m.pair("Wing", join([pipe(0.42 + 0.44 * i, 2.7 + 0.26 * i, 6.9 - 0.50 * i, 0.19, 1.05 - 0.05 * i) for i in range(6)]) + limb("trim", [(0.2, 3.7, 0.92), (2.9, 4.5, 0.70)], 0.08, n=5, box=0.3))
    m.pair("Wing", join([pipe(0.62 + 0.44 * i, 3.2 + 0.26 * i, 5.9 - 0.42 * i, 0.13, 1.36 - 0.05 * i) for i in range(5)]), rank=2)
    m.pair("Tail", tail("silk", 0.02, 1.02, 2.5, rag=0.0, trim="trim", flare=0.24, seed=9, rows=4))
    m.add("Halo", ring("glow", (0, 5.1, 1.2), 1.02, 0.06, n=28, axis=(0, 0, 1), w=0.09), rank=1)
    m.add("Halo", ring("trim", (0, 5.1, 1.2), 2.6, 0.05, n=40, axis=(0, 0, 1), w=0.10) + join([bell(disc((0, 5.1, 1.2), a, 2.6), 0.30) for a in range(-120, 121, 40)]), rank=3)
    m.add("Head", crown("trim", n=7, h=0.60, style="point", back=False) + bell((0, 6.45, -0.1), 0.24) + limb("trim", [(0, 5.5, -0.6), (0, 6.3, -0.55), (0, 6.52, -0.1)], 0.045, n=5, box=0.1))
    return m


def candle(at, h=0.5, r=0.11, wax="bone", up=(0, 1, 0)):
    """a stub of bone with a flame on it, standing along `up`"""
    a, d = A(at), A(up)
    d = d / (d @ d) ** 0.5
    return limb(wax, [a, a + d * h * 0.55, a + d * h], [r * 1.12, r, r * 0.86], n=6, sq=0.1, cap=(0.1, 0.2), box=0.7) + gem("glow", a + d * (h + 0.13), 0.13, 0.3, n=4)


@design("form_grave")
def _(k):
    # (the keeper of the dead: a rib cage worn open like a mantle, a lantern where the heart is, candles)
    m = suit(k, wings=True, tails=True, wheel=(0, 4.7, 1.15), bone=(222, 210, 178), old=(158, 144, 112), pall=(38, 56, 58), pall2=(66, 92, 90), iron=(46, 56, 58))
    breast(m, plate_="pall", trim="old", core=0.20, kind="orb", lines=False)
    # its ribs, shut over the light
    g = G()
    for i in range(4):
        y = 3.74 - 0.30 * i
        w = 0.92 - 0.10 * i
        g = g + both(horn("bone" if i % 2 == 0 else "old", [(w, y - 0.10, -0.52), (w * 0.72, y, -0.90), (0.20 + 0.03 * i, y - 0.10, -1.02)], 0.10, 0.045, n=6))
    g = g + limb("old", [(0, 3.86, -0.92), (0, 3.55, -1.00)], [0.09, 0.05], n=6) + limb("old", [(0, 3.12, -1.0), (0, 2.66, -0.90)], [0.05, 0.08], n=6)
    m.add("Body", g)
    # (a spine down the back)
    m.add("Body", join([blob("bone" if i % 2 == 0 else "old", (0, 3.86 - 0.27 * i, 0.74), (0.19, 0.12, 0.15), seg=(4, 7)) + spike("old", (0, 3.86 - 0.27 * i, 0.82), (0, 3.74 - 0.27 * i, 1.16), 0.07, n=5) for i in range(6)]))
    # the shoulders: three plates like the lids of old boxes, each with a stub of light on it
    m.pair("Arm", pauldron("pall", trim="bone", r=0.82, n=3, high=0.46, tilt=20) + candle((1.40, 4.24, 0.10), 0.46) + candle((1.76, 4.14, -0.22), 0.30, 0.10) + candle((1.86, 4.10, 0.28), 0.36, 0.10))
    m.pair("Arm", gauntlet("pall", trim="bone", flare=0.84) + join([horn("bone", [(1.5 + 0.52 * sn(a), 3.02, 0.52 * cs(a)), (1.5 + 0.80 * sn(a), 3.30, 0.80 * cs(a)), (1.5 + 0.86 * sn(a), 3.66, 0.86 * cs(a))], 0.09, 0.02, n=5) for a in (20, 70, 120, 170)]))
    legs(m, plate_="pall", knee="point")
    two(m, "Body", skirt("pall2", n=3, L=1.0))
    # the mantle: great ribs out of the back, up and over the shoulders, their points in front
    W = G()
    for i, (y, out, up, r) in enumerate(((2.86, 1.62, 0.50, 0.12), (3.24, 2.06, 0.98, 0.145), (3.62, 2.36, 1.60, 0.16))):
        W = W + horn("bone" if i % 2 == 0 else "old", [(0.16, y, 0.78), (out * 0.62, y + up * 0.22, 1.42), (out * 1.02, y + up * 0.66, 0.98), (out, y + up * 1.05, 0.10), (out * 0.74, y + up * 1.22, -0.62)], r, 0.03, n=6)
    m.pair("Wing", W)
    m.pair("Wing", horn("bone", [(0.14, 3.92, 0.80), (1.10, 4.50, 1.52), (1.78, 5.60, 1.16), (1.56, 6.55, 0.26), (0.92, 6.90, -0.42)], 0.17, 0.03, n=6) + candle((1.86, 5.42, 1.2), 0.34, 0.09) , rank=2)
    # (a pall down behind, torn at its foot)
    m.pair("Tail", tail("pall", 0.0, 1.02, 2.5, rag=0.5, flare=0.34, trim="old", seed=9, rows=5))
    m.pair("Tail", tail("pall2", 0.10, 0.92, 1.8, rag=0.6, flare=0.44, seed=4, rows=4, z=0.86), rank=1)
    # the head: a cowl, and a low crown of finger bones that stand up out of it
    h = blob("pall", (0, 4.80, 0.20), (0.84, 0.80, 0.78), seg=(8, 14), k=2.3)
    h = h + shell("old", 0, 0.04, [(5.10, 0.76, 0.76), (5.24, 0.75, 0.75)], sq=0.2, lip=0.08)
    m.add("Head", h)
    m.add("Head", join([horn("bone", [(sn(a) * 0.72, 5.16, 0.04 - cs(a) * 0.72), (sn(a) * 0.86, 5.52 + 0.16 * cs(a), 0.04 - cs(a) * 0.86), (sn(a) * 0.78, 5.86 + 0.30 * cs(a), 0.04 - cs(a) * 0.76)], 0.085, 0.03, n=5) for a in range(-125, 126, 25)]))
    m.add("Head", join([gem("glow", (0, 5.30, -0.80), 0.16, 0.26, n=4)]))
    # what burns behind it: a half wheel of candles, one more ring of them at the last step
    C = (0, 4.7, 1.15)
    m.add("Halo", limb("iron", [disc(C, a, 1.42) for a in range(-100, 101, 20)], [0.06] * 11, n=5, sq=0.2, ref=(0, 0, 1), box=0.2) + join([candle(disc(C, a, 1.44), 0.52, 0.10, up=(sn(a), cs(a), 0)) for a in (-84, -42, 0, 42, 84)]), rank=1)
    m.add("Halo", limb("bone", [disc(C, a, 2.26) for a in range(-112, 113, 16)], [0.05] * 15, n=5, sq=0.2, ref=(0, 0, 1), box=0.2) + join([candle(disc(C, a, 2.28), 0.72 - 0.0018 * abs(a), 0.12, up=(sn(a), cs(a), 0)) for a in range(-105, 106, 35)]), rank=3)
    # (a lantern on a crook over the left shoulder, for whoever is still down there)
    x = -1.05
    L = limb("iron", [(x * 0.5, 3.0, 0.86), (x, 4.4, 1.06), (x * 1.5, 5.5, 0.96), (x * 2.0, 5.62, 0.62), (x * 2.16, 5.30, 0.40)], [0.07, 0.07, 0.06, 0.05, 0.03], n=5, box=0.3)
    y = 4.86
    L = L + ring("iron", (x * 2.16, y + 0.34, 0.40), 0.10, 0.03, n=8, axis=(0, 0, 1)) + lathe("iron", [(0, 0.30), (0.10, 0.24), (0.22, 0.06)], n=6, at=(x * 2.16, y + 0.06, 0.40)) + lathe("iron", [(0, 0.22), (0.10, 0.30)], n=6, at=(x * 2.16, y - 0.72, 0.40))
    L = L + blob("glow", (x * 2.16, y - 0.28, 0.40), (0.17, 0.24, 0.17), seg=(5, 8), k=2.0) + join([limb("iron", [(x * 2.16 + 0.25 * sn(a), y - 0.64, 0.40 + 0.25 * cs(a)), (x * 2.16 + 0.25 * sn(a), y + 0.08, 0.40 + 0.25 * cs(a))], [0.03, 0.03], n=4) for a in range(30, 390, 60)])
    m.add("Back", L, rank=2)
    return m

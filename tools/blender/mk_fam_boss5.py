"""the mid-bosses (mid_*), the second half"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_kin2 import cog  # noqa: F401
from mk_fam_boss2 import armj, book, rose  # noqa: F401
from mk_fam_boss3 import fist, key, ledger, lefthand  # noqa: F401
from mk_fam_boss4 import design, stand, cand, hatwide, inhand, onback, spiked, warhorn  # noqa: F401


@design("mid_jungle")
def _(k):
    m = body(k, f1=(40, 160, 120), f2=(230, 80, 60), f3=(250, 206, 84), feather=(40, 160, 120), bone=(240, 230, 204), wood=(150, 110, 70), glow=(255, 240, 130), trim=(236, 190, 90))
    drop(m)
    bare(m, "Head")
    FF = ("f1", "f2", "f3")
    # a bird's mask with a beak a yard long, a cloak of feathers, a priest's staff
    onhead(m, blob("wood", (0, 0.15, -0.05), (1.05, 1.0, 1.05), seg=(5, 9), k=2.6, box=0.7) + horn("trim", [(0, 0.05, -0.8), (0, 0.05, -1.7), (0, -0.55, -2.6)], 0.46, 0.05, n=6, mid=1, box=0.5) + both(ring("f2", (0.52, 0.35, -0.86), 0.30, 0.09, n=9, axis=(0.45, 0, 1)) + blob("glow", (0.52, 0.35, -0.90), (0.18, 0.18, 0.08), seg=(3, 7), box=0)) + join([tuft(FF[i % 3], (sn(-75 + 15 * i) * 0.75, 0.55 + 0.35 * cs(-75 + 15 * i), 0.3), (sn(-75 + 15 * i), cs(-75 + 15 * i) + 0.15, 0.3), 1.9 - 0.4 * abs(sn(-75 + 15 * i)), 0.40, 0.05, thick=0.13) for i in range(11)]))
    W.feathercloak(m, "feather", 4, 9, 0.8)
    neckruff(m, ("f2", "f3"), 9, 0.7, 0.42, back=1.3)
    hold(m, X.staff(4.0, "skull", 1.8, "wood", "trim", "glow", 0.08, "f2"), 8)
    erupt(m, trunk(m), ("f3", "glow", "f2"), 10, 2.0, 0.45, "tuft", BACK, 3)
    rage(m, "glow", back=None)
    return m


@design("mid_lair")
def _(k):
    m = body(k, metal=(150, 120, 160), trim=(246, 180, 90), cloth=(200, 70, 40), glow=(255, 160, 60), ember=(255, 190, 90))
    m.glow |= {"ember"}
    drop(m)
    bare(m, "Cape")
    shoulders(m, lambda r: pauldron("metal", "trim", 4, 1.75)(r) + horn("trim", [(0.5 * r, 1.0 * r, 0), (1.1 * r, 1.9 * r, 0.1 * r), (0.8 * r, 2.9 * r, -0.1 * r)], 0.26 * r, 0.02, n=5, mid=1, box=0.2))
    # a cape whose hem has been alight since her oath
    W.cape(m, "cloth", None, 1.35, 0.9, "ember")
    lo, hi = box(m, "Cape", True)
    m.add("Cape", join([X.fire((lo[0] + (hi[0] - lo[0]) * u, lo[1] + 0.15, hi[2] - 0.05), 0.7, 0.24, 2, seed=i) for i, u in enumerate((0.1, 0.37, 0.63, 0.9))]), gear=True)
    hold(m, X.sword(3.6, 0.46, "metal", "trim", glow="ember"), 30)
    m.add("Cape", join([X.fire((lo[0] + (hi[0] - lo[0]) * u, lo[1] + (hi[1] - lo[1]) * (0.25 + 0.25 * (i % 2)), hi[2] - 0.05), 2.4, 0.6, 4, seed=i) for i, u in enumerate((0.1, 0.35, 0.65, 0.9))]), gear=True, phase=2)
    rage(m, "ember", back=None)
    return m


@design("mid_lavatube")
def _(k):
    m = body(k, rock=(56, 40, 40), lava=(255, 130, 40), glow=(255, 176, 60), metal=(110, 100, 104), leather=(80, 50, 44))
    m.glow |= {"lava"}
    lo, hi = box(m, "Body")
    # a crust of cooled lava from neck to tail, split along the spine
    for i in range(7):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.3) * i / 6
        m.add("Body", both(rock("rock", (0.52, hi[1] - 0.05, z), (0.52, 0.42 + 0.1 * (i % 2), 0.34), i, 3, 0.18, box=0.2) + spike("rock", (0.55, hi[1] + 0.2, z), (0.95, hi[1] + 1.05 - 0.05 * i, z + 0.3), 0.2, n=5, box=0.1)), gear=True)
    m.add("Body", limb("lava", [(0.08 * (1 if i % 2 else -1), hi[1] + 0.10, lo[2] + 0.15 + (hi[2] - lo[2] - 0.2) * i / 6) for i in range(7)], (0.17, 0.10), n=4, box=0), gear=True)
    for q in ("Head", "Head2"):
        spiked(m, q, A(m.joints[q]["at"]) + A((0, 0, -0.05)), (0, 0.5, 1), 0.52, n=6, h=0.3, L=0.36)
    m.add("Body", join([X.fire((0, hi[1] + 0.1, lo[2] + 0.3 + (hi[2] - lo[2] - 0.5) * i / 4), 1.9 - 0.15 * i, 0.5, 4, seed=i) for i in range(5)]), phase=2, gear=True)
    cracks(m, "Body", "lava", 6, 1.2, 0.12, OUTW, 3)
    return m


@design("mid_library")
def _(k):
    m = body(k, paper=(244, 234, 206), cloth2=(150, 50, 50), trim=(226, 184, 100), glow=(255, 180, 90), wood=(120, 86, 60), c1=(60, 90, 120), c2=(120, 60, 70), c3=(80, 110, 70))
    drop(m)
    bare(m, "Head")
    specs(m, "trim", None)
    # a clerk under his load: a stack of books taller than he is on his back, one open, a quill behind the ear
    g = both(limb("wood", [(0.75, -0.9, 0.1), (0.75, 1.6, 0.05)], 0.06, n=5, box=0))
    for i in range(12):
        w = 1.45 - 0.05 * (i % 5)
        g = g + (block(("c1", "c2", "c3", "cloth2")[i % 4], (0, 0, 0), (w, 0.26, 1.0), 0.02, box=0.4) + block("paper", (0.04, 0, -0.03), (w - 0.06, 0.18, 1.0), 0.0, box=0)).turn(rotm("y", 9 * ((i * 5) % 5 - 2))).move((0.06 * ((i * 3) % 5 - 2), -0.7 + 0.285 * i, 0.62))
    back(m, g, 0.6, 0.0)
    inhand(m, book("cloth2", "paper", 1.2, 72).turn(euler(x=-50)).move((0.05, 0.25, -0.5)))
    onhead(m, tuft("paper", (0.95, 0.1, 0.1), (0.35, 1, 0.5), 1.9, 0.36, 0.2, thick=0.1) + blob("cloth2", (0, 0.85, 0.05), (0.75, 0.22, 0.75), seg=(3, 9), box=0.1) + limb("trim", [(0.3, 0.95, -0.3), (0.85, 0.7, -0.5), (0.9, 0.2, -0.5)], 0.03, n=4, box=0))
    orbit(m, 4, 2.2, lambda p, i, a: plate("paper", [(-0.28, -0.38), (0.28, -0.38), (0.28, 0.38), (-0.28, 0.38)], p, (cs(a), 0.1, -sn(a)), (0, 1, 0.2), 0.015, 0.01, box=0) + limb("glow", [p + A((sn(a) * 0.03, 0.2, cs(a) * 0.03)), p + A((sn(a) * 0.03, -0.2, cs(a) * 0.03))], 0.03, n=3, box=0), tilt=0.5, phase=2)
    rage(m, "glow", back="fire", L=1.6, n=8, w=0.36)
    return m


@design("mid_lichtower")
def _(k):
    m = body(k, cloth=(70, 80, 150), cloth2=(50, 56, 110), trim=(236, 214, 130), glow=(160, 230, 255), wood=(130, 100, 70))
    drop(m)
    bare(m, "Head")
    # the hat is his master's and three sizes too big; the orb is stolen
    onhead(m, lathe("cloth", [(0.42, 1.95), (0.50, 1.9), (0.55, 1.08), (1.4, 0.70), (2.2, 0.36)], n=12, box=1.2) + limb("cloth", [(0, 2.15, 0), (0.25, 2.8, 0.2), (0.95, 3.05, 0.35), (1.35, 2.7, 0.4)], [0.38, 0.27, 0.16, 0.04], n=8, sq=0, box=0.4) + band("trim", (0, 0.68, 0), 1.02, 1.02, 0.22, 0.04, n=12, sq=0, box=0) + join([gem("glow", (sn(60 * i + 20) * (1.0 - 0.2 * (i % 3)), 1.0 + 0.35 * (i % 3), -cs(60 * i + 20) * (1.0 - 0.2 * (i % 3))), 0.13, 0.22, 0.06, n=5, box=0) for i in range(6)]))
    q, J = lefthand(m)
    o = q + A((0, 0.75, -0.2))
    m.joint("Orb1", J, o)
    m.add("Orb1", blob("glow", o, 0.42, seg=(6, 9), box=0.4) + ring("trim", o, 0.56, 0.04, n=12, axis=(0.3, 1, 0.2)), gear=True)
    hold(m, limb("wood", [(0, -1.6, 0), (0.08, 0.3, 0), (-0.05, 1.7, 0), (0.3, 2.3, 0), (0.0, 2.7, 0), (-0.25, 2.35, 0)], [0.07, 0.08, 0.08, 0.08, 0.07, 0.04], n=6), 8)
    m.add("Orb1", join([spike("glow", o + A((sn(45 * i), cs(45 * i), 0.2 * (i % 2))) * 0.42, o + A((sn(45 * i), cs(45 * i), 0.2 * (i % 2))) * 1.15, 0.12, n=4, box=0) for i in range(8)]), phase=2, gear=True)
    W.cape(m, "cloth2", None, 1.15, 0.2, "trim")
    rage(m, "glow", back="crystal", L=1.4, n=7, w=0.32)
    return m


@design("mid_manor")
def _(k):
    m = body(k, coat=(44, 44, 56), white=(244, 242, 236), silver=(206, 210, 222), glow=(255, 230, 200), hairb=(40, 40, 46), wine=(150, 30, 50))
    drop(m)
    bare(m)
    F = m.F
    # tails, a bow tie, a silver tray with the cover on; not a hair out of place
    W.shell(m, "coat", 0.02, 1.0, 0.07)
    f = W.front(m, 0.98, 0, 0.20)
    m.add(trunk(m), plate("white", [(-0.30, 0.0), (0.30, 0.0), (0.05, -1.05), (-0.05, -1.05)], W.front(m, 0.96, 0, 0.12), (1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0.2) + both(spike("wine", f, f + A((0.42, 0, 0)), 0.17, n=4, box=0)) + blob("wine", f, 0.09, seg=(3, 5), box=0), gear=True)
    for s in (1, -1):
        m.add(trunk(m), cloth("coat", [W.rear(m, 0.1, s * x, 0.05) for x in (0.05, 0.4, 0.8)], F["hip"][1] * 0.85, 0.2, 0.0, out=(0, 0, 1), rows=3, box=0.4), gear=True)
    onhead(m, blob("hairb", (0, 0.45, 0.15), (1.02, 0.62, 1.0), seg=(5, 10), flat=-0.05, box=0.3) + both(limb("hairb", [(0.05, -0.32, -1.0), (0.45, -0.28, -0.98), (0.75, -0.05, -0.8)], [0.08, 0.07, 0.02], n=4, box=0)))
    q, J = lefthand(m)
    p = q + A((0, 0.35, -0.55))
    tray = lathe("silver", [(0, 1.05), (0.06, 1.1), (0.10, 1.05)], n=16, at=p, box=0.5)
    m.add(J, tray + lathe("silver", [(0.12, 0.78), (0.35, 0.72), (0.68, 0.40), (0.80, 0.10)], n=14, at=p, box=0.6) + blob("silver", p + A((0, 0.89, 0)), 0.10, seg=(4, 6), box=0), gear=True, until=2)
    m.add(J, tray + X.skull("white", p + A((0, 0.5, 0)), 0.42) + X.fire(p + A((0, 0.15, 0.15)), 1.9, 0.6, 5, slot="glow", core="white"), gear=True, phase=2)
    hold(m, X.sword(2.6, 0.14, "silver", "silver"), 20)
    rage(m, "glow", back="crystal", L=1.3, n=7, w=0.26)
    return m


@design("mid_market")
def _(k):
    m = body(k, r1=(196, 60, 60), r2=(60, 120, 170), r3=(230, 176, 80), cloth=(110, 60, 110), trim=(236, 196, 110), glow=(255, 206, 126), lamp1=(255, 170, 120), lamp2=(255, 226, 150), wood=(120, 86, 60))
    m.glow |= {"lamp1", "lamp2"}
    drop(m)
    bare(m, "Head")
    onhead(m, hatwide("cloth", "trim", 1.9, 0.55, 4) + tuft("r3", (0.8, 0.9, 0.3), (0.6, 1, 0.8), 1.4, 0.3, 0.2, thick=0.12))
    # the shop is on his back: six rolled rugs, a pole of paper lamps over his head
    g = limb("wood", [(0, 0.2, 0.2), (0, 2.9, 0.1)], 0.07, n=5) + limb("wood", [(-1.6, 2.85, 0.1), (1.6, 2.85, 0.1)], 0.06, n=5, box=0)
    for i, (x, y) in enumerate(((-0.55, -0.3), (0.0, -0.3), (0.55, -0.3), (-0.28, 0.18), (0.28, 0.18), (0.0, 0.66))):
        z = 0.62 + x * 0.5
        g = g + limb(("r1", "r2", "r3")[i % 3], [(-1.5, y, z), (1.5, y, z)], 0.27, n=8, sq=0, box=0.6) + both(ring("trim", (1.42, y, z), 0.27, 0.05, n=8, axis=(1, 0, 0)))
    back(m, g, 0.6, 0.0)
    b = W.rear(m, 0.6, 0, 0)
    for i, x in enumerate((-1.5, -0.5, 0.5, 1.5)):
        p = b + A((x, 2.8, 0.1))
        J = "Sway%d" % (i + 1)
        m.joint(J, trunk(m), p)
        m.add(J, limb("wood", [p, p - A((0, 0.25, 0))], 0.02, n=3, box=0) + blob("lamp1" if i % 2 else "lamp2", p - A((0, 0.55, 0)), (0.27, 0.32, 0.27), seg=(4, 8), box=0.2) + tuft("r1", p - A((0, 0.85, 0)), (0, -1, 0), 0.3, 0.12), gear=True)
        m.add(J, X.fire(p - A((0, 0.6, 0)), 1.6, 0.42, 4), phase=2, gear=True)
    hold(m, limb("wood", [(0, -0.6, 0), (0, 1.9, 0)], 0.09, n=6) + both(limb("trim", [(0, 1.85, 0), (0.75, 1.85, 0)], 0.05, n=4, box=0) + limb("trim", [(0.72, 1.85, 0), (0.72, 1.3, 0)], 0.02, n=3, box=0) + lathe("trim", [(0, 0.05), (0.02, 0.34), (0.08, 0.36)], n=9, at=(0.72, 1.2, 0), box=0.1)), 24)
    rage(m, "glow", back=None)
    return m


@design("mid_mine")
def _(k):
    m = body(k, metal=(150, 140, 130), trim=(236, 190, 84), leather=(110, 72, 50), paper=(244, 232, 200), cloth2=(130, 60, 50), cloth3=(150, 130, 100), glow=(255, 210, 120), dark=(40, 34, 36), wood=(130, 96, 64), key=(230, 190, 100))
    drop(m)
    bare(m, "Head")
    specs(m, "trim", None)
    onhead(m, lathe("trim", [(0.40, 1.40), (0.48, 1.34), (0.55, 1.05), (0.95, 0.80), (1.15, 0.28)], n=10, box=0.6) + lathe("paper", [(1.0, 0.16), (1.55, 0.13)], n=6, at=(0, 0, -0.45), box=0.1) + X.fire((0, 1.55, -0.45), 0.5, 0.15, 2))
    inhand(m, ledger(1.15).turn(euler(x=-35, y=12)).move((0, 0.2, -0.45)))
    hold(m, X.pick(2.6, 1.3, "metal").scale(1.15), 34)
    F = m.F
    h = F["hip"]
    m.add(trunk(m), band("leather", h + A((0, 0.12, 0)), F["tw"] * 0.62, F["td"] * 0.72, 0.36, 0.10, n=11, box=0.2) + join([X.pouch(h + A((sn(a) * F["tw"] * 0.70, 0.02, -cs(a) * F["td"] * 0.82)), 1.0) for a in (-60, 60)]) + X.hammer(0.9, 0.5, 0.26, 0.26, "metal", "wood", "trim", None, False, 0.2, 0.05).turn(euler(z=180)).move(h + A((F["tw"] * 0.70, 0.35, 0.2))) + key(0.7, "key", 0.08).turn(euler(z=180)).move(h + A((-F["tw"] * 0.70, 0.1, 0.1))), gear=True)
    W.bigpack(m, 1.15)
    rage(m, "glow", back="crystal", L=1.4, n=8, w=0.32)
    onhead(m, X.fire((0, 1.55, -0.45), 1.8, 0.5, 5), phase=2)
    return m


@design("mid_mirror")
def _(k):
    m = body(k, mirror=(226, 236, 250), mirror2=(170, 190, 220), glow=(244, 246, 255), trim=(206, 196, 220), crackc=(120, 90, 160), skin=(214, 210, 226), hair=(240, 240, 250), cloth=(96, 96, 130), cloth2=(70, 70, 104), porcelain=(244, 242, 250))
    drop(m)
    bare(m, "Head")
    MM = ("mirror2", "mirror")
    # a face of blank porcelain, cracked across; shards of mirror for plate, a ring of them behind, two for swords
    onhead(m, plate("porcelain", [(0, 1.0), (0.62, 0.65), (0.75, -0.05), (0.40, -0.85), (0, -1.05), (-0.40, -0.85), (-0.75, -0.05), (-0.62, 0.65)], (0, 0, -1.02), (1, 0, 0), (0, 1, 0), 0.05, 0.05, crown=0.16, box=0.3) + limb("crackc", [(0.55, 0.75, -1.12), (0.2, 0.25, -1.2), (0.35, -0.15, -1.18), (-0.15, -0.75, -1.12)], 0.035, n=3, box=0) + both(blob("dark", (0.30, 0.12, -1.16), (0.17, 0.07, 0.04), seg=(3, 7), box=0)))
    shoulders(m, lambda r: join([gem(MM[i % 2], (0.3 * r + 0.25 * r * (i - 1), 0.35 * r, 0.3 * r * (i % 2)), 0.42 * r, (2.0 - 0.25 * i) * r, 0.16 * r, n=4, low=0.3, R=euler(z=-18 - 26 * i, x=8), box=0.3) for i in range(4)]))
    lo, hi = box(m, trunk(m))
    for i, (p, d) in enumerate(skin(m, trunk(m), 9, lambda p, d: 0.5 - d[2] * 0.5, 4, 0.36)):
        m.add(trunk(m), gem(MM[i % 2], p + d * 0.04, 0.26, 0.42, 0.06, n=4, R=basis(unit(d)) @ rotm("x", 90), box=0.2), gear=True)
    p = A((0, hi[1] * 0.75, hi[2] + 0.45))
    m.joint("Whirl1", trunk(m), p)
    m.add("Whirl1", join([gem(MM[i % 2], p + A((sn(45 * i) * 1.65, cs(45 * i) * 1.65, 0)), 0.30, 1.3, 0.07, n=4, R=rotm("z", -45 * i), box=0.3) for i in range(8)]), gear=True)
    sw = gem("mirror", (0, 1.9, 0), 0.30, 3.4, 0.08, n=4, low=0.25, box=0.7) + limb("trim", [(0, -0.6, 0), (0, 0.7, 0)], 0.08, n=5)
    hold(m, sw, 28)
    inhand(m, sw.turn(euler(x=-28)))
    m.add("Whirl1", join([gem("glow", p + A((sn(45 * i + 22) * 2.4, cs(45 * i + 22) * 2.4, 0)), 0.22, 1.3, 0.06, n=4, R=rotm("z", -45 * i - 22), box=0.1) for i in range(8)]), phase=2, gear=True)
    rage(m, "glow", back=None)
    onhead(m, join([spike("glow", (sn(60 * i) * 0.4, cs(60 * i) * 0.5, -1.0), (sn(60 * i) * 1.3, cs(60 * i) * 1.5, -1.25), 0.13, n=4, box=0) for i in range(6)]), phase=2)
    return m


@design("mid_mushroom")
def _(k):
    m = body(k, cap=(206, 66, 52), cap2=(250, 236, 206), stem=(240, 228, 200), moss=(130, 160, 90), wood=(130, 98, 68), glow=(255, 230, 160), cloth=(120, 90, 70))
    drop(m)
    bare(m, "Head")
    beard(m, "moss", 2.6, 9, 0.42)
    # a very old one: a cap broader than the rest of him, warts on it, lodgers under it, a cane
    onhead(m, lathe("cap", [(0.15, 2.7), (0.35, 2.75), (0.85, 2.2), (1.35, 1.35), (1.6, 0.3)], n=14, box=2.0) + lathe("cap2", [(0.12, 2.55), (0.18, 0.7)], n=14, box=0.4) + join([blob("cap2", (sn(51 * i) * (2.1 if i % 2 else 1.4), 0.95 if i % 2 else 1.42, cs(51 * i) * (2.1 if i % 2 else 1.4)), (0.28, 0.12, 0.28), seg=(3, 6), box=0) for i in range(7)]) + W.mushrooms((1.7, 1.1, -0.6), 1.5, 3, "cap", "stem", 3, (0.4, 1, -0.2)) + both(limb("moss", [(0.15, 0.42, -1.05), (0.75, 0.35, -0.95)], [0.12, 0.05], n=4, box=0)))
    hold(m, limb("wood", [(0, -2.0, 0), (0.1, 0.0, 0), (0, 1.0, 0), (0.15, 1.45, 0), (0.55, 1.45, 0), (0.6, 1.1, 0)], [0.08, 0.10, 0.11, 0.12, 0.11, 0.07], n=6), 6)
    for i, (p, d) in enumerate(skin(m, trunk(m), 5, OUTW, 3, 0.6)):
        m.add(trunk(m), W.mushrooms(p, 1.2, 3, "cap", "stem", i, d), gear=True)
    erupt(m, trunk(m), "glow", 8, 1.5, 0.4, "crystal", BACK, 5)
    onhead(m, join([blob("glow", (sn(40 * i) * (2.2 + 0.4 * (i % 2)), 1.9 + 0.5 * (i % 3), cs(40 * i) * 2.2), 0.26, seg=(4, 6), box=0) for i in range(9)]) + ring("glow", (0, 0.22, 0), 2.78, 0.07, n=14, box=0), phase=2)
    rage(m, "glow", back=None)
    return m


@design("mid_nest")
def _(k):
    m = body(k, silk=(244, 242, 226), glow=(230, 255, 200), bone=(230, 220, 190))
    lo, hi = box(m, "Abdomen")
    # she carries the larder: cocoons slung over her back, one with a hand out of it
    for i, (x, z, a) in enumerate(((0.0, 0.35, 0), (0.75, 0.75, 38), (-0.75, 0.75, -38), (0.35, 1.35, 16), (-0.4, 1.45, -20))):
        p = A((x, hi[1] + 0.32 - 0.25 * abs(x), lo[2] + z))
        m.add("Abdomen", (blob("silk", (0, 0, 0), (0.34, 0.36, 0.78), seg=(6, 8), k=2, box=0.5) + join([ring("silk", (0, 0, -0.4 + 0.27 * q), 0.36 - 0.05 * abs(q - 1.5), 0.05, n=8, axis=(0.15, 0.1, 1)) for q in range(4)])).turn(euler(y=a, x=-8)).move(p), gear=True)
    w = A((0.55, hi[1] + 0.75, lo[2] + 2.15))
    m.add("Abdomen", limb("bone", [(0.35, hi[1] + 0.35, lo[2] + 1.85), w], 0.07, n=5) + join([limb("bone", [w, w + A((-0.1 + 0.1 * q, 0.3, 0.05))], 0.03, n=4, box=0) for q in range(4)]) + join([limb("silk", [(sn(a) * hi[0] * 0.9, (lo[1] + hi[1]) / 2, lo[2] + 0.4), (0, hi[1] + 0.75, lo[2] + 0.9), (-sn(a) * hi[0] * 0.9, (lo[1] + hi[1]) / 2, lo[2] + 1.6)], 0.035, n=3, box=0) for a in (70, -70)]), gear=True)
    l2, h2 = box(m, "Body")
    m.add("Body", both(join([blob("eye", (x, h2[1] - 0.05 - y, l2[2] + 0.06 + z), s, seg=(4, 6), box=0) for x, y, z, s in ((0.14, 0.05, 0.1, 0.13), (0.36, 0.0, 0.2, 0.10), (0.22, -0.18, 0.28, 0.09), (0.46, 0.15, 0.25, 0.08))])), gear=True)
    erupt(m, "Abdomen", "glow", 9, 1.6, 0.4, "crystal", UPW, 5)
    for j in [j for j in m.order if j[:4] in ("LegR", "LegL")]:
        cracks(m, j, "glow", 1, 0.7, 0.08, OUTW, 3)
    return m


@design("mid_obsidian")
def _(k):
    m = body(k, obs=(58, 44, 70), obs2=(100, 80, 124), glow=(210, 150, 255), trim=(170, 130, 200), horn=(58, 44, 70))
    drop(m)
    horns(m, [(0.7, 0.45, 0.05), (1.6, 0.35, -0.1), (2.3, 1.0, -0.4), (2.3, 2.2, -0.9), (1.9, 3.0, -1.4)], 0.36, "obs2", n=5)
    # his shield is one broken sheet of black glass
    g = plate("obs", [(-0.9, 1.6), (-0.2, 1.95), (0.6, 1.55), (0.95, 0.4), (0.75, -1.0), (0.05, -1.9), (-0.7, -1.2), (-1.0, 0.2)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.12, 0.10, edge="obs2", edge_w=0.16, crown=0.15, box=1.0) + X.cracks([[(-0.6, 1.2, -0.27), (-0.1, 0.5, -0.32), (-0.3, -0.2, -0.32), (0.2, -1.1, -0.27)], [(-0.1, 0.5, -0.32), (0.6, 0.8, -0.27)]], 0.06, "glow")
    inhand(m, g.move((-0.35, 0.1, -0.4)))
    hold(m, limb("obs2", [(0, -0.7, 0), (0, 0.7, 0)], 0.10, n=5) + plate("obs", [(-0.18, 0), (0.40, 0.2), (0.62, 1.2), (0.42, 2.4), (0.0, 3.0), (-0.22, 1.6)], (0, 0.6, 0), (0, 0, -1), (0, 1, 0), 0.07, 0.10, edge="obs2", crown=0.05, box=0.9), 32)
    shoulders(m, lambda r: join([gem("obs" if i % 2 else "obs2", (0.25 * r + 0.3 * r * (i - 1.5), 0.45 * r, 0.25 * r * (i % 2 * 2 - 1)), 0.45 * r, 1.9 * r, n=5, low=0.3, R=euler(z=-10 - 16 * i, x=10 * (i % 2 * 2 - 1)), box=0.3) for i in range(4)]))
    rage(m, "glow", back="crystal", L=2.0, n=8, w=0.44)
    return m


@design("mid_quarry")
def _(k):
    m = body(k, stone=(176, 170, 158), stone2=(140, 134, 124), wood=(140, 104, 70), metal=(130, 134, 146), glow=(255, 206, 110), rope=(200, 176, 126))
    # half of him was never finished: his left side is still the block, with the mason's scaffold on it
    t = trunk(m)
    lo, hi = box(m, t)
    H_ = hi[1] - lo[1]
    m.add(t, block("stone", (-hi[0] * 0.55, (lo[1] + hi[1]) / 2 + 0.25, 0.05), (hi[0] * 1.15, H_ * 1.12, (hi[2] - lo[2]) * 1.15), 0.05, box=2.0) + join([block("stone2", (-hi[0] * 0.55, lo[1] + H_ * u + 0.2, lo[2] - 0.12), (hi[0] * 1.0, 0.05, 0.03), 0, box=0) for u in (0.2, 0.45, 0.7, 0.95)]), gear=True)
    q = A(m.joints["ArmL"]["at"])
    m.add("ArmL", block("stone", q + A((-0.35, -0.35, 0)), (1.3, 1.7, 1.4), 0.05, box=1.2), gear=True)
    h_, f = fist(m) * A((-1, 1, 1)), A(m.joints["ForeL"]["at"])
    m.add("ForeL", block("stone", (f + h_) / 2 + A((0, -0.25, 0)), (1.2, abs(f[1] - h_[1]) + 0.9, 1.25), 0.05, box=1.2), gear=True)
    x = -hi[0] - 0.35
    g = join([limb("wood", [(x, 0.4 + lo[1] * 0.2, z), (x, hi[1] + 1.4, z)], 0.07, n=5) for z in (-0.7, 0.9)]) + join([block("wood", (x + 0.15, y, 0.1), (0.7, 0.08, 1.9), 0.01, box=0.1) for y in (lo[1] + 0.7, hi[1] + 0.35)]) + join([ring("rope", (x, y, z), 0.13, 0.05, n=6) for y in (lo[1] + 0.7, hi[1] + 0.35) for z in (-0.7, 0.9)])
    m.add(t, g, gear=True, until=2)
    inhand(m, (limb("wood", [(0, -0.9, 0), (0, 0.4, 0)], 0.16, n=6, box=0.2) + limb("metal", [(0, 0.35, 0), (0, 2.0, 0)], [(0.17, 0.17), (0.16, 0.12)], n=6, box=0.4) + plate("metal", [(-0.2, 0), (0.2, 0), (0.45, 0.8), (-0.45, 0.8)], (0, 1.95, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, box=0.3)).turn(euler(x=-60)), "R")
    m.add(t, X.cracks([[(-hi[0] * 0.15, hi[1] + 0.35, lo[2] - 0.2), (-hi[0] * 0.5, hi[1] - 0.4, lo[2] - 0.22), (-hi[0] * 0.25, (lo[1] + hi[1]) / 2, lo[2] - 0.2), (-hi[0] * 0.7, lo[1] + 0.2, lo[2] - 0.2)], [(-hi[0] * 0.5, hi[1] - 0.4, lo[2] - 0.22), (-hi[0] * 1.0, hi[1] - 0.8, lo[2] - 0.2)]], 0.16, "glow"), phase=2, gear=True)
    erupt(m, t, "glow", 8, 1.9, 0.5, "crystal", BACK, 3)
    return m


@design("mid_ridge")
def _(k):
    m = body(k, trim=(230, 236, 250), bolt=(200, 240, 255), glow=(200, 240, 255))
    m.glow |= {"bolt"}
    BW = [(0.10, 0.16), (0.09, 0.15), (0.08, 0.13), 0.02]
    onhead(m, both(limb("bolt", [(0.45, 0.7, 0.1), (0.70, 1.6, 0.35), (0.35, 1.55, 0.6), (0.80, 2.9, 1.0)], BW, n=4, sq=0, box=0.1)) + limb("bolt", [(0, 0.7, 0.1), (0.12, 1.8, 0.35), (-0.12, 1.75, 0.6), (0, 3.2, 1.0)], BW, n=4, sq=0, box=0.1))
    lo, hi = box(m, "Body")
    for i, z in enumerate((-0.35, 0.35)):
        p = A((0, hi[1] + 0.35, z + 0.2))
        ax = unit(A((0.3 * (1 if i else -1), 1, 0.2)))
        r = 1.35 - 0.3 * i
        m.joint("Whirl%d" % (i + 1), "Body", p)
        m.add("Whirl%d" % (i + 1), ring("trim", p, r, 0.07, n=16, axis=ax, box=0.2) + join([gem("bolt", p + basis(ax) @ A((sn(90 * q), 0, cs(90 * q))) * r, 0.13, 0.42, n=4, box=0) for q in range(4)]), gear=True)
    for q, d in skin(m, "WingR", 6, lambda p, d: p[0] * 0.25 + 0.3, 5, 0.7):
        m.pair("Wing", limb("bolt", [q, q + A((0.3, 0.08, 0.3)), q + A((0.2, 0.08, 0.55)), q + A((0.7, 0.04, 1.1))], [0.10, 0.09, 0.07, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    erupt(m, "Body", "bolt", 8, 1.6, 0.3, "crystal", UPW, 5)
    onhead(m, both(limb("bolt", [(0, 0.8, 0.2), (1.05, 2.0, 0.6), (0.9, 2.2, 0.8), (1.9, 3.5, 1.2)], [0.10, 0.09, 0.07, 0.02], n=4, sq=0, box=0)), phase=2)
    return m


@design("mid_rift")
def _(k):
    m = body(k, void=(28, 20, 44), rim=(224, 160, 255), glow=(230, 180, 255), thread=(180, 140, 220))
    m.glow |= {"rim"}
    lo, hi = box(m, "Body")
    # one eye, and coming apart: the abdomen is held on by threads, bits of it drift
    c = A((0, (lo[1] + hi[1]) / 2 + 0.12, lo[2] - 0.04))
    m.joint("Look", "Body", c)
    m.add("Look", blob("void", c, (0.52, 0.46, 0.26), seg=(5, 9), box=0.1) + blob("rim", c - A((0, 0, 0.16)), (0.32, 0.32, 0.16), seg=(5, 9), box=0) + blob("void", c - A((0, 0, 0.30)), (0.09, 0.24, 0.06), seg=(4, 6), box=0), gear=True)
    l2, h2 = box(m, "Abdomen")
    m.joint("Whirl1", "Abdomen", A((0, (l2[1] + h2[1]) / 2 + 0.35, (l2[2] + h2[2]) / 2 + 0.2)))
    for i, (p, d) in enumerate(skin(m, "Abdomen", 10, OUTW, 3, 0.4)):
        q = p + d * (0.55 + 0.25 * (i % 3))
        m.add("Whirl1", gem("void" if i % 3 else "rim", q, 0.26, 0.62, n=5, R=basis(d), box=0.1), gear=True)
        m.add("Abdomen", limb("thread", [p, q], 0.025, n=3, box=0), gear=True)
    orbit(m, 3, 2.3, lambda p, i, a: blob("void", p, 0.34, seg=(5, 7), box=0.1) + ring("rim", p, 0.46, 0.05, n=11, axis=(0.5 * (i - 1), 1, 0.4), box=0), tilt=0.3, parent="Body")
    erupt(m, "Abdomen", ("rim", "void"), 10, 1.9, 0.42, "crystal", UPW, 5)
    for j in [j for j in m.order if j[:4] in ("LegR", "LegL")]:
        erupt(m, j, "rim", 2, 0.8, 0.16, "crystal", UPW, 3, apart=0.4)
    return m


@design("mid_roost")
def _(k):
    m = body(k, crest=(255, 176, 60), crest2=(255, 110, 50), glow=(255, 226, 90), lava=(255, 150, 50))
    m.glow |= {"lava"}
    CC = ("crest2", "crest")
    # a red crest like a cock's comb from the brow to between the wings
    onhead(m, join([plate(CC[i % 2], [(-0.32, 0), (0.34, 0), (0.55, 1.5 - 0.12 * i), (0.05, 1.05 - 0.05 * i)], (0, 0.65 - 0.06 * i, -0.75 + 0.42 * i), (0, 0, 1), (0, 1, 0), 0.05, 0.05, box=0.3) for i in range(5)]) + both(join([plate("crest2", [(0, -0.2), (0.95, 0.15 - 0.3 * q), (1.15, -0.25 - 0.3 * q), (0, 0.2)], (0.75, 0.1 - 0.35 * q, 0.45), (0.75, 0, 0.65), (0, 1, 0), 0.03, 0.03, box=0.1) for q in range(3)])))
    if "Neck" in m.joints:
        n0, n1 = A(m.joints["Neck"]["at"]), A(m.joints["Head"]["at"])
        u = unit(n0 - n1)
        v = unit(np.cross(u, A((1, 0, 0))))
        v = v if v[1] > 0 else -v
        m.add("Neck", join([plate(CC[i % 2], [(-0.25, 0), (0.25, 0), (0.4, 0.95), (0.0, 0.65)], lerp(n0, n1, w) + v * 0.3, u, v, 0.04, 0.04, box=0.2) for i, w in enumerate((0.1, 0.45, 0.8))]), gear=True)
    onback(m, "lava", 6, 1.0, 0.36, "spike", 0.6)
    onback(m, "glow", 6, 2.0, 0.5, "tuft", 0.6, phase=2)
    onhead(m, X.fire((0, 0.8, 0.2), 2.4, 0.7, 5), phase=2)
    cracks(m, trunk(m), "lava", 7, 1.2, 0.12, OUTW, 3)
    return m


@design("mid_roots")
def _(k):
    m = body(k, bark=(120, 90, 60), bark2=(84, 62, 44), cap=(190, 130, 76), stem=(236, 222, 190), moss=(120, 160, 80), leaf=(140, 176, 80), glow=(255, 206, 100))
    l2, h2 = box(m, "Abdomen")
    # the stump of a tree grew into its shell: roots down the flanks, rings on top, brown caps
    z = (l2[2] + h2[2]) / 2 + 0.1
    top = A((0, h2[1], z))
    m.add("Abdomen", lathe("bark", [(-0.35, 1.25), (0.15, 0.95), (0.95, 0.80)], n=10, at=top - A((0, 0.05, 0)), box=1.0) + lathe("stem", [(0.94, 0.72), (0.97, 0.70)], n=10, at=top - A((0, 0.05, 0)), box=0.2) + join([ring("bark2", top + A((0, 0.93, 0)), q, 0.03, n=10, box=0) for q in (0.24, 0.46, 0.66)]), gear=True)
    for i in range(8):
        d = A((sn(45 * i + 20), 0, cs(45 * i + 20)))
        m.add("Abdomen", limb("bark" if i % 2 else "bark2", [top + A((0, 0.35, 0)) + d * 0.75, top - A((0, 0.05, 0)) + d * 1.25, A((0, l2[1] + 0.45, z)) + d * A((h2[0] + 0.15, 0, 1.35)), A((0, l2[1] + 0.05, z)) + d * A((h2[0] + 0.55, 0, 1.75))], [0.25, 0.22, 0.14, 0.03], n=5, mid=1, box=0.3), gear=True)
    tw = top + A((0.95, 2.3, 0))
    m.add("Abdomen", limb("bark", [top + A((0.2, 0.9, 0)), top + A((0.45, 1.8, 0.1)), tw], [0.16, 0.11, 0.05], n=5, box=0.2) + join([tuft("leaf", tw, (sn(72 * i), 0.5, cs(72 * i)), 0.65, 0.4, 0.2, thick=0.12) for i in range(5)]) + W.mushrooms(top + A((-0.7, 0.4, -0.5)), 1.9, 4, "cap", "stem", 3, (-0.4, 1, -0.3)) + W.mushrooms(top + A((0.75, 0.2, 0.7)), 1.5, 3, "cap", "stem", 5, (0.5, 1, 0.4)), gear=True)
    m.add("Abdomen", X.fire(top + A((0, 0.9, 0)), 2.2, 0.65, 6, slot="glow", core="stem") + join([limb("glow", [top + A((sn(a) * 0.84, 0.8, cs(a) * 0.84)), top + A((sn(a + 8), 0.3, cs(a + 8))), top + A((sn(a - 4) * 1.28, -0.05, cs(a - 4) * 1.28))], [0.05, 0.12, 0.05], n=4, box=0) for a in range(0, 360, 60)]), phase=2, gear=True)
    onhead(m, blob("bark", (0, 0.35, 0.1), (1.15, 0.6, 1.0), seg=(4, 9), k=2.6, jag=0.05, box=0.4) + tuft("moss", (0, 0.8, 0.2), (0, 1, 0.5), 0.6, 0.5, 0.1, thick=0.4))
    return m


def broadcollar(m, slots):
    """rings of gold and stone laid over the shoulders"""
    F = m.F
    b = W.ribs_at(m, 0.97)[0]
    for q, s in enumerate(slots):
        m.add(trunk(m), band(s, b - A((0, 0.05 + 0.14 * q, 0)), F["tw"] * (0.36 + 0.16 * q), F["td"] * (0.50 + 0.18 * q), 0.16, 0.12, n=16, sq=0.1, box=0.3), gear=True)


@design("mid_ruin")
def _(k):
    m = body(k, trim=(226, 206, 130), fin=(70, 190, 170), fin2=(40, 130, 130), glow=(170, 255, 255), marble=(226, 226, 220), cloth=(60, 110, 140), metal=(150, 176, 180))
    drop(m)
    bare(m, "Head")
    onhead(m, blob("metal", (0, 0.25, 0.05), (1.02, 1.0, 1.06), seg=(5, 10), k=2.6, flat=-0.3, box=0.8) + plate("fin", [(-0.9, 0), (0.9, 0.0), (1.7, 1.3), (0.7, 1.0), (0.6, 1.9), (-0.1, 1.2), (-0.6, 1.5)], (0, 0.9, 0.1), (0, 0, 1), (0, 1, 0), 0.06, 0.05, edge="trim", box=0.5) + both(plate("fin", [(0, 0.35), (1.0, 0.95), (0.8, 0.25), (1.05, -0.35), (0, -0.4)], (0.95, 0.1, 0.1), (0.8, 0, 0.6), (0, 1, 0), 0.04, 0.03, edge="trim", box=0.2)))
    broadcollar(m, ("trim", "fin", "trim"))
    # a broken column in one hand; the colonnade is hers
    hold(m, lathe("marble", [(-1.3, 0.42), (-1.15, 0.42), (-1.1, 0.32), (1.5, 0.30)], n=10, box=1.2) + join([limb("marble", [(sn(45 * i) * 0.31, -1.1, cs(45 * i) * 0.31), (sn(45 * i) * 0.30, 1.4, cs(45 * i) * 0.30)], 0.05, n=4, box=0) for i in range(8)]) + rock("marble", (0, 1.55, 0), (0.32, 0.25, 0.32), 3, 3, 0.2, box=0.2), 40)
    for J in [j for j in m.order if j.startswith("Seg")][1:4]:
        l2, h2 = box(m, J)
        m.add(J, band("trim", (l2 + h2) / 2, (h2[0] - l2[0]) * 0.52, (h2[1] - l2[1]) * 0.52, 0.2, 0.05, n=11, sq=0, R=rotm("x", 90), box=0.1), gear=True)
    erupt(m, trunk(m), ("fin", "glow"), 9, 1.7, 0.42, "tuft", BACK, 4)
    rage(m, "glow", back=None)
    return m


@design("mid_saltflat")
def _(k):
    m = body(k, salt=(250, 244, 230), sun=(255, 214, 110), glow=(255, 240, 200), haze=(255, 236, 200))
    m.glow |= {"sun"}
    m.clear["haze"] = 0.55
    disc(m, "sun", 2.0, 0.3, 0.8, 16, 0.9, 0.09, spin=True)
    J = trunk(m)
    ab = "Abdomen" if "Abdomen" in m.joints else J
    l2, h2 = box(m, ab)
    m.add(ab, crystals("salt", (0, h2[1] - 0.15, (l2[2] + h2[2]) / 2), (0, 1, 0.35), 9, 1.7, 0.42, 0.75, 4, k=4), gear=True)
    # the heat bends round it
    onhead(m, both(limb("haze", [(1.0, 0.8, 0.4), (1.9, 0.3, 0.7), (1.6, -1.0, 0.9), (2.4, -2.2, 1.1)], [(0.05, 0.10), (0.05, 0.30), (0.05, 0.26), 0.02], n=4, sq=0, box=0.1)))
    for q in ("ArmR", "ArmL", "ForeR", "ForeL"):
        if q in m.joints:
            for p, d in skin(m, q, 2, OUTW, 3, 0.35):
                m.add(q, gem("salt", p, 0.16, 0.7, n=4, low=0.3, R=basis(unit(d + A((0, 0.5, 0)))), box=0.1), gear=True)
    erupt(m, ab, ("sun", "glow"), 9, 2.0, 0.4, "crystal", UPW, 6)
    disc(m, "glow", 2.9, 0.3, 0.9, 12, 0.9, 0.06, style="shard", phase=2)
    cracks(m, J, "sun", 5, 1.0, 0.09, OUTW, 3)
    return m


@design("mid_sanctum")
def _(k):
    m = body(k, bark=(130, 100, 70), bark2=(96, 74, 54), plume=(150, 210, 90), plume2=(230, 240, 170), trim=(230, 210, 130), glow=(220, 255, 180), leaf=(120, 170, 80), wood=(120, 92, 62), metal=(196, 206, 180))
    drop(m)
    bare(m, "Head")
    shoulders(m, lambda r: join([tuft("bark" if i % 2 else "bark2", (0.05 * r, 0.62 * r - 0.12 * r * i, 0.45 * r * (i % 3 - 1)), (1, 0.55 - 0.28 * i, 0.35 * (i % 3 - 1)), 1.7 * r, 0.75 * r, 0.15, thick=0.35) for i in range(6)]) + tuft("leaf", (0.4 * r, 0.7 * r, 0.1 * r), (0.4, 1, 0.3), 1.0 * r, 0.5 * r, 0.2, thick=0.12))
    onhead(m, blob("metal", (0, 0.3, 0.08), (1.02, 0.95, 1.05), seg=(5, 10), k=2.6, flat=-0.2, box=0.6) + join([tuft("plume" if i % 2 else "plume2", (0, 1.05, -0.45 + 0.24 * i), (0, 1, 0.15 + 0.22 * i), 1.75 - 0.1 * i, 0.5, 0.15, up=(1, 0, 0), thick=0.22) for i in range(6)]) + both(plate("leaf", [(0, -0.2), (0.9, 0.45), (1.1, 1.0), (0.1, 0.35)], (0.95, 0.2, 0.05), (0.8, 0, 0.6), (0, 1, 0), 0.04, 0.03, box=0.1)))
    hold(m, X.spear(4.6, "metal", "wood", "leaf", 1.8, 0.08, 1.7, "plume", "trim", "glow"), 8)
    inhand(m, (plate("bark", [(0, 1.5), (0.75, 0.9), (0.85, -0.2), (0.4, -1.2), (0, -1.6), (-0.4, -1.2), (-0.85, -0.2), (-0.75, 0.9)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="trim", edge_w=0.10, crown=0.15, box=0.8) + limb("glow", [(0, -1.2, -0.22), (0, 0.9, -0.24)], 0.05, n=4, box=0) + both(join([limb("glow", [(0, 0.1 + 0.3 * i, -0.24), (0.4, 0.45 + 0.3 * i, -0.2)], 0.04, n=4, box=0) for i in range(2)]))).move((-0.3, 0.1, -0.35)))
    W.cape(m, "leaf", None, 1.15, 0.7)
    erupt(m, trunk(m), ("glow", "plume2"), 9, 1.7, 0.42, "tuft", BACK, 4)
    rage(m, "glow", back=None)
    return m


@design("mid_skyisle")
def _(k):
    m = body(k, f1=(236, 244, 250), f2=(130, 176, 210), glow=(220, 255, 255), wind=(200, 240, 250))
    m.clear["wind"] = 0.35
    onhead(m, join([tuft("f1" if i % 2 else "f2", (sn(-60 + 20 * i) * 0.6, 0.75, 0.2), (sn(-60 + 20 * i) * 0.8, 1, 0.45), 2.0 - 0.15 * abs(i - 3), 0.36, 0.1, thick=0.14) for i in range(7)]))
    orbit(m, 6, 2.3, lambda p, i, a: tuft("f1" if i % 2 else "f2", p - A((cs(a), 0, -sn(a))) * 0.45, (cs(a), 0.25, -sn(a)), 1.2, 0.36, 0.1, thick=0.10), tilt=0.2)
    J = trunk(m)
    lo, hi = box(m, J)
    p = A((0, (lo[1] + hi[1]) / 2 - 0.3, 0.1))
    m.joint("Whirl2", J, p)
    m.add("Whirl2", limb("wind", [p + A((sn(24 * i) * (0.9 + 0.05 * i), -0.7 + 0.09 * i, cs(24 * i) * (0.9 + 0.05 * i))) for i in range(18)], [(0.03 + 0.20 * sn(10.5 * i), 0.05) for i in range(18)], n=4, sq=0, box=0.1), gear=True)
    m.add("Whirl2", limb("glow", [p + A((sn(24 * i + 120) * (1.3 + 0.07 * i), -1.0 + 0.16 * i, cs(24 * i + 120) * (1.3 + 0.07 * i))) for i in range(18)], [(0.03 + 0.24 * sn(10.5 * i), 0.05) for i in range(18)], n=4, sq=0, box=0.1), phase=2, gear=True)
    for q, d in skin(m, "WingR", 6, lambda p, d: p[0] * 0.25 + 0.3, 5, 0.6):
        m.pair("Wing", tuft("glow", q, (0.7, 0.3, 0.8), 1.1, 0.3, 0.1, thick=0.1), phase=2, gear=True)
    erupt(m, J, "glow", 7, 1.3, 0.34, "tuft", BACK, 3)
    return m


@design("mid_slime")
def _(k):
    m = body(k, glow=(220, 255, 200), pupil=(30, 60, 40), white=(250, 255, 240), jelly2=(130, 236, 160))
    J = trunk(m)
    bare(m)
    lo, hi = box(m, J)
    # one eye the size of a cartwheel, and it wobbles: a stack of three, each less sure than the last
    q = A((0, (lo[1] + hi[1]) / 2 + (hi[1] - lo[1]) * 0.12, lo[2] + 0.12))
    if "Look" not in m.joints:
        m.joint("Look", J, q)
    m.add("Look", blob("white", q, (0.78, 0.78, 0.36), seg=(6, 11), box=0.4) + blob("pupil", q - A((0, 0, 0.28)), (0.40, 0.46, 0.14), seg=(5, 9), box=0) + blob("white", q + A((0.15, 0.18, -0.42)), 0.09, seg=(3, 5), box=0), gear=True)
    p = A((0, hi[1] - 0.15, 0.1))
    m.joint("Sway1", J, p)
    m.add("Sway1", blob("jelly2", p + A((0.15, 0.55, 0)), (1.05, 0.75, 1.0), seg=(6, 10), k=2.3, box=0.9), gear=True)
    m.joint("Sway2", "Sway1", p + A((0.15, 1.1, 0)))
    m.add("Sway2", blob("jelly2", p + A((-0.05, 1.55, 0)), (0.66, 0.60, 0.64), seg=(5, 9), k=2.2, box=0.6) + blob("glow", p + A((-0.05, 1.6, -0.1)), 0.2, seg=(4, 6), box=0) + limb("jelly2", [p + A((-0.05, 2.0, 0)), p + A((0.2, 2.45, 0.05))], [0.16, 0.05], n=6, sq=0, box=0), gear=True)
    erupt(m, J, ("glow", "jelly2"), 11, 1.3, 0.45, "crystal", OUTW, 5)
    m.add("Look", limb("glow", [q + A((-0.9, 0.95, -0.1)), q + A((0, 0.62, -0.42)), q + A((0.9, 0.95, -0.1))], (0.16, 0.12), n=4, box=0) + ring("glow", q - A((0, 0, 0.1)), 0.92, 0.10, n=14, axis=(0, 0, 1)), phase=2, gear=True)
    return m


@design("mid_snowfield")
def _(k):
    m = body(k, fur=(250, 250, 255), fur2=(206, 218, 236), porcelain=(250, 248, 246), glow=(150, 236, 255), cloth=(176, 196, 226), trim=(196, 210, 230), ink=(60, 80, 130), ice=(160, 220, 255), hair=(236, 242, 252))
    drop(m)
    bare(m, "Head", "Cape")
    R_ = [-100 + 25 * i for i in range(9)]
    onhead(m, plate("porcelain", [(0, 1.0), (0.62, 0.65), (0.72, -0.05), (0.38, -0.85), (-0.38, -0.85), (-0.72, -0.05), (-0.62, 0.65)], (0, 0, -1.02), (1, 0, 0), (0, 1, 0), 0.05, 0.05, crown=0.16, box=0.3) + both(limb("ink", [(0.14, 0.10, -1.18), (0.48, 0.22, -1.12)], [0.05, 0.02], n=4, box=0) + limb("glow", [(0.36, -0.05, -1.16), (0.38, -0.55, -1.10)], [0.05, 0.02], n=4, box=0)) + blob("fur", (0, 0.28, 0.25), (1.15, 1.05, 1.05), seg=(5, 10), k=2.4, flat=-0.5, box=0.4) + join([tuft("fur", (sn(a), 0.25 + 0.75 * cs(a), -0.62), (sn(a), cs(a), -0.4), 0.55, 0.4, 0.2, thick=0.4) for a in R_]) + both(tuft("fur", (0.55, 1.05, 0.2), (0.35, 1, 0), 0.8, 0.5, 0.1, thick=0.3)))
    W.cape(m, "fur", None, 1.55, 0.3)
    W.collar(m, "fur", n=15, L=0.9, w=0.5, rows=2, spread=0.9, k=1.3)
    lo, hi = box(m, "Cape", True)
    m.add("Cape", join([tuft("fur2", (lo[0] + (hi[0] - lo[0]) * (i % 5 + 0.5) / 5, hi[1] - 0.6 - (hi[1] - lo[1]) * 0.27 * (i // 5), hi[2]), (0, -1, 0.35), 0.7, 0.5, 0.1, thick=0.3) for i in range(15)]), gear=True)
    hold(m, X.bow(4.2, "ice", "trim", "ice", 0.9, 0.10, 0.18, "glow"), 0)
    W.quiver(m, 1.2)
    rage(m, "glow", back="crystal", L=1.8, n=9, w=0.4)
    return m


@design("mid_starfall")
def _(k):
    m = body(k, star=(255, 250, 210), rock=(74, 70, 110), glow=(255, 250, 220), trail=(180, 190, 255))
    m.glow |= {"star", "trail"}
    J = trunk(m)
    lo, hi = box(m, J)
    # a fallen star inside a shell of night: rays through the chest, a tail of light behind
    q = A((0, (lo[1] + hi[1]) / 2 + 0.2, lo[2] - 0.05))
    m.joint("Pulse1", J, q)
    m.add("Pulse1", join([gem("star", q + A((sn(72 * i), cs(72 * i), 0)) * 0.42, 0.26, 1.25, 0.18, n=4, low=0.35, R=rotm("z", -72 * i), box=0.1) for i in range(5)]) + blob("star", q, 0.32, seg=(5, 7), box=0), gear=True)
    for i, (p, d) in enumerate(skin(m, J, 7, OUTW, 3, 0.6)):
        m.add(J, rock("rock", p + d * 0.05, 0.42, i, 3, 0.2, box=0.2), gear=True)
    for i in range(-2, 3):
        b = A((0.35 * i, hi[1] - 0.5 - 0.1 * abs(i), hi[2] - 0.1))
        m.add(J, limb("trail", [b, b + A((0.10 * i, 0.9, 0.9)), b + A((0.25 * i, 2.4 - 0.25 * abs(i), 1.3))], [(0.16, 0.10), (0.13, 0.08), 0.01], n=4, sq=0, mid=1, box=0.1), gear=True)
    m.add("Pulse1", join([spike("star", q + A((sn(30 * i), cs(30 * i), -0.1)) * 0.5, q + A((sn(30 * i), cs(30 * i), -0.25)) * (2.4 if i % 2 else 1.7), 0.14, n=4, box=0) for i in range(12)]), phase=2, gear=True)
    erupt(m, J, "star", 7, 1.9, 0.42, "crystal", BACK, 5)
    rage(m, "star", back=None)
    return m


@design("mid_stormpeak")
def _(k):
    m = body(k, bolt=(190, 236, 255), glow=(180, 236, 255), cloud=(150, 160, 190), white=(240, 246, 255))
    m.glow |= {"bolt"}
    lo, hi = box(m, "Body")
    # all its fur stands on end
    for i in range(9):
        z = lo[2] + 0.1 + (hi[2] - lo[2] - 0.2) * i / 8
        m.add("Body", both(join([spike("white" if (i + q) % 2 else "cloud", (x * hi[0] * 0.75, hi[1] - 0.15 - 0.25 * x, z), (x * hi[0] * 1.35, hi[1] + 0.85 - 0.35 * x, z + 0.15), 0.16, n=4, box=0.02) for q, x in enumerate((0.4, 1))])), gear=True)
    onhead(m, both(limb("bolt", [(0.35, 0.8, 0.1), (0.8, 1.6, 0.3), (0.55, 1.7, 0.45), (1.2, 2.9, 0.7)], [(0.10, 0.15), (0.09, 0.14), (0.08, 0.12), 0.02], n=4, sq=0, box=0.1)) + join([spike("white", (sn(a) * 0.8, cs(a) * 0.8, 0.1), (sn(a) * 1.6, cs(a) * 1.6, 0.15), 0.2, n=4, box=0) for a in range(-120, 121, 24)]))
    orbit(m, 4, 2.5, lambda p, i, a: gem("bolt", p, 0.17, 0.75, n=4, box=0.05) + limb("bolt", [p + A((0.1, 0.3, 0)), p + A((-0.12, 0.05, 0.05)), p + A((0.12, -0.1, -0.05)), p + A((-0.1, -0.4, 0))], 0.05, n=4, box=0), tilt=0.3)
    onback(m, "bolt", 8, 2.2, 0.34, "spike", 0.4, phase=2)
    cracks(m, "Body", "bolt", 7, 1.3, 0.10, OUTW, 3)
    for j in ("LegR1", "LegL1", "LegR2", "LegL2"):
        cracks(m, j, "bolt", 1, 0.9, 0.09, OUTW, 3)
    return m


@design("mid_subway")
def _(k):
    m = body(k, coat=(40, 48, 80), trim=(226, 190, 100), glow=(255, 232, 150), metal=(120, 124, 136), red=(190, 50, 50))
    drop(m)
    bare(m)
    W.shell(m, "coat", 0.0, 1.0, 0.08)
    F = m.F
    h = F["hip"]
    m.add(trunk(m), both(join([blob("trim", W.front(m, 0.85 - 0.2 * i, 0.28, 0.12), 0.065, seg=(3, 6), box=0) for i in range(4)])) + cloth("coat", [h + A((sn(a) * F["tw"] * 0.62, 0.15, -cs(a) * F["td"] * 0.75)) for a in range(25, 336, 31)], h[1] * 0.72, 0.25, 0.0, rows=3, trim="trim", trim_h=0.09, box=0.6), gear=True)
    neckruff(m, "coat", 11, 0.85, 0.5, back=1.3, lean=0.3)
    onhead(m, lathe("coat", [(0.42, 1.02), (0.75, 1.05), (1.05, 1.28), (1.15, 1.2)], n=12, box=0.7) + band("trim", (0, 0.58, 0), 1.03, 1.03, 0.18, 0.05, n=12, sq=0, box=0) + plate("dark", [(-0.8, 0), (0.8, 0), (0.6, 0.55), (-0.6, 0.55)], (0, 0.45, -0.92), (1, 0, 0), (0, -0.35, -1), 0.05, 0.03, box=0.1) + gem("trim", (0, 0.85, -1.12), 0.2, 0.3, 0.06, n=6, box=0))
    # a signal lamp, and a lever pulled off a train
    q, J = lefthand(m)
    lantern_on(m, J, q, 2.0, 0.35, "metal", "glow")
    hold(m, limb("metal", [(0, -0.8, 0), (0, 2.4, 0)], 0.10, n=6, box=0.5) + blob("red", (0, -0.95, 0), 0.22, seg=(5, 8), box=0.1) + block("metal", (0, 2.45, 0), (0.75, 0.42, 0.42), 0.06, box=0.3) + limb("trim", [(0.12, -0.3, 0.1), (0.12, 1.4, 0.1)], 0.04, n=4, box=0), 30)
    # hurt: headlights come on behind him
    lo, hi = box(m, trunk(m))
    p = A((1.25, hi[1] + 0.45, hi[2] + 0.3))
    m.add(trunk(m), both(lathe("metal", [(0, 0.35), (0.35, 0.62), (0.4, 0.60)], n=12, R=rotm("x", -90), at=p, box=0.2) + lathe("glow", [(0.32, 0.55), (0.42, 0.45)], n=12, R=rotm("x", -90), at=p, box=0) + limb("metal", [p, A((0.4, hi[1] - 0.4, hi[2]))], 0.10, n=5, box=0)), phase=2, gear=True)
    rage(m, "glow", back="crystal", L=1.2, n=6, w=0.3)
    return m


@design("mid_thornmaze")
def _(k):
    m = body(k, straw=(226, 200, 120), petal=(255, 180, 214), petal2=(255, 226, 236), cloth=(90, 130, 170), glow=(255, 200, 226), metal=(170, 176, 180), wood=(140, 104, 70), leaf=(120, 170, 80))
    PP = ("petal2", "petal")
    onhead(m, hatwide("straw", "cloth", 2.3, 0.7, 6) + join([gem(PP[(i + q) % 2], A((sn(72 * i) * 1.15, 0.92, -cs(72 * i) * 1.15)) + A((sn(72 * q), 0.1, cs(72 * q))) * 0.22, 0.17, 0.3, 0.12, n=5, box=0) for i in range(5) for q in range(5)]))
    # he prunes: shears as long as a man on one vine, blossoms on the rest
    for i in range(1, 6):
        j = "Tent%db" % i
        for p, d in skin(m, j, 2, UPW, 3 + i, 0.4):
            m.add(j, join([tuft(PP[q % 2], p, d * 0.6 + basis(d) @ A((sn(72 * q), 0.2, cs(72 * q))), 0.45, 0.32, 0.15, thick=0.15) for q in range(5)]), gear=True)
            m.add(j, spike("glow", p, p + d * 1.0, 0.16, n=4, box=0), phase=2, gear=True)
    l2, h2 = box(m, "Tent3b")
    p = A((0, (l2[1] + h2[1]) / 2 + 0.05, l2[2] + 0.1))
    g = blob("metal", p, 0.1, seg=(3, 6), box=0)
    for s in (1, -1):
        g = g + limb("wood", [p + A((s * 0.35, 0, 0.75)), p - A((s * 0.02, 0, 0))], 0.08, n=5) + plate("metal", [(-0.05, 0), (0.17, 0.15), (0.13, 1.25), (0.0, 1.75)], p + A((0, 0.03 * s, 0)), (s * 0.95, 0, 0.3), (s * 0.22, 0, -1), 0.04, 0.03, box=0.2)
    m.add("Tent3b", g, gear=True)
    neckruff(m, ("leaf", "petal"), 11, 0.9, 0.5, back=1.0, lean=0.9)
    erupt(m, "Body", ("glow", "petal"), 9, 1.5, 0.42, "tuft", UPW, 4)
    return m


@design("mid_throne")
def _(k):
    m = body(k, glow=(255, 96, 60), trim=(226, 160, 90), wing=(90, 20, 44), wing2=(170, 40, 60), metal=(84, 60, 74), cloth=(120, 24, 48))
    drop(m)
    bare(m, "Head")
    # never lifts the visor: one red slit; wings like a cloak; a blade he leans on
    onhead(m, blob("metal", (0, 0.1, 0), (1.05, 1.2, 1.1), seg=(6, 10), k=2.7, box=1.0) + limb("glow", [(-0.8, 0.22, -0.78), (0, 0.10, -1.16), (0.8, 0.22, -0.78)], 0.09, n=4, box=0) + join([plate("metal", [(-0.12, 0), (0.12, 0), (0.0, 1.5 - 0.3 * abs(x))], (x * 0.55, 0.95, 0.0), (0.2, 0, 1), (x * 0.25, 1, 0.1), 0.06, 0.05, edge="trim", box=0.1) for x in (-1.3, -0.65, 0, 0.65, 1.3)]))
    lo, hi = box(m, trunk(m))
    at = A((0.3, hi[1] - 0.35, hi[2] - 0.05))
    if "WingR" not in m.joints:
        m.jpair("Wing", trunk(m), at)
    B = [at, at + A((1.3, 1.6, 0.4)), at + A((2.6, 2.3, 0.7))]
    tips = [at + A(p) for p in ((3.5, 1.0, 0.8), (3.0, -0.8, 0.8), (2.0, -1.9, 0.7), (0.7, -2.2, 0.4))]
    g = limb("metal", B, [0.16, 0.13, 0.05], n=5, box=0.3) + spike("trim", B[1], B[1] + A((0, 0.7, 0)), 0.10, n=4, box=0)
    for i, t in enumerate(tips):
        g = g + limb("metal", [B[2] if i < 2 else B[1], t], [0.08, 0.02], n=4, box=0)
    pts = [B[2], tips[0], (tips[0] + tips[1]) / 2 + A((-0.35, 0.1, 0)), tips[1], (tips[1] + tips[2]) / 2 + A((-0.2, 0.35, 0)), tips[2], (tips[2] + tips[3]) / 2 + A((0, 0.4, 0)), tips[3], at, B[1]]
    u, v = unit(A((1, 0, 0.25))), A((0, 1, 0))
    m.pair("Wing", g + plate("wing", [((p - at) @ u, (p - at) @ v) for p in pts], at, u, v, 0.03, 0.02, edge="wing2", box=0.8), gear=True)
    hold(m, X.sword(4.2, 0.6, "metal", "trim", glow="glow"), 26)
    shoulders(m, pauldron("metal", "trim", 3, 1.3, 3, "metal"))
    rage(m, "glow", back="fire", L=1.6, n=8, w=0.38)
    m.pair("Wing", join([limb("glow", [B[1], lerp(B[1], t, 0.5) + A((0, 0.12, -0.08)), t], [0.04, 0.10, 0.02], n=4, box=0) for t in tips]), phase=2, gear=True)
    return m


@design("mid_tomb")
def _(k):
    m = body(k, linen=(226, 210, 170), linen2=(190, 170, 130), gold=(240, 196, 90), lapis=(50, 90, 160), glow=(255, 224, 130), metal=(200, 170, 110))
    drop(m)
    bare(m)
    # an empty suit wound in linen, and the sun for a face
    for J in m.order:
        if J in ("Torso", "ArmR", "ArmL", "ForeR", "ForeL", "LegR", "LegL", "ShinR", "ShinL"):
            l2, h2 = box(m, J)
            c = (l2 + h2) / 2
            n = 4 if J == "Torso" else 2
            for i in range(n):
                m.add(J, band("linen" if i % 2 else "linen2", (c[0], l2[1] + (h2[1] - l2[1]) * (0.2 + 0.7 * i / n), c[2]), (h2[0] - l2[0]) * 0.52, (h2[2] - l2[2]) * 0.52, (h2[1] - l2[1]) * 0.17, 0.05, n=10, sq=0.2, R=euler(z=14 * (1 if i % 2 else -1), x=5), box=0.1), gear=True)
    q = A(m.F["wr"])
    m.pair(armj(m), tuft("linen", q, (0.6, -1, 0.5), 1.3, 0.26, 0.2, thick=0.08) + tuft("linen2", q, (0.2, -1, 0.9), 1.0, 0.22, 0.2, thick=0.08), gear=True)
    disc(m, "gold", 1.05, 0.05, -0.85, 14, 0.75, 0.09)
    onhead(m, lathe("gold", [(0, 1.0), (0.14, 0.92), (0.24, 0.5)], n=14, R=rotm("x", -90), at=(0, 0.05, -0.85), box=0.4) + both(blob("dark", (0.34, 0.18, -1.06), (0.2, 0.09, 0.05), seg=(3, 7), box=0) + blob("glow", (0.34, 0.18, -1.11), (0.10, 0.05, 0.04), seg=(3, 5), box=0)) + limb("lapis", [(-0.3, -0.42, -1.06), (0, -0.5, -1.08), (0.3, -0.42, -1.06)], 0.05, n=4, box=0) + block("lapis", (0, -0.95, -0.95), (0.24, 0.75, 0.22), 0.03, box=0))
    broadcollar(m, ("gold", "lapis", "gold"))
    hold(m, limb("gold", [(0, -1.8, 0), (0, 1.6, 0)], 0.09, n=6, box=0.5) + limb("lapis", [(0, 1.5, 0), (0, 2.5, 0), (-0.45, 3.0, 0), (-0.85, 2.6, 0)], [0.10, 0.10, 0.10, 0.05], n=6, box=0.1) + plate("metal", [(0, 0), (0.6, 0.3), (0.75, 1.4), (0.2, 1.7)], (0, 1.5, 0), (0, 0, -1), (0, 1, 0), 0.05, 0.05, edge="gold", box=0.4), 14)
    rage(m, "glow", back="fire", L=1.7, n=8, w=0.4)
    disc(m, "glow", 1.6, 0.05, -0.75, 14, 1.1, 0.06, style="shard", phase=2)
    return m


@design("mid_toybox")
def _(k):
    m = body(k, red=(206, 50, 50), blue=(50, 80, 160), brass=(236, 196, 90), white=(248, 244, 236), glow=(255, 236, 150), wood=(150, 106, 66), black=(40, 38, 48), cheek=(240, 140, 130), face=(246, 214, 180))
    drop(m)
    bare(m)
    # tin, and very proud: a shako twice his head, a drum, brass on both shoulders, a key in his back
    W.shell(m, "red", 0.0, 1.0, 0.09, sq=0.2)
    onhead(m, blob("face", (0, -0.1, 0), (0.98, 0.98, 0.98), seg=(6, 10), box=0.5) + lathe("black", [(0.35, 1.05), (0.42, 1.0), (1.95, 1.15), (2.05, 1.05)], n=13, box=1.0) + plate("black", [(-0.8, 0), (0.8, 0), (0.55, 0.6), (-0.55, 0.6)], (0, 0.38, -0.9), (1, 0, 0), (0, -0.2, -1), 0.05, 0.03, box=0.1) + gem("brass", (0, 1.2, -1.12), 0.42, 0.62, 0.1, n=8, box=0.1) + tuft("white", (0, 1.9, -0.75), (0, 1, 0), 1.3, 0.42, 0.05, thick=0.7) + tuft("red", (0, 2.6, -0.75), (0, 1, 0), 0.8, 0.40, 0.05, thick=0.7) + both(lathe("cheek", [(0, 0.2), (0.03, 0.18)], n=8, R=rotm("x", -90), at=(0.55, -0.25, -0.86), box=0) + blob("black", (0.32, 0.05, -0.96), (0.10, 0.15, 0.05), seg=(3, 6), box=0)) + limb("black", [(-0.42, -0.35, -0.98), (0, -0.28, -1.06), (0.42, -0.35, -0.98)], 0.07, n=4, box=0) + limb("brass", [(-0.9, 0.3, -0.35), (0, -1.05, -0.62), (0.9, 0.3, -0.35)], 0.05, n=4, box=0))
    f = lambda u, x, o=0.1: W.front(m, u, x, o)  # noqa: E731
    m.add(trunk(m), join([limb("brass", [f(0.9 - 0.2 * i, -0.7), f(0.86 - 0.2 * i, 0, 0.14), f(0.9 - 0.2 * i, 0.7)], 0.05, n=4, box=0) for i in range(4)]) + limb("white", [f(1.0, -0.8), f(0.5, 0, 0.2), f(0.1, 0.8)], (0.16, 0.05), n=4, box=0) + limb("white", [f(1.0, 0.8), f(0.5, 0, 0.2), f(0.1, -0.8)], (0.16, 0.05), n=4, box=0), gear=True)
    shoulders(m, lambda r: lathe("brass", [(0, 1.0 * r), (0.15 * r, 0.95 * r), (0.35 * r, 0.5 * r)], n=11, at=(0.2 * r, 0.45 * r, 0), box=0.3) + join([limb("brass", [(0.2 * r + sn(30 * i) * 0.95 * r, 0.42 * r, cs(30 * i) * 0.95 * r), (0.2 * r + sn(30 * i) * 1.05 * r, -0.25 * r, cs(30 * i) * 1.0 * r)], 0.07 * r, n=4, box=0) for i in range(12)]))
    m.add(trunk(m), (lathe("blue", [(-0.45, 0.72), (0.45, 0.72)], n=14, box=0.8) + lathe("white", [(0.44, 0.68), (0.47, 0.66)], n=14, box=0.1) + ring("brass", (0, 0.42, 0), 0.74, 0.06, n=14) + ring("brass", (0, -0.42, 0), 0.74, 0.06, n=14) + join([limb("white", [(sn(36 * i) * 0.74, 0.38, cs(36 * i) * 0.74), (sn(36 * i + 18) * 0.74, -0.38, cs(36 * i + 18) * 0.74)], 0.03, n=3, box=0) for i in range(10)])).turn(euler(x=18)).move(f(0.12, 0, 0.75)), gear=True)
    stick = limb("wood", [(0, -0.3, 0), (0, 1.6, 0)], 0.07, n=6) + blob("white", (0, 1.75, 0), 0.22, seg=(5, 7), box=0.1)
    hold(m, stick, 30)
    inhand(m, stick.turn(euler(x=-45, z=-15)))
    p = W.rear(m, 0.6, 0, 0.05)
    m.joint("Whirl1", trunk(m), p)
    m.add("Whirl1", limb("brass", [p, p + A((0, 0, 0.9))], 0.10, n=6) + both(ring("brass", p + A((0.45, 0, 1.15)), 0.36, 0.12, n=10, axis=(0, 1, 0), box=0.2)), gear=True)
    rage(m, "glow", back="crystal", L=1.3, n=7, w=0.26)
    m.add(trunk(m), X.cracks([[f(1.0, 0.5, 0.18), f(0.7, 0.2, 0.22), f(0.6, 0.55, 0.2), f(0.3, 0.3, 0.2)]], 0.09, "glow") + join([cog("brass", f(0.75, 0.25, 0.2) + A((0.3 * i, 0.25 * i, -0.2)), 0.3 - 0.06 * i, 8, 0.08, (0.2, 0.2, 1)) for i in range(3)]), phase=2, gear=True)
    return m


@design("mid_warcamp")
def _(k):
    m = body(k, coat=(120, 40, 40), black=(44, 40, 46), trim=(226, 180, 90), bone=(238, 228, 202), metal=(130, 126, 130), glow=(255, 110, 66), leather=(96, 66, 48), wood=(120, 86, 58))
    drop(m)
    bare(m, "Head")
    # a peaked cap, a whistle, a megaphone made of a horn, a swagger stick like a fence post
    onhead(m, lathe("coat", [(0.45, 0.95), (0.72, 0.98), (1.15, 1.45), (1.28, 1.35)], n=12, box=0.8) + band("black", (0, 0.6, 0), 0.97, 0.97, 0.22, 0.05, n=12, sq=0, box=0) + plate("black", [(-0.85, 0), (0.85, 0), (0.6, 0.6), (-0.6, 0.6)], (0, 0.48, -0.85), (1, 0, 0), (0, -0.4, -1), 0.05, 0.03, box=0.1) + X.skull("bone", (0, 0.95, -1.25), 0.26))
    f = lambda u, x, o=0.12: W.front(m, u, x, o)  # noqa: E731
    m.add(trunk(m), limb("leather", [f(1.0, 0.75), f(0.5, 0, 0.1), f(0.05, -0.75)], (0.15, 0.05), n=4, box=0) + limb("trim", [f(0.95, -0.4), f(0.6, 0, 0.18), f(0.95, 0.4)], 0.04, n=4, box=0) + lathe("trim", [(-0.14, 0.10), (0.14, 0.10)], n=7, R=rotm("z", 90), at=f(0.55, 0, 0.22), box=0) + join([gem("trim", f(0.85 - 0.16 * (i // 3), 0.35 + 0.18 * (i % 3)), 0.09, 0.2, 0.05, n=5, box=0) for i in range(6)]), gear=True)
    q, J = lefthand(m)
    e = q + A((0.05, 0.35, -1.4))
    m.add(J, limb("bone", [q + A((0, 0.05, 0.25)), q + A((0, 0.15, -0.5)), e], [0.10, 0.24, 0.62], n=10, sq=0, cap=(0.2, 0), box=0.7) + ring("trim", e, 0.64, 0.06, n=10, axis=(0, -0.2, 1)) + ring("trim", q + A((0, 0.15, -0.5)), 0.27, 0.05, n=9, axis=(0, -0.2, 1)), gear=True)
    hold(m, X.club(2.8, 0.34, "wood", "metal", 9, 4, "trim"), 34)
    shoulders(m, pauldron("coat", "trim", 2, 1.15))
    rage(m, "flame", back="fire", L=1.7, n=8, w=0.4)
    m.add(J, X.fire(e, 1.4, 0.5, 4, lean=(0, 0, -0.7)), phase=2, gear=True)
    return m

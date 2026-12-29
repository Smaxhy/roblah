"""THE CLASSES' OWN MOUNTS (Hunter/Rides.KIN: every class but the Mage, who flies): a beast with a saddle
and reins, the young one first, the great one later. Built from the families' own bodies, then dressed.
Drawn like the rides: a stud a unit, the ground at 0, the rider's middle over x = 0, z = 0."""
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
from math import cos, radians, sin
import mk_wear as W
from mk_kinds import design, new
import mk_kinds as mk
from mk_fam_beasts import bear, bigtail, cat, mane, over, plates, stripes
from mk_fam_kin1 import deer, rack
from mk_fam_rides import reins
from mk_fam_wolves import wolf

sn, cs = (lambda a: sin(radians(a))), (lambda a: cos(radians(a)))

MOUNTS = dict(
    mount_sabre=("sabre_cat", "Sabre Cat", "b0824e", "704c2c", "ffc85a"),
    mount_tiger=("thunder_tiger", "Storm Tiger", "e09a4a", "2c2c3c", "a0e0ff"),
    mount_panther=("dusk_panther", "Dusk Panther", "3e3a52", "605880", "d8a0ff"),
    mount_shade=("dusk_panther", "Night Panther", "24222e", "7a4cff", "c89cff"),
    mount_bear=("cave_bear", "Mountain Bear", "7c5a42", "967658", "ffd27a"),
    mount_warbear=("cave_bear", "Iron Bear", "565e70", "d2a95a", "9fe0ff"),
    mount_wolf=("dire_wolf", "Grey Runner", "7c7e88", "c4beba", "ffd66e"),
    mount_moonwolf=("moon_wolf", "Moon Runner", "dfe6f6", "9cb8e6", "9fe0ff"),
    mount_hart=("duskcrown_stag", "White Hart", "ece4d4", "c4a862", "b6f0c8"),
    mount_dawnhart=("duskcrown_stag", "Dawn Hart", "fbf2de", "f0cc70", "ffe9a0"),
)
for i_, (kd, nm, c_, a_, e_) in MOUNTS.items():
    mk.BOSSES[i_] = dict(id=i_, group="ride", kind=kd, name=nm, pal=dict(c="#" + c_, a="#" + a_, e="#" + e_), pieces=[], rank=0)


def wrap(m, slot, z0, z1, a, out=0.06, thick=0.06, nz=4, na=9):
    """a cloth laid over its back: from a degrees left to a degrees right, on the skin all the way"""
    rings = []
    for i in range(nz + 1):
        z = lerp(z0, z1, i / nz)
        deg = [-a + 2 * a * q / (na - 1) for q in range(na)]
        rings.append([over(m, z, d, out + thick) for d in deg] + [over(m, z, d, out - 0.05) for d in reversed(deg)])
    n = 2 * na
    V = [q for r in rings for q in r]
    F = [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for k in range(nz) for i in range(n)]
    # (its two ends: an arch's own strip, not a wall across it)
    F += [[i, i + 1, n - 2 - i, n - 1 - i][::-1] for i in range(na - 1)] + [[nz * n + q for q in (i, i + 1, n - 2 - i, n - 1 - i)] for i in range(na - 1)]
    v = np.array(V)
    q = F[na // 2]
    if np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])[1] < 0:  # (outward at the top)
        F = [f[::-1] for f in F]
    g = G(V, F, [slot] * len(F), [1.0] * len(F))
    g.boxes = []
    return g


def tack(m, k=1.0, z=0.05, mw=1.0, jewel=None, pad=0.0):
    """a blanket, a saddle with a pommel and a high back, stirrups, a bridle and the reins"""
    F = m.F
    m.add("Body", wrap(m, "cloth", z - 0.92 * k, z + 1.0 * k, 88, 0.03 + pad, 0.05), gear=True)
    for q in (z - 0.92 * k, z + 1.0 * k):
        m.add("Body", wrap(m, "trim", q - 0.07, q + 0.07, 90, 0.05 + pad, 0.06, nz=1), gear=True)
    m.add("Body", wrap(m, "leather", z - 0.60 * k, z + 0.62 * k, 62, 0.09 + pad, 0.07, nz=3), gear=True)
    m.add("Body", wrap(m, "leather", z - 0.16, z + 0.02, 122, 0.05 + pad, 0.06, nz=1, na=13), gear=True)  # (the girth)
    t = over(m, z, 0, 0.10 + pad)
    seat = limb("leather", [t + A((0, 0.40 * k, -0.74 * k)), t + A((0, 0.20 * k, -0.52 * k)), t + A((0, 0.05, -0.10 * k)), t + A((0, 0.08, 0.32 * k)), t + A((0, 0.34 * k, 0.66 * k)), t + A((0, 0.56 * k, 0.78 * k))],
                [(0.10, 0.09), (0.24, 0.16), (0.42, 0.16), (0.50, 0.16), (0.44, 0.13), (0.24, 0.07)], n=8, sq=0.15, box=0)
    seat = seat + blob("trim", t + A((0, 0.46 * k, -0.78 * k)), (0.12, 0.13, 0.12), seg=(4, 7), box=0)
    seat = seat + limb("trim", [t + A((x * k, 0.60 * k - 0.35 * x * x, 0.80 * k)) for x in (-0.34, -0.18, 0, 0.18, 0.34)], [0.03, 0.05, 0.055, 0.05, 0.03], n=5, box=0)
    seat.boxes = [(t + A((0, 0.16, 0.05)), np.eye(3), A((0.9, 0.34, 1.5 * k)), "leather", 0.6, "Block")]
    m.add("Body", seat, gear=True)
    for s in (1, -1):
        p0, p1 = over(m, z + 0.10, s * 64, 0.17), over(m, z + 0.10, s * 100, 0.16)
        m.add("Body", limb("leather", [p0, p1], (0.09, 0.03), n=4, box=0, ref=(0, 0, 1)) + ring("metal", p1 - A((0, 0.20, 0)), 0.20, 0.04, n=8, axis=(0, 0, 1)), gear=True)
    F["seat"] = t
    c, r = F["headc"], F["headr"]
    if "Neck" in m.joints:
        return reins(m)
    # the bridle: over the nose (the jaw stays free), up the cheeks, behind the ears
    mz = c + A((0, -0.06 * r, -0.52 * r))
    p = lerp(mz, F["muzzle"], 0.42)
    w, h = 0.44 * r * mw, 0.36 * r
    nose = [p + A((sn(a) * w, cs(a) * h - 0.01, 0)) for a in (-105, -65, -25, 25, 65, 105)]
    m.add("Head", limb("leather", nose, (0.035, 0.085 * r), n=4, box=0, ref=(0, 0, 1)), gear=True)
    for s in (1, -1):
        a0, a1, a2 = p + A((s * w, -0.02 * r, 0.02)), c + A((s * 0.86 * r, 0.02 * r, -0.12 * r)), c + A((s * 0.52 * r, 0.80 * r, 0.44 * r))
        m.add("Head", limb("leather", [a0, a1, a2], (0.035, 0.07 * r), n=4, box=0, ref=(0, 0, 1)) + ring("metal", a0 + A((s * 0.03, -0.02, 0)), 0.11 * r, 0.03, n=7, axis=(1, 0, 0)), gear=True)
        m.add("Body", limb("leather", [a0 + A((s * 0.04, 0, 0)), lerp(a0, t, 0.5) + A((s * (0.62 + 0.1 * r), 0.10, 0)), t + A((s * 0.12, 0.52 * k, -0.74 * k))], 0.032, n=4, mid=2, box=0), gear=True)
    m.add("Head", limb("leather", [c + A((x * r, (0.92 - 0.3 * x * x) * r, 0.42 * r)) for x in (-0.52, -0.2, 0.2, 0.52)], (0.07 * r, 0.03), n=4, box=0), gear=True)
    if jewel:
        m.add("Head", gem(jewel, p + A((0, h + 0.05 * r, -0.02)), 0.09 * r, 0.22 * r, n=5, box=0), gear=True)
    return m


def finish(m, k, root, up):
    m.scaled(k)
    m.root, m.rootY = root, up
    return m


@design("mount_sabre")
def _(k):
    m = new(k, hair=(110, 74, 46), skin2=(238, 212, 164), claw=(236, 226, 200), accent=(112, 76, 44), cloth=(150, 48, 44), trim=(206, 164, 84), leather=(92, 58, 40))
    cat(m, 0.70, tail_=0, L=2.75, W_=1.24, H=1.40, legw=0.50, leg=1.60, hump=0.30, chest=1.18, hips=0.88, nr=0.52, head=dict(muzzle=0.72, fangs=3.2, eark=0.45, brow=1.15))
    stripes(m, "accent", (-0.95, 0.85, 1.1), 0.11)
    mane(m, "skin2", 0.7, 1, 11)
    tack(m)
    return finish(m, 1.42, (2, 2, 4), 2.6)


@design("mount_tiger")
def _(k):
    m = new(k, hair=(250, 238, 200), skin2=(252, 242, 218), claw=(240, 236, 226), glow=(160, 224, 255), accent=(40, 40, 54), cloth=(52, 60, 112), trim=(226, 188, 98), leather=(70, 48, 40), metal=(196, 202, 216))
    m.glow |= {"glow"}
    cat(m, 0.70, L=3.0, W_=1.20, H=1.36, legw=0.48, leg=1.72, tail_=2.1, head=dict(muzzle=0.62, fangs=1.7, cheek="hair", eark=0.6), tip="accent")
    stripes(m, "accent", (-1.1, -0.8, 0.95, 1.2), 0.11, 14, 115)
    mane(m, "hair", 1.1, 2, 13)
    F = m.F
    tack(m, k=1.08)
    # (a plate on its brow and its breast, runes of storm along the flanks)
    c, r = F["headc"], F["headr"]
    m.add("Head", plate("trim", [(-0.34 * r, 0.5 * r), (0.34 * r, 0.5 * r), (0.2 * r, -0.4 * r), (0, -0.9 * r), (-0.2 * r, -0.4 * r)], c + A((0, 0.56 * r, -0.62 * r)), (-1, 0, 0), (0, 0.42, 0.91), 0.07, box=0) + gem("glow", c + A((0, 0.62 * r, -0.70 * r)), 0.13 * r, 0.34 * r, n=5, box=0), gear=True)
    for s in (1, -1):
        m.add("Body", limb("glow", [over(m, z, s * a, 0.03) for z, a in ((-1.25, 60), (-1.05, 92), (-0.90, 62), (-0.78, 96))], [0.02, 0.055, 0.055, 0.01], n=4, sq=0, box=0))
        m.add("Body", limb("glow", [over(m, z, s * a, 0.03) for z, a in ((0.95, 58), (1.08, 90), (1.20, 62), (1.32, 86))], [0.02, 0.055, 0.055, 0.01], n=4, sq=0, box=0))
    return finish(m, 1.46, (2, 2, 4), 2.75)


@design("mount_panther")
def _(k):
    m = new(k, skin=(62, 58, 82), hair=(38, 35, 52), skin2=(104, 96, 134), claw=(190, 190, 208), cloth=(74, 36, 96), trim=(176, 168, 196), leather=(44, 38, 50))
    cat(m, L=3.1, H=1.12, W_=1.02, leg=1.66, legw=0.40, tail_=2.6)
    tack(m, k=0.94)
    return finish(m, 1.46, (2, 2, 4), 2.6)


@design("mount_shade")
def _(k):
    m = new(k, skin=(38, 34, 50), hair=(24, 22, 34), skin2=(66, 56, 92), claw=(206, 180, 255), rune=(176, 120, 255), cloth=(60, 30, 104), trim=(196, 170, 236), leather=(30, 27, 38), flame=(150, 92, 240))
    m.glow |= {"rune", "flame"}
    cat(m, L=3.2, H=1.16, W_=1.06, leg=1.74, legw=0.42, tail_=2.9, tip="flame", head=dict(cheek="hair"))
    F = m.F
    # (a mane and heels of dark fire, lines of light over the shoulder and the hip)
    for i in range(5):
        z = F["zf"] + 0.10 - 0.12 * i
        m.add("Body", tuft("flame", over(m, F["zf"] + 0.1, -40 + 20 * i, -0.04), (0.25 * (i - 2), 0.7, 1), 0.9, 0.34, 0.25, thick=0.3))
    for s in (1, -1):
        for zz in ((-1.22, -1.02, -0.86), (0.92, 1.10, 1.26)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 48, 0.03), over(m, zz[1], s * 84, 0.03), over(m, zz[2], s * 54, 0.03)], [0.02, 0.06, 0.01], n=4, sq=0, box=0))
    tack(m, k=0.98)
    return finish(m, 1.48, (2, 2, 4), 2.7)


@design("mount_bear")
def _(k):
    m = new(k, hair=(94, 68, 50), skin2=(172, 134, 98), claw=(226, 212, 180), cloth=(56, 88, 74), trim=(196, 158, 84), leather=(98, 64, 42))
    bear(m, hump=0.42, W_=1.62, H=1.62, L=2.75, leg=1.42, legw=0.60, shag=0.9)
    tack(m, k=1.12, z=0.10, mw=1.12, pad=0.10)
    return finish(m, 1.34, (2, 2, 4), 2.6)


@design("mount_warbear")
def _(k):
    m = new(k, hair=(70, 78, 94), skin2=(150, 160, 178), claw=(220, 226, 236), cloth=(40, 58, 104), trim=(222, 182, 96), leather=(66, 48, 42), metal=(150, 160, 178), glow=(150, 224, 255))
    m.glow |= {"glow"}
    bear(m, hump=0.46, W_=1.70, H=1.70, L=2.85, leg=1.52, legw=0.64, shag=1.0, head=dict(brow=1.2))
    plates(m, "metal", "trim", (-1.02, 1.05, 1.35), 74)
    F = m.F
    c, r = F["headc"], F["headr"]
    m.add("Head", plate("metal", [(-0.55 * r, 0.6 * r), (0.55 * r, 0.6 * r), (0.38 * r, -0.4 * r), (0, -1.0 * r), (-0.38 * r, -0.4 * r)], c + A((0, 0.60 * r, -0.56 * r)), (-1, 0, 0), (0, 0.40, 0.92), 0.09, box=0) + gem("glow", c + A((0, 0.68 * r, -0.70 * r)), 0.14 * r, 0.36 * r, n=5, box=0), gear=True)
    tack(m, k=1.16, z=0.10, mw=1.12, pad=0.10)
    return finish(m, 1.38, (2, 2, 4), 2.75)


@design("mount_wolf")
def _(k):
    m = new(k, hair=(104, 106, 118), skin2=(206, 200, 196), claw=(76, 72, 76), cloth=(70, 96, 58), trim=(188, 160, 100), leather=(100, 70, 46))
    wolf(m, 1.0, back=None, L=2.85, W_=1.16, H=1.32, leg=1.80, legw=0.42)
    tack(m, k=0.98)
    return finish(m, 1.40, (2, 2, 4), 2.7)


@design("mount_moonwolf")
def _(k):
    m = new(k, hair=(238, 243, 255), skin2=(250, 251, 255), claw=(120, 140, 180), rune=(140, 206, 255), cloth=(46, 66, 120), trim=(206, 216, 236), leather=(64, 58, 72))
    m.glow |= {"rune"}
    wolf(m, 1.25, back=None, L=3.0, W_=1.18, H=1.34, leg=1.98, legw=0.42, head=dict(eark=1.15))
    F = m.F
    c, r = F["headc"], F["headr"]
    # (a crescent on its brow, lines of moonlight over shoulder and hip)
    m.add("Head", limb("rune", [c + A((sn(a) * 0.42 * r, (0.36 + 0.34 * (1 - cs(a))) * r, -(0.92 - 0.40 * (1 - cs(a))) * r)) for a in (-80, -40, 0, 40, 80)], [0.01, 0.05 * r, 0.075 * r, 0.05 * r, 0.01], n=4, sq=0, box=0))
    for s in (1, -1):
        for zz in ((-1.18, -0.98, -0.82), (0.92, 1.08, 1.24)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 50, 0.03), over(m, zz[1], s * 88, 0.03), over(m, zz[2], s * 56, 0.03)], [0.02, 0.055, 0.01], n=4, sq=0, box=0))
    tack(m, k=1.02)
    return finish(m, 1.44, (2, 2, 4), 2.85)


@design("mount_hart")
def _(k):
    m = deer(k, 1.24, 1.26, L=2.65, leg=2.05, hs=0.44, skin=(238, 230, 214), skin2=(255, 250, 240), horn=(206, 176, 120), hair=(252, 248, 238), cloth=(70, 128, 96), trim=(206, 170, 90), leather=(118, 82, 56), hoof=(110, 92, 76))
    rack(m, 4, 1.0, 1.25, r=0.11)
    F = m.F
    for i in range(6):
        p = lerp(F["head"], F["headc"], 0.08 + 0.17 * i) + A((0, 0.05, 0.30 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.3, 1), 0.66 - 0.05 * i, 0.32, 0.3, thick=0.5))
    m.add("Tail", tuft("hair", F["tail"], (0, -0.2, 1), 0.8, 0.34, 0.3, thick=0.6))
    tack(m)
    return finish(m, 1.18, (2, 2, 4), 2.6)


@design("mount_dawnhart")
def _(k):
    m = deer(k, 1.40, 1.45, L=2.85, leg=2.2, hs=0.46, skin=(252, 244, 226), skin2=(255, 253, 246), horn=(248, 206, 110), glow=(190, 255, 214), rune=(150, 240, 190), hair=(255, 240, 200), cloth=(44, 112, 92), trim=(240, 200, 104), leather=(110, 74, 48), hoof=(206, 166, 90))
    m.glow |= {"rune"}
    t, P = rack(m, 6, 1.25, 1.6, r=0.13)
    F = m.F
    c = F["headc"]
    for i in range(7):
        p = lerp(F["head"], c, 0.05 + 0.15 * i) + A((0, 0.05, 0.34 - 0.02 * i))
        m.add("Neck", tuft("hair", p, (0, 0.4, 1), 1.0 - 0.06 * i, 0.38, 0.45, thick=0.5))
    for i in range(3):
        m.add("Tail", tuft("hair", F["tail"], (0.24 * (i - 1), -0.1, 1), 1.5, 0.32, 0.5, thick=0.5))
    # (leaves of light on the horns, a band of flowers round the neck)
    for i, p in enumerate(P[:6]):
        for s in (1, -1):
            m.add("Head", gem("rune", A((s * abs(p[0]), p[1] - 0.10, p[2])), 0.07, 0.24, n=4, box=0))
    m.add("Neck", band("trim", F["head"] + A((0, 0.30, -0.05)), 0.50, 0.56, 0.22, 0.07, n=10, sq=0, R=rotm("x", 14), box=0), gear=True)
    for s in (1, -1):
        for zz in ((-1.15, -0.98, -0.80), (0.95, 1.10, 1.25)):
            m.add("Body", limb("rune", [over(m, zz[0], s * 50, 0.03), over(m, zz[1], s * 88, 0.03), over(m, zz[2], s * 58, 0.03)], [0.02, 0.055, 0.01], n=4, sq=0, box=0))
    tack(m, k=1.1)
    return finish(m, 1.20, (2, 2, 4), 2.7)

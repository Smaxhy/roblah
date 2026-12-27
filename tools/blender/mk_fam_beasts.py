"""everything on four legs: wolves, bears, boars, great cats, hounds, basilisks, drakes, shellbacks"""
import math
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_fam_folk2 import bonehead, reptile
from mk_fam_wolves import wolf
from mk_kinds import design, new


# ── what a beast wears ───────────────────────────────────────────────────────
def over(m, z, a, out=0.0):
    """a point on the trunk: z along it, a degrees round from the top (+ right)"""
    y, rx, ry = m.F["section"](z)
    t = math.radians(a)
    return A((math.sin(t) * (rx + out), y + math.cos(t) * (ry + out), z))


def stripes(m, slot="accent", zs=(-0.5, -0.1, 0.3, 0.7), w=0.10, a0=20, a1=105, t=0.035):
    for z in zs:
        P = [over(m, z + 0.05 * math.sin(i), a0 + (a1 - a0) * i / 3, 0.015) for i in range(4)]
        g = limb(slot, P, [(w * 0.9, t), (w, t), (w * 0.8, t), (0.02, t)], n=5, sq=0, cap=(0.2, 0), box=0, ref=(0, 0, 1))
        m.add("Body", g + g.mirror())
    return m


def ridge(m, slot="bone", z0=-0.9, z1=0.9, n=7, L=0.55, r=0.14, lean=0.5, x=0, taper=0.3, flat=1.0, box=0.35):
    for i in range(n):
        u = i / max(1, n - 1)
        z = z0 + (z1 - z0) * u
        k = 1 - taper * abs(2 * u - 0.7)
        for s in ((1, -1) if x else (0,)):
            p = over(m, z, x * s, -0.05)
            m.add("Body", spike(slot, p, p + unit(A((math.sin(math.radians(x * s)), 1, lean))) * L * k, r * k, n=5, flat=flat, ref=(0, 0, 1), box=box))
    return m


def plates(m, slot="metal", trim="trim", zs=(-0.8, -0.35, 0.1, 0.55), a=78, fat=0.06, rivets=True):
    """bands of armour over the back"""
    for i, z in enumerate(zs):
        n = 6
        L = []
        for q, o in ((z - 0.24, fat * 0.4), (z - 0.18, fat + 0.05), (z + 0.22, fat + 0.02)):
            L.append([over(m, q, -a + 2 * a * j / n, o) for j in range(n + 1)])
        V = L[0] + L[1] + L[2]
        F_ = []
        S = []
        for r in range(2):
            for j in range(n):
                p = r * (n + 1) + j
                F_.append([p, p + 1, p + n + 2, p + n + 1])
                S.append(trim if r == 0 else slot)
        v = np.array(V)
        q = F_[n]
        nn = np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]])
        if nn @ (v[q].mean(0) - A((0, m.F["y"], v[q].mean(0)[2]))) < 0:
            F_ = [f[::-1] for f in F_]
        g = G(V, F_ + [f[::-1] for f in F_[n:]], S + ["dark"] * n, [1.0 + 0.08 * (j % 2) for j in range(2 * n)] + [0.8] * n)
        y, rx, ry = m.F["section"](z)
        g.boxes = [(A((0, y + ry * 0.55, z)), np.eye(3), A((rx * 1.9, ry * 1.1, 0.4)), slot, 0.8, "Block")]
        m.add("Body", g, gear=True)
        if rivets:
            for s in (1, -1):
                m.add("Body", blob("trim", over(m, z + 0.02, s * a * 0.72, fat + 0.05), 0.055, seg=(3, 5), box=0), gear=True)
    return m


def mane(m, slot="hair", k=1.0, rows=2, n=12, seed=3, neck=0.55, w=0.46):
    F = m.F
    n0, n1 = F["n0"], F["head"]
    d = unit(n0 - n1 + A((0, -0.25, 0.25)))
    r = F["nr"]
    m.add("Body", ruff(slot, lerp(n0, n1, neck), r * 1.12, r * 1.2, d, n, 0.95 * k, w * k ** 0.5, 0.42, axis=n1 - n0, rows=rows, droop=0.10, seed=seed))
    return m


def crystals_(m, slot="ice", n=6, L=0.8, w=0.22, seed=2, x=28, z0=-0.7, z1=0.6):
    for i in range(n):
        z = z0 + (z1 - z0) * i / max(1, n - 1)
        a = x * (1 if i % 2 else -1)
        p = over(m, z, a, -0.08)
        m.add("Body", crystals(slot, p, (math.sin(math.radians(a)) * 0.8, 1, 0.35), 3, L * (1 - 0.3 * abs(2 * i / max(1, n - 1) - 0.6)), w, 0.4, seed + i, k=5))
    return m


def frostlegs(m, slot="ice"):
    F = m.F
    for j, z in (("Leg*1", F["zf"]), ("Leg*2", F["zb"])):
        x = F["W"] * 0.40
        m.pair(j, crystals(slot, (x + 0.10, F["y"] + 0.15, z), (0.9, 0.9, 0.3), 3, 0.5, 0.16, 0.5, 4, k=5))
    return m


def beard_ice(m, L=0.4, n=5):
    p = m.F["muzzle"] if "muzzle" in m.F else m.F["face"]
    m.add("Jaw", teeth("ice", [p + A((-0.2, -0.22, 0.1)), p + A((0.2, -0.22, 0.1))], (0, -1, 0), L, 0.07, n))
    return m


def sparks(m, slot="glow"):
    """forks of lightning that stand off the back"""
    for i, (z, a) in enumerate(((-0.6, 30), (-0.1, -34), (0.4, 28), (0.8, -20))):
        p = over(m, z, a, 0)
        o = unit(p - A((0, m.F["y"], z)))
        q = p + o * 0.35 + A((0, 0, 0.18))
        r = q + o * 0.30 - A((0, 0, 0.14))
        m.add("Body", limb(slot, [p, q, r, r + o * 0.45 + A((0, 0, 0.12))], [0.07, 0.055, 0.05, 0.012], n=4, sq=0, box=0.1))
    return m


def bigtail(m, slot, L=1.6, r=0.14, tip=None, n=2, up=0.12, tuft_=None, fat=1.0):
    B.tail(m, "Body", m.F["tail"], (0, -0.2, 1), n=n, L=L / n, r=r, slot=slot, up=up, tip=tip, taper=0.72 * fat)
    if tuft_:
        F = m.F
        for i in range(5):
            m.add(F["tailjoint"], tuft(tuft_, F["tailtip"] - F["taildir"] * 0.15, F["taildir"] + A((math.cos(i * 1.26), math.sin(i * 1.26), 0)) * 0.4, 0.55, 0.26, 0.1))
    return m


# ── wolves ───────────────────────────────────────────────────────────────────
@design("dire_wolf")
def _(k):
    m = new(k, hair=(58, 52, 60), skin2=(150, 140, 138), claw=(60, 54, 58), bone=(226, 214, 190))
    wolf(m, 1.15, hs=0.74, W_=1.35, H=1.55, legw=0.46, chest=1.25, L=2.7, hump=0.35, leg=1.55, head=dict(muzzle=1.0, fangs=1.35, brow=1.2))
    ridge(m, "bone", -0.95, 0.9, 7, 0.55, 0.13)
    F = m.F
    m.pair("Leg*1", spike("bone", (F["W"] * 0.45, F["y"] * 0.75, F["zf"] + 0.1), (F["W"] * 0.75, F["y"] * 0.9, F["zf"] + 0.5), 0.10) + spike("bone", (F["W"] * 0.45, F["y"] * 0.95, F["zf"] + 0.1), (F["W"] * 0.8, F["y"] * 1.2, F["zf"] + 0.5), 0.12))
    return m


@design("frost_wolf")
def _(k):
    m = new(k, hair=(236, 244, 252), skin2=(240, 246, 252), ice=(150, 212, 248), claw=(150, 190, 220))
    wolf(m, 1.25, hs=0.70, L=2.9, W_=1.25, H=1.5, leg=1.45, legw=0.44, neck=(0.45, 0.80), hump=0.30, back=None, head=dict(muzzle=1.15, ears="back", eark=0.8))
    # it carries its own winter: a crest of ice from neck to hip, a goat's horns, fangs that reach its chest
    crystals_(m, "ice", 8, 1.55, 0.30, x=16, z0=-0.95, z1=1.05)
    c, r = m.F["headc"], m.F["headr"]
    g = horn("ice", [c + A((0.34, 0.55, -0.05)) * r, c + A((0.62, 1.35, 0.35)) * r, c + A((0.95, 1.75, 1.25)) * r, c + A((1.15, 1.35, 2.05)) * r], 0.24 * r, 0.03, n=6, mid=2, rings=0.1)
    m.add("Head", g + g.mirror())
    p = m.F["muzzle"] if "muzzle" in m.F else m.F["face"]
    f = horn("ice", [p + A((0.17, -0.02, 0.22)), p + A((0.20, -0.48, 0.10)), p + A((0.17, -0.92, 0.24))], 0.10, 0.01, n=5, mid=1)
    m.add("Head", f + f.mirror())
    frostlegs(m)
    return m


@design("wolf_alpha")
def _(k):
    m = new(k, hair=(150, 146, 150), skin2=(170, 160, 156), claw=(50, 46, 50), cloth=(120, 40, 36))
    wolf(m, 1.7, hs=0.72, W_=1.30, H=1.5, legw=0.44, neck=(0.80, 0.55), chest=1.25, hump=0.25, head=dict(muzzle=0.98, fangs=1.2, eark=1.1))
    mane(m, "hair", 1.35, 2, 13, neck=0.25)
    F = m.F
    # a dead hunter's collar and skulls on a cord; one ear torn
    c = lerp(F["n0"], F["head"], 0.40)
    m.add("Body", ring("leather", c, F["nr"] * 1.42, 0.09, n=10, axis=unit(F["head"] - F["n0"]), w=0.13), gear=True)
    for i in range(3):
        m.add("Body", X.skull("bone", c + A(((i - 1) * 0.34, -F["nr"] * 1.35, -0.42 + 0.12 * abs(i - 1))), 0.18), gear=True)
    m.add("Head", limb("gum", [F["headc"] + A((0.40, 0.34, -0.36)), F["headc"] + A((0.40, -0.06, -0.38))], [(0.06, 0.05)] * 2, n=4, box=0))
    return m


@design("storm_wolf")
def _(k):
    m = new(k, hair=(94, 108, 146), skin2=(150, 168, 200), glow=(178, 224, 255), claw=(180, 220, 255))
    wolf(m, 1.1, hs=0.62, L=2.95, leg=1.80, legw=0.34, head=dict(muzzle=1.1, ears="back", eark=1.15))
    sparks(m)
    h = m.F["headc"]
    m.add("Head", limb("glow", [h + A((0, 0.42, -0.3)), h + A((0.05, 0.72, 0.05)), h + A((-0.05, 0.80, 0.30)), h + A((0.02, 1.15, 0.62))], [0.06, 0.05, 0.05, 0.01], n=4, box=0.2))
    return m


@design("moon_wolf")
def _(k):
    m = new(k, hair=(232, 238, 252), skin2=(238, 242, 252), glow=(196, 214, 255), claw=(170, 180, 210))
    wolf(m, 1.5, hs=0.68, L=2.85, leg=1.85, W_=1.15, neck=(0.95, 0.45), head=dict(muzzle=1.05, eark=1.35))
    mane(m, "hair", 1.5, 3, 13, neck=0.45)
    F = m.F
    h = F["headc"]
    m.add("Head", ring("glow", h + A((0, 1.05, 0.15)), 0.55, 0.075, n=14, axis=(0, 0.1, 1), arc=(200, 520 - 180), m=4, box=0.3))  # the crescent between its ears
    for i in range(3):
        m.add("Tail2", tuft("hair", F["tail"] + A((0, 0.15, 1.2 + 0.2 * i)), ((i - 1) * 0.5, 0.5 - 0.2 * i, 1), 1.0, 0.34, 0.1))
    return m


@design("glass_hound")
def _(k):
    m = new(k, hair=(142, 212, 232), skin2=(120, 170, 210), ice=(170, 240, 248), claw=(180, 240, 250), glow=(166, 246, 243))
    wolf(m, 0, hs=0.66, L=2.8, leg=1.80, legw=0.30, W_=0.90, back=None, tail_=None, fur=None, head=dict(muzzle=1.2, ears=None, fangs=1.2))
    F = m.F
    h = F["headc"]
    for s in (1, -1):
        m.add("Head", gem("ice", h + A((s * 0.38, 0.85, 0.25)), 0.32, 1.3, 0.16, n=4, R=euler(z=-s * 18, x=22)))
    for i in range(7):  # (a mane and a back of glass blades)
        z = F["zf"] - 0.45 + i * 0.34
        p = lerp(F["n0"], F["head"], 0.6 - 0.3 * i) if i < 2 else over(m, z, 0, 0)
        m.add("Body", gem("ice", p + A((0, 0.35, 0.10)), 0.34, 1.15 - 0.09 * i, 0.12, n=4, R=euler(x=34)))
    B.tail(m, "Body", F["tail"], (0, 0.3, 1), n=2, L=0.75, r=0.13, up=0.05)
    m.add("Tail2", gem("ice", F["tailtip"] + A((0, 0.15, 0.25)), 0.36, 1.1, 0.14, n=4, R=euler(x=60)))
    return m


@design("winter_packlord")
def _(k):
    m = new(k, hair=(186, 218, 244), skin2=(150, 180, 208), ice=(160, 226, 252), horn=(214, 230, 240), claw=(200, 230, 245))
    wolf(m, 1.6, hs=0.80, W_=1.42, H=1.62, legw=0.48, L=2.85, leg=1.75, neck=(0.90, 0.55), hump=0.35, chest=1.28, head=dict(muzzle=0.98, fangs=1.5, brow=1.25))
    mane(m, "hair", 1.7, 3, 14, neck=0.35, w=0.5)
    h = m.F["headc"]
    g = horn("ice", [h + A((0.30, 0.55, 0.10)), h + A((0.75, 1.15, 0.35)), h + A((1.15, 1.85, 0.20)), h + A((1.0, 2.5, -0.10))], 0.17, n=5, mid=1)
    for i in range(3):
        g = g + spike("ice", h + A((0.70 + 0.2 * i, 1.10 + 0.42 * i, 0.32 - 0.08 * i)), h + A((0.75 + 0.25 * i, 1.65 + 0.42 * i, -0.30)), 0.10, n=4, box=0)
    m.add("Head", g + g.mirror())
    crystals_(m, "ice", 5, 1.0, 0.26, x=22, z0=-0.3, z1=0.9)
    return m


# ── bears ────────────────────────────────────────────────────────────────────
def bear(m, hs=0.72, fur="hair", hump=0.55, shag=1.0, head=None, **o):
    a = dict(L=2.6, W_=1.75, H=1.75, leg=1.25, legw=0.62, chest=1.10, hips=1.04, waist=1.02, neck=(0.22, 0.72), nr=0.62, hump=hump, hock=0.14, claws="claw", paw="claw", stance=0.34, thigh=1.15)
    a.update(o)
    B.quad(m, **a)
    h = dict(r=hs, muzzle=0.80, mw=1.12, ears="round", wide=1.08, eslant=14, brow=1.0, eyek=0.85, fangs=1.0)
    h.update(head or {})
    H.beast(m, **h)
    F = m.F
    t = F["tail"]
    m.joint("Tail", "Body", t)
    m.add("Tail", blob(fur or "skin", t + A((0, 0, 0.08)), (0.22, 0.24, 0.24), seg=(4, 6)))
    if fur and shag:
        for i in range(8):  # (the shag of the shoulders, and under the chest)
            a_ = -84 + 24 * i
            m.add("Body", tuft(fur, over(m, F["zf"] + 0.15, a_, -0.03), unit(over(m, F["zf"], a_) - A((0, F["y"], F["zf"]))) * 0.5 + A((0, -0.1, 1)), 0.75 * shag, 0.55, 0.12))
        for s in (1, -1):
            for i in range(3):
                m.add("Body", tuft(fur, over(m, -0.5 + 0.55 * i, s * 100, -0.05), (s * 0.15, -1, 0.35), 0.5 * shag, 0.5, 0.0))
    return m


@design("cave_bear")
def _(k):
    m = new(k, hair=(76, 56, 44), skin2=(150, 118, 88), claw=(214, 200, 168), moss=(96, 124, 62))
    bear(m, hump=0.75, W_=1.9)
    F = m.F
    for z, a, r in ((-0.6, 0, 0.62), (0.05, 24, 0.5), (0.6, -14, 0.55)):
        p = over(m, z, a, 0.0)
        m.add("Body", blob("moss", p, (r, 0.16, r * 0.9), seg=(4, 8), jag=0.12, seed=int(a) + 3, box=0.2))
    import mk_wear as W
    m.add("Body", W.mushrooms(over(m, 0.1, 30, 0), 0.9, 3, cap="accent", stem="skin2"))
    return m


@design("ice_bear")
def _(k):
    m = new(k, hair=(236, 242, 250), skin2=(206, 218, 232), claw=(110, 128, 150))
    bear(m, hs=0.62, hump=0.10, W_=1.5, H=1.6, L=2.9, leg=1.35, neck=(0.35, 1.25), nr=0.52, head=dict(muzzle=1.05, mw=0.95))
    return m


@design("ice_bear_alpha")
def _(k):
    m = new(k, hair=(240, 246, 252), skin2=(206, 222, 238), claw=(130, 200, 240), ice=(150, 216, 250))
    bear(m, hs=0.82, hump=0.80, W_=1.95, H=1.95, legw=0.72, neck=(0.35, 0.80), head=dict(fangs=1.5, muzzle=0.9))
    crystals_(m, "ice", 7, 1.15, 0.30, z0=-0.8, z1=0.9)
    mane(m, "hair", 1.3, 2, 12, w=0.55)
    beard_ice(m, 0.5)
    frostlegs(m)
    m.add("Head", limb("gum", [m.F["headc"] + A((0.50, 0.38, -0.36)), m.F["headc"] + A((0.50, -0.10, -0.40))], [(0.07, 0.05)] * 2, n=4, box=0))
    return m


@design("snowdrift_cub")
def _(k):
    m = new(k, hair=(244, 247, 252), skin2=(214, 224, 236), claw=(140, 156, 176))
    bear(m, hs=0.80, hump=0.0, W_=1.35, H=1.35, L=1.75, leg=0.85, legw=0.50, neck=(0.42, 0.42), nr=0.56, head=dict(muzzle=0.58, eark=1.25, eyek=1.35, fangs=0.5, eslant=2))
    mane(m, "hair", 0.75, 1, 11)
    return m


@design("rimeback_bear")
def _(k):
    m = new(k, hair=(190, 206, 226), skin2=(176, 194, 216), claw=(150, 200, 230), ice=(140, 206, 244))
    bear(m, hs=0.72, hump=0.45, W_=1.75)
    # (a mountain ridge of ice, tallest at the shoulders, that shows from any side)
    ridge(m, "ice", -0.95, 1.0, 7, 1.55, 0.30, 0.35, box=3)
    ridge(m, "ice", -0.8, 0.8, 5, 0.95, 0.22, 0.35, x=38, box=0.6)
    return m


@design("aurora_bear")
def _(k):
    m = new(k, hair=(52, 62, 88), skin2=(96, 112, 150), claw=(170, 255, 214), glow=(120, 255, 200), rune=(150, 170, 255))
    bear(m, hs=0.66, hump=0.30, W_=1.55, H=1.65, leg=1.45, legw=0.54)
    for i, z in enumerate((-0.7, -0.35, 0.0, 0.35, 0.7)):  # (curtains of light that stand up from its back)
        P = [over(m, z, 0, -0.03) + A((0.16 * math.sin(i * 1.9), 0, 0))]
        g = plate("glow" if i % 2 else "rune", [(-0.16, 0), (0.16, 0), (0.12, 0.75 + 0.2 * (i % 3)), (-0.04, 1.05 + 0.2 * (i % 3)), (-0.13, 0.55)], P[0], (0.25, 0, 1), (0.10 * (-1) ** i, 1, 0.15), 0.02, 0.02, box=0.2)
        m.add("Body", g)
    stripes(m, "glow", (-0.75, -0.25, 0.25, 0.75), 0.07, 25, 95)
    return m


@design("hoarfrost_bear")
def _(k):
    m = new(k, hair=(150, 178, 214), skin2=(200, 216, 234), claw=(140, 220, 255), ice=(130, 206, 250), metal=(120, 140, 170), trim=(170, 220, 250))
    bear(m, hs=0.76, hump=0.60, W_=1.9, H=1.8, legw=0.70)
    mane(m, "ice", 1.0, 2, 11, w=0.36)
    h = m.F["headc"]
    m.add("Head", crystals("ice", h + A((0, 0.55, 0.15)), (0, 1, 0.3), 6, 0.85, 0.22, 0.6, 5, k=5))
    for q, z in (("1", m.F["zf"]), ("2", m.F["zb"])):  # (gauntlets of ice)
        m.pair("Shin*" + q, crystals("ice", (m.F["W"] * 0.42, 0.75, z + 0.05), (0.8, 0.5, 0.2), 4, 0.55, 0.20, 0.7, 7, k=5))
    return m


# ── boars ────────────────────────────────────────────────────────────────────
def boar(m, hs=0.70, tusk=1.0, bristle="hair", stripes_=False, **o):
    a = dict(L=2.1, W_=1.25, H=1.45, leg=0.85, legw=0.34, chest=1.18, hips=0.86, waist=0.98, neck=(0.02, 0.55), nr=0.62, hump=0.50, hock=0.14, claws=None, paw="hoof", stance=0.34, pawslot="dark")
    a.update(o)
    B.quad(m, **a)
    F = m.F
    h = F["head"] + A((0, 0.02, -0.30)) * 1.0
    k = hs
    m.F.update(headc=h, headr=k, crown=h + A((0, 0.8 * k, 0)))
    e = h + A((0, -0.42 * k, -1.45 * k))
    g = limb("skin", [h + A((0, 0.05 * k, 0.60 * k)), h + A((0, 0.12 * k, -0.05 * k)), lerp(h, e, 0.55) + A((0, 0.05 * k, 0)), e], [(0.62 * k, 0.76 * k), (0.72 * k, 0.78 * k), (0.42 * k, 0.46 * k), (0.32 * k, 0.32 * k)], n=9, sq=0.2, cap=(0.4, 0))
    g = g + lathe("skin2", [(0, 0.34 * k), (0.12 * k, 0.40 * k), (0.18 * k, 0.32 * k)], n=9, R=rotm("x", -90) @ rotm("x", 0), at=e, box=0.3)
    for s in (1, -1):
        g = g + blob("dark", e + A((s * 0.13 * k, 0.02 * k, -0.18 * k)), (0.07 * k, 0.10 * k, 0.05 * k), seg=(3, 6), box=0)
        g = g + limb("skin", [h + A((s * 0.20 * k, 0.32 * k, -0.78 * k)), h + A((s * 0.50 * k, 0.46 * k, -0.42 * k)), h + A((s * 0.62 * k, 0.40 * k, 0.05 * k))], [0.08 * k, 0.14 * k, 0.06 * k], n=5, box=0, tone=0.9)
        g = g + ear("s") if False else g
        q = H.ear("skin", "skin2", h + A((0.48 * k, 0.60 * k, 0.12 * k)), h + A((0.95 * k, 1.10 * k, 0.10 * k)), 0.40 * k)
        g = g + (q if s > 0 else q.mirror())
        T = [e + A((s * 0.26 * k, -0.16 * k, 0.30 * k)), e + A((s * 0.56 * k * tusk ** 0.4, -0.20 * k, -0.06 * k)), e + A((s * 0.70 * k * tusk ** 0.5, 0.20 * k * tusk, -0.26 * k)), e + A((s * 0.56 * k * tusk ** 0.5, 0.66 * k * tusk, -0.20 * k))]
        g = g + horn("bone", T, 0.13 * k * tusk ** 0.4, 0.015, n=5, mid=1)
    g = g + eyes(h + A((0.46 * k, 0.24 * k, -0.52 * k)), 0.28 * k, 0.18 * k, 20, out=0.9)
    m.add("Head", g)
    j = h + A((0, -0.35 * k, -0.30 * k))
    m.joint("Jaw", "Head", j)
    m.add("Jaw", limb("skin2", [j, lerp(j, e, 0.6) + A((0, -0.22 * k, 0)), e + A((0, -0.34 * k, 0.12 * k))], [(0.40 * k, 0.20 * k), (0.30 * k, 0.15 * k), (0.18 * k, 0.10 * k)], n=7, sq=0.3, cap=(0.2, 0.4), box=0.5))
    if bristle:
        for i in range(8):
            z = F["zf"] - 0.30 + i * 0.26
            p = over(m, max(z, F["zf"]), 0, -0.06) if z > F["zf"] else over(m, F["zf"], 0, -0.06) + A((0, -0.05, z - F["zf"]))
            m.add("Body", tuft(bristle, p, (0, 1, 0.55), 0.62 - 0.045 * i, 0.26, 0.0, up=(1, 0, 0), thick=0.6))
    B.tail(m, "Body", F["tail"], (0, -0.4, 1), n=2, L=0.28, r=0.06, up=0.5)
    m.add("Tail2", tuft("hair", F["tailtip"], (0, 0.2, 1), 0.3, 0.16, 0.2))
    return m


@design("wild_boar")
def _(k):
    return boar(new(k, hair=(58, 42, 34), skin2=(150, 104, 88)))


@design("razorback")
def _(k):
    m = new(k, hair=(38, 28, 26), skin2=(130, 86, 74))
    boar(m, 0.76, 1.75, None, L=2.5, W_=1.05, H=1.35, leg=1.25, legw=0.30, hump=0.75)
    ridge(m, "bone", -1.0, 0.9, 9, 0.90, 0.13, 0.65)
    return m


@design("ironhide_boar")
def _(k):
    m = new(k, hair=(44, 44, 50), skin2=(120, 116, 118), metal=(136, 140, 152), trim=(90, 94, 106))
    boar(m, 0.78, 1.25, None, W_=1.55, H=1.6, legw=0.44, leg=0.80)
    plates(m, "metal", "trim", (-0.75, -0.30, 0.15, 0.60))
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", plate("metal", [(-0.42 * r, 0.55 * r), (0.42 * r, 0.55 * r), (0.30 * r, -0.55 * r), (0, -0.80 * r), (-0.30 * r, -0.55 * r)], h + A((0, 0.42 * r, -0.72 * r)), (-1, 0, 0), (0, 0.72, 0.70), 0.06, 0.06, edge="trim", edge_w=0.1) + spike("metal", h + A((0, 0.40 * r, -0.95 * r)), h + A((0, 1.05 * r, -1.55 * r)), 0.18 * r, n=5), gear=True)
    return m


@design("bristle_piglet")
def _(k):
    m = new(k, hair=(110, 74, 52), skin2=(214, 160, 136))
    boar(m, 0.72, 0.45, "hair", L=1.45, W_=1.05, H=1.05, leg=0.62, legw=0.24, hump=0.12)
    stripes(m, "accent", (-0.35, 0.0, 0.35), 0.09, 18, 80)
    return m


# ── great cats ───────────────────────────────────────────────────────────────
def cat(m, hs=0.58, head=None, tail_=1.9, tip="hair", **o):
    a = dict(L=2.9, W_=0.98, H=1.12, leg=1.42, legw=0.36, chest=1.08, hips=0.94, waist=0.72, neck=(0.42, 0.50), nr=0.40, hump=0.10, hock=0.22, claws="claw", stance=0.36, back=-0.05)
    a.update(o)
    B.quad(m, **a)
    h = dict(r=hs, muzzle=0.52, mw=1.15, ears="wolf", eark=0.55, eslant=26, eyek=1.15, fangs=1.1, wide=1.04)
    h.update(head or {})
    H.beast(m, **h)
    if tail_:
        B.tail(m, "Body", m.F["tail"], (0, -0.35, 1), n=3, L=tail_ / 3, r=0.13, up=0.22, taper=0.88, slot="skin")
        F = m.F
        m.add(F["tailjoint"], blob(tip, F["tailtip"], (0.13, 0.13, 0.24), seg=(4, 6), box=0.3))
    elif tail_ == 0:
        m.joint("Tail", "Body", m.F["tail"])
        m.add("Tail", limb("skin", [m.F["tail"], m.F["tail"] + A((0, 0.05, 0.42))], [0.13, 0.14], n=6))
    return m


@design("dusk_panther")
def _(k):
    m = new(k, skin=(58, 54, 74), hair=(34, 32, 46), skin2=(96, 88, 122), claw=(170, 170, 190))
    cat(m, L=3.1, H=1.02, tail_=2.6)
    m.pair("Leg*2", blob("skin", (m.F["W"] * 0.34, m.F["y"] + 0.05, m.F["zb"]), (0.22, 0.42, 0.42), seg=(4, 7), box=0))
    return m


@design("sabre_cat")
def _(k):
    m = new(k, hair=(96, 66, 42), skin2=(232, 206, 158), claw=(90, 70, 50), accent=(112, 76, 44))
    cat(m, 0.70, tail_=0, L=2.6, W_=1.30, H=1.45, legw=0.50, leg=1.25, hump=0.40, chest=1.22, hips=0.84, nr=0.52, head=dict(muzzle=0.72, fangs=3.6, eark=0.45, brow=1.15))
    stripes(m, "accent", (-0.65, -0.3, 0.05, 0.4, 0.75), 0.11)
    mane(m, "skin2", 0.6, 1, 10)
    return m


@design("thunder_tiger")
def _(k):
    m = new(k, hair=(246, 232, 190), skin2=(250, 240, 214), claw=(180, 230, 255), glow=(160, 224, 255), accent=(44, 44, 60))
    cat(m, 0.68, L=3.1, W_=1.18, H=1.30, legw=0.44, leg=1.55, head=dict(muzzle=0.62, fangs=1.6, cheek="hair", eark=0.6), tip="accent")
    stripes(m, "accent", (-0.95, -0.6, -0.25, 0.1, 0.45, 0.8), 0.10, 14, 115)
    mane(m, "hair", 1.15, 2, 13)
    sparks(m)
    h = m.F["headc"]
    for i in range(3):
        m.add("Head", limb("accent", [h + A((-0.22 + 0.1 * i, 0.50 + 0.06 * i, -0.45 + 0.18 * i)), h + A((0.22 - 0.1 * i, 0.50 + 0.06 * i, -0.45 + 0.18 * i))], [(0.05, 0.05)] * 2, n=4, box=0))
    return m


@design("scrub_wildcat")
def _(k):
    m = new(k, hair=(130, 100, 70), skin2=(226, 202, 164), claw=(80, 60, 44), accent=(110, 78, 50))
    cat(m, 0.68, L=1.95, W_=0.86, H=0.95, leg=1.05, legw=0.28, neck=(0.42, 0.36), tail_=1.3, head=dict(muzzle=0.42, eark=0.95, eyek=1.4, fangs=0.7, cheek="hair"), tip="accent")
    mane(m, "hair", 0.62, 1, 11)
    for i in range(5):
        z = -0.6 + 0.3 * i
        m.add("Body", tuft("hair", over(m, z, 0, -0.04), (0, 0.9, 0.8), 0.42, 0.24, 0.0))
    return m


@design("bamboo_lynx")
def _(k):
    m = new(k, hair=(84, 104, 58), skin2=(238, 240, 198), claw=(60, 80, 40), accent=(76, 98, 48), leaf=(120, 170, 70))
    cat(m, 0.64, tail_=0, L=2.45, leg=1.65, legw=0.34, H=1.05, hips=1.08, head=dict(muzzle=0.50, eark=1.35, cheek="skin2", eyek=1.25))
    h, r = m.F["headc"], m.F["headr"]
    for s in (1, -1):  # (tufts on the tips of its ears)
        m.add("Head", tuft("hair", h + A((s * 0.70 * r, 1.75 * r, 0.24 * r)), (s * 0.3, 1, 0.1), 0.75 * r, 0.16 * r, 0.0))
    stripes(m, "accent", (-0.55, -0.15, 0.25, 0.65), 0.09)
    for i in range(6):
        p = over(m, -0.6 + 0.25 * i, (-1) ** i * 12, -0.03)
        m.add("Body", tuft("leaf", p, ((-1) ** i * 0.5, 1, 0.5), 0.7, 0.2, 0.15, thick=0.15))
    return m


@design("giant_rat")
def _(k):
    m = new(k, hair=(70, 62, 58), skin2=(206, 150, 146), claw=(214, 190, 180))
    B.quad(m, L=1.75, W_=0.95, H=0.98, leg=0.55, legw=0.26, chest=0.92, hips=1.20, waist=1.06, neck=(0.10, 0.45), nr=0.40, hump=0.0, back=0.22, hock=0.18, stance=0.36, pawslot="skin2")
    H.beast(m, r=0.52, muzzle=1.05, mw=0.72, ears="big", fangs=0.5, eslant=6, nose="gum", eyek=1.1)
    F = m.F
    me = F["muzzle"]
    m.add("Head", block("bone", me + A((0, -0.17, -0.02)), (0.13, 0.20, 0.06), 0.02, box=0))
    for s in (1, -1):
        for i in range(3):
            m.add("Head", limb("bone", [me + A((s * 0.10, 0.0, 0.05)), me + A((s * 0.52, 0.10 - 0.10 * i, 0.12))], [0.013, 0.004], n=3, box=0))
    for i in range(6):
        m.add("Body", tuft("hair", over(m, -0.4 + 0.22 * i, 0, -0.03), (0, 0.6, 1), 0.36, 0.26, 0.05))
    B.tail(m, "Body", F["tail"], (0, -0.35, 1), n=4, L=0.52, r=0.10, up=0.12, slot="skin2", taper=0.78)
    return m


# ── hounds ───────────────────────────────────────────────────────────────────
def hound(m, heads=1, fire=1.0, hs=0.60, glow="glow", head=None, **o):
    a = dict(L=2.55, W_=1.08, H=1.22, leg=1.60, legw=0.36, chest=1.20, hips=0.80, waist=0.58, neck=(0.62, 0.50), nr=0.40, hump=0.05, hock=0.24, claws="claw", stance=0.38)
    a.update(o)
    B.quad(m, **a)
    F = m.F
    h = dict(r=hs, muzzle=0.98, mw=1.12, ears="wolf", eark=0.80, brow=1.15, eslant=22, fangs=1.2)
    h.update(head or {})
    n1 = F["head"]
    if heads == 1:
        H.beast(m, **h)
    else:
        w = F["W"]
        spots = [(-0.52, 0.0), (0.52, 0.0)] if heads == 2 else [(0, 0.28), (-0.66, -0.05), (0.66, -0.05)]
        n0 = F["n0"]
        for i, (x, y) in enumerate(spots):
            J = "Head" + ("" if i == 0 else str(i + 1))
            p = n1 + A((x * w * 1.15, y, 0.10 * abs(x)))
            if i or heads == 2:
                m.add("Body", limb("skin", [n0 + A((x * w * 0.5, 0, 0)), lerp(n0, p, 0.5) + A((x * 0.1, 0.05, 0)), p], [(F["nr"] * 1.2, F["nr"] * 1.4), (F["nr"] * 1.0, F["nr"] * 1.15), (F["nr"] * 0.9, F["nr"] * 0.95)], n=8, sq=0.1, cap=(0.2, 0.2)))
            if i:
                m.joint(J, "Body", p)
            else:
                m.joints["Head"]["at"] = p
            keep = (F.get("headc"), F.get("headr"), F.get("crown"))
            H.beast(m, c=p, J=J, **{**h, "r": hs * (1 if i == 0 or heads == 2 else 0.88)})
            if i:
                F["headc"], F["headr"], F["crown"] = keep
    # embers: cracks along the ribs, a mane and spine of fire
    for z in (-0.35, 0.0, 0.32):
        for s in (1, -1):
            P = [over(m, z + 0.06 * i, s * (35 + 26 * i), 0.015) for i in range(4)]
            m.add("Body", limb(glow, P, [(0.03, 0.03), (0.055, 0.03), (0.05, 0.03), (0.01, 0.02)], n=4, sq=0, cap=(0, 0), box=0, ref=(0, 0, 1)))
    if fire:
        for i in range(6):
            z = F["zf"] - 0.35 + 0.30 * i
            p = over(m, max(z, F["zf"]), 0, -0.05) + A((0, 0, min(0, z - F["zf"])))
            m.add("Body", X.fire(p, (0.75 - 0.06 * i) * fire, 0.20 * fire, 1, lean=(0, 0, 0.8)))
    B.tail(m, "Body", F["tail"], (0, 0.1, 1), n=2, L=0.65, r=0.12, up=0.15)
    if fire:
        m.add("Tail2", X.fire(F["tailtip"], 0.7 * fire, 0.2 * fire, 3, lean=(0, 0, 0.7)))
    return m


@design("ember_hound")
def _(k):
    return hound(new(k, skin=(62, 46, 44), skin2=(96, 58, 48), glow=(255, 126, 46), claw=(40, 30, 30)))


@design("twinhead_hound")
def _(k):
    m = new(k, skin=(60, 44, 44), skin2=(100, 56, 46), glow=(255, 120, 40), claw=(36, 28, 28), metal=(110, 104, 110))
    hound(m, 2, 0.85, 0.60, W_=1.40, H=1.35, legw=0.44)
    F = m.F
    m.add("Body", ring("metal", F["n0"] + A((0, 0.05, 0.05)), F["W"] * 0.62, 0.10, n=11, axis=(0, 0.35, -1), w=0.16), gear=True)
    for i in range(7):
        a = math.radians(-90 + 60 * (i - 3) * 0.9 + 180)
        p = F["n0"] + A((math.cos(a - 1.57) * F["W"] * 0.68, math.sin(a - 1.57) * F["W"] * 0.62, 0))
        m.add("Body", spike("metal", p, p + unit(p - F["n0"]) * 0.35 + A((0, 0, -0.1)), 0.10), gear=True)
    return m


@design("threehead_hound")
def _(k):
    m = new(k, skin=(50, 40, 42), skin2=(92, 52, 44), glow=(255, 116, 40), claw=(230, 210, 180), hair=(40, 32, 34))
    hound(m, 3, 1.15, 0.64, W_=1.65, H=1.6, legw=0.52, leg=1.65, L=2.75, nr=0.44, head=dict(fangs=1.6, brow=1.3))
    F = m.F
    m.add("Body", ruff("hair", F["n0"] + A((0, 0.05, 0.1)), F["W"] * 0.50, 0.70, A((0, 0.1, 1)), 13, 1.1, 0.5, 0.5, axis=(0, 0.3, -1), rows=2, seed=5))
    ridge(m, "bone", -0.4, 1.0, 5, 0.6, 0.15)
    return m


@design("grave_hound")
def _(k):
    from mk_fam_dead import ribs
    m = new(k, bone=(226, 218, 196), skin=(96, 100, 106), skin2=(84, 88, 96), claw=(200, 196, 176), glow=(120, 200, 255), hair=(70, 78, 92))
    B.quad(m, L=2.45, W_=0.86, H=1.0, leg=1.55, legw=0.24, chest=0.55, hips=0.60, waist=0.30, neck=(0.62, 0.55), nr=0.22, hock=0.24, slot="bone", belly="bone", claws="claw", stance=0.42)
    F = m.F
    y = F["y"]
    for i in range(5):  # (its ribs)
        z = F["zf"] + 0.05 + 0.27 * i
        r = 0.52 - 0.05 * i
        for s in (1, -1):
            m.add("Body", limb("bone", [(0, y + 0.42, z), (s * r, y + 0.20, z + 0.05), (s * r * 0.95, y - 0.30, z), (s * 0.12, y - 0.55, z - 0.05)], [0.05, 0.06, 0.05, 0.03], n=5, sq=0, box=0.3))
    m.add("Body", blob("glow", (0, y - 0.02, F["zf"] + 0.45), (0.26, 0.28, 0.5), seg=(5, 7), box=0.4))
    for i in range(9):
        z = F["zf"] - 0.1 + 0.24 * i
        m.add("Body", spike("bone", (0, y + 0.35, z), (0, y + 0.80 - 0.02 * i, z + 0.2), 0.08, n=4, box=0))
    H.beast(m, r=0.56, slot="bone", low="bone", muzzle=1.05, ears=None, fangs=1.3, nose="dark", brow=0.8)
    h = F["headc"]
    for s in (1, -1):
        m.add("Head", spike("bone", h + A((s * 0.22, 0.26, 0.14)), h + A((s * 0.48, 0.72, 0.58)), 0.16, n=4))
    for i in range(5):
        m.add("Body", tuft("hair", lerp(F["n0"], F["head"], 0.2 * i) + A((0, 0.15, 0)), ((-1) ** i * 0.3, 0.6, 1), 0.7, 0.2, 0.2))
    B.tail(m, "Body", F["tail"], (0, -0.2, 1), n=3, L=0.45, r=0.09, up=0.2, slot="bone", taper=0.8)
    return m


# ── lizards: basilisks, drakes ───────────────────────────────────────────────
def lizard(m, hs=0.66, tail_=2.6, legs6=False, crest=6, head=None, spine="horn2", **o):
    a = dict(L=3.0, W_=1.45, H=1.10, leg=0.72, legw=0.42, chest=1.02, hips=0.92, waist=0.96, neck=(0.18, 0.75), nr=0.46, hump=0.0, hock=0.12, claws="claw", paw="claw", stance=0.52)
    a.update(o)
    B.quad(m, **a)
    F = m.F
    h = dict(r=hs, muzzle=1.0, mw=1.15, crest=4, wide=1.08)
    h.update(head or {})
    reptile(m, **h)
    B.tail(m, "Body", F["tail"], (0, -0.18, 1), n=4, L=tail_ / 4, r=F["H"] * 0.36, up=0.02, spines=spine, taper=0.70)
    if spine and crest:
        ridge(m, spine, F["zf"], F["zb"], crest, 0.55, 0.17, 0.4, flat=1.6)
    return m


@design("basilisk")
def _(k):
    m = new(k, horn2=(200, 184, 92), skin2=(196, 200, 140), claw=(70, 66, 46), accent=(200, 210, 120))
    lizard(m, 0.72, head=dict(crest=0, eyek=1.35))
    h, r = m.F["headc"], m.F["headr"]
    # a crown of three crests that stands up behind the eyes
    for s in (-1, 0, 1):
        m.add("Head", plate("horn2", [(-0.45 * r, 0), (0.35 * r, 0), (0.20 * r, 0.70 * r), (0.55 * r, 1.25 * r), (-0.10 * r, 0.95 * r), (-0.30 * r, 1.05 * r)], h + A((s * 0.34 * r, 0.55 * r, 0.10 * r)), (0, 0, 1), (s * 0.45, 1, 0), 0.05, 0.05, box=0.4))
    return m


@design("elder_basilisk")
def _(k):
    m = new(k, horn2=(226, 196, 84), skin2=(176, 180, 120), claw=(60, 56, 40), accent=(232, 202, 92), gum=(170, 60, 60))
    lizard(m, 0.82, W_=1.7, H=1.3, legw=0.54, leg=0.80, neck=(0.45, 0.75), head=dict(crest=0, horns=1.5, eyek=1.4), crest=8)
    ridge(m, "horn2", -0.8, 0.9, 5, 0.6, 0.18, 0.4, x=42)
    h, r = m.F["headc"], m.F["headr"]
    for i in range(9):  # (a frill of webbed spines)
        a = math.radians(-34 + 31 * i)
        d = A((math.cos(a), math.sin(a), 0.45))
        b = h + A((0, 0, 0.45 * r)) + d * 0.45 * r
        m.add("Head", spike("horn2", b, b + d * 1.35 * r, 0.10 * r, n=4, box=0))
        if i < 8:
            a2 = math.radians(-34 + 31 * (i + 1))
            d2 = A((math.cos(a2), math.sin(a2), 0.45))
            b2 = h + A((0, 0, 0.45 * r)) + d2 * 0.45 * r
            V = [b, b2, b2 + d2 * 1.05 * r, lerp(b, b2, 0.5) + unit(d + d2) * 0.85 * r, b + d * 1.05 * r]
            m.add("Head", G(V, [[0, 1, 2, 3, 4], [4, 3, 2, 1, 0]], ["gum"] * 2, [1.0, 0.8]))
    return m


@design("crag_basilisk")
def _(k):
    m = new(k, horn2=(216, 150, 80), skin2=(168, 148, 122), stone=(140, 128, 116), claw=(90, 76, 60))
    lizard(m, 0.80, W_=1.75, H=1.15, legw=0.56, leg=0.62, tail_=2.0, head=dict(muzzle=0.75, crest=0, mw=1.35), spine=None)
    for i in range(6):
        for a in (-42, 0, 42):
            p = over(m, -1.0 + 0.40 * i, a, -0.05)
            m.add("Body", rock("stone", p, (0.42, 0.24, 0.32), i * 3 + a, 3, 0.12, R=euler(z=-a), box=0.3))
    ridge(m, "horn2", -0.9, 1.0, 6, 0.75, 0.2, 0.35)
    m.add("Head", rock("stone", m.F["headc"] + A((0, 0.50, -0.05)), (0.55, 0.28, 0.6), 4))
    m.add(m.F["tailjoint"], rock("stone", m.F["tailtip"], (0.36, 0.32, 0.42), 5) + join([spike("horn2", m.F["tailtip"], m.F["tailtip"] + A((math.cos(i * 1.57) * 0.65, math.sin(i * 1.57) * 0.6, 0.2)), 0.13, n=4, box=0) for i in range(4)]))
    return m


def dragon(m, hs=0.66, wings=None, horns=1.4, tail_=2.8, spine="horn2", flame=False, head=None, tip="spade", **o):
    a = dict(L=2.7, W_=1.30, H=1.40, leg=1.45, legw=0.46, chest=1.18, hips=0.88, waist=0.80, neck=(1.15, 0.80), nr=0.38, hump=0.10, hock=0.24, claws="claw", paw="claw", stance=0.40)
    a.update(o)
    B.quad(m, **a)
    F = m.F
    reptile(m, r=hs, **{**dict(muzzle=1.1, horns=horns, crest=3), **(head or {})})
    B.tail(m, "Body", F["tail"], (0, -0.25, 1), n=4, L=tail_ / 4, r=F["H"] * 0.30, up=0.10, spines=spine, tip=tip, taper=0.74)
    # plates down the throat, spines down the neck and back
    n0, n1 = F["n0"], F["head"]
    for i in range(5):
        p = lerp(n0, n1, i / 5)
        m.add("Body", blob("skin2", p + A((0, -F["nr"] * 0.85, -F["nr"] * (0.75 - 0.05 * i))), (F["nr"] * (0.85 - 0.06 * i), 0.13, 0.16), seg=(3, 7), box=0, R=euler(x=-40)))
        if spine:
            b = p + A((0, F["nr"] * 0.75, F["nr"] * 0.75))
            m.add("Body", spike(spine, b, b + A((0, 0.40, 0.34)), 0.12, n=4, flat=1.6, box=0))
    if spine:
        ridge(m, spine, F["zf"] + 0.1, F["zb"], 5, 0.42, 0.14, 0.6, flat=1.6)
    if wings:
        B.bat_wings(m, "Body", over(m, F["zf"] + 0.25, 40, -0.08), span=wings, chord=wings * 0.55, up=0.50, back=0.2, sweep=0.5)
    return m


@design("fire_drake")
def _(k):
    m = new(k, skin2=(236, 170, 96), horn2=(250, 190, 90), wing=(222, 104, 44), claw=(60, 40, 36), glow=(255, 180, 60))
    dragon(m, 0.66, 1.9, 1.3)
    for z in (-0.3, 0.05, 0.4):
        for s in (1, -1):
            m.add("Body", limb("glow", [over(m, z + 0.05 * i, s * (55 + 22 * i), 0.012) for i in range(3)], [(0.05, 0.03), (0.06, 0.03), (0.01, 0.02)], n=4, sq=0, cap=(0, 0), box=0, ref=(0, 0, 1)))
    return m


@design("dragonkin_drakeling")
def _(k):
    m = new(k, skin=(86, 62, 112), skin2=(196, 130, 110), horn2=(255, 140, 80), claw=(50, 40, 60))
    dragon(m, 0.74, None, 1.1, tail_=2.0, L=2.2, W_=1.15, H=1.20, leg=1.15, neck=(0.70, 0.60), nr=0.40, head=dict(muzzle=0.90, eyek=1.3, frill=0.6))
    return m


@design("dragonkin")
def _(k):
    m = new(k, skin=(72, 58, 104), skin2=(206, 130, 100), horn2=(255, 134, 70), wing=(130, 60, 96), claw=(230, 200, 170), metal=(92, 84, 110), trim=(214, 150, 80))
    dragon(m, 0.74, 3.0, 1.9, L=3.0, W_=1.6, H=1.65, legw=0.60, leg=1.65, neck=(1.35, 0.90), nr=0.44, tail_=3.4)
    ridge(m, "horn2", -0.9, 0.9, 5, 0.65, 0.16, 0.4, x=40)
    # a war collar and a plate over the brow: it serves the dragon court
    F = m.F
    c = lerp(F["n0"], F["head"], 0.25)
    m.add("Body", ring("metal", c, F["nr"] * 1.5, 0.12, n=10, axis=unit(F["head"] - F["n0"]), w=0.22, box=0.1), gear=True)
    h, r = F["headc"], F["headr"]
    m.add("Head", plate("metal", [(-0.40 * r, 0.50 * r), (0.40 * r, 0.50 * r), (0.22 * r, -0.55 * r), (0, -0.85 * r), (-0.22 * r, -0.55 * r)], h + A((0, 0.55 * r, -0.40 * r)), (-1, 0, 0), (0, 0.55, 0.85), 0.05, 0.05, edge="trim", edge_w=0.09), gear=True)
    return m


# ── shellbacks ───────────────────────────────────────────────────────────────
def shell(m, slot="shell", low="shell2", w=1.75, h=1.55, L=2.05, y=None, rim=True, scutes=True, sc="accent", dome=2.3, jag=0.0):
    """the great shell: a dome, its rim, raised plates"""
    F = m.F
    y = F["y"] - 0.10 if y is None else y
    c = A((0, y, 0.05))
    m.add("Body", blob(slot, c, (w, h, L), seg=(6, 12), k=dome, flat=-0.05, jag=jag, seed=3))
    if rim:
        m.add("Body", band(low, c + A((0, -0.02, 0)), w * 0.98, L * 0.98, 0.34, 0.10, n=14, sq=0, box=0))
    m.add("Body", blob("skin2", c + A((0, -0.12, 0)), (w * 0.86, 0.34, L * 0.88), seg=(4, 10), k=3, box=0))
    F.update(shc=c, shw=w, shh=h, shl=L)

    def top(x, z, out=0.0):
        """a point on the dome over (x, z), as shares of its half width and length"""
        q = max(0.0, 1 - abs(x) ** dome - abs(z) ** dome) ** (1 / dome)
        p = A((x * w, q * h, z * L))
        n = unit(A((x / w * 1.2, q / h, z / L * 1.2)))
        return c + p + n * out, n

    F["dome"] = top
    if scutes:
        for z in (-0.62, -0.10, 0.45):
            p, n = top(0, z)
            m.add("Body", lathe(sc, [(-0.08, 0.50), (0.05, 0.48), (0.17, 0.24), (0.22, 0.05)], n=6, R=basis(n, x=(1, 0, 0)), at=p, sz=1.0, box=0.2))
        for z in (-0.42, 0.20, 0.70):
            for s in (1, -1):
                p, n = top(s * (0.56 if z < 0.6 else 0.36), z)
                m.add("Body", lathe(sc, [(-0.08, 0.46), (0.04, 0.44), (0.15, 0.20), (0.18, 0.04)], n=6, R=basis(n, z=(0, 0, 1)), at=p, box=0.2, tone=0.94))
    return m


def tortoise(m, hs=0.52, tail_=0.8, head=None, sh=None, **o):
    a = dict(L=2.3, W_=1.8, H=0.95, leg=0.55, legw=0.56, chest=0.9, hips=0.9, waist=1.0, neck=(0.28, 1.35), nr=0.36, hock=0.05, claws="claw", paw="claw", stance=0.56)
    a.update(o)
    B.quad(m, **a)
    hd = dict(r=hs, muzzle=0.42, mw=1.1, crest=0, fangs=0, wide=1.05)
    hd.update(head or {})
    reptile(m, **hd)
    shell(m, **(sh or {}))
    F = m.F
    B.tail(m, "Body", F["tail"] + A((0, -0.10, 0.15)), (0, -0.3, 1), n=2 if tail_ < 1.5 else 4, L=tail_ / (2 if tail_ < 1.5 else 4), r=0.20, up=0.05, taper=0.7)
    e = F["muzzle"]
    m.add("Head", spike("horn2", e + A((0, 0.08, 0.05)), e + A((0, -0.22, -0.20)), 0.16 * hs / 0.52, n=4, box=0))  # a beak
    return m


@design("moss_tortoise")
def _(k):
    m = new(k, shell=(112, 94, 62), shell2=(84, 70, 48), accent=(136, 116, 76), horn2=(196, 176, 130), claw=(80, 70, 50), moss=(104, 142, 62), leaf=(128, 176, 74))
    tortoise(m)
    top = m.F["dome"]
    for i, (x, z, r) in enumerate(((0, 0.1, 0.75), (0.5, -0.3, 0.5), (-0.5, 0.35, 0.55), (-0.35, -0.5, 0.42))):
        p, n = top(x, z, -0.02)
        m.add("Body", blob("moss", p, (r, 0.17, r * 0.9), seg=(4, 8), jag=0.12, seed=i, R=basis(n), box=0.2))
        for j in range(3):
            m.add("Body", tuft("leaf", p + A((0.18 * (j - 1), 0.05, 0.1 * j)), ((j - 1) * 0.5, 1, 0.1), 0.42, 0.13, 0.1))
    return m


@design("snapping_turtle")
def _(k):
    m = new(k, shell=(82, 88, 62), shell2=(58, 62, 46), accent=(104, 108, 74), horn2=(190, 178, 128), claw=(60, 58, 40))
    tortoise(m, 0.78, 2.6, dict(muzzle=0.75, mw=1.25, fangs=0.8), dict(w=1.55, h=0.95, L=1.95, scutes=False), nr=0.50, legw=0.60)
    top = m.F["dome"]
    for x in (-0.5, 0, 0.5):
        for i in range(5):
            p, n = top(x, -0.62 + 0.32 * i, -0.05)
            m.add("Body", spike("accent", p, p + n * 0.34 + A((0, 0.06, 0.26)), 0.22, n=4, flat=1.4, ref=(0, 0, 1), box=0))
    return m


@design("spikeshell_tortoise")
def _(k):
    m = new(k, shell=(122, 98, 72), shell2=(88, 70, 54), accent=(146, 118, 86), horn2=(214, 196, 156), claw=(90, 76, 58), bone=(232, 218, 186))
    tortoise(m, 0.56, sh=dict(h=1.35))
    top = m.F["dome"]
    for i, (x, z) in enumerate(((0, -0.62), (0, -0.08), (0, 0.46), (0.56, -0.42), (-0.56, -0.42), (0.56, 0.2), (-0.56, 0.2), (0.36, 0.7), (-0.36, 0.7))):
        p, n = top(x, z, 0.05)
        m.add("Body", spike("bone", p, p + n * (1.05 if i < 3 else 0.85) + A((0, 0.1, 0)), 0.24, n=6))
    for i in range(10):
        a = 2 * math.pi * i / 10
        p = m.F["shc"] + A((math.cos(a) * 1.75, 0, math.sin(a) * 2.05))
        m.add("Body", spike("bone", p, p + A((math.cos(a) * 0.55, -0.05, math.sin(a) * 0.55)), 0.16, n=5, box=0))
    return m


@design("ember_tortoise")
def _(k):
    m = new(k, shell=(64, 52, 50), shell2=(46, 38, 38), accent=(86, 66, 58), horn2=(120, 96, 84), claw=(50, 40, 38), glow=(255, 130, 44), skin2=(110, 76, 62))
    tortoise(m, 0.60, head=dict(horns=0.9), sh=dict(h=1.75, scutes=False, jag=0.06, dome=2.0))
    top = m.F["dome"]
    # a mountain that is awake: a crater, and lava down its sides
    c, _ = top(0, 0.05)
    m.add("Body", lathe("shell", [(-0.5, 0.95), (0.35, 0.62), (0.42, 0.45), (0.20, 0.36)], n=9, at=c, box=0.6))
    m.add("Body", lathe("glow", [(0.18, 0.40), (0.26, 0.36)], n=9, at=c, box=0.2) + X.fire(c + A((0, 0.25, 0)), 0.95, 0.35, 5))
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3
        P = [top(math.cos(a) * q, 0.05 + math.sin(a) * q, 0.03)[0] for q in (0.30, 0.52, 0.74, 0.90)]
        m.add("Body", limb("glow", [c + A((math.cos(a) * 0.5, 0.36, math.sin(a) * 0.5))] + P, [0.09, 0.12, 0.10, 0.08, 0.03], n=5, sq=0, box=0))
    return m


@design("isleback_tortoise")
def _(k):
    m = new(k, shell=(120, 108, 78), shell2=(92, 82, 60), accent=(140, 126, 90), horn2=(200, 186, 144), claw=(90, 80, 60), moss=(108, 150, 72), leaf=(98, 158, 72), wood=(112, 80, 54), stone=(150, 146, 136))
    tortoise(m, 0.62, sh=dict(w=1.9, h=1.45, L=2.25, scutes=False))
    top = m.F["dome"]
    c, _ = top(0, 0)
    m.add("Body", blob("moss", c + A((0, -0.35, 0)), (1.55, 0.55, 1.85), seg=(5, 11), k=2.6, jag=0.08, seed=4, box=0.8))
    for x, z, H_ in ((0.35, 0.25, 1.7), (-0.65, 0.55, 1.2), (-0.35, -0.75, 1.0)):  # (its trees)
        b = c + A((x, 0.05, z))
        m.add("Body", limb("wood", [b, b + A((0.1, H_ * 0.5, 0)), b + A((0.05, H_, 0.05))], [0.14, 0.10, 0.07], n=6, box=0.4))
        for q in range(3):
            m.add("Body", blob("leaf", b + A((0.05 + 0.3 * math.cos(q * 2.1), H_ * (0.95 + 0.1 * q), 0.3 * math.sin(q * 2.1))), (0.55 - 0.05 * q, 0.38, 0.55), seg=(4, 7), jag=0.12, seed=q + int(H_ * 10), box=0.4 if q == 0 else 0, tone=1 - 0.08 * q))
    m.add("Body", rock("stone", c + A((0.7, 0.1, -0.75)), (0.42, 0.55, 0.40), 2) + rock("stone", c + A((-0.9, 0.0, -0.2)), (0.32, 0.34, 0.3), 5))
    return m


@design("reef_guard")
def _(k):
    m = new(k, shell=(44, 112, 116), shell2=(214, 170, 110), accent=(66, 146, 144), horn2=(236, 198, 150), claw=(230, 200, 160), coral=(242, 128, 104), coral2=(250, 196, 120), skin2=(150, 200, 180))
    tortoise(m, 0.60, 1.0, dict(horns=1.0), dict(h=1.30, w=1.7))
    top = m.F["dome"]
    for i, (x, z, s) in enumerate(((0, -0.35, 1.2), (0.5, 0.1, 0.9), (-0.5, 0.0, 1.0), (0.1, 0.5, 1.0), (-0.35, 0.65, 0.7))):  # (antlers of coral)
        p, n = top(x, z, -0.02)
        sl = "coral" if i % 2 == 0 else "coral2"
        t = p + n * 0.9 * s + A((0, 0.2, 0))
        g = limb(sl, [p, lerp(p, t, 0.5) + A((0.1, 0, 0)), t], [0.17 * s, 0.13 * s, 0.10 * s], n=6, sq=0)
        for q in range(4):
            a = q * 1.57 + i
            b = lerp(p, t, 0.40 + 0.17 * q)
            g = g + limb(sl, [b, b + A((math.cos(a) * 0.35, 0.22, math.sin(a) * 0.35)) * s, b + A((math.cos(a) * 0.42, 0.55, math.sin(a) * 0.42)) * s], [0.09 * s, 0.08 * s, 0.07 * s], n=5, sq=0, box=0)
        m.add("Body", g)
    return m


@design("sunken_citadel")
def _(k):
    m = new(k, shell=(48, 98, 100), shell2=(180, 148, 96), accent=(66, 124, 120), stone=(196, 178, 138), glow=(146, 253, 216), horn2=(214, 186, 130), claw=(200, 176, 130), moss=(70, 134, 104), skin2=(130, 180, 160), dark=(20, 34, 40))
    tortoise(m, 0.62, head=dict(horns=1.6), sh=dict(w=1.95, h=1.25, L=2.3))
    c, _ = m.F["dome"](0, 0)
    # a drowned keep: a wall, four towers, a great one, windows lit

    def tower(p, r, h, roof=True):
        g = lathe("stone", [(-0.5, r * 1.08), (h, r * 0.92), (h + 0.02, r * 1.18), (h + 0.24, r * 1.18)], n=8, at=p, box=1.0)
        for i in range(4):
            a = i * 1.571 + 0.39
            g = g + block("stone", p + A((math.cos(a) * r, h + 0.32, math.sin(a) * r)), (r * 0.5, 0.20, r * 0.5), 0.03, box=0)
        if roof:
            g = g + lathe("shell", [(h + 0.22, r * 1.05), (h + 0.22 + r * 2.2, 0.03)], n=8, at=p, box=0.4)
        for s in (0, math.pi):
            g = g + block("glow", p + A((0, h * 0.55, -r * 0.98)) if s == 0 else p + A((r * 0.98, h * 0.6, 0)), (0.14 if s == 0 else 0.06, 0.30, 0.06 if s == 0 else 0.14), 0.01, box=0.1)
        return g

    m.add("Body", block("stone", c + A((0, 0.0, 0.1)), (1.9, 0.9, 2.1), 0.10, box=1.2))
    for x, z in ((0.95, -0.95), (-0.95, -0.95), (0.95, 1.15), (-0.95, 1.15)):
        m.add("Body", tower(c + A((x, 0.0, z)), 0.34, 0.75 if z < 0 else 0.95))
    m.add("Body", tower(c + A((0, 0.35, 0.2)), 0.52, 1.35))
    m.add("Body", block("dark", c + A((0, 0.10, -0.97)), (0.55, 0.65, 0.08), 0.05, box=0) + blob("moss", c + A((0.5, 0.5, -0.6)), (0.5, 0.12, 0.4), seg=(4, 7), jag=0.1, box=0))
    return m

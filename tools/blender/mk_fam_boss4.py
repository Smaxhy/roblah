"""the mid-bosses (mid_*), the first half: the one who stands half way, each its own person"""
import functools

from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_kin2 import cog  # noqa: F401
from mk_fam_boss2 import armj, book, rose  # noqa: F401
from mk_fam_boss3 import fist, key, ledger, lefthand  # noqa: F401


def inhand(m, g, side="L", **o):
    q, J = lefthand(m)
    if side == "R":
        q, J = q * A((-1, 1, 1)), J[:-1] + "R"
    m.add(J, g.move(q), gear=True, **o)
    return m


def sutures(m, slot, n=3, seed=1, w=0.05):
    """old scars, stitched"""
    for p, d in skin(m, trunk(m), n, FRONT, seed, 0.7):
        R = basis(d)
        P = [p + R @ A((-0.35 + 0.35 * i, 0.02, 0.2 * (1 if i % 2 else -1))) for i in range(3)]
        g = limb(slot, P, w, n=4, sq=0, box=0)
        for a, b in ((0, 1), (1, 2)):
            c = lerp(P[a], P[b], 0.5)
            g = g + limb(slot, [c - R @ A((0.05, 0, 0.16)), c + R @ A((0.05, 0, 0.16))], w * 0.7, n=3, box=0)
        m.add(trunk(m), g, gear=True)
    return m


def hatwide(slot="straw", band_="cloth", r=2.0, h=0.75, tilt=8):
    return (lathe(slot, [(0.0, r), (0.10, r * 0.96), (0.16, 0.95), (h, 0.70), (h + 0.08, 0.45)], n=13, box=1.0) + band(band_, (0, 0.26, 0), 0.93, 0.93, 0.18, 0.04, n=13, sq=0, box=0)).turn(euler(x=-tilt)).move((0, 0.55, 0.05))


def onback(m, slot, n=6, L=0.9, w=0.3, kind="spike", lean=0.4, **o):
    """a row down the middle of a beast's back"""
    J = trunk(m)
    lo, hi = box(m, J)
    for i in range(n):
        z = lo[2] + 0.25 + (hi[2] - lo[2] - 0.35) * i / max(1, n - 1)
        p = A((0, hi[1] - 0.08, z))
        k = 1 - 0.35 * abs(i / max(1, n - 1) - 0.4)
        if kind == "spike":
            g = horn(slot, [p, p + A((0, L * 0.6 * k, L * lean * 0.4)), p + A((0, L * k, L * lean))], w * 0.5, 0.02, n=5, mid=1, box=0.2)
        else:
            g = tuft(slot, p, (0, 1, lean), L * k, w, 0.1, up=(1, 0, 0), thick=0.35)
        m.add(J, g, gear=True, **o)
    return m


def chains(m, slot="chain", n=9, side=1):
    lo, hi = box(m, trunk(m))
    for i in range(n):
        u = i / (n - 1)
        p = A((side * (hi[0] * 0.7 - u * hi[0] * 1.4), hi[1] - 0.2 - (hi[1] - lo[1]) * 0.75 * u, lo[2] - 0.05))
        m.add(trunk(m), ring(slot, p, 0.17, 0.05, n=6, axis=(1, 0.4, 0) if i % 2 else (0, 0.3, 1), box=0), gear=True)
    return m


def spiked(m, J, p, d, r, slot="leather", nail="metal", n=10, h=0.42, L=0.5):
    """a spiked collar about p, along d"""
    R = basis(unit(A(d)))
    m.add(J, band(slot, p, r, r * 1.05, h, 0.10, n=13, sq=0, R=R, box=0.4) + join([spike(nail, A(p) + R @ A((sn(360 / n * i), 0, cs(360 / n * i))) * r * 1.05, A(p) + R @ A((sn(360 / n * i), 0, cs(360 / n * i))) * (r * 1.05 + L), 0.13, n=4, box=0.05) for i in range(n)]), gear=True)
    return m


def warhorn(m, slot="bone", rim="trim", k=1.0):
    """a horn as long as his arm, in the left hand; returns its mouth"""
    q, J = lefthand(m)
    P = [q + A(p) * k for p in ((0.0, 0.3, 0.35), (0, 0.15, -0.3), (0.05, 0.1, -1.0), (0.2, 0.45, -1.7), (0.3, 1.05, -2.1))]
    m.add(J, limb(slot, P, [r * k for r in (0.07, 0.15, 0.26, 0.38, 0.52)], n=9, sq=0, mid=1, cap=(0.2, 0), box=0.7) + join([ring(rim, P[i], (0, 0.17, 0.28, 0.40, 0.54)[i] * k, 0.05, n=9, axis=unit(P[i] - P[i - 1])) for i in (1, 2, 4)]), gear=True)
    return P[-1], J


def stand(m):
    """nothing it wears goes through the street: a hem ends there, what it holds is held higher (its
    feet, not its scabbard, are what it stands on)"""
    body_ = [g.bounds()[0][1] for j, g, r, p, e in m.pieces if not e and p != 2]
    y = min(body_) if body_ else 0.0
    out, held = [], [id(g) for _, g in m.F.get("held", [])]
    for j, g, r, p, e in m.pieces:
        lo = g.bounds()[0][1]
        if e and lo < y - 0.01:
            d = y - lo
            if j.startswith(("Arm", "Fore")) or id(g) in held:
                g = g.move(0, d + 0.02, 0)
            else:
                g = g.warp(lambda v: (v[0], max(v[1], y + 0.01), v[2]))
        out.append((j, g, r, p, e))
    m.pieces = out
    return m


def design(*ids):
    """mk_kinds.design, stood on its own feet"""
    from mk_kinds import design as put

    def take(fn):
        @functools.wraps(fn)
        def made(k):
            return stand(fn(k))

        put(*ids)(made)
        return made

    return take


@design("mid_bamboo")
def _(k):
    m = body(k, stripe=(214, 226, 190), cloth=(96, 150, 70), glow=(200, 255, 140), leaf=(140, 196, 90), cane=(170, 190, 100))
    lo, hi = box(m, "Body")
    for i in range(5):  # (pale stripes round a black cat)
        z = lo[2] + 0.35 + (hi[2] - lo[2] - 0.6) * i / 4
        m.add("Body", both(limb("stripe", [(hi[0] * 0.15, hi[1] + 0.02, z), (hi[0] * 0.80, hi[1] - 0.22, z + 0.12), (hi[0] + 0.03, (lo[1] + hi[1]) / 2 + 0.05, z - 0.05), (hi[0] * 0.9, lo[1] + 0.25, z + 0.10)], [0.03, 0.09, 0.07, 0.01], n=4, sq=0, box=0)), gear=True)
    onhead(m, block("cloth", (0, 0.05, -0.55), (1.95, 0.55, 1.4), 0.16, box=0.5) + both(blob("glow", (0.45, 0.12, -1.22), (0.22, 0.12, 0.08), seg=(3, 7), box=0) + tuft("cloth", (0.5, 0.05, 0.75), (0.5, 0.15, 1), 2.2, 0.36, 0.1, thick=0.12)))
    g = G()
    for i in range(5):  # a bundle of cut bamboo across the back
        y = hi[1] + 0.12 + 0.17 * (i % 2)
        g = g + limb("cane", [(-1.7 + 0.1 * i, y, -0.25 + 0.2 * i), (1.6 + 0.15 * (i % 3), y + 0.23, -0.35 + 0.2 * i)], 0.11, n=7, sq=0, box=0.4) + join([ring("leaf", (-1.0 + 0.65 * q, y + 0.05 + 0.045 * q, -0.27 + 0.2 * i), 0.12, 0.03, n=7, axis=(1, 0.07, 0), box=0) for q in range(4)])
    m.add("Body", g + join([tuft("leaf", (1.6, hi[1] + 0.4, -0.1 + 0.15 * i), (1, 0.6 - 0.35 * i, 0.2 * i), 0.95, 0.3, 0.1, thick=0.1) for i in range(4)]), gear=True, until=2)
    onback(m, "glow", 7, 1.5, 0.36, "tuft", 0.5, phase=2)
    cracks(m, "Body", "glow", 5, 1.2, 0.09, OUTW, 3)
    return m


@design("mid_bastion")
def _(k):
    m = body(k, key=(214, 186, 110), bone=(232, 222, 196), glow=(255, 200, 100), metal=(110, 60, 56), trim=(214, 176, 100))
    drop(m)
    hold(m, key(3.3, "key", 0.24), 32)
    inhand(m, ring("key", (0, -0.55, 0), 0.55, 0.06, n=12, axis=(0.3, 0, 1), box=0.1) + join([key(0.8, "key", 0.09).turn(rotm("z", 180 + a)).move((sn(a) * 0.55, -0.55 - cs(a) * 0.55, 0.0)) for a in (-55, -20, 15, 50)]))
    horns(m, [(0.6, 0.7, 0), (1.05, 1.35, 0.1), (0.95, 2.1, -0.25)], 0.2, "bone", n=5)
    shoulders(m, lambda r: X.skull("bone", (0.3 * r, 0.5 * r, -0.05), 1.0 * r))
    lo, hi = box(m, trunk(m))
    m.add(trunk(m), join([both(limb("bone", [(0, hi[1] - 0.45 - 0.33 * i, lo[2] - 0.12), (hi[0] * 0.55, hi[1] - 0.35 - 0.33 * i, lo[2] - 0.02), (hi[0] * 0.8, hi[1] - 0.55 - 0.33 * i, lo[2] + 0.35)], [0.09, 0.10, 0.04], n=5, mid=1, box=0.1)) for i in range(4)]), gear=True)
    rage(m, "glow", back="crystal", L=1.4, n=7, w=0.3)
    return m


@design("mid_bog")
def _(k):
    m = body(k, moss=(96, 150, 66), moss2=(140, 186, 84), wood=(96, 78, 56), glow=(200, 255, 120), metal=(80, 86, 70), cap=(196, 150, 90), stem=(232, 222, 190))
    drop(m)
    beard(m, "moss", 3.0, 11, 0.42)
    beard(m, "moss2", 2.0, 6, 0.3, z=-1.0)
    # a dead tree on his back with wisps in its lamps
    g = limb("wood", [(0, -0.8, 0.2), (0.05, 0.6, 0.35), (-0.25, 1.9, 0.4), (-0.1, 3.0, 0.55)], [0.42, 0.34, 0.24, 0.05], n=6, mid=1, box=0.8)
    for P in ([(0.0, 0.9, 0.35), (0.9, 1.6, 0.5), (1.5, 1.75, 0.3), (1.7, 2.3, 0.3)], [(-0.15, 1.4, 0.35), (-1.0, 2.0, 0.6), (-1.5, 1.95, 0.4)]):
        g = g + limb("wood", P, [0.18, 0.13, 0.09, 0.03][:len(P)], n=5, box=0.2)
    back(m, g + join([tuft("moss", p, (0.1, -1, 0), 0.9, 0.3, 0.1, thick=0.2) for p in ((0.9, 1.55, 0.5), (1.45, 1.7, 0.3), (-0.9, 1.9, 0.6), (-1.4, 1.9, 0.4), (-0.2, 2.2, 0.45))]), 0.72, 0.0)
    b = W.rear(m, 0.72, 0, 0)
    lantern_on(m, trunk(m), b + A((1.55, 1.75, 0.3)), 1.1, 0.35, "metal", "glow", name="Sway1")
    lantern_on(m, trunk(m), b + A((-1.45, 1.9, 0.4)), 0.9, 0.45, "metal", "glow", name="Sway2")
    erupt(m, trunk(m), ("glow", "moss2"), 9, 1.6, 0.42, "tuft", BACK, 3)
    rage(m, "glow", back=None)
    return m


@design("mid_burrows")
def _(k):
    m = body(k, metal=(140, 128, 116), rust=(176, 100, 62), glow=(255, 120, 60), trim=(200, 160, 100), wood=(116, 84, 56), cloth=(168, 58, 46))
    # one claw that has kept growing, and what was left in its back by those who came before you
    grow(m, "ArmR", 1.75)
    lo, hi = box(m, "Body")
    for i, (J, x, u, ax, az, L) in enumerate((("Body", 0.42, 0.65, -14, -22, 2.3), ("Abdomen", -0.35, 0.25, 12, 20, 2.7), ("Abdomen", 0.30, 0.60, 24, -12, 2.2), ("Abdomen", -0.20, 0.85, 38, 14, 1.8))):
        l2, h2 = box(m, J)
        p = A((x, h2[1] - 0.15, l2[2] + (h2[2] - l2[2]) * u))
        g = limb("wood", [(0, -0.2, 0), (0, L, 0)], 0.075, n=6, box=0.6) + band("metal", (0, L * 0.45, 0), 0.09, 0.09, 0.2, 0.03, n=6, sq=0, box=0)
        if i % 2:
            g = g + plate("cloth", [(0, L - 0.05), (0, L - 0.62), (0.55, L - 0.50), (0.42, L - 0.33), (0.62, L - 0.12)], (0, 0, 0), (0, 0, 1), (0, 1, 0), 0.03, 0.02, box=0.4)
        else:
            g = g + blob("metal", (0, L, 0), 0.13, seg=(4, 6), box=0)
        m.add(J, g.turn(euler(x=ax, z=az)).move(p), gear=True)
    # riveted plates over an old wound, a lance head hammered onto the sting
    for i, J in enumerate(("Body", "Abdomen")):
        l2, h2 = box(m, J)
        z = (l2[2] + h2[2]) / 2
        g = blob("metal", (0, h2[1] - 0.22, z), ((h2[0] - l2[0]) * 0.48, 0.42, (h2[2] - l2[2]) * 0.46), seg=(4, 9), k=3, flat=-0.1, box=0.9) + block("rust", (0, h2[1] + 0.12, z), (0.3, 0.14, (h2[2] - l2[2]) * 0.85), 0.03, box=0.1)
        g = g + join([both(blob("trim", (h2[0] * 0.65, h2[1] - 0.02, l2[2] + (h2[2] - l2[2]) * (0.25 + 0.25 * q)), 0.08, seg=(3, 5), box=0)) for q in range(3)])
        m.add(J, g, gear=True, until=2)
        m.add(J, crystals("glow", (0, h2[1] - 0.1, z), (0, 1, 0.4), 7, 1.3, 0.34, 0.8, 3 + i), gear=True, phase=2)
    l2, h2 = box(m, "Tail5")
    t = A((0, (l2[1] + h2[1]) / 2, l2[2]))
    m.add("Tail5", limb("rust", [t + A((0, 0.1, 0.35)), t + A((0, 0.0, -0.2))], 0.26, n=7, box=0.2) + gem("metal", t + A((0, -0.15, -0.75)), 0.34, 1.7, 0.16, n=4, R=euler(x=-72), box=0.6), gear=True)
    m.add("Tail5", X.fire(t + A((0, -0.1, -0.7)), 1.4, 0.4, 4), gear=True, phase=2)
    m.add("Body", both(join([blob("eye", (x, lo[1] + (hi[1] - lo[1]) * 0.55 + y * 0.5, lo[2] + 0.02 + 0.22 * y), 0.085, seg=(4, 6), box=0) for x, y in ((0.16, 0.30), (0.36, 0.40), (0.55, 0.26), (0.26, 0.55), (0.46, 0.62))])), gear=True)
    return m


@design("mid_caldera")
def _(k):
    m = body(k, obsidian=(48, 40, 54), glow=(255, 200, 60), horn=(48, 40, 54))
    c0, r = A(m.F["headc"]), m.F["headr"]
    for q in ("Head", "Head2"):
        s = 1 if m.joints[q]["at"][0] * c0[0] >= 0 else -1
        c = c0 * A((s, 1, 1))
        for t in (1, -1):
            m.add(q, horn("obsidian", [c + A((t * 0.45, 0.6, 0.2)) * r, c + A((t * 0.95, 1.3, 0.5)) * r, c + A((t * 0.8, 2.2, 0.2)) * r], 0.24 * r, 0.02, n=5, mid=1, box=0.3), gear=True)
        m.add(q, join([spike("flame" if i % 2 else "flame2", c + A((-0.5 + 0.25 * i, -0.5, -0.6 + 0.2 * abs(i - 2))) * r, c + A((-0.6 + 0.3 * i, -1.5 + 0.2 * abs(i - 2), -0.5)) * r, 0.17 * r, n=4, box=0) for i in range(5)]), gear=True)
    onback(m, "obsidian", 6, 1.25, 0.42, "spike", 0.6)
    orbit(m, 3, 2.6, lambda p, i, a: blob("obsidian", p, 0.24, seg=(4, 6), k=2.6, box=0.1) + X.fire(p + A((0, 0.05, 0)), 0.8, 0.3, 3, seed=i), tilt=0.1)
    erupt(m, trunk(m), "flame", 9, 1.9, 0.5, "fire", UPW, 3)
    cracks(m, trunk(m), "glow", 6, 1.2, 0.11, OUTW, 3)
    return m


@design("mid_cathedral")
def _(k):
    m = body(k, metal=(214, 206, 226), trim=(240, 206, 120), glow=(255, 240, 200), g1=(230, 80, 96), g2=(80, 140, 230), g3=(250, 200, 80), g4=(90, 190, 130))
    drop(m)
    onhead(m, blob("metal", (0, 0.1, 0), (1.15, 1.25, 1.2), seg=(6, 9), k=2.8, box=1.0) + block("dark", (0, 0.15, -1.12), (1.5, 0.16, 0.2), 0.02, box=0) + limb("trim", [(0, 1.3, -0.55), (0, 0.4, -1.2), (0, -0.9, -1.1)], 0.10, n=4, box=0) + spike("trim", (0, 1.2, 0), (0, 2.3, 0), 0.22, n=4, box=0.1) + both(eye((0.42, 0.15, -1.2), 0.3, 0.12, 5, slot="glow", socket=None)))
    # a window for a shield
    GL = ("g1", "g2", "g3", "g4")
    g = ring("trim", (0, 0, 0), 1.45, 0.14, n=16, axis=(0, 0, 1), box=0.3)
    for i in range(8):
        a = 45 * i
        d, e = A((sn(a), cs(a), 0)), A((cs(a), -sn(a), 0))
        g = g + plate(GL[i % 4], [(0.42, -0.14), (1.38, -0.50), (1.38, 0.50), (0.42, 0.14)], (0, 0, 0), d, e, 0.05, 0.03, box=0.15) + limb("trim", [A((sn(a + 22.5), cs(a + 22.5), 0)) * 0.4, A((sn(a + 22.5), cs(a + 22.5), 0)) * 1.4], 0.05, n=4, box=0)
    inhand(m, (g + gem("glow", (0, 0, -0.06), 0.36, 0.5, 0.2, n=8, box=0.1)).turn(euler(y=8)).move((-0.25, 0.1, -0.45)))
    inhand(m, limb("trim", [(0, -1.4, 0), (0, 2.2, 0)], 0.09, n=6) + gem("glow", (0, 2.5, 0), 0.3, 0.9, n=6, box=0.2) + ring("trim", (0, 2.45, 0), 0.52, 0.06, n=8, axis=(0, 0, 1)), "R")
    erupt(m, trunk(m), GL, 12, 2.0, 0.5, "crystal", lambda p, d: 0.6 + d[2] * 0.4 + d[1] * 0.3, 5)
    rage(m, "glow", back=None, arms=False)
    return m


@design("mid_cavern")
def _(k):
    m = body(k, stone=(140, 142, 138), stone2=(104, 108, 106), glow=(150, 225, 255), metal=(110, 104, 96), bat=(56, 50, 62))
    drop(m)
    onhead(m, join([rock("stone" if i % 2 else "stone2", (sn(-60 + 20 * i) * 0.7, -0.75 - 0.42 * (i % 3) - 0.4 * cs(-60 + 20 * i), -0.9 - 0.1 * (i % 2)), 0.34 - 0.03 * (i % 3), i, 3, 0.14, box=0.1) for i in range(7)]) + join([spike("stone", (sn(-40 + 20 * i) * 0.5, -1.2, -0.95), (sn(-40 + 20 * i) * 0.45, -2.7 + 0.35 * abs(i - 2), -1.0), 0.22, n=5, box=0.2) for i in range(5)]))
    for i in range(9):  # stalagmites up his back; bats live there
        p = W.rear(m, 0.95 - 0.1 * i, 0.42 * (i % 3 - 1), -0.05)
        m.add(trunk(m), horn("stone" if i % 2 else "stone2", [p, p + A((0.05, 0.75, 0.3)), p + A((0.0, 1.5 - 0.06 * i, 0.4))], 0.3, 0.03, n=5, box=0.2), gear=True)
    for x, y in ((0.9, 0.8), (-0.8, 1.2), (0.3, 1.9)):
        q = W.rear(m, 0.9, 0, 0) + A((x, y, 0.4))
        m.add(trunk(m), blob("bat", q, (0.13, 0.17, 0.13), seg=(3, 6), box=0) + both(tuft("bat", (0.05, 0, 0), (1, 0.35, 0.2), 0.55, 0.3, 0.1, thick=0.1)).move(q), gear=True, phase=2)
    q, J = lefthand(m)
    lantern_on(m, J, q + A((0, 0.5, 0)), 1.7, 0.15, "metal", "glow")
    hold(m, X.stone_club(3.0, 0.6, "stone2"), 36)
    rage(m, "glow", back="crystal", L=1.6, n=7, w=0.4)
    return m


@design("mid_celestial")
def _(k):
    m = body(k, f1=(244, 244, 250), f2=(206, 212, 230), trim=(244, 210, 120), glow=(255, 250, 220), cloth=(110, 130, 190), metal=(230, 200, 130))
    m.pieces = [p for p in m.pieces if not p[0].startswith("Wing")]
    drop(m)
    wings_(m, fanwing(("f1", "f2"), 8, 3.6, 0.42, 72, -30))
    disc(m, "trim", 1.7, 0.35, 0.7, 12, 0.5, 0.07, core="glow", spin=True)
    q, J = lefthand(m)
    P = [q + A((0, 0.1, 0.2)), q + A((0, 0.25, -0.6)), q + A((0, 0.55, -1.5)), q + A((0, 1.0, -2.3))]
    m.add(J, limb("metal", P, [0.05, 0.08, 0.15, 0.42], n=9, sq=0, mid=1, cap=(0.2, 0), box=0.6) + plate("cloth", [(0, 0), (0, 1.0), (-0.5, 0.75), (-1.0, 1.0), (-1.0, 0)], q + A((0, 0.2, -0.75)), (0, 1, 0.3), (0, 0, -1), 0.03, 0.02, edge="trim", box=0.2), gear=True)
    erupt(m, trunk(m), ("glow", "f1"), 9, 1.7, 0.4, "tuft", BACK, 3)
    for i in range(6):
        m.pair("Wing", gem("glow", A(m.joints["WingR"]["at"]) + A((0.7 + 0.45 * i, 0.55 + 0.35 * i - 0.05 * i * i, 0.25)), 0.13, 0.7, n=4, box=0), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("mid_citadel")
def _(k):
    m = body(k, ice=(150, 214, 255), rune=(238, 250, 255), metal=(176, 196, 224), trim=(226, 238, 252), glow=(150, 236, 255), cloth=(70, 110, 180))
    drop(m)
    bare(m, "Head", "Cape")
    onhead(m, blob("metal", (0, 0.05, 0), (1.05, 1.2, 1.1), seg=(6, 10), k=2.7, box=1.0) + limb("glow", [(-0.6, 0.15, -0.98), (0, 0.05, -1.14), (0.6, 0.15, -0.98)], 0.07, n=4, box=0) + limb("trim", [(0, 1.1, -0.4), (0, 0.3, -1.15), (0, -0.9, -1.0)], 0.10, n=4, box=0) + join([gem("ice", (0, 1.05 + 0.1 * (i % 2), -0.3 + 0.3 * i), 0.2, 1.2 - 0.15 * i, n=5, low=0.3, R=euler(x=20 + 14 * i), box=0.1) for i in range(4)]))
    W.breast(m, "metal", "trim")
    # one shoulder is a glacier, the other a plain pauldron; a tower shield frozen thick
    m.add("ArmR", crystals("ice", A(m.joints["ArmR"]["at"]) + A((0.1, 0.15, 0)), (0.6, 1, 0.1), 7, 2.0, 0.45, 0.55, 3, tip="rune", k=5), gear=True)
    m.add("ArmL", pauldron("metal", "trim", 3, 1.2)(0.55).scale(-1, 1, 1).move(m.joints["ArmL"]["at"]), gear=True)
    g = plate("metal", [(-0.8, 1.5), (0, 1.8), (0.8, 1.5), (0.8, -1.2), (0, -1.9), (-0.8, -1.2)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="trim", edge_w=0.12, box=1.0)
    inhand(m, (g + join([gem("ice" if i % 2 else "rune", (-0.6 + 0.3 * i, -1.1 + 0.3 * (i % 2), -0.2), 0.2, 1.3 - 0.2 * abs(i - 2), n=5, low=0.4, R=euler(z=(2 - i) * 12), box=0.1) for i in range(5)])).move((-0.3, 0.1, -0.35)), until=2)
    inhand(m, (plate("metal", [(-0.8, 1.5), (0.0, 1.7), (-0.2, 0.6), (0.3, 0.0), (-0.3, -1.2), (-0.8, -0.9)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="trim", box=0.6) + crystals("glow", (0, 0, -0.1), (0, 0.4, -1), 6, 1.2, 0.3, 0.7, 3)).move((-0.3, 0.1, -0.35)), phase=2)
    hold(m, X.sword(2.9, 0.42, "ice", "trim", glow="rune"), 32)
    rage(m, "glow", back="crystal", L=1.9, n=8, w=0.4)
    return m


@design("mid_clockwork")
def _(k):
    m = body(k, brass=(216, 172, 88), brass2=(156, 116, 66), glow=(140, 230, 255), metal=(120, 106, 88), trim=(236, 206, 130))
    onhead(m, lathe("brass", [(0, 0.62), (0.25, 0.58), (0.34, 0.44)], n=12, R=rotm("x", -90), at=(0, 0.1, -0.85), box=0.3) + lathe("glow", [(0.30, 0.42), (0.40, 0.30)], n=12, R=rotm("x", -90), at=(0, 0.1, -0.85), box=0))
    t = trunk(m)
    lo, hi = box(m, t)
    p = A((0, hi[1] - 0.75, hi[2] + 0.25))
    m.joint("Whirl1", t, p)
    m.add("Whirl1", cog("brass", p, 1.55, 14, 0.22, (0, 0, 1)) + cog("brass2", p + A((0, 0, 0.25)), 0.8, 9, 0.2, (0, 0, 1)), gear=True)
    q = A((0, lo[1] + (hi[1] - lo[1]) * 0.55, lo[2] - 0.08))
    m.joint("Whirl2", t, q)
    m.add("Whirl2", cog("brass", q, 0.85, 11, 0.16, (0, 0, 1)) + blob("glow", q - A((0, 0, 0.12)), (0.3, 0.3, 0.12), seg=(4, 8), box=0), gear=True)
    wk = A((0, hi[1] - 0.1, hi[2] - 0.35))  # (its winding key)
    m.add(t, limb("brass2", [wk, wk + A((0, 1.1, 0))], 0.13, n=6) + both(ring("brass", wk + A((0.5, 1.45, 0)), 0.42, 0.13, n=10, axis=(0, 0, 1), box=0.2)), gear=True)
    shoulders(m, lambda r: cog("brass", (0.25 * r, 0.35 * r, 0), 1.25 * r, 10, 0.5 * r, (1, 0.6, 0)))
    erupt(m, t, "glow", 8, 1.8, 0.34, "crystal", BACK, 4)
    rage(m, "glow", back=None)
    return m


@design("mid_colosseum")
def _(k):
    m = body(k, gold=(236, 196, 96), chain=(136, 128, 124), scar=(214, 150, 120), glow=(255, 210, 120), leather=(110, 72, 50), red=(180, 50, 44))
    drop(m)
    bare(m)
    F = m.F
    # nothing but a belt won forty times, chains round the fists, and scars
    b = F["hip"] + A((0, 0.30, 0))
    m.add(trunk(m), band("leather", b, F["tw"] * 0.62, F["td"] * 0.72, 0.62, 0.12, n=12, box=0.6) + lathe("gold", [(0, 0.66), (0.16, 0.58)], n=12, R=rotm("x", -90), at=b - A((0, 0, F["td"] * 0.72)), box=0.3) + gem("glow", b - A((0, 0, F["td"] * 0.72 + 0.18)), 0.24, 0.4, 0.1, n=6, box=0) + both(lathe("gold", [(0, 0.34), (0.12, 0.30)], n=9, R=euler(x=-90, y=-52), at=b + A((F["tw"] * 0.50, 0, -F["td"] * 0.48)), box=0.1)), gear=True)
    W.tassets(m, "red", 5, 0.9, 0.42, "gold")
    for s in (1, -1):
        w_ = A(F["wr"]) * A((s, 1, 1))
        h_ = A(F["hand"]) * A((s, 1, 1))
        m.add(armj(m) + ("R" if s > 0 else "L"), join([ring("chain", lerp(w_, h_, u) + A((0, 0.05, 0)), 0.36, 0.09, n=8, axis=unit(h_ - w_ + A((0.2 * s, 0.01, 0.1 * (i % 2)))), box=0.05) for i, u in enumerate((-0.4, 0.05, 0.5, 0.95))]) + join([ring("chain", h_ + A((0.1 * s, -0.35 - 0.26 * i, 0)), 0.15, 0.05, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0) for i in range(4)]), gear=True)
    sutures(m, "scar", 4, 2, 0.06)
    onhead(m, both(ring("gold", (0.95, 0.75, 0.02), 0.32, 0.08, n=9, axis=(1, 0.3, 0))))
    rage(m, "glow", back="fire", L=1.7, n=8, w=0.4)
    return m


@design("mid_coral")
def _(k):
    m = body(k, shell=(196, 120, 96), shell2=(244, 206, 170), pearl=(255, 250, 230), glow=(255, 250, 230), barn=(226, 220, 206), weed=(90, 160, 110), coral=(240, 130, 120))
    lo, hi = box(m, "Body")
    # a spire of shell he drags about, a pearl in its mouth
    P, r = [], []
    for i in range(19):
        a = 46 * i
        q = 1 - i / 19
        P.append(A((sn(a) * 0.72 * q, hi[1] + 0.2 + 2.9 * (1 - q) ** 1.1, 0.25 + 0.55 * (1 - q) + cs(a) * 0.72 * q)))
        r.append(0.14 + 0.62 * q)
    axis = lambda p: A((0, p[1], 0.5))
    m.add("Body", limb("shell", P, r, n=7, sq=0, mid=1, box=1.4) + spike("shell2", P[-1], P[-1] + A((0, 0.8, 0.2)), 0.16, n=5) + join([horn("shell2", [P[i] + (P[i] - axis(P[i])) * 0.45, P[i] + (P[i] - axis(P[i])) * 1.7 + A((0, 0.2, 0))], 0.14, 0.02, n=5, box=0.05) for i in range(0, 14, 2)]), gear=True)
    m.add("Body", join([lathe("barn", [(0, 0.16), (0.16, 0.08)], n=6, R=basis(d), at=p, box=0.05) for p, d in skin(m, "Body", 7, OUTW, 3, 0.35)]) + both(tuft("weed", (0.7, hi[1] + 0.3, 0.6), (1, -0.4, 0.4), 1.1, 0.24, 0.2, thick=0.12)), gear=True)
    m.add("Body", blob("pearl", (0, hi[1] + 0.35, lo[2] + 0.35), 0.34, seg=(5, 8), box=0.2) + ring("shell2", (0, hi[1] + 0.35, lo[2] + 0.42), 0.46, 0.12, n=10, axis=(0, 0.2, 1), box=0.1), gear=True)
    m.add("Body", X.fire((0, hi[1] + 2.6, 0.7), 1.8, 0.5, 4, slot="glow", core="pearl") + X.cracks([[(0.72, hi[1] + 0.4, -0.1), (0.62, hi[1] + 1.0, 0.0), (0.72, hi[1] + 1.4, 0.3)], [(-0.75, hi[1] + 0.5, 0.0), (-0.62, hi[1] + 1.1, 0.0), (-0.4, hi[1] + 1.8, 0.2)]], 0.12, "glow"), phase=2, gear=True)
    for s in "RL":
        erupt(m, "Arm" + s, "coral", 4, 0.8, 0.22, "horn", OUTW, 3, apart=0.3)
    return m


@design("mid_crevasse")
def _(k):
    m = body(k, fur=(226, 234, 246), ice=(110, 190, 255), rune=(226, 244, 255), glow=(120, 200, 255), bone=(110, 170, 236))
    drop(m)
    horns(m, [(0.38, -0.55, -0.85), (0.75, -0.75, -1.35), (0.85, 0.05, -1.75), (0.70, 0.95, -1.7)], 0.26, "ice", rings=3)
    W.cape(m, "fur", None, 1.35, 0.5)
    W.collar(m, "fur", n=15, L=0.95, w=0.5, rows=2, spread=0.9, k=1.3)
    hold(m, X.hammer(2.4, 1.1, 0.9, 0.9, "ice", "wood", "rune", None, False, 0.6, 0.11), 36)
    rage(m, "glow", back="crystal", L=2.0, n=8, w=0.45)
    onhead(m, both(join([gem("glow", p, 0.14, 0.7, n=4, box=0) for p in ((0.72, 0.95, -1.7), (0.85, 0.1, -1.75))])), phase=2)
    return m


def cand(p, h=0.5):
    return lathe("wax", [(0, 0.13), (h, 0.10), (h + 0.02, 0.05)], n=6, at=p, box=0.1) + X.fire(A(p) + A((0, h, 0)), 0.34, 0.10, 2, slot="glow", core="glow")


@design("mid_crypt")
def _(k):
    m = body(k, metal=(104, 108, 124), trim=(190, 196, 210), plume=(150, 40, 54), glow=(190, 255, 230), wax=(244, 236, 214), cloth=(70, 34, 44), wood=(90, 74, 62))
    drop(m)
    bare(m, "Head")
    W.helm(m, "visor", "metal", "trim")
    onhead(m, join([tuft("plume", (0, 1.0, -0.1 + 0.18 * i), (0, 1 - 0.25 * i, 0.3 + 0.3 * i), 1.6, 0.5, 0.3, up=(1, 0, 0), thick=0.3) for i in range(5)]), until=2)
    # still keeping the watch: candles on both shoulders and the shield's rim, wax to the elbow
    shoulders(m, lambda r: pauldron("metal", "trim", 2, 1.15)(r) + join([cand((x * r, 0.62 * r - 0.15 * abs(x), z * r), 0.34 + 0.12 * i) for i, (x, z) in enumerate(((0.1, 0.1), (0.5, 0.25), (0.35, -0.35)))]) + join([spike("wax", (0.75 * r, 0.45 * r, z * r), (0.95 * r, -0.35 * r, z * r), 0.1 * r, n=4, box=0) for z in (-0.3, 0.0, 0.3)]))
    g = plate("metal", [(0, 1.2), (0.85, 0.9), (0.8, -0.3), (0, -1.5), (-0.8, -0.3), (-0.85, 0.9)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.09, 0.07, edge="trim", edge_w=0.12, box=0.9) + limb("cloth", [(0, 1.0, -0.12), (0, -1.2, -0.12)], (0.16, 0.03), n=4, box=0) + limb("cloth", [(-0.7, 0.35, -0.12), (0.7, 0.35, -0.12)], (0.03, 0.16), n=4, box=0) + cand((-0.55, 0.95, 0), 0.4) + cand((0, 1.15, 0), 0.5) + cand((0.55, 0.95, 0), 0.35)
    inhand(m, g.move((-0.25, 0.1, -0.35)))
    W.cape(m, "cloth", None, 1.1, 0.5, "trim")
    hold(m, X.sword(2.8, 0.36, "metal", "trim"), 34)
    rage(m, "glow", back="fire", L=1.6, n=8, w=0.36)
    onhead(m, X.fire((0, 0.9, 0.1), 1.8, 0.5, 5, slot="glow", core="wax"), phase=2)
    return m


@design("mid_den")
def _(k):
    m = body(k, bone=(236, 226, 200), leather=(104, 64, 48), metal=(150, 146, 150), glow=(255, 160, 80), scar=(196, 130, 120))
    onback(m, "bone", 8, 1.15, 0.34, "spike", 0.55)
    spiked(m, "Body", A(m.joints["Head"]["at"]) + A((0, -0.1, 0.15)), (0, 0.45, 1), 0.76)
    onhead(m, limb("scar", [(0.75, 0.85, -0.2), (0.45, 0.3, -0.85), (0.3, -0.25, -1.1)], [0.03, 0.08, 0.03], n=4, sq=0, box=0) + limb("scar", [(0.55, 0.95, -0.25), (0.22, 0.35, -0.95)], [0.03, 0.05], n=4, sq=0, box=0))
    onback(m, "glow", 8, 1.7, 0.34, "tuft", 0.6, phase=2)
    cracks(m, "Body", "glow", 6, 1.2, 0.10, OUTW, 3)
    return m


@design("mid_drowned")
def _(k):
    m = body(k, metal=(90, 100, 110), rust=(160, 96, 66), rope=(196, 176, 130), glow=(160, 255, 220), cloth=(40, 60, 90), trim=(226, 190, 100), weed=(84, 150, 100))
    drop(m)
    # an anchor for a weapon, its chain over his shoulder, a pilot's cap, a harbour lamp
    g = limb("metal", [(0, -1.0, 0), (0, 2.6, 0)], 0.14, n=6, box=0.8) + limb("rust", [(-0.75, 0.0, 0), (0.75, 0.0, 0)], 0.12, n=6, box=0.2) + ring("metal", (0, -1.2, 0), 0.28, 0.08, n=9, axis=(0, 0, 1)) + limb("metal", [(-1.15, 1.75, 0), (-0.7, 2.5, 0), (0, 2.8, 0), (0.7, 2.5, 0), (1.15, 1.75, 0)], [0.09, 0.17, 0.20, 0.17, 0.09], n=6, mid=1, box=0.5) + both(plate("metal", [(0, 0.35), (0.35, -0.15), (-0.35, -0.15)], (1.15, 1.85, 0), (0.85, 0.5, 0), (-0.5, 0.85, 0), 0.10, 0.05, box=0.2)) + tuft("weed", (0.3, 2.6, 0.1), (0.2, -1, 0.1), 0.9, 0.25)
    hold(m, g, 40)
    chains(m, "metal", 9, 1)
    onhead(m, blob("cloth", (0, 0.75, 0.0), (1.0, 0.42, 1.05), seg=(4, 10), box=0.4) + band("trim", (0, 0.55, 0), 0.95, 1.0, 0.16, 0.05, n=12, box=0) + plate("dark", [(-0.75, 0), (0.75, 0), (0.55, 0.5), (-0.55, 0.5)], (0, 0.5, -0.95), (1, 0, 0), (0, -0.25, -1), 0.05, 0.03, box=0.1) + gem("trim", (0, 0.75, -1.02), 0.14, 0.24, 0.05, n=5, box=0))
    q, J = lefthand(m)
    lantern_on(m, J, q, 1.7, 0.35, "metal", "glow")
    W.cape(m, "cloth", None, 1.2, 0.6, "trim")
    rage(m, "glow", back="crystal", L=1.6, n=8, w=0.36)
    return m


@design("mid_forge")
def _(k):
    m = body(k, metal=(110, 104, 112), trim=(230, 150, 80), glow=(255, 150, 60), leather=(104, 70, 50), iron=(74, 70, 80))
    drop(m)
    beard(m, None, 2.4, 9, 0.38, flame=True)
    bare(m, "Head")
    onhead(m, blob("iron", (0, 0.32, 0.05), (1.06, 0.95, 1.08), seg=(5, 10), k=2.7, flat=-0.1, box=0.8) + block("trim", (0, 0.32, -1.02), (0.22, 1.1, 0.16), 0.03, box=0.1) + block("iron", (0, 1.35, 0.1), (0.5, 0.55, 1.4), 0.08, box=0.3) + both(block("iron", (0.62, -0.35, -0.8), (0.45, 0.85, 0.3), 0.05, box=0.1)))
    # wears the anvil: a breastplate as thick as a door; two hammers
    lo, hi = box(m, trunk(m))
    m.add(trunk(m), hull("metal", [(s * x, y, z) for s in (1, -1) for x, y, z in ((0.95, hi[1] - 0.35, lo[2] - 0.05), (0.95, hi[1] - 0.95, lo[2] - 0.28), (0.45, hi[1] - 1.45, lo[2] - 0.12), (0.75, hi[1] - 0.35, lo[2] + 0.35), (0.45, hi[1] - 1.45, lo[2] + 0.35))], box=0.8) + block("flame", (0, hi[1] - 0.85, lo[2] - 0.30), (0.5, 0.42, 0.08), 0.03, box=0), gear=True)
    hm = X.hammer(1.9, 1.2, 0.75, 0.75, "metal", "wood", "trim", None, True, 0.5, 0.09)
    hold(m, hm, 36)
    inhand(m, hm.turn(euler(x=-36)))
    shoulders(m, pauldron("iron", "trim", 2, 1.25, 2, "metal"))
    rage(m, "flame", back="fire", L=1.8, n=8, w=0.42)
    return m


@design("mid_fort")
def _(k):
    m = body(k, fur=(120, 92, 66), glow=(255, 120, 80), scar=(196, 140, 110), bone=(236, 226, 200), trim=(196, 150, 84), metal=(130, 124, 126))
    drop(m)
    bare(m, "Head", "Cape")
    shoulders(m, lambda r: join([tuft("fur", (0.2 * r + 0.5 * r * sn(40 * i), 0.45 * r, 0.5 * r * cs(40 * i)), (sn(40 * i) + 0.5, 0.25, cs(40 * i)), 1.1 * r, 0.7 * r, 0.3, thick=0.4) for i in range(9)]))
    sutures(m, "scar", 5, 3, 0.07)
    onhead(m, limb("scar", [(-0.7, 0.75, -0.75), (-0.2, 0.1, -1.05), (0.45, -0.5, -0.95)], [0.03, 0.09, 0.03], n=4, sq=0, box=0) + limb("scar", [(0.75, 0.65, -0.75), (0.2, 0.05, -1.05), (-0.4, -0.55, -0.95)], [0.03, 0.09, 0.03], n=4, sq=0, box=0) + join([tuft("dark", (0, 0.9, -0.3 + 0.25 * i), (0, 1, 0.3), 0.75, 0.4, 0.1, up=(1, 0, 0), thick=0.3) for i in range(4)]))
    # a war horn as long as his leg, a cleaver
    mouth, J = warhorn(m)
    m.add(J, X.fire(mouth, 1.3, 0.45, 4), phase=2, gear=True)
    hold(m, limb("wood", [(0, -0.7, 0), (0, 0.8, 0)], 0.10, n=6) + plate("metal", [(-0.12, 0), (0.75, 0.15), (0.85, 1.9), (0.35, 2.15), (-0.12, 2.0)], (0, 0.75, 0), (0, 0, -1), (0, 1, 0), 0.09, 0.07, edge="trim", box=0.9), 36)
    rage(m, "flame", back="fire", L=1.7, n=8, w=0.4)
    return m


@design("mid_giant")
def _(k):
    m = body(k, white=(246, 244, 236), metal=(166, 164, 170), pot=(70, 72, 84), glow=(255, 160, 90), stew=(190, 110, 60), cloth=(214, 80, 70), wood=(130, 94, 64))
    drop(m)
    bare(m)
    # the kitchen's own giant: a tall white hat, an apron, a ladle as long as a man, a cauldron on his back
    onhead(m, band("white", (0, 0.72, 0.05), 0.92, 0.95, 0.55, 0.06, n=12, sq=0, box=0.4) + join([blob("white", (sn(60 * i) * 0.55, 1.55, 0.05 + cs(60 * i) * 0.55), 0.55, seg=(4, 7), box=0.3) for i in range(6)]) + blob("white", (0, 1.95, 0.05), 0.72, seg=(4, 8), box=0.4))
    lo, hi = box(m, trunk(m))
    m.add(trunk(m), cloth("white", [(x * hi[0] * 0.75, hi[1] - 0.6, lo[2] - 0.06 + 0.35 * x * x) for x in (-1, -0.5, 0, 0.5, 1)], hi[1] - 1.0, 0.15, 0.05, out=(0, 0, -1), rows=4, trim="cloth", trim_h=0.12, box=0.8), gear=True)
    hold(m, limb("wood", [(0, -1.0, 0), (0, 2.6, 0)], 0.12, n=6, box=0.5) + lathe("metal", [(-0.45, 0.10), (-0.30, 0.52), (0.05, 0.72), (0.12, 0.70), (0.0, 0.60)], n=11, at=(0, 3.0, -0.55), box=0.8) + limb("metal", [(0, 2.4, 0), (0, 3.0, 0.05)], 0.13, n=6) + blob("stew", (0, 3.05, -0.55), (0.62, 0.1, 0.62), seg=(3, 9), box=0), 26)
    pot = lathe("pot", [(-0.95, 0.35), (-0.75, 0.85), (-0.1, 1.05), (0.45, 0.80), (0.55, 0.92), (0.65, 0.88)], n=12, box=1.2) + blob("stew", (0, 0.55, 0), (0.78, 0.1, 0.78), seg=(3, 10), box=0) + both(ring("metal", (1.0, 0.15, 0), 0.22, 0.06, n=8, axis=(0, 0, 1)))
    back(m, pot.move((0, 0.2, 1.0)), 0.6, 0.0)
    back(m, X.fire((0, 0.8, 1.0), 2.6, 0.9, 6) + join([blob("stew", (sn(72 * i) * 0.8, 0.9 + 0.3 * (i % 2), 1.0 + cs(72 * i) * 0.8), 0.2, seg=(4, 6), box=0) for i in range(5)]), 0.6, 0.0, phase=2)
    rage(m, "glow", back=None)
    return m


@design("mid_graveyard")
def _(k):
    m = body(k, straw=(220, 194, 120), cloth=(96, 104, 84), glow=(200, 255, 200), metal=(130, 134, 140), wood=(110, 84, 60), dirt=(96, 72, 54), bone=(232, 224, 200))
    drop(m)
    onhead(m, hatwide("straw", "cloth", 2.1, 0.7))
    hold(m, limb("wood", [(0, -1.4, 0), (0, 1.9, 0)], 0.09, n=6) + limb("wood", [(-0.3, -1.4, 0), (0.3, -1.4, 0)], 0.08, n=5, box=0) + plate("metal", [(-0.42, 0), (0.42, 0), (0.45, 0.75), (0, 1.25), (-0.45, 0.75)], (0, 1.85, 0), (1, 0, 0), (0, 1, 0), 0.05, 0.03, crown=0.10, box=0.5) + blob("dirt", (0, 2.5, -0.08), (0.26, 0.3, 0.10), seg=(3, 6), jag=0.1, box=0), 14)
    back(m, limb("cloth", [(0, -0.6, 0.45), (0.1, 0.1, 0.6), (0, 0.7, 0.45), (0.15, 0.95, 0.4)], [0.45, 0.62, 0.35, 0.12], n=8, mid=1, box=0.7) + join([limb("bone", [(0.1 * i - 0.1, 0.7, 0.45), (0.35 * i - 0.35, 1.5, 0.5)], 0.06, n=5, box=0) for i in range(3)]), 0.6, 0.0)
    q, J = lefthand(m)
    lantern_on(m, J, q, 1.3, 0.3, "metal", "glow")
    W.cape(m, "cloth", None, 1.0, 1.0)
    rage(m, "glow", back="crystal", L=1.3, n=7, w=0.3)
    onhead(m, X.fire((0, 1.2, 0.05), 1.3, 0.6, 5, slot="glow", core="straw"), phase=2)
    return m


@design("mid_grove")
def _(k):
    m = body(k, moss=(110, 150, 80), glow=(255, 220, 120), metal=(120, 104, 80), hair2=(206, 204, 200), scar=(196, 160, 150), leaf=(140, 176, 90))
    # an old grey wolf with a mane to the ground, moss in it, and two lanterns hung on it by children
    lo, hi = box(m, "Body")
    n0 = A(m.joints["Head"]["at"])
    m.add("Body", ruff("hair2", n0 + A((0, -0.2, 0.35)), 0.85, 0.85, (0, 0.35, -1), 17, 1.6, 0.5, 1.0, rows=3, seed=4) + join([tuft("hair2", (sn(-60 + 30 * i) * 0.5, n0[1] - 0.6, n0[2] - 0.1), (sn(-60 + 30 * i) * 0.35, -1, -0.25), 1.5, 0.42, 0.1, thick=0.3) for i in range(5)]) + join([blob("moss", (x, hi[1] - 0.02, z), (0.42, 0.14, 0.36), seg=(3, 7), jag=0.1, seed=i, box=0.05) for i, (x, z) in enumerate(((0.25, 0.0), (-0.3, 0.6), (0.1, 1.2)))]), gear=True)
    for i, s in enumerate((1, -1)):
        lantern_on(m, "Body", A((s * (hi[0] + 0.35), hi[1] - 0.05, 0.3)), 1.1, 0.4, "metal", "glow", name="Sway%d" % (i + 1))
        m.add("Body", limb("metal", [(0, hi[1] + 0.05, 0.3), (s * (hi[0] + 0.35), hi[1] - 0.02, 0.3)], 0.05, n=4, box=0), gear=True)
    onhead(m, limb("scar", [(-0.75, 0.75, -0.3), (-0.45, 0.2, -0.85), (-0.35, -0.25, -1.1)], [0.03, 0.08, 0.03], n=4, sq=0, box=0) + join([tuft("hair2", (s * 0.35, -0.5, -1.0), (s * 0.35, -1, 0.0), 0.95, 0.24, 0.1, thick=0.25) for s in (1, -1, 0.4, -0.4)]))
    onback(m, "glow", 8, 1.6, 0.36, "tuft", 0.6, phase=2)
    m.add("Body", both(X.fire((hi[0] + 0.35, hi[1] - 0.5, 0.3), 1.6, 0.45, 4)), phase=2, gear=True)
    cracks(m, "Body", "glow", 4, 1.1, 0.09, OUTW, 3)
    return m


@design("mid_hive")
def _(k):
    m = body(k, amber=(255, 180, 64), glow=(255, 226, 130), trim=(255, 214, 120))
    m.glow |= {"amber"}
    # a soldier poured over with amber: a slab for a brow, a tower shield of it on each foreleg
    onhead(m, gem("amber", (0, 0.75, -0.35), 0.75, 2.4, 0.4, n=6, low=0.25, R=euler(x=-12), box=0.6) + both(gem("amber", (0.75, 0.55, -0.15), 0.42, 1.5, n=5, low=0.3, R=euler(z=-32), box=0.3)))
    for J2 in ("Body", "Abdomen"):
        for p, d in skin(m, J2, 7, UPW, 3, 0.45):
            m.add(J2, gem("amber", p + d * 0.05, 0.42, 0.5, 0.42, n=6, low=0.4, R=basis(d), box=0.25), gear=True)
    for s in (1, -1):
        j = "LegR1" if s > 0 else "LegL1"
        at = A(m.joints[j]["at"]) + A((s * 0.55, 0.25, -0.45))
        m.add(j, plate("amber", [(-0.6, 0.9), (0, 1.25), (0.6, 0.9), (0.55, -0.6), (0, -0.95), (-0.55, -0.6)], at, (0.85, 0, s * 0.5), (0, 1, 0.1), 0.12, 0.08, edge="trim", box=0.6), gear=True, until=2)
    erupt(m, "Abdomen", "glow", 9, 1.8, 0.45, "crystal", UPW, 5)
    erupt(m, "Body", "amber", 5, 1.5, 0.42, "crystal", UPW, 7)
    onhead(m, both(limb("glow", [(0.3, 1.9, -0.5), (0.15, 1.2, -0.72), (0.35, 0.6, -0.75)], [0.03, 0.09, 0.03], n=4, box=0)), phase=2)
    return m


@design("mid_ice")
def _(k):
    m = body(k, ice=(150, 214, 255), rune=(240, 250, 255), glow=(160, 240, 255), snow=(250, 252, 255))
    lo, hi = box(m, "Body")
    # a whole iceberg has settled on him, and a beard of icicles
    m.add("Body", rock("ice", (0, hi[1] + 0.25, 0.35), (hi[0] * 1.05, 0.85, (hi[2] - lo[2]) * 0.42), 5, 2.6, 0.16, seg=(5, 9), box=1.4) + blob("snow", (0, hi[1] + 0.95, 0.35), (hi[0] * 0.75, 0.22, (hi[2] - lo[2]) * 0.30), seg=(3, 8), jag=0.06, box=0.4) + both(join([spike("rune", (hi[0] * 0.95, hi[1] + 0.05, z), (hi[0] * 1.0, hi[1] - 1.0 - 0.2 * (i % 2), z), 0.15, n=5, box=0.1) for i, z in enumerate((-0.5, 0.0, 0.5, 1.0))])), gear=True, until=2)
    onhead(m, join([spike("ice" if i % 2 else "rune", (sn(-60 + 15 * i) * 0.6, -0.55, -0.75 - 0.35 * cs(-60 + 15 * i)), (sn(-60 + 15 * i) * 0.65, -1.5 - 1.2 * cs(-60 + 15 * i), -0.8 - 0.35 * cs(-60 + 15 * i)), 0.16, n=5, box=0.1) for i in range(9)]))
    m.add("Body", crystals("glow", (0, hi[1], 0.3), (0, 1, 0.2), 11, 2.4, 0.5, 0.95, 4, tip="rune", k=5), gear=True, phase=2)
    cracks(m, "Body", "glow", 6, 1.3, 0.10, OUTW, 3)
    return m

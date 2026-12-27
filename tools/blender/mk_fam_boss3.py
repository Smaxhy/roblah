"""the bosses of the classes, the stories and the world's story (no place of their own)"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_kin2 import cog  # noqa: F401
from mk_fam_golems import on
from mk_kinds import DESIGNS
import mk_fam_odd  # noqa: F401 (the hollow king)
import mk_fam_folk3  # noqa: F401 (the demon noble, the ice elves' warchief)


def armj(m):
    return "Fore" if "ForeR" in m.joints else "Arm"


def fist(m):
    """the middle of the right hand, on a body whose maker never named it"""
    m.F.setdefault("handJ", armj(m))
    for q in ("grip", "hand"):
        if q in m.F:
            return A(m.F[q])
    lo, hi = box(m, armj(m) + "R")
    return A(((lo[0] + hi[0]) / 2, lo[1] + 0.35, (lo[2] + hi[2]) / 2))


def lefthand(m):
    return fist(m) * A((-1, 1, 1)), armj(m) + "L"


def bell(k=1.0, slot="trim", clap="dark"):
    return (lathe(slot, [(-0.62, 0.62), (-0.52, 0.56), (-0.10, 0.36), (0.25, 0.30), (0.40, 0.10)], n=11, box=1.0) + ring(slot, (0, -0.60, 0), 0.62, 0.07, n=11, box=0) + ring(slot, (0, 0.50, 0), 0.14, 0.05, n=8, axis=(0, 0, 1)) + limb(clap, [(0, -0.1, 0), (0, -0.62, 0)], 0.04, n=4, box=0) + blob(clap, (0, -0.72, 0), 0.13, seg=(4, 6), box=0)).scale(k)


def key(L=1.0, slot="key", w=0.10):
    return limb(slot, [(0, 0, 0), (0, L, 0)], w * 0.6, n=5, box=0.4) + ring(slot, (0, -w * 1.8, 0), w * 2.4, w * 0.5, n=9, axis=(0, 0, 1), box=0.1) + block(slot, (w * 1.7, L * 0.93, 0), (w * 3, w * 1.3, w), 0.01, box=0.1) + block(slot, (w * 2.0, L * 0.74, 0), (w * 3.6, w * 1.3, w), 0.01, box=0.1)


def ledger(k=1.0, cover="cloth2", pg="paper"):
    return (block(cover, (0, 0, 0), (0.95, 1.2, 0.10), 0.02, box=0.8) + block(pg, (0, 0, -0.09), (0.85, 1.1, 0.12), 0.01, box=0) + join([block("dark", (0, 0.35 - 0.16 * i, -0.16), (0.6 - 0.1 * (i % 3), 0.04, 0.02), 0, box=0) for i in range(5)])).scale(k)


def drips(m, slot, n=9, L=1.4):
    onhead(m, join([spike(slot, ((-1 + 2 * i / (n - 1)) * 0.72, -0.5, -0.82 + 0.3 * (-1 + 2 * i / (n - 1)) ** 2), ((-1 + 2 * i / (n - 1)) * 0.85, -0.5 - L * (1 - 0.5 * abs(-1 + 2 * i / (n - 1))), -0.95), 0.16, n=5, box=0.1) for i in range(n)]))


# ── the classes' ─────────────────────────────────────────────────────────────
@design("bat_matriarch")
def _(k):
    m = body(k, silver=(214, 220, 236), glow=(255, 150, 200), wing3=(120, 60, 100))
    grow(m, "Wing*", 1.3)
    crown_(m, "silver", "glow", 9, 0.95, 0.5, w=0.14, lean=0.25)
    for i, (x, y) in enumerate(((0.30, 0.45), (0.58, 0.55), (0.18, 0.66), (0.72, 0.30), (0.45, 0.30))):
        onhead(m, both(blob("eye", (x, y, -0.95 + 0.25 * x), 0.10 - 0.008 * i, seg=(4, 6), box=0)))
    lo, hi = box(m, "Body")
    m.add("Body", ruff("silver", (0, hi[1] - 0.25, lo[2] + 0.25), 0.62, 0.55, (0, 0.2, -0.4), 15, 0.85, 0.36, 0.9, rows=2, seed=5), gear=True)
    for q, s in ((1, "R"), (-1, "L")):  # (her brood hangs under her wings)
        P = A(m.joints["WingR"]["at"]) + A((1.0, -0.35, 0.1))
        for i in range(3):
            p = (P + A((0.6 * i, -0.05 * i, 0.05))) * A((q, 1, 1))
            m.add("Wing" + s, blob("skin", p - A((0, 0.24, 0)), (0.15, 0.24, 0.13), seg=(4, 6), box=0.15) + both(spike("wing3", (0.05, 0, 0), (0.16, -0.42, 0.05), 0.09, n=4, box=0)).move(p - A((0, 0.10, 0))) + eyes(p - A((-0.05, 0.36, 0.12)), 0.05, 0.06, 0, slot="glow", socket=None), gear=True, until=2)
    erupt(m, "Body", "glow", 8, 1.3, 0.3, "tuft", BACK, 3)
    for i in range(4):
        p = A(m.joints["WingR"]["at"]) + A((0.6 + 0.6 * i, -0.1, 0.0))
        m.pair("Wing", limb("glow", [p, p + A((0.15, -0.55, 0.0)), p + A((-0.05, -1.05, 0.05))], [0.07, 0.06, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    return m


@design("bone_captain")
def _(k):
    m = body(k, plume=(70, 74, 130), plume2=(110, 200, 236), metal=(96, 100, 122), trim=(196, 170, 104), cloth=(48, 50, 84), glow=(140, 220, 255))
    drop(m)
    W.helm(m, "plain", "metal", "trim")
    onhead(m, join([tuft("plume" if i % 2 else "plume2", (0, 1.05 + 0.15 * cs(-40 + 24 * i), -0.55 + 0.26 * i), (0, 1, 0.25 * i - 0.2), 1.35 - 0.05 * i, 0.55, 0.1, up=(1, 0, 0), thick=0.3) for i in range(7)]), until=2)
    W.cape(m, "cloth", None, 1.2, 0.8, "trim")
    shoulders(m, pauldron("metal", "trim", 2, 1.3))
    W.breast(m, "metal", "trim", back=False)
    hold(m, X.sword(2.9, 0.42, "metal", "trim", glow="glow"), 34)
    q, J = lefthand(m)
    m.add(J, X.shield("round", 0.95, "cloth", "trim", "metal", "glow", 0).move(q + A((-0.25, 0.1, -0.2))), gear=True, until=2)
    back(m, X.banner(3.6, 1.0, 1.6, "cloth", "bone", "bone", "glow", "trim").move(-0.4, -0.3, 0.1), 0.6, 0.05)
    rage(m, "glow", back="fire", L=1.3, n=7, w=0.3)
    onhead(m, X.fire((0, 0.75, 0.05), 1.7, 0.45, 5, slot="glow", core="plume2"), phase=2)
    return m


@design("brood_mother")
def _(k):
    m = body(k, silk=(244, 240, 226), egg=(250, 236, 206), yolk=(255, 130, 120), glow=(255, 130, 120), bone=(236, 226, 200))
    m.glow |= {"yolk"}
    # the whole back is eggs, wrapped in silk; hurt, they burn from inside and break
    P = skin(m, "Abdomen", 15, UPW, 2, 0.42)
    for i, (p, d) in enumerate(P):
        r = 0.36 + 0.10 * (i % 3)
        m.add("Abdomen", blob("egg", p + d * r * 0.5, (r * 0.82, r, r * 0.82), seg=(5, 7), k=2, R=basis(d), box=0.35), gear=True)
        m.add("Abdomen", blob("yolk", p + d * r * 0.62, (r * 0.86, r * 1.02, r * 0.86), seg=(4, 6), k=2, R=basis(d), box=0) if i % 2 else tuft("egg", p + d * r * 1.2, d, 0.42, 0.42, 0, thick=0.2), phase=2, gear=True)
    for i in range(4):
        lo, hi = box(m, "Abdomen", True)
        z = lo[2] + (hi[2] - lo[2]) * (0.2 + 0.2 * i)
        m.add("Abdomen", limb("silk", [(sn(a) * (hi[0]) * 0.92, (lo[1] + hi[1]) / 2 + cs(a) * (hi[1] - lo[1]) * 0.46, z + 0.1 * sn(a * 3)) for a in range(-100, 101, 25)], (0.05, 0.03), n=4, box=0), gear=True)
    for j in m.order:
        if j[:4] in ("LegR", "LegL"):
            for p, d in skin(m, j, 3, UPW, 3, 0.45):
                m.add(j, horn("bone", [p, p + d * 0.3 + A((0, 0, 0.03)), p + d * 0.5 + A((0, 0.15, 0))], 0.09, 0.01, n=4, mid=0, box=0.05), gear=True)
    erupt(m, "Abdomen", "glow", 6, 1.1, 0.4, "crystal", UPW, 6)
    rage(m, "glow", back=None, arms=False)
    return m


@design("dark_matriarch")
def _(k):
    m = body(k, silk=(226, 210, 250), glow=(226, 130, 255), trim=(206, 180, 236), cloth=(72, 42, 104), cloth2=(44, 26, 70), leg=(38, 28, 52))
    # a web is her halo; a spider's legs come out of her back, folded like a throne
    c, r, J = hr_(m)
    p = c + A((0, 0.5 * r, 0.9 * r))
    m.joint("Whirl1", J, p)
    g = G()
    for i in range(10):
        a = 36 * i
        g = g + limb("silk", [p, p + A((sn(a), cs(a), 0)) * 3.0 * r], [0.045, 0.03], n=3, box=0)
        for q in (1.3, 2.0, 2.7):
            b = a + 36
            g = g + limb("silk", [p + A((sn(a), cs(a), 0)) * q * r, p + A((sn(a + 18), cs(a + 18), 0)) * q * 0.86 * r, p + A((sn(b), cs(b), 0)) * q * r], 0.03, n=3, box=0)
    m.add("Whirl1", g, gear=True)
    for i in range(4):
        b = W.rear(m, 0.9 - 0.16 * i, 0.25, 0)
        a = 62 - 30 * i
        e = b + A((1.35 * cs(a), 1.35 * sn(a) + 0.25, 0.75))
        t = e + A((1.0, -0.75 - 0.25 * i, -0.65))
        for s in (1, -1):
            M_ = A((s, 1, 1))
            m.add(trunk(m), limb("leg", [b * M_, e * M_, t * M_], [0.13, 0.11, 0.02], n=5, mid=1, box=0.3) + spike("glow", e * M_, e * M_ + A((0, 0.35, 0.1)), 0.08, n=4, box=0), gear=True)
    neckruff(m, ("cloth", "cloth2"), 11, 0.7, 0.45, back=1.8)
    onhead(m, both(blob("eye", (0.22, 0.55, -0.92), 0.09, seg=(4, 6), box=0) + blob("eye", (0.45, 0.48, -0.86), 0.07, seg=(4, 6), box=0)))
    rage(m, "glow", back=None)
    for i in range(4):
        b = W.rear(m, 0.9 - 0.16 * i, 0.25, 0)
        a = 62 - 30 * i
        e = b + A((1.35 * cs(a), 1.35 * sn(a) + 0.25, 0.75))
        m.add(trunk(m), both(X.fire(e, 1.1, 0.3, 3, slot="glow", core="silk")), phase=2, gear=True)
    return m


@design("dragonkin_tyrant")
def _(k):
    m = body(k, cloth=(120, 40, 60), trim=(255, 190, 90), horn=(240, 214, 170), glow=(255, 120, 90), scale=(110, 70, 140))
    horns(m, [(0.5, 0.6, 0.2), (0.85, 1.4, 0.7), (0.95, 2.0, 1.6), (0.7, 2.3, 2.6)], 0.26, rings=4)
    crown_(m, "trim", "glow", 7, 0.75, 0.55, w=0.16)
    lo, hi = box(m, "Body")
    z1 = hi[2] - 0.2
    # a king's cloth over a beast's back, down both sides
    for s in (1, -1):
        T = [A((s * 0.25, hi[1] + 0.06, lo[2] + 0.5 + (hi[2] - lo[2] - 0.7) * i / 4)) for i in range(5)]
        m.add("Body", cloth("cloth", [t + A((s * 0.45, -0.18, 0)) for t in T], hi[1] * 0.72, 0.35, 0.3, out=(s, 0, 0), trim="trim", trim_h=0.12, rows=3, box=0.8), gear=True)
    m.add("Body", block("cloth", (0, hi[1] + 0.02, (lo[2] + hi[2]) / 2 - 0.05), (1.35, 0.14, hi[2] - lo[2] - 0.7), 0.05, box=0.4), gear=True)
    for i in range(6):
        z = lo[2] + 0.35 + (hi[2] - lo[2] - 0.5) * i / 5
        m.add("Body", horn("horn", [(0, hi[1], z), (0, hi[1] + 0.55, z + 0.2), (0, hi[1] + 0.95 - 0.08 * i, z + 0.55)], 0.18, 0.02, n=5, mid=1, box=0.2), gear=True)
    erupt(m, "Body", "flame", 9, 2.0, 0.45, "fire", UPW, 3)
    cracks(m, "Body", "glow", 6, 1.3, 0.11, OUTW, 4)
    if "Jaw" in m.joints:
        m.add("Jaw", X.fire(hr_(m)[0] + A((0, -0.5, -1.6)) * hr_(m)[1], 1.6, 0.45, 4, lean=(0, 0, -1.3)), phase=2, gear=True)
    return m


@design("elf_huntmaster")
def _(k):
    m = body(k, leaf=(108, 154, 74), leaf2=(156, 180, 84), wood=(120, 92, 60), glow=(190, 255, 150), horn=(214, 196, 160), fur=(120, 96, 70), feather=(150, 112, 78), bone=(236, 226, 200))
    drop(m)
    horns(m, [(0.4, 0.75, 0.1), (1.0, 1.55, 0.25), (1.15, 2.5, 0.35), (0.9, 3.3, 0.1)], 0.13, "horn", n=5)
    for P in ([(1.0, 1.55, 0.25), (1.75, 1.8, -0.15), (2.1, 2.35, -0.35)], [(1.15, 2.5, 0.35), (1.85, 2.9, 0.2), (2.05, 3.5, 0.1)], [(0.7, 1.15, 0.2), (0.95, 1.2, -0.5), (1.0, 1.6, -0.85)]):
        horns(m, P, 0.09, "horn", n=5)
    W.feathercloak(m, "leaf", 4, 9, 0.75)
    neckruff(m, ("leaf", "leaf2"), 11, 0.75, 0.45, back=1.5)
    q, J = lefthand(m)
    m.add(J, X.bow(4.6, "wood", "trim" if "trim" in m.slots else "leaf2", "bone", 0.95, 0.11, 0.18, "glow").move(q), gear=True)
    W.quiver(m, 1.3)
    W.pal(m, "hawk", 1.1)
    rage(m, "glow", back=None)
    erupt(m, trunk(m), ("glow", "leaf2"), 9, 1.4, 0.4, "tuft", BACK, 4)
    onhead(m, both(join([gem("glow", p, 0.14, 0.5, n=4, box=0) for p in ((0.9, 3.3, 0.1), (2.1, 2.35, -0.35), (2.05, 3.5, 0.1))])), phase=2)
    return m


@design("forge_lord")
def _(k):
    m = body(k, metal=(120, 112, 118), iron=(76, 72, 82), trim=(236, 160, 80), glow=(255, 176, 80), hair=(236, 120, 50), leather=(110, 72, 50))
    drop(m)
    beard(m, None, 2.3, 9, 0.36, flame=True)
    # a whole forge on his back: hood, chimney, bellows; tongs in one hand
    g = block("iron", (0, -0.35, 0.55), (1.9, 1.3, 0.95), 0.10, box=1.2) + block("flame", (0, -0.35, 1.04), (1.0, 0.6, 0.05), 0.02, box=0.2) + hull("metal", [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.0, 0.35, 0.10), (1.0, 0.35, 1.05), (0.38, 1.15, 0.32), (0.38, 1.15, 0.82))], box=0.8) + lathe("iron", [(1.1, 0.34), (2.5, 0.30), (2.55, 0.42), (2.7, 0.40)], n=8, at=(0, 0, 0.57), box=0.7)
    back(m, g, 0.62, 0.0)
    back(m, X.fire((0, 2.6, 0.57), 1.0, 0.35, 3), 0.62, 0.0)
    back(m, X.fire((0, 2.5, 0.57), 2.6, 0.75, 5) + X.fire((0, -0.4, 1.1), 1.5, 0.6, 3), 0.62, 0.0, phase=2)
    hold(m, X.hammer(2.6, 1.7, 0.95, 0.95, "metal", "wood", "trim", "glow", False, 0.7, 0.10), 30)
    q, J = lefthand(m)
    m.add(J, limb("iron", [q + A((-0.12, 0.6, 0.2)), q, q + A((0.10, -0.5, -0.9)), q + A((0.02, -0.65, -1.4))], 0.06, n=5, box=0.2) + limb("iron", [q + A((0.12, 0.6, 0.2)), q, q + A((-0.10, -0.5, -0.9)), q + A((-0.02, -0.65, -1.4))], 0.06, n=5, box=0) + block("flame", q + A((0, -0.72, -1.55)), (0.3, 0.26, 0.6), 0.04, R=euler(x=18), box=0.2), gear=True)
    shoulders(m, pauldron("metal", "trim", 2, 1.3, 1, "trim"))
    rage(m, "flame", back=None)
    return m


@design("frost_bear")
def _(k):
    m = body(k, ice=(140, 206, 255), rune=(236, 248, 255), glow=(150, 236, 255))
    crown_(m, "ice", None, 8, 1.1, 0.6, style="ice", w=0.2, lean=0.45)
    lo, hi = box(m, "Body")
    for i in range(6):
        z = lo[2] + 0.35 + (hi[2] - lo[2] - 0.55) * i / 5
        for s in (-1, 0, 1):
            m.add("Body", gem("ice" if (i + s) % 2 else "rune", (s * 0.42, hi[1] + 0.32 - 0.14 * abs(s), z + 0.1), 0.30, 1.7 - 0.12 * abs(i - 2) - 0.4 * abs(s), n=5, low=0.3, R=euler(x=24, z=-s * 26), box=0.3), gear=True)
    drips(m, "ice", 7, 1.2)
    erupt(m, "Body", "glow", 9, 2.2, 0.45, "crystal", UPW, 5)
    cracks(m, "Body", "glow", 6, 1.2, 0.10, OUTW, 3)
    return m


@design("frost_jarl")
def _(k):
    m = body(k, ice=(130, 200, 250), rune=(236, 248, 255), glow=(150, 236, 255), fur=(236, 240, 248), metal=(130, 142, 166), horn=(226, 222, 214))
    drop(m)
    horns(m, [(0.85, 0.5, 0.05), (1.7, 0.55, 0.0), (2.4, 1.2, -0.1), (2.5, 2.2, -0.45), (2.1, 2.9, -0.8)], 0.32, "horn", rings=5)
    shoulders(m, cluster("ice", 6, 2.3, 0.55, (0.7, 1, 0.1), "rune"))
    W.cape(m, "fur", None, 1.25, 0.4, "ice")
    beard(m, "rune", 2.2, 9, 0.36)
    hold(m, X.axe(3.4, 2.0, 2.0, "ice", True, "wood", 0.12, True, "rune", None, None, 1.2), 34)
    rage(m, "glow", back="crystal", L=2.4, n=9, w=0.5)
    return m


@design("goblin_chief")
def _(k):
    m = body(k, metal=(150, 140, 130), fur=(120, 84, 58), glow=(255, 206, 90), red=(196, 64, 46), bone=(240, 230, 200))
    drop(m)
    crown_(m, "metal", None, 7, 1.3, 0.55, w=0.2, lean=0.15)
    W.collar(m, "fur", n=15, L=0.85, w=0.42, rows=2, spread=0.9, k=1.35)
    shoulders(m, lambda r: join([tuft("fur", (0.2 * r + 0.4 * r * sn(40 * i), 0.55 * r - 0.1 * (i % 2), 0.5 * r * cs(40 * i)), (sn(40 * i) + 0.4, 0.4, cs(40 * i)), 0.95 * r, 0.62 * r, 0.3, thick=0.4) for i in range(9)]) + X.skull("bone", (0.45 * r, 0.62 * r, -0.35 * r), 0.42 * r))
    hold(m, X.club(3.0, 0.62, "wood", "metal", 8, 2, "metal"), 40)
    # his chair comes with him: a throne of junk strapped to the back
    back(m, block("wood", (0, 0.4, 0.25), (1.7, 2.6, 0.18), 0.04, R=rotm("z", 4), box=1.0) + join([spike("wood", (-0.7 + 0.35 * i, 1.6 + 0.1 * (i % 2), 0.25), (-0.8 + 0.4 * i, 2.7 + 0.3 * (i % 2), 0.3), 0.14, n=4, box=0.1) for i in range(5)]) + block("red", (0, 0.4, 0.40), (1.2, 1.8, 0.10), 0.04, box=0) + X.skull("bone", (0, 1.9, 0.15), 0.34), 0.55, 0.02)
    rage(m, "glow", back=None)
    back(m, X.fire((-0.6, 2.3, 0.3), 1.6, 0.4, 3) + X.fire((0.6, 2.3, 0.3), 1.9, 0.42, 3) + X.fire((0, 2.6, 0.3), 2.2, 0.45, 4), 0.55, 0.02, phase=2)
    return m


@design("golem_lord")
def _(k):
    m = body(k, metal=(110, 108, 118), trim=(236, 186, 90), glow=(255, 196, 100), stone2=(150, 146, 142))
    crown_(m, "metal", "glow", 7, 1.5, 0.75, style="gothic", w=0.30, lean=0.06, k=1.1)
    t = trunk(m)
    lo, hi = box(m, t)
    q = A((0, lo[1] + (hi[1] - lo[1]) * 0.62, lo[2] - 0.06))
    m.joint("Pulse1", t, q)
    m.add(t, ring("metal", q + A((0, 0, 0.05)), 0.86, 0.20, n=8, axis=(0, 0, 1), box=0.4) + join([block("metal", q + A((sn(45 * i + 22), cs(45 * i + 22), 0)) * 1.0, (0.30, 0.42, 0.34), 0.05, R=rotm("z", -45 * i - 22), box=0.1) for i in range(8)]), gear=True)
    m.add("Pulse1", gem("glow", q, 0.62, 1.25, 0.42, n=6, box=0.4) + ring("trim", q - A((0, 0, 0.1)), 0.74, 0.06, n=8, axis=(0, 0, 1)), gear=True)
    shoulders(m, lambda r: block("stone2", (0.25 * r, 0.55 * r, 0), (2.0 * r, 0.9 * r, 2.0 * r), 0.18 * r, R=euler(z=-14), box=0.9) + block("metal", (0.25 * r, 1.05 * r, 0), (1.4 * r, 0.28 * r, 1.4 * r), 0.06, R=euler(z=-14), box=0.3) + join([spike("metal", (0.2 * r + 0.6 * r * x, 1.1 * r - 0.15 * r * x, 0.6 * r * z), (0.25 * r + 0.85 * r * x, 1.95 * r - 0.15 * r * x, 0.85 * r * z), 0.2 * r, n=4, box=0.1) for x in (-1, 1) for z in (-1, 1)]))
    rage(m, "glow", back="crystal", L=2.2, n=8, w=0.55)
    m.add("Pulse1", join([spike("glow", q + A((sn(45 * i), cs(45 * i), 0)) * 0.7, q + A((sn(45 * i), cs(45 * i), -0.35)) * A((1.75, 1.75, 1)) - A((0, 0, 0.1)), 0.14, n=4, box=0) for i in range(8)]), phase=2, gear=True)
    return m


@design("hive_matron")
def _(k):
    m = body(k, amber=(255, 190, 80), wing=(255, 222, 160), wing2=(200, 120, 60), trim=(240, 200, 110), glow=(255, 220, 130))
    m.glow |= {"amber"}
    m.clear["wing"] = 0.25
    grow(m, "Abdomen", 1.6)
    crown_(m, "amber", None, 8, 1.4, 0.6, w=0.2, lean=0.45)
    lo, hi = box(m, "Body")
    at = A((0.25, hi[1] - 0.05, 0.1))
    m.jpair("Wing", "Body", at)
    for (dx, dy, dz), L, w in (((1, 0.75, 0.15), 3.0, 0.55), ((1, 0.35, 0.85), 2.5, 0.45)):
        d = unit(A((dx, dy, dz)))
        v = unit(np.cross(d, A((0, 1, 0.3))))
        m.pair("Wing", plate("wing", [(0, -w * 0.25), (L * 0.35, -w * 0.9), (L * 0.8, -w), (L, -w * 0.2), (L * 0.85, w * 0.75), (L * 0.4, w * 0.6), (0, w * 0.25)], at, d, v, 0.02, 0.02, edge="wing2", box=0.8) + limb("wing2", [at, at + d * L * 0.95], [0.06, 0.02], n=4, sq=0, box=0), gear=True)
    l2, h2 = box(m, "Abdomen")
    for i in range(4):  # (full of eggs: bright windows down both sides)
        for s in (1, -1):
            z = l2[2] + (h2[2] - l2[2]) * (0.25 + 0.18 * i)
            m.add("Abdomen", gem("amber", (s * h2[0] * 0.86, (l2[1] + h2[1]) / 2 + 0.05, z), 0.42, 0.55, 0.42, n=6, box=0.15), gear=True)
    m.add("Body", ruff("trim", (0, (lo[1] + hi[1]) / 2, lo[2] + 0.12), (hi[0] - lo[0]) * 0.5, (hi[1] - lo[1]) * 0.5, (0, 0.2, -1), 13, 0.7, 0.36, 0.8, rows=2, seed=4), gear=True)
    erupt(m, "Abdomen", "amber", 9, 1.8, 0.5, "crystal", UPW, 5)
    cracks(m, "Abdomen", "glow", 6, 1.2, 0.10, OUTW, 3)
    return m


@design("hob_captain")
def _(k):
    m = body(k, metal=(150, 146, 150), metal2=(104, 100, 108), cloth=(150, 40, 44), trim=(226, 180, 90), glow=(255, 176, 70), plume=(196, 50, 50))
    drop(m)
    bare(m, "Head")
    W.helm(m, "visor", "metal", "trim")
    onhead(m, join([tuft("plume", (0, 1.15, -0.4 + 0.2 * i), (0, 1, 0.3 * i - 0.1), 1.3, 0.5, 0.15, up=(1, 0, 0), thick=0.35) for i in range(6)]), until=2)
    W.cape(m, "cloth", None, 1.3, 0.1, "trim")
    W.breast(m, "metal", "trim")
    shoulders(m, pauldron("metal", "trim", 3, 1.35))
    q, J = lefthand(m)
    m.add(J, (plate("metal", [(-0.85, 1.2), (0.85, 1.2), (0.85, -0.2), (0, -1.5), (-0.85, -0.2)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="trim", edge_w=0.12, crown=0.12, box=1.2) + plate("cloth", [(-0.2, 0.9), (0.2, 0.9), (0.2, -0.9), (-0.2, -0.9)], (0, 0.05, -0.16), (1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0) + plate("cloth", [(-0.6, 0.5), (0.6, 0.5), (0.6, 0.15), (-0.6, 0.15)], (0, 0.05, -0.16), (1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0)).move(q + A((-0.2, 0, -0.35))), gear=True, until=2)
    m.add(J, plate("metal2", [(-0.85, 1.2), (0.1, 1.2), (-0.15, 0.5), (0.3, 0.1), (-0.3, -0.7), (-0.85, -0.2)], q + A((-0.2, 0, -0.35)), (1, 0, 0), (0, 1, 0), 0.10, 0.05, edge="trim", box=0.5), gear=True, phase=2)
    hold(m, X.sword(3.0, 0.5, "metal", "trim"), 34)
    rage(m, "flame", back="fire", L=1.4, n=7, w=0.34)
    return m


# (three who are bosses under their kind's own name: the kind's model, and what shows once it is hurt)
KING, NOBLE, CHIEF = DESIGNS["hollow_king"], DESIGNS["demon_noble"], DESIGNS["ice_elf_warchief"]


@design("hollow_king")
def _(k):
    m = pal(KING(k), void=(24, 18, 34), rim=(255, 90, 90))
    m.glow |= {"rim"}
    erupt(m, trunk(m), ("void", "rim"), 9, 1.9, 0.45, "crystal", BACK, 4)
    erupt(m, trunk(m), "rim", 8, 1.4, 0.35, "fire", OUTW, 6)
    rage(m, "rim", back=None, arms=False)
    return m


@design("demon_noble")
def _(k):
    m = pal(NOBLE(k), rim=(255, 110, 90))
    m.glow |= {"rim"}
    rage(m, "rim", back="fire", L=1.8, n=9, w=0.42)
    return m


@design("ice_elf_warchief")
def _(k):
    m = pal(CHIEF(k), rim=(170, 240, 255))
    m.glow |= {"rim"}
    rage(m, "rim", back="crystal", L=1.9, n=9, w=0.4)
    return m


@design("kobold_tunnel_boss")
def _(k):
    m = body(k, metal=(150, 140, 130), rust=(170, 100, 64), wood=(140, 104, 68), trim=(250, 196, 80), lamp=(255, 230, 150), ore=(130, 220, 255), glow=(255, 224, 130), coal=(60, 54, 56))
    m.glow |= {"lamp", "ore"}
    drop(m)
    # a whole mine cart on his back, heaped; a drill for a spear
    g = hull("rust", [(s * x, y, z) for s in (1, -1) for x, y, z in ((0.75, -0.6, 0.15), (0.75, -0.6, 1.1), (1.05, 0.55, 0.02), (1.05, 0.55, 1.35))], box=1.5) + block("metal", (0, 0.55, 0.68), (2.25, 0.14, 1.45), 0.03, box=0.2)
    for s in (1, -1):
        for z in (0.3, 1.0):
            g = g + lathe("metal", [(-0.08, 0.32), (0.08, 0.32)], n=10, R=rotm("z", 90), at=(s * 0.95, -0.72, z), box=0.1)
    g = g + join([rock("ore" if i % 4 == 1 else "coal" if i % 2 else "rust", (-0.7 + 0.35 * (i % 5), 0.75 + 0.30 * (i // 5), 0.45 + 0.25 * (i % 3)), 0.34, i, 3, 0.18, box=0.1) for i in range(12)])
    back(m, g, 0.62, 0.0)
    lantern_on(m, trunk(m), W.rear(m, 0.62, 0, 0) + A((0.95, 1.4, 1.1)), 1.1, 0.25, "metal", "lamp", name="Sway1")
    onhead(m, lathe("trim", [(0.36, 1.50), (0.44, 1.42), (0.52, 1.12), (1.0, 0.88), (1.22, 0.32)], n=10, box=0.8) + lathe("metal", [(0, 0.28), (0.18, 0.34)], n=9, R=rotm("x", -90), at=(0, 0.75, -1.05), box=0.1) + blob("lamp", (0, 0.75, -1.24), 0.27, seg=(4, 8), box=0.2))
    hold(m, limb("wood", [(0, -1.4, 0), (0, 1.2, 0)], 0.09, n=6) + lathe("metal", [(1.1, 0.42), (1.4, 0.46), (2.0, 0.28), (2.7, 0.03)], n=8, box=1.0) + join([limb("dark", [(sn(a + 70 * q) * (0.44 - 0.14 * q), 1.35 + 0.42 * q, cs(a + 70 * q) * (0.44 - 0.14 * q)) for q in range(4)], [0.06, 0.055, 0.045, 0.02], n=4, box=0) for a in (0, 120, 240)]), 40)
    back(m, crystals("ore", (0, 0.8, 0.7), (0, 1, 0.2), 9, 2.2, 0.45, 0.7, 4), 0.62, 0.0, phase=2)
    rage(m, "ore", back=None)
    return m


@design("labyrinth_lord")
def _(k):
    m = body(k, stone=(150, 138, 118), metal=(140, 130, 120), trim=(226, 186, 110), glow=(255, 220, 130), chain=(124, 116, 110), horn=(238, 224, 190))
    drop(m)
    grow(m, "Head", 1.15)
    horns(m, [(0.7, 0.5, 0.05), (1.7, 0.45, 0.05), (2.7, 0.85, -0.15), (3.1, 1.85, -0.6), (2.75, 2.6, -1.0)], 0.40, "horn", rings=6, until=2)
    c, r, J = hr_(m)
    P = [c + A(p) * r for p in ((0.7, 0.5, 0.05), (1.7, 0.45, 0.05), (2.7, 0.85, -0.15), (3.1, 1.85, -0.6), (2.75, 2.6, -1.0))]
    m.add(J, horn("horn", P, 0.40 * r, 0.02, n=6, mid=1, rings=6, box=0.6) + limb("horn", [P[0] * A((-1, 1, 1)), P[1] * A((-1, 1, 1))], [0.40 * r, 0.34 * r], n=6, box=0.3) + gem("glow", P[1] * A((-1, 1, 1)) - A((0.1, 0, 0)), 0.36 * r, 0.5 * r, n=5, box=0), phase=2, gear=True)
    # walls for shoulders: two pieces of the maze with their crenels
    shoulders(m, lambda q: join([block("stone", (0.35 * q, 0.35 * q, 0), (1.5 * q, 1.35 * q, 2.1 * q), 0.05, R=euler(z=-10), box=1.2)] + [block("stone", (0.28 * q, 1.20 * q, z * q), (1.3 * q, 0.5 * q, 0.42 * q), 0.04, R=euler(z=-10), box=0.2) for z in (-0.75, 0, 0.75)] + [limb("trim", [(1.10 * q, 0.62 * q, z0 * q), (1.10 * q, 0.62 * q, z1 * q)], 0.05 * q, n=4, box=0) for z0, z1 in ((-0.8, 0.2), (0.45, 0.8))]))
    hold(m, X.axe(3.4, 1.9, 2.4, "metal", True, "wood", 0.13, True, "edge" if "edge" in m.slots else "trim", "trim", None, 1.3), 36)
    for s in (1, -1):
        w_ = A(m.F["wr"]) * A((s, 1, 1))
        m.add(armj(m) + ("R" if s > 0 else "L"), join([ring("chain", w_ + A((s * 0.3, -0.2 - 0.28 * i, 0.1)), 0.17, 0.055, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0) for i in range(5)]), gear=True)
    rage(m, "glow", back="fire", L=1.8, n=7, w=0.4)
    return m


@design("last_furnace")
def _(k):
    m = body(k, iron=(74, 60, 58), iron2=(110, 86, 76), lava=(255, 130, 44), glow=(255, 232, 150))
    m.glow |= {"lava"}
    t = trunk(m)
    c = A(m.F["chest"])
    # an iron furnace door for a chest, bars and all, pipes for shoulders
    m.add(t, lathe("iron", [(-0.9, 0.75), (-0.75, 1.15), (0.55, 1.25), (0.85, 0.75)], n=12, at=c, box=1.6) + ring("iron2", c + A((0, 0.0, 0)), 1.26, 0.10, n=12) + ring("iron2", c - A((0, 0.62, 0)), 1.18, 0.10, n=12), gear=True)
    q = c + A((0, -0.1, -1.18))
    m.add(t, lathe("lava", [(0, 0.62), (0.05, 0.6)], n=12, R=rotm("x", -90), at=q + A((0, 0, 0.04)), box=0.3) + ring("iron2", q, 0.68, 0.13, n=12, axis=(0, 0, 1), box=0.1) + join([limb("iron", [q + A((x, -0.6 + 0.6 * abs(x), -0.08)), q + A((x, 0.6 - 0.6 * abs(x), -0.08))], 0.055, n=4, box=0) for x in (-0.36, -0.12, 0.12, 0.36)]), gear=True)
    for s in (1, -1):
        m.add(t, lathe("iron2", [(0, 0.26), (1.5, 0.24), (1.55, 0.36), (1.75, 0.34)], n=8, at=c + A((s * 0.75, 0.6, 0.35)), R=euler(z=-s * 14), box=0.6) + X.fire(c + A((s * 1.18, 2.2, 0.35)), 0.8, 0.28, 3), gear=True)
    crown_(m, "iron", None, 7, 1.4, 0.45, w=0.26, lean=0.3)
    grow(m, "Arm*", 1.25)
    for s in (1, -1):
        m.add(t, X.fire(c + A((s * 1.18, 2.1, 0.35)), 2.3, 0.6, 5), phase=2, gear=True)
    erupt(m, t, "flame", 6, 2.0, 0.5, "fire", BACK, 4)
    cracks(m, t, "lava", 7, 1.3, 0.12, FRONT, 4)
    return m


@design("lich_archivist")
def _(k):
    m = body(k, paper=(236, 226, 200), glow=(140, 226, 255), trim=(190, 200, 226), cloth=(48, 60, 86), cloth2=(34, 42, 62), wood=(120, 96, 76), water=(110, 190, 210))
    specs(m, "trim", None)
    # scrolls: a quiver of them higher than his head, one unrolled down his front to the floor
    g = G()
    for i in range(9):
        a = -40 + 10 * i
        L = 2.5 + 0.35 * ((i * 5) % 3)
        b = A((0.12 * (i - 4), -0.6, 0.35 + 0.14 * (i % 2)))
        d = A((sn(a) * 0.9, cs(a), 0.12))
        g = g + limb("paper", [b, b + d * L], 0.15, n=7, sq=0, box=0.25) + limb("wood", [b + d * (L - 0.05), b + d * (L + 0.22)], 0.05, n=5, box=0) + band("trim", b + d * L * 0.75, 0.16, 0.16, 0.08, 0.02, n=7, sq=0, R=basis(unit(d)), box=0)
    back(m, g + band("cloth2", (0, -0.15, 0.42), 0.62, 0.42, 0.55, 0.06, n=9, box=0.3), 0.6, 0.0)
    lo, hi = box(m, trunk(m))
    P = [A((0.1, hi[1] * 0.78, lo[2] - 0.12)), A((0.05, hi[1] * 0.5, lo[2] - 0.32)), A((0.0, 0.55, lo[2] - 0.35)), A((0.12, 0.10, lo[2] - 0.85))]
    m.add(trunk(m), limb("paper", P, (0.34, 0.03), n=4, sq=0, ref=(1, 0, 0), mid=1, box=0.5) + limb("paper", [P[0] + A((-0.4, 0, 0)), P[0] + A((0.4, 0, 0))], 0.10, n=6, box=0) + limb("paper", [P[3] + A((-0.4, 0.05, 0)), P[3] + A((0.4, 0.05, 0))], 0.10, n=6, box=0) + join([block("dark", lerp(P[1], P[2], u) + A((0, 0, -0.05)), (0.42 - 0.1 * (i % 2), 0.05, 0.02), 0, box=0) for i, u in enumerate((0, 0.2, 0.4, 0.6, 0.8, 1))]), gear=True)
    drips(m, "water", 7, 1.1)
    orbit(m, 4, 2.2, lambda p, i, a: (limb("paper", [(-0.3, 0, 0), (0.3, 0, 0)], 0.12, n=7, sq=0, box=0.3) + plate("paper", [(-0.28, 0), (0.28, 0), (0.28, -0.7), (-0.28, -0.7)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.02, 0.01, box=0) + join([block("glow", (0, -0.2 - 0.15 * q, -0.03), (0.35, 0.04, 0.02), 0, box=0) for q in range(3)])).turn(euler(y=-a, z=12 * (i % 2))).move(p), tilt=0.3, k0=1)
    erupt(m, trunk(m), ("glow", "water"), 9, 1.8, 0.4, "crystal", BACK, 3)
    rage(m, "glow", back=None, arms=False)
    return m


@design("naga_matriarch")
def _(k):
    m = body(k, coral=(244, 130, 116), trim=(250, 210, 120), lapis=(40, 110, 150), glow=(255, 244, 170), cloth=(40, 120, 140), pearl=(250, 244, 240))
    drop(m)
    crown_(m, "trim", "glow", 9, 1.15, 0.55, style="gothic", w=0.18, lean=0.3)
    F = m.F
    b = W.ribs_at(m, 0.97)[0]
    for q, s in enumerate(("trim", "lapis", "trim", "pearl")):
        m.add(trunk(m), band(s, b - A((0, 0.05 + 0.12 * q, 0)), F["tw"] * (0.32 + 0.14 * q), F["td"] * (0.46 + 0.16 * q), 0.13, 0.14, n=16, sq=0.1, box=0.3), gear=True)
    for i in range(7):
        J = "Seg%d" % i
        if J in m.joints:
            for p, d in skin(m, J, 3, UPW, 2, 0.5):
                m.add(J, limb("coral", [p, p + d * 0.45], [0.10, 0.08], n=5, box=0.05) + join([limb("coral", [p + d * 0.42, p + d * 0.42 + A((0.26 * s, 0.42, 0.1 * s))], [0.07, 0.03], n=4, box=0) for s in (1, -1)]), gear=True)
    hold(m, limb("trim", [(0, -1.9, 0), (0, 1.8, 0)], 0.075, n=6) + join([horn("trim", [(0, 1.7, 0), (0.55 * s, 2.0, 0), (0.62 * s, 2.9, 0)], 0.12, 0.02, n=5, mid=1, box=0.2) for s in (1, -1)]) + horn("trim", [(0, 1.7, 0), (0, 2.4, 0), (0, 3.2, 0)], 0.13, 0.02, n=5, box=0.3) + gem("glow", (0, 1.85, 0), 0.26, 0.4, n=6, box=0), 12)
    erupt(m, trunk(m), "coral", 8, 1.7, 0.34, "horn", BACK, 4)
    for s in (1, -1):
        onhead(m, limb("glow", [(s * 0.9, 0.4, 0.2), (s * 2.0, 0.9, 0.4), (s * 2.5, 1.9, 0.4)], [(0.08, 0.36), (0.06, 0.42), (0.02, 0.05)], n=4, sq=0, mid=1, box=0.1), phase=2)
    rage(m, "glow", back=None)
    return m


@design("orc_warlord")
def _(k):
    m = body(k, metal=(120, 116, 120), cloth=(164, 40, 40), trim=(206, 160, 90), bone=(238, 228, 200), glow=(255, 110, 70), wood=(112, 82, 56), fur=(84, 64, 52))
    drop(m)
    broad(m, 1.15)
    crown_(m, "metal", None, 7, 1.1, 0.55, w=0.24, lean=0.1)
    back(m, X.banner(4.8, 1.9, 2.4, "cloth", "wood", "bone", "bone", "trim").move(0, -0.5, 0.15), 0.6, 0.05)
    shoulders(m, lambda r: X.skull("bone", (0.32 * r, 0.42 * r, -0.05), 1.05 * r, horns=None) + join([horn("bone", [(0.3 * r + 0.75 * r * s, 0.65 * r, 0), (0.3 * r + 1.35 * r * s, 0.95 * r, 0), (0.3 * r + 1.5 * r * s, 1.7 * r, -0.1)], 0.24 * r, 0.02, n=5, mid=1, box=0.2) for s in (1, -1)]))
    hold(m, X.axe(2.9, 1.5, 1.8, "metal", False, "wood", 0.11, True, "edge" if "edge" in m.slots else "trim", None, None, 0.9), 38)
    q, J = lefthand(m)
    m.add(J, X.axe(2.2, 1.1, 1.3, "metal", False, "wood", 0.10, False).turn(euler(x=-40)).move(q), gear=True)
    W.trophies(m, 3)
    rage(m, "flame", back="fire", L=1.5, n=7, w=0.36)
    return m


@design("stormwing_lord")
def _(k):
    m = body(k, trim=(200, 214, 240), bolt=(200, 230, 255), glow=(224, 238, 255), dark2=(30, 38, 70))
    m.glow |= {"bolt"}
    crown_(m, "trim", "bolt", 9, 1.2, 0.5, w=0.2, lean=0.5)
    c, r, J = hr_(m)
    nk = A(m.joints["Neck"]["at"]) if "Neck" in m.joints else c
    lo, hi = box(m, trunk(m))
    p = A((0, hi[1] + 1.2, (lo[2] + hi[2]) / 2 + 0.4))
    m.joint("Whirl1", trunk(m), p)  # (a ring of storm turns above its back)
    m.add("Whirl1", ring("bolt", p, 1.75, 0.09, n=20, axis=(0, 1, 0.25), box=0.4) + join([gem("bolt", p + A((sn(45 * i) * 1.75, 0, cs(45 * i) * 1.75)), 0.16, 0.8, n=4, box=0.1) for i in range(8)]), gear=True)
    for i in range(6):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.3) * i / 5
        m.add(trunk(m), horn("trim", [(0, hi[1] - 0.1, z), (0, hi[1] + 0.5, z + 0.25), (0, hi[1] + 0.75, z + 0.7)], 0.17, 0.02, n=5, mid=1, box=0.2), gear=True)
    erupt(m, trunk(m), "bolt", 9, 2.0, 0.35, "crystal", UPW, 5)
    for i, (q, d) in enumerate(skin(m, "WingR", 6, lambda p, d: p[0] * 0.2 + 0.3, 5, 1.0)):
        m.pair("Wing", limb("bolt", [q, q + A((0.35, 0.05, 0.3)), q + A((0.2, 0.05, 0.6)), q + A((0.8, 0.02, 1.2))], [0.10, 0.09, 0.07, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    return m


@design("wraith_lord")
def _(k):
    m = body(k, void=(30, 26, 50), v2=(92, 74, 150), chain=(130, 124, 146), glow=(206, 186, 255), rim=(190, 160, 255))
    m.glow |= {"rim"}
    drop(m)
    crown_(m, "void", None, 9, 1.7, 0.5, w=0.2, lean=0.2)
    crown_(m, "rim", None, 9, 0.8, 0.62, w=0.09, lean=0.45, k=1.05)
    neckruff(m, ("void", "v2"), 11, 1.0, 0.5, back=1.9, lean=0.7)
    t = trunk(m)
    lo, hi = box(m, t)
    for i in range(16):  # (a chain that goes round it twice and trails)
        a = 45 * i
        rr = (hi[0] - lo[0]) * 0.55 + 0.02 * i
        p = A((sn(a) * rr, hi[1] - 0.6 - 0.12 * i, -cs(a) * rr * 0.8))
        m.add(t, ring("chain", p, 0.18, 0.055, n=6, axis=(cs(a), 0, sn(a)) if i % 2 else (0, 1, 0), box=0), gear=True)
    hold(m, limb("v2", [(0, -1.9, 0), (0, 1.7, 0)], 0.07, n=6) + horn("void", [(0, 1.6, 0), (0, 2.6, 0), (0, 3.6, -0.2)], 0.3, 0.02, n=4, box=0.6) + join([horn("void", [(0, 1.7, 0), (0.6 * s, 1.95, 0), (0.95 * s, 1.55, 0)], 0.16, 0.02, n=4, mid=1, box=0.1) for s in (1, -1)]) + gem("rim", (0, 1.75, -0.05), 0.22, 0.4, n=5, box=0), 10)
    erupt(m, t, "rim", 9, 1.8, 0.4, "fire", BACK, 5)
    rage(m, "rim", back=None, arms=False)
    return m


@design("wyvern_queen")
def _(k):
    m = body(k, trim=(246, 220, 130), crystal=(220, 240, 150), glow=(255, 236, 120), leaf=(140, 180, 90), pearl=(250, 246, 226))
    crown_(m, "trim", "glow", 9, 1.25, 0.55, w=0.18, lean=0.5)
    t = trunk(m)
    lo, hi = box(m, t)
    for i in range(6):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.3) * i / 5
        m.add(t, gem("crystal", (0, hi[1] + 0.25, z + 0.1), 0.28, 1.45 - 0.13 * abs(i - 2), n=5, low=0.3, R=euler(x=26), box=0.25), gear=True)
    for q in [j for j in m.order if j.startswith("Tail")]:
        l2, h2 = box(m, q)
        m.add(q, gem("crystal", (0, h2[1] + 0.12, (l2[2] + h2[2]) / 2), 0.17, 0.75, n=5, low=0.3, R=euler(x=30), box=0.1), gear=True)
    c, r, J = hr_(m)
    onhead(m, both(join([limb("leaf", [(0.6, 0.2, 0.3 + 0.1 * i), (1.3 - 0.1 * i, 0.55 - 0.45 * i, 1.0 + 0.1 * i), (1.7 - 0.2 * i, 0.7 - 0.7 * i, 1.8)], [(0.05, 0.12), (0.05, 0.32), (0.02, 0.04)], n=4, sq=0, mid=1, box=0.1) for i in range(3)])))
    n0 = A(m.joints["Neck"]["at"])
    m.add("Neck", join([gem("trim", n0 + A((sn(-80 + 20 * i) * 0.62, -0.25 - 0.22 * cs(-80 + 20 * i), -0.35)), 0.17, 0.36, n=5, box=0.05) for i in range(9)]), gear=True)
    erupt(m, t, "glow", 9, 1.9, 0.42, "crystal", UPW, 5)
    cracks(m, t, "glow", 5, 1.2, 0.10, OUTW, 3)
    return m


# ── the halls' story ─────────────────────────────────────────────────────────
@design("hc_bell_warden")
def _(k):
    m = body(k, bronze=(206, 164, 84), trim=(230, 192, 110), wood=(96, 76, 60), cloth=(96, 86, 64), glow=(255, 230, 150), rope=(190, 164, 120))
    drop(m)
    # he carries the bell of the hall on a yoke; a second, small one is his head's hood; its clapper is his mace
    p = W.rear(m, 1.0, 0, 0.35) + A((0, 1.75, 0.15))
    m.add(trunk(m), limb("wood", [p + A((-1.35, 0.25, 0)), p + A((1.35, 0.25, 0))], 0.15, n=6, box=0.5) + join([limb("wood", [W.rear(m, 0.4, s * 0.55, 0.05), p + A((s * 1.05, 0.25, 0))], 0.13, n=6, box=0.4) for s in (1, -1)]), gear=True)
    m.joint("Sway1", trunk(m), p + A((0, 0.2, 0)))
    m.add("Sway1", bell(1.35, "bronze").move(p - A((0, 0.55, 0))), gear=True, until=2)
    m.add("Sway1", bell(1.35, "bronze").move(p - A((0, 0.55, 0))) + X.cracks([[p + A((-0.5, 0.0, -0.45)), p + A((-0.2, -0.5, -0.72)), p + A((-0.45, -0.9, -0.78)), p + A((-0.1, -1.4, -0.86))], [p + A((0.45, -0.2, -0.55)), p + A((0.25, -0.7, -0.78)), p + A((0.5, -1.3, -0.78))]], 0.09, "glow") + X.fire(p - A((0, 1.6, 0)), 1.5, 0.5, 4).scale(1, -1, 1, at=p - A((0, 1.5, 0))), phase=2, gear=True)
    W.cape(m, "cloth", None, 1.2, 0.5, "trim")
    hold(m, limb("wood", [(0, -0.8, 0), (0, 1.2, 0)], 0.08, n=6) + join([ring("rope", (0, 1.2 + 0.2 * i, 0), 0.10, 0.04, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1)) for i in range(4)]) + lathe("bronze", [(1.9, 0.10), (2.1, 0.36), (2.45, 0.50), (2.75, 0.36), (2.9, 0.08)], n=9, box=0.7), 34)
    rage(m, "glow", back=None)
    return m


@design("hc_brassjaw")
def _(k):
    m = body(k, brass=(226, 180, 84), button=(60, 60, 76), trim=(236, 200, 120), glow=(255, 236, 160), f1=(200, 70, 60), f2=(70, 130, 170), metal=(150, 146, 150), junk=(150, 110, 84))
    drop(m)
    bare(m, "Head")
    grow(m, "Jaw", 1.5)
    j = A(m.joints["Jaw"]["at"])
    lo, hi = box(m, "Jaw")
    # a jaw of brass on hinges, two buttons for eyes, a fan of feathers, and everything he ever took round his neck
    m.add("Jaw", block("brass", (0, (lo[1] + hi[1]) / 2 - 0.06, (lo[2] + hi[2]) / 2 - 0.06), (hi[0] - lo[0] + 0.14, hi[1] - lo[1] + 0.02, hi[2] - lo[2] + 0.12), 0.10, box=1.0) + teeth("trim", [(lo[0] * 0.9, hi[1], lo[2] - 0.02), (hi[0] * 0.9, hi[1], lo[2] - 0.02)], (0, 1, -0.1), 0.34, 0.12, 6), gear=True)
    for s in (1, -1):
        m.add("Jaw", cog("brass", (s * (hi[0] + 0.10), j[1], j[2] - 0.05), 0.30, 8, 0.10, (1, 0, 0)), gear=True)
        onhead(m, lathe("button", [(0, 0.34), (0.10, 0.32)], n=11, R=rotm("x", -90), at=(s * 0.42, 0.20, -0.98), box=0.1) + ring("trim", (s * 0.42, 0.20, -1.09), 0.30, 0.04, n=11, axis=(0, 0, 1)) + join([blob("glow", (s * 0.42 + sn(90 * u + 45) * 0.10, 0.20 + cs(90 * u + 45) * 0.10, -1.11), 0.05, seg=(3, 5), box=0) for u in range(4)]))
    onhead(m, join([tuft(("f1", "f2", "trim")[i % 3], (sn(-60 + 20 * i) * 0.5, 0.85, 0.2), (sn(-60 + 20 * i) * 0.8, cs(-60 + 20 * i), 0.35), 1.9 - 0.12 * abs(i - 3), 0.42, 0.15, thick=0.15) for i in range(7)]), until=2)
    for i in range(11):
        a = -100 + 20 * i
        c, (w, d) = W.ribs_at(m, 0.92)
        p = c + A((sn(a) * w * 1.25, -0.30 * cs(a) - 0.05, -cs(a) * d * 1.45))
        g = (cog("trim", p, 0.20, 7, 0.05, (sn(a), 0, -cs(a))), X.pouch(p, 0.9), key(0.42, "metal", 0.07).turn(euler(z=180)).move(p), blob("f1", p, 0.15, seg=(4, 6), box=0), block("junk", p, (0.26, 0.26, 0.12), 0.03, box=0))[i % 5]
        m.add(trunk(m), g, gear=True)
    hold(m, X.wrench(2.6, "metal").scale(1.25), 38)
    W.sack(m, 1.5, "junk")
    rage(m, "glow", back=None)
    m.add("Jaw", X.fire((0, hi[1], lo[2] + 0.2), 1.2, 0.4, 4, lean=(0, 0, -0.5)), phase=2, gear=True)
    erupt(m, trunk(m), "glow", 7, 1.4, 0.3, "crystal", BACK, 3)
    return m


@design("hc_gral")
def _(k):
    m = body(k, wood=(130, 94, 62), wood2=(96, 70, 50), red=(190, 46, 40), metal=(120, 116, 122), trim=(210, 160, 90), glow=(255, 110, 70), rope=(196, 170, 120), bone=(236, 226, 200))
    drop(m)
    # the palisade is on his back: nine sharpened logs, tips dipped in red; one more for a spear
    g = G()
    for i in range(9):
        a = -56 + 14 * i
        L = 3.7 - 0.35 * abs(i - 4) * 0.8
        b = A((0.17 * (i - 4), -0.8, 0.30 + 0.05 * (i % 2)))
        d = A((sn(a) * 0.75, 1, 0.10))
        g = g + limb("wood" if i % 2 else "wood2", [b, b + d * L * 0.82], 0.17, n=6, box=0.4) + spike("red", b + d * L * 0.80, b + d * L * 1.05, 0.18, n=6, box=0.1)
    g = g + limb("rope", [(-0.95, 0.1, 0.55), (0, 0.15, 0.6), (0.95, 0.1, 0.55)], 0.07, n=5, box=0) + limb("rope", [(-1.35, 1.1, 0.5), (0, 1.2, 0.6), (1.35, 1.1, 0.5)], 0.07, n=5, box=0)
    back(m, g, 0.55, 0.0)
    W.helm(m, "greathorned", "metal", "trim", horn_="bone")
    hold(m, limb("wood", [(0, -2.0, 0), (0, 2.0, 0)], 0.15, n=6, box=1.0) + spike("red", (0, 1.95, 0), (0, 2.9, 0), 0.17, n=6, box=0.3) + band("metal", (0, 1.8, 0), 0.18, 0.18, 0.22, 0.04, n=6, sq=0, box=0) + limb("rope", [(0.16, 1.3, 0), (-0.16, 1.45, 0)], 0.05, n=4, box=0), 24)
    shoulders(m, pauldron("metal", "trim", 2, 1.2, 2, "wood"))
    back(m, join([X.fire((sn(-56 + 28 * i) * 2.4, 2.3 - 0.3 * abs(i - 2), 0.45), 1.8, 0.42, 4, seed=i) for i in range(5)]), 0.55, 0.0, phase=2)
    rage(m, "flame", back=None)
    return m


@design("hc_hrimgar")
def _(k):
    m = body(k, wood=(150, 110, 70), wood2=(110, 80, 54), iron=(96, 98, 110), glow=(170, 226, 255), rune=(170, 226, 255), fur=(170, 160, 150), hair=(226, 214, 190))
    m.glow |= {"rune"}
    drop(m)
    # he holds the outer door itself, hinges, ring and all
    q, J = lefthand(m)
    g = join([block("wood" if i % 2 else "wood2", (-0.9 + 0.45 * i, 0.3, 0), (0.44, 4.4 - 0.25 * abs(i - 2), 0.22), 0.03, box=0.7) for i in range(5)])
    for y in (1.6, -1.0):
        g = g + block("iron", (0, y, -0.12), (2.3, 0.30, 0.10), 0.02, box=0.2) + join([blob("iron", (-0.9 + 0.45 * i, y, -0.19), 0.08, seg=(3, 5), box=0) for i in range(5)]) + lathe("iron", [(-0.25, 0.16), (0.25, 0.16)], n=7, at=(-1.22, y, 0), box=0.1)
    g = g + ring("iron", (0.55, 0.1, -0.22), 0.30, 0.06, n=10, axis=(0, 0, 1), box=0.1) + limb("rune", [(-0.6, 0.9, -0.14), (-0.2, 0.2, -0.14), (-0.6, -0.4, -0.14)], 0.06, n=4, box=0) + limb("rune", [(0.05, 0.95, -0.14), (0.05, -0.45, -0.14)], 0.06, n=4, box=0)
    m.add(J, g.turn(euler(x=-8, y=8)).move(q + A((-0.35, 0.35, -0.45))), gear=True, until=2)
    br = join([block("wood" if i % 2 else "wood2", (-0.9 + 0.45 * i, -0.4 - 0.25 * (i % 2), 0), (0.44, 2.6 - 0.45 * ((i * 2) % 3), 0.22), 0.03, box=0.5) for i in range(4)]) + block("iron", (-0.2, -1.0, -0.12), (1.9, 0.30, 0.10), 0.02, box=0.2) + join([spike("rune", (-0.9 + 0.45 * i, 0.6 - 0.2 * (i % 2), 0), (-0.95 + 0.5 * i, 1.7 - 0.4 * (i % 2), 0.05), 0.2, n=5, box=0.1) for i in range(4)])
    m.add(J, br.turn(euler(x=-8, y=8)).move(q + A((-0.35, 0.35, -0.45))), gear=True, phase=2)
    hold(m, X.hammer(2.4, 1.3, 0.8, 0.8, "iron", "wood", "iron", None, False, 0.6, 0.12), 36)
    crown_(m, "iron", None, 6, 0.6, 0.55, w=0.22)
    W.collar(m, "fur", n=14, L=0.8, w=0.5, rows=2, spread=0.9, k=1.3)
    rage(m, "glow", back="crystal", L=1.8, n=7, w=0.42)
    return m


@design("hc_hrodmar")
def _(k):
    m = body(k, ash=(120, 112, 110), ash2=(170, 160, 154), trim=(226, 184, 104), key=(236, 196, 110), paper=(240, 228, 198), cloth=(90, 70, 60), cloth2=(120, 60, 50), glow=(255, 214, 130), ember=(255, 140, 60))
    m.glow |= {"ember"}
    drop(m)
    bare(m, "Head")
    # the keeper of accounts: a beard of ash that still glows, a desk on his back, a ring of keys like a wheel
    beard(m, "ash", 2.6, 11, 0.34)
    beard(m, "ember", 1.3, 5, 0.12, spread=0.5, z=-1.02)
    onhead(m, blob("ash2", (0, 0.55, 0.15), (1.02, 0.55, 1.0), seg=(4, 10), flat=-0.1, box=0.4) + limb("ash2", [(-0.75, 0.42, -0.85), (-0.35, 0.52, -1.02)], 0.10, n=5, box=0) + limb("ash2", [(0.75, 0.42, -0.85), (0.35, 0.52, -1.02)], 0.10, n=5, box=0))
    specs(m, "trim", None)
    q, J = lefthand(m)
    m.add(J, ledger(1.25).turn(euler(x=-35, y=15)).move(q + A((-0.05, 0.2, -0.5))), gear=True)
    p = q * A((-1, 1, 1))
    g = ring("key", (0, 1.4, 0), 1.05, 0.10, n=16, axis=(0, 0, 1), box=0.8) + limb("key", [(0, -0.5, 0), (0, 0.4, 0)], 0.10, n=6, box=0.3) + join([key(0.95, "key", 0.12).turn(rotm("z", -a)).move((sn(a) * 1.12, 1.4 + cs(a) * 1.12, 0)) for a in range(0, 360, 45) if a != 180])
    hold(m, g, 20)
    back(m, block("cloth2", (0, 0, 0.5), (1.6, 1.5, 0.8), 0.05, box=1.0) + block("trim", (0, 0.78, 0.55), (1.85, 0.12, 1.05), 0.02, box=0.2) + join([block("paper" if i % 2 else "cloth", (-0.55 + 0.3 * i, 1.05, 0.5), (0.22, 0.5 + 0.1 * (i % 3), 0.5), 0.01, R=rotm("z", 5 * (i % 3 - 1)), box=0.1) for i in range(5)]) + X.lantern((0.75, 1.15, 0.5), 0.8, "trim", "ember"), 0.6, 0.0)
    rage(m, "ember", back=None)
    beard(m, None, 2.7, 9, 0.34, z=-1.0, flame=True, phase=2)
    back(m, X.fire((-0.3, 0.9, 0.5), 2.0, 0.5, 5), 0.6, 0.0, phase=2)
    return m


@design("hc_ilvaren")
def _(k):
    m = body(k, bark=(120, 96, 70), leaf=(96, 142, 72), leaf2=(150, 180, 90), bird=(236, 230, 214), glow=(210, 255, 170), petal=(250, 236, 200), moss=(110, 146, 80), trim=(214, 200, 140))
    drop(m)
    bare(m, "Head")
    # quiet: hooded in leaves, antlers grown long and level, birds asleep on them
    onhead(m, blob("leaf", (0, 0.28, 0.12), (1.12, 1.0, 1.10), seg=(5, 9), k=2.3, flat=-0.4, box=0.6) + join([tuft("leaf" if i % 2 else "leaf2", (sn(-150 + 300 / 10 * i + 180) * 0.95, 0.15 + 0.35 * (i % 3), -cs(-150 + 30 * i + 180) * 0.95 + 0.1), (sn(-150 + 30 * i + 180), -0.35, -cs(-150 + 30 * i + 180)), 0.75, 0.5, 0.2, thick=0.15) for i in range(11)]))
    horns(m, [(0.45, 0.95, 0.1), (1.4, 1.45, 0.2), (2.6, 1.6, 0.0), (3.5, 2.15, -0.3)], 0.15, "bark", n=5)
    for P in ([(1.4, 1.45, 0.2), (1.55, 2.3, 0.3), (1.35, 2.9, 0.3)], [(2.2, 1.55, 0.05), (2.5, 2.4, 0.15), (2.4, 3.0, 0.1)], [(2.8, 1.65, 0.0), (3.2, 1.3, -0.5)]):
        horns(m, P, 0.10, "bark", n=5)
    c, r, J = hr_(m)
    for x, y, z in ((1.05, 1.42, 0.15), (-1.8, 1.65, 0.1), (-2.7, 1.75, 0.0), (1.95, 1.68, 0.1)):
        p = c + A((x, y, z)) * r
        m.add(J, blob("bird", p + A((0, 0.09, 0)), (0.09, 0.10, 0.14), seg=(4, 6), box=0) + blob("bird", p + A((0, 0.20, -0.09)), 0.07, seg=(3, 5), box=0) + spike("trim", p + A((0, 0.20, -0.14)), p + A((0, 0.19, -0.23)), 0.03, n=4, box=0) + spike("bird", p + A((0, 0.08, 0.1)), p + A((0, 0.05, 0.32)), 0.06, n=4, flat=0.4, box=0), gear=True, until=2)
    W.feathercloak(m, "leaf", 5, 10, 0.85)
    hold(m, limb("bark", [(0, -1.9, 0), (0.12, 0.2, 0), (-0.05, 1.8, 0), (0.45, 2.4, 0), (0.25, 2.95, 0)], [0.09, 0.11, 0.10, 0.08, 0.04], n=6) + X.lantern((0.25, 2.35, 0), 0.8, "trim", "glow") + tuft("leaf2", (0.0, 1.8, 0), (-1, 0.6, 0), 0.6, 0.35), 8)
    erupt(m, trunk(m), ("glow", "petal"), 10, 1.5, 0.4, "tuft", BACK, 3)
    onhead(m, both(join([gem("glow", p, 0.16, 0.6, n=4, box=0) for p in ((3.5, 2.15, -0.3), (1.35, 2.9, 0.3), (2.4, 3.0, 0.1))])), phase=2)
    rage(m, "glow", back=None)
    return m


@design("hc_silk_widow")
def _(k):
    m = body(k, silk=(244, 240, 250), silver=(214, 216, 232), glow=(230, 214, 255), veil=(236, 230, 246), ruby=(230, 60, 90))
    m.glow |= {"ruby"}
    t = "Body"
    lo, hi = box(m, t)
    J = headj(m)
    f = A(m.F["front"]) if "front" in m.F and np.shape(m.F["front"]) == (3,) else A((0, hi[1] - 0.2, lo[2]))
    # a woman's shape rises from the spider: silk to the floor, a veil, a silver crown
    b = A((0, hi[1] - 0.25, lo[2] + 0.45))
    m.joint("Torso", t, b)
    m.joint("Head", "Torso", b + A((0, 1.95, -0.02)))
    m.add("Torso", lathe("silk", [(0, 0.62), (0.45, 0.30), (0.95, 0.36), (1.45, 0.42), (1.7, 0.20), (1.95, 0.13)], n=9, sz=0.75, at=b, box=1.0) + join([tuft("silver", b + A((sn(40 * i) * 0.55, 0.12, -cs(40 * i) * 0.42)), (sn(40 * i), -0.6, -cs(40 * i)), 0.7, 0.42, 0.2, thick=0.12) for i in range(9)]) + gem("ruby", b + A((0, 0.75, -0.30)), 0.24, 0.42, 0.1, n=4, box=0))
    h = b + A((0, 2.3, -0.03))
    m.add("Head", blob("silver", h, (0.33, 0.40, 0.34), seg=(6, 9), box=0.7) + eyes(h + A((0.12, 0.05, -0.33)), 0.13, 0.08, 12, slot="ruby", socket=None) + both(blob("ruby", h + A((0.07, 0.20, -0.30)), 0.035, seg=(3, 5), box=0) + blob("ruby", h + A((0.20, 0.17, -0.27)), 0.03, seg=(3, 5), box=0)))
    for i in range(7):
        a = -72 + 24 * i
        m.add("Head", spike("silver", h + A((sn(a) * 0.30, 0.25 + 0.1 * cs(a), 0)), h + A((sn(a) * 0.55, 0.62 + 0.42 * cs(a), 0.05)), 0.06, n=4, box=0.05), gear=True)
    m.clear["veil"] = 0.4
    m.add("Head", cloth("veil", [h + A((x * 0.42, 0.32, 0.18 - 0.1 * abs(x))) for x in (-1, -0.5, 0, 0.5, 1)], 2.6, 0.4, 0.1, out=(0, 0, 1), rows=3, box=0.3), gear=True)
    s0 = b + A((0.46, 1.55, 0))
    m.jpair("Arm", "Torso", s0)
    m.pair("Arm", limb("silk", [s0, s0 + A((0.35, -0.65, -0.1)), s0 + A((0.30, -1.05, -0.65))], [0.13, 0.11, 0.06], n=6, box=0.5) + join([spike("silver", s0 + A((0.30 + 0.07 * (i - 1), -1.05, -0.65)), s0 + A((0.32 + 0.14 * (i - 1), -1.25, -1.05)), 0.035, n=4, box=0) for i in range(3)]))
    m.F.update(headc=h, headr=0.38, crown=h + A((0, 0.4, 0)))
    p = b + A((0, 1.6, 0.65))
    m.joint("Whirl1", "Torso", p)
    g = G()
    for i in range(9):
        a = 40 * i
        g = g + limb("silk", [p, p + A((sn(a), cs(a), 0)) * 1.9], [0.035, 0.02], n=3, box=0)
        for q in (0.7, 1.2, 1.7):
            g = g + limb("silk", [p + A((sn(a), cs(a), 0)) * q, p + A((sn(a + 20), cs(a + 20), 0)) * q * 0.86, p + A((sn(a + 40), cs(a + 40), 0)) * q], 0.024, n=3, box=0)
    m.add("Whirl1", g, gear=True)
    erupt(m, "Abdomen", "ruby", 9, 1.5, 0.35, "crystal", UPW, 3)
    cracks(m, "Abdomen", "ruby", 5, 1.1, 0.09, OUTW, 4)
    m.add("Torso", X.cracks([[b + A((-0.2, 1.5, -0.33)), b + A((0.05, 1.2, -0.36)), b + A((-0.15, 0.95, -0.32)), b + A((0.1, 0.4, -0.32))]], 0.06, "ruby"), phase=2, gear=True)
    return m


@design("hc_sivhra")
def _(k):
    m = body(k, stone=(150, 170, 160), glow=(200, 255, 200), jade=(96, 200, 140), trim=(200, 226, 150), water=(150, 240, 210), cloth=(40, 100, 80))
    m.clear["water"] = 0.35
    drop(m)
    disc(m, "glow", 1.9, 0.3, 0.8, 8, 0.75, 0.07, style="shard", raysl="jade", spin=True)
    orbit(m, 4, 2.5, lambda p, i, a: blob("water", p, 0.42 + 0.08 * (i % 2), seg=(5, 8), box=0.4) + gem("glow", p, 0.14, 0.24, n=4, box=0), tilt=0.3)
    # steps of the sunken stair stand on her coils
    for i, J in enumerate([j for j in m.order if j.startswith("Seg")]):
        l2, h2 = box(m, J)
        m.add(J, block("stone", ((l2[0] + h2[0]) / 2, h2[1] + 0.10, (l2[2] + h2[2]) / 2), ((h2[0] - l2[0]) * 0.95, 0.34, (h2[2] - l2[2]) * 0.55), 0.05, R=euler(z=6 * (1 if i % 2 else -1)), box=0.3) + tuft("jade", (h2[0] * 0.5, h2[1] + 0.25, (l2[2] + h2[2]) / 2), (0.3, 1, 0.2), 0.5, 0.2, 0.3), gear=True)
    hold(m, limb("jade", [(0, -1.8, 0), (0.12, 0, 0), (-0.05, 1.7, 0), (0.35, 2.4, 0.0), (0.0, 2.95, 0), (-0.4, 2.5, 0)], [0.08, 0.09, 0.09, 0.09, 0.08, 0.05], n=6) + gem("glow", (0, 2.5, 0), 0.26, 0.45, n=6, box=0.1), 8)
    shoulders(m, pauldron("jade", "trim", 2, 1.1))
    erupt(m, trunk(m), ("jade", "glow"), 9, 1.7, 0.4, "crystal", BACK, 4)
    rage(m, "glow", back=None)
    return m


@design("hc_skrit")
def _(k):
    m = body(k, crystal=(140, 210, 255), crystal2=(214, 240, 255), wood=(140, 104, 68), leather=(120, 80, 54), glow=(160, 226, 255), trim=(230, 190, 100))
    m.glow |= {"crystal2"}
    drop(m)
    for i in range(7):  # (he has been too long with the crystal: it grows out of his back)
        p = W.rear(m, 0.95 - 0.12 * i, 0.5 * (1 if i % 2 else -1), -0.05)
        m.add(trunk(m), gem("crystal" if i % 2 else "crystal2", p + A((0.18 * (1 if i % 2 else -1), 0.42, 0.42)), 0.34, 1.7 - 0.12 * i, n=5, low=0.3, R=euler(x=38, z=-14 * (1 if i % 2 else -1)), box=0.4), gear=True)
    g = limb("wood", [(0, -0.9, 0), (0, 1.8, 0)], 0.09, n=6)
    g = g + gem("crystal", (0, 1.75, -0.85), 0.34, 1.9, n=5, low=0.25, R=euler(x=-82), box=0.5) + gem("crystal2", (0, 1.8, 0.6), 0.28, 1.2, n=5, low=0.25, R=euler(x=80), box=0.3) + band("leather", (0, 1.75, 0), 0.22, 0.22, 0.4, 0.05, n=6, box=0.1)
    hold(m, g, 26)
    onhead(m, crystals("crystal", (0.35, 0.65, 0.1), (0.4, 1, 0), 4, 0.95, 0.24, 0.5, 3, tip="crystal2"))
    W.goggles(m, "leather", "crystal2")
    erupt(m, trunk(m), "crystal2", 9, 2.4, 0.45, "crystal", BACK, 7)
    for q in "RL":
        erupt(m, "Arm" + q, "crystal2", 3, 0.9, 0.28, "crystal", OUTW, 4, apart=0.3)
    rage(m, "glow", back=None)
    return m


@design("hc_vathrek")
def _(k):
    m = body(k, cloth=(74, 30, 40), cloth2=(52, 24, 34), trim=(236, 204, 146), paper=(244, 232, 200), glow=(255, 220, 120), key=(240, 200, 120))
    drop(m)
    m.pieces = [p for p in m.pieces if not p[0].startswith("Wing")]
    specs(m, "trim", None)
    neckruff(m, ("cloth", "cloth2"), 11, 1.15, 0.6, back=1.8, lean=0.35)
    # a tail coat to the ground, chains of office, an open account book as wide as a tray
    F = m.F
    for s in (1, -1):
        m.add(trunk(m), cloth("cloth", [F["hip"] + A((s * x * F["tw"] * 0.46, 0.12, z * F["td"] * 0.55)) for x, z in ((0.10, 1.0), (0.55, 0.9), (1.0, 0.2), (1.0, -0.4))], F["hip"][1] * 0.95, 0.25, 0.05, out=(s * 0.5, 0, 0.8), rows=3, trim="trim", trim_h=0.10), gear=True)
    for q in range(2):
        m.add(trunk(m), limb("trim", [W.front(m, 0.95, x, 0.10) - A((0, (0.55 + 0.3 * q) * (1 - x * x), 0)) for x in (-0.8, -0.5, -0.2, 0, 0.2, 0.5, 0.8)], 0.06, n=5, box=0), gear=True)
    m.add(trunk(m), lathe("key", [(0, 0.30), (0.08, 0.27)], n=9, R=rotm("x", -90), at=W.front(m, 0.55, 0, 0.12), box=0) + gem("glow", W.front(m, 0.55, 0, 0.24), 0.16, 0.24, 0.08, n=5, box=0), gear=True)
    q, J = lefthand(m)
    from mk_fam_boss2 import book
    m.add(J, book("cloth2", "paper", 1.6, 78).turn(euler(x=-55)).move(q + A((0.1, 0.3, -0.7))), gear=True)
    hold(m, limb("cloth2", [(0, -2.2, 0), (0, 0.8, 0)], 0.07, n=6) + lathe("key", [(0.75, 0.10), (0.95, 0.22), (1.25, 0.14), (1.4, 0.05)], n=8, box=0.3) + X.fire((0, 1.35, 0), 0.8, 0.26, 3), 6)
    rage(m, "flame", back="fire", L=1.7, n=8, w=0.4)
    m.add(J, X.fire(q + A((0.1, 0.4, -0.7)), 1.6, 0.5, 4), phase=2, gear=True)
    return m


@design("hc_warden")
def _(k):
    m = body(k, key=(236, 200, 110), stone=(120, 126, 142), trim=(236, 200, 110), glow=(255, 226, 150), metal=(90, 94, 108), dark=(34, 34, 44))
    drop(m)
    t = trunk(m)
    lo, hi = box(m, t)
    # a gate walks: its chest is the door, barred, with a lock a man could stand in
    p = A((0, (lo[1] + hi[1]) / 2 + 0.1, lo[2] - 0.05))
    H_ = hi[1] - lo[1]
    W_ = (hi[0] - lo[0]) * 0.52
    m.add(t, plate("metal", [(-W_, -H_ * 0.52), (W_, -H_ * 0.52), (W_, H_ * 0.30), (W_ * 0.6, H_ * 0.52), (0, H_ * 0.62), (-W_ * 0.6, H_ * 0.52), (-W_, H_ * 0.30)], p, (1, 0, 0), (0, 1, 0), 0.16, 0.06, edge="trim", edge_w=0.14, box=1.0) + join([limb("stone", [p + A((x * W_, -H_ * 0.5, -0.16)), p + A((x * W_, H_ * (0.55 - 0.25 * abs(x)), -0.16))], 0.09, n=5, box=0) for x in (-0.7, -0.35, 0.35, 0.7)]), gear=True)
    m.add(t, lathe("trim", [(0, 0.55), (0.14, 0.50)], n=12, R=rotm("x", -90), at=p + A((0, 0, -0.15)), box=0.3) + lathe("glow", [(0.10, 0.17), (0.17, 0.15)], n=9, R=rotm("x", -90), at=p + A((0, 0.12, -0.15)), box=0) + plate("glow", [(-0.08, 0), (0.08, 0), (0.17, -0.36), (-0.17, -0.36)], p + A((0, 0.05, -0.31)), (1, 0, 0), (0, 1, 0), 0.03, 0.01, box=0), gear=True)
    orbit(m, 4, 3.0, lambda q, i, a: key(1.5, "key", 0.17).turn(euler(z=20 * (i - 1.5), y=-a)).move(q - A((0, 0.75, 0))), tilt=0.15)
    hold(m, key(3.4, "key", 0.26), 34, at=fist(m))
    shoulders(m, lambda r: block("stone", (0.2 * r, 0.5 * r, 0), (1.7 * r, 1.2 * r, 1.9 * r), 0.12 * r, R=euler(z=-10), box=0.8) + block("trim", (0.15 * r, 1.05 * r, 0), (1.5 * r, 0.16 * r, 1.7 * r), 0.03, R=euler(z=-10), box=0.1))
    crown_(m, "trim", None, 8, 0.7, 0.7, style="gothic", w=0.24, lean=0.05)
    rage(m, "glow", back=None)
    m.add(t, join([limb("glow", [p + A((x * W_, -H_ * 0.5, -0.24)), p + A((x * W_ + 0.1, 0, -0.26)), p + A((x * W_ - 0.05, H_ * 0.4, -0.24))], [0.05, 0.10, 0.04], n=4, box=0) for x in (-0.85, -0.52, 0.52, 0.85)]) + join([spike("glow", p + A((sn(40 * i), cs(40 * i), 0)) * 0.5 - A((0, 0, 0.2)), p + A((sn(40 * i), cs(40 * i), -0.5)) * A((1.5, 1.5, 1)), 0.13, n=4, box=0) for i in range(9)]), phase=2, gear=True)
    erupt(m, t, "glow", 7, 2.2, 0.45, "crystal", BACK, 3)
    return m


@design("hc_white_sow")
def _(k):
    m = body(k, ice=(190, 226, 250), snow=(252, 253, 255), tusk=(236, 228, 206), glow=(170, 226, 255), snout=(240, 200, 200), moss=(120, 150, 130))
    c, r, J = hr_(m)
    broad(m, 1.15, 1.0, 1.1)
    c, r, J = hr_(m)
    # she is a boar more than a bear: a long snout with a disc, two pairs of tusks, snow in drifts down her back
    m.add(J, limb("snow", [c + A((0, -0.1, -0.5)) * r, c + A((0, -0.25, -1.9)) * r], [(0.62 * r, 0.55 * r), (0.40 * r, 0.36 * r)], n=8, sq=0.2, box=0.8) + lathe("snout", [(0, 0.46 * r), (0.16 * r, 0.44 * r)], n=10, R=rotm("x", -90), at=c + A((0, -0.25, -1.88)) * r, box=0.1) + both(blob("dark", c + A((0.16, -0.22, -2.06)) * r, (0.09 * r, 0.14 * r, 0.04 * r), seg=(3, 6), box=0)), gear=True)
    horns(m, [(0.42, -0.45, -1.5), (0.95, -0.25, -1.75), (1.05, 0.55, -1.8), (0.75, 1.15, -1.6)], 0.17, "tusk", rings=3)
    horns(m, [(0.40, -0.55, -1.1), (0.95, -0.55, -1.2), (1.2, 0.0, -1.35)], 0.13, "tusk")
    lo, hi = box(m, "Body")
    for i in range(9):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.3) * i / 8
        m.add("Body", tuft("snow", (0, hi[1] - 0.1, z), (0, 1, 0.55), 1.25 - 0.08 * abs(i - 3), 0.55, 0.1, up=(1, 0, 0), thick=0.4) + both(tuft("snow", (0.4, hi[1] - 0.25, z), (0.6, 0.8, 0.6), 0.85, 0.5, 0.2, thick=0.3)), gear=True)
    drips(m, "ice", 7, 0.9)
    erupt(m, "Body", ("ice", "glow"), 11, 1.9, 0.42, "crystal", UPW, 4)
    cracks(m, "Body", "glow", 6, 1.2, 0.10, OUTW, 3)
    return m


# ── the trial, and the world's story ─────────────────────────────────────────
@design("trial_boss")
def _(k):
    m = body(k, trim=(236, 170, 240), stone=(96, 88, 120), glow=(255, 176, 250), plume=(214, 96, 214), door=(60, 50, 82), metal=(150, 140, 176))
    drop(m)
    t = trunk(m)
    # the doorwarden wears the doorway: two pillars and a lintel over his head, light between them
    lo, hi = box(m, t)
    c, r, J = hr_(m)
    top = c[1] + 1.75 * r
    X_ = (hi[0] - lo[0]) * 0.62
    z = hi[2] + 0.25
    for s in (1, -1):
        m.add(t, block("stone", (s * X_, (lo[1] + top) / 2, z), (0.46, top - lo[1], 0.46), 0.05, box=1.0) + block("trim", (s * X_, top - 0.1, z), (0.62, 0.26, 0.62), 0.04, box=0.1) + block("trim", (s * X_, lo[1] + 0.05, z), (0.62, 0.26, 0.62), 0.04, box=0.1) + limb("glow", [(s * X_, lo[1] + 0.5, z - 0.25), (s * X_, top - 0.6, z - 0.25)], 0.05, n=4, box=0), gear=True)
    m.add(t, hull("stone", [(s * x, y, z + q) for s in (1, -1) for q in (-0.25, 0.25) for x, y in ((X_ + 0.42, top + 0.05), (X_ + 0.42, top + 0.38), (0.4, top + 1.0))], box=0.8) + gem("glow", (0, top + 0.48, z - 0.28), 0.36, 0.5, 0.14, n=6, box=0.1), gear=True)
    m.clear["door"] = 0.35
    onhead(m, join([tuft("plume", (0, 1.0, -0.3 + 0.22 * i), (0, 1, 0.35 * i), 1.0, 0.42, 0.2, up=(1, 0, 0), thick=0.3) for i in range(6)]))
    shoulders(m, pauldron("metal", "trim", 2, 1.1, 2, "trim"))
    hold(m, X.spear(4.6, "metal", "metal", "leaf", 1.9, 0.09, 1.9, None, "trim", "glow"), 8, at=fist(m))
    m.add(t, plate("glow", [(-X_ + 0.25, lo[1] + 0.2), (X_ - 0.25, lo[1] + 0.2), (X_ - 0.25, top - 0.2), (-X_ + 0.25, top - 0.2)], (0, 0, z + 0.05), (1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0), phase=2, gear=True)
    erupt(m, t, "glow", 7, 2.0, 0.4, "crystal", OUTW, 5)
    rage(m, "glow", back=None)
    return m


@design("ws_break")
def _(k):
    m = body(k, metal=(120, 104, 108), chain=(140, 126, 130), void=(26, 14, 20), rim=(255, 100, 80), glow=(255, 130, 96), bone=(226, 206, 190))
    m.glow |= {"rim"}
    c, r, J = hr_(m)
    # a segment is missing: between its plates there is only the break, held together by chains
    for i, S_ in enumerate([j for j in m.order if j.startswith("Seg")]):
        l2, h2 = box(m, S_)
        q = (l2 + h2) / 2
        m.add(S_, both(horn("metal", [(h2[0] * 0.55, h2[1] - 0.15, q[2]), (h2[0] * 0.95, h2[1] + 0.45, q[2] + 0.15), (h2[0] * 0.75, h2[1] + 1.05, q[2] + 0.45)], 0.20, 0.02, n=5, mid=1, box=0.2)) + ring("chain", (0, h2[1] + 0.08, h2[2] - 0.05), 0.26, 0.07, n=8, axis=(1, 0, 0) if i % 2 else (0, 1, 0), box=0.05), gear=True)
        m.add(S_, blob("void", (0, h2[1] + 0.02, q[2]), (h2[0] * 0.42, 0.22, 0.28), seg=(4, 8), box=0.1) + ring("rim", (0, h2[1] + 0.05, q[2]), h2[0] * 0.40, 0.045, n=10), gear=True)
        m.add(S_, X.fire((0, h2[1] + 0.05, q[2]), 1.6, 0.42, 3, slot="rim", core="glow", seed=i), phase=2, gear=True)
    horns(m, [(0.6, 0.5, -0.1), (1.35, 1.0, -0.4), (1.5, 1.7, -1.1), (1.05, 1.9, -1.9)], 0.24, "metal", rings=3)
    onhead(m, plate("metal", [(-0.8, 0.9), (0.8, 0.9), (0.95, 0.1), (0, -0.5), (-0.95, 0.1)], (0, 0.35, -0.75), (1, 0, 0), (0, 0.9, 0.45), 0.10, 0.06, edge="rim", box=0.4))
    erupt(m, J, "rim", 5, 1.2, 0.3, "crystal", UPW, 3, apart=0.25)
    return m


@design("ws_breaker")
def _(k):
    m = body(k, bronze=(196, 158, 86), hat=(52, 60, 40), band_=(160, 210, 90), glow=(220, 255, 170), cloth=(70, 84, 50), cloth2=(48, 58, 38), trim=(214, 190, 110), bone=(240, 234, 206))
    # (it rears: a third of it stands up off the floor, as a snake does, the better to be heard)
    front, back = float(A(m.F["headc"])[2]), 2.1
    def up(p):
        u = min(1.0, max(0.0, (back - p[2]) / (back - front)))
        return A((p[0], p[1] + 3.0 * u * u * (3 - 2 * u), p[2] + 0.9 * u * u))
    remap(m, lambda n, g: K.G([tuple(up(v)) for v in g.v], g.f, g.s, g.t, [(up(b[0]),) + tuple(b[1:]) for b in g.boxes]))
    for n in m.order:
        m.joints[n]["at"] = up(m.joints[n]["at"])
    for n, v in list(m.F.items()):
        if n in ("headc", "crown", "face", "muzzle", "head"):
            m.F[n] = up(v)
    c, r, J = hr_(m)
    # it ate the bells and wears them; a top hat it found on the way; manners, of a kind
    for i, S_ in enumerate([j for j in m.order if j.startswith("Seg")]):
        l2, h2 = box(m, S_)
        q = (l2 + h2) / 2
        k_ = 0.95 if i % 2 == 0 else 0.62
        m.add(S_, bell(k_, "bronze").turn(euler(x=180 if i % 2 else 0, z=0)).move((0, h2[1] + 0.45 * k_, q[2])), gear=True)
        m.add(S_, blob("glow", (0, h2[1] + 0.2, q[2]), (0.62 * k_, 0.35, 0.62 * k_), seg=(4, 7), box=0.1) + join([limb("glow", [(sn(90 * e) * 0.3 * k_, h2[1] + 0.95 * k_, q[2] - cs(90 * e) * 0.3 * k_), (sn(90 * e + 12) * 0.55 * k_, h2[1] + 0.4 * k_, q[2] - cs(90 * e + 12) * 0.55 * k_), (sn(90 * e) * 0.70 * k_, h2[1] - 0.1, q[2] - cs(90 * e) * 0.70 * k_)], [0.03, 0.09, 0.04], n=4, box=0) for e in range(4)]), phase=2, gear=True)
    onhead(m, lathe("hat", [(0.55, 1.45), (0.62, 1.45), (0.66, 0.92), (1.85, 1.02), (1.95, 0.95)], n=13, box=1.0) + band("band_", (0, 0.86, 0), 0.96, 0.96, 0.24, 0.04, n=13, sq=0, box=0) + tuft("bone", (0.7, 0.9, 0.2), (0.8, 1, 0.5), 1.1, 0.25, 0.2))
    neckruff(m, ("cloth", "cloth2"), 9, 0.95, 0.6, r=r * 1.2, back=1.4)
    onhead(m, blob("dark", (0, -0.35, -0.85), (0.62, 0.42, 0.3), seg=(4, 9), box=0) + teeth("bone", [(-0.55, -0.15, -1.05), (0, -0.02, -1.2), (0.55, -0.15, -1.05)], (0, -1, 0), 0.42, 0.10, 9))
    rage(m, "glow", back=None, arms=False)
    return m


@design("ws_echo")
def _(k):
    m = body(k, cloth=(96, 60, 122), cloth2=(66, 40, 90), trim=(226, 186, 250), glow=(232, 180, 255), mask=(246, 238, 250), horn=(210, 190, 214))
    m.glow |= {"trim"}
    drop(m)
    c, r, J = hr_(m)
    ramhorns(m, "horn", 1.25, 0.24, 1.2, 0.8)
    # it has no voice of its own: mouths, borrowed ones, on masks all down its front
    onhead(m, plate("mask", [(0, 1.0), (0.62, 0.6), (0.72, -0.1), (0.35, -0.95), (-0.35, -0.95), (-0.72, -0.1), (-0.62, 0.6)], (0, 0.05, -1.02), (1, 0, 0), (0, 1, 0), 0.06, 0.05, crown=0.14, box=0.4) + blob("dark", (0, -0.35, -1.18), (0.26, 0.34, 0.06), seg=(4, 8), box=0) + both(limb("dark", [(0.16, 0.25, -1.17), (0.48, 0.32, -1.12)], 0.05, n=4, box=0)))
    t = trunk(m)
    lo, hi = box(m, t)
    for i, (x, y, k_) in enumerate(((0.0, 0.80, 0.62), (-0.48, 0.66, 0.5), (0.5, 0.62, 0.52), (-0.1, 0.52, 0.55), (0.42, 0.40, 0.46), (-0.5, 0.42, 0.48), (0.05, 0.27, 0.5))):
        p = A((x, lo[1] + (hi[1] - lo[1]) * y, lo[2] - 0.05 + 0.12 * abs(x)))
        m.add(t, (plate("mask", [(0, 0.55), (0.36, 0.3), (0.38, -0.1), (0.18, -0.5), (-0.18, -0.5), (-0.38, -0.1), (-0.36, 0.3)], (0, 0, 0), (1, 0, 0), (0, 1, 0), 0.05, 0.04, box=0.15) + blob("dark", (0, -0.2, -0.07), (0.13, 0.05 + 0.05 * (i % 3), 0.04), seg=(3, 6), box=0) + both(blob("dark", (0.15, 0.15, -0.07), (0.07, 0.03 + 0.02 * (i % 2), 0.03), seg=(3, 5), box=0))).scale(k_ * 1.15).turn(euler(z=14 * (i % 3 - 1), y=-20 * x)).move(p), gear=True)
        m.add(t, blob("glow", p + A((0, -0.12, -0.10)), (0.13, 0.15, 0.05), seg=(3, 7), box=0), phase=2, gear=True)
    mantle(m, "cloth", trim="trim", w=1.3, rag=0.2)
    for i in range(4):
        q = c + A((0, 0.1, -0.2)) * r
        if i < 2:
            m.joint("Pulse%d" % (i + 1), J, q)
    for i, rr in enumerate((2.1, 3.0)):
        q = c + A((0, 0.1, -0.2)) * r
        m.add("Pulse%d" % (i + 1), ring("glow", q, rr * r, 0.05, n=20, axis=(0, 0.15, 1), box=0), phase=2, gear=True)
    erupt(m, t, "glow", 8, 1.6, 0.36, "fire", BACK, 4)
    return m


@design("ws_far_ash")
def _(k):
    m = body(k, basalt=(74, 56, 52), basalt2=(108, 82, 72), lava=(255, 140, 50), glow=(255, 236, 160), ash=(150, 140, 136))
    m.glow |= {"lava"}
    t = trunk(m)
    c = A(m.F["chest"])
    # not a man of fire but a hill of cinders with a fire in it: broad, low, no neck, one long crack
    m.add(t, rock("basalt", c + A((0, 0.05, 0.1)), (1.75, 1.05, 1.15), 4, 3, 0.16, seg=(5, 9), box=1.8), gear=True)
    for i in range(12):
        a = -110 + 20 * i + 180
        p = c + A((sn(a) * 1.45, 0.55 + 0.2 * (i % 3), -cs(a) * 0.95 + 0.1))
        m.add(t, gem("basalt2" if i % 3 else "ash", p + A((0, 0.35, 0.1)), 0.42, 1.75 - 0.1 * abs(i - 6), n=5, low=0.35, R=euler(z=-sn(a) * 32, x=-cs(a) * -24), box=0.3), gear=True)
    m.add(t, limb("lava", [c + A(p) for p in ((-1.35, 0.35, -0.75), (-0.75, 0.05, -1.08), (-0.35, 0.3, -1.12), (0.2, -0.1, -1.15), (0.6, 0.2, -1.05), (1.25, -0.15, -0.85))], [0.05, 0.14, 0.11, 0.15, 0.11, 0.04], n=4, sq=0, box=0), gear=True)
    onhead(m, blob("basalt", (0, 0.25, 0.1), (1.25, 0.95, 1.15), seg=(5, 9), k=2.8, jag=0.08, box=0.8) + block("basalt2", (0, 0.42, -1.02), (1.7, 0.34, 0.42), 0.08, box=0.1) + both(blob("glow", (0.42, 0.12, -1.02), (0.22, 0.13, 0.08), seg=(3, 7), box=0)) + join([spike("basalt2", (-0.55 + 0.22 * i, -0.4, -0.95), (-0.55 + 0.22 * i, -0.05, -1.12), 0.12, n=4, box=0) for i in range(6)]))
    grow(m, "Arm*", 1.6)
    erupt(m, t, "flame", 9, 2.6, 0.6, "fire", UPW, 3)
    cracks(m, t, "lava", 7, 1.4, 0.13, FRONT, 5)
    return m


@design("ws_far_flood")
def _(k):
    m = body(k, fin=(120, 206, 170), fin2=(70, 150, 130), coral=(240, 170, 140), lamp=(214, 255, 200), glow=(210, 255, 220), belly=(190, 220, 190), bone=(240, 240, 220))
    m.glow |= {"lamp"}
    S_ = [j for j in m.order if j.startswith("Seg")]
    for i, J in enumerate(S_):  # (fins instead of plates: one long sail along the back)
        l2, h2 = box(m, J)
        q = (l2 + h2) / 2
        k_ = 1.25 - 0.09 * abs(i - 2)
        m.pieces = [p for p in m.pieces if not (p[0] == J and p[4])]
        m.add(J, plate("fin", [(-0.42, 0), (0.45, 0), (0.62, 0.95 * k_), (0.15, 1.35 * k_), (-0.25, 0.75 * k_)], (0, h2[1] - 0.12, q[2]), (0, 0, 1), (0, 1, 0), 0.05, 0.04, edge="fin2", box=0.5) + limb("fin2", [(0, h2[1] - 0.1, q[2] - 0.2), (0, h2[1] + 1.25 * k_, q[2] + 0.2)], [0.07, 0.02], n=4, box=0) + both(plate("fin", [(0, -0.3), (0.95, -0.15), (1.15, 0.35), (0.2, 0.3)], (h2[0] * 0.8, q[1] - 0.05, q[2]), (0.85, -0.35, 0.2), (0, 0, 1), 0.03, 0.03, edge="fin2", box=0.2)), gear=True)
        m.add(J, both(blob("glow", (h2[0] * 0.92, q[1] + 0.15, q[2]), (0.08, 0.16, 0.16), seg=(4, 7), box=0)) + gem("glow", (0, h2[1] + 1.3 * k_, q[2] + 0.2), 0.14, 0.6, n=4, box=0), phase=2, gear=True)
    c, r, J = hr_(m)
    onhead(m, limb("skin", [(0, 0.05, 0.2), (0, 0.0, -1.1), (0, -0.25, -2.1)], [(1.0, 0.85), (0.72, 0.55), (0.42, 0.30)], n=8, sq=0.15, mid=1, box=1.2) + teeth("bone", [(-0.45, -0.45, -2.2), (0.0, -0.45, -2.5), (0.45, -0.45, -2.2)], (0, -1, -0.1), 0.55, 0.10, 7) + both(eye((0.62, 0.35, -1.1), 0.32, 0.26, 12, d=(0.7, 0.2, -1), socket="dark") + limb("coral", [(0.5, 0.65, 0.0), (0.9, 1.5, 0.35), (0.75, 2.2, 0.8)], [0.14, 0.10, 0.03], n=5, mid=1, box=0.1) + plate("fin", [(0, 0.2), (1.1, 0.75), (1.3, 0.1), (1.0, -0.7), (0, -0.35)], (0.85, 0.05, 0.2), (0.7, 0, 0.7), (0, 1, 0), 0.04, 0.03, edge="fin2", box=0.2)))
    m.joint("Lure", J, c + A((0, 0.85, -0.6)) * r)
    P = [c + A(p) * r for p in ((0, 0.75, -0.5), (0, 2.0, -1.2), (0, 1.9, -2.6))]
    m.add("Lure", limb("fin2", P, [0.07, 0.05, 0.03], n=5, mid=2, box=0) + blob("lamp", P[-1] - A((0, 0.12, 0)), 0.26, seg=(5, 8), box=0.2), gear=True)
    return m


@design("ws_far_frost")
def _(k):
    from mk_fam_wolves import wolf
    m = new(dict(k), hair=(206, 224, 246), hair2=(236, 246, 255), skin=(150, 182, 220), skin2=(222, 234, 248), ice=(140, 204, 255), rune=(236, 248, 255), glow=(180, 240, 255), claw=(236, 244, 255), dark=(40, 54, 84), metal=(110, 130, 170))
    wolf(m, ruff_=1.5)
    # the winter wolf: a ruff like a snowstorm, ribs of ice, a collar it broke out of
    lo, hi = box(m, "Body")
    for i in range(7):
        z = lo[2] + 0.2 + (hi[2] - lo[2] - 0.3) * i / 6
        m.add("Body", gem("ice" if i % 2 else "rune", (0, hi[1] + 0.25, z + 0.12), 0.26, 1.5 - 0.12 * abs(i - 2), n=5, low=0.3, R=euler(x=32), box=0.3) + both(gem("ice", (0.34, hi[1] + 0.02, z + 0.1), 0.18, 0.95, n=5, low=0.3, R=euler(x=30, z=-32), box=0.1)), gear=True)
    n0 = A(m.joints["Head"]["at"])
    m.add("Body", ring("metal", n0 + A((0, -0.1, 0.12)), 0.72, 0.11, n=12, axis=(0, 0.45, 1), box=0.3) + join([spike("metal", n0 + A((0, -0.1, 0.12)) + basis(unit(A((0, 0.45, 1)))) @ A((sn(45 * i), 0, cs(45 * i))) * 0.74, n0 + A((0, -0.1, 0.12)) + basis(unit(A((0, 0.45, 1)))) @ A((sn(45 * i), 0, cs(45 * i))) * 1.12, 0.10, n=4, box=0.05) for i in range(8)]) + join([ring("metal", n0 + A((0.15, -0.95 - 0.22 * i, -0.15)), 0.13, 0.04, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1)) for i in range(4)]), gear=True)
    for j in ("ShinR1", "ShinL1", "ShinR2", "ShinL2"):
        if j in m.joints:
            for p, d in skin(m, j, 2, OUTW, 3, 0.3):
                m.add(j, gem("ice", p + d * 0.1, 0.13, 0.55, n=5, low=0.3, R=basis(unit(d + A((0, 0.9, 0.3)))), box=0.05), gear=True)
    erupt(m, "Body", ("glow", "rune"), 11, 2.0, 0.4, "crystal", UPW, 5)
    cracks(m, "Body", "glow", 6, 1.1, 0.09, OUTW, 3)
    return m


@design("ws_far_sand")
def _(k):
    m = body(k, gold=(244, 200, 100), amber=(255, 190, 90), salt=(240, 226, 196), cloth=(176, 76, 50), glow=(255, 226, 130), shell2=(176, 120, 70))
    m.glow |= {"amber"}
    c, r, J = hr_(m)
    t = trunk(m)
    lo, hi = box(m, t)
    # an emperor: pincers before him, a howdah of gold on his back, amber in his brow
    s0 = A((hi[0] * 0.75, (lo[1] + hi[1]) / 2, lo[2] + 0.25))
    m.jpair("Arm", t, s0)
    e = s0 + A((0.75, 0.15, -0.85))
    m.jpair("Fore", "Arm*", e)
    m.pair("Arm", limb("skin", [s0, e], [0.30, 0.26], n=7, box=0.6) + ring("gold", lerp(s0, e, 0.6), 0.32, 0.07, n=8, axis=unit(e - s0)))
    m.pair("Fore", blob("shell2", e + A((-0.1, 0.1, -0.55)), (0.48, 0.42, 0.68), seg=(5, 8), box=0.7) + horn("shell2", [e + A((0.18, 0.15, -1.0)), e + A((0.35, 0.18, -1.75)), e + A((-0.10, 0.1, -2.35))], 0.28, 0.03, n=6, mid=1, box=0.4) + horn("gold", [e + A((-0.30, 0.05, -0.95)), e + A((-0.45, 0.05, -1.55)), e + A((-0.22, 0.05, -2.1))], 0.18, 0.03, n=6, mid=1, box=0.2))
    o = A((0, hi[1] - 0.05, (lo[2] + hi[2]) / 2 + 0.2))
    m.add(t, block("cloth", o + A((0, 0.05, 0)), (1.55, 0.18, 1.7), 0.05, box=0.5) + block("gold", o + A((0, 0.30, 0)), (1.25, 0.36, 1.35), 0.05, box=0.4) + join([limb("gold", [o + A((x * 0.52, 0.45, z * 0.58)), o + A((x * 0.52, 1.75, z * 0.58))], 0.065, n=6, box=0.05) for x in (1, -1) for z in (1, -1)]) + hull("cloth", [o + A((x * 0.82, 1.7, z * 0.88)) for x in (1, -1) for z in (1, -1)] + [o + A((0, 2.55, 0))], box=0.8) + gem("amber", o + A((0, 2.75, 0)), 0.26, 0.55, n=6, box=0.1) + gem("amber", o + A((0, 0.95, 0)), 0.42, 0.8, n=6, box=0.1), gear=True)
    for x in (-1, 0, 1):
        onhead(m, gem("amber", (x * 0.42, 0.85 - 0.1 * abs(x), -0.35), 0.24, 0.85 - 0.2 * abs(x), n=5, low=0.35, box=0.1))
    onhead(m, band("gold", (0, 0.5, -0.05), 1.02, 1.05, 0.2, 0.06, n=11, box=0.1))
    m.add(t, crystals("salt", (hi[0] - 0.2, hi[1] - 0.2, hi[2] - 0.5), (0.8, 0.8, 0.5), 5, 1.4, 0.4, 0.5, 3, k=4) + crystals("salt", (-hi[0] + 0.2, hi[1] - 0.2, hi[2] - 0.5), (-0.8, 0.8, 0.5), 5, 1.4, 0.4, 0.5, 4, k=4), gear=True)
    m.add(t, X.fire(o + A((0, 0.7, 0)), 2.6, 0.6, 5, slot="amber", core="glow"), phase=2, gear=True)
    erupt(m, t, "amber", 8, 1.8, 0.45, "crystal", UPW, 6)
    cracks(m, t, "glow", 6, 1.2, 0.10, OUTW, 3)
    return m


@design("ws_far_silent")
def _(k):
    m = body(k, cloth=(84, 86, 112), cloth2=(58, 60, 82), snow=(232, 236, 246), glow=(180, 236, 255), metal=(170, 176, 196), stitch=(40, 40, 58), moon=(222, 232, 250))
    m.glow |= {"moon"}
    drop(m)
    c, r, J = hr_(m)
    # tall, thin, mouth sewn shut; it holds one finger up, and a lantern that gives no sound
    m.add(J, blob("snow", c + A((0, -0.05, -0.25)) * r, (0.72 * r, 0.95 * r, 0.78 * r), seg=(6, 9), box=0.5) + join([limb("stitch", [c + A((-0.36 + 0.12 * i, -0.38, -1.02)) * r, c + A((-0.36 + 0.12 * i, -0.62, -0.99)) * r], 0.035 * r, n=3, box=0) for i in range(7)]) + limb("stitch", [c + A((-0.42, -0.50, -1.0)) * r, c + A((0.42, -0.50, -1.0)) * r], 0.03 * r, n=3, box=0) + both(blob("stitch", c + A((0.28, 0.12, -0.98)) * r, (0.17 * r, 0.24 * r, 0.06 * r), seg=(4, 7), box=0)) , gear=True, until=2)
    m.add(J, blob("snow", c + A((0, -0.05, -0.25)) * r, (0.72 * r, 1.15 * r, 0.78 * r), seg=(6, 9), box=0.5) + blob("glow", c + A((0, -0.62, -0.92)) * r, (0.40 * r, 0.62 * r, 0.16 * r), seg=(5, 9), box=0.1) + join([limb("stitch", [c + A((-0.3 + 0.2 * i, -0.05, -1.08)) * r, c + A((-0.33 + 0.22 * i, -0.4, -1.12)) * r], 0.035 * r, n=3, box=0) for i in range(4)]) + both(blob("glow", c + A((0.28, 0.2, -0.98)) * r, (0.17 * r, 0.24 * r, 0.06 * r), seg=(4, 7), box=0)), gear=True, phase=2)
    p = c + A((0, 0.9 * r, 1.0 * r))
    m.add(J, limb("moon", [p + A((sn(-140 + 28 * i) * 2.0 * r, cs(-140 + 28 * i) * 2.0 * r, 0)) for i in range(11)], [(0.05, 0.04 + 0.42 * r * sn(18 * i)) for i in range(11)], n=4, sq=0, box=0.2), gear=True)
    q, J2 = lefthand(m)
    lantern_on(m, J2, q, 1.6, 0.35, "metal", "glow")
    neckruff(m, ("cloth", "cloth2"), 9, 0.85, 0.5, back=1.4)
    t = trunk(m)
    lo, hi = box(m, t)
    for i in range(9):
        a = 150 + 7.5 * 1 * i
        b = A((sn(100 + 20 * i) * (hi[0] - lo[0]) * 0.45, hi[1] - 0.5, -cs(100 + 20 * i) * (hi[2] - lo[2]) * 0.5))
        m.add(t, tuft("cloth2" if i % 2 else "cloth", b, (sn(100 + 20 * i) * 0.5, -1, -cs(100 + 20 * i) * 0.6), hi[1] * 0.85, 0.42, 0.05, thick=0.1), gear=True)
    erupt(m, t, "glow", 9, 1.9, 0.4, "crystal", BACK, 4)
    return m


@design("ws_herald")
def _(k):
    m = body(k, cloth=(120, 50, 130), cloth2=(70, 34, 90), trim=(246, 206, 110), metal=(96, 80, 116), glow=(255, 150, 216), wood=(120, 84, 70), bone=(240, 230, 214))
    drop(m)
    bare(m, "Head")
    # a crown over a helm with no face, a horn as long as his arm, two banners: he comes before something worse
    onhead(m, blob("metal", (0, 0.05, 0), (1.02, 1.12, 1.06), seg=(6, 10), k=2.7, box=1.0) + limb("glow", [(0, 0.75, -1.08), (0, -0.75, -1.0)], 0.07, n=4, box=0) + limb("glow", [(-0.55, 0.2, -0.95), (0, 0.12, -1.1), (0.55, 0.2, -0.95)], 0.06, n=4, box=0))
    crown_(m, "trim", "glow", 9, 1.3, 0.55, w=0.2, lean=0.15)
    for s in (1, -1):
        back(m, X.banner(4.6, 1.3, 2.4, "cloth" if s > 0 else "cloth2", "wood", "trim", "glow", "trim").turn(euler(z=-s * 14)).move(s * 0.75, -0.4, 0.15), 0.6, 0.05)
    q, J = lefthand(m)
    P = [q + A(p) for p in ((0.05, 0.35, -0.25), (0, 0.2, -0.75), (-0.05, 0.05, -1.4), (0, 0.25, -2.1), (0.05, 0.75, -2.7))]
    m.add(J, limb("bone", P, [0.06, 0.12, 0.20, 0.32, 0.52], n=9, sq=0, mid=1, cap=(0.2, 0.0), box=0.9) + join([ring("trim", P[i], (0.0, 0.14, 0.23, 0.35, 0.54)[i], 0.05, n=9, axis=unit(P[i] - P[i - 1])) for i in (1, 2, 3, 4)]), gear=True)
    hold(m, X.sword(3.2, 0.5, "metal", "trim", glow="glow"), 30)
    shoulders(m, pauldron("metal", "trim", 3, 1.25, 2, "trim"))
    W.breast(m, "metal", "trim", mark="glow")
    rage(m, "glow", back="crystal", L=1.9, n=8, w=0.42)
    m.add(J, X.fire(P[-1] + A((0, 0.1, -0.1)), 1.5, 0.5, 4, slot="glow", core="trim", lean=(0, 0, -0.6)), phase=2, gear=True)
    return m


@design("ws_isle_knight")
def _(k):
    m = body(k, glassw=(200, 246, 250), glassw2=(150, 220, 236), metal=(170, 196, 210), trim=(236, 250, 255), glow=(170, 255, 246), fin=(120, 200, 214))
    m.clear["glassw"] = 0.28
    drop(m)
    bare(m, "Head")
    onhead(m, blob("metal", (0, 0.08, 0), (0.98, 1.06, 1.06), seg=(6, 10), k=2.6, box=0.9) + block("dark", (0, 0.10, -1.0), (1.2, 0.16, 0.16), 0.02, box=0) + eyes((0.3, 0.10, -1.05), 0.34, 0.13, 8, slot="glow", socket=None) + plate("glassw2", [(-1.0, 0), (0.9, 0), (1.7, 1.5), (0.5, 1.9), (-0.6, 1.1)], (0, 0.75, 0.0), (0, 0, 1), (0, 1, 0), 0.06, 0.04, edge="trim", box=0.4) + both(plate("glassw2", [(0, -0.3), (0.9, 0.2), (1.1, 0.9), (0, 0.4)], (0.95, 0.15, 0.1), (0.75, 0, 0.65), (0, 1, 0), 0.04, 0.03, edge="trim", box=0.1)))
    # two pairs of glass wings, a lance of glass, a shield one can see him through
    t = trunk(m)
    lo, hi = box(m, t)
    at = A((0.25, hi[1] - 0.3, hi[2] - 0.05))
    m.jpair("Wing", t, at)
    for (dx, dy, dz), L, w in (((1, 0.9, 0.35), 3.4, 0.62), ((1, -0.15, 0.45), 2.6, 0.5)):
        d = unit(A((dx, dy, dz)))
        v = unit(np.cross(d, A((0, 0, 1))))
        m.pair("Wing", plate("glassw", [(0, -w * 0.2), (L * 0.4, -w * 0.85), (L * 0.85, -w), (L, -w * 0.1), (L * 0.8, w * 0.8), (L * 0.35, w * 0.6), (0, w * 0.2)], at, d, v, 0.02, 0.02, edge="trim", box=0.8) + limb("trim", [at, at + d * L * 0.95], [0.06, 0.02], n=4, box=0) + limb("trim", [at + d * L * 0.3, at + d * L * 0.65 + v * w * 0.5], [0.03, 0.015], n=3, box=0) + limb("trim", [at + d * L * 0.35, at + d * L * 0.7 - v * w * 0.6], [0.03, 0.015], n=3, box=0), gear=True)
    hold(m, limb("metal", [(0, -1.2, 0), (0, 0.6, 0)], 0.09, n=6) + lathe("trim", [(0.55, 0.38), (0.75, 0.30)], n=9, box=0.1) + lathe("glassw2", [(0.75, 0.24), (4.0, 0.02)], n=6, box=1.0), 30)
    q, J = lefthand(m)
    m.add(J, plate("glassw", [(0, 1.3), (0.75, 0.8), (0.8, -0.2), (0, -1.4), (-0.8, -0.2), (-0.75, 0.8)], q + A((-0.25, 0, -0.35)), (1, 0, 0.15), (0, 1, 0), 0.06, 0.05, edge="trim", edge_w=0.12, box=0.8), gear=True, until=2)
    shoulders(m, pauldron("metal", "trim", 2, 1.2))
    W.breast(m, "metal", "trim", mark="glow")
    for (dx, dy, dz), L in (((1, 0.9, 0.35), 3.4), ((1, -0.15, 0.45), 2.6)):
        d = unit(A((dx, dy, dz)))
        m.pair("Wing", limb("glow", [at + d * L * 0.15, at + d * L * 0.45 + A((0, 0.15, -0.03)), at + d * L * 0.6 + A((0, -0.12, -0.03)), at + d * L * 1.02], [0.07, 0.10, 0.08, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    rage(m, "glow", back="crystal", L=1.6, n=8, w=0.34)
    return m


@design("ws_isle_queen")
def _(k):
    m = body(k, glassw=(196, 246, 255), silver=(226, 236, 248), egg=(210, 244, 250), glow=(170, 255, 255), trim=(240, 250, 255), v2=(120, 196, 226))
    m.glow |= {"egg"}
    m.clear["glassw"] = 0.25
    m.pieces = [q for q in m.pieces if not q[0].startswith("Wing")]
    at = A(m.joints["WingR"]["at"])
    for (dx, dy, dz), L, w in (((1, 0.95, -0.1), 4.2, 0.78), ((1, 0.35, 0.35), 4.6, 0.72), ((1, -0.05, 0.95), 3.4, 0.6)):
        d = unit(A((dx, dy, dz)))
        v = unit(np.cross(d, A((0, 1, 0.3))))
        g = plate("glassw", [(0, -w * 0.2), (L * 0.35, -w * 0.9), (L * 0.8, -w), (L, -w * 0.2), (L * 0.85, w * 0.75), (L * 0.4, w * 0.6), (0, w * 0.2)], at, d, v, 0.02, 0.02, edge="trim", box=1.0) + limb("trim", [at, at + d * L * 0.95], [0.08, 0.02], n=4, sq=0, box=0)
        for u in (0.3, 0.5, 0.7):
            g = g + limb("trim", [at + d * L * u, at + d * L * (u + 0.15) + v * w * 0.55], [0.035, 0.015], n=3, box=0) + limb("trim", [at + d * L * u, at + d * L * (u + 0.15) - v * w * 0.7], [0.035, 0.015], n=3, box=0)
        m.pair("Wing", g, gear=True)
        m.pair("Wing", limb("glow", [at + d * L * 0.1, at + d * L * 0.4 + v * 0.12, at + d * L * 0.65 - v * 0.12, at + d * L], [0.08, 0.11, 0.09, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    crown_(m, "silver", "glow", 11, 1.7, 0.55, w=0.13, lean=0.35)
    grow(m, "Abdomen", 1.55)
    P = skin(m, "Abdomen", 13, lambda p, d: abs(d[0]) * 0.7 - d[1] * 0.2 + 0.35, 2, 0.36)
    for i, (p, d) in enumerate(P):
        m.add("Abdomen", blob("egg", p + d * 0.06, (0.21, 0.27, 0.21), seg=(5, 7), k=2, R=basis(d), box=0.08), gear=True)
    lo, hi = box(m, "Body")
    m.add("Body", ruff("silver", (0, (lo[1] + hi[1]) / 2, lo[2] + 0.12), (hi[0] - lo[0]) * 0.5, (hi[1] - lo[1]) * 0.5, (0, 0.2, -1), 13, 0.85, 0.34, 0.9, rows=2, seed=4), gear=True)
    erupt(m, "Abdomen", "glow", 9, 1.6, 0.4, "crystal", UPW, 5)
    return m


@design("ws_stone")
def _(k):
    m = body(k, stone=(124, 116, 106), stone2=(160, 150, 134), gold=(226, 188, 100), trim=(226, 188, 100), glow=(255, 206, 110), moss=(120, 146, 84), wood=(120, 90, 62))
    drop(m)
    broad(m, 1.15)
    # a king cut from one block: a square beard in stone braids, a crown like a wall, a hammer that is a pillar
    crown_(m, "gold", "glow", 8, 0.95, 0.8, style="gothic", w=0.32, lean=0.0, k=1.12)
    g = G()
    for i in range(5):
        x = -0.72 + 0.36 * i
        L = 2.2 - 0.35 * abs(i - 2)
        for q in range(4):
            g = g + block("stone2" if q % 2 else "stone", (x, -0.65 - L * (q + 0.5) / 4, -1.0), (0.34 - 0.03 * q, L / 4 * 0.92, 0.42), 0.05, box=0.1)
        g = g + block("gold", (x, -0.65 - L, -1.0), (0.26, 0.14, 0.46), 0.02, box=0)
    onhead(m, g)
    g = limb("wood", [(0, -1.3, 0), (0, 2.0, 0)], 0.14, n=6, box=1.0) + block("stone2", (0, 2.5, 0), (1.35, 1.35, 2.5), 0.12, box=1.6) + block("gold", (0, 2.5, 1.0), (1.5, 1.5, 0.22), 0.04, box=0.1) + block("gold", (0, 2.5, -1.0), (1.5, 1.5, 0.22), 0.04, box=0.1)
    for s in (1, -1):
        g = g + X.cracks([[(s * 0.70, 2.95, -0.5), (s * 0.70, 2.3, -0.2), (s * 0.70, 2.75, 0.1), (s * 0.70, 2.0, 0.5)]], 0.09, "glow")
    hold(m, g, 28)
    t = trunk(m)
    lo, hi = box(m, t)
    m.add(t, block("gold", (0, lo[1] + 0.35, 0), (hi[0] * 1.5, 0.4, (hi[2] - lo[2]) * 0.98), 0.05, box=0.3) + block("glow", (0, lo[1] + 0.35, lo[2] - 0.02), (0.5, 0.5, 0.16), 0.08, box=0), gear=True)
    for i, (p, d) in enumerate(skin(m, t, 5, UPW, 3, 0.6)):
        m.add(t, blob("moss", p, (0.45, 0.14, 0.38), seg=(3, 7), jag=0.1, seed=i, box=0.05), gear=True)
    rage(m, "glow", back="crystal", L=2.4, n=8, w=0.6)
    return m


@design("ws_thorn")
def _(k):
    m = body(k, bark=(86, 100, 62), leaf=(110, 150, 74), rosec=(216, 70, 100), rosec2=(250, 150, 170), thorn=(240, 222, 180), glow=(255, 226, 140), cloth=(70, 96, 50), trim=(206, 180, 110))
    from mk_fam_boss2 import rose
    c, r, J = hr_(m)
    crown_(m, "thorn", None, 13, 1.5, 0.35, w=0.12, lean=0.95)
    t = trunk(m)
    lo, hi = box(m, t)
    # a mother: two arms of briar held round a bud as big as a man, a train of leaves
    q = A((0, lo[1] + (hi[1] - lo[1]) * 0.45, lo[2] - 0.55))
    m.joint("Pulse1", t, q)
    m.add("Pulse1", rose("rosec", q + A((0, 0.05, 0)), 1.0, (0, 0.55, -1)) + join([tuft("leaf", q + A((sn(72 * i) * 0.4, -0.2, cs(72 * i) * 0.2)), (sn(72 * i), -0.35, -0.5), 0.95, 0.5, 0.2, thick=0.12) for i in range(5)]), gear=True)
    m.add("Pulse1", blob("glow", q + A((0, 0.25, -0.35)), 0.55, seg=(5, 8), box=0.2) + join([spike("glow", q, q + A((sn(45 * i), cs(45 * i), -0.6)) * 1.6, 0.13, n=4, box=0) for i in range(8)]), phase=2, gear=True)
    for s in (1, -1):
        for i in range(3):
            P = [A((s * (hi[0] - 0.2), hi[1] - 0.5 - 0.3 * i, 0.2)), A((s * (hi[0] + 0.85 - 0.1 * i), q[1] + 0.8 - 0.55 * i, lo[2] - 0.35)), A((s * 0.75, q[1] - 0.35 - 0.3 * i, lo[2] - 1.15)), A((s * 0.05, q[1] - 0.55 - 0.3 * i, lo[2] - 1.05))]
            g = limb("bark", P, [0.20, 0.17, 0.12, 0.03], n=5, mid=1, box=0.3)
            for u in range(3):
                b = lerp(P[u], P[u + 1], 0.5)
                g = g + spike("thorn", b, b + A((s * 0.35, 0.28, -0.1)), 0.08, n=4, box=0)
            m.add(t, g, gear=True)
    W_ = (hi[0] - lo[0]) * 0.5
    for q2 in range(3):
        for i in range(8):
            a = 100 + 160 / 7 * i
            b = A((sn(a) * W_ * (0.8 + 0.25 * q2), hi[1] - 0.2 - (hi[1] - 0.6) * 0.3 * q2, -cs(a) * W_ * (0.75 + 0.35 * q2)))
            m.add(t, tuft("leaf" if (i + q2) % 2 else "cloth", b, (sn(a) * 0.45, -1, -cs(a) * 0.5), hi[1] * 0.42, 0.85, 0.05, thick=0.12), gear=True)
    for i in range(5):
        a = 72 * i + 36
        onhead(m, rose("rosec2" if i % 2 else "rosec", (sn(a) * 1.05, 0.45, -cs(a) * 1.05), 0.40, (sn(a), 0.4, -cs(a))))
    erupt(m, t, "thorn", 9, 2.0, 0.34, "horn", BACK, 5)
    rage(m, "glow", back=None)
    return m


@design("ws_tide")
def _(k):
    m = body(k, pearl=(244, 248, 252), silver=(214, 226, 240), gown=(70, 110, 160), gown2=(120, 176, 214), glow=(150, 230, 255), skinw=(190, 214, 232), hair=(230, 238, 248), water=(140, 210, 236))
    m.clear["water"] = 0.35
    lo, hi = box(m, "Body")
    # a drowned queen stands where the kraken's head was: her gown is its body
    b = A((0, hi[1] - 0.55, (lo[2] + hi[2]) / 2 - 0.15))
    m.joint("Torso", "Body", b)
    m.add("Torso", lathe("gown", [(0, 0.95), (0.55, 0.50), (1.0, 0.36), (1.45, 0.48), (1.95, 0.52), (2.2, 0.24), (2.45, 0.15)], n=10, sz=0.72, at=b, box=1.2) + join([tuft("gown2", b + A((sn(36 * i) * 0.8, 0.1, -cs(36 * i) * 0.62)), (sn(36 * i) * 0.8, -1, -cs(36 * i) * 0.8), 1.5, 0.62, 0.15, thick=0.12) for i in range(10)]) + join([blob("pearl", b + A((sn(-80 + 20 * i) * 0.40, 1.95 - 0.35 * cs(-80 + 20 * i), -0.30 - 0.12 * cs(-80 + 20 * i))), 0.075, seg=(4, 6), box=0) for i in range(9)]))
    h = b + A((0, 2.85, -0.02))
    m.joint("Head", "Torso", b + A((0, 2.42, 0)))
    m.add("Head", blob("skinw", h, (0.40, 0.48, 0.42), seg=(6, 9), box=0.7) + eyes(h + A((0.15, 0.05, -0.41)), 0.16, 0.10, 8, slot="glow", socket="dark") + blob("hair", h + A((0, 0.14, 0.10)), (0.48, 0.44, 0.45), seg=(5, 9), flat=-0.1, box=0.3) + join([limb("hair", [h + A((sn(a) * 0.38, 0.1, -cs(a) * 0.38)), h + A((sn(a) * 0.75, -0.55, -cs(a) * 0.65 + 0.1)), h + A((sn(a + 12) * 0.95, -1.5 - 0.3 * (i % 2), -cs(a) * 0.9 + 0.2))], [0.13, 0.12, 0.03], n=5, mid=1, box=0.1) for i, a in enumerate((70, 105, 140, 180, 220, 255, 290))]))
    m.F.update(headc=h, headr=0.46, crown=h + A((0, 0.45, 0)))
    crown_(m, "silver", None, 9, 1.4, 0.55, w=0.12, lean=0.3)
    onhead(m, join([blob("pearl", (sn(40 * i) * 1.42, 2.0 if i % 9 == 0 else 1.6 if i % 2 == 0 else 1.25, -cs(40 * i) * 1.42), 0.16, seg=(4, 6), box=0) for i in range(9)]))
    s0 = b + A((0.55, 2.0, 0))
    m.jpair("Arm", "Torso", s0)
    m.pair("Arm", limb("skinw", [s0, s0 + A((0.45, -0.7, -0.05)), s0 + A((0.55, -1.0, -0.75))], [0.15, 0.12, 0.07], n=6, box=0.5) + tuft("gown2", s0 + A((0.4, -0.6, 0)), (0.3, -1, 0.3), 1.3, 0.5, 0.1, thick=0.1) + join([spike("skinw", s0 + A((0.55 + 0.07 * (i - 1), -1.0, -0.75)), s0 + A((0.58 + 0.12 * (i - 1), -1.05, -1.1)), 0.035, n=4, box=0) for i in range(3)]))
    m.joint("Whirl1", "Torso", b + A((0, 1.1, 0)))
    m.add("Whirl1", limb("water", [b + A((sn(24 * i) * 1.35, 0.3 + 0.12 * i, -cs(24 * i) * 1.35)) for i in range(16)], [(0.03 + 0.26 * sn(12 * i), 0.05 + 0.06 * sn(12 * i)) for i in range(16)], n=5, sq=0, box=0.15), gear=True)
    orbit(m, 4, 3.0, lambda p, i, a: blob("water", p, 0.42, seg=(5, 8), box=0.4) + blob("pearl", p, 0.15, seg=(4, 6), box=0), tilt=0.3, parent="Body", y=hi[1])
    for i in range(1, 9):
        J = "Tent%d" % i
        if J in m.joints:
            cracks(m, J, "glow", 2, 0.9, 0.09, OUTW, i, apart=0.3)
    m.add("Whirl1", limb("glow", [b + A((sn(24 * i + 180) * 1.7, 0.1 + 0.19 * i, -cs(24 * i + 180) * 1.7)) for i in range(18)], [(0.03 + 0.28 * sn(10.5 * i), 0.05 + 0.07 * sn(10.5 * i)) for i in range(18)], n=5, sq=0, box=0.15), phase=2, gear=True)
    disc(m, "glow", 2.6, 0.3, 0.8, 9, 1.0, 0.07, style="shard", spin=False, phase=2)
    m.add("Torso", X.cracks([[b + A((-0.3, 2.0, -0.38)), b + A((0.0, 1.6, -0.42)), b + A((-0.2, 1.2, -0.34)), b + A((0.15, 0.6, -0.42))]], 0.07, "glow"), phase=2, gear=True)
    return m

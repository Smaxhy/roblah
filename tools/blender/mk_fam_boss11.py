"""the last places' own bosses and mid-bosses, and the three trials: tide, upturned, eclipse, glass sea, choir, dying star"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math, np
from mk_fam_boss3 import key
from mk_fam_boss4 import design
from mk_fam_boss8 import UP, anchor, cannon, face_
from mk_fam_boss9 import crownring
from mk_fam_boss10 import bolt, cut, shedslots
from mk_fam_kin2 import both_, cog, slit
import mk_kinds as mk


def arc(slot, c, r, a0, a1, t, n=10, axis="z", t1=None):
    """a bent bar: from a0 to a1 (0 is up), in the plane across an axis"""
    c = A(c)
    P = []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        P.append(c + (A((sn(a) * r, cs(a) * r, 0)) if axis == "z" else A((0, cs(a) * r, sn(a) * r)) if axis == "x" else A((sn(a) * r, 0, -cs(a) * r))))
    T = [t + ((t1 if t1 is not None else t) - t) * i / n for i in range(n + 1)] if not isinstance(t, tuple) else t
    return limb(slot, P, T, n=5, box=0.4)


def tower(p, w, h, roof="roof", wall="wall", lit="lit", down=True, seed=0):
    """a lit tower block, hanging by its cellar (down) or standing"""
    q = -1 if down else 1
    p = A(p)
    g = block(wall, p + A((0, q * h / 2, 0)), (w, h, w), 0.03, box=0.7)
    g = g + spike(roof, p + A((0, q * h, 0)), p + A((0, q * (h + w * 1.3), 0)), w * 0.62, n=4, box=0.3)
    n = max(1, int(h / 0.42))
    for i in range(n):
        for s in (1, -1):
            if (i * 3 + s + seed) % 4:
                y = q * (0.24 + 0.40 * i)
                g = g + block(lit, p + A((s * w * 0.22, y, -w / 2 - 0.01)), (w * 0.22, 0.20, 0.03), 0, box=0) + block(lit, p + A((s * (w / 2 + 0.01), y, s * w * 0.1)), (0.03, 0.20, w * 0.22), 0, box=0)
    return g


# ── the tide within ──────────────────────────────────────────────────────────
@design("tb_leviathan")
def _(k):
    """the Tide Within: it swallowed the sea, and a ship, and both are still in there"""
    m = body(k, skin=(52, 84, 104), skin2=(146, 190, 186), fin=(74, 176, 178), horn=(232, 226, 200), bone=(240, 234, 208), glow=(120, 240, 226), wood=(116, 82, 60), wood2=(82, 58, 46), sail=(214, 206, 184), iron=(92, 96, 108), trim=(206, 168, 92), rope=(170, 146, 104), eye=(190, 255, 236), weed=(86, 134, 86), heart=(255, 132, 120))
    m.glow |= {"heart"}
    grow(m, "Head", 1.30)
    grow(m, "Jaw", 1.30)
    c, r, J = hr_(m)
    lo, hi = box(m, "Head")
    # a skull of older bone over its face, tusks, a crest like a reef
    m.add("Head", hull("bone", [A((s * x, hi[1] - y, lo[2] + z)) for s in (1, -1) for x, y, z in ((0.30, 0.95, 0.35), (0.62, 0.75, 1.25), (0.72, 0.62, 2.1), (0.30, 0.30, 1.9), (0.22, 0.62, 0.75), (0.40, 0.45, 2.6))], box=0.8), gear=True)
    for s in (1, -1):
        m.add("Head", horn("horn", [A((s * 0.66, hi[1] - 0.70, lo[2] + 2.2)), A((s * 1.45, hi[1] - 0.25, lo[2] + 2.5)), A((s * 1.75, hi[1] + 0.75, lo[2] + 2.0)), A((s * 1.35, hi[1] + 1.35, lo[2] + 1.2))], 0.26, 0.03, n=7, mid=2, rings=3, box=0.5), gear=True)
        m.add("Head", horn("bone", [A((s * 0.45, lo[1] + 0.40, lo[2] + 0.55)), A((s * 0.85, lo[1] - 0.05, lo[2] + 0.15)), A((s * 0.80, lo[1] - 0.95, lo[2] - 0.10))], 0.15, 0.02, n=6, mid=2, box=0.3), gear=True)
    # a sail of fins down the whole of it
    for i, (j, h_) in enumerate((("Neck", 1.0), ("Seg1", 1.35), ("Seg2", 1.25), ("Seg3", 1.05), ("Seg4", 0.85), ("Seg5", 0.65))):
        l2, h2 = box(m, j)
        z, y = (l2[2] + h2[2]) / 2, h2[1] - 0.15
        if j == "Neck":
            for q in range(3):
                b = A((0, h2[1] - 0.55 - 0.95 * q, h2[2] - 0.75 + 0.18 * q))
                m.add(j, plate("fin", [(-0.42, 0), (0.42, 0), (0.62, 0.7), (0.15, 1.25), (-0.30, 0.8)], b, (0, -1, 0.1), (0, 0.45, 1), 0.05, 0.03, edge="glow", edge_w=0.06, box=0.5), gear=True)
        else:
            m.add(j, plate("fin", [(-0.55, 0), (0.55, 0), (0.80, h_ * 0.65), (0.45, h_ * 0.70), (0.30, h_), (-0.05, h_ * 0.72), (-0.25, h_ * 0.85), (-0.50, h_ * 0.45)], A((0, y, z)), (0, 0, 1), UP, 0.05, 0.03, edge="glow", edge_w=0.06, box=0.6), gear=True)
    # ribs outside its throat, round what it could not digest
    nl, nh = box(m, "Neck")
    f = A((0, nl[1] + (nh[1] - nl[1]) * 0.40, nl[2] + 0.62))
    m.add("Neck", blob("heart", f + A((0, 0, -0.10)), (0.42, 0.58, 0.40), seg=(6, 9), box=0.3), gear=True)
    for i in range(4):
        y = 0.55 - 0.38 * i
        for s in (1, -1):
            m.add("Neck", horn("bone", [f + A((s * 0.92, y + 0.30, 0.55)), f + A((s * 0.88, y + 0.15, -0.20)), f + A((s * 0.16, y - 0.05, -0.55))], 0.10, 0.03, n=5, mid=2, box=0.2), gear=True)
    # the ship: her bow through the first coil, her mast through the second, the anchor still down
    l2, h2 = box(m, "Seg2")
    p = A((0.25, h2[1] - 0.30, l2[2] + 0.75))
    B = hull("wood", [p + A(v) for v in ((-0.55, 0.0, 0.75), (-0.62, 0.95, 0.95), (0.62, 0.95, 0.95), (0.55, 0.0, 0.75), (0.0, 0.25, -0.95), (0.0, 1.25, -1.45), (-0.45, 1.02, -0.3), (0.45, 1.02, -0.3))], box=1.0) + both_(lambda s: limb("trim", [p + A((s * 0.63, 0.98, 0.95)), p + A((s * 0.46, 1.06, -0.3)), p + A((0, 1.30, -1.48))], 0.06, n=5, box=0) - G() if False else limb("trim", [p + A((s * 0.63, 0.98, 0.95)), p + A((s * 0.46, 1.06, -0.3)), p + A((0, 1.30, -1.48))], 0.06, n=5, box=0)) + limb("wood2", [p + A((0, 1.15, -1.2)), p + A((0, 1.75, -2.3))], [0.09, 0.04], n=6, box=0.4)
    m.add("Seg2", B.scale(1.5, at=tuple(p)), gear=True)
    l3, h3 = box(m, "Seg3")
    q = A((-0.15, h3[1] - 0.25, l3[2] + 0.95))
    M_ = limb("wood2", [q, q + A((-0.35, 1.5, 0.05)), q + A((-0.70, 3.0, 0.1))], [0.13, 0.11, 0.07], n=6, box=0.7) + limb("wood2", [q + A((-1.55, 2.15, 0)), q + A((0.55, 2.55, 0.15))], 0.06, n=5, box=0.3) + plate("sail", [(-0.95, 0), (0.95, 0), (0.80, -0.75), (0.45, -0.55), (0.20, -1.25), (-0.25, -0.70), (-0.70, -1.05)], q + A((-0.50, 2.32, 0.05)), (0.98, 0.2, 0.08), UP, 0.03, 0.01, box=0.6) + limb("rope", [q + A((-0.62, 2.8, 0.1)), q + A((0.5, 0.6, 0.6))], 0.025, n=4, sq=0, box=0)
    m.add("Seg3", M_.scale(1.35, at=tuple(q)), gear=True)
    m.add("Jaw", anchor(1.7, "iron", 0.8).turn(rotm("z", 14)).move(0.55, box(m, "Jaw")[0][1] - 1.35, box(m, "Jaw")[0][2] + 0.7) + limb("iron", [A((0.55, box(m, "Jaw")[0][1] + 0.15, box(m, "Jaw")[0][2] + 0.6)), A((0.50, box(m, "Jaw")[0][1] - 0.35, box(m, "Jaw")[0][2] + 0.7))], 0.06, n=4, box=0), gear=True)
    for i, j in enumerate(("Seg1", "Seg4", "Seg5")):
        erupt(m, j, "weed", 3, 0.7, 0.3, "tuft", lambda p, d: abs(d[0]) + d[1] * 0.3, i + 2, phase=0)
    # (hurt: the tide comes up)
    m.add("Neck", join([gem("glow", f + A((s * 0.95, 0.9 - 0.5 * i, 0.1)), 0.22, 0.85, n=5, R=rotm("z", -s * 60), box=0.3) for s in (1, -1) for i in range(4)]) + blob("glow", f + A((0, 0.05, -0.18)), (0.60, 0.95, 0.45), seg=(5, 10), box=0.2), phase=2, gear=True)
    for j in ("Seg1", "Seg2", "Seg3", "Seg4"):
        erupt(m, j, "glow", 4, 1.1, 0.28, "crystal", lambda p, d: abs(d[0]) + d[1] * 0.6, 4)
    m.add("Head", join([gem("glow", A((sn(a) * 0.75, hi[1] + 0.35, lo[2] + 1.9 - cs(a) * 0.7)), 0.20, 1.05, n=5, R=basis(unit(A((sn(a) * 0.4, 1, -cs(a) * 0.4)))), box=0.2) for a in range(0, 360, 60)]), phase=2, gear=True)
    return m


@design("mid_leviathan")
def _(k):
    """the Captain Who Stayed: a crab in the captain's hat, and it gives the orders now"""
    m = body(k, skin=(196, 78, 58), skin2=(238, 196, 152), hat=(42, 46, 70), hat2=(30, 32, 50), trim=(240, 198, 92), white=(238, 232, 216), plume=(226, 62, 66), iron=(94, 98, 112), wood=(116, 82, 60), glow=(150, 244, 220), glassw=(184, 226, 230), eye=(24, 20, 26), lamp=(255, 218, 130))
    m.glow |= {"lamp"}
    m.pieces = [p for p in m.pieces if p[0] != "Abdomen"]
    b = A((0, 1.75, 0.55))
    J = "Abdomen"
    R = rotm("x", -10) @ rotm("z", 5)
    H = lathe("hat", [(-0.45, 1.05), (0.10, 1.28), (0.95, 1.18), (1.55, 0.98), (2.05, 0.72), (2.25, 0.3)], n=12, sz=0.86, box=1.4) + lathe("trim", [(0.05, 1.33), (0.30, 1.32)], n=12, sz=0.86, box=0)
    for s, c2 in ((-1, "hat"), (1, "hat2")):  # (the brim, turned up before and behind)
        H = H + plate(c2, [(-2.75, 0.55), (-2.35, 0.05), (-1.2, -0.35), (0, -0.45), (1.2, -0.35), (2.35, 0.05), (2.75, 0.55), (1.95, 1.35), (1.05, 2.15), (0, 2.75), (-1.05, 2.15), (-1.95, 1.35)], (0, 0.10, s * 1.02), (1, 0, 0), unit(A((0, 1, s * 0.22))), 0.10, 0.05, edge="trim", edge_w=0.13, box=1.2)
    f = A((0, 1.25, -1.45))
    H = H + face_(f, 0.55, 1, "white") if False else H + blob("white", f + A((0, 0.12, 0)), (0.40, 0.38, 0.16), seg=(5, 9), box=0.2) + block("white", f + A((0, -0.27, -0.02)), (0.36, 0.22, 0.20), 0.05, box=0) + both_(lambda s: blob("hat2", f + A((s * 0.16, 0.10, -0.14)), (0.11, 0.13, 0.06), seg=(3, 6), box=0)) + both_(lambda s: limb("white", [f + A((-s * 0.62, -0.62, 0.04)), f + A((s * 0.62, 0.0, 0.04))], 0.07, n=5, box=0))
    H = H + limb("plume", [(1.0, 0.7, 0.2), (1.7, 2.1, 0.5), (1.5, 3.3, 1.1), (0.7, 3.7, 1.8)], [(0.12, 0.05), (0.42, 0.08), (0.46, 0.08), (0.10, 0.04)], n=6, box=0.6)
    m.add(J, H.turn(R).move(*b), gear=True)
    m.add(J, cannon(1.5, 0.24, "iron", "trim").turn(rotm("y", 0)).turn(rotm("z", -4)).move(-0.95, 1.85, -0.75), gear=True)
    lantern_on(m, J, A((-2.35, 2.15, 0.35)), 1.5, frame="trim", glow="lamp", name="Sway1")
    # a glass to its eye, and his sword
    lo, hi = box(m, "ArmR")
    p = A(((lo[0] + hi[0]) / 2 + 0.05, (lo[1] + hi[1]) / 2 + 0.1, lo[2] + 0.45))
    m.add("ArmR", limb("iron", [p + A((0, 0, 0.1)), p + A((0.12, 1.45, -1.0)), p + A((0.16, 2.5, -1.45)), p + A((0.04, 3.2, -1.5))], [(0.18, 0.055), (0.22, 0.055), (0.24, 0.05), (0.05, 0.03)], n=5, sq=0, box=0.6) + block("trim", p + A((0, 0.05, 0.08)), (0.62, 0.12, 0.30), 0.04, box=0.2) + limb("wood", [p + A((0, 0, 0.1)), p + A((-0.03, -0.45, 0.35))], 0.08, n=5, box=0.1), gear=True)
    lo, hi = box(m, "ArmL")
    p = A(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2 + 0.05, lo[2] + 0.35))
    m.add("ArmL", (lathe("wood", [(0, 0.17), (0.75, 0.17)], n=8, box=0.4) + lathe("trim", [(0.70, 0.20), (0.82, 0.20)], n=8, box=0) + lathe("trim", [(0.80, 0.13), (1.45, 0.13)], n=8, box=0.3) + lathe("glassw", [(1.45, 0.16), (1.55, 0.13)], n=8, box=0)).turn(rotm("x", -62)).move(*(p - A((0, 0.1, -0.35)))), gear=True)
    # (hurt: the crew is still in the hat)
    m.add(J, join([X.fire(b + A((sn(a) * 0.85, 1.9, cs(a) * 0.7)), 1.7, 0.50, 4, slot="glow", core="white") for a in range(0, 360, 60)]), phase=2, gear=True)
    orbit(m, 5, 2.7, lambda q, i, a: blob("glow", q, (0.30, 0.34, 0.28), seg=(4, 7), box=0.2) + both_(lambda s: blob("hat2", (s * 0.11, 0.03, -0.24), (0.07, 0.09, 0.05), seg=(3, 5), box=0)).move(*q) + tuft("glow", q + A((0, -0.15, 0.1)), (0, -0.6, 0.8), 0.7, 0.26, 0, thick=0.4), y=3.4, phase=2, parent="Body")
    return m


# ── the upturned city ────────────────────────────────────────────────────────
@design("tb_upturned")
def _(k):
    """the Mayor of Nowhere: his robe is a skyline, and it hangs the wrong way up"""
    m = body(k, cloth=(44, 46, 72), cloth2=(30, 32, 54), mask=(236, 230, 218), paint=(38, 34, 52), trim=(238, 194, 92), wall=(74, 78, 106), wall2=(98, 84, 104), roof=(46, 42, 66), lit=(255, 214, 122), hat=(28, 26, 42), sash=(168, 44, 60), wood=(110, 72, 54), glow=(255, 214, 122), white=(244, 240, 230), hair=(214, 212, 220))
    m.glow |= {"lit"}
    c0, r0 = A(m.F["headc"]), m.F["headr"]
    m.shift(2.3)
    m.F["headc"] = c0 + A((0, 2.3, 0))
    c, r, J = hr_(m)
    cut(m, "Whirl1", "Whirl2", "Whirl3", "Whirl4")
    shedslots(m, J, {"feather", "trim", "hair", "glow", "cloth", "cloth2"})
    m.pieces = [p for p in m.pieces if not (p[0] == J and p[1].bounds()[1][1] > c[1] + 1.15 * r)]
    # the hat: a tower with its windows lit, right way up for once, since nobody else is
    onhead(m, lathe("hat", [(0.62, 1.05), (0.68, 1.62), (0.80, 1.66), (0.84, 0.90)], n=14, box=0.8) + lathe("hat", [(0.80, 0.86), (2.30, 1.02), (2.42, 0.98), (2.44, 0.3)], n=14, box=1.2) + lathe("sash", [(0.84, 0.92), (1.16, 0.95)], n=14, box=0) + join([block("lit", (sn(a) * (0.90 + 0.05 * q), 1.40 + 0.34 * q, -cs(a) * (0.90 + 0.05 * q)), (0.16, 0.20, 0.06), 0, rotm("y", -a), box=0) for q in range(3) for a in (-50, -25, 0, 25, 50) if (q * 2 + a // 25) % 3]) + both_(lambda s: tuft("hair", (s * 0.78, 0.45, 0.0), (s * 0.9, -0.5, 0.1), 0.75, 0.42, 0.1, thick=0.4)))
    for s in (1, -1):  # (moustache like two brackets)
        m.add(J, limb("hair", [c + A((s * 0.04, -0.24, -0.62)), c + A((s * 0.36, -0.32, -0.60)), c + A((s * 0.66, -0.10, -0.48))], [0.09, 0.10, 0.02], n=5, box=0.1), gear=True)
    # the skyline
    lo, hi = box(m, "Torso")
    y = lo[1] + 0.35
    for i in range(11):
        a = 360 / 11 * i
        w = 0.42 + 0.10 * (i % 3)
        h_ = 1.15 + 0.85 * ((i * 5) % 4) / 3
        g = tower((0, 0, 0), w, h_, wall="wall" if i % 2 else "wall2", seed=i)
        m.add("Torso", g.turn(rotm("y", -a)).move(sn(a) * 1.02, y + 0.12 * (i % 2), 0.15 - cs(a) * 0.86))
    for i in range(4):
        a = 45 + 90 * i
        m.add("Torso", tower((sn(a) * 0.40, y, 0.15 - cs(a) * 0.35), 0.50, 2.2 - 0.45 * (i % 2), wall="wall2" if i % 2 else "wall", seed=i + 2))
    # chain of office, a sash, a gavel
    for i in range(9):
        a = -80 + 20 * i
        m.add("Torso", blob("trim", (sn(a) * 0.72, hi[1] - 0.45 - 0.62 * cs(a), -0.22 - 0.38 * cs(a)), (0.13, 0.13, 0.06), seg=(3, 6), box=0), gear=True)
    m.add("Torso", lathe("trim", [(0, 0.30), (0.09, 0.32), (0.12, 0.2)], n=10, R=rotm("x", -90), at=(0, hi[1] - 1.18, -0.68), box=0.1), gear=True)
    g = A(m.F["grip"]) + (A((0, 2.3, 0)) if A(m.F["grip"])[1] < 2.0 else A((0, 0, 0)))
    m.F["grip"] = g
    hold(m, limb("wood", [(0, -0.6, 0), (0, 1.9, 0)], [0.08, 0.09], n=6, box=0.6) + lathe("wood", [(-0.75, 0.38), (-0.55, 0.42), (0.55, 0.42), (0.75, 0.38)], n=10, R=rotm("x", 90), at=(0, 2.1, 0), box=1.0) + join([lathe("trim", [(q - 0.06, 0.45), (q + 0.06, 0.45)], n=10, R=rotm("x", 90), at=(0, 2.1, 0), box=0) for q in (-0.5, 0.5)]), tilt=28, out=16)
    # (hurt: the rest of the city falls up)
    orbit(m, 7, 2.5, lambda p, i, a: tower(p + A((0, -0.6, 0)), 0.42, 0.9 + 0.3 * (i % 2), wall="wall" if i % 2 else "wall2", down=i % 2 == 0, seed=i), y=4.0, phase=2)
    m.add(J, join([X.fire(c + A((sn(a) * 0.62, 1.60, -cs(a) * 0.62)), 1.2, 0.34, 3, slot="glow", core="white") for a in range(0, 360, 60)]), phase=2, gear=True)
    rage(m, "glow", back=None, arms=False)
    return m


@design("mid_upturned")
def _(k):
    """the Lamplighter: his head is the last lamp on the street"""
    m = body(k, cloth=(52, 60, 84), cloth2=(38, 42, 62), iron=(46, 50, 62), trim=(226, 184, 92), glassw=(255, 236, 178), flame_=(255, 178, 72), glow=(255, 206, 110), wood=(128, 92, 62), scarf=(186, 58, 58), core=(255, 250, 226), rope=(170, 146, 104), wood2=(96, 70, 52))
    m.glow |= {"flame_", "core"}
    m.clear["glassw"] = 0.45
    drop(m)
    bare(m, "ForeR", "ForeL")
    c, r, J = hr_(m)
    m.pieces = [p for p in m.pieces if p[0] != J]
    p = c + A((0, 0.05, 0))
    def lamp(k_):
        g = lathe("iron", [(-0.70, 0.20), (-0.55, 0.50), (-0.45, 0.50)], n=6, box=0.4) + lathe("glassw", [(-0.45, 0.44), (0.42, 0.62)], n=6, box=0.8) + lathe("iron", [(0.40, 0.74), (0.50, 0.76), (0.86, 0.34), (0.96, 0.30), (1.10, 0.12), (1.36, 0.03)], n=6, box=0.7) + blob("trim", (0, 1.36, 0), 0.09, seg=(3, 5), box=0)
        for i in range(6):
            a = 60 * i
            g = g + limb("iron", [(sn(a) * 0.46, -0.46, cs(a) * 0.46), (sn(a) * 0.65, 0.42, cs(a) * 0.65)], 0.045, n=4, box=0)
        return g.scale(k_)
    m.add(J, limb("iron", [p + A((0, -1.05, 0.05)), p + A((0, -0.45, 0))], [0.12, 0.09], n=6, box=0.3) + lamp(0.92).move(*(p + A((0, 0.15, 0)))) + both_(lambda s: slit("flame_", p + A((s * 0.20, 0.24, -0.20)), 0.26, 0.20, s * 18, -0.03)) + X.fire(p + A((0, -0.18, 0.05)), 0.72, 0.30, 4, slot="flame_", core="core"))
    m.add(J, join([blob("scarf", p + A((sn(a) * 0.34, -0.72, 0.03 - cs(a) * 0.30)), (0.20, 0.16, 0.18), seg=(3, 6), box=0.1) for a in range(0, 360, 60)]) + limb("scarf", [p + A((0.28, -0.72, 0.2)), p + A((0.55, -1.2, 0.62)), p + A((0.50, -1.9, 0.95))], [(0.16, 0.06), (0.20, 0.05), (0.24, 0.03)], n=5, sq=0, box=0.3), gear=True)
    m.add(J, limb("iron", [p + A((-0.62, 1.05, 0)), p + A((0.62, 1.05, 0))], 0.045, n=4, box=0.2) + both_(lambda s: blob("trim", p + A((s * 0.66, 1.05, 0)), 0.08, seg=(3, 5), box=0)), gear=True)
    # the pole with its hook and wick, and a ladder longer than he is
    hold(m, limb("wood", [(0, -2.0, 0), (0, 4.2, 0)], [0.07, 0.06], n=6, box=0.8) + limb("iron", [(0, 4.1, 0), (0, 4.75, 0), (0, 5.05, -0.35), (0, 4.85, -0.68), (0, 4.55, -0.55)], [0.07, 0.06, 0.05, 0.05, 0.02], n=5, box=0.4) + ring("trim", (0, 4.1, 0), 0.10, 0.035, n=7, box=0) + X.fire((0, 5.0, 0.0), 0.75, 0.26, 4, slot="flame_", core="core"), tilt=6, out=7)
    z = 0.62
    L = both_(lambda s: limb("wood2", [(s * 0.40, 0.35, z), (s * 0.30, 6.1, z + 0.45)], [0.075, 0.065], n=5, box=0.6)) + join([limb("wood", [(-0.39 + 0.01 * i, 0.75 + 0.60 * i, z + 0.05 * i), (0.39 - 0.01 * i, 0.75 + 0.60 * i, z + 0.05 * i)], 0.05, n=5, box=0.1) for i in range(9)])
    m.add("Torso", L.turn(rotm("z", 13), at=(0, 2.6, z)), gear=True)
    lantern_on(m, "Torso", A((-0.55, 2.05, -0.35)), 0.9, frame="iron", glow="flame_", name="Lure")
    # (hurt: the glass is gone, and it is not a small flame)
    m.add(J, join([X.fire(p + A((sn(a) * 0.42, 0.0, -cs(a) * 0.42)), 1.9, 0.44, 4, slot="flame_", core="core", seed=i) for i, a in enumerate(range(0, 360, 60))]) + X.fire(p + A((0, 0.2, 0)), 2.7, 0.6, 5, slot="glow", core="core"), phase=2, gear=True)
    orbit(m, 5, 1.7, lambda q, i, a: lamp(0.42).move(*q) + blob("flame_", q, (0.13, 0.17, 0.13), seg=(3, 5), box=0), y=3.7, phase=2)
    rage(m, "glow", back=None, eyes_=False)
    return m


# ── the eclipse ──────────────────────────────────────────────────────────────
@design("tb_eclipse")
def _(k):
    """a sun with its light put out, still keeping time"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), black=(20, 16, 30), corona=(255, 196, 96), corona2=(255, 128, 62), white=(255, 246, 222), brass=(206, 154, 78), brass2=(132, 94, 56), trim=(246, 210, 122), glow=(255, 206, 120), moon=(178, 178, 196), moon2=(128, 128, 150), dark=(30, 24, 38), eye=(255, 240, 200), rune=(255, 222, 150))
    m.id, m.kind = k["id"], k
    m.glow |= {"corona", "corona2", "white"}
    o = A((0, 4.35, 0))
    m.joint("Torso", None, o)
    F = m.F
    m.add("Torso", blob("black", o, (1.25, 1.25, 0.95), seg=(9, 14), box=1.6))
    # its fire shows only round the edge
    for i in range(16):
        a = 22.5 * i
        L = (1.05, 0.55, 0.80, 0.50)[i % 4]
        d, u = A((sn(a), cs(a), 0)), A((cs(a), -sn(a), 0))
        m.add("Torso", plate("corona" if i % 2 else "corona2", [(-0.26, 0), (0.26, 0), (0.20, L * 0.45), (0.02, L), (-0.16, L * 0.5)], o + d * 1.16 + A((0, 0, 0.12)), u, d, 0.06, 0.03, box=0.6), gear=True)
    m.add("Torso", ring("white", o + A((0, 0, 0.05)), 1.25, 0.07, n=22, axis=(0, 0, 1), box=0.1))
    # half a face: one long eye, a seam of light for the other
    m.add("Torso", slit("corona2", o + A((0.02, 0.18, -0.93)), 1.20, 0.44, 0, 0.10) + slit("white", o + A((0.02, 0.18, -0.98)), 0.92, 0.26, 0, 0.06) + blob("black", o + A((0.05, 0.18, -1.02)), (0.10, 0.17, 0.06), seg=(4, 6), box=0) + limb("corona", [o + A((-0.42, -0.55, -0.80)), o + A((0, -0.68, -0.84)), o + A((0.42, -0.55, -0.80))], [0.02, 0.05, 0.02], n=5, box=0))
    F.update(headc=o, headr=0.95, chest=o)
    # the dial it was hung in: twelve hours, one great hand
    for i, (R, ax, sl) in enumerate(((2.35, (0, 0, 1), "brass"), (2.85, (0.35, 1, 0.1), "brass2"), (3.20, (1, 0.45, 0), "brass"))):
        J = "Tumble%d" % (i + 1)
        m.joint(J, "Torso", o)
        m.add(J, ring(sl, o, R, 0.12 if i == 0 else 0.075, n=26, axis=ax, box=0.5, w=0.20 if i == 0 else None))
        if i == 0:
            for h_ in range(12):
                a = 30 * h_
                p = o + A((sn(a) * R, cs(a) * R, 0))
                m.add(J, block("trim", p, (0.14, 0.52 if h_ % 3 == 0 else 0.30, 0.26), 0.03, rotm("z", -a), box=0.1), gear=True)
        else:
            m.add(J, blob("trim", o + basis(unit(A(ax))) @ A((R, 0, 0)), 0.20, seg=(4, 6), box=0.1) + blob("trim", o - basis(unit(A(ax))) @ A((R, 0, 0)), 0.20, seg=(4, 6), box=0.1), gear=True)
    m.joint("Whirl1", "Torso", o)
    m.add("Whirl1", plate("trim", [(-0.10, 0.9), (0.10, 0.9), (0.14, 1.5), (0.36, 1.85), (0.0, 3.35), (-0.36, 1.85), (-0.14, 1.5)], o + A((0, 0, -0.62)), (1, 0, 0), UP, 0.08, 0.03, box=0.6) + plate("brass", [(-0.09, 0.9), (0.09, 0.9), (0.20, 1.6), (0, 2.15), (-0.20, 1.6)], o + A((0, 0, -0.62)), (cs(125), -sn(125), 0), (sn(125), cs(125), 0), 0.08, 0.03, box=0.3), gear=True)
    # the moon that did it, and two that watched
    for i, (R, a, r_, y) in enumerate(((2.15, 78, 0.42, 0.9), (2.7, 165, 0.30, -0.6), (2.5, 285, 0.24, 0.3))):
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", o)
        p = o + A((sn(a) * R, y, -cs(a) * R))
        m.add(J, blob("moon", p, r_, seg=(6, 9), box=0.6) + join([blob("moon2", p + A((sn(q) * r_ * 0.75, r_ * 0.3 * cs(q * 2), -cs(q) * r_ * 0.75)), r_ * 0.35, seg=(3, 6), box=0) for q in (20, 130, 250)]))
    # its weight hangs below: chain, bob, a point over the floor
    s0 = o - A((0, 1.2, 0))
    m.joint("Sway1", "Torso", s0)
    m.add("Sway1", limb("brass2", [s0, s0 - A((0, 1.75, 0))], 0.07, n=5, box=0.4) + lathe("brass", [(-0.12, 0.42), (0, 0.50), (0.12, 0.42)], n=12, R=rotm("x", 90), at=s0 - A((0, 1.95, 0)), box=0.5) + blob("corona", s0 - A((0, 1.95, 0.14)), (0.24, 0.24, 0.06), seg=(3, 8), box=0) + spike("trim", s0 - A((0, 2.35, 0)), s0 - A((0, 2.95, 0)), 0.14, n=6, box=0.2))
    # (hurt: totality: the ring burns twice as far)
    for i in range(20):
        a = 18 * i + 9
        L = (2.3, 1.2, 1.7)[i % 3]
        d, u = A((sn(a), cs(a), 0)), A((cs(a), -sn(a), 0))
        m.add("Torso", plate("white" if i % 3 == 0 else "corona2", [(-0.20, 0), (0.20, 0), (0.12, L * 0.5), (0.0, L), (-0.12, L * 0.5)], o + d * 1.10 + A((0, 0, 0.22)), u, d, 0.05, 0.02, box=0.3), phase=2, gear=True)
    m.add("Torso", join([bolt("corona", [o + A((sn(a) * 0.35, cs(a) * 0.35, -0.93)), o + A((sn(a + 14) * 0.75, cs(a + 14) * 0.75, -0.80)), o + A((sn(a - 6) * 1.10, cs(a - 6) * 1.10, -0.48))], 0.07, 0.05) for a in range(0, 360, 60)]), phase=2, gear=True)
    return m


@design("mid_eclipse")
def _(k):
    """the Eleventh Hour: a clock that has been one minute from ringing since the light went"""
    m = mk.new(dict(k, id=k["boss"]["kind"]), brass=(196, 146, 76), brass2=(126, 90, 56), face=(34, 32, 56), moon=(206, 208, 226), white=(255, 244, 214), trim=(240, 202, 112), dark=(36, 28, 40), metal=(128, 132, 148), glow=(255, 168, 78), hand=(28, 24, 36), eye=(255, 190, 96), glassw=(220, 236, 240), red=(196, 56, 52), wood=(96, 66, 50))
    m.id, m.kind = k["id"], k
    o = A((0, 2.95, 0))
    m.joint("Torso", None, o)
    F = m.F
    z = -0.70
    m.add("Torso", lathe("brass2", [(-0.55, 1.35), (-0.40, 1.62), (0.40, 1.62), (0.52, 1.50)], n=18, R=rotm("x", -90), at=o, box=1.8) + lathe("brass", [(0.34, 1.70), (0.60, 1.70), (0.66, 1.52)], n=18, R=rotm("x", -90), at=o, box=0.6) + lathe("face", [(0.58, 1.46), (0.70, 1.44)], n=18, R=rotm("x", -90), at=o, box=0.2))
    # eleven lights lit, and a socket where the twelfth goes
    for i in range(12):
        a = 30 * i
        p = o + A((sn(a) * 1.18, cs(a) * 1.18, z - 0.06))
        m.add("Torso", lathe("trim", [(0, 0.17), (0.06, 0.16)], n=8, R=rotm("x", -90), at=p, box=0) + blob("hand" if i == 0 else "glow", p - A((0, 0, 0.05)), (0.12, 0.12, 0.05), seg=(3, 6), box=0))
    m.add("Torso", blob("glow", o + A((0, 1.18, z - 0.12)), (0.22, 0.22, 0.08), seg=(4, 8), box=0), phase=2, gear=True)
    # the eye of it: a sun with the dark nearly over it
    m.add("Torso", blob("eye", o + A((0.07, 0.05, z - 0.02)), (0.66, 0.66, 0.08), seg=(4, 14), box=0) + blob("hand", o + A((-0.05, -0.02, z - 0.08)), (0.60, 0.60, 0.08), seg=(4, 14), box=0))
    F.update(headc=o + A((0, 0.1, z)), headr=0.8, chest=o)
    m.joint("Whirl1", "Torso", o + A((0, 0, z)))
    c = o + A((0, 0, z - 0.17))
    m.add("Whirl1", blob("trim", c, (0.14, 0.14, 0.08), seg=(4, 8), box=0) + plate("trim", [(-0.05, -0.25), (0.05, -0.25), (0.06, 0.65), (0.17, 0.80), (0, 1.12), (-0.17, 0.80), (-0.06, 0.65)], c, (cs(-30), -sn(-30), 0), (sn(-30), cs(-30), 0), 0.03, 0.01, box=0.1), gear=True, until=2)
    m.add("Whirl1", plate("white", [(-0.04, -0.3), (0.04, -0.3), (0.04, 1.36), (-0.04, 1.36)], c - A((0, 0, 0.04)), (cs(-6), -sn(-6), 0), (sn(-6), cs(-6), 0), 0.03, 0.01, box=0.1), gear=True, until=2)
    m.add("Whirl1", plate("glow", [(-0.09, -0.3), (0.09, -0.3), (0.09, 0.9), (0.24, 1.05), (0, 1.55), (-0.24, 1.05), (-0.09, 0.9)], c, (1, 0, 0), UP, 0.04, 0.01, box=0.1), phase=2, gear=True)
    # the moon that is doing it, a sickle over the top of the dial, stars hung on its points
    P = [o + A((sn(q) * (2.05 + 0.25 * abs(q) / 100), 0.25 + cs(q) * 2.05, 0.1)) for q in range(-105, 106, 15)]
    m.add("Torso", limb("moon", P, [0.03 + 0.34 * math.cos(math.radians(q * 0.84)) for q in range(-105, 106, 15)], n=6, box=1.0) + join([gem("glow", q - A((0, 0.42, 0)), 0.16, 0.42, n=4, box=0.1) + limb("trim", [q, q - A((0, 0.3, 0))], 0.025, n=4, box=0) for q in (P[0], P[-1])]))
    # arms: two weights on chains, dropped like fists
    sh = o + A((1.72, 0.15, 0))
    m.jpair("Arm", "Torso", sh)
    e = sh + A((0.62, -0.75, -0.10))
    w = sh + A((0.62, -1.75, -0.35))
    m.pair("Arm", cog("brass", sh, 0.50, 9, 0.20, (1, 0, 0)) + limb("metal", [sh, e, w], [0.15, 0.13, 0.12], n=6, box=0.6) + blob("trim", e, 0.22, seg=(4, 7), box=0.2) + lathe("brass2", [(-0.62, 0.36), (-0.55, 0.42), (0.45, 0.42), (0.55, 0.30), (0.70, 0.12)], n=10, at=w - A((0, 0.35, 0)), box=1.0) + join([lathe("trim", [(q - 0.06, 0.45), (q + 0.06, 0.45)], n=10, at=w - A((0, 0.35, 0)), box=0) for q in (-0.38, 0.28)]))
    F.update(grip=w - A((0, 0.4, 0)), hand=w - A((0, 0.4, 0)), handJ="Arm")
    # gears for a halo, a case for a pendulum, two short feet it does not use
    for i, (x, y, r_) in enumerate(((0, 0.2, 2.15), (1.05, 1.0, 0.85), (-1.15, -0.75, 0.95))):
        J = "Tumble%d" % (i + 1)
        p = o + A((x, y, 0.72 + 0.12 * i))
        m.joint(J, "Torso", p)
        m.add(J, cog("brass" if i else "metal", p, r_, 16 if i == 0 else 9, 0.12, (0, 0, 1)), gear=True)
    s0 = o - A((0, 1.55, 0))
    m.joint("Sway1", "Torso", s0)
    m.add("Sway1", limb("trim", [s0 + A((0, 0.2, 0)), s0 - A((0, 0.75, 0))], 0.06, n=5, box=0.3) + plate("metal", [(-0.12, 0), (0.12, 0), (0.35, -0.30), (1.05, -0.10), (0.92, -0.62), (0.45, -0.98), (0, -1.08), (-0.45, -0.98), (-0.92, -0.62), (-1.05, -0.10), (-0.35, -0.30)], s0 - A((0, 0.62, 0)), (1, 0, 0), UP, 0.09, 0.05, edge="trim", edge_w=0.12, box=0.7) + blob("glow", s0 - A((0, 1.05, 0.10)), (0.17, 0.17, 0.05), seg=(3, 8), box=0))
    # (hurt: it strikes: springs out, and light where the works were)
    for i, a in enumerate((25, 80, 140, 215, 285, 330)):
        d = A((sn(a), cs(a), 0))
        p = o + d * 1.55
        P = [p + d * (0.12 * q) + A((cs(q * 90) * 0.16 * cs(a), -cs(q * 90) * 0.16 * sn(a), sn(q * 90) * 0.16)) for q in range(13)]
        m.add("Torso", limb("metal", P, 0.045, n=4, sq=0, box=0.1) + blob("glow", P[-1], 0.15, seg=(3, 6), box=0), phase=2, gear=True)
    m.add("Torso", join([bolt("glow", [c + A((sn(a) * 0.3, cs(a) * 0.3, 0.05)), c + A((sn(a + 12) * 0.8, cs(a + 12) * 0.8, 0.05)), c + A((sn(a - 5) * 1.42, cs(a - 5) * 1.42, 0.05))], 0.07, 0.05) for a in (15, 75, 130, 200, 255, 320)]) + join([X.fire(o + A((s * 0.98, 2.0, 0.1)), 1.5, 0.48, 4, slot="glow", core="white") for s in (1, -1)]), phase=2, gear=True)
    return m


# ── the still sea ────────────────────────────────────────────────────────────
@design("tb_glasssea")
def _(k):
    """the Moon's Own Fish: what the still sea shows is not a reflection"""
    m = body(k, skin=(150, 156, 184), skin2=(204, 208, 226), fin=(122, 150, 200), glow=(222, 232, 255), mouth=(38, 34, 62), bone=(246, 246, 255), dark=(26, 26, 46), crater=(112, 116, 146), rim=(214, 218, 236), moon=(244, 244, 255), trim=(168, 190, 240), eye=(214, 230, 255), star=(255, 250, 220))
    m.glow |= {"moon", "star"}
    broad(m, 1.18, 1.05, 1.15)
    bare(m)
    t = trunk(m)
    for j, n, want in ((t, 9, lambda p, d: d[1] * 0.7 + abs(d[0]) * 0.8 + d[2] * 0.2), ("Head", 4, lambda p, d: d[1] + abs(d[0]) * 0.5)):
        for i, (p, d) in enumerate(skin(m, j, n, want, 4, 0.55)):
            q = 0.34 - 0.05 * (i % 4)
            R = basis(d)
            m.add(j, lathe("rim", [(-0.08, q * 1.2), (0.07, q * 0.95), (0.05, q * 0.75)], n=9, R=R, at=p, box=0.2) + lathe("crater", [(0.0, q * 0.80), (0.055, q * 0.78)], n=9, R=R, at=p, box=0), gear=True)
    lo, hi = box(m, t)
    # a halo of thin ice round the whole of it; fins like a tide; a crescent for a lure
    o = A((0, (lo[1] + hi[1]) / 2 + 0.25, 0.55))
    m.joint("Tumble1", t, o)
    R = max(hi[0], (hi[1] - lo[1]) / 2) + 1.15
    m.add("Tumble1", ring("trim", o, R, 0.07, n=26, axis=(0, 0.25, 1), box=0.2, w=0.20) + join([gem("moon", o + basis(unit(A((0, 0.25, 1)))) @ A((sn(a) * R, 0, cs(a) * R)), 0.13, 0.34, n=4, box=0) for a in range(0, 360, 45)]), gear=True)
    lu = A(m.joints["Lure"]["at"]) if "Lure" in m.joints else A((0, hi[1], -0.8))
    if "Lure" in m.joints:
        m.pieces = [p for p in m.pieces if p[0] != "Lure"]
    else:
        m.joint("Lure", "Head", lu)
    P = [lu, lu + A((0, 1.15, 0.15)), lu + A((0, 1.75, -0.75)), lu + A((0, 1.45, -1.65))]
    m.add("Lure", limb("skin", P, [0.15, 0.11, 0.08, 0.05], n=6, box=0.4) + limb("trim", [P[-1], P[-1] - A((0, 0.45, 0))], 0.03, n=4, box=0) + arc("moon", P[-1] - A((0, 1.05, 0)), 0.60, 25, 335, (0.02, 0.09, 0.15, 0.20, 0.22, 0.22, 0.20, 0.15, 0.09, 0.05, 0.02), 10) + gem("star", P[-1] - A((0, 1.05, 0)), 0.14, 0.30, n=5, box=0))
    for s in (1, -1):
        J = "Arm" + ("R" if s > 0 else "L")
        a0 = A(m.joints[J]["at"])
        m.add(J, join([plate("fin", [(0, -0.12), (1.15 - 0.18 * i, -0.26), (1.65 - 0.25 * i, 0), (1.05 - 0.15 * i, 0.14), (0, 0.12)], a0 + A((s * 0.15, 0.05 - 0.12 * i, 0.10 + 0.10 * i)), unit(A((s, 0.45 - 0.38 * i, 0.55))), unit(A((0, 0.3, -1))), 0.03, 0.02, edge="glow", edge_w=0.05, box=0.4) for i in range(4)]), gear=True)
    for i in range(6):
        b = A((0, hi[1] - 0.25 - 0.05 * i * i * 0.5, -0.45 + 0.42 * i))
        m.add(t, plate("fin", [(-0.20, 0), (0.24, 0), (0.42, 0.95 - 0.08 * i), (0.05, 0.62)], b, (0, 0, 1), UP, 0.04, 0.02, edge="glow", edge_w=0.05, box=0.4), gear=True)
    # (hurt: it is full)
    m.add("Lure", blob("moon", P[-1] - A((0, 1.05, 0)), 0.62, seg=(6, 10), box=0.3), phase=2, gear=True)
    cracks(m, t, "glow", 9, 1.6, 0.12, lambda p, d: d[1] * 0.5 + abs(d[0]), 5)
    erupt(m, t, ("moon", "trim"), 8, 1.3, 0.32, "crystal", BACK, 5)
    orbit(m, 6, R + 0.35, lambda p, i, a: blob("rim", p, 0.20 + 0.06 * (i % 3), seg=(4, 6), jag=0.1, seed=i + 1, box=0.3) + blob("glow", p + A((0, 0.05, -0.12)), 0.12, seg=(3, 5), box=0), y=o[1], phase=2)
    return m


@design("mid_glasssea")
def _(k):
    """the Last Helmsman: the ship sank under it, so it wears her"""
    m = body(k, skin=(108, 134, 120), skin2=(196, 196, 158), shell=(124, 84, 58), shell2=(90, 60, 46), deck=(186, 146, 98), wood=(110, 76, 54), sail=(226, 218, 200), trim=(232, 188, 92), iron=(88, 92, 108), rope=(178, 154, 112), lamp=(255, 220, 136), glow=(168, 220, 255), white=(240, 238, 230), navy=(44, 58, 96), stripe=(188, 62, 60), dark=(26, 22, 26))
    m.glow |= {"lamp"}
    t = trunk(m)
    m.pieces = [p for p in m.pieces if not (p[0] == t and (p[4] or set(p[1].s) & {"leaf", "moss", "stone", "wood"}))]
    lo, hi = box(m, t)
    y = 2.05
    # hull: planked sides flaring over the shell, a deck, rails, ports
    for s in (1, -1):
        for q in range(3):
            P = [A((s * (1.62 + 0.16 * q), y - 0.62 + 0.36 * q, z)) * A((1 - 0.32 * max(0, (-z - 0.9) / 1.6) ** 2 * 1.6, 1, 1)) for z in (1.85, 0.9, 0, -0.9, -1.75, -2.35)]
            m.add(t, limb("wood" if q % 2 else "shell", P, (0.13, 0.20), n=4, box=0.8), gear=True)
        for z in (-0.95, 0, 0.95):
            p = A((s * 1.86, y - 0.28, z))
            m.add(t, cannon(0.75, 0.13, "iron", "trim").turn(rotm("y", -s * 90)).move(*p), gear=True)
        m.add(t, limb("trim", [A((s * 2.0, y + 0.85, 1.95)), A((s * 1.95, y + 0.55, 0.9)), A((s * 1.95, y + 0.50, -0.6)), A((s * 1.45, y + 0.65, -1.8)), A((s * 0.15, y + 1.0, -2.75))], 0.08, n=5, box=0.4) + join([limb("wood", [A((s * 1.92, y + 0.20, z)), A((s * 1.96, y + 0.55, z))], 0.05, n=4, box=0) for z in (-0.9, -0.3, 0.3, 0.9, 1.5)]), gear=True)
    m.add(t, plate("deck", [(-1.80, 1.95), (1.80, 1.95), (1.85, 0), (1.65, -1.2), (0.95, -2.2), (0, -2.65), (-0.95, -2.2), (-1.65, -1.2), (-1.85, 0)], (0, y + 0.10, 0), (1, 0, 0), (0, 0, 1), 0.14, 0.03, box=1.2) + block("wood", (0, y + 0.55, 1.65), (3.4, 0.95, 0.95), 0.08, box=1.0) + block("deck", (0, y + 1.06, 1.65), (3.5, 0.12, 1.05), 0.03, box=0.1) + join([block("lamp", (-1.1 + 0.73 * i, y + 0.60, 2.13), (0.36, 0.40, 0.05), 0.03, box=0) for i in range(4)]), gear=True)
    # mast and torn sail, wheel aft where a helmsman stood, a lamp at the stern
    b = A((0.1, y + 0.1, 0.05))
    m.add(t, limb("wood", [b, b + A((0.15, 4.3, 0.1))], [0.17, 0.09], n=7, box=1.0) + limb("wood", [b + A((-1.75, 3.35, 0)), b + A((2.0, 3.55, 0.1))], 0.08, n=6, box=0.5) + limb("wood", [b + A((-1.35, 1.35, -0.1)), b + A((1.5, 1.5, 0))], 0.07, n=6, box=0.3) + lathe("wood", [(3.72, 0.30), (3.78, 0.42), (4.05, 0.44)], n=9, at=b + A((0.13, 0, 0.1)), box=0.4), gear=True)
    for i in range(5):
        x = -1.35 + 0.72 * i
        L = (1.95, 1.75, 1.95, 1.45, 1.05)[i]
        m.add(t, plate("stripe" if i % 2 else "sail", [(-0.37, 0), (0.37, 0), (0.37, -L * 0.8), (0.12, -L), (-0.10, -L * 0.86), (-0.37, -L * 0.95)], b + A((x, 3.38 + 0.05 * i, -0.10 - 0.20 * (1 - abs(i - 2) / 2))), (1, 0.05, 0), (0, 1, 0.05 - 0.03 * i), 0.04, 0.01, box=0.6), gear=True)
    p = A((0, y + 1.75, 1.05))
    m.joint("Whirl1", t, p)
    m.add("Whirl1", ring("wood", p, 0.52, 0.07, n=14, axis=(0, 0, 1), box=0.3) + join([limb("trim", [p, p + A((sn(a) * 0.80, cs(a) * 0.80, 0))], [0.05, 0.045], n=4, box=0) for a in range(0, 360, 45)]) + blob("trim", p, 0.13, seg=(4, 6), box=0), gear=True)
    m.add(t, limb("wood", [p - A((0, 0.75, -0.15)), p + A((0, 0, 0.10))], 0.12, n=6, box=0.2), gear=True)
    lantern_on(m, t, A((-1.55, y + 2.4, 2.15)), 1.6, frame="trim", glow="lamp", name="Sway1")
    m.add(t, limb("iron", [(-1.55, y + 1.1, 2.0), (-1.55, y + 2.4, 2.15)], 0.05, n=5, box=0.1), gear=True)
    # his cap, his pipe
    c, r, J = hr_(m)
    m.add(J, (lathe("navy", [(0.45, 0.70), (0.62, 0.74), (0.90, 0.92), (1.05, 0.85), (1.10, 0.3)], n=11, box=0.7) + lathe("trim", [(0.46, 0.73), (0.60, 0.76)], n=11, box=0) + plate("dark", [(-0.62, 0), (0.62, 0), (0.45, 0.42), (-0.45, 0.42)], (0, 0.50, -0.62), (1, 0, 0), (0, -0.25, -1), 0.05, 0.02, box=0.1)).scale(r).move(*(c + A((0, 0.02, 0.12)))) + (limb("wood", [(0.15, -0.35, -1.25), (0.35, -0.45, -1.7)], 0.06, n=5, box=0) + lathe("wood", [(0, 0.12), (0.30, 0.17)], n=7, at=(0.36, -0.48, -1.72), box=0.1) + blob("lamp", (0.36, -0.18, -1.72), 0.11, seg=(3, 5), box=0)).scale(r).move(*c), gear=True)
    # (hurt: she is under sail again)
    for i in range(5):
        x = -1.35 + 0.72 * i
        m.add(t, plate("glow", [(-0.37, 0), (0.37, 0), (0.37, -2.0), (0, -2.2), (-0.37, -2.0)], b + A((x, 3.36 + 0.05 * i, -0.30 - 0.35 * (1 - abs(i - 2) / 2))), (1, 0.05, 0), (0, 1, 0.12), 0.03, 0.01, box=0.2), phase=2, gear=True)
    m.add(t, join([X.fire((sn(a) * 1.8, y + 0.7, -cs(a) * 1.9), 1.2, 0.36, 3, slot="glow", core="white") for a in range(20, 380, 45)]), phase=2, gear=True)
    return m


# ── the silent choir ─────────────────────────────────────────────────────────
def stoneface(p, k, slot="stone", dark="dark", lit=None):
    """a stone head with its mouth open"""
    g = blob(slot, (0, 0, 0), (0.52, 0.72, 0.42), seg=(6, 9), box=0.6) + blob(dark, (0, -0.32, -0.36), (0.17, 0.25, 0.10), seg=(4, 7), box=0) + both_(lambda s: blob(dark, (s * 0.19, 0.12, -0.36), (0.12, 0.07, 0.06), seg=(3, 6), box=0)) + spike(slot, (0, 0.20, -0.36), (0, -0.05, -0.56), 0.10, n=4, box=0) + ring(slot, (0, -0.32, -0.38), 0.21, 0.05, n=8, axis=(0, 0, 1), box=0)
    if lit:
        g = g + blob(lit, (0, -0.32, -0.42), (0.13, 0.20, 0.07), seg=(4, 6), box=0) + both_(lambda s: blob(lit, (s * 0.19, 0.12, -0.41), (0.08, 0.04, 0.04), seg=(3, 5), box=0))
    return g.scale(k).move(*p)


@design("tb_choir")
def _(k):
    """the Conductor: an organ on his back, a baton like a rapier, and nobody has breathed since he raised it"""
    m = body(k, cloth=(34, 32, 44), cloth2=(24, 22, 32), pale=(206, 204, 212), trim=(226, 188, 104), pipe=(196, 200, 214), pipe2=(156, 134, 92), stone=(178, 176, 186), white=(244, 242, 246), hair=(232, 232, 240), glow=(188, 214, 255), wood=(88, 60, 52), wood2=(64, 44, 42), dark=(22, 20, 28), eye=(206, 226, 255), leather=(26, 24, 32), blush=(160, 158, 172))
    drop(m)
    c, r, J = hr_(m)
    bare(m)
    m.scaled(1.0)
    # wild hair, a high white collar, a coat with tails to the floor
    for i in range(13):
        a = 65 + 230 / 12 * i
        m.add(J, tuft("hair", c + A((sn(a) * 0.36, 0.22, -cs(a) * 0.34)), (sn(a) * 1.0, 0.75 - 0.25 * (i % 2), -cs(a) * 0.9 + 0.35), 0.95 + 0.35 * (i % 3), 0.32, 0.2, thick=0.45), gear=True)
    m.add("Torso", both_(lambda s: plate("white", [(0, 0), (0.42, 0.05), (0.52, 0.55), (0.10, 0.35)], (s * 0.03, 3.38, -0.40), (s, 0, 0.35), (0, 1, 0.15), 0.04, 0.02, box=0.2) + plate("white", [(0, 0), (0.24, 0.16), (0.24, -0.16)], (s * 0.02, 3.30, -0.50), (s, 0, 0), UP, 0.05, 0.02, box=0) + plate("cloth", [(-0.28, 0), (0.30, 0), (0.42, -1.5), (0.12, -2.35), (-0.18, -1.6)], (s * 0.42, 1.95, 0.42), (1, 0, 0), (0, 1, -0.22), 0.06, 0.03, edge="trim", edge_w=0.05, box=0.6)) + gem("glow", (0, 3.30, -0.56), 0.08, 0.14, n=5, box=0), gear=True)
    shoulders(m, lambda q: plate("trim", [(-0.32, -0.12), (0.42, -0.12), (0.50, 0.06), (-0.25, 0.14)], (0.10, 0.36, 0), (1, -0.15, 0), (0, 0, 1), 0.08, 0.03, box=0.3) + join([limb("trim", [(0.10 + 0.12 * i, 0.32, -0.12 + 0.08 * i), (0.14 + 0.12 * i, -0.05, -0.12 + 0.08 * i)], 0.03, n=4, box=0) for i in range(4)]))
    # the organ: eleven pipes, the tallest in the middle, their mouths cut toward you
    z = 0.95
    m.add("Torso", block("wood", (0, 2.35, z), (3.9, 0.85, 0.85), 0.08, box=0.9) + block("trim", (0, 2.82, z), (4.0, 0.12, 0.95), 0.03, box=0) + block("trim", (0, 1.90, z), (4.0, 0.12, 0.95), 0.03, box=0) + both_(lambda s: plate("wood2", [(-0.2, 0), (0.2, 0), (0.45, 1.3), (0.10, 2.3), (-0.2, 1.9)], (s * 1.95, 2.35, z), (s, 0, 0), UP, 0.14, 0.04, edge="trim", edge_w=0.06, box=0.5)), gear=True)
    for i in range(11):
        q = abs(i - 5)
        h_ = 4.3 - 0.52 * q + (0.35 if i % 2 else 0)
        w = 0.17 - 0.008 * q
        p = A((-1.62 + 0.324 * i, 2.75, z - 0.12 + 0.03 * q))
        m.add("Torso", lathe("pipe" if i % 2 == 0 else "pipe2", [(0, w * 0.45), (0.35, w), (h_ - 0.08, w), (h_, w * 1.15), (h_ + 0.04, w * 0.7)], n=8, at=p, box=0.7) + block("dark", p + A((0, 0.62, -w)), (w * 1.1, 0.16, 0.06), 0, box=0) + spike("trim", p + A((0, 0.72, -w - 0.01)), p + A((0, 1.02, -w + 0.02)), w * 0.7, n=4, flat=0.3, box=0), gear=True)
    # the baton; a hand held up for silence is the other one
    hold(m, limb("white", [(0, -0.15, 0), (0, 2.9, 0)], [0.06, 0.02], n=6, box=0.6) + blob("wood", (0, -0.25, 0), (0.12, 0.22, 0.12), seg=(4, 6), box=0.2) + gem("glow", (0, 2.95, 0), 0.10, 0.26, n=5, box=0.1), tilt=40, out=18)
    # his singers
    orbit(m, 4, 2.45, lambda p, i, a: stoneface(p, 0.72), y=3.2)
    # (hurt: they sing)
    for i in range(11):
        q = abs(i - 5)
        h_ = 4.3 - 0.52 * q + (0.35 if i % 2 else 0)
        m.add("Torso", X.fire((-1.62 + 0.324 * i, 2.70 + h_, z - 0.12), 1.25 - 0.08 * q, 0.26, 3, slot="glow", core="white", seed=i), phase=2, gear=True)
    for i in range(4):
        J2 = "Orb%d" % (i + 1)
        a = 90 * i + 18
        p = mid(m, "Torso") * A((0, 0, 0)) + A((sn(a) * 2.45, 3.2 + 0.15 * 2.45 * sn(a * 2 + 40), -cs(a) * 2.45))
        m.add(J2, blob("glow", p + A((0, -0.23, -0.34)), (0.20, 0.26, 0.14), seg=(4, 6), box=0.1) + limb("glow", [p + A((0, -0.23, -0.4)), p + A((0.1, -0.15, -0.9)), p + A((-0.1, 0.05, -1.35))], [0.13, 0.08, 0.02], n=5, box=0.1), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


@design("mid_choir")
def _(k):
    """the Page-Turner: the score is on its back, and it is never quick enough"""
    m = body(k, wood=(142, 108, 80), wood2=(104, 76, 58), pale=(226, 218, 204), paper=(244, 236, 214), paper2=(222, 208, 176), ink=(46, 40, 58), cover=(108, 38, 52), trim=(226, 186, 100), metal=(130, 134, 150), glow=(188, 214, 255), rope=(180, 156, 116), white=(248, 246, 250), quill=(236, 238, 246), candle=(246, 236, 212), flame_=(255, 196, 96))
    m.glow |= {"flame_"}
    drop(m)
    bare(m)
    c, r, J = hr_(m)
    # the book, open: two leaves wider than it is tall, lines on every page
    z = 0.95
    o = A((0, 3.55, z))
    m.add("Torso", limb("cover", [o + A((0, -1.75, 0.05)), o + A((0, 1.75, 0.05))], [0.24, 0.24], n=6, box=0.6), gear=True)
    for s in (1, -1):
        u = unit(A((s, 0.10, -0.30)))
        m.add("Torso", plate("cover", [(0, -1.75), (2.45, -1.75), (2.45, 1.75), (0, 1.75)], o + A((0, 0, 0.10)), u, UP, 0.10, 0.04, edge="trim", edge_w=0.10, box=1.2) + plate("paper2", [(0.05, -1.58), (2.28, -1.58), (2.28, 1.58), (0.05, 1.58)], o + A((0, 0, -0.02)), u, UP, 0.14, 0.03, box=0.3) + plate("paper", [(0.05, -1.50), (2.18, -1.55), (2.18, 1.52), (0.05, 1.50)], o + A((0, 0, -0.12)), u, UP, 0.05, 0.02, box=0), gear=True)
        for q in range(4):  # (staves, and what is on them)
            y = 1.15 - 0.75 * q
            f = o + A((0, y, -0.17))
            m.add("Torso", join([limb("ink", [f + u * 0.25 + A((0, 0.09 * i, 0)), f + u * 2.0 + A((0, 0.09 * i, 0))], 0.013, n=3, sq=0, box=0) for i in (-1, 0, 1)]) + join([blob("ink", f + u * (0.45 + 0.34 * i) + A((0, 0.09 * ((i * 7 + q * 3 + s) % 4 - 1.5), -0.02)), (0.07, 0.05, 0.03), seg=(3, 5), box=0) + limb("ink", [f + u * (0.51 + 0.34 * i) + A((0, 0.09 * ((i * 7 + q * 3 + s) % 4 - 1.5), -0.02)), f + u * (0.51 + 0.34 * i) + A((0, 0.09 * ((i * 7 + q * 3 + s) % 4 - 1.5) + 0.26, -0.02))], 0.014, n=3, sq=0, box=0) for i in range(5)]), gear=True)
        m.add("Torso", plate("paper", [(0, -1.4), (1.5, -1.25), (1.75, 0.2), (1.4, 1.5), (0, 1.4)], o + A((0, 0.05, -0.25)), unit(A((s * 0.55, 0.12, -0.85))), UP, 0.03, 0.01, bend=0.12, box=0.4), gear=True)
        # candles on the corners
        p = o + u * 2.35 + A((0, 1.80, 0))
        m.add("Torso", limb("candle", [p, p + A((0, 0.55, 0))], 0.11, n=7, box=0.2) + X.fire(p + A((0, 0.52, 0)), 0.42, 0.15, 3, slot="flame_", core="white") + lathe("trim", [(0, 0.22), (0.07, 0.24)], n=8, at=p, box=0), gear=True)
    # half-moon glasses, a cap with a tassel, a long nose for finding the place
    specs(m, "trim")
    onhead(m, block("ink", (0, 1.05, 0), (1.9, 0.10, 1.9), 0.02, rotm("y", 45), box=0.4) + lathe("ink", [(0.55, 0.90), (1.02, 0.84)], n=9, box=0.3) + limb("trim", [(0, 1.12, 0), (1.0, 1.14, -0.4), (1.12, 0.35, -0.45)], 0.035, n=4, box=0) + tuft("trim", (1.12, 0.40, -0.45), (0, -1, 0), 0.4, 0.18, 0, thick=0.6))
    # a quill longer than its arm, ink in the other hand; ribbons for bookmarks
    hold(m, limb("quill", [(0, -0.9, 0), (0, 0.4, 0), (0, 2.9, 0.25)], [0.03, 0.06, 0.03], n=5, box=0.4) + plate("quill", [(0, 0.5), (0.38, 0.95), (0.46, 1.9), (0.22, 2.7), (0, 3.05), (-0.20, 2.5), (-0.30, 1.6), (-0.22, 0.9)], (0, 0, 0.10), (0, 0.08, 1), UP, 0.04, 0.02, box=0.7) + spike("ink", (0, -0.85, 0), (0, -1.35, 0), 0.06, n=4, box=0.2), tilt=36, out=12)
    q = A(m.F["grip"]) * A((-1, 1, 1))
    m.add("ForeL", lathe("ink", [(-0.42, 0.24), (-0.30, 0.34), (0.05, 0.34), (0.16, 0.18), (0.26, 0.20)], n=9, at=q + A((0, -0.1, -0.1)), box=0.4) + ring("trim", q + A((0, 0.10, -0.1)), 0.22, 0.04, n=9, box=0), gear=True)
    for i, x in enumerate((-0.35, 0.05, 0.4)):
        m.add("Torso", limb(("cover", "trim", "glow")[i], [(x, 1.85, z), (x * 1.3, 0.95, z + 0.15), (x * 1.2, 0.35 + 0.15 * i, z + 0.05)], [(0.10, 0.03), (0.11, 0.03), (0.09, 0.02)], n=4, sq=0, box=0.1), gear=True)
    # (hurt: the pages come out)
    orbit(m, 8, 2.3, lambda p, i, a: plate("paper" if i % 2 else "glow", [(-0.36, -0.5), (0.36, -0.5), (0.36, 0.5), (-0.36, 0.5)], p, unit(A((cs(a), 0.2, sn(a)))), unit(A((0.25 * (i % 3 - 1), 1, 0.3))), 0.03, 0.01, bend=0.1, box=0.3), y=3.3, phase=2)
    m.add("Torso", join([gem("glow", o + A((s * (0.5 + 0.45 * i), 1.75 + 0.1 * i, -0.25)), 0.22, 1.1, n=5, R=rotm("z", -s * (12 + 8 * i)), box=0.2) for s in (1, -1) for i in range(4)]), phase=2, gear=True)
    rage(m, "glow", back=None)
    return m


# ── the dying star ───────────────────────────────────────────────────────────
@design("tb_dyingstar")
def _(k):
    """the last hour of a star, held together by the crust it is burning through"""
    m = body(k, stone=(44, 38, 48), skin=(255, 226, 170), dark=(24, 20, 28), flame=(255, 172, 84), flame2=(255, 236, 180), metal=(70, 60, 72), glow=(255, 250, 236), core=(255, 255, 250), eye=(255, 255, 240), red=(255, 92, 58), crust=(58, 48, 60), crust2=(84, 66, 74), trim=(255, 206, 120))
    m.glow |= {"core", "red", "flame", "flame2"}
    c0, r0 = A(m.F["headc"]), m.F["headr"]
    m.pieces = [p for p in m.pieces if p[0] not in ("Torso", "Head")]
    o = A((0, 2.75, 0))
    # the star
    m.add("Torso", blob("glow", o, 0.98, seg=(8, 12), box=1.4) + blob("flame2", o + A((0, 0, -0.02)), (1.06, 0.55, 1.06), seg=(5, 12), box=0) + spike("flame", o - A((0, 0.6, 0)), o - A((0, 2.35, 0.25)), 0.62, n=8, box=0.6) + spike("flame2", o - A((0, 0.6, 0.1)), o - A((0, 1.7, 0.30)), 0.42, n=7, box=0))
    # its crust: broken plates standing off it, the light between them
    n = 14
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        a = 137.5 * i + 40
        w = math.sqrt(1 - y * y)
        d = A((sn(a) * w, y, -cs(a) * w))
        if d[2] < -0.55 and abs(d[0]) < 0.55 and d[1] < 0.5:
            continue  # (open in front)
        R = basis(d)
        s = 0.62 + 0.16 * (i % 3)
        p = o + d * (1.12 + 0.12 * (i % 2))
        m.add("Torso", hull("crust" if i % 2 else "crust2", [p + R @ A((sn(q) * s * (0.8 + 0.25 * ((i + q // 60) % 3) / 2), 0.0 + (0.24 if e_ else -0.06), cs(q) * s * (0.8 + 0.2 * ((i * 2 + q // 60) % 3) / 2)) if not e_ else R @ A((0, 0, 0)) * 0 + A((sn(q) * s * 0.6, 0.22, cs(q) * s * 0.6))) for q in range(0, 360, 60) for e_ in (0, 1)], box=0.8), gear=True)
    # prominences: arcs of fire that leave and come back
    for i, (a, s) in enumerate(((35, 1), (-38, -1), (118, 1), (-122, -1))):
        d = A((sn(a), cs(a), 0.1))
        u = A((cs(a), -sn(a), 0))
        P = [o + d * 0.95 - u * 0.45, o + d * 1.75 - u * 0.62, o + d * 2.35, o + d * 1.75 + u * 0.62, o + d * 0.95 + u * 0.45]
        m.add("Torso", limb("flame" if i % 2 else "red", resample([A(p) for p in P], 9), [0.13, 0.12, 0.11, 0.10, 0.10, 0.10, 0.11, 0.12, 0.13], n=6, box=0.5), gear=True)
    # a head like the helm of whoever tried to hold it
    c = o + A((0, 1.75, -0.15))
    m.joints["Head"]["at"] = A((0, o[1] + 1.15, 0))
    m.F["headc"], m.F["headr"] = c, 0.52
    m.add("Head", blob("glow", c, (0.36, 0.42, 0.36), seg=(5, 8), box=0.4) + limb("flame2", [o + A((0, 0.8, 0)), c - A((0, 0.25, 0))], [0.32, 0.22], n=7, box=0.2) + hull("crust", [c + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.52, -0.05, -0.20), (0.48, 0.45, 0.25), (0.30, 0.62, -0.20), (0.56, -0.10, 0.35), (0.12, 0.40, -0.52))], box=0.8) + both_(lambda s: hull("crust2", [c + A((s * x, y, z)) for x, y, z in ((0.50, 0.0, -0.22), (0.55, 0.0, 0.25), (0.42, -0.62, -0.30), (0.20, -0.70, -0.42), (0.34, -0.05, -0.46))], box=0.4) + slit("core", c + A((s * 0.17, 0.02, -0.42)), 0.24, 0.12, s * 14, -0.03)))
    m.add("Head", join([spike("flame" if i % 2 else "flame2", c + A((sn(a) * 0.38, 0.42, 0.05 - cs(a) * 0.30)), c + A((sn(a) * 0.95, 1.45 + 0.45 * (i % 2), 0.15 - cs(a) * 0.45)), 0.20, n=5, box=0.3) for i, a in enumerate(range(0, 360, 45))]), gear=True)
    # a ring of what it has already thrown off
    m.joint("Tumble1", "Torso", o)
    m.add("Tumble1", ring("trim", o, 2.25, 0.05, n=26, axis=(0.25, 1, 0.2), box=0.2, w=0.22) + join([rock("crust2", o + basis(unit(A((0.25, 1, 0.2)))) @ A((sn(a) * 2.25, 0, cs(a) * 2.25)), 0.20 + 0.05 * (a % 3), a, box=0.1) for a in range(0, 360, 40)]), gear=True)
    # (hurt: the crust goes; what is left swells and turns red)
    for i in range(12):
        y = 1 - 2 * (i + 0.5) / 12
        a = 137.5 * i
        w = math.sqrt(1 - y * y)
        d = A((sn(a) * w, y, -cs(a) * w))
        m.add("Torso", spike("red" if i % 2 else "flame", o + d * 0.9, o + d * (2.1 + 0.5 * (i % 3)), 0.40, n=6, box=0.4), phase=2, gear=True)
    m.add("Torso", blob("core", o + A((0, 0, -0.35)), (0.72, 0.72, 0.72), seg=(5, 9), box=0.1), phase=2, gear=True)
    return m


@design("mid_dyingstar")
def _(k):
    """the Keeper of the Last Hour: the hourglass he carries has fire in it, and he has been turning it for years"""
    m = body(k, coal=(54, 46, 56), coal2=(82, 66, 72), cloth=(92, 44, 44), flame=(255, 158, 70), flame2=(255, 226, 150), trim=(226, 178, 92), brass=(188, 138, 72), glassw=(255, 232, 206), glow=(255, 190, 96), white=(255, 246, 226), leather=(58, 44, 46), hood=(70, 34, 40), dark=(22, 18, 24))
    m.glow |= {"flame", "flame2"}
    m.clear["glassw"] = 0.5
    drop(m)
    c, r, J = hr_(m)
    cut(m, "Orb1", "Orb2", "Orb3", "Orb4", "Orb5")
    bare(m, J)
    shedslots(m, J, {"flame", "flame2"})

    def glass(k_, fire=True):
        g = lathe("glassw", [(-1.0, 0.55), (-0.60, 0.66), (-0.12, 0.13), (0.12, 0.13), (0.60, 0.66), (1.0, 0.55)], n=10, box=0.9) + lathe("brass", [(-1.16, 0.76), (-0.98, 0.76)], n=10, box=0.4) + lathe("brass", [(0.98, 0.76), (1.16, 0.76)], n=10, box=0.4) + join([limb("trim", [(sn(a) * 0.68, -1.05, cs(a) * 0.68), (sn(a) * 0.72, 0, cs(a) * 0.72), (sn(a) * 0.68, 1.05, cs(a) * 0.68)], 0.065, n=5, box=0.1) for a in (45, 135, 225, 315)])
        if fire:
            g = g + lathe("flame", [(-0.95, 0.46), (-0.62, 0.54), (-0.25, 0.12)], n=8, box=0.1) + limb("flame2", [(0, -0.3, 0), (0, 0.35, 0)], 0.05, n=5, box=0) + lathe("flame2", [(0.25, 0.14), (0.52, 0.42), (0.58, 0.1)], n=8, box=0)
        return g.scale(k_)

    # a deep hood, a face of embers in it, a dial for a halo
    onhead(m, hull("hood", [A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.95, -0.9, -0.35), (1.10, -0.8, 0.75), (0.95, 0.55, -0.55), (0.90, 0.70, 0.80), (0.35, 1.35, -0.45), (0.30, 1.50, 0.75), (0.15, 1.05, 1.35))], box=1.2) + hull("dark", [A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.62, -0.80, -0.70), (0.68, 0.40, -0.80), (0.25, 0.95, -0.72), (0.4, 0.0, -0.3))], box=0) + both_(lambda s: slit("flame2", A((s * 0.30, 0.10, -0.86)), 0.40, 0.20, s * 14, 0.0)))
    p = c + A((0, 0.55, 0.75))
    m.add(J, ring("brass", p, 1.45, 0.08, n=20, axis=(0, 0, 1), box=0.4, w=0.14) + join([block("trim", p + A((sn(30 * i) * 1.45, cs(30 * i) * 1.45, 0)), (0.10, 0.42 if i % 3 == 0 else 0.24, 0.18), 0.02, rotm("z", -30 * i), box=0.1) for i in range(12)]) + limb("trim", [p, p + A((-0.12, 1.25, -0.05))], [0.09, 0.03], n=4, box=0.1) + limb("trim", [p, p + A((-0.42, 0.72, -0.05))], [0.09, 0.04], n=4, box=0.1), gear=True)
    # the great glass on a staff; two small ones already empty
    hold(m, limb("coal2", [(0, -2.0, 0), (0, 2.0, 0)], [0.09, 0.10], n=6, box=0.8) + glass(0.82).move(0, 3.0, 0) + ring("trim", (0, 1.95, 0), 0.20, 0.06, n=8, box=0) + spike("trim", (0, 3.95, 0), (0, 4.55, 0), 0.16, n=5, box=0.2), tilt=8, out=8)
    lo, hi = box(m, "Torso")
    for i, s in enumerate((1, -1)):
        q = A((s * 0.72, lo[1] + 0.35, lo[2] + 0.10))
        m.joint("Sway%d" % (i + 1), "Torso", q)
        m.add("Sway%d" % (i + 1), limb("trim", [q, q - A((0, 0.25, 0))], 0.03, n=4, box=0) + glass(0.36, i == 0).move(*(q - A((0, 0.65, 0)))), gear=True)
    mantle(m, "cloth", w=1.25, rag=0.35, trim="flame")
    # (hurt: it runs out)
    m.add(J, join([X.fire(p + A((sn(a) * 1.45, cs(a) * 1.45, 0)), 1.2, 0.42, 2, slot="flame", core="flame2", lean=(sn(a) * 0.6, 0, 0)) for a in range(0, 360, 72)]), phase=2, gear=True)
    orbit(m, 4, 2.0, lambda q, i, a: glass(0.40, False).move(*q), y=3.6, phase=2)
    rage(m, "glow", back="fire")
    return m


# ── the three trials ─────────────────────────────────────────────────────────
@design("trial_boss_1")
def _(k):
    """the Doorwarden: half a door on each arm, and a keyhole where a halo goes"""
    m = body(k, metal=(128, 132, 158), iron=(78, 80, 102), trim=(236, 196, 108), rune=(128, 206, 255), door=(66, 84, 132), door2=(48, 60, 100), glow=(128, 206, 255), eye=(190, 232, 255), dark=(26, 26, 38), white=(232, 238, 250))
    drop(m)
    c, r, J = hr_(m)
    bare(m)
    m.pieces = [p for p in m.pieces if not (p[0] in ("ForeR", "ForeL") and float(np.linalg.norm(p[1].bounds()[1] - p[1].bounds()[0])) > 2.6)]
    # one leaf on each forearm; brought together they shut
    f = A((1.95, 2.35, -1.05))
    o = [(-0.95, -2.3), (0.95, -2.3), (0.95, 2.55), (0.55, 2.42), (0.05, 2.12), (-0.45, 1.65), (-0.95, 0.95)]
    for s in (1, -1):
        O = [(-s * x, y) for x, y in o]
        p = f * A((s, 1, 1))
        D = plate("iron", [(x * 1.10, y * 1.05) for x, y in O], p + A((0, 0, 0.12)), (1, 0, 0), UP, 0.16, 0.05, box=1.2) + plate("door" if s > 0 else "door2", O, p, (1, 0, 0), UP, 0.16, 0.04, edge="trim", edge_w=0.11, box=0.6)
        for y in (-1.55, 0.35):
            D = D + block("trim", p + A((0, y, -0.12)), (1.70, 0.20, 0.08), 0.03, box=0) + join([blob("white", p + A((x, y, -0.18)), 0.07, seg=(3, 5), box=0) for x in (-0.6, 0, 0.6)])
        D = D + ring("trim", p + A((-s * 0.55, -0.55, -0.22)), 0.26, 0.06, n=10, axis=(0, 0, 1), box=0.1) + plate("rune", [(-0.10, -0.5), (0.10, -0.5), (0.10, 0.1), (0.34, 0.42), (0.20, 0.52), (0, 0.28), (-0.20, 0.52), (-0.34, 0.42), (-0.10, 0.1)], p + A((s * 0.10, 1.15, -0.13)), (1, 0, 0), UP, 0.04, 0.0, box=0) + rock("iron", p + A((0, -0.05, 0.40)), (0.45, 0.45, 0.35), 3, box=0.4)
        m.add("Fore" + ("R" if s > 0 else "L"), D, gear=True)
    # the keyhole
    p = c + A((0, 0.55, 0.85))
    m.add(J, ring("trim", p + A((0, 0.55, 0)), 1.0, 0.16, n=18, axis=(0, 0, 1), box=0.6) + both_(lambda s: limb("trim", [p + A((s * 0.42, -0.28, 0)), p + A((s * 0.85, -1.55, 0.05))], [0.16, 0.18], n=6, box=0.4)) + blob("rune", p + A((0, 0.55, 0.05)), (0.62, 0.62, 0.06), seg=(3, 12), box=0.1) + join([spike("trim", p + A((sn(a) * 1.05, 0.55 + cs(a) * 1.05, 0)), p + A((sn(a) * 1.65, 0.55 + cs(a) * 1.65, 0)), 0.15, n=4, box=0.2) for a in (-80, -40, 0, 40, 80)]), gear=True)
    onhead(m, plate("trim", [(-0.75, 0), (0.75, 0), (0.55, 0.45), (0, 1.0), (-0.55, 0.45)], (0, 0.62, -0.92), (1, 0, 0), (0, 1, 0.3), 0.10, 0.03, box=0.3) + blob("rune", (0, 0.95, -0.98), (0.16, 0.22, 0.08), seg=(4, 6), box=0))
    shoulders(m, pauldron("metal", "trim", 3, 1.35))
    # (hurt: whatever was behind the door)
    for s in (1, -1):
        q = f * A((s, 1, 1)) + A((-s * 0.95, 0.2, -0.05))
        m.add("Fore" + ("R" if s > 0 else "L"), join([gem("glow", q + A((-s * 0.05, -1.9 + 0.62 * i, 0)), 0.24, 0.85, n=5, R=rotm("z", s * 70), box=0.2) for i in range(7)]), phase=2, gear=True)
    orbit(m, 4, 2.9, lambda q, i, a: key(1.2, "trim", 0.16).move(*(q - A((0, 0.5, 0)))), y=6.0, phase=2)
    rage(m, "glow")
    return m


@design("trial_boss_2")
def _(k):
    """the Mirror Judge: a scale across its shoulders, and what it weighs is you"""
    m = body(k, stone=(120, 116, 146), ice=(206, 222, 240), rune=(190, 206, 255), glow=(196, 216, 255), mirror=(214, 232, 244), mirror2=(170, 196, 224), trim=(224, 208, 160), frame=(150, 128, 96), white=(244, 246, 252), blind=(232, 228, 236), dark=(34, 30, 46), eye=(214, 226, 255))
    c, r, J = hr_(m)
    lo, hi = box(m, "Torso")
    bare(m, J)
    # the glass in its chest
    p = A((0, (lo[1] + hi[1]) / 2 + 0.10, lo[2] - 0.12))
    m.add("Torso", blob("frame", p + A((0, 0, 0.08)), (1.10, 1.42, 0.22), seg=(5, 16), box=0.6) + blob("mirror", p + A((0, 0, -0.06)), (0.90, 1.22, 0.16), seg=(5, 16), box=0.2) + join([limb("white", [p + A((-0.55 + 0.22 * i, 0.25 + 0.25 * i, -0.22)), p + A((-0.05 + 0.22 * i, 0.75 + 0.18 * i, -0.18))], 0.03, n=4, sq=0, box=0) for i in range(2)]) + join([gem("trim", p + A((sn(a) * 1.12, cs(a) * 1.44, 0)), 0.13, 0.30, n=5, R=rotm("z", -a), box=0) for a in range(0, 360, 45)]), gear=True)
    # a judge's wig of pale crystal, a blindfold
    for i in range(3):
        for s in (1, -1):
            for q in range(3):
                m.add(J, lathe("white", [(-0.17, 0.17), (0.17, 0.17)], n=8, R=rotm("z", 90), at=c + A((s * (0.52 + 0.03 * i), 0.36 - 0.36 * i, -0.22 + 0.34 * q)), box=0.2), gear=True)
    onhead(m, lathe("white", [(0.35, 1.02), (0.85, 0.92), (1.20, 0.55), (1.32, 0.15)], n=11, box=0.7) + block("white", (0, 1.05, 0.05), (0.16, 0.75, 1.9), 0.05, box=0.2) + lathe("blind", [(-0.02, 1.05), (0.36, 1.05)], n=11, box=0.2) + both_(lambda s: limb("blind", [(s * 0.15, 0.15, 1.05), (s * 0.5, -0.4, 1.4), (s * 0.4, -1.2, 1.5)], [(0.18, 0.06), (0.20, 0.05), (0.14, 0.03)], n=5, sq=0, box=0.2)))
    # the beam and its two pans
    y = hi[1] + 0.35
    z = 0.62
    B = limb("trim", [(-3.4, y + 0.15, z), (-1.6, y + 0.42, z), (0, y + 0.28, z), (1.6, y + 0.42, z), (3.4, y + 0.15, z)], [0.15, 0.25, 0.30, 0.25, 0.15], n=7, box=0.9) + gem("rune", (0, y + 0.72, z), 0.26, 0.62, n=6, box=0.3) + blob("trim", (0, y + 0.28, z), 0.34, seg=(5, 8), box=0.2) + both_(lambda s: blob("trim", (s * 3.4, y + 0.15, z), 0.18, seg=(4, 6), box=0))
    m.add("Torso", B, gear=True)
    for i, s in enumerate((1, -1)):
        q = A((s * 3.4, y + 0.10, z))
        N = "Sway%d" % (i + 1)
        d = 2.2 if s > 0 else 1.7
        m.joint(N, "Torso", q)
        m.add(N, join([limb("trim", [q, q + A((sn(a) * 0.98, -d, -cs(a) * 0.98))], 0.045, n=4, sq=0, box=0) for a in (0, 120, 240)]) + lathe("trim", [(-0.34, 0.2), (-0.26, 0.75), (0, 1.08), (0.07, 1.02)], n=12, at=q - A((0, d, 0)), box=0.9) + (blob("mirror2", q - A((0, d - 0.42, 0)), (0.50, 0.66, 0.16), seg=(5, 10), box=0.2) if s > 0 else gem("ice", q - A((0, d - 0.42, 0)), 0.42, 1.25, n=5, box=0.2)), gear=True)
    # (hurt: the glass breaks, and every piece of it is watching)
    m.add("Torso", join([bolt("glow", [p + A((0.1, 0.1, -0.24)), p + A((sn(a + 10) * 0.45, cs(a + 10) * 0.6, -0.22)), p + A((sn(a - 6) * 0.86, cs(a - 6) * 1.15, -0.12))], 0.05, 0.04) for a in range(0, 360, 52)]), phase=2, gear=True)
    orbit(m, 8, 2.7, lambda q, i, a: gem("mirror" if i % 2 else "glow", q, 0.34, 1.1, n=4, R=euler(z=20 * (i % 3 - 1), x=15), box=0.3) + slit("dark", q + A((0, 0, -0.26)), 0.30, 0.12, 0, 0.0), y=3.6, phase=2)
    rage(m, "glow", back="crystal")
    return m


@design("trial_boss_3")
def _(k):
    """the Crownless One: the crown was too heavy for the head, and fell as far as the shoulders"""
    m = body(k, stone=(172, 160, 140), stone2=(136, 124, 110), trim=(236, 190, 88), gold2=(178, 132, 62), rune=(255, 206, 110), glow=(255, 206, 110), eye=(255, 220, 140), dark=(40, 34, 32), moss=(110, 134, 84), gemr=(206, 58, 66), metal=(110, 106, 116), white=(255, 244, 212))
    c, r, J = hr_(m)
    bare(m)
    m.pieces = [p for p in m.pieces if not (p[0] == J and "trim" in p[1].s)]
    lo, hi = box(m, "Torso")
    # the crown, worn as a yoke: half its points broken off
    y = hi[1] - 0.35
    R = euler(x=-7, z=5)
    at = A((0, y, -0.05))
    g = band("trim", (0, 0, 0), 2.35, 1.75, 0.78, 0.16, n=18, sq=0, box=1.0) + band("gold2", (0, -0.30, 0), 2.42, 1.82, 0.16, 0.16, n=18, sq=0, box=0) + band("gold2", (0, 0.32, 0), 2.42, 1.82, 0.12, 0.16, n=18, sq=0, box=0)
    for i in range(10):
        a = 36 * i + 18
        b = A((sn(a) * 2.38, 0.30, -cs(a) * 1.78))
        u, d = A((cs(a), 0, sn(a))), unit(A((sn(a) * 0.28, 1, -cs(a) * 0.28)))
        if i in (0, 3, 6, 8):
            g = g + plate("trim", [(-0.34, 0), (0.34, 0), (0.30, 0.40), (0.10, 0.28), (-0.05, 0.62), (-0.28, 0.34)], b, u, d, 0.14, 0.04, box=0.3)
        else:
            g = g + plate("trim", [(-0.36, 0), (0.36, 0), (0.30, 0.75), (0, 1.55), (-0.30, 0.75)], b, u, d, 0.14, 0.05, box=0.6) + blob("gemr", b + d * 1.62, 0.17, seg=(4, 6), box=0.1)
        if i % 2:
            g = g + gem("gemr", A((sn(a) * 2.50, 0, -cs(a) * 1.90)), 0.24, 0.40, n=6, R=rotm("y", -a), box=0.1)
    m.add("Torso", g.turn(R).move(*at), gear=True)
    # where it sat: a worn band round a cracked brow
    onhead(m, lathe("stone2", [(0.52, 1.10), (0.78, 1.06)], n=9, box=0.2) + join([spike("stone2", (sn(a) * 0.9, 0.7, -cs(a) * 0.9), (sn(a) * 1.0, 1.05 + 0.15 * (a % 80 > 0), -cs(a) * 1.0), 0.18, n=4, box=0.1) for a in range(0, 360, 51)]))
    beard(m, "stone2", 1.5, 7, 0.42)
    # chains that held it on; pieces of it for knuckles
    for s in (1, -1):
        J2 = "Fore" + ("R" if s > 0 else "L")
        l2, h2 = box(m, J2)
        q = A(((l2[0] + h2[0]) / 2, l2[1] + 0.62, l2[2] + 0.10))
        m.add(J2, join([spike("trim", q + A((x, 0, 0)), q + A((x * 1.15, 0.05, -0.70)), 0.19, n=4, box=0.3) for x in (-0.40, 0, 0.40)]) + block("trim", q + A((0, 0, 0.03)), (1.25, 0.32, 0.20), 0.05, box=0.2) + band("gold2", A((q[0], (l2[1] + h2[1]) / 2 + 0.15, (l2[2] + h2[2]) / 2)), 0.66, 0.66, 0.34, 0.08, n=9, sq=0.3, box=0.2), gear=True)
    for i in range(5):
        a = -60 + 30 * i
        m.add("Torso", limb("metal", [A((sn(a) * 1.9, y - 0.45, -0.1 - cs(a) * 1.45)), A((sn(a) * 1.7, y - 1.2 - 0.3 * (i % 2), -0.1 - cs(a) * 1.35))], 0.09, n=4, sq=0.4, box=0.1), gear=True)
    erupt(m, "Torso", "moss", 6, 0.5, 0.5, "tuft", BACK, 4, phase=0)
    # (hurt: another one, of light, and this one does not weigh anything)
    p = c + A((0, 1.35, 0.1))
    m.add(J, crownring("glow", p, 1.15, 1.5, 9, "white", 0.08), phase=2, gear=True)
    orbit(m, 6, 3.1, lambda q, i, a: plate("trim", [(-0.30, -0.4), (0.30, -0.4), (0.26, 0.25), (0, 0.95), (-0.26, 0.25)], q, unit(A((cs(a), 0.3, sn(a)))), unit(A((0.2, 1, 0.1 * i))), 0.12, 0.04, box=0.3) + blob("glow", q + A((0, -0.1, 0)), 0.16, seg=(3, 6), box=0), y=4.4, phase=2)
    rage(m, "glow", back="crystal")
    return m

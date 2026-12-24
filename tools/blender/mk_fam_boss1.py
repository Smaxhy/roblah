"""the bosses of the Gates, by place (tb_*), first half"""
from mk_boss import *  # noqa: F401,F403
from mk_boss import A, G, K, W, X, math
import mk_bodies as B
import mk_heads as H
from mk_fam_kin2 import cog, planet, slit  # noqa: F401
from mk_fam_golems import on


# ── bamboo grove: a mantis under a pilgrim's hat ─────────────────────────────
@design("tb_bamboo")
def _(k):
    m = body(k, jade=(120, 214, 150), straw=(222, 192, 120), straw2=(176, 142, 82), stalk=(140, 176, 86), leaf=(96, 160, 84), trim=(214, 182, 96), petal=(255, 190, 210), glow=(190, 255, 190))
    grow(m, "Arm*", 1.35)
    grow(m, "Head", 1.45)
    g = lathe("straw", [(0.28, 2.9), (0.36, 2.82), (0.95, 1.55), (1.75, 0.35), (1.95, 0.05)], n=14)
    # (pushed back on its head: the face shows under the brim)
    g = g + band("straw2", (0, 0.62, 0), 2.25, 2.25, 0.12, 0.03, n=14, sq=0, box=0)
    onhead(m, g.turn(rotm("x", 24)).move((0, 0.42, 0.62)), until=2)
    # (hurt, the hat is off: a crest of jade was under it)
    for i in range(5):
        a = -50 + 25 * i
        onhead(m, spike("jade", (sn(a) * 0.4, 0.6, 0.1), (sn(a) * 1.3, 2.3 - 0.25 * abs(i - 2), 0.75), 0.2, n=4, flat=0.5, box=0.2), phase=2)
    b = m.F["body"]
    for i in range(5):
        x = 0.16 * (i - 2)
        L = 3.4 - 0.5 * abs(i - 2)
        p = b + A((x, 0.20, 0.45))
        d = A((x * 0.9, 1, 0.55))
        for q in range(3):
            c, e = p + d * L * q / 3 * 0.85, p + d * L * (q + 0.93) / 3 * 0.85
            m.add("Body", limb("stalk", [c, e], [0.105, 0.10], n=6, sq=0, box=0.4), gear=True)
        for s in (1, -1):
            m.add("Body", tuft("leaf", e, (s, 0.2, 0.4), 0.75, 0.2, 0.3, thick=0.1), gear=True)
    erupt(m, "Abdomen", "jade", 7, 0.75, 0.22, "crystal", BACK, 2, phase=0)
    for s, J in ((1, "ArmR"), (-1, "ArmL")):
        cracks(m, J, "glow", 3, 0.9, 0.07, OUTW, 3, apart=0.3)
    erupt(m, "Body", ("petal", "jade"), 8, 1.1, 0.3, "tuft", UPW, 4)
    return m


@design("tb_bastion")
def _(k):
    m = body(k, brass=(222, 176, 82), brass2=(156, 112, 56), cloth=(74, 26, 40), cloth2=(150, 44, 48), trim=(236, 196, 96), glow=(255, 204, 110), glassm=(255, 240, 190))
    drop(m)
    bare(m, "Head")
    m.pieces = [q for q in m.pieces if not q[0].startswith("Wing")]
    # wings of brass plate on hinges, a coat with tails, a coronet and one lens
    wings_(m, fanwing(("brass", "brass2"), 7, 3.6, 0.30, 62, -38, 0.25))
    for q in range(3):
        c = A(m.joints["WingR"]["at"]) + A((0.35 + 0.55 * q, 0.42 - 0.05 * q, 0.10 * q))
        m.pair("Wing", cog("trim", c, 0.36 - 0.06 * q, 8, 0.05), gear=True)
    crown_(m, "trim", "glow", 9, 0.62, 0.55, until=2)
    specs(m, "trim", "glassm", mono=True)
    W.gorget(m, "brass", "trim", h=0.34)
    F = m.F
    for s in (1, -1):
        m.add(trunk(m), cloth("cloth", [F["hip"] + A((s * x * F["tw"] * 0.44, 0.10, z * F["td"] * 0.5)) for x, z in ((0.15, 1.0), (0.75, 0.75), (1.0, 0.1))], 1.95, 0.22, 0.08, out=(s * 0.5, 0, 1), rows=2, trim="trim", trim_h=0.1), gear=True)
        m.add(trunk(m), plate("cloth2", [(0, 0), (0.62, 0.15), (0.85, 0.95), (0.30, 0.80)], F["neck"] + A((s * 0.10, -0.15, 0.05)), (s, 0, 0.3), (0, 1, 0.2), 0.05, 0.05, edge="trim"), gear=True)
    hold(m, limb("cloth", [(0, -1.5, 0), (0, 0.9, 0)], 0.07, n=6) + lathe("brass", [(0.85, 0.09), (0.95, 0.20), (1.25, 0.26), (1.5, 0.08)], n=8) + gem("glow", (0, 1.62, 0), 0.22, 0.4, n=6), 8)
    shoulders(m, pauldron("brass", "trim", 2, 1.0))
    rage(m, "flame", back="fire", L=1.5, n=7, w=0.35)
    for q in range(4):
        c = A(m.joints["WingR"]["at"]) + A((0.6 + 0.7 * q, 0.55 - 0.1 * q, 0.2))
        m.pair("Wing", X.fire(c, 1.3, 0.35, 3, seed=q), phase=2, gear=True)
    return m


@design("tb_bog")
def _(k):
    m = body(k, cloth=(74, 58, 92), cloth2=(52, 42, 66), wood=(112, 86, 62), wood2=(82, 62, 48), thatch=(150, 134, 84), stone=(120, 118, 108), glow=(200, 255, 130), cap=(150, 92, 66), stem=(226, 214, 186), lily=(250, 170, 200), lamp=(255, 220, 120), trim=(196, 160, 80), metal=(110, 104, 100))
    m.glow |= {"lamp"}
    c, r, J = hr_(m)
    lo, hi = box(m, "Body")
    # the witch's hut stands on her back: crooked walls, one lit window, a chimney
    o = A((0, hi[1] - 0.35, (lo[2] + hi[2]) / 2 + 0.25))
    R = euler(z=6, x=-5)
    f = lambda g: g.turn(R).move(o)  # noqa: E731
    m.add("Body", f(block("wood", (0, 0.72, 0), (1.55, 1.35, 1.35), 0.05, top=1.12, box=1.5)), gear=True)
    for s in (1, -1):
        for z in (-0.72, 0.72):
            m.add("Body", f(limb("wood2", [(s * 0.76, 0.0, z), (s * 0.90, 1.45, z * 1.1)], 0.10, n=5, box=0.1)), gear=True)
    m.add("Body", f(block("lamp", (0.35, 0.82, -0.72), (0.36, 0.42, 0.08), 0.02, box=0.3) + block("wood2", (0.35, 0.82, -0.77), (0.05, 0.44, 0.05), 0, box=0) + block("wood2", (0.35, 0.82, -0.77), (0.38, 0.05, 0.05), 0, box=0) + block("wood2", (-0.35, 0.50, -0.72), (0.46, 0.85, 0.08), 0.04, box=0.2)), gear=True)
    roof = hull("thatch", [A((s * 1.18, 1.32, z)) for s in (1, -1) for z in (-1.05, 1.05)] + [A((s * 0.12, 2.65, z)) for s in (1, -1) for z in (-0.75, 0.65)], box=1.4) + lathe("stone", [(1.4, 0.22), (2.85, 0.19), (2.9, 0.26), (3.0, 0.25)], n=6, at=(0.62, 0, 0.45), box=0.4)
    for i in range(7):
        roof = roof + tuft("thatch", (-1.05 + 0.35 * i, 1.38, -1.05), (0.1 * (i - 3), -0.9, -0.5), 0.42, 0.3, 0, up=(0, 0, -1), thick=0.3)
    m.add("Body", f(roof), gear=True, until=2)
    m.add("Body", f(X.fire((0, 1.3, 0), 2.6, 0.75, 5, slot="glow", core="lily")), phase=2, gear=True)
    W.hat(m, "witch", "cloth", "trim", 1.15) if J == "Head" else None
    for i in range(3):
        W_ = o + R @ A((-1.0 + 0.4 * i, 0.05, 0.85 + 0.1 * i))
        m.add("Body", W.mushrooms(W_, 0.9, 2, seed=i), gear=True)
    for s in (1, -1):
        p = o + R @ A((s * 1.15, 1.25, -1.0))
        lantern_on(m, "Body", p, 0.85, name="Sway%d" % (1 if s > 0 else 2), glow="lamp")
    erupt(m, "Head" if "Head" in m.joints else "Body", "glow", 6, 0.45, 0.35, lambda p, d, l_, s: blob(s, p, l_ * 0.35, seg=(4, 6), box=0.1), UPW, 5)
    cracks(m, "Body", "glow", 4, 1.0, 0.09, OUTW, 2)
    return m


@design("tb_burrows")
def _(k):
    m = body(k, metal=(150, 134, 116), bone=(240, 228, 196), gum=(160, 62, 66), gum2=(96, 34, 44), glow=(255, 170, 90))
    m.pieces = [q for q in m.pieces if q[0] not in ("Head", "MandR", "MandL", "AntR", "AntL")]
    # no face at all: a well of teeth, ring in ring, held open by four drill-jaws
    c = A(m.joints["Head"]["at"]) + A((0, 0.25, -0.35))
    R = rotm("x", -90)
    m.add("Head", lathe("skin", [(-0.9, 0.62), (-0.45, 1.02), (0.25, 1.28), (0.62, 1.20)], n=12, R=R, at=c, cap=(True, False), box=1.5) + lathe("gum", [(0.62, 1.20), (0.52, 1.02), (0.05, 0.80), (-0.3, 0.30)], n=12, R=R, at=c, cap=(False, True), box=0) + ring("skin2", c + A((0, 0, -0.62)), 1.2, 0.10, n=14, axis=(0, 0, 1), box=0))
    for q, (r_, z, L, n) in enumerate(((1.10, -0.60, 0.55, 14), (0.88, -0.35, 0.45, 11), (0.62, -0.08, 0.35, 8))):
        for i in range(n):
            a = 360 / n * i + 9 * q
            p = c + A((sn(a) * r_, cs(a) * r_, z))
            m.add("Head", spike("bone", p, p + A((-sn(a) * L * 0.75, -cs(a) * L * 0.75, -L * 0.55)), 0.10, n=4, box=0))
    for s, J in ((1, "MandR"), (-1, "MandL")):
        for v in (1, -1):
            b = c + A((s * 1.05, v * 0.62, -0.15))
            e = b + A((s * 0.55, v * 0.30, -0.95))
            t = c + A((s * 0.30, v * 0.18, -2.05))
            m.add(J, horn("metal", [b, e, t], 0.30, 0.03, n=7, rings=3, mid=2, box=0.8))
    for i in range(1, 8):
        J = "Seg%d" % i
        if J in m.joints:
            at = A(m.joints[J]["at"])
            h = box(m, J)[1][1]
            m.add(J, spike("bone", (0, h - 0.08, at[2] + 0.3), (0, h + 0.85 - 0.06 * i, at[2] + 0.75), 0.20, n=5, box=0.4), gear=True)
            if i < 6:
                erupt(m, J, "glow", 3, 0.7, 0.2, "crystal", UPW, i)
    m.add("Head", blob("glow", c + A((0, 0, 0.25)), 0.55, seg=(5, 8), box=0.4) + X.fire(c + A((0, -0.2, -0.45)), 1.3, 0.4, 3, lean=(0, 0, -0.8)), phase=2, gear=True)
    for s in (1, -1):
        for i in range(3):
            m.add("Head", blob("eye", c + A((s * (0.62 + 0.16 * i), 1.05 - 0.22 * i, -0.18 + 0.1 * i)), 0.12, seg=(4, 6), box=0.1))
    return m


@design("tb_caldera")
def _(k):
    m = body(k, basalt=(66, 54, 54), basalt2=(92, 74, 70), lava=(255, 120, 40), glow=(255, 220, 130))
    m.glow |= {"lava"}
    t = "Torso"
    c = A(m.F["chest"])
    # it wears the volcano: a cone from the shoulders up with the fire standing out of it
    n = 11
    m.add(t, lathe("basalt", [(-0.95, 0.55), (-0.35, 1.35), (0.35, 1.75), (0.55, 1.62)], n=n, at=c, turn=0.5, cap=(True, False), box=1.5), gear=True)
    for i in range(n):
        a = 360 / n * i
        p = c + A((sn(a) * 1.55, 0.35, -cs(a) * 1.55))
        m.add(t, rock("basalt2" if i % 2 else "basalt", p, (0.48, 0.42 + 0.14 * (i % 3), 0.46), i, 3, 0.14, box=0.2), gear=True)
        if i % 2:
            m.add(t, limb("lava", [p + A((sn(a) * 0.30, 0.15, -cs(a) * 0.30)), c + A((sn(a + 6) * 1.52, -0.35, -cs(a + 6) * 1.52)), c + A((sn(a) * 0.85, -0.95, -cs(a) * 0.85))], [0.10, 0.09, 0.02], n=4, sq=0, box=0), gear=True)
    h, r, J = hr_(m)
    m.add("Head", lathe("basalt", [(0.25 * r, 1.05 * r), (0.8 * r, 0.95 * r), (1.75 * r, 0.52 * r), (1.80 * r, 0.40 * r)], n=9, at=h, box=0.8) + lathe("lava", [(1.72 * r, 0.42 * r), (1.78 * r, 0.36 * r)], n=9, at=h, box=0), gear=True)
    for a in (-35, 20, 75, 180):
        m.add("Head", limb("lava", [h + A((sn(a) * 0.48 * r, 1.75 * r, -cs(a) * 0.48 * r)), h + A((sn(a + 8) * 0.80 * r, 1.1 * r, -cs(a + 8) * 0.80 * r)), h + A((sn(a) * 0.98 * r, 0.45 * r, -cs(a) * 0.98 * r))], [0.12 * r, 0.10 * r, 0.03 * r], n=4, sq=0, box=0), gear=True)
    grow(m, "Arm*", 1.45)
    m.pair("Fore", rock("basalt", m.F.get("hand", A(m.joints["ForeR"]["at"]) + A((0.25, -0.9, -0.1))), 0.62, 3, 3, 0.14, box=0.6) if "hand" in m.F else rock("basalt", A(m.joints["ForeR"]["at"]) + A((0.25, -0.95, -0.15)), 0.62, 3, 3, 0.14, box=0.6), gear=True)
    m.add("Head", X.fire(h + A((0, 1.7 * r, 0)), 2.8, 0.75, 5), phase=2, gear=True)
    erupt(m, t, "flame", 6, 1.7, 0.4, "fire", UPW, 3)
    return m


@design("tb_cathedral")
def _(k):
    m = body(k, ice=(196, 206, 255), rune=(255, 170, 210), g1=(255, 140, 190), g2=(140, 200, 255), g3=(255, 226, 140), g4=(170, 240, 190), trim=(236, 208, 140), stone=(188, 178, 226))
    m.glow |= {"g1", "g2", "g3", "g4"}
    t = trunk(m)
    drop(m)
    lo, hi = box(m, t)
    # organ pipes for a back, a rose window for a halo, a choir of small bright faces
    for i in range(9):
        x = (i - 4) * 0.36
        L = 3.3 - 0.42 * abs(i - 4)
        p = A((x, hi[1] - 1.7, hi[2] - 0.05 + 0.02 * abs(i - 4)))
        m.add(t, gem("ice" if i % 2 else "stone", p + A((0, L * 0.5, 0)), 0.24, L, 0.24, n=6, low=0.18, box=0.5), gear=True)
    c, r, J = hr_(m)
    p = c + A((0, 0.55 * r, 1.0 * r))
    R_ = 1.95 * r
    m.joint("Whirl1", "Head", p)
    g = ring("trim", p, R_, 0.09 * r, n=20, axis=(0, 0, 1), box=0.5) + ring("trim", p, R_ * 0.42, 0.06 * r, n=12, axis=(0, 0, 1), box=0)
    for i in range(12):
        a = 30 * i
        d = A((sn(a), cs(a), 0))
        g = g + tuft(("g1", "g2", "g3", "g4")[i % 4], p + d * R_ * 0.45, d, R_ * 0.50, R_ * 0.26, 0, up=(0, 0, -1), thick=0.1) + limb("trim", [p + d * R_ * 0.42, p + d * R_], 0.035 * r, n=4, box=0)
        g = g + spike("trim", p + d * R_, p + d * R_ * (1.32 if i % 3 == 0 else 1.14), 0.10 * r, n=4, box=0)
    m.add("Whirl1", g, gear=True)

    def choir(q, i, a):
        s = ("g1", "g2", "g3", "g4")[i % 4]
        return gem("ice", q, 0.42, 0.95, 0.42, n=6, box=0.6) + eyes(q + A((0.10, 0.06, -0.34)), 0.11, 0.05, 0, slot="dark", socket=None) + blob("dark", q + A((0, -0.14, -0.30)), (0.07, 0.10, 0.04), seg=(3, 6), box=0) + gem(s, q + A((0, 0.62, 0)), 0.18, 0.4, n=4, box=0)

    orbit(m, 6, 2.9, choir)
    erupt(m, t, ("g1", "g2", "g3", "g4"), 9, 1.5, 0.35, "crystal", OUTW, 4)
    rage(m, "g1", back=None)
    return m


@design("tb_cavern")
def _(k):
    m = body(k, ice=(110, 196, 255), rune=(210, 240, 255), stone=(112, 112, 122), stone2=(88, 88, 100), bone=(236, 226, 198), glow=(140, 220, 255), leather=(92, 72, 60))
    drop(m)
    grow(m, "Arm*", 1.12)
    # a jaw like a dredger's bucket, with a cave's own teeth in it
    grow(m, "Jaw", 1.75)
    j = A(m.joints["Jaw"]["at"])
    lo, hi = box(m, "Jaw")
    for i in range(7):
        a = -72 + 24 * i
        p = A((sn(a) * (hi[0] - lo[0]) * 0.46, hi[1] - 0.12, lo[2] + (hi[2] - lo[2]) * 0.42 * (1 - cs(a)) + 0.08))
        m.add("Jaw", gem("ice" if i % 2 else "rune", p + A((0, 0.32, -0.02)), 0.24, 0.95 if i % 2 else 0.65, n=5, low=0.25, box=0.2), gear=True)
    for q in range(3):
        for s in (1, -1):
            u = 0.95 - 0.25 * q
            p = W.rear(m, u, s * 0.45, -0.05)
            m.add(trunk(m), crystals("ice" if q % 2 else "rune", p, (s * 0.45, 0.7, 0.9), 4, 1.65 - 0.25 * q, 0.34, 0.45, q * 2 + s, tip="glow", k=5), gear=True)
    P = [(0, -0.6, 0), (0, 0.6, 0.02), (0.02, 1.9, 0), (0, 3.4, 0)]
    g = limb("stone", P, [0.16, 0.30, 0.52, 0.04], n=7, mid=0, box=1.0)
    for i in range(5):
        a = 72 * i
        g = g + spike("stone2", (sn(a) * 0.35, 1.0 + 0.25 * i, cs(a) * 0.35), (sn(a) * 0.85, 1.55 + 0.25 * i, cs(a) * 0.85), 0.16, n=5, box=0.1)
    hold(m, g + crystals("ice", (0, 2.0, 0), (0.5, 1, -0.6), 3, 0.9, 0.2, 0.5, 4, k=5), 40)
    shoulders(m, cluster("ice", 4, 1.6, 0.45, (0.6, 1, 0.1), "rune"), rank=2)
    rage(m, "glow", back="crystal", L=2.0, n=7, w=0.45)
    return m


@design("tb_celestial")
def _(k):
    m = body(k, wing1=(250, 244, 228), wing2=(236, 206, 130), trim=(240, 204, 104), stone=(206, 200, 184), glow=(255, 244, 190), iris=(110, 170, 255), dark=(40, 40, 60))
    drop(m)
    t = trunk(m)
    lo, hi = box(m, t)
    y = hi[1]
    # six wings, a wheel within a wheel, and eyes on all of it
    for q, (a0, a1, L, dy, J) in enumerate(((82, 38, 3.9, 0.0, "Wing"), (26, -10, 4.4, -0.55, "Pulse"), (-24, -62, 3.3, -1.15, "Sway"))):
        at = A((0.35, y - 0.35 + dy, hi[2] - 0.1))
        F_ = fanwing(("wing1", "wing2", "wing1"), 5, L, 0.30, a0, a1, 0.28)
        if J == "Wing":
            wings_(m, F_, at)
        else:
            for s, n in ((1, 2 * q - 1), (-1, 2 * q)):
                m.joint("Pulse%d" % n, t, at * A((s, 1, 1)))
                g = G()
                for sl, d, l_, w, al in F_:
                    d = unit(A(d))
                    up = unit(np.cross(d, A((0, 0, 1))))
                    g = g + plate(sl, [(0, -w * 0.45), (l_ * 0.55, -w), (l_ * 0.92, -w * 0.55), (l_, 0.02), (l_ * 0.80, w * 0.55), (0, w * 0.40)], at + A(al), d, up, 0.03, 0.04, box=0.4)
                m.add("Pulse%d" % n, g if s > 0 else g.mirror(), gear=True)
    o = A((0, (lo[1] + y) / 2, 0))
    for i, (r, ax) in enumerate(((2.35, (0.25, 1, 0.15)), (2.05, (1, 0.3, 0.2)))):
        J = "Tumble%d" % (i + 1)
        m.joint(J, t, o)
        g = ring("trim", o, r, 0.10, n=22, w=0.26, axis=ax, box=0.6, m=4)
        R = basis(unit(A(ax)))
        for e in range(8):
            a = 45 * e
            d = R @ A((sn(a), 0, cs(a)))
            q = o + d * (r + 0.10)
            g = g + blob("wing1", q, 0.19, seg=(4, 7), box=0) + blob("iris", q + d * 0.13, 0.11, seg=(3, 6), box=0) + blob("dark", q + d * 0.21, 0.05, seg=(3, 5), box=0)
        m.add(J, g, gear=True)
    disc(m, "trim", 1.9, 0.5, 0.8, 16, 0.7, 0.07, core=None)
    c, r, J = hr_(m)
    m.add("Head", blob("wing1", c + A((0, 0.05, -0.85 * r)), (0.62 * r, 0.42 * r, 0.25 * r), seg=(5, 9), box=0.3) + blob("iris", c + A((0, 0.05, -1.05 * r)), (0.28 * r, 0.30 * r, 0.12 * r), seg=(4, 8), box=0.2) + blob("dark", c + A((0, 0.05, -1.16 * r)), (0.12 * r, 0.20 * r, 0.05 * r), seg=(3, 6), box=0), gear=True)
    rage(m, "glow", back="fire", L=1.8, n=8, w=0.4)
    for i in range(6):
        a = -75 + 30 * i
        m.add("Head", X.fire(c + A((sn(a) * 1.9 * r, (0.5 + cs(a) * 1.9) * r, 0.8 * r)), 1.1, 0.3, 3, seed=i), phase=2, gear=True)
    return m


@design("tb_citadel")
def _(k):
    m = body(k, ice=(150, 206, 255), rune=(226, 244, 255), fur=(240, 246, 252), cloth=(70, 100, 170), cloth2=(50, 74, 132), trim=(214, 226, 240), silver=(206, 218, 234), glow=(170, 230, 255))
    drop(m)
    legs(m, 1.14)
    bare(m, "Head")
    # thin and tall under a crown twice as high as the head; a mantle like a snowdrift
    crown_(m, "silver", "glow", 10, 1.7, 0.5, style="gothic", w=0.2, lean=0.12, until=2)
    crown_(m, "ice", None, 9, 1.5, 0.45, style="ice", w=0.26, lean=0.55, phase=2)
    W.collar(m, "fur", n=15, L=0.85, w=0.5, rows=2, spread=0.9, k=1.35)
    wings_(m, [("ice" if i % 2 else "rune", (cs(a), sn(a), 0.35), L, 0.26, (0.04 * i, -0.12 * i, 0.02 * i)) for i, (a, L) in enumerate(((78, 3.2), (56, 3.6), (32, 3.3), (8, 2.7), (-18, 2.0)))])
    hold(m, limb("silver", [(0, -1.7, 0), (0, 1.9, 0)], 0.06, n=6) + ring("silver", (0, 2.35, 0), 0.42, 0.05, n=12, axis=(0, 0, 1), box=0.3) + join([gem("ice", A((sn(60 * i) * 0.42, 2.35 + cs(60 * i) * 0.42, 0)), 0.16, 0.75, 0.14, n=4, R=rotm("z", -60 * i), box=0.15) for i in range(6)]) + gem("glow", (0, 2.35, 0), 0.24, 0.42, n=6, box=0.2), 8)
    F = m.F
    for i in range(11):
        a = -100 + 20 * i + 180
        p = F["hip"] + A((sn(a) * F["tw"] * 0.45, 0.15, -cs(a) * F["td"] * 0.5))
        m.add("Torso", tuft("cloth" if i % 2 else "cloth2", p, (sn(a) * 0.35, -1, -cs(a) * 0.35), F["hip"][1] * 0.92, 0.55, 0, up=(sn(a), 0, -cs(a)), thick=0.1), gear=True)
    rage(m, "glow", back="crystal", L=1.9, n=8, w=0.4)
    return m


@design("tb_clockwork")
def _(k):
    m = body(k, brass=(206, 158, 80), brass2=(140, 100, 54), trim=(240, 204, 116), face=(246, 238, 214), dark=(46, 38, 40), glow=(150, 236, 255), copper=(190, 104, 66), metal=(120, 116, 122), steam=(230, 236, 240))
    drop(m)
    pal(m, stone=(176, 132, 70), skin=(150, 110, 62))
    t = trunk(m)
    lo, hi = box(m, t)
    c = A((0, lo[1] + (hi[1] - lo[1]) * 0.66, lo[2] - 0.10))
    r = (hi[0] - lo[0]) * 0.50
    # the chest is a clock you could read across a square; it leans in as it is hurt
    m.add(t, lathe("brass", [(0, r * 1.12), (0.25, r * 1.16), (0.36, r * 1.0)], n=16, R=rotm("x", -90), at=c, box=1.0) + lathe("face", [(0.30, r * 1.0), (0.36, r * 0.96)], n=16, R=rotm("x", -90), at=c, box=0.4), gear=True)
    z = c[2] - 0.40
    for i in range(12):
        a = 30 * i
        d = A((sn(a), cs(a), 0))
        m.add(t, limb("dark", [A((c[0], c[1], z)) + d * r * 0.74, A((c[0], c[1], z)) + d * r * (0.92 if i % 3 else 0.96)], 0.035 if i % 3 else 0.06, n=4, box=0), gear=True)
    m.add(t, plate("dark", [(-0.05, -0.15), (0.05, -0.15), (0.09, r * 0.35), (0, r * 0.62), (-0.09, r * 0.35)], (0, c[1], z - 0.02), (cs(-50), sn(50), 0), (sn(-50), cs(50), 0), 0.02, 0.01, box=0) + plate("copper", [(-0.04, -0.2), (0.04, -0.2), (0.06, r * 0.5), (0, r * 0.86), (-0.06, r * 0.5)], (0, c[1], z - 0.05), (cs(20), -sn(20), 0), (sn(20), cs(20), 0), 0.02, 0.01, box=0) + blob("trim", (0, c[1], z - 0.05), 0.12, seg=(3, 7), box=0), gear=True)
    p = A((0, lo[1] + 0.25, 0))
    m.joint("Sway1", t, p)
    m.add("Sway1", limb("trim", [p, p - A((0, 1.05, 0))], 0.05, n=5, box=0.2) + lathe("brass", [(-0.1, 0.30), (0, 0.38), (0.1, 0.30)], n=12, R=rotm("x", 90), at=p - A((0, 1.3, 0)), box=0.5), gear=True)
    for i, (x, h_) in enumerate(((-0.8, 2.1), (-0.35, 2.7), (0.35, 2.4), (0.8, 1.8))):
        q = A((x, hi[1] - 0.6, hi[2] - 0.12))
        m.add(t, lathe("copper", [(0, 0.17), (h_, 0.15), (h_ + 0.05, 0.24), (h_ + 0.25, 0.22)], n=8, at=q, box=0.5), gear=True)
        m.add(t, blob("steam", q + A((0.05, h_ + 0.7, 0.1)), (0.34, 0.42, 0.34), seg=(4, 7), jag=0.1, box=0.2) + blob("steam", q + A((0.2, h_ + 1.35, 0.25)), (0.48, 0.5, 0.48), seg=(4, 7), jag=0.1, box=0.2), phase=2, gear=True)
    shoulders(m, lambda r_: cog("brass", (0.25, 0.1, 0), 1.0 * max(0.8, r_), 10, 0.14, (1, 0.35, 0)) + cog("copper", (0.45, 0.2, 0), 0.6 * max(0.8, r_), 8, 0.12, (1, 0.35, 0)))
    orbit(m, 5, 3.1, lambda q, i, a: cog("brass" if i % 2 else "copper", q, 0.46 + 0.08 * (i % 3), 8, 0.08, unit(A((sn(a), 0.3, cs(a))))))
    crown_(m, "trim", None, 12, 0.32, 0.6, w=0.2, lean=0.5)
    rage(m, "glow", back=None)
    for a in (-38, 14, 62, 150):
        d = A((sn(a), cs(a), 0))
        m.add(t, limb("glow", [A((0, c[1], z - 0.04)) + d * 0.1, A((0.08, c[1], z - 0.04)) + d * r * 0.55, A((0, c[1], z - 0.04)) + d * r * 1.05], [0.10, 0.08, 0.03], n=4, sq=0, box=0), phase=2, gear=True)
    return m


# (tb_colosseum: mk_fam_minotaurs)


@design("tb_coral")
def _(k):
    m = body(k, shellw=(250, 214, 200), shelli=(255, 176, 170), pearl=(255, 246, 236), coral=(250, 124, 122), trim=(236, 204, 140), weed=(90, 176, 150), glow=(180, 255, 240))
    drop(m)
    t = trunk(m)
    p = W.rear(m, 0.35, 0, 0.0)
    # a scallop the size of a door stands open behind it, pearls in the hollow
    n = 11
    for i in range(n):
        a = -82 + 164 * i / (n - 1)
        d = A((sn(a), cs(a), 0.18 + 0.10 * abs(sn(a))))
        L = 3.4 - 0.35 * abs(sn(a))
        m.add(t, limb("shellw" if i % 2 else "shelli", [p + A((0, -0.3, 0.05)), p + d * L * 0.55 + A((0, 0, 0.22)), p + d * L], [(0.14, 0.09), (0.40, 0.11), (0.36, 0.08)], n=6, sq=0, ref=unit(np.cross(d, A((0, 0, 1)))), box=0.8), gear=True)
        m.add(t, blob("pearl", p + d * L * 1.02, 0.17, seg=(4, 7), box=0.1), gear=True)
    crown_(m, "trim", None, 7, 0.85, 0.5, w=0.13, lean=0.4)
    c, r, J = hr_(m)
    for i in range(7):
        a = 360 / 7 * i
        m.add("Head", blob("pearl", c + A((sn(a) * 1.3 * r, (0.5 + (1.2 if i == 0 else 0.9)) * r, -cs(a) * 1.3 * r)), 0.15 * r * (1.5 if i == 0 else 1), seg=(5, 7), box=0.1), gear=True)
    # pincers for hands
    h = A(m.F["hand"])
    g = blob("coral", h + A((0, -0.15, -0.1)), (0.42, 0.55, 0.45), seg=(5, 8), box=0.8) + horn("coral", [h + A((0.10, -0.45, -0.2)), h + A((0.30, -1.05, -0.45)), h + A((0.05, -1.65, -0.55))], 0.30, 0.04, n=6, mid=1, box=0.6) + horn("shelli", [h + A((-0.15, -0.45, -0.15)), h + A((-0.32, -0.95, -0.35)), h + A((-0.08, -1.4, -0.5))], 0.20, 0.03, n=6, mid=1, box=0.3)
    m.pair("Fore", g, gear=True)
    shoulders(m, pauldron("shellw", "trim", 3, 1.1))
    W.beads(m, "pearl", n=11, drop=0.42)
    rage(m, "glow", back=None)
    erupt(m, t, ("coral", "glow"), 9, 1.4, 0.32, "horn", BACK, 3)
    for i in range(5):
        a = -60 + 30 * i
        d = A((sn(a), cs(a), 0.2))
        m.add(t, limb("glow", [p + d * 0.9 - A((0, 0, 0.12)), p + d * 1.9 + A((0.12, 0, 0.0)), p + d * 3.2 - A((0, 0, 0.12))], [0.05, 0.10, 0.02], n=4, sq=0, box=0), phase=2, gear=True)
    return m


@design("tb_crevasse")
def _(k):
    m = new(dict(k), ice=(150, 206, 246), ice2=(214, 238, 252), deep=(74, 124, 200), rune=(240, 250, 255), glow=(120, 220, 255), heart=(255, 96, 130), vein=(255, 170, 190), eye=(230, 250, 255), dark=(26, 40, 74))
    m.glow |= {"heart", "vein"}
    c = A((0, 2.6, 0))
    m.joint("Torso", None, c)
    # two walls of a crevasse for shoulders and, hung between them, the heart it keeps cold
    for s in (1, -1):
        m.add("Torso", hull("ice", [c + A((s * x, y, z)) for x, y, z in ((0.55, 1.35, -0.45), (1.45, 1.75, -0.25), (1.75, 1.15, 0.35), (0.75, 1.6, 0.55), (0.62, -0.75, -0.35), (1.05, -0.55, 0.30), (0.42, -1.25, 0.05), (1.55, 0.35, -0.5))], box=1.6))
        m.add("Torso", hull("deep", [c + A((s * x, y, z)) for x, y, z in ((0.42, 1.0, -0.2), (0.60, 1.2, 0.3), (0.42, -0.8, -0.15), (0.6, -0.6, 0.3), (0.72, 0.2, -0.3), (0.7, 0.2, 0.4))], box=0))
        for i in range(4):
            p = c + A((s * (0.9 + 0.22 * i), 1.45 - 0.1 * i, 0.15 * (i % 2)))
            m.add("Torso", gem("ice2" if i % 2 else "ice", p + A((s * 0.15, 0.55, 0.1)), 0.34, 2.0 - 0.25 * i, n=5, low=0.3, R=rotm("z", -s * (6 + 13 * i)), box=0.5))
    m.add("Torso", hull("deep", [c + A((x, y, z)) for x in (-0.62, 0.62) for y, z in ((1.05, 0.35), (-0.75, 0.30), (0.1, 0.55), (1.0, 0.62))], box=0.6))
    m.joint("Pulse1", "Torso", c + A((0, 0.15, -0.05)))
    q = c + A((0, 0.15, -0.05))
    m.add("Pulse1", blob("heart", q + A((-0.17, 0.12, 0)), (0.32, 0.36, 0.30), seg=(5, 8), box=0.7) + blob("heart", q + A((0.17, 0.10, 0)), (0.30, 0.33, 0.28), seg=(5, 8), box=0) + spike("heart", q + A((0.02, 0.05, 0)), q + A((0.05, -0.62, 0)), 0.36, n=7, box=0) + limb("vein", [q + A((0.05, 0.35, 0)), q + A((0.15, 0.72, 0.1)), q + A((0.45, 0.9, 0.2))], [0.10, 0.09, 0.05], n=5, box=0) + limb("vein", [q + A((-0.1, 0.35, 0)), q + A((-0.25, 0.70, 0.05)), q + A((-0.5, 0.75, 0.2))], [0.08, 0.07, 0.04], n=5, box=0))
    for s in (1, -1):
        m.add("Torso", limb("ice2", [c + A((s * 0.75, -0.25, -0.5)), c + A((s * 0.45, -0.05, -0.72)), c + A((s * 0.12, -0.30, -0.70))], [0.13, 0.10, 0.03], n=5, box=0.1), until=2)
        m.add("Torso", limb("ice2", [c + A((s * 0.80, 0.65, -0.5)), c + A((s * 0.45, 0.62, -0.75)), c + A((s * 0.10, 0.45, -0.72))], [0.14, 0.11, 0.03], n=5, box=0.1), until=2)
    h = c + A((0, 2.05, -0.25))
    m.joint("Head", "Torso", h - A((0, 0.4, 0)))
    m.add("Head", hull("ice2", [h + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.34, 0.30, -0.25), (0.42, 0.25, 0.25), (0.20, -0.52, -0.28), (0.14, 0.60, 0.1), (0.07, 0.0, -0.52))]) + eyes(h + A((0.18, 0.05, -0.40)), 0.24, 0.10, 16))
    m.F.update(headc=h, headr=0.5, crown=h + A((0, 0.6, 0)), chest=c)
    for i in range(7):
        a = -72 + 24 * i
        m.add("Head", gem("ice" if i % 2 else "rune", h + A((sn(a) * 0.35, 0.75 + 0.35 * cs(a), 0.05)), 0.16, 1.45 - 0.2 * abs(i - 3), n=5, low=0.25, R=rotm("z", -a * 0.55), box=0.2), gear=True)
    s0 = c + A((1.65, 1.15, 0))
    m.jpair("Arm", "Torso", s0)
    e = s0 + A((0.35, -1.15, 0.05))
    m.jpair("Fore", "Arm*", e)
    m.pair("Arm", gem("ice", lerp(s0, e, 0.5), 0.42, 1.55, n=6, R=rotm("z", 14), box=0.8))
    m.pair("Fore", gem("ice2", e + A((0.05, -0.75, -0.15)), 0.50, 1.85, n=6, low=0.6, R=rotm("x", 8), box=0.9))
    for i in range(3):
        b = e + A((0.05 + 0.22 * (i - 1), -1.55, -0.3))
        m.pair("Fore", spike("rune", b, b + A((0.10 * (i - 1), -0.85, -0.35)), 0.13, n=4, box=0.15))
    m.F.update(sh=s0, el=e, hand=e + A((0.05, -1.5, -0.3)), wr=e + A((0, -1.3, -0.2)), grip=e + A((0.05, -1.6, -0.3)), armw=0.7, armJ="Fore", handJ="Fore")
    for i in range(8):  # (below there is only a skirt of icicles)
        a = 45 * i + 20
        p = c + A((sn(a) * 0.55, -0.85, -cs(a) * 0.35 + 0.05))
        m.add("Torso", spike("ice" if i % 2 else "ice2", p, p + A((sn(a) * 0.18, -1.35 - 0.3 * (i % 3), -cs(a) * 0.1)), 0.26, n=5, box=0.4))
    orbit(m, 6, 2.6, lambda p, i, a: gem("ice" if i % 2 else "rune", p, 0.26, 1.0, n=5, box=0.5), y=2.6)
    for s in (1, -1):  # (hurt: the walls are pushed apart by the heart; its veins run through the ice)
        for y0, x1 in ((0.45, 1.6), (0.05, 1.45), (-0.35, 1.0)):
            P = [c + A((s * 0.2, y0, -0.35)), c + A((s * 0.75, y0 + 0.15, -0.62)), c + A((s * 1.1, y0 + 0.05, -0.60)), c + A((s * x1, y0 + 0.5, -0.48))]
            m.add("Torso", limb("heart", P, [0.13, 0.11, 0.09, 0.03], n=5, sq=0, box=0), phase=2, gear=True)
        for i in range(3):
            q2 = c + A((s * (0.75 + 0.35 * i), 1.6, 0.2))
            m.add("Torso", gem("heart", q2 + A((s * 0.15, 0.5, 0.1)), 0.24, 1.6, n=5, low=0.3, R=rotm("z", -s * (14 + 14 * i)), box=0.2), phase=2, gear=True)
    m.add("Pulse1", blob("vein", q, (0.62, 0.62, 0.5), seg=(5, 8), box=0.3), phase=2, gear=True)
    m.clear["vein"] = 0.35
    return m


@design("tb_crypt")
def _(k):
    m = body(k, bone=(226, 220, 196), bone2=(186, 178, 156), metal=(86, 90, 106), cloth=(40, 66, 70), cloth2=(28, 46, 52), glow=(150, 255, 220), trim=(200, 190, 150), candle=(244, 236, 210), flame=(150, 255, 210), flame2=(230, 255, 240))
    drop(m)
    t = trunk(m)
    # his armour is other people: a rib cage over the mail, skulls for shoulders, a sword of spines
    for u in range(5):
        for s in (1, -1):
            P = [W.front(m, 0.95 - 0.14 * u, s * x, 0.10 if x > 0.1 else 0.16) for x in (0.06, 0.55, 0.92)]
            m.add(t, limb("bone", P, [(0.05, 0.09), (0.055, 0.10), (0.04, 0.07)], n=5, sq=0, box=0.15), gear=True)
    m.add(t, limb("bone2", [W.front(m, 1.0, 0, 0.18), W.front(m, 0.35, 0, 0.20)], [0.12, 0.08], n=5, box=0), gear=True)
    shoulders(m, lambda r: X.skull("bone", (0.28 * r, 0.35 * r, -0.05), 0.98 * r))
    c, r, J = hr_(m)
    crown_(m, "bone", None, 9, 0.95, 0.5, w=0.2, lean=0.25)
    g = limb("cloth", [(0, -0.75, 0), (0, 0.25, 0)], 0.075, n=6, box=0.3) + block("bone2", (0, 0.32, 0), (0.95, 0.20, 0.24), 0.05, box=0.3) + X.skull("bone", (0, 0.42, -0.12), 0.26)
    for i in range(9):
        y = 0.62 + 0.36 * i
        w = 0.36 - 0.02 * i
        g = g + block("bone" if i % 2 else "bone2", (0, y, 0), (w * 0.75, 0.32, 0.20), 0.05, box=0.5)
        for s in (1, -1):
            g = g + spike("bone", (s * w * 0.3, y, 0), (s * w * 1.35, y + 0.28, 0), 0.10, n=4, box=0.1)
    hold(m, g + spike("bone", (0, 3.75, 0), (0, 4.5, 0), 0.17, n=4, box=0.2), 40)
    W.cape(m, "cloth", None, 1.15, 0.75, "cloth2")
    for i, (x, u) in enumerate(((-0.55, 1.0), (0.55, 1.0), (-0.25, 1.02), (0.3, 1.02))):
        p = W.rear(m, u, x, 0.02)
        m.add(t, lathe("candle", [(0, 0.11), (0.42 + 0.12 * i, 0.09)], n=6, at=p, box=0.1) + tuft("flame", p + A((0, 0.42 + 0.12 * i, 0)), (0, 1, 0), 0.42, 0.16, 0, thick=1), gear=True, rank=3)
    rage(m, "glow", back="fire", L=1.6, n=8, w=0.35)
    erupt(m, t, "bone", 6, 1.4, 0.24, "horn", BACK, 6)
    return m


@design("tb_den")
def _(k):
    m = body(k, bone=(236, 226, 200), flower=(255, 190, 120), flower2=(240, 130, 150), leaf=(120, 150, 84), cub=(142, 104, 78), cub2=(190, 150, 118), glow=(255, 150, 70), claw=(244, 234, 208))
    broad(m, 1.18, 1.0, 1.12)
    grow(m, "Head", 1.18)
    F = m.F
    lo, hi = box(m, "Body")
    # two cubs ride her; they are gone when she is hurt, and then she stands up in spikes of fur
    for x, z, a in ((0.42, 0.35, 20), (-0.45, 0.80, -15)):
        p = A((x, hi[1] + 0.15, z))
        g = blob("cub", p, (0.42, 0.36, 0.52), seg=(5, 8), box=0.7) + blob("cub", p + A((0, 0.30, -0.48)), 0.33, seg=(5, 8), box=0.4) + blob("cub2", p + A((0, 0.22, -0.78)), (0.16, 0.13, 0.15), seg=(4, 6), box=0) + blob("dark", p + A((0, 0.27, -0.92)), 0.05, seg=(3, 5), box=0)
        for s in (1, -1):
            g = g + blob("cub", p + A((s * 0.22, 0.56, -0.42)), 0.11, seg=(3, 6), box=0) + blob("dark", p + A((s * 0.12, 0.37, -0.76)), 0.045, seg=(3, 5), box=0) + limb("cub", [p + A((s * 0.32, 0, -0.2)), p + A((s * 0.55, -0.38, -0.3))], [0.13, 0.10], n=5, box=0)
        m.add("Body", g.turn(rotm("y", a), p), gear=True, until=2)
    n = A(m.joints["Head"]["at"])
    for i in range(11):
        a = -110 + 22 * i
        p = n + A((sn(a) * F["W"] * 0.62, -cs(a) * 0.62 - 0.05, -0.05 + 0.2 * abs(sn(a))))
        m.add("Body", horn("bone", [p, p + A((sn(a) * 0.12, -0.35, -0.12)), p + A((sn(a) * 0.08, -0.72 + 0.1 * abs(i - 5) * 0.4, -0.30))], 0.11, 0.02, n=5, mid=1, box=0.1), gear=True)
    c, r, J = hr_(m)
    for i in range(7):
        a = -90 + 30 * i
        q = c + A((sn(a) * r * 0.85, r * (0.62 + 0.25 * cs(a)), 0.05))
        for e in range(5):
            m.add("Head", tuft("flower" if i % 2 else "flower2", q, (sn(72 * e), cs(72 * e), -0.35), 0.22 * r, 0.16 * r, 0.1, up=(0, 0, -1), thick=0.2), gear=True, rank=2)
        m.add("Head", tuft("leaf", q, (sn(a), 0.4, 0.4), 0.34 * r, 0.2 * r, 0.1, thick=0.1), gear=True)
    for s in "RL":
        J = "Shin%s1" % s
        at = A(m.joints[J]["at"])
        x = (box(m, J)[0][0] + box(m, J)[1][0]) / 2
        z = box(m, J)[0][2]
        for i in range(4):
            b = A((x + 0.17 * (i - 1.5), 0.18, z + 0.12))
            m.add(J, horn("claw", [b, b + A((0, 0.12, -0.35)), b + A((0, -0.14, -0.78))], 0.10, 0.015, n=5, mid=1, box=0.1))
    erupt(m, "Body", "hair", 14, 1.35, 0.36, "tuft", BACK, 3, apart=0.3)
    rage(m, "glow", back=None)
    return m


@design("tb_drowned")
def _(k):
    m = body(k, wood=(116, 88, 66), wood2=(84, 64, 52), sail=(214, 206, 180), rope=(190, 164, 118), trim=(238, 200, 104), barn=(206, 196, 178), glow=(150, 255, 224), lamp=(255, 226, 130), iron=(96, 106, 116))
    m.glow |= {"lamp"}
    t = "Body"
    lo, hi = box(m, t)
    o = A((0, hi[1] - 0.55, 0.15))
    R = euler(z=-12, x=10)
    f = lambda g: g.turn(R).move(o)  # noqa: E731
    # it wears a ship: the hull upside its head, a broken mast, a sail, a stern lamp
    P = []
    for z, w, y0 in ((-1.75, 0.10, 0.75), (-1.0, 0.72, 0.28), (0.0, 1.0, 0.10), (1.0, 0.92, 0.20), (1.45, 0.75, 0.45)):
        for s in (1, -1):
            P += [A((s * w, 1.15 + 0.12 * abs(z), z)), A((s * w * 0.55, y0, z))]
    m.add(t, f(hull("wood", P, box=1.8)), gear=True)
    for i in range(3):
        y = 0.55 + 0.26 * i
        for s in (1, -1):
            m.add(t, f(limb("wood2", [(s * 0.12, y + 0.35, -1.82), (s * (0.62 + 0.07 * i), y + 0.10, -1.0), (s * (0.86 + 0.07 * i), y, 0.0), (s * (0.80 + 0.07 * i), y + 0.08, 1.0)], (0.06, 0.05), n=4, box=0)), gear=True)
    mast = f(limb("wood2", [(0, 0.9, 0.0), (0.05, 3.9, 0.1)], [0.14, 0.09], n=6, box=0.6) + limb("wood2", [(-1.2, 3.1, 0.05), (1.2, 3.25, 0.05)], 0.075, n=5, box=0.2) + plate("sail", [(-1.1, 0), (1.1, 0.12), (0.95, -1.0), (0.45, -1.45), (0.15, -1.05), (-0.35, -1.6), (-0.95, -1.15)], (0, 3.1, -0.05), (1, 0, 0), (0, 1, 0), 0.02, 0.02, bend=0.0, box=0.8))
    m.add(t, mast, gear=True, until=2)
    m.add(t, f(limb("wood2", [(0, 0.9, 0.0), (0.03, 2.0, 0.05)], [0.14, 0.12], n=6, box=0.3) + X.fire((0.03, 1.95, 0.05), 2.4, 0.6, 5, slot="glow", core="lamp")), phase=2, gear=True)
    for i in range(7):
        a = 360 / 7 * i
        b = A((sn(a) * 0.95, 1.18, -cs(a) * 0.95))
        m.add(t, f(spike("trim", b, b + A((sn(a) * 0.25, 0.85 if i % 2 else 1.2, -cs(a) * 0.25)), 0.15, n=4, box=0.15)), gear=True)
    lantern_on(m, t, o + R @ A((0, 1.55, -1.75)), 1.1, 0.25, "iron", "lamp", name="Sway1")
    for i, (p, d) in enumerate(skin(m, t, 9, lambda p, d: -abs(d[1]) + 0.8, 3, 0.4, gear=False)):
        m.add(t, lathe("barn", [(0, 0.20), (0.18, 0.12), (0.2, 0.07)], n=6, R=basis(d), at=p, box=0.1), gear=True)
    # an anchor in one arm
    J = "Tent5b" if "Tent5b" in m.joints else "Tent1b"
    q = A(m.joints[J]["at"])
    m.add(J, limb("iron", [q, q + A((0.1, 1.9, -0.2))], 0.11, n=6) + limb("iron", [q + A((-0.7, 0.35, -0.1)), q + A((-0.45, -0.15, 0)), q + A((0, -0.35, 0)), q + A((0.45, -0.15, 0)), q + A((0.75, 0.35, -0.1))], [0.04, 0.13, 0.16, 0.13, 0.04], n=6, box=0.6) + ring("iron", q + A((0.1, 2.1, -0.2)), 0.22, 0.07, n=8, axis=(0, 0, 1), box=0), gear=True)
    for i in range(1, 9):
        J = "Tent%d" % i
        if J in m.joints:
            cracks(m, J, "glow", 2, 0.9, 0.09, OUTW, i, apart=0.3)
    rage(m, "glow", back=None)
    return m


@design("tb_forge")
def _(k):
    m = body(k, metal=(110, 106, 116), iron=(82, 80, 90), trim=(224, 160, 82), glow=(255, 170, 70), rune=(255, 190, 90), stone=(120, 112, 110), hair=(214, 110, 52), leather=(110, 72, 50), coal=(60, 52, 54))
    m.glow |= {"rune"}
    drop(m)
    # an anvil on his back that he can be thrown over, a hammer as big as he is
    a = block("iron", (0, 0.05, 0.62), (1.75, 0.55, 0.72), 0.06, box=1.0) + block("iron", (0, -0.38, 0.62), (0.75, 0.45, 0.55), 0.06, top=1.25, box=0.5) + block("iron", (0, -0.75, 0.62), (1.2, 0.34, 0.75), 0.06, box=0.4) + spike("iron", (0.85, 0.12, 0.62), (1.75, 0.22, 0.62), 0.27, n=6, box=0.4)
    back(m, a, 0.62, 0.0)
    back(m, X.fire((0, 0.3, 0.6), 1.9, 0.55, 5), 0.62, 0.0, phase=2)
    g = limb("leather", [(0, -1.3, 0), (0, 1.9, 0)], 0.10, n=6) + block("metal", (0, 2.15, 0), (0.95, 0.95, 1.95), 0.14, box=1.6) + band("trim", (0, 2.15, 0.62), 0.50, 0.50, 0.16, 0.05, n=8, sq=0.8, R=rotm("x", 90), box=0) + band("trim", (0, 2.15, -0.62), 0.50, 0.50, 0.16, 0.05, n=8, sq=0.8, R=rotm("x", 90), box=0)
    for s in (1, -1):
        g = g + X.cracks([[(s * 0.49, 2.45, -0.3), (s * 0.49, 2.1, -0.1), (s * 0.49, 2.35, 0.1), (s * 0.49, 1.85, 0.3)], [(s * 0.49, 2.4, 0.3), (s * 0.49, 1.9, -0.3)]], 0.07, "rune")
    hold(m, g, 30)
    shoulders(m, pauldron("metal", "trim", 2, 1.25, 1, "trim"))
    beard(m, "hair", 1.7, 9, 0.34)
    c, r, J = hr_(m)
    for s in (1, -1):
        onhead(m, band("trim", (s * 0.28, -1.35, -0.95), 0.18, 0.16, 0.2, 0.04, n=7, sq=0, box=0))

    def rune(p, i, a):
        S = [[(-0.2, -0.3), (-0.2, 0.3), (0.2, 0.05), (-0.2, -0.05)], [(0, -0.3), (0, 0.3), (0.22, 0.1)], [(-0.2, 0.3), (0.2, 0), (-0.2, -0.3)], [(-0.2, -0.3), (0, 0.3), (0.2, -0.3)]][i % 4]
        d = unit(A((p[0], 0, p[2])))
        u = np.cross(UP, d)
        return block("stone", p, (0.62, 0.85, 0.18), 0.05, R=basis(UP, d), box=0.6) + limb("rune", [p + d * 0.12 + u * x + UP * y for x, y in S], 0.05, n=4, sq=0, box=0)

    orbit(m, 4, 2.3, rune)
    rage(m, "flame", back=None)
    beard(m, None, 1.9, 7, 0.3, z=-1.0, flame=True, phase=2)
    return m


@design("tb_fort")
def _(k):
    m = body(k, cloth=(150, 58, 44), cloth2=(104, 40, 36), wood=(150, 112, 72), wood2=(110, 80, 52), metal=(130, 128, 134), trim=(230, 186, 84), paper=(238, 226, 196), rope=(206, 176, 122), glow=(255, 190, 110))
    drop(m, "L")
    bare(m, "Head")
    # the whole storeroom is on his back
    for i, (x, y, z, w, h_, a) in enumerate(((-0.45, -0.55, 0.62, 1.05, 0.95, 0), (0.55, -0.45, 0.60, 0.95, 1.05, 6), (0.0, 0.52, 0.62, 1.25, 1.0, -7), (-0.30, 1.42, 0.60, 0.85, 0.75, 12), (0.45, 1.35, 0.58, 0.70, 0.62, -18), (0.05, 2.05, 0.58, 0.62, 0.55, 24))):
        g = block("wood", (0, 0, 0), (w, h_, 0.95), 0.03, box=0.9)
        for s in (1, -1):
            g = g + block("wood2", (s * w * 0.42, 0, 0), (0.13, h_ * 1.04, 1.02), 0.01, box=0) + block("wood2", (0, s * h_ * 0.42, 0), (w * 1.02, 0.12, 1.02), 0.01, box=0)
        back(m, g.turn(rotm("z", a)).move(x, y, z), 0.55, -0.05, until=2 if i >= 3 else 0)
    back(m, limb("rope", [(-0.95, -0.9, 0.2), (-0.6, 0.6, 1.15), (0.6, 0.7, 1.15), (0.95, -0.8, 0.2)], 0.05, n=4, box=0), 0.55, 0)
    back(m, X.fire((0, 0.9, 0.6), 2.3, 0.65, 5), 0.55, 0, phase=2)
    # a tricorn, spectacles, keys, the ledger
    g = lathe("cloth2", [(0.42, 0.98), (0.95, 0.80), (1.1, 0.45)], n=10)
    for i in range(3):
        a = 60 + 120 * i
        g = g + plate("cloth", [(-1.35, 0), (1.35, 0), (0.75, 0.75), (-0.75, 0.75)], (sn(a) * 0.80, 0.45, -cs(a) * 0.80), (cs(a), 0, sn(a)), (sn(a) * 0.28, 1, -cs(a) * 0.28), 0.05, 0.04, edge="trim", box=0.5)
    onhead(m, g + tuft("paper", (0.55, 0.9, 0.35), (0.7, 0.5, 1), 1.6, 0.34, 0.25))
    specs(m, "trim", "paper")
    p = A(m.F["hand"]) * A((-1, 1, 1))
    m.add("ForeL" if "ForeL" in m.joints else "ArmL", (block("cloth2", (0, 0, 0), (0.95, 1.2, 0.10), 0.02, box=0.8) + block("paper", (0, 0, -0.09), (0.85, 1.1, 0.12), 0.01, box=0) + join([block("dark", (0, 0.35 - 0.16 * i, -0.16), (0.6 - 0.1 * (i % 3), 0.04, 0.02), 0, box=0) for i in range(5)])).turn(euler(x=-35, y=15)).move(p + A((-0.1, 0.15, -0.45))), gear=True)
    h, (w, d) = W.ribs_at(m, 0.02)
    for i in range(4):
        q = h + A((w + 0.12, -0.15, -0.15 + 0.12 * i))
        m.add("Torso", ring("trim", q, 0.07, 0.02, n=6, axis=(1, 0, 0), box=0) + limb("trim", [q, q - A((0, 0.42 + 0.06 * (i % 2), 0))], 0.025, n=3, box=0) + block("trim", q - A((0, 0.42, -0.04)), (0.03, 0.10, 0.09), 0, box=0), gear=True)
    rage(m, "flame", back=None)
    return m


@design("tb_giant")
def _(k):
    m = body(k, fur=(104, 84, 72), fur2=(78, 62, 54), metal=(116, 116, 126), iron=(88, 88, 98), trim=(222, 178, 88), marble=(224, 218, 204), marble2=(190, 184, 172), glow=(160, 226, 255), hair=(188, 96, 52))
    drop(m)
    broad(m, 1.12)
    # he pulled up a pillar of the hall and never put it back
    g = lathe("marble", [(-1.2, 0.30), (2.6, 0.38)], n=10, box=1.6) + lathe("marble2", [(2.6, 0.50), (2.75, 0.66), (3.05, 0.66)], n=10, box=0.6) + block("marble2", (0, 3.25, 0), (1.55, 0.42, 1.55), 0.06, box=1.0) + lathe("marble2", [(-1.45, 0.46), (-1.2, 0.42)], n=10, box=0.3)
    for i in range(10):
        a = 36 * i
        g = g + limb("marble2", [(sn(a) * 0.31, -1.1, cs(a) * 0.31), (sn(a) * 0.39, 2.55, cs(a) * 0.39)], 0.035, n=3, box=0)
    hold(m, g, 48)
    crown_(m, "iron", "glow", 8, 0.62, 0.55, style="gothic", w=0.26, lean=0.08)
    beard(m, "hair", 2.0, 9, 0.36)
    W.collar(m, "fur", n=16, L=1.0, w=0.55, rows=2, spread=0.9, k=1.35)
    W.cape(m, "fur2", None, 1.2, 0.5, "fur")
    c = W.front(m, 0.98, 0, 0.12)
    m.add("Torso", limb("trim", [W.front(m, 1.02, x, 0.12) - A((0, 0.25 * (1 - x * x), 0)) for x in (-0.75, -0.4, 0, 0.4, 0.75)], 0.13, n=6, box=0.3) + blob("trim", W.front(m, 1.02, 0.75, 0.12), 0.2, seg=(4, 7), box=0) + blob("trim", W.front(m, 1.02, -0.75, 0.12), 0.2, seg=(4, 7), box=0), gear=True)
    rage(m, "glow", back="crystal", L=1.9, n=8, w=0.42)
    shoulders(m, cluster("glow", 4, 1.9, 0.4, (0.6, 1, 0)), phase=2)
    return m


@design("tb_graveyard")
def _(k):
    m = body(k, moon=(230, 238, 255), moon2=(170, 190, 236), cloth=(56, 66, 112), cloth2=(38, 44, 78), trim=(200, 214, 250), glow=(210, 226, 255), metal=(180, 192, 214), wood=(74, 64, 80), stone=(140, 146, 160))
    m.glow |= {"moon"}
    drop(m)
    c, r, J = hr_(m)
    # the moon stands behind his head and its horns come round him; a scythe made of the same light
    p = c + A((0, 0.4 * r, 1.25 * r))
    R_ = 3.4 * r
    P, W2 = [], []
    for i in range(15):
        u = i / 14
        a = 35 + 290 * u
        P.append(p + A((sn(a + 0) * R_, cs(a) * R_, 0)))
        W2.append((0.06 + 0.75 * r * sn(180 * u), 0.10 + 0.16 * r * sn(180 * u)))
    m.add("Head", limb("moon", P, [(b, a) for a, b in W2], n=6, sq=0, ref=(0, 0, 1), box=1.0), gear=True, until=2)
    m.add("Head", limb("heartm", P, [(b, a) for a, b in W2], n=6, sq=0, ref=(0, 0, 1), box=1.0), gear=True, phase=2)
    m.slots["heartm"] = (255, 90, 110)
    m.glow |= {"heartm"}
    m.point("moon", "Head", p)
    # chains from the moon's horns, a grave lantern
    for s in (1, -1):
        for i in range(5):
            q = p + A((s * (R_ * 0.62 - 0.08 * i), R_ * 0.72 * -1 - 0.26 * i, -0.05))
            m.add("Head", ring("metal", q, 0.10, 0.03, n=6, axis=(1, 0, 0) if i % 2 else (0, 0, 1), box=0), gear=True)
    hold(m, limb("wood", [(0, -2.0, 0.1), (0, 0.3, 0), (0, 3.1, 0.15)], 0.08, n=6, mid=1) + limb("moon", [(0, 3.0, 0.2), (0, 3.45, -0.55), (0, 3.25, -1.6), (0, 2.35, -2.55)], [(0.06, 0.24), (0.06, 0.36), (0.05, 0.28), (0.012, 0.03)], n=4, sq=0, ref=(1, 0, 0), mid=1, box=0.8), 8)
    q = A(m.F["hand"]) * A((-1, 1, 1))
    lantern_on(m, "ForeL" if "ForeL" in m.joints else "ArmL", q, 1.5, 0.3, "metal", "glow")
    W.shawl(m, "cloth2", 12, 0.9, "trim") if "P" in m.F else mantle(m, "cloth2", trim="trim")
    lo, hi = box(m, trunk(m))
    for s in (1, -1):  # (headstones on the shoulders)
        g = plate("stone", [(-0.34, 0), (0.34, 0), (0.34, 0.75), (0.2, 1.0), (-0.2, 1.0), (-0.34, 0.75)], (s * 0.62, hi[1] - 0.35, 0.05), (cs(20 * s), 0, sn(20 * s)), (s * 0.35, 1, 0.1), 0.10, 0.05, box=0.6)
        m.add(trunk(m), g, gear=True)
    erupt(m, trunk(m), "heartm", 8, 1.2, 0.3, "fire", BACK, 3)
    rage(m, "heartm", back=None)
    return m


@design("tb_grove")
def _(k):
    m = body(k, moss=(120, 158, 74), leaf=(126, 172, 74), leaf2=(168, 190, 84), lamp=(255, 214, 110), cap=(120, 220, 200), stem=(226, 226, 206), metal=(96, 84, 74), glow=(255, 214, 110))
    m.glow |= {"lamp", "cap"}
    c, r, J = hr_(m)
    # a crown of boughs wider than it is tall, hung with the lanterns of those who asked it things
    P = [(0.35, 0.7, 0.1), (1.35, 1.75, 0.3), (2.7, 2.55, 0.2), (3.7, 3.7, -0.1)]
    g = limb("skin", P, [0.42, 0.34, 0.24, 0.05], n=6, mid=1, box=1.0) + limb("skin", [P[1], (1.2, 3.1, 0.3), (1.75, 4.2, 0.1)], [0.26, 0.18, 0.03], n=5, mid=1, box=0.5) + limb("skin", [P[2], (3.1, 2.3, -0.6), (3.9, 2.45, -1.1)], [0.2, 0.13, 0.02], n=5, mid=1, box=0.2) + limb("skin", [P[2], (2.75, 3.5, 0.5), (3.0, 4.3, 0.6)], [0.18, 0.12, 0.02], n=5, box=0.2)
    for i, q in enumerate(((3.7, 3.7, -0.1), (1.75, 4.2, 0.1), (3.0, 4.3, 0.6), (2.2, 2.7, 0.2), (3.9, 2.45, -1.1), (1.2, 3.0, 0.4))):
        for e in range(4):
            g = g + tuft("leaf" if (i + e) % 2 else "leaf2", q, (sn(90 * e + 30 * i), 0.7, cs(90 * e + 30 * i)), 0.85, 0.5, 0.25, thick=0.2)
    onhead(m, g + g.mirror())
    for i, q in enumerate(((2.65, 2.4, 0.1), (1.35, 1.75, 0.2), (3.3, 2.35, -0.8))):
        for s in (1, -1):
            lantern_on(m, "Head", c + A((s * q[0] * r, q[1] * r, q[2] * r)), 1.0, 0.4, "metal", "lamp", name="Sway%d" % (2 * i + (1 if s > 0 else 2)))
    beard(m, "moss", 2.6, 9, 0.5)
    t = trunk(m)
    for i, (p, d) in enumerate(skin(m, t, 7, OUTW, 3, 0.7)):
        m.add(t, W.mushrooms(p, 1.5, 3, seed=i, d=d), gear=True)
    erupt(m, t, "flame", 8, 1.9, 0.45, "fire", BACK, 3)
    rage(m, "flame", back=None)
    for s in (1, -1):
        for q in ((3.7, 3.7, -0.1), (1.75, 4.2, 0.1), (2.2, 2.7, 0.2)):
            m.add("Head", X.fire(c + A((s * q[0] * r, q[1] * r, q[2] * r)), 1.7, 0.45, 3), phase=2, gear=True)
    return m


@design("tb_hive")
def _(k):
    m = body(k, amber=(255, 178, 60), amber2=(255, 214, 120), trim=(240, 196, 90), glow=(255, 214, 110), wing=(255, 226, 160), wing2=(236, 176, 84))
    m.glow |= {"amber2"}
    m.pieces = [q for q in m.pieces if not q[0].startswith("Wing")]
    at = A(m.joints["WingR"]["at"])
    m.clear["wing"] = 0.25
    # four panes of honey glass on black veins, each as long as the body
    for (dx, dy, dz), L, w in (((1, 0.55, -0.15), 4.3, 0.62), ((1, 0.10, 0.75), 3.4, 0.55)):
        d = unit(A((dx, dy, dz)))
        v = unit(np.cross(d, A((0, 1, 0.3))))
        m.pair("Wing", plate("wing", [(0, -w * 0.25), (L * 0.35, -w * 0.9), (L * 0.8, -w), (L, -w * 0.2), (L * 0.85, w * 0.75), (L * 0.4, w * 0.6), (0, w * 0.25)], at, d, v, 0.02, 0.02, edge="wing2", box=1.0) + limb("wing2", [at, at + d * L * 0.5 - v * w * 0.2, at + d * L * 0.95], [0.08, 0.05, 0.02], n=4, sq=0, box=0) + limb("wing2", [at + d * L * 0.3, at + d * L * 0.6 + v * w * 0.4], [0.04, 0.02], n=4, box=0), gear=True)
    c, r, J = hr_(m)
    crown_(m, "trim", None, 9, 1.15, 0.6, w=0.2, lean=0.3)
    for i in range(5):
        a = -60 + 30 * i
        onhead(m, gem("amber2", (sn(a) * 1.05, 0.95 + 0.3 * cs(a), -cs(a) * 0.85), 0.24, 0.6, n=6, box=0.1))
    F = m.F
    grow(m, "Abdomen", 1.35)
    erupt(m, "Abdomen", ("amber", "amber2"), 7, 0.95, 0.36, "crystal", UPW, 3, phase=0)
    lo, hi = box(m, "Body")
    m.add("Body", gem("amber2", (0, hi[1] + 0.12, (lo[2] + hi[2]) / 2), 0.55, 0.9, 0.6, n=7, box=0.4) + ring("trim", (0, hi[1] - 0.02, (lo[2] + hi[2]) / 2), 0.55, 0.09, n=10, box=0), gear=True)

    m.add("Body", ruff("hair" if "hair" in m.slots else "trim", (0, (lo[1] + hi[1]) / 2, lo[2] + 0.1), (hi[0] - lo[0]) * 0.5, (hi[1] - lo[1]) * 0.5, (0, 0.2, -1), 13, 0.7, 0.36, 0.8, rows=2, seed=4), gear=True)
    erupt(m, "Body", "glow", 7, 1.5, 0.4, "crystal", UPW, 5)
    cracks(m, "Abdomen", "glow", 5, 1.0, 0.09, OUTW, 3)
    rage(m, "glow", back=None)
    return m

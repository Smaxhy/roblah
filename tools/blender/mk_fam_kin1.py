"""the strange folk, one: gloomhorns, cinderfolk, hermits, glassborn, rollbacks"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
import mk_heads as H
import mk_wear as W
from mk_fam_folk1 import hold, off
from mk_kinds import design, new


# ── gloomhorns: deer of the dusk, with lamps in their antlers ────────────────
def deer(k, bulk=1.0, neckup=1.25, L=2.3, leg=1.95, hs=0.40, ears=1.0, tail_=True, **slots):
    m = new(k, **dict(dict(hoof=(40, 36, 44), horn=K.mix(K.hexc(k["a"]), (255, 255, 255), 0.1), hair=K.mul(K.hexc(k["c"]), 1.5), bone=(230, 222, 200), trim=(214, 180, 110), metal=(120, 110, 100), leather=(110, 80, 60), dark=(22, 20, 28)), **slots))
    B.quad(m, L=L, W_=0.82 * bulk, H=1.02 * bulk, leg=leg, legw=0.27 * (0.5 + 0.5 * bulk), chest=1.08, hips=1.0, waist=0.74, neck=(0.02, 0.18), nr=0.36 * bulk, paw="hoof", claws=None, pawslot="hoof", hock=0.30, stance=0.34, thigh=1.15)
    F = m.F
    n = F["head"]
    # (the neck turns on its own joint: a deer's is half its height)
    del m.joints["Head"]
    m.order.remove("Head")
    m.joint("Neck", "Body", n)
    hd = n + A((0, neckup, -0.42))
    m.add("Neck", limb("skin", [n + A((0, -0.15, 0.15)), lerp(n, hd, 0.5) + A((0, 0.0, 0.06)), hd], [(0.34 * bulk, 0.44 * bulk), (0.25 * bulk, 0.30 * bulk), (0.21, 0.23)], n=8, sq=0.1, mid=1) + limb("skin2", [n + A((0, -0.25, -0.06)), lerp(n, hd, 0.5) + A((0, 0, -0.08)), hd + A((0, -0.05, -0.05))], [(0.24 * bulk, 0.36 * bulk), (0.18 * bulk, 0.25 * bulk), (0.15, 0.18)], n=7, sq=0.1, box=0))
    m.joint("Head", "Neck", hd)
    r = hs
    c = hd + A((0, 0.16, -0.18))
    F.update(neckup=neckup, headc=c, headr=r, crown=c + A((0, r * 0.7, 0)))
    m.add("Head", limb("skin", [c + A((0, 0, r * 0.75)), c, c + A((0, -r * 0.18, -r * 0.95)), c + A((0, -r * 0.40, -r * 1.85))], [(r * 0.55, r * 0.60), (r * 0.70, r * 0.72), (r * 0.44, r * 0.46), (r * 0.27, r * 0.28)], n=8, sq=0.15, mid=1) + blob("dark", c + A((0, -r * 0.34, -r * 2.0)), (r * 0.22, r * 0.17, r * 0.14), seg=(4, 6), box=0) + eyes(c + A((r * 0.52, r * 0.14, -r * 0.62)), r * 0.52, r * 0.40, 10))
    m.joint("Jaw", "Head", c + A((0, -r * 0.35, -r * 0.35)))
    m.add("Jaw", limb("skin2", [c + A((0, -r * 0.50, -r * 0.3)), c + A((0, -r * 0.66, -r * 1.65))], [(r * 0.34, r * 0.18), (r * 0.18, r * 0.11)], n=6, sq=0.3, box=0.5))
    q = H.ear("skin", "skin2", c + A((r * 0.50, r * 0.45, r * 0.30)), c + A((r * (1.05 + 0.65 * ears), r * (0.75 + 0.6 * ears), r * 0.55)), r * (0.40 + 0.18 * ears))
    m.add("Head", q + q.mirror())
    if tail_:
        t = F["tail"]
        m.joint("Tail", "Body", t)
        m.add("Tail", tuft("skin", t, (0, 0.35, 1), 0.55, 0.28, 0.3, thick=0.6) + tuft("bone", t - A((0, 0.08, 0)), (0, 0.1, 1), 0.48, 0.26, 0.3, thick=0.6))
    return m


def rack(m, tines=3, span=1.0, tall=1.0, r=0.085, slot="horn", back=0.25):
    """antlers; returns where lamps may hang (right side)"""
    c, hr = m.F["headc"], m.F["headr"]
    p0 = c + A((hr * 0.32, hr * 0.55, hr * 0.20))
    P = [p0, p0 + A((0.38 * span, 0.42 * tall, 0.25 * back)), p0 + A((0.78 * span, 1.05 * tall, 0.30 * back)), p0 + A((0.66 * span, 1.72 * tall, -0.10))]
    g = limb(slot, P, [r * 1.25, r * 1.1, r * 0.85, r * 0.15], n=6, sq=0, mid=1)
    tips = [P[3]]
    for i in range(tines):
        u = 0.45 + 2.2 * i / max(1, tines)
        j = min(2, int(u))
        b = lerp(P[j], P[j + 1], u - j)
        d = A((0.10 + 0.32 * (i % 2) - 0.12, 0.62, -0.42 + 0.30 * (i % 2)))
        e = b + d * (0.85 * tall)
        g = g + limb(slot, [b, lerp(b, e, 0.5) + A((0.06, -0.04, -0.06)), e], [r * 0.85, r * 0.65, r * 0.12], n=5, sq=0, box=0.2)
        tips.append(e)
    m.pair("~", g) if False else m.add("Head", g + g.mirror())
    return tips, P


def lamp(m, i, p, k=1.0):
    J = "Sway%d" % i
    m.joint(J, "Head", p)
    m.add(J, limb("dark", [p, p - A((0, 0.30 * k, 0))], 0.02 * k, n=3, box=0) + X.lantern(p - A((0, 0.52 * k, 0)), 0.75 * k, frame="trim"), gear=True)


@design("gloomfawn")
def _(k):
    m = deer(k, 0.92, 0.85, L=1.75, leg=1.75, hs=0.46, ears=1.9, spot=(230, 220, 240))
    c, r = m.F["headc"], m.F["headr"]
    for s in (1, -1):
        m.add("Head", spike("horn", c + A((s * r * 0.35, r * 0.6, 0)), c + A((s * r * 0.55, r * 1.25, 0.08)), 0.07, n=5))
    from mk_fam_beasts import over
    for i in range(9):
        p = over(m, -0.4 + 0.14 * i, (-1) ** i * (28 + 17 * (i % 3)), -0.005)
        m.add("Body", blob("spot", p, (0.09, 0.09, 0.09), seg=(3, 6), box=0))
    return m


@design("gloomhorn_buck")
def _(k):
    m = deer(k)
    rack(m, 2, 0.8, 0.9)
    m.add("Neck", ruff("hair", m.F["head"] + A((0, 0.25, -0.05)), 0.30, 0.34, (0, -0.6, -1), 9, 0.42, 0.24, 0.6, seed=3))
    return m


@design("lantern_stag")
def _(k):
    m = deer(k, 1.05)
    t, P = rack(m, 3, 1.25, 1.0)
    q = [P[2] + A((0.02, -0.02, 0)), P[1]]
    for i, p in enumerate((q[0], q[0] * A((-1, 1, 1)), q[1], q[1] * A((-1, 1, 1)))):
        lamp(m, i + 1, p, 1.0 if i < 2 else 0.75)
    return m


@design("hush_doe")
def _(k):
    m = deer(k, 0.88, 1.75, leg=2.15, hs=0.36, ears=2.1, cloth=(150, 170, 214), glow=(170, 230, 255))
    n, h = m.F["head"], m.F["headc"]
    # a white veil over a neck like a swan's; a bell with no tongue
    m.add("Neck", band("trim", lerp(n, h, 0.35) + A((0, 0, 0.02)), 0.34, 0.36, 0.14, 0.05, n=9, sq=0, box=0) + lathe("trim", [(-0.32, 0.20), (-0.20, 0.17), (0.0, 0.08)], n=8, at=lerp(n, h, 0.35) + A((0, -0.12, -0.42)), box=0.3), gear=True)
    c, r = m.F["headc"], m.F["headr"]
    m.add("Head", gem("glow", c + A((0, r * 0.62, -r * 0.55)), 0.10, 0.34, n=5, box=0))
    m.add("Neck", cloth("cloth", [A((-0.30, h[1] - 0.25, h[2] + 0.35)), A((0, h[1] - 0.12, h[2] + 0.48)), A((0.30, h[1] - 0.25, h[2] + 0.35))], 1.9, 0.35, 0.3, out=(0, 0, 1), rows=3), gear=True)
    return m


@design("thornback_stag")
def _(k):
    m = deer(k, 1.45, 0.95, L=2.5, leg=1.7, hs=0.48, ears=0.6, bark=(92, 72, 54), leaf=(110, 146, 74), horn=(120, 92, 66))
    rack(m, 3, 1.35, 0.75, r=0.15)
    F = m.F
    from mk_fam_beasts import over
    rng = random.Random(3)
    for i in range(6):  # (a coat of bark with a hedge of thorns on it)
        z = -0.95 + 0.36 * i
        for a in (-52, 0, 52):
            m.add("Body", blob("bark", over(m, z, a, -0.02), (0.32, 0.13, 0.24), seg=(4, 6), k=2.8, jag=0.1, seed=i, R=rotm("z", -a), box=0.15), gear=True)
        for a in (-30, 26):
            p = over(m, z, a, 0.05)
            m.add("Body", spike("horn", p, p + A((math.sin(math.radians(a)) * 0.5, 0.85 + 0.2 * (i % 2), 0.32)), 0.12, n=5, box=0.3), gear=True)
    for i in range(5):
        m.add("Neck", tuft("leaf", F["head"] + A((0, 0.15 + 0.2 * i, 0.32)), (0.3 * (-1) ** i, 0.5, 1), 0.55, 0.26, 0.2), gear=True)
    return m


@design("mist_stag")
def _(k):
    m = deer(k, 0.98, 1.45, leg=2.2, mist=(214, 230, 244), horn=(226, 240, 250), ice=(200, 226, 246))
    rack(m, 4, 0.75, 1.55, r=0.075, back=0.8)
    F = m.F
    m.clear["mist"] = 0.45
    # it has no edge: legs that end in fog, a mane and a tail that blow away
    for J, z in (("Shin*1", F["zf"]), ("Shin*2", F["zb"] + 0.15)):
        m.pair(J, blob("mist", (0.31, 0.28, z), (0.34, 0.30, 0.42), seg=(5, 8), box=0) + tuft("mist", (0.31, 0.35, z + 0.2), (0, 0.15, 1), 0.85, 0.36, 0, thick=0.5))
    for i in range(6):
        p = lerp(F["head"], F["headc"], 0.1 + 0.15 * i) + A((0, 0, 0.22))
        m.add("Neck", tuft("mist" if i % 2 else "ice", p, (0.12 * (-1) ** i, 0.25, 1), 1.15 - 0.08 * i, 0.32, -0.1, thick=0.5))
    for i in range(3):
        m.add("Tail", tuft("mist", F["tail"], (0.25 * (i - 1), 0.0, 1), 1.5 - 0.3 * abs(i - 1), 0.36, 0.1, thick=0.5))
    return m


@design("gloomhorn_elder")
def _(k):
    m = deer(k, 1.28, 1.25, L=2.5, leg=2.0, hs=0.44, moss=(110, 140, 100), hair=(150, 140, 160))
    t, P = rack(m, 4, 1.75, 1.25, r=0.12)
    F = m.F
    m.add("Neck", ruff("hair", F["head"] + A((0, 0.10, -0.12)), 0.42, 0.48, (0, -0.9, -0.8), 11, 0.95, 0.34, 0.5, rows=2, seed=3))
    for i in range(3):
        m.add("Jaw", tuft("hair", F["headc"] + A((0.08 * (i - 1), -0.24, -0.38)), (0.1 * (i - 1), -1, -0.1), 0.75, 0.16, 0, up=(0, 0, -1)))
    i = 1
    for p in (P[2], P[1], lerp(P[2], P[3], 0.45)):
        for s in (1, -1):
            lamp(m, i, p * A((s, 1, 1)) + A((0, 0, -0.08 * (i % 3))), 0.95)
            i += 1
    for s in (1, -1):
        W_ = P[2] * A((s, 1, 1))
        m.add("Head", blob("moss", W_ + A((0, 0.08, 0)), (0.20, 0.10, 0.18), seg=(4, 6), jag=0.1, box=0), gear=True)
    return m


@design("duskcrown_stag")
def _(k):
    m = deer(k, 1.22, 1.45, L=2.55, leg=2.25, hs=0.42, rune=(200, 160, 255), glow=(210, 170, 255), trim=(236, 206, 130), cloth=(74, 50, 110), cloth2=(120, 80, 170), horn=(236, 214, 170))
    t, P = rack(m, 5, 1.25, 1.65, r=0.11)
    F = m.F
    c = F["headc"]
    # a dark sun held between the antlers, a mantle, runes down the flanks
    o = A((0, P[2][1] + 0.35, P[2][2]))
    m.joint("Whirl1", "Head", o)
    m.add("Whirl1", ring("trim", o, 0.50, 0.07, n=16, axis=(0, 0.25, 1), box=0.4) + gem("glow", o, 0.26, 0.55, n=6, box=0.4), gear=True)
    for i in range(8):
        a = i * math.pi / 4
        m.add("Whirl1", spike("trim", o + A((math.cos(a) * 0.52, math.sin(a) * 0.50, 0)), o + A((math.cos(a) * 0.82, math.sin(a) * 0.80, 0)), 0.07, n=4, box=0), gear=True)
    lamp(m, 1, P[2], 0.9)
    lamp(m, 2, P[2] * A((-1, 1, 1)), 0.9)
    from mk_fam_beasts import over
    for s in (1, -1):
        T = [over(m, z, s * 24, 0.05) for z in (-0.75, -0.2, 0.35, 0.95)]
        m.add("Body", cloth("cloth", T, 1.15, 0.25, 0.15, out=(s, 0, 0), trim="trim", trim_h=0.14, rows=2), gear=True)
        q = [over(m, z, s * a, 0.02) for z, a in ((-1.05, 40), (-0.98, 80), (-0.80, 60))]
        m.add("Neck", limb("rune", [lerp(F["head"], c, u) + A((s * 0.24, 0, v)) for u, v in ((0.1, 0.1), (0.35, -0.12), (0.6, 0.08), (0.8, -0.05))], [0.03, 0.05, 0.05, 0.01], n=4, sq=0, box=0))
    m.add("Neck", band("trim", F["head"] + A((0, 0.32, -0.08)), 0.42, 0.46, 0.20, 0.06, n=9, sq=0, R=rotm("x", 12), box=0) + gem("glow", F["head"] + A((0, 0.12, -0.56)), 0.20, 0.34, n=6, box=0.2), gear=True)
    for i in range(3):
        m.add("Tail", tuft("hair", F["tail"], (0.2 * (i - 1), -0.2, 1), 1.35, 0.32, 0.5, thick=0.5))
    return m


# ── cinderfolk: coal with a fire in it ───────────────────────────────────────
def cinder(k, tw=1.75, th=1.95, leg=1.35, arm=2.15, armw=0.50, head_=0.48, hearth=True, jag=0.13, fists=1.0, **slots):
    """lumps of coal: Torso (ArmR/L with ForeR/L, Head) and LegR/L"""
    m = new(k, **dict(dict(coal=(64, 56, 56), coal2=(92, 80, 76), flame=(255, 126, 40), flame2=(255, 220, 110), glow=(255, 150, 50), eye=(255, 226, 120), metal=(116, 110, 116), trim=(206, 140, 76), wood=(92, 68, 54), leather=(100, 72, 56), dark=(24, 20, 22), stone=(110, 100, 96), edge=(190, 184, 184)), **slots))
    F = m.F
    hip = A((0, leg + 0.18, 0))
    m.joint("Torso", None, hip)
    ch = hip + A((0, th * 0.55, 0))
    m.add("Torso", blob("flame", hip + A((0, th * 0.30, 0)), (tw * 0.36, th * 0.34, tw * 0.26), seg=(5, 8), box=0))
    m.add("Torso", rock("coal", hip + A((0, th * 0.06, 0)), (tw * 0.36, th * 0.15, tw * 0.28), 3, 3, jag, box=0.7))
    m.add("Torso", rock("coal", ch + A((0, th * 0.05, 0)), (tw * 0.54, th * 0.34, tw * 0.37), 5, 2.9, jag, seg=(6, 9)))
    for s in (1, -1):
        m.add("Torso", rock("coal2", ch + A((s * tw * 0.36, th * 0.24, 0.03)), (tw * 0.27, th * 0.17, tw * 0.28), 6 + s, 3, jag, box=0.4))
    if hearth:
        c = ch + A((0, -0.02, -tw * 0.37))
        m.add("Torso", hull("flame", [c + A(p) for p in ((-0.22, 0.24, 0), (0.26, 0.18, 0), (0.10, -0.30, 0.02), (-0.14, -0.22, 0), (0, 0, -0.06), (0, 0, 0.2))], box=0.5))
        for a, L in ((30, 0.55), (150, 0.6), (265, 0.6), (205, 0.45)):
            d = A((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.10))
            m.add("Torso", limb("flame", [c + d * 0.2, c + d * L * 0.6 + A((0.05, 0, -0.01)), c + d * L], [0.07, 0.045, 0.012], n=4, sq=0, box=0))
    hd = ch + A((0, th * 0.42, -0.05))
    m.joint("Head", "Torso", hd)
    r = head_
    h = hd + A((0, r * 0.75, -0.06))
    m.add("Head", rock("coal", h, (r, r * 0.92, r * 0.92), 9, 2.8, jag * 0.8, seg=(5, 8)) + eyes(h + A((r * 0.40, r * 0.10, -r * 0.85)), r * 0.55, r * 0.40, 14) + hull("flame", [h + A((x * r, y * r, -r * 0.90)) for x, y in ((-0.45, -0.30), (0.45, -0.30), (0.25, -0.55), (-0.25, -0.55))] + [h + A((0, -r * 0.4, -r * 0.5))], box=0.2))
    F.update(hip=hip, chest=ch, headc=h, headr=r, crown=h + A((0, r * 0.85, 0)), tw=tw, th=th, td=tw * 0.7, neck=hd)
    s0 = ch + A((tw * 0.60, th * 0.20, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.18, -arm * 0.44, 0.03)), s0 + A((0.18, -arm * 0.82, -0.14))
    m.pair("Arm", limb("flame", [s0, e], [armw * 0.30, armw * 0.28], n=6, box=0) + rock("coal", lerp(s0, e, 0.42), (armw * 0.58, arm * 0.20, armw * 0.58), 11, 3, jag))
    m.jpair("Fore", "Arm*", e)
    f = w + A((0, -0.18 * fists, -0.04))
    m.pair("Fore", rock("coal", lerp(e, w, 0.45), (armw * 0.62, arm * 0.21, armw * 0.62), 13, 3, jag) + rock("coal2", f, (armw * 0.60 * fists, armw * 0.55 * fists, armw * 0.66 * fists), 15, 3.4, jag, box=0.8))
    F.update(sh=s0, el=e, wr=w, hand=f, grip=f - A((0, 0.05, 0)), armJ="Fore", handJ="Fore", armw=armw)
    x = tw * 0.27
    hp = A((x, leg, 0))
    kn = A((x + 0.05, leg * 0.52, -0.03))
    m.jpair("Leg", None, hp)
    m.pair("Leg", limb("flame", [hp, kn], [0.18, 0.16], n=6, box=0) + rock("coal", lerp(hp, kn, 0.4), (0.33, leg * 0.24, 0.35), 17, 3, jag))
    m.jpair("Shin", "Leg*", kn)
    m.pair("Shin", rock("coal", (x + 0.06, leg * 0.30, 0), (0.33, leg * 0.22, 0.35), 19, 3, jag, box=0.6) + rock("coal2", (x + 0.06, 0.16, -0.12), (0.38, 0.20, 0.52), 21, 3.4, jag, box=0.6))
    return m


@design("emberling")
def _(k):
    m = cinder(k, 1.45, 1.35, 0.95, 1.35, 0.40, 0.62)
    c = m.F["crown"]
    m.add("Head", limb("dark", [c - A((0, 0.1, 0)), c + A((0.06, 0.30, 0.02))], [0.07, 0.05], n=5, box=0) + X.fire(c + A((0.06, 0.25, 0.02)), 0.95, 0.30, 4))
    return m


@design("cinder_stoker")
def _(k):
    m = cinder(k)
    hold(m, limb("metal", [(0, -0.9, 0), (0, 1.9, 0)], 0.06, n=6) + limb("glow", [(0, 1.85, 0), (0, 2.45, 0), (0.12, 2.65, 0)], [0.07, 0.06, 0.02], n=5, box=0.5) + limb("metal", [(0, 1.95, 0), (0.42, 1.95, 0), (0.45, 1.65, 0)], [0.06, 0.055, 0.02], n=5, box=0), 34)
    p = m.F["chest"] + A((0, 0, 0))
    m.add("Torso", X.fire(m.F["neck"] + A((0, 0.05, 0.35)), 0.6, 0.22, 2, lean=(0, 0, 0.5)))
    m.pair("Torso", G()) if False else None
    m.add("Torso", plate("leather", [(-0.45, 0.55), (0.45, 0.55), (0.62, -0.75), (0, -0.95), (-0.62, -0.75)], m.F["hip"] + A((0, 0.15, -0.62)), (1, 0, 0), (0, 1, 0.05), 0.04, 0.04, edge="trim"), gear=True)
    return m


@design("coal_hurler")
def _(k):
    m = cinder(k, 1.60, 1.75, 1.35, 2.35, 0.44, cloth3=(116, 92, 74))
    F = m.F
    # a hod of live coals on its back, one ready in the fist
    c = F["chest"] + A((0, 0.25, 0.75))
    m.add("Torso", lathe("wood", [(-0.85, 0.42), (-0.1, 0.62), (0.45, 0.72)], n=9, at=c, cap=(True, True)) + band("metal", c + A((0, 0.32, 0)), 0.72, 0.72, 0.14, 0.05, n=9, sq=0, box=0) + band("metal", c + A((0, -0.55, 0)), 0.52, 0.52, 0.12, 0.05, n=9, sq=0, box=0), gear=True)
    for i in range(6):
        a = i * 1.1
        m.add("Torso", rock("coal2" if i % 2 else "flame", c + A((math.cos(a) * 0.36, 0.55 + 0.08 * (i % 3), math.sin(a) * 0.36)), 0.26, i, box=0.15), gear=True)
    m.add("ForeR", rock("flame", F["hand"] + A((0, -0.42, -0.10)), 0.32, 4, box=0.5) + X.fire(F["hand"] + A((0, -0.30, 0)), 0.6, 0.2, 3), gear=True)
    return m


@design("clinker_brute")
def _(k):
    m = cinder(k, 2.55, 2.05, 1.10, 2.65, 0.85, 0.48, fists=1.65)
    F = m.F
    for i, (x, y, z, r) in enumerate(((-0.75, 0.95, 0.15, 0.55), (0.80, 1.02, 0.10, 0.62), (0, 0.95, 0.60, 0.65))):
        m.add("Torso", rock("stone", F["chest"] + A((x, y, z)), (r, r * 0.7, r), i, 3, 0.16, box=0.4), gear=True)
        m.add("Torso", spike("coal2", F["chest"] + A((x, y + 0.2, z)), F["chest"] + A((x * 1.5, y + 1.05, z + 0.25)), 0.24, n=5, box=0.3), gear=True)
    g = G()
    for i in range(3):
        p = F["hand"] + A((0.15 * (i - 1), -0.35, -0.55))
        g = g + spike("flame", p, p + A((0.05 * (i - 1), -0.15, -0.45)), 0.13, n=5, box=0)
    m.pair("Fore", g)
    return m


@design("cinder_kindler")
def _(k):
    m = cinder(k, 1.45, 1.95, 1.55, 2.10, 0.40, cloth=(150, 60, 40), cloth2=(214, 110, 50))
    F = m.F
    # a brazier carried on the head, a shawl of felt, a bowl of fire held out
    c = F["crown"]
    m.add("Head", lathe("metal", [(-0.05, 0.30), (0.12, 0.42), (0.34, 0.58), (0.42, 0.56)], n=9, at=c, box=0.6) + X.fire(c + A((0, 0.35, 0)), 1.1, 0.36, 5), gear=True)
    for i in range(3):
        a = 2.09 * i + 0.5
        m.add("Head", limb("metal", [c + A((math.cos(a) * 0.52, 0.36, math.sin(a) * 0.52)), c + A((math.cos(a) * 0.56, -0.30, math.sin(a) * 0.56))], 0.03, n=4, box=0) + blob("trim", c + A((math.cos(a) * 0.56, -0.36, math.sin(a) * 0.56)), 0.08, seg=(3, 5), box=0), gear=True)
    for r in range(2):
        for i in range(10):
            a = 2 * math.pi * i / 10
            p = F["neck"] + A((math.cos(a) * 0.42, -0.02 - 0.22 * r, math.sin(a) * 0.36))
            m.add("Torso", tuft("cloth" if r else "cloth2", p, (math.cos(a), -0.75, math.sin(a)), 0.75, 0.42, 0.1, up=(math.cos(a), 0.6, math.sin(a)), thick=0.12), gear=True)
    h = F["hand"]
    m.add("ForeR", lathe("trim", [(-0.10, 0.12), (0.0, 0.26), (0.14, 0.36)], n=8, at=h + A((0, -0.1, -0.42)), box=0.4) + X.fire(h + A((0, 0.0, -0.42)), 0.55, 0.18, 3), gear=True)
    return m


@design("slag_caster")
def _(k):
    m = cinder(k, 1.50, 2.05, 1.65, 2.25, 0.42, cloth=(84, 62, 62), cloth2=(196, 90, 44))
    F = m.F
    from mk_fam_dead import hood
    F["headr"] *= 0.98
    hood(m, "cloth", "cloth2", 1.12, 0.8)
    m.joint("Cape", "Torso", F["neck"] + A((0, -0.1, 0.35)))
    m.add("Cape", cloth("cloth", [F["neck"] + A((x, -0.12, 0.34 + 0.1 * (1 - abs(x)))) for x in (-0.75, -0.3, 0.3, 0.75)], 2.6, 0.4, 0.5, out=(0, 0, 1), rows=3, trim="cloth2", trim_h=0.2), gear=True)
    for i in range(3):
        J = "Orb%d" % (i + 1)
        a = i * 2.09
        m.joint(J, "Torso", F["chest"])
        p = F["chest"] + A((math.cos(a) * 1.75, 0.35, math.sin(a) * 1.75))
        m.add(J, rock("flame", p, 0.20, i) + tuft("flame2", p + A((0, 0.05, 0)), (0, 1, 0), 0.5, 0.2, -0.2, thick=0.5), gear=True)
    hold(m, X.staff(2.7, "fire" if False else "orb", 1.1, haft="metal", glow="flame"), 14)
    return m


@design("furnace_walker")
def _(k):
    m = cinder(k, 2.35, 2.25, 1.30, 2.55, 0.80, 0.42, hearth=False, fists=1.35)
    F = m.F
    c = F["chest"] + A((0, 0.02, -0.80))
    # an iron stove for a chest: arched door, bars, a stack out of the back
    m.add("Torso", block("metal", c, (1.75, 1.75, 0.42), 0.12, top=0.85, box=1.2) + plate("flame", [(-0.45, -0.55), (0.45, -0.55), (0.50, 0.10), (0.28, 0.48), (-0.28, 0.48), (-0.50, 0.10)], c + A((0, 0, -0.23)), (1, 0, 0), (0, 1, 0), 0.03, 0.02) + block("trim", c + A((0, -0.68, -0.28)), (1.25, 0.16, 0.30), 0.04, box=0.2), gear=True)
    for i in range(4):
        x = -0.30 + 0.20 * i
        m.add("Torso", limb("dark", [c + A((x, -0.55, -0.28)), c + A((x, 0.42 - abs(x) * 0.5, -0.28))], 0.045, n=4, box=0), gear=True)
    for s in (1, -1):
        m.add("Torso", limb("trim", [c + A((s * 0.88, -0.75, -0.1)), c + A((s * 0.80, 0.75, -0.1))], 0.09, n=5, box=0), gear=True)
    p = F["chest"] + A((-0.45, 0.80, 0.55))
    m.add("Torso", lathe("metal", [(0, 0.34), (1.5, 0.28), (1.55, 0.42), (1.80, 0.40)], n=9, at=p) + X.fire(p + A((0, 1.75, 0)), 0.8, 0.25, 3) + lathe("metal", [(0, 0.26), (0.85, 0.22), (0.9, 0.33), (1.05, 0.31)], n=8, at=p + A((0.95, 0, 0.1)), box=0.6) + X.fire(p + A((0.95, 1.0, 0.1)), 0.5, 0.18, 2), gear=True)
    return m


@design("ash_regent")
def _(k):
    m = cinder(k, 1.85, 2.35, 1.95, 2.55, 0.52, 0.46, ash=(196, 188, 184), cloth=(120, 114, 118), cloth2=(230, 110, 50), trim=(255, 196, 96))
    F = m.F
    c, r = F["headc"], F["headr"]
    # a crown that is the fire itself, cracked epaulettes of slag, a train of ash
    for i in range(7):
        a = math.radians(-90 + 30 * i)
        p = c + A((math.sin(a) * r * 0.95, r * 0.65, -math.cos(a) * r * 0.6 + 0.05))
        m.add("Head", tuft("flame" if i % 2 else "flame2", p, (math.sin(a) * 0.35, 1, 0.1), 1.55 - 0.18 * abs(i - 3), 0.34, -0.15, thick=0.5))
    m.add("Head", band("dark", c + A((0, r * 0.60, 0.02)), r * 1.02, r * 0.98, 0.18, 0.06, n=9, sq=0, box=0.2), gear=True)
    for s in (1, -1):
        for i in range(3):
            q = F["chest"] + A((s * (0.80 + 0.32 * i), 0.78 - 0.20 * i, 0))
            m.add("Torso", rock("coal2", q, (0.46 - 0.05 * i, 0.22, 0.58 - 0.06 * i), i + 2, 3, 0.14, box=0.4) + spike("trim", q, q + A((s * 0.42, 0.85 - 0.15 * i, 0.12)), 0.13, n=5, box=0.1), gear=True)
    m.joint("Cape", "Torso", F["neck"] + A((0, -0.15, 0.45)))
    m.add("Cape", cloth("cloth", [F["neck"] + A((x, -0.15, 0.40 + 0.1 * (1 - abs(x)))) for x in (-0.95, -0.35, 0.35, 0.95)], 3.7, 0.7, 0.5, out=(0, 0, 1), rows=3, trim="flame", trim_h=0.12), gear=True)
    for i in range(5):
        a = math.radians(-60 + 30 * i)
        m.add("Torso", tuft("cloth", F["hip"] + A((math.sin(a) * 0.55, 0.25, -math.cos(a) * 0.45)), (math.sin(a) * 0.35, -1, -math.cos(a) * 0.25), 1.55, 0.50, 0, up=(math.sin(a), 0, -math.cos(a)), thick=0.12), gear=True)
    hold(m, X.staff(3.2, "orb", 1.4, haft="dark", glow="flame", trim="trim"), 10)
    for i in range(5):
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", F["chest"])
        a = i * 2 * math.pi / 5
        m.add(J, rock("flame", F["chest"] + A((math.cos(a) * 1.9, 0.5, math.sin(a) * 1.9)), 0.17, i), gear=True)
    return m


# ── hermits: a crab in someone else's house ──────────────────────────────────
def hermit(k, big=1.0, soft=None, eyel=0.55, **slots):
    m = new(k, **dict(dict(shell=(236, 218, 180), claw=(90, 60, 46), bone=(250, 246, 236), eye=(40, 34, 36), metal=(160, 166, 176), trim=(222, 178, 90), dark=(30, 26, 30), wood=(120, 88, 60), glow=(255, 236, 150), stone=(170, 160, 144)), **slots))
    m.glow = m.glow - {"eye"}
    F = m.F
    b = A((0, 0.92, -0.15))
    m.joint("Body", None, b)
    m.add("Body", limb("skin", [b + A((0, 0.0, 0.55)), b + A((0, 0.10, -0.05)), b + A((0, 0.06, -0.55))], [(0.46, 0.36), (0.58, 0.44), (0.42, 0.32)], n=9, sq=0.15, mid=1) + blob("skin2", b + A((0, -0.18, -0.25)), (0.46, 0.24, 0.42), seg=(4, 8), box=0) + teeth("skin2", [b + A((-0.18, -0.05, -0.62)), b + A((0.18, -0.05, -0.62))], (0, -1, -0.2), 0.26, 0.08, 4))
    for s in (1, -1):
        p = b + A((s * 0.18, 0.28, -0.42))
        e = p + A((s * 0.14, eyel, -0.10))
        m.add("Body", limb("skin", [p, e], [0.07, 0.055], n=5, box=0.4) + blob("eye", e + A((0, 0.08, 0)), 0.13, seg=(5, 7), box=0.5) + blob("bone", e + A((0, 0.11, -0.10)), 0.05, seg=(3, 5), box=0))
    at = b + A((0.10, 0.20, -0.52))
    m.jpair("Ant", "Body", at)
    m.pair("Ant", limb("skin2", [at, at + A((0.25, 0.42, -0.35)), at + A((0.60, 0.50, -0.95))], [0.045, 0.035, 0.012], n=4, sq=0, box=0.4))
    s0 = b + A((0.44, -0.02, -0.38))
    for S, q in (("R", big), ("L", 0.72)):
        m.joint("Arm" + S, "Body", s0 * A((1 if S == "R" else -1, 1, 1)))
        e = s0 + A((0.38, 0.10, -0.22))
        w = e + A((-0.06, 0.10, -0.38))
        g = limb("skin", [s0, e, w], [0.14, 0.17, 0.15], n=6)
        pc = w + A((-0.02, 0.05 * q, -0.34 * q))
        g = g + blob("skin", pc, (0.30 * q, 0.35 * q, 0.44 * q), seg=(5, 8), k=2.4) + horn("skin", [pc + A((0.02, 0.17 * q, -0.24 * q)), pc + A((0.02, 0.34 * q, -0.66 * q)), pc + A((-0.02, 0.06 * q, -1.0 * q))], 0.18 * q, 0.025, n=6, mid=1) + horn("skin2", [pc + A((0, -0.18 * q, -0.24 * q)), pc + A((0, -0.22 * q, -0.58 * q)), pc + A((0, -0.03 * q, -0.85 * q))], 0.13 * q, 0.025, n=6, mid=1)
        g = g + teeth("bone", [pc + A((0.02, 0.12 * q, -0.45 * q)), pc + A((0, 0.08 * q, -0.82 * q))], (0, -1, 0), 0.10 * q, 0.045 * q, 3)
        m.add("Arm" + S, g if S == "R" else g.mirror())
    for i in range(3):
        a = b + A((0.44, -0.10, -0.15 + 0.34 * i))
        fz = a[2] + (-0.55, 0.0, 0.55)[i]
        B.bug_leg(m, "Leg*%d" % (i + 1), "Body", a, None, a + A((0.55, 0.42, (fz - a[2]) * 0.4)), A((1.45, 0, fz)), r=0.10, slot="skin", tip="claw", joint2="skin2")
    m.joint("Abdomen", "Body", b + A((0, 0.25, 0.45)))
    F.update(body=b, house=b + A((0, 0.25, 0.75)))
    return m


def whorl(m, c, r, slot="shell", n=4, lean=(0.35, 0.75, 0.75), up=0.62, joint="Abdomen", tone=0.0):
    """a snail's shell, wound to a point"""
    d = unit(A(lean))
    p = A(c)
    for i in range(n):
        q = r * 0.70 ** i
        m.add(joint, blob(slot, p, (q, q * 0.72, q), seg=(5, 10), k=2.1, R=basis(d), tone=1.0 + (0.08 if i % 2 else 0) + tone, box=1.0 if i < 2 else 0.4), gear=True)
        p = p + d * q * up


@design("pebble_hermit")
def _(k):
    m = hermit(k)
    h = m.F["house"]
    m.add("Abdomen", rock("stone", h + A((0, 0.12, 0.05)), (0.62, 0.52, 0.66), 4, 2.6, 0.10, seg=(5, 9)), gear=True)
    m.add("Abdomen", band("bone", h + A((0, 0.18, 0.05)), 0.60, 0.64, 0.10, 0.03, n=9, sq=0, R=rotm("z", 24), box=0), gear=True)
    m.add("Abdomen", blob("trim", h + A((-0.2, 0.62, 0.1)), (0.24, 0.10, 0.22), seg=(4, 7), jag=0.1, box=0), gear=True)
    return m


@design("urn_hermit")
def _(k):
    m = hermit(k, clay=(196, 126, 80), clay2=(98, 62, 52), gold=(240, 200, 100))
    h = m.F["house"] + A((0, 0.05, 0.1))
    d = unit(A((0.15, 0.55, 1.0)))
    R = basis(d)
    m.add("Abdomen", lathe("clay", [(-0.62, 0.46), (-0.48, 0.42), (-0.35, 0.34), (0.05, 0.80), (0.62, 0.86), (1.15, 0.52), (1.45, 0.34), (1.55, 0.40)], n=11, R=R, at=h), gear=True)
    m.add("Abdomen", band("clay2", h + d * 0.35, 0.88, 0.88, 0.30, 0.02, n=11, sq=0, R=R, box=0), gear=True)
    for i in range(8):
        a = 2 * math.pi * i / 8
        c = h + d * 0.35 + R @ A((math.cos(a) * 0.90, 0, math.sin(a) * 0.90))
        m.add("Abdomen", gem("gold", c, 0.10, 0.22, n=4, box=0), gear=True)
    for s in (1, -1):
        q = [h + R @ A(p) for p in ((s * 0.42, -0.30, 0), (s * 0.95, -0.25, 0), (s * 1.10, 0.15, 0), (s * 0.86, 0.35, 0))]
        m.add("Abdomen", limb("clay2", q, [0.09, 0.10, 0.10, 0.08], n=5, sq=0, box=0.1), gear=True)
    return m


@design("bubble_hermit")
def _(k):
    m = hermit(k, gel=(150, 216, 250), shine=(244, 252, 255), eyel=0.8, weed=(90, 170, 130), fish=(255, 170, 90))
    m.clear["gel"] = 0.45
    h = m.F["house"] + A((0, 0.42, 0.15))
    m.add("Abdomen", blob("gel", h, 0.88, seg=(7, 11), k=2.0, box=1.0), gear=True)
    m.add("Abdomen", hull("shine", [h + A(p) for p in ((-0.45, 0.62, -0.42), (-0.25, 0.74, -0.38), (-0.62, 0.35, -0.50), (-0.52, 0.32, -0.58), (-0.40, 0.50, -0.30))], box=0), gear=True)
    for i in range(3):  # (a garden in it, one small fish)
        m.add("Abdomen", tuft("weed", h + A((0.25 * (i - 1), -0.65, 0.1)), (0.2 * (i - 1), 1, 0), 0.85, 0.16, 0.2), gear=True)
    m.add("Abdomen", blob("fish", h + A((0.15, 0.10, -0.15)), (0.09, 0.12, 0.20), seg=(4, 6), box=0) + spike("fish", h + A((0.15, 0.10, 0.0)), h + A((0.15, 0.10, 0.28)), 0.12, n=4, box=0), gear=True)
    for x, y, z, r in ((0.75, 0.75, 0.1, 0.20), (-0.60, 0.95, 0.3, 0.14), (0.45, 1.10, 0.0, 0.12)):
        m.add("Abdomen", blob("gel", h + A((x, y, z)), r, seg=(5, 7), box=0.2), gear=True)
    return m


@design("helm_hermit")
def _(k):
    m = hermit(k, 1.55, plume=(196, 52, 50), rust=(170, 104, 70))
    h = m.F["house"] + A((0, 0.25, 0.12))
    # a dead knight's great helm, plume and all
    m.add("Abdomen", lathe("metal", [(-0.62, 0.72), (0.15, 0.74), (0.62, 0.62), (0.95, 0.30)], n=10, at=h, R=rotm("x", 14)) + block("trim", h + A((0, 0.15, -0.70)), (0.14, 1.35, 0.14), 0.03, rotm("x", 14), box=0) + block("trim", h + A((0, 0.12, -0.72)), (1.15, 0.13, 0.12), 0.03, rotm("x", 14), box=0), gear=True)
    for s in (1, -1):
        m.add("Abdomen", block("dark", h + A((s * 0.32, 0.27, -0.70)), (0.40, 0.09, 0.10), 0.01, rotm("x", 14), box=0), gear=True)
        for i in range(3):
            m.add("Abdomen", blob("dark", h + A((s * (0.18 + 0.15 * i), -0.18, -0.73 + 0.02 * i)), 0.045, seg=(3, 4), box=0), gear=True)
        m.add("Abdomen", horn("rust", [h + A((s * 0.62, 0.40, 0.05)), h + A((s * 1.15, 0.65, 0.0)), h + A((s * 1.25, 1.25, -0.05))], 0.16, 0.02, n=6, mid=1), gear=True)
    for i in range(6):
        m.add("Abdomen", tuft("plume", h + A((0, 0.90 - 0.05 * i, 0.02 + 0.14 * i)), (0.08 * (-1) ** i, 1.0 - 0.1 * i, 0.5 + 0.2 * i), 0.85, 0.24, 0.25, up=(1, 0, 0), thick=0.4), gear=True)
    return m


@design("bell_hermit")
def _(k):
    m = hermit(k, brass=(214, 172, 84), brass2=(156, 112, 58))
    h = m.F["house"] + A((0, 0.95, 0.15))
    m.add("Abdomen", lathe("brass", [(-1.05, 0.98), (-0.92, 0.92), (-0.55, 0.68), (0.10, 0.60), (0.45, 0.42), (0.58, 0.12)], n=12, at=h) + band("brass2", h + A((0, -0.78, 0)), 0.86, 0.86, 0.12, 0.03, n=12, sq=0, box=0) + band("brass2", h + A((0, 0.02, 0)), 0.62, 0.62, 0.10, 0.03, n=12, sq=0, box=0) + ring("brass2", h + A((0, 0.78, 0)), 0.22, 0.08, n=9, axis=(0, 0, 1), box=0.6), gear=True)
    q = h + A((0, -0.35, 0))
    m.joint("Sway1", "Abdomen", q)
    m.add("Sway1", limb("metal", [q, q - A((0, 0.62, 0))], 0.05, n=5, box=0) + blob("metal", q - A((0, 0.68, 0.62)), 0.15, seg=(4, 7), box=0.3), gear=True)
    for a in (-0.6, 0.2, 1.0):
        m.add("Abdomen", limb("glow", [h + A((math.sin(a) * 0.80, -0.45, -math.cos(a) * 0.80)), h + A((math.sin(a) * 0.70, -0.15, -math.cos(a) * 0.70))], 0.035, n=4, box=0), gear=True)
    return m


@design("reef_hermit")
def _(k):
    m = hermit(k, coral=(250, 130, 150), coral2=(255, 196, 110), coral3=(170, 130, 230), weed=(90, 180, 140))
    h = m.F["house"] + A((0, 0.10, 0.10))
    m.add("Abdomen", rock("stone", h, (0.72, 0.62, 0.74), 4, 2.6, 0.12, seg=(5, 9)), gear=True)
    for q, (x, z, slot, L) in enumerate(((0.35, 0.0, "coral", 1.25), (-0.35, 0.2, "coral", 0.95), (0.05, 0.45, "coral3", 1.05))):
        p = h + A((x, 0.45, z))
        for i in range(4):
            a = -0.7 + 0.46 * i
            e = p + A((math.sin(a) * L * 0.6, L * (0.75 + 0.15 * (i % 2)), 0.15 * (i - 1.5)))
            m.add("Abdomen", limb(slot, [p, lerp(p, e, 0.5) + A((math.sin(a) * 0.10, 0, 0)), e], [0.10, 0.085, 0.05], n=5, box=0.3) + blob(slot, e, 0.085, seg=(3, 5), box=0), gear=True)
    m.add("Abdomen", blob("coral2", h + A((-0.55, 0.35, -0.10)), (0.34, 0.30, 0.34), seg=(5, 8), jag=0.1, box=0.3), gear=True)
    for i in range(6):
        a = i * 1.05
        c = h + A((0.55, 0.42, 0.45))
        m.add("Abdomen", tuft("glow", c, (math.cos(a) * 0.6, 1, math.sin(a) * 0.6), 0.45, 0.08, 0.2, thick=1), gear=True)
    return m


@design("anchor_hermit")
def _(k):
    m = hermit(k, 1.95, iron=(110, 122, 134), rust=(166, 98, 66), rope=(196, 168, 120), wood=(104, 78, 58), weed=(80, 130, 100))
    h = m.F["house"] + A((0, 0.30, 0.15))
    # the stern of a wreck with its anchor lashed on
    m.add("Abdomen", hull("wood", [h + A((s * x, y, z)) for s in (1, -1) for x, y, z in ((0.55, -0.55, -0.35), (0.30, -0.70, 0.75), (0.85, 0.35, -0.45), (0.70, 0.45, 0.95), (0.62, 0.95, 0.90))]), gear=True)
    for i in range(3):
        for s in (1, -1):
            m.add("Abdomen", limb("rust", [h + A((s * (0.62 + 0.10 * i), -0.30 + 0.32 * i, -0.42)), h + A((s * (0.48 + 0.14 * i), -0.35 + 0.36 * i, 0.90))], (0.03, 0.05), n=4, box=0), gear=True)
    c = h + A((0.05, 0.85, -0.05))
    R = euler(z=-24, x=-8)
    f = lambda p: c + R @ A(p)  # noqa: E731
    m.add("Abdomen", limb("iron", [f((0, -0.75, 0)), f((0, 1.55, 0))], 0.13, n=7) + ring("iron", f((0, 1.82, 0)), 0.24, 0.09, n=9, axis=R @ A((0, 0, 1)), box=0.4) + limb("iron", [f((-0.62, 1.30, 0)), f((0.62, 1.30, 0))], 0.10, n=6, box=0.6) + limb("iron", [f((-0.95, -0.05, 0)), f((-0.62, -0.62, 0)), f((0, -0.85, 0)), f((0.62, -0.62, 0)), f((0.95, -0.05, 0))], [0.05, 0.13, 0.17, 0.13, 0.05], n=6, box=0.8), gear=True)
    for s in (1, -1):
        m.add("Abdomen", spike("iron", f((s * 0.72, -0.28, 0)), f((s * 1.15, 0.30, 0)), 0.24, n=4, box=0.2), gear=True)
    m.add("Abdomen", ring("rope", h + A((0, 0.45, 0.2)), 0.85, 0.07, n=12, axis=(0.2, 1, 0.1), box=0), gear=True)
    for i in range(3):
        p = h + A((-0.8, 0.35, 0.1 + 0.3 * i))
        m.add("Abdomen", tuft("weed", p, (-0.3, -1, 0), 0.75, 0.2, 0, up=(-1, 0, 0)), gear=True)
    return m


@design("palace_hermit")
def _(k):
    m = hermit(k, 1.35, wall=(238, 226, 200), wall2=(206, 188, 158), roof=(66, 136, 150), gold=(240, 200, 100), cloth=(200, 60, 70), pearl=(252, 244, 250))
    h = m.F["house"] + A((0, 0.0, 0.25))
    # a shell with a palace grown out of it: a gate, towers, domes, flags
    m.add("Abdomen", blob("wall2", h + A((0, 0.05, 0)), (0.98, 0.55, 0.95), seg=(5, 11), k=2.4, box=0.8) + band("gold", h + A((0, 0.32, 0)), 0.94, 0.90, 0.10, 0.04, n=11, sq=0, box=0), gear=True)

    def tower(x, z, r, H, dome=True, flag=False):
        p = h + A((x, 0.35, z))
        m.add("Abdomen", lathe("wall", [(0, r), (H, r * 0.86), (H + 0.05, r * 1.15), (H + 0.20, r * 1.15)], n=8, at=p, box=0.8) + lathe("roof", [(H + 0.2, r * 1.02), (H + 0.45, r * 1.10), (H + 0.75, r * 0.55), (H + 1.15, 0.03)] if dome else [(H + 0.2, r * 1.2), (H + 1.0, 0.03)], n=8, at=p, box=0.5), gear=True)
        m.add("Abdomen", block("dark", p + A((0, H * 0.62, -r * 0.92)), (r * 0.5, r * 0.75, 0.08), 0.02, box=0), gear=True)
        if flag:
            t = p + A((0, H + 1.1, 0))
            m.add("Abdomen", limb("gold", [t, t + A((0, 0.55, 0))], 0.025, n=4, box=0) + plate("cloth", [(0, 0), (0.45, 0.12), (0, 0.26)], t + A((0, 0.26, 0)), (0.4, 0, 1), (0, 1, 0), 0.02, 0.01, box=0), gear=True)

    tower(0, 0.10, 0.44, 1.25, True, True)
    tower(0.58, -0.25, 0.25, 0.85, False, True)
    tower(-0.58, -0.25, 0.25, 0.75, False, True)
    tower(0.50, 0.52, 0.23, 1.10, False)
    tower(-0.50, 0.50, 0.24, 0.95, False)
    m.add("Abdomen", block("wall", h + A((0, 0.55, -0.62)), (0.62, 0.62, 0.30), 0.05, box=0.5) + block("dark", h + A((0, 0.52, -0.78)), (0.30, 0.45, 0.06), 0.04, box=0) + blob("pearl", h + A((0, 0.95, -0.70)), 0.13, seg=(4, 7), box=0), gear=True)
    return m


# ── glassborn ────────────────────────────────────────────────────────────────
GL = dict(ice=(176, 224, 255), rune=(240, 250, 255), trim=(236, 206, 130), metal=(196, 214, 232), dark=(44, 60, 92))


def glass(k, y=1.7, r=0.5, H_=1.9, **slots):
    m = new(k, **dict(dict(GL, ice=K.mix(K.hexc(k["c"]), (255, 255, 255), 0.18), skin=K.mul(K.hexc(k["c"]), 0.8)), **slots))
    c = A((0, y, 0))
    m.joint("Torso", None, c)
    m.F.update(chest=c, headc=c, headr=r)
    return m, c


def orb_ring(m, n, r, c, fn, tilt=0.0):
    for i in range(n):
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", c)
        a = 2 * math.pi * i / n + 0.4
        m.add(J, fn(c + A((math.cos(a) * r, tilt * math.sin(a), math.sin(a) * r)), i, a))


@design("glass_mote")
def _(k):
    m, c = glass(k)
    m.add("Torso", gem("ice", c, 0.52, 1.25, n=6, low=0.5) + gem("glow", c + A((0, 0, -0.28)), 0.24, 0.55, n=6, box=0))
    for i in range(4):
        a = i * math.pi / 2 + 0.78
        m.add("Torso", spike("rune", c + A((math.cos(a) * 0.30, math.sin(a) * 0.35, 0)), c + A((math.cos(a) * 0.95, math.sin(a) * 1.05, 0)), 0.12, n=4, box=0.3))
    orb_ring(m, 2, 0.95, c, lambda p, i, a: gem("rune", p, 0.13, 0.40, n=5))
    return m


@design("glass_splinter")
def _(k):
    m, c = glass(k)
    # a burst: quills set to fly, all pointing forward
    m.add("Torso", gem("ice", c, 0.42, 1.0, n=6) + eyes(c + A((0.15, 0.06, -0.33)), 0.2, 0.14, 20))
    for i in range(13):
        a = i * 2.4
        b = 0.3 + 0.75 * (i / 13)
        d = unit(A((math.cos(a) * b, math.sin(a) * b, 0.75 if i % 3 else -0.4)))
        m.add("Torso", spike("ice" if i % 2 else "rune", c + d * 0.25, c + d * (1.35 + 0.25 * (i % 3)), 0.12, n=4, box=0.4))
    orb_ring(m, 3, 1.2, c, lambda p, i, a: gem("ice", p, 0.12, 0.8, n=4, R=rotm("x", 90)))
    return m


@design("prism_eye")
def _(k):
    m, c = glass(k, rune=(255, 214, 250), glow=(255, 180, 250), skin=(96, 120, 190))
    # a three-cornered prism with one iris in it, on a thin gold frame, beams split behind
    T = [A((0, 1.15, 0)), A((-1.05, -0.65, 0)), A((1.05, -0.65, 0))]
    m.add("Torso", hull("ice", [c + p * 0.86 + A((0, 0, z)) for p in T for z in (-0.28, 0.28)]))
    for i in range(3):
        p, q = T[i], T[(i + 1) % 3]
        m.add("Torso", limb("trim", [c + p, c + q], 0.075, n=5, box=0.4) + gem("glow", c + p * 1.02, 0.16, 0.3, n=4, box=0))
    m.add("Torso", blob("rune", c + A((0, -0.08, -0.26)), (0.42, 0.36, 0.14), seg=(5, 10), box=0) + blob("eye", c + A((0, -0.08, -0.38)), (0.22, 0.24, 0.08), seg=(4, 8), box=0.3) + blob("dark", c + A((0, -0.08, -0.45)), (0.08, 0.16, 0.04), seg=(4, 6), box=0))
    for i in range(4):
        m.add("Torso", spike(("glow", "eye", "rune", "ice")[i], c + A((0, 0, 0.3)), c + A((-0.6 + 0.4 * i, -0.2 + 0.35 * i, 1.5)), 0.10, n=4, box=0))
    orb_ring(m, 4, 1.45, c, lambda p, i, a: gem("rune" if i % 2 else "ice", p, 0.14, 0.42, n=3))
    return m


@design("mirror_saint")
def _(k):
    m, c = glass(k, y=2.1, trim=(244, 216, 150), ice=(224, 236, 248), glow=(210, 236, 255), cloth=(236, 236, 246))
    # a tall mirror in a gold frame like an altar's, a robe of glass drops below, panes for wings
    f = [(-0.55, -0.95), (0.55, -0.95), (0.62, 0.45), (0.35, 0.95), (0, 1.20), (-0.35, 0.95), (-0.62, 0.45)]
    m.add("Torso", plate("trim", [(x * 1.18, y * 1.12) for x, y in f], c + A((0, 0, 0.05)), (1, 0, 0), (0, 1, 0), 0.10, 0.06) + plate("ice", f, c + A((0, 0, -0.08)), (1, 0, 0), (0, 1, 0), 0.05, 0.05, crown=0.05))
    m.add("Torso", hull("glow", [c + A(p) for p in ((-0.18, 0.42, -0.14), (0.18, 0.42, -0.14), (0.22, 0.05, -0.14), (-0.22, 0.05, -0.14), (0, -0.25, -0.13), (0, 0.15, -0.26), (0, 0.1, 0))], box=0) + eyes(c + A((0.09, 0.18, -0.20)), 0.10, 0.05, 0, slot="skin", socket=None))
    m.add("Torso", ring("trim", c + A((0, 0.75, 0.16)), 0.85, 0.05, n=18, axis=(0, 0, 1), box=0))
    for i in range(9):
        a = math.radians(-88 + 22 * i)
        m.add("Torso", spike("trim", c + A((math.sin(a) * 0.86, 0.75 + math.cos(a) * 0.86, 0.16)), c + A((math.sin(a) * 1.12, 0.75 + math.cos(a) * 1.12, 0.16)), 0.05, n=4, box=0))
    for i in range(7):
        x = -0.48 + 0.16 * i
        m.add("Torso", gem("ice" if i % 2 else "glow", c + A((x, -1.35 - 0.28 * (1 - abs(x) * 1.5), 0.02)), 0.12, 0.85 - 0.5 * abs(x), n=5, box=0.2))

    def pane(p, i, a):
        d = unit(p - c)
        return plate("ice", [(-0.28, -0.55), (0.28, -0.45), (0.22, 0.55), (-0.16, 0.65)], p, unit(np.cross(UP, d)), UP, 0.05, 0.04) + limb("trim", [p + A((0, -0.62, 0)), p + A((0, -0.85, 0))], 0.03, n=4, box=0)

    orb_ring(m, 4, 1.45, c, pane)
    return m


def glassman(k, y=2.45, **slots):
    """a warrior in shards: a floating trunk of facets, arms that begin at the elbow"""
    m, c = glass(k, y, **slots)
    m.add("Torso", hull("ice", [c + A((s * x, y_, z)) for s in (1, -1) for x, y_, z in ((0.72, 0.75, 0.02), (0.55, 0.85, 0.25), (0.42, 0.35, -0.38), (0.30, -0.25, -0.25), (0.26, -0.35, 0.22), (0.12, 0.72, -0.35), (0.48, 0.3, 0.34))]))
    m.add("Torso", gem("glow", c + A((0, 0.38, -0.40)), 0.22, 0.42, n=6, box=0.2))
    for i, (x, L) in enumerate(((0, 1.45), (0.24, 1.05), (-0.24, 1.05))):
        m.add("Torso", gem("ice" if i else "rune", c + A((x, -0.55 - L * 0.35, 0.05)), 0.24 - 0.04 * (i > 0), L, n=5, low=0.7, box=0.6))
    h = c + A((0, 1.35, -0.05))
    m.add("Torso", hull("rune", [h + A((s * x, y_, z)) for s in (1, -1) for x, y_, z in ((0.24, 0.12, -0.22), (0.30, 0.15, 0.15), (0.16, -0.32, -0.20), (0.12, 0.45, 0.05), (0.14, -0.25, 0.15), (0.05, 0.05, -0.36))]) + eyes(h + A((0.13, 0.05, -0.26)), 0.17, 0.09, 18))
    m.F.update(headc=h, headr=0.4, chest=c + A((0, 0.4, 0)))
    s0 = c + A((1.0, 0.62, 0))
    m.jpair("Arm", "Torso", s0)
    w = s0 + A((0.15, -1.25, -0.30))
    m.pair("Arm", gem("ice", s0 + A((0.0, 0.02, 0)), 0.30, 0.72, n=5, R=rotm("z", -28)) + gem("ice", lerp(s0, w, 0.62), 0.20, 0.95, n=5, R=rotm("x", 14), low=0.6) + gem("rune", w + A((0, -0.05, 0)), 0.17, 0.36, n=5, box=0.3))
    m.F.update(grip=w, hand=w, armJ="Arm", handJ="Arm", sh=s0, el=lerp(s0, w, 0.5), wr=w, armw=0.4)
    return m, c, h


@design("facet_knight")
def _(k):
    m, c, h = glassman(k)
    # both forearms go on into blades; a crest
    w = m.F["grip"]
    m.pair("Arm", plate("rune", [(-0.10, 0), (0.12, 0), (0.20, 0.7), (0.02, 1.75), (-0.10, 0.8)], w, (0, 0.5, -0.85), unit(A((0.05, -0.55, -1))), 0.05, 0.06, edge="glow", box=0.8))
    m.add("Torso", plate("ice", [(-0.35, 0), (-0.10, 0.62), (0.45, 0.80), (0.55, 0.30), (0.25, -0.1)], h + A((0, 0.25, 0.02)), (0, 0, 1), (0, 1, 0), 0.05, 0.05, edge="trim"))
    orb_ring(m, 2, 1.35, c, lambda p, i, a: plate("ice", [(-0.32, -0.5), (0.32, -0.5), (0.42, 0.2), (0, 0.65), (-0.42, 0.2)], p, unit(np.cross(UP, unit(p - c))), UP, 0.05, 0.05, edge="trim"))
    return m


@design("shard_warden")
def _(k):
    m, c, h = glassman(k, trim=(226, 206, 150))
    for s in (1, -1):  # (towering pauldrons, a visor, a skirt of blades, a halberd)
        m.add("Torso", crystals("ice", c + A((s * 0.72, 0.78, 0.02)), (s * 0.75, 1, 0.1), 4, 1.15, 0.26, 0.4, 5, tip="rune"), gear=True)
    m.add("Torso", gem("ice", h + A((0, 0.55, 0.1)), 0.20, 1.3, n=4, R=rotm("x", -14)) + block("trim", h + A((0, 0.20, -0.24)), (0.62, 0.10, 0.12), 0.02, box=0), gear=True)
    for i in range(7):
        a = math.radians(-90 + 30 * i)
        m.add("Torso", plate("ice", [(-0.20, 0), (0.20, 0), (0.10, -0.95), (-0.02, -1.25)], c + A((math.sin(a) * 0.45, -0.20, -math.cos(a) * 0.36)), (math.cos(a), 0, math.sin(a)), (0, 1, 0), 0.04, 0.04, box=0.3), gear=True)
    hold(m, limb("trim", [(0, -1.6, 0), (0, 2.1, 0)], 0.06, n=6) + plate("rune", [(0.05, 1.05), (0.62, 0.95), (0.95, 1.45), (0.62, 1.95), (0.05, 1.75)], (0, 0, 0), (0, 0, -1), (0, 1, 0), 0.06, 0.07, edge="glow") + gem("rune", (0, 2.45, 0), 0.16, 1.1, n=4) + spike("ice", (0, 1.45, 0.05), (0, 1.55, 0.62), 0.14, n=4), 12)
    orb_ring(m, 3, 1.55, c, lambda p, i, a: gem("ice", p, 0.18, 0.75, n=5))
    return m


@design("glass_chandelier")
def _(k):
    m, c = glass(k, y=2.3, trim=(240, 204, 116), glow=(255, 238, 180), flame=(255, 214, 120), flame2=(255, 246, 210))
    m.add("Torso", lathe("trim", [(-0.85, 0.05), (-0.65, 0.20), (-0.35, 0.10), (0.0, 0.26), (0.35, 0.12), (0.70, 0.22), (1.10, 0.06)], n=9, at=c) + ring("trim", c + A((0, 1.25, 0)), 0.16, 0.05, n=8, axis=(0, 0, 1), box=0) + gem("ice", c + A((0, -1.25, 0)), 0.24, 0.85, n=6))
    m.add("Torso", eyes(c + A((0.13, 0.02, -0.24)), 0.18, 0.16, 8))
    for q, (r, y, n, z) in enumerate(((1.15, -0.10, 8, 0.24), (0.72, 0.52, 6, 0.2))):
        J = "Whirl%d" % (q + 1)
        o = c + A((0, y, 0))
        m.joint(J, "Torso", o)
        m.add(J, ring("trim", o, r, 0.06, n=16, box=0.4))
        for i in range(n):
            a = 2 * math.pi * i / n
            d = A((math.cos(a), 0, math.sin(a)))
            p = o + d * r
            if i % 2 == 0:
                m.add(J, limb("trim", [o + d * 0.12, o + d * r * 0.55 - A((0, 0.18, 0)), p], [0.05, 0.045, 0.04], n=5, sq=0, box=0))
            m.add(J, lathe("rune", [(0.02, 0.09), (0.34, 0.07)], n=6, at=p, box=0.2) + tuft("flame", p + A((0, 0.32, 0)), (0, 1, 0), 0.34, 0.12, 0, thick=1))
            m.add(J, gem("ice", p - A((0, 0.32, 0)), 0.09, 0.42, n=5, box=0.2))
    for i in range(6):
        a = 2 * math.pi * i / 6
        d = A((math.cos(a), 0, math.sin(a)))
        for u in (0.3, 0.6, 0.9):
            m.add("Torso", gem("ice", c + A((0, 0.95 - 0.55 * u - 0.15 * math.sin(math.pi * u), 0)) + d * 0.72 * u, 0.06, 0.18, n=4, box=0))
    return m


@design("glass_sovereign")
def _(k):
    m, c, h = glassman(k, y=2.75, trim=(246, 214, 140), glow=(234, 206, 255), ice=(206, 186, 255), rune=(246, 238, 255), cloth=(120, 90, 190))
    for i in range(7):  # (a crown grown from the skull, a rose window behind)
        a = math.radians(-66 + 22 * i)
        m.add("Torso", gem("rune" if i % 2 else "ice", h + A((math.sin(a) * 0.34, 0.42 + 0.25 * math.cos(a), 0.05)), 0.10, 1.25 - 0.18 * abs(i - 3), n=4, R=rotm("z", -math.degrees(a) * 0.5), box=0.4), gear=True)
    o = c + A((0, 0.95, 0.55))
    m.add("Torso", ring("trim", o, 1.35, 0.07, n=20, axis=(0, 0, 1), box=0) + ring("trim", o, 0.62, 0.05, n=14, axis=(0, 0, 1), box=0), gear=True)
    for i in range(10):
        a = math.pi * 2 * i / 10
        d = A((math.cos(a), math.sin(a), 0))
        m.add("Torso", gem("ice" if i % 2 else "glow", o + d * 0.98, 0.17, 0.66, 0.08, n=4, R=rotm("z", math.degrees(a) - 90), box=0.15) + spike("trim", o + d * 1.38, o + d * (1.95 if i % 2 else 1.68), 0.10, n=4, box=0.1), gear=True)
    for i in range(9):  # (a train of long shards)
        a = math.radians(-100 + 25 * i)
        m.add("Torso", gem("ice" if i % 2 else "rune", c + A((math.sin(a) * 0.55, -1.10, math.cos(a) * 0.45)), 0.18, 2.1, n=5, low=0.7, R=euler(z=math.degrees(math.sin(a)) * 0.22, x=-math.degrees(math.cos(a)) * 0.2), box=0.3))
    w = m.F["grip"]
    m.pair("Arm", plate("rune", [(-0.12, 0), (0.14, 0), (0.24, 0.8), (0.02, 2.05), (-0.14, 0.9)], w, (0, 0.5, -0.85), unit(A((0.05, -0.75, -1))), 0.06, 0.07, edge="glow", box=0.8))
    orb_ring(m, 6, 1.85, c, lambda p, i, a: gem("rune" if i % 2 else "ice", p, 0.17, 0.95, n=5))
    return m


# ── rollbacks: beasts that roll ──────────────────────────────────────────────
def roller(k, bands=4, W_=1.05, H_=1.0, hs=0.40, ears=0.9, flat=True, seg_=None, **slots):
    """an armadillo: Body, its bands on Curl, a pointed Head with a Jaw, Tail in two, four short legs"""
    c0 = K.hexc(k["c"])
    m = new(k, **dict(dict(shell=K.mul(c0, 0.92), shell2=K.mix(c0, (255, 240, 210), 0.35), skin2=K.mix(c0, (255, 226, 190), 0.45), claw=(70, 58, 48), bone=(240, 230, 206), dark=(30, 26, 24), trim=(220, 180, 100), metal=(130, 130, 138), stone=(140, 134, 126), leather=(120, 86, 60), rope=(196, 170, 124)), **slots))
    F = m.F
    b = A((0, 1.35, 0))
    m.joint("Body", None, b)
    m.add("Body", limb("skin2", [b + A((0, -0.20, 1.0)), b + A((0, -0.22, 0)), b + A((0, -0.15, -1.0))], [(0.45, 0.42), (0.74 * W_, 0.62 * H_), (0.44, 0.42)], n=9, sq=0.1, mid=1))
    cu = b + A((0, 0.12, 0))
    m.joint("Curl", "Body", cu)
    n = bands + 2
    for i in range(n):
        u = -1 + 2 * (i + 0.5) / n
        q = (1 - 0.55 * u * u) ** 0.5
        z0, z1 = -1.22 + 2.44 * i / n, -1.22 + 2.44 * (i + 1.22) / n
        ends = i in (0, n - 1)
        P = []
        for a in (-104, -68, -34, 0, 34, 68, 104):
            t = math.radians(a)
            P.append(A((math.sin(t) * 0.98 * W_ * q, b[1] - 0.10 + math.cos(t) * 0.98 * H_ * q, (z0 + z1) / 2)))
        m.add("Curl", limb("shell" if i % 2 else "shell2" if not ends else "shell", P, [((z1 - z0) * 0.56, 0.05 if False else 0.055)] * 7, n=5, sq=0.2, ref=(0, 0, 1), cap=(0.2, 0.2), tone=1.0 if i % 2 else 0.94, box=0))
        m.add("Curl", G([], [], [], [], [(A((0, b[1] + 0.12 * H_, (z0 + z1) / 2)), np.eye(3), A((1.85 * W_ * q, 1.55 * H_ * q, (z1 - z0) * 1.02)), "shell" if i % 2 else "shell2", 1.0, "Block")]) + blob("shell", A((0, b[1] - 0.05, (z0 + z1) / 2)), (0.90 * W_ * q, 0.92 * H_ * q, (z1 - z0) * 0.75), seg=(5, 9), box=0, tone=0.75))
    F["dome"] = lambda z, a, out=0.0: A((math.sin(math.radians(a)) * (0.98 * W_ * (1 - 0.55 * min(1, abs(z) / 1.22) ** 2) ** 0.5 + 0.05 + out), b[1] - 0.10 + math.cos(math.radians(a)) * (0.98 * H_ * (1 - 0.55 * min(1, abs(z) / 1.22) ** 2) ** 0.5 + 0.05 + out), z))
    hd = b + A((0, -0.05, -1.05))
    m.joint("Head", "Body", hd)
    r = hs
    c = hd + A((0, 0.05, -0.30))
    m.add("Head", limb("skin", [c + A((0, 0, 0.35)), c, c + A((0, -0.10, -r * 1.4)), c + A((0, -0.22, -r * 2.4))], [(r * 0.80, r * 0.78), (r * 0.92, r * 0.88), (r * 0.52, r * 0.46), (r * 0.22, r * 0.20)], n=8, sq=0.1, mid=1) + blob("dark", c + A((0, -0.20, -r * 2.55)), r * 0.2, seg=(4, 6), box=0) + eyes(c + A((r * 0.62, r * 0.20, -r * 0.75)), r * 0.42, r * 0.38, 8) + plate("shell", [(-r * 0.62, 0.30), (r * 0.62, 0.30), (r * 0.72, -r * 0.3), (0, -r * 1.35), (-r * 0.72, -r * 0.3)], c + A((0, r * 0.80, -0.02)), (1, 0, 0), (0, -0.15, 1), 0.05, 0.05, box=0.3))
    q = H.ear("skin", "skin2", c + A((r * 0.50, r * 0.60, 0.15)), c + A((r * (0.75 + 0.5 * ears), r * (0.9 + 1.0 * ears), 0.25)), r * (0.40 + 0.2 * ears))
    m.add("Head", q + q.mirror())
    m.joint("Jaw", "Head", c + A((0, -r * 0.45, -r * 0.4)))
    m.add("Jaw", limb("skin2", [c + A((0, -r * 0.60, -r * 0.3)), c + A((0, -r * 0.85, -r * 2.0))], [(r * 0.42, r * 0.18), (r * 0.16, r * 0.10)], n=6, sq=0.3, box=0.4))
    F.update(headc=c, headr=r, body=b, crown=c + A((0, r, 0)))
    t = b + A((0, -0.10, 1.10))
    m.joint("Tail", "Body", t)
    m.joint("Tail2", "Tail", t + A((0, -0.25, 0.65)))
    for i in range(3):
        m.add("Tail", limb("shell" if i % 2 else "shell2", [t + A((0, -0.08 * i, 0.22 * i)), t + A((0, -0.08 * i - 0.09, 0.22 * i + 0.30))], [0.27 - 0.04 * i, 0.29 - 0.04 * i], n=7, sq=0, box=0.5))
        m.add("Tail2", limb("shell" if i % 2 else "shell2", [t + A((0, -0.25 - 0.06 * i, 0.65 + 0.20 * i)), t + A((0, -0.32 - 0.06 * i, 0.65 + 0.20 * i + 0.26))], [0.17 - 0.04 * i, 0.18 - 0.05 * i], n=6, sq=0, box=0.5))
    for i, z in ((1, -0.72), (2, 0.72)):
        at = A((0.50 * W_, 1.0, z))
        m.jpair("Leg*%d" % i, None, at)
        g = limb("skin", [at + A((0, 0.15, 0)), A((0.55 * W_ + 0.05, 0.45, z - 0.03)), A((0.55 * W_ + 0.05, 0.14, z - 0.05))], [0.30, 0.25, 0.22], n=7, sq=0.1, mid=1) + blob("skin", (0.55 * W_ + 0.05, 0.14, z - 0.14), (0.26, 0.15, 0.32), seg=(4, 7), box=0.4)
        for j in range(3):
            p = A((0.55 * W_ + 0.05 + 0.15 * (j - 1), 0.10, z - 0.38))
            g = g + spike("claw", p, p + A((0, -0.06, -0.26)), 0.07, n=4, box=0)
        m.pair("Leg*%d" % i, g)
    return m


@design("rollpup")
def _(k):
    return roller(k, 3, 0.95, 0.90, 0.52, 1.7)


@design("burrow_roller")
def _(k):
    m = roller(k, 4, hs=0.42, ears=0.5, shell=(134, 104, 78), pink=(240, 150, 150))
    # a digger: spades for front feet, a star of a nose, earth on its back
    c, r = m.F["headc"], m.F["headr"]
    for i in range(8):
        a = i * math.pi / 4
        m.add("Head", spike("pink", c + A((0, -0.20, -r * 2.45)), c + A((math.cos(a) * 0.32, -0.20 + math.sin(a) * 0.32, -r * 2.95)), 0.07, n=4, box=0))
    g = G()
    for j in range(4):
        p = A((0.62 + 0.22 * (j - 1.2), 0.22, -1.05))
        g = g + horn("claw", [p, p + A((0.10 * (j - 1.5), 0.12, -0.42)), p + A((0.16 * (j - 1.5), -0.10, -0.85))], 0.12, 0.015, n=5, mid=1, flat=0.6)
    m.pair("Leg*1", g + blob("skin", (0.62, 0.30, -0.85), (0.42, 0.20, 0.36), seg=(4, 7), box=0.4))
    for i in range(3):
        m.add("Curl", rock("stone", m.F["dome"](-0.4 + 0.5 * i, -20 + 25 * i, 0.03), 0.2, i, box=0.1), gear=True)
    return m


@design("spikeback_roller")
def _(k):
    m = roller(k, 5, shell=(150, 108, 74), spike_=(236, 214, 170))
    f = m.F["dome"]
    for i in range(5):
        z = -0.85 + 0.42 * i
        for a in ((-60, -20, 20, 60) if i % 2 else (-40, 0, 40)):
            p = f(z, a, -0.05)
            d = unit(p - A((0, 1.1, z * 0.6)))
            m.add("Curl", spike("spike_", p, p + d * 0.75 + A((0, 0, 0.12)), 0.12, n=5, box=0.25))
    m.add("Tail2", spike("spike_", (0, 0.72, 2.25), (0, 0.72, 2.85), 0.16, n=5))
    return m


@design("sand_spitter")
def _(k):
    m = roller(k, 4, 1.0, 0.85, 0.46, 0.0, stone=(222, 196, 140), glow=(255, 226, 150), fin=(196, 120, 70), fin2=(232, 170, 104))
    c, r = m.F["headc"], m.F["headr"]
    f = m.F["dome"]
    # cheeks packed with grit, and a trunk to blow it through, its mouth held up
    for s in (1, -1):
        m.add("Head", blob("skin2", c + A((s * r * 0.95, -r * 0.35, -r * 0.35)), (r * 0.80, r * 0.72, r * 0.85), seg=(5, 8), box=0.5))
    P = [c + A(p) * r for p in ((0, -0.35, -1.6), (0, -0.75, -2.7), (0, -0.60, -3.7), (0, 0.10, -4.4), (0, 0.55, -4.6))]
    m.add("Head", limb("skin", P, [r * 0.40, r * 0.34, r * 0.30, r * 0.33, r * 0.46], n=8, sq=0))
    m.add("Head", limb("dark", [P[-1] - A((0, 0.05, 0)), P[-1] + A((0, 0.04, -0.01))], [r * 0.34, r * 0.34], n=8, sq=0, box=0))
    # a sail of dune-coloured skin on tall spines: it shows over the sand when the rest is under it
    for i in range(6):
        z = -0.95 + 0.38 * i
        L = (0.75, 1.15, 1.45, 1.40, 1.05, 0.65)[i]
        p = f(z, 0, -0.10)
        m.add("Curl", horn("stone", [p, p + A((0, L * 0.55, 0.12)), p + A((0, L, 0.42))], 0.085, 0.015, n=5, mid=1), gear=True)
        if i:
            m.add("Curl", plate("fin2" if i % 2 else "fin", [(o[2], o[1]) for o in (was[0], was[0] + A((0, was[1] * 0.86, 0.32)), p + A((0, L * 0.74, 0.24)), p)], (0, 0, 0), (0, 0, 1), (0, 1, 0), 0.03, 0.02, box=0.5), gear=True)
        was = (p, L)
    return m


@design("boulder_roller")
def _(k):
    m = roller(k, 5, 1.12, 1.12, 0.38, 0.3, moss=(116, 146, 82))
    f = m.F["dome"]
    rng = random.Random(3)
    for i in range(5):
        z = -0.95 + 0.47 * i
        for a in ((-70, -24, 24, 70) if i % 2 == 0 else (-48, 0, 48)):
            m.add("Curl", rock("stone", f(z, a, 0.02), (0.36, 0.30, 0.34), i * 7 + a, 3, 0.16, tone=rng.uniform(0.85, 1.12), box=0.25), gear=True)
    for z, a in ((-0.3, 10), (0.6, -30)):
        m.add("Curl", blob("moss", f(z, a, 0.24), (0.34, 0.12, 0.30), seg=(4, 7), jag=0.12, box=0), gear=True)
    return m


@design("quarry_matron")
def _(k):
    m = roller(k, 6, 1.10, 1.10, 0.44, 0.8, ice=(120, 220, 210), rune=(255, 170, 200), glow=(255, 214, 140), cloth=(176, 70, 54), wood=(120, 90, 62))
    f = m.F["dome"]
    for i, (z, a, s, L) in enumerate(((-0.7, 24, "ice", 0.95), (-0.55, -28, "rune", 0.8), (0.0, 8, "ice", 1.25), (0.15, -52, "ice", 0.75), (0.2, 50, "rune", 0.8), (0.75, -12, "rune", 0.95), (0.80, 38, "ice", 0.7))):
        p = f(z, a, -0.1)
        m.add("Curl", crystals(s, p, unit(p - A((0, 1.0, z * 0.5))), 3, L, 0.22, 0.5, i, k=5), gear=True)
    # a miner's harness: panniers of ore, a lamp on a pole, a red cloth on the brow
    b = m.F["body"]
    for s in (1, -1):
        c = A((s * 1.22, 1.05, 0.05))
        m.add("Body", block("wood", c, (0.42, 0.62, 0.95), 0.05) + block("metal", c + A((s * 0.02, 0.22, 0)), (0.48, 0.10, 1.0), 0.02, box=0), gear=True)
        for i in range(3):
            m.add("Body", rock("ice" if i % 2 else "stone", c + A((0, 0.36, -0.28 + 0.28 * i)), 0.19, i, box=0.15), gear=True)
    P = [f(-0.35, a, 0.05) for a in (-100, -60, -20, 20, 60, 100)]
    m.add("Curl", limb("leather", P, [(0.12, 0.04)] * 6, n=4, sq=0, ref=(0, 0, 1), box=0), gear=True)
    p = f(-0.95, 0, 0)
    m.add("Curl", limb("wood", [p, p + A((0, 1.15, -0.55))], 0.05, n=5, box=0.2) + X.lantern(p + A((0, 0.80, -0.62)), 0.8), gear=True)
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", blob("metal", h + A((0, r * 0.62, 0.05)), (r * 0.95, r * 0.50, r * 0.95), seg=(5, 9), flat=0.0, box=0.4) + blob("glow", h + A((0, r * 0.80, -r * 0.85)), 0.12, seg=(4, 6), box=0.2), gear=True)
    return m


@design("mountainback")
def _(k):
    m = roller(k, 6, 1.28, 1.05, 0.40, 0.3, snow=(244, 248, 252), leaf=(84, 126, 80), wood=(100, 78, 58), moss=(112, 142, 84), stone=(134, 126, 118))
    f = m.F["dome"]
    # a mountain on its back: a peak with snow, lesser ones, firs at the tree line
    for x, z, w, h in ((0.0, 0.05, 0.95, 2.1), (0.62, -0.45, 0.60, 1.25), (-0.60, -0.35, 0.62, 1.35), (0.35, 0.75, 0.60, 1.15), (-0.50, 0.65, 0.58, 1.05)):
        b = A((x, 1.55, z))
        rng = random.Random(int(x * 10 + z * 7))
        ringp = [b + A((math.cos(a) * w * rng.uniform(0.85, 1.1), 0, math.sin(a) * w * rng.uniform(0.85, 1.1))) for a in [i * math.pi / 3 for i in range(6)]]
        mid = [b + A((math.cos(a + 0.5) * w * 0.52, h * 0.52, math.sin(a + 0.5) * w * 0.52)) for a in [i * 2 * math.pi / 5 for i in range(5)]]
        m.add("Curl", hull("stone", ringp + mid + [b + A((0, h, 0))], box=1.0), gear=True)
        m.add("Curl", hull("snow", [b + (p - b) * A((0.92, 1.18, 0.92)) + A((0, 0.05, 0)) for p in mid] + [b + A((0, h + 0.08, 0))], box=0.6), gear=True)
    for i in range(9):
        a = i * 40 - 160
        p = f(-0.75 + 0.19 * i, (-1) ** i * (52 + 6 * (i % 3)), 0.0)
        m.add("Curl", limb("wood", [p, p + A((0, 0.22, 0))], 0.035, n=4, box=0) + lathe("leaf", [(0.15, 0.19), (0.62, 0.01)], n=5, at=p, box=0.15), gear=True)
    for s in (1, -1):
        h_, r = m.F["headc"], m.F["headr"]
        m.add("Head", horn("stone", [h_ + A((s * r * 0.7, r * 0.6, 0.1)), h_ + A((s * r * 1.8, r * 0.9, -0.1)), h_ + A((s * r * 2.1, r * 1.0, -0.8))], 0.17, 0.03, n=5, mid=1))
    return m

"""the strange folk, two: marionettes, anglers, skyrays, masques, rimemoths, orreries"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_gear as X
from mk_fam_folk1 import hold
from mk_kinds import design, new

sn, cs = lambda d: math.sin(math.radians(d)), lambda d: math.cos(math.radians(d))


# ── marionettes: turned wood on strings ──────────────────────────────────────
def doll(k, tw=1.0, legs=1.0, face="paint", clothes=True, bar=True, hs=0.44, big=1.0, **slots):
    c = K.hexc(k["c"])
    m = new(k, **dict(dict(wood=c, wood2=K.mul(c, 0.72), pale=K.mix(c, (255, 244, 226), 0.6), cloth=K.hexc(k["a"]), cloth2=K.mix(K.hexc(k["a"]), (255, 236, 200), 0.55), trim=(228, 188, 96), dark=(34, 26, 30), rope=(224, 214, 196), metal=(170, 174, 184), blush=(214, 92, 86), hair=(70, 48, 40), feather=(236, 230, 214), leather=(110, 78, 54), bone=(238, 230, 210)), **slots))
    ch = A((0, 2.9, 0))
    hp = A((0, 2.0, 0))
    m.joint("Torso", None, A((0, 2.7, 0)))
    m.add("Torso", limb("cloth" if clothes else "wood", [ch + A((0, 0.52, 0)), ch + A((0, 0.20, 0)), ch + A((0, -0.35, 0))], [(0.44 * tw, 0.30 * big), (0.60 * tw, 0.40 * big), (0.38 * tw, 0.30 * big)], n=8, sq=0.35, mid=1) + blob("wood2", (0, 2.38, 0), 0.22 * big, seg=(4, 7), box=0.4) + limb("cloth2" if clothes else "wood", [hp + A((0, 0.24, 0)), hp + A((0, -0.18, 0))], [(0.36 * tw, 0.28 * big), (0.42 * tw, 0.31 * big)], n=8, sq=0.35))
    if clothes:
        for i in range(3):
            m.add("Torso", blob("trim", ch + A((0, 0.30 - 0.24 * i, -0.40 * big + 0.02 * i)), 0.06, seg=(3, 5), box=0))
    nk = ch + A((0, 0.62, 0))
    m.joint("Head", "Torso", nk)
    h = nk + A((0, hs * 1.05, -0.03))
    m.add("Head", limb("wood2", [nk - A((0, 0.12, 0)), nk + A((0, 0.12, 0))], 0.14, n=6, box=0) + blob("pale", h, (hs, hs * 1.08, hs * 0.94), seg=(6, 10), k=2.5))
    if face == "paint":
        for s in (1, -1):
            m.add("Head", blob("dark", h + A((s * hs * 0.38, hs * 0.10, -hs * 0.86)), (hs * 0.22, hs * 0.26, 0.06), seg=(4, 7), box=0) + blob("eye", h + A((s * hs * 0.38, hs * 0.10, -hs * 0.94)), (hs * 0.11, hs * 0.14, 0.05), seg=(4, 6), box=0.2) + blob("blush", h + A((s * hs * 0.58, -hs * 0.26, -hs * 0.74)), (hs * 0.17, hs * 0.13, 0.05), seg=(3, 6), box=0))
        m.add("Head", spike("blush", h + A((0, -hs * 0.05, -hs * 0.85)), h + A((0, -hs * 0.02, -hs * 1.35)), hs * 0.13, n=5, box=0.2))
        # the hinged jaw of a doll: two cuts and a block between them
        m.add("Head", block("pale", h + A((0, -hs * 0.72, -hs * 0.62)), (hs * 0.62, hs * 0.42, hs * 0.55), 0.04, box=0.3) + block("dark", h + A((0, -hs * 0.53, -hs * 0.76)), (hs * 0.60, hs * 0.045, hs * 0.2), 0.0, box=0))
        for s in (1, -1):
            m.add("Head", block("dark", h + A((s * hs * 0.34, -hs * 0.70, -hs * 0.68)), (hs * 0.05, hs * 0.44, hs * 0.5), 0.0, box=0))
    m.F.update(headc=h, headr=hs, crown=h + A((0, hs, 0)), chest=ch, neck=nk, hip=hp)
    s0 = A((0.62 * tw + 0.12, ch[1] + 0.40, 0))
    m.jpair("Arm", "Torso", s0)
    e, w = s0 + A((0.12, -0.72, 0.02)), s0 + A((0.15, -1.36, -0.16))
    sl = "cloth" if clothes else "wood"
    m.pair("Arm", blob("wood2", s0, 0.19 * big, seg=(4, 7), box=0.4) + limb(sl, [s0 + A((0.02, -0.10, 0)), e + A((0, 0.10, 0))], [0.17 * big, 0.14 * big], n=7))
    m.jpair("Fore", "Arm*", e)
    m.pair("Fore", blob("wood2", e, 0.14 * big, seg=(4, 6), box=0) + limb("wood", [e + A((0, -0.08, 0)), w + A((0, 0.08, 0))], [0.12 * big, 0.14 * big], n=7) + blob("wood2", w, 0.09 * big, seg=(3, 5), box=0) + block("pale", w + A((0, -0.17, -0.02)), (0.20 * big, 0.28, 0.24 * big), 0.05))
    m.F.update(sh=s0, el=e, wr=w, hand=w + A((0, -0.18, 0)), grip=w + A((0, -0.18, -0.02)), armJ="Fore", handJ="Fore", armw=0.3)
    for s, J in ((1, "Sway1"), (-1, "Sway2")):
        p = A((s * 0.24 * tw, 1.80, 0))
        m.joint(J, "Torso", p)
        kn = p + A((s * 0.03, -0.66 * legs, -0.05))
        an = kn + A((0, -0.62 * legs, 0.06))
        m.add(J, blob("wood2", p, 0.17 * big, seg=(4, 6), box=0) + limb("cloth2" if clothes else "wood", [p + A((0, -0.08, 0)), kn + A((0, 0.08, 0))], [0.18 * big, 0.14 * big], n=7) + blob("wood2", kn, 0.14 * big, seg=(4, 6), box=0) + limb("wood", [kn + A((0, -0.08, 0)), an], [0.13 * big, 0.11 * big], n=7) + limb("dark", [an + A((0, 0.02, 0.06)), an + A((0, -0.06, -0.20 * big)), an + A((0, -0.03, -0.42 * big))], [(0.13 * big, 0.12), (0.14 * big, 0.10), (0.08, 0.06)], n=6, sq=0.3))
    if bar:
        top = A((0, h[1] + 1.75, 0.0))
        m.F["bar"] = top
        m.add("Torso", limb("wood2", [top + A((-0.85, 0, 0)), top + A((0.85, 0, 0))], 0.075, n=6, box=0.6) + limb("wood2", [top + A((0, 0.02, -0.62)), top + A((0, 0.02, 0.62))], 0.07, n=6, box=0.5) + ring("trim", top + A((0, 0.18, 0)), 0.13, 0.035, n=8, axis=(0, 0, 1), box=0), gear=True)
        for p, q in ((A((0.85, 0, 0)), s0 + A((0.0, 0.15, 0))), (A((-0.85, 0, 0)), s0 * A((-1, 1, 1)) + A((0, 0.15, 0))), (A((0, 0, 0.6)), A((0.0, ch[1] + 0.5, 0.25))), (A((0, 0, -0.6)), h + A((0, hs * 0.9, -0.2)))):
            m.add("Torso", limb("rope", [top + p, q], 0.016, n=3, box=0), gear=True)
    return m


@design("jester_doll")
def _(k):
    m = doll(k, 0.9, hs=0.52, cloth3=(66, 120, 170))
    h, r = m.F["headc"], m.F["headr"]
    # three horns of a fool's cap, bells on all of them, a ruff
    m.add("Head", band("cloth", h + A((0, r * 0.52, 0)), r * 1.03, r * 0.98, 0.22, 0.05, n=10, sq=0, box=0.2), gear=True)
    for s, sl, tz in ((1, "cloth", 0), (-1, "cloth3", 0), (0, "cloth2", 1)):
        P = [h + A((s * r * 0.35, r * 0.70, tz * 0.1)), h + A((s * r * 1.05, r * 1.75, tz * 0.35)), h + A((s * r * 1.85, r * 1.55, tz * 0.75)), h + A((s * r * 2.15, r * 0.80, tz * 1.05))]
        m.add("Head", limb(sl, P, [r * 0.62, r * 0.42, r * 0.24, 0.05], n=7, mid=1, box=0.6) + blob("trim", P[3], 0.10, seg=(4, 6), box=0.2), gear=True)
    n = m.F["neck"]
    for i in range(10):
        a = 36 * i
        m.add("Torso", tuft("cloth2" if i % 2 else "cloth3", n + A((sn(a) * 0.14, -0.02, -cs(a) * 0.12)), (sn(a), -0.12, -cs(a)), 0.55, 0.26, 0.1, thick=0.2), gear=True)
    return m


@design("stringed_soldier")
def _(k):
    m = doll(k, 1.1, cloth2=(236, 232, 222), wood2=(120, 84, 56))
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", lathe("dark", [(r * 0.45, r * 1.02), (r * 0.55, r * 1.02), (r * 1.9, r * 0.92), (r * 2.05, r * 1.05), (r * 2.15, r * 1.0)], n=10, at=h) + block("dark", h + A((0, r * 0.50, -r * 1.05)), (r * 1.5, 0.05, 0.28), 0.02, euler(x=12), box=0.2) + gem("trim", h + A((0, r * 1.15, -r * 1.0)), 0.16, 0.36, 0.05, n=6, box=0.2) + tuft("blush", h + A((0, r * 2.1, -r * 0.4)), (0, 1, 0), 0.62, 0.22, 0.0, thick=1), gear=True)
    for s in (1, -1):
        m.add("Torso", blob("trim", m.F["sh"] * A((s, 1, 1)) + A((s * 0.04, 0.16, 0)), (0.30, 0.09, 0.26), seg=(4, 8), box=0.3), gear=True)
        for i in range(4):
            m.add("Torso", limb("trim", [m.F["sh"] * A((s, 1, 1)) + A((s * 0.24, 0.12, -0.15 + 0.1 * i)), m.F["sh"] * A((s, 1, 1)) + A((s * 0.28, -0.08, -0.15 + 0.1 * i))], 0.03, n=4, box=0), gear=True)
        c = m.F["chest"]
        m.add("Torso", limb("cloth2", [c + A((s * 0.50, 0.42, -0.20)), c + A((0, 0.0, -0.44)), c + A((-s * 0.36, -0.30, -0.28))], (0.07, 0.03), n=4, sq=0, box=0.1), gear=True)
    hold(m, X.sword(1.9, 0.20, guard="trim"), 62)
    return m


@design("ballet_doll")
def _(k):
    m = doll(k, 0.80, legs=1.25, cloth2=(255, 236, 244), hair=(96, 60, 48), hs=0.40)
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", blob("hair", h + A((0, r * 0.22, r * 0.14)), (r * 1.04, r * 0.95, r * 0.98), seg=(5, 9), box=0.5) + blob("hair", h + A((0, r * 1.30, r * 0.25)), r * 0.52, seg=(5, 8), box=0.5) + ring("trim", h + A((0, r * 0.95, r * 0.18)), r * 0.42, 0.035, n=9, box=0), gear=True)
    p = A((0, 2.22, 0))
    for q, (rr, dy, sl) in enumerate(((1.35, 0.02, "cloth"), (1.15, 0.12, "cloth2"), (0.95, 0.20, "cloth"))):
        n = 12
        for i in range(n):
            a = 360 / n * i + 15 * q
            m.add("Torso", tuft(sl, p + A((sn(a) * 0.25, dy, -cs(a) * 0.2)), (sn(a), 0.10, -cs(a)), rr, 0.50, 0.12, thick=0.12), gear=True)
    for s in (1, -1):  # (ribbons from the wrists, blades for toes)
        m.add("Fore" + ("R" if s > 0 else "L"), spike("metal", m.F["hand"] * A((s, 1, 1)), m.F["hand"] * A((s, 1, 1)) + A((s * 0.1, -0.95, -0.35)), 0.09, n=4), gear=True)
        J = "Sway1" if s > 0 else "Sway2"
        m.add(J, spike("metal", m.joints[J]["at"] + A((s * 0.03, -1.62, -0.35)), m.joints[J]["at"] + A((s * 0.03, -2.05, -0.75)), 0.08, n=4, box=0.2), gear=True)
    return m


@design("doll_archer")
def _(k):
    m = doll(k, 0.95, feather=(214, 74, 60))
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", hull("cloth", [h + A(p) for p in ((r * 1.05, r * 0.45, 0.1), (-r * 1.05, r * 0.45, 0.1), (r * 0.8, r * 0.45, r * 0.9), (-r * 0.8, r * 0.45, r * 0.9), (0, r * 0.45, -r * 1.7), (0, r * 1.55, r * 0.15), (0, r * 1.15, r * 0.75))]) + tuft("feather", h + A((r * 0.55, r * 0.75, r * 0.2)), (0.45, 0.75, 1), 0.95, 0.16, 0.2), gear=True)
    c = m.F["chest"]
    m.add("Torso", X.quiver(0.85, "leather", "feather", 4).turn(rotm("z", -24)).move(*(c + A((0.10, 0.05, 0.48)))) + limb("leather", [c + A((0.42, 0.42, -0.24)), c + A((0, 0.0, -0.45)), c + A((-0.38, -0.32, -0.25))], (0.07, 0.03), n=4, sq=0, box=0), gear=True)
    for s in (1, -1):
        for i in range(4):
            a = -90 + 45 * i + (180 if s < 0 else 0)
            m.add("Torso", tuft("cloth", A((sn(a) * 0.28, 1.98, -cs(a) * 0.24)), (sn(a) * 0.4, -1, -cs(a) * 0.4), 0.55, 0.34, 0, up=(sn(a), 0, -cs(a)), thick=0.15), gear=True)
    p = m.F["hand"] * A((-1, 1, 1))
    m.add("ForeL", X.bow(2.5, "wood2", "trim").move(*(p + A((0, 0, -0.15)))), gear=True)
    return m


@design("string_witch")
def _(k):
    m = doll(k, 0.85, bar=False, hair=(206, 196, 214), glow=(220, 120, 255), web=(236, 200, 255), pale=(206, 216, 190))
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", lathe("cloth", [(r * 0.42, r * 2.1), (r * 0.52, r * 2.05), (r * 0.60, r * 1.0), (r * 1.6, r * 0.62), (r * 2.4, r * 0.32)], n=10, at=h) + limb("cloth", [h + A((0, r * 2.35, 0)), h + A((0.12, r * 3.0, 0.2)), h + A((0.05, r * 3.3, 0.62))], [r * 0.33, r * 0.2, 0.02], n=6, box=0.4) + band("glow", h + A((0, r * 0.75, 0)), r * 0.98, r * 0.98, 0.12, 0.02, n=10, sq=0, box=0), gear=True)
    for i in range(9):
        a = 70 + 27.5 * i
        m.add("Head", tuft("hair", h + A((sn(a) * r * 0.9, r * 0.3, -cs(a) * r * 0.8)), (sn(a) * 0.4, -1, -cs(a) * 0.4), 1.25, 0.24, 0.1, up=(sn(a), 0, -cs(a)), thick=0.4), gear=True)
    # the strings are hers: a loom of them from every finger, and a skirt of rags
    for i in range(10):
        a = 36 * i
        m.add("Torso", tuft("cloth" if i % 2 else "cloth2", A((sn(a) * 0.30, 2.15, -cs(a) * 0.26)), (sn(a) * 0.42, -1, -cs(a) * 0.42), 1.55 + 0.25 * (i % 3), 0.42, 0, up=(sn(a), 0, -cs(a)), thick=0.13), gear=True)
    f = m.F["hand"]
    for i in range(4):
        e = A((0.95 + 0.32 * i, 0.15 + 0.1 * (i % 2), -0.95 - 0.12 * i))
        m.pair("Fore", limb("web", [f + A((0.05 * (i - 1.5), -0.12, -0.05)), e], 0.018, n=3, box=0) + (blob("wood", e, 0.11, seg=(4, 6), box=0.15) + limb("wood", [e - A((0, 0.05, 0)), e - A((0, 0.32, 0))], [0.09, 0.07], n=5, box=0.1) if i % 2 else gem("glow", e, 0.10, 0.28, n=4, box=0.1)), gear=True)
    return m


@design("puppet_keeper")
def _(k):
    m = doll(k, 1.05, bar=False, cloth2=(66, 60, 82), pale=(196, 170, 140), hs=0.42, blush=(160, 60, 60))
    h, r = m.F["headc"], m.F["headr"]
    m.add("Head", lathe("cloth", [(r * 0.55, r * 1.75), (r * 0.65, r * 1.70), (r * 0.66, r * 0.95), (r * 2.6, r * 1.10), (r * 2.65, r * 0.9)], n=11, at=h) + band("blush", h + A((0, r * 0.85, 0)), r * 1.0, r * 1.0, 0.2, 0.03, n=11, sq=0, box=0) + ring("trim", h + A((r * 0.38, r * 0.10, -r * 0.98)), r * 0.30, 0.03, n=9, axis=(0, 0, 1), box=0), gear=True)
    for s in (1, -1):  # (a tailcoat with a high collar, two small puppets of his own on crosses)
        m.add("Torso", plate("cloth", [(0, 0), (0.38, 0.05), (0.60, 0.62), (0.15, 0.50)], m.F["neck"] + A((s * 0.12, -0.20, 0.05)), (s, 0, 0.35), (0, 1, 0.15), 0.04, 0.04, edge="trim"), gear=True)
        m.add("Torso", cloth("cloth", [A((s * 0.04, 2.15, 0.32)), A((s * 0.34, 2.18, 0.26)), A((s * 0.48, 2.22, 0.02))], 1.65, 0.12, 0.1, out=(s * 0.3, 0, 1), rows=2, trim="trim", trim_h=0.08), gear=True)
        f = m.F["hand"] * A((s, 1, 1)) + A((s * 0.18, 0.10, -0.55))
        g = limb("wood2", [f + A((-0.34, 0, 0)), f + A((0.34, 0, 0))], 0.045, n=5, box=0.2) + limb("wood2", [f + A((0, 0, -0.30)), f + A((0, 0, 0.45))], 0.04, n=5, box=0.2)
        b = f + A((0, -1.05, 0))
        g = g + blob("pale", b + A((0, 0.32, 0)), 0.15, seg=(4, 7), box=0.2) + limb("blush" if s > 0 else "trim", [b + A((0, 0.18, 0)), b + A((0, -0.22, 0))], [0.09, 0.17], n=6, box=0.3)
        for x in (1, -1):
            g = g + limb("rope", [f + A((x * 0.32, 0, 0)), b + A((x * 0.24, 0.02, 0))], 0.012, n=3, box=0) + limb("wood", [b + A((x * 0.08, 0.12, 0)), b + A((x * 0.26, 0.0, 0))], 0.035, n=4, box=0) + limb("wood", [b + A((x * 0.07, -0.2, 0)), b + A((x * 0.10, -0.50, 0))], 0.04, n=4, box=0)
        m.add("Fore" + ("R" if s > 0 else "L"), g + limb("rope", [f + A((0, 0, -0.28)), b + A((0, 0.45, 0))], 0.012, n=3, box=0), gear=True)
    return m


@design("giant_marionette")
def _(k):
    m = doll(k, 1.45, clothes=False, big=1.55, hs=0.42, metal=(104, 98, 100), trim=(150, 120, 90))
    h, r = m.F["headc"], m.F["headr"]
    c = m.F["chest"]
    # unpainted, iron-bound, spiked: fists like mauls, one eye a nail
    for y in (0.40, -0.10):
        m.add("Torso", band("metal", c + A((0, y, 0)), 0.88 - 0.04 * (y < 0), 0.62, 0.15, 0.05, n=8, sq=0.35, box=0), gear=True)
    for s in (1, -1):
        for i in range(3):
            p = c + A((s * (0.55 + 0.20 * i), 0.62 - 0.08 * i, 0.10 * (i - 1)))
            m.add("Torso", spike("metal", p, p + A((s * 0.22, 0.75 - 0.1 * i, 0.05)), 0.11, n=4, box=0.2), gear=True)
    f = m.F["hand"] + A((0, -0.22, 0))
    g = block("wood", f, (0.78, 0.72, 0.78), 0.10) + band("metal", f, 0.42, 0.42, 0.16, 0.04, n=8, sq=0.8, box=0)
    for i in range(4):
        p = f + A((-0.24 + 0.48 * (i % 2), -0.18 + 0.36 * (i // 2), -0.38))
        g = g + spike("metal", p, p + A((0, 0, -0.40)), 0.09, n=4, box=0.1)
    m.pair("Fore", g, gear=True)
    m.add("Head", spike("metal", h + A((r * 0.38, r * 0.10, -r * 0.85)), h + A((r * 0.45, r * 0.2, -r * 1.7)), 0.10, n=5, box=0.1) + band("metal", h + A((0, r * 0.62, 0)), r * 0.98, r * 0.92, 0.16, 0.04, n=10, sq=0, box=0), gear=True)
    return m


@design("curtain_king")
def _(k):
    m = doll(k, 1.0, bar=False, pale=(244, 236, 222), cloth=(166, 30, 48), cloth2=(222, 60, 74), trim=(246, 206, 104), hs=0.46)
    h, r = m.F["headc"], m.F["headr"]
    # he wears his theatre: a gilded arch over him, curtains to both sides, footlights
    for s in (1, -1):
        m.add("Torso", limb("trim", [(s * 1.75, 0.75, 0.45), (s * 1.75, 4.35, 0.45)], 0.13, n=7) + lathe("trim", [(0, 0.24), (0.15, 0.26), (0.30, 0.15)], n=8, at=(s * 1.75, 4.25, 0.45), box=0.3) + spike("trim", (s * 1.75, 4.5, 0.45), (s * 1.75, 5.15, 0.45), 0.14, n=6), gear=True)
        for i in range(4):
            x = s * (1.62 - 0.30 * i)
            m.add("Torso", limb("cloth" if i % 2 else "cloth2", [(x, 4.55, 0.55), (x + s * 0.10 * i, 3.0, 0.62), (s * 1.55, 2.35 + 0.05 * i, 0.55), (s * (1.62 - 0.12 * i), 0.55 + 0.1 * i, 0.60)], [(0.20, 0.13), (0.18, 0.12), (0.10, 0.10), (0.20, 0.14)], n=6, sq=0.1, mid=1, box=0.4), gear=True)
        m.add("Torso", ring("trim", (s * 1.55, 2.38, 0.55), 0.22, 0.05, n=8, box=0), gear=True)
    A_ = [A((sn(a) * 1.78, 4.35 + cs(a) * 0.85, 0.45)) for a in (-90, -60, -30, 0, 30, 60, 90)]
    m.add("Torso", limb("trim", A_, 0.12, n=6, box=0.8) + gem("glow", (0, 5.35, 0.40), 0.30, 0.62, 0.12, n=6, box=0.4), gear=True)
    for i in range(6):
        m.add("Torso", tuft("cloth", (-1.35 + 0.54 * i, 4.85 + 0.28 * cs(-60 + 24 * i), 0.38), (0, -1, 0), 0.62, 0.52, 0, up=(0, 0, -1), thick=0.2), gear=True)
    n = 8
    for i in range(n):
        a = -84 + 24 * i
        m.add("Head", spike("trim", h + A((sn(a) * r * 0.85, r * 0.60, -cs(a) * r * 0.8)), h + A((sn(a) * r * 1.15, r * (1.55 if i % 2 else 1.95), -cs(a) * r * 1.05)), 0.12, n=4, box=0.2), gear=True)
    m.add("Head", band("trim", h + A((0, r * 0.62, 0)), r * 1.0, r * 0.94, 0.2, 0.05, n=10, sq=0, box=0.3), gear=True)
    m.add("Torso", cloth("cloth", [A((-0.72, 3.45, 0.30)), A((-0.25, 3.5, 0.36)), A((0.25, 3.5, 0.36)), A((0.72, 3.45, 0.30))], 2.7, 0.35, 0.1, out=(0, 0, 1), rows=3, trim="trim", trim_h=0.14), gear=True)
    for i in range(9):
        a = 40 * i
        m.add("Torso", blob("bone", m.F["neck"] + A((sn(a) * 0.42, -0.08, -cs(a) * 0.30)), (0.18, 0.13, 0.16), seg=(4, 6), box=0.1), gear=True)
    hold(m, X.staff(2.3, "orb", 0.8, haft="trim", glow="glow"), 16)
    return m


# ── anglers ──────────────────────────────────────────────────────────────────
def angler(k, jaw=1.0, flat=1.0, L=1.0, lures=1, long_=1.0, teethslot="bone", fat=1.0, **slots):
    c0 = K.hexc(k["c"])
    m = new(k, **dict(dict(skin=c0, skin2=K.hexc(k["a"]), fin=K.mul(K.hexc(k["a"]), 0.75), bone=(240, 238, 214), dark=(20, 18, 26), glow=K.hexc(k["eye"]), mouth=(120, 46, 62), stone=(110, 104, 96)), **slots))
    y = 1.05
    b = A((0, y, 0.1))
    m.joint("Torso", None, b)
    W_, H = 0.92 * fat, 0.88 * flat * fat
    m.add("Torso", limb("skin", [(0, y + 0.02, 1.25 * L), (0, y + 0.05, 0.55), (0, y + 0.08, -0.35)], [(0.34, 0.40 * flat), (0.72 * fat, 0.74 * flat * fat), (W_, H)], n=10, sq=0.1, mid=1) + blob("skin2", (0, y - 0.22 * flat, 0.0), (W_ * 0.86, H * 0.80, 0.85), seg=(5, 9), box=0))
    hd = A((0, y + 0.10, -0.55))
    m.joint("Head", "Torso", hd)
    m.add("Head", limb("skin", [(0, y + 0.16, -0.10), (0, y + 0.22, -0.75), (0, y + 0.24 * flat, -1.40)], [(W_ * 1.0, H * 0.92), (W_ * 1.08, H * 0.78), (W_ * 0.72, H * 0.36)], n=10, sq=0.15, mid=1) + blob("mouth", (0, y - 0.12, -0.62), (W_ * 0.86, H * 0.42, 0.60), seg=(4, 8), box=0))
    for s in (1, -1):
        p = A((s * W_ * 0.72, y + H * 0.66 + 0.10, -0.92))
        m.add("Head", blob("skin", p, 0.22, seg=(4, 7), box=0.2) + blob("eye", p + A((s * 0.06, 0.03, -0.12)), 0.15, seg=(4, 7), box=0.4) + blob("dark", p + A((s * 0.08, 0.03, -0.25)), (0.05, 0.10, 0.04), seg=(3, 5), box=0))
    # upper teeth hang, lower ones stand taller than the head is long
    for i in range(9):
        a = -80 + 20 * i
        p = A((sn(a) * W_ * 0.88, y + 0.02, -0.62 - cs(a) * 0.72))
        m.add("Head", spike(teethslot, p + A((0, 0.10, 0.03)), p + A((sn(a) * 0.05, -0.32 - 0.12 * (i % 2), -0.05)), 0.07, n=4, box=0))
    j = A((0, y - 0.25 * flat, -0.25))
    m.joint("Jaw", "Head", j)
    J = 1.05 * jaw
    m.add("Jaw", limb("skin", [(sn(a) * W_ * 0.98 * (0.6 + 0.4 * J), y - 0.42 * flat * J, -0.55 - cs(a) * 0.90 * J) for a in (-95, -55, -20, 20, 55, 95)], [(0.17, 0.20)] * 6, n=6, sq=0.2, box=0.6) + blob("skin2", (0, y - 0.55 * flat * J, -0.55), (W_ * 0.88, 0.26 * J, 0.78 * J), seg=(4, 9), box=0.7))
    for i in range(8):
        a = -84 + 24 * i
        p = A((sn(a) * W_ * 0.96 * (0.6 + 0.4 * J), y - 0.32 * flat * J, -0.55 - cs(a) * 0.90 * J))
        m.add("Jaw", spike(teethslot, p, p + A((sn(a) * 0.08, (0.55 if i % 2 else 0.36) * J, -0.06)), 0.085, n=4, box=0))
    F = m.F
    F.update(y=y, W=W_, H=H, headc=A((0, y + 0.2, -0.8)), headr=W_)
    # lures: one that the client swings, the others fixed to it
    r0 = A((0, y + H + 0.10, -0.55))
    m.joint("Lure", "Head", r0)
    for i in range(lures):
        x = (0, 0.55, -0.55)[i]
        P = [r0 + A((x * 0.4, -0.12, 0.1)), r0 + A((x * 0.9, 0.85, 0.05)), r0 + A((x * 1.2, 1.15, -0.65)), r0 + A((x * 1.3, 0.72, -1.10))]
        m.add("Lure", limb("skin2", P, [0.075, 0.055, 0.045, 0.03], n=5, sq=0, mid=2, box=0.4) + blob("glow", P[3] - A((0, 0.10, 0)), 0.17 if i == 0 else 0.13, seg=(5, 7), box=0.8 if i == 0 else 0.3))
        for q in range(3):
            m.add("Lure", tuft("glow" if q == 0 else "skin2", P[3] - A((0, 0.2, 0)), (sn(120 * q) * 0.5, -1, cs(120 * q) * 0.5), 0.32, 0.07, 0, thick=1, up=(1, 0, 0)))
    at = A((W_ * 0.92, y - 0.18, 0.25))
    m.jpair("Arm", "Torso", at)
    m.pair("Arm", fan("fin", at, unit(A((0.85, -0.35, 0.55))), A((0, 0.35, 1)), 0.75, 5, 78, "skin2"))
    s1 = A((0, y, 1.20 * L))
    m.joint("Seg1", "Torso", s1)
    m.joint("Seg2", "Seg1", s1 + A((0, 0, 0.62 * long_)))
    m.add("Seg1", limb("skin", [s1 - A((0, 0, 0.12)), s1 + A((0, 0, 0.72 * long_))], [(0.33, 0.38 * flat), (0.16, 0.22)], n=8, sq=0.1))
    e = s1 + A((0, 0, 0.62 * long_))
    m.add("Seg2", fan("fin", e, (0, 0, 1), (0, 1, 0), 0.95, 6, 120, "skin2") + limb("skin", [e - A((0, 0, 0.05)), e + A((0, 0, 0.18))], [0.17, 0.10], n=6, box=0.2))
    d0 = A((0, y + H * 0.92, 0.35))
    m.add("Torso", fan("fin", d0, (0, 0.8, 0.6), (0, -0.6, 0.8), 0.62, 5, 90, "skin2"))
    return m


def fan(slot, at, d, side, L, n=5, spread=80, rib=None, w=0.03, t=0.018):
    """a fin: ribs that open from one point with skin between them"""
    at, d, side = A(at), unit(A(d)), unit(A(side))
    P = []
    for i in range(n):
        a = math.radians(-spread / 2 + spread * i / (n - 1))
        P.append(unit(d * math.cos(a) + side * math.sin(a)) * L * (1.0 - 0.12 * abs(i - (n - 1) / 2)))
    nrm = unit(np.cross(d, side))
    g = G()
    for i in range(n - 1):
        m_ = (P[i] + P[i + 1]) * 0.44
        g = g + hull(slot, [at + q + nrm * z for q in (P[i] * 0.05, P[i], m_, P[i + 1]) for z in (t, -t)], box=0.35, tone=1.0 + 0.07 * (i % 2))
    if rib:
        for p in P:
            g = g + limb(rib, [at + p * 0.05, at + p * 1.06], [w, w * 0.4], n=4, sq=0, box=0)
    return g


@design("anglerfry")
def _(k):
    return angler(k, 0.85, L=0.8)


@design("mud_lurker")
def _(k):
    m = angler(k, 1.0, flat=0.62, fat=1.18, weed=(92, 104, 62))
    F = m.F
    for s in (1, -1):  # (a rug with a mouth: barbels, weed, mud)
        for i in range(3):
            p = A((s * (0.45 + 0.28 * i), F["y"] - 0.42, -1.25 + 0.2 * i))
            m.add("Jaw", limb("skin2", [p, p + A((s * 0.3, -0.15, -0.35)), p + A((s * 0.55, -0.42, -0.30))], [0.06, 0.045, 0.015], n=5, sq=0, box=0.2))
        for i in range(4):
            q = A((s * F["W"] * 0.98, F["y"] - 0.1, -0.6 + 0.45 * i))
            m.add("Torso", tuft("weed", q, (s, -0.15, 0.35), 0.55, 0.32, 0.3, thick=0.2))
    for i in range(4):
        m.add("Torso", rock("stone", (0.4 * (-1) ** i, F["y"] + F["H"] * 0.86, 0.2 + 0.25 * i), (0.26, 0.13, 0.24), i, box=0.15))
    return m


@design("glowmaw")
def _(k):
    m = angler(k, 1.25, teethslot="glow")
    for i in range(6):
        for s in (1, -1):
            m.add("Torso", blob("glow", (s * m.F["W"] * 0.94 * (1 - 0.07 * i), m.F["y"] + 0.1, -0.15 + 0.24 * i), (0.05, 0.08, 0.08), seg=(3, 5), box=0))
    return m


@design("ink_angler")
def _(k):
    m = angler(k, 0.9, ink=(96, 70, 150), fin=(70, 60, 120))
    F = m.F
    # a sac of ink on the back with a siphon that points where it looks
    p = A((0, F["y"] + F["H"] + 0.32, 0.30))
    m.add("Torso", blob("ink", p, (0.62, 0.55, 0.72), seg=(6, 9), box=0.9) + limb("skin", [p + A((0, 0.12, -0.45)), p + A((0, 0.42, -0.95)), p + A((0, 0.38, -1.35))], [0.24, 0.17, 0.21], n=7, mid=1, box=0.6) + blob("dark", p + A((0, 0.38, -1.40)), (0.14, 0.14, 0.05), seg=(3, 6), box=0))
    for i in range(6):
        a = 60 * i
        m.add("Torso", limb("skin", [p + A((sn(a) * 0.60, -0.30, cs(a) * 0.68)), p + A((sn(a) * 0.38, 0.38, cs(a) * 0.44))], [0.06, 0.02], n=4, sq=0, box=0))
    return m


@design("lamp_angler")
def _(k):
    m = angler(k, 1.0, lures=3)
    F = m.F
    m.add("Head", fan("fin", (0, F["y"] + F["H"] * 0.75, -0.25), (0, 1, 0.35), (1, 0, 0), 1.05, 7, 130, "skin2"))
    return m


@design("gulper")
def _(k):
    m = angler(k, 1.62, long_=2.4, fat=0.9, L=1.15, mouth=(150, 56, 76))
    F = m.F
    # a mouth with an eel behind it
    m.add("Jaw", blob("skin2", (0, F["y"] - 1.05, -0.55), (0.85, 0.55, 1.05), seg=(5, 10), box=0.8))
    for i in range(5):
        a = -60 + 30 * i
        m.add("Jaw", limb("skin", [(sn(a) * 0.80, F["y"] - 0.75, -0.55 - cs(a) * 1.0), (sn(a) * 0.50, F["y"] - 1.52, -0.55 - cs(a) * 0.55)], [0.06, 0.03], n=4, sq=0, box=0))
    s1 = m.joints["Seg1"]["at"]
    for i in range(5):
        p = s1 + A((0, 0.26 - 0.02 * i, 0.15 + 0.26 * i))
        m.add("Seg1", tuft("fin", p, (0, 0.8, 0.7), 0.42, 0.22, 0.1, up=(1, 0, 0), thick=0.15))
    return m


@design("deep_lantern")
def _(k):
    m = angler(k, 1.3, lures=3, trim=(120, 220, 200), fat=1.1)
    F = m.F
    for i in range(7):  # (a crest of spines with light at each tip, a scarred side, lights down it)
        z = -0.75 + 0.33 * i
        h = 1.35 - 0.16 * abs(i - 2)
        p = A((0, F["y"] + F["H"] * (0.98 - 0.05 * max(0, i - 3)), z))
        m.add("Torso" if i > 1 else "Head", limb("skin2", [p, p + A((0, h, 0.42))], [0.085, 0.02], n=5, sq=0, box=0.4) + blob("glow", p + A((0, h, 0.42)), 0.09, seg=(4, 6), box=0.15))
        if i:
            q = A((0, F["y"] + F["H"] * 0.9, z - 0.33))
            m.add("Torso" if i > 1 else "Head", hull("fin", [q + A((x, 0, 0)) for x in (0.02, -0.02)] + [p + A((x, 0, 0)) for x in (0.02, -0.02)] + [p + A((x, h * 0.62, 0.26)) for x in (0.02, -0.02)] + [q + A((x, h * 0.55, 0.22)) for x in (0.02, -0.02)], box=0.3))
    for s in (1, -1):
        for i in range(7):
            m.add("Torso", gem("glow", (s * (F["W"] * 1.0 - 0.06 * i), F["y"] - 0.05 + 0.1 * (i % 2), -0.2 + 0.24 * i), 0.10, 0.18, n=4, box=0))
        m.add("Jaw", horn("skin2", [(s * 0.85, F["y"] - 0.45, -0.9), (s * 1.25, F["y"] - 0.65, -1.35), (s * 1.15, F["y"] - 0.35, -1.95)], 0.14, 0.02, n=5, mid=1))
    return m


# ── skyrays ──────────────────────────────────────────────────────────────────
def ray(k, span=2.6, chord=1.15, sweep=0.55, hornk=1.0, tailL=1.0, thick=1.0, arc=0.22, edge=None, **slots):
    c0 = K.hexc(k["c"])
    m = new(k, **dict(dict(skin=c0, skin2=K.hexc(k["a"]), dark=(24, 26, 40), fin=K.mul(c0, 0.8), glow=K.hexc(k["eye"]), bone=(236, 236, 226), ribbon=(255, 170, 120), cloud=(240, 246, 255), trim=(230, 200, 120), stone=(140, 132, 122), leaf=(96, 156, 84), wood=(110, 84, 60)), **slots))
    y = 0.62
    b = A((0, y, 0))
    m.joint("Body", None, b)
    m.add("Body", limb("skin", [(0, y, 1.35), (0, y + 0.08, 0.45), (0, y + 0.08, -0.45), (0, y - 0.02, -1.15)], [(0.22, 0.15 * thick), (0.70, 0.36 * thick), (0.72, 0.36 * thick), (0.42, 0.17 * thick)], n=10, sq=0.05, mid=1) + blob("skin2", (0, y - 0.10 * thick, -0.10), (0.62, 0.30 * thick, 1.05), seg=(5, 10), box=0))
    m.add("Body", limb("dark", [(-0.30, y - 0.08, -1.22), (0, y - 0.12, -1.30), (0.30, y - 0.08, -1.22)], (0.05, 0.05), n=4, box=0))
    for s in (1, -1):
        p = A((s * 0.44, y + 0.24 * thick, -0.82))
        m.add("Body", blob("skin", p, (0.17, 0.15, 0.22), seg=(4, 7), box=0) + blob("eye", p + A((s * 0.07, 0.02, -0.09)), (0.09, 0.09, 0.10), seg=(4, 6), box=0.2))
        m.add("Body", limb("skin", [(s * 0.40, y, -1.0), (s * 0.48, y - 0.02, -1.0 - 0.42 * hornk), (s * 0.34, y - 0.10, -1.0 - 0.75 * hornk)], [(0.11, 0.15), (0.09, 0.12), (0.03, 0.05)], n=6, sq=0.1, mid=1, box=0.5))
        for i in range(3):
            m.add("Body", limb("fin", [(s * 0.20, y - 0.34 * thick, -0.6 + 0.2 * i), (s * 0.48, y - 0.27 * thick, -0.55 + 0.2 * i)], 0.03, n=4, box=0))
    at = A((0.55, y, 0.05))
    m.jpair("Wing", "Body", at)
    X_ = [0.35, 0.95, 0.35 + span * 0.55, 0.35 + span * 0.85, 0.35 + span]
    Z = [0.0, 0.05, sweep * 0.45, sweep * 0.95, sweep * 1.5]
    Y = [0.0, 0.02, arc * 0.7, arc, arc * 0.8]
    R_ = [(chord, 0.30 * thick), (chord * 0.93, 0.20 * thick), (chord * 0.58, 0.10), (chord * 0.28, 0.06), (0.04, 0.02)]
    P = [A((X_[i], y + Y[i], Z[i])) for i in range(5)]
    m.pair("Wing", limb("skin", P, R_, n=8, sq=0, ref=(0, 0, 1), mid=1, box=1.4))
    m.pair("Wing", limb("skin2", [p - A((0, 0.05 + 0.02 * thick, 0)) for p in P], [(a * 0.94, q * 0.92) for a, q in R_], n=8, sq=0, ref=(0, 0, 1), mid=1, box=0))
    if edge:
        m.pair("Wing", limb(edge, [P[i] + A((0, 0.02, -R_[i][0] * 0.98)) for i in range(1, 5)], [0.05, 0.045, 0.035, 0.01], n=4, sq=0, box=0))
    m.F.update(y=y, P=P, R=R_, top=lambda i, u: P[i] + A((0, R_[i][1] * 0.9, R_[i][0] * u)), headc=b, headr=0.6)
    t = A((0, y, 1.25))
    q = 1.25 * tailL
    m.joint("Tail", "Body", t)
    m.joint("Tail2", "Tail", t + A((0, 0, q)))
    m.joint("Tail3", "Tail2", t + A((0, 0, 2 * q)))
    for i, J in enumerate(("Tail", "Tail2", "Tail3")):
        m.add(J, limb("skin", [t + A((0, 0, q * i - 0.05)), t + A((0, 0, q * (i + 1)))], [0.15 - 0.045 * i, 0.105 - 0.045 * i], n=6, sq=0, box=0.6))
    m.F.update(t=t, q=q, tip=t + A((0, 0, 3 * q)))
    return m


@design("kite_ray")
def _(k):
    m = ray(k, 1.9, 1.35, 0.1, 0.6, 0.8, ribbon=(255, 150, 110))
    for i in range(4):  # (a kite's bows all down the tail)
        p = m.F["t"] + A((0, 0, 0.5 + 0.72 * i))
        J = ("Tail", "Tail2", "Tail3")[min(2, int((0.5 + 0.72 * i) / m.F["q"]))]
        for s in (1, -1):
            m.add(J, tuft("ribbon", p, (s, 0.25, 0.2), 0.42, 0.28, 0.1, thick=0.2))
    m.pair("Wing", limb("ribbon", [m.F["P"][1] + A((0, 0.24, -1.2)), m.F["P"][3] + A((0, 0.1, 0.05)), m.F["P"][1] + A((0, 0.24, 1.2))], 0.045, n=4, sq=0, box=0))
    return m


@design("glider_ray")
def _(k):
    m = ray(k, 3.3, 0.95, 0.85, 1.1, 1.0, spot=(226, 240, 252))
    rng = random.Random(4)
    for i in range(7):
        q = 1 + i % 3
        p = m.F["top"](q, rng.uniform(-0.5, 0.5))
        m.pair("Wing", blob("spot", p, (0.13 - 0.02 * q, 0.035, 0.13 - 0.02 * q), seg=(3, 7), box=0))
    m.add("Tail3", barb(m))
    return m


def barb(m, k=1.0, slot="bone"):
    e = m.F["tip"]
    return spike(slot, e - A((0, 0, 0.15)), e + A((0, 0.08, 0.75 * k)), 0.11 * k, n=4, box=0.4) + spike(slot, e, e + A((0.26 * k, 0, -0.32 * k)), 0.06 * k, n=4, box=0) + spike(slot, e, e + A((-0.26 * k, 0, -0.32 * k)), 0.06 * k, n=4, box=0)


@design("spark_ray")
def _(k):
    m = ray(k, 2.5, 0.85, -0.55, 1.3, 0.9, edge="glow")
    for s in (1, -1):  # (swept forward, forks of light off the horns and tips)
        p = A((s * 0.34, 0.52, -1.95))
        m.add("Body", limb("glow", [p, p + A((s * 0.2, 0.18, -0.25)), p + A((s * 0.05, 0.12, -0.5)), p + A((s * 0.25, 0.3, -0.8))], [0.06, 0.05, 0.04, 0.01], n=4, sq=0, box=0.2))
    e = m.F["P"][4]
    m.pair("Wing", limb("glow", [e, e + A((0.25, 0.2, -0.15)), e + A((0.30, 0.0, -0.4)), e + A((0.65, 0.15, -0.55))], [0.05, 0.05, 0.04, 0.01], n=4, sq=0, box=0.2))
    m.add("Tail3", gem("glow", m.F["tip"], 0.16, 0.55, n=4, R=rotm("x", 90), box=0.4))
    return m


@design("barb_ray")
def _(k):
    m = ray(k, 2.2, 1.1, 0.65, 0.8, 1.1, thick=1.35)
    for i in range(6):
        p = A((0, 1.02 - 0.05 * abs(i - 2), -0.75 + 0.36 * i))
        m.add("Body", spike("bone", p, p + A((0, 0.62 - 0.05 * i, 0.35)), 0.11, n=5, box=0.3))
    for i in range(1, 5):
        e = m.F["P"][i] + A((0, 0, m.F["R"][i][0]))
        m.pair("Wing", spike("bone", e - A((0, 0, 0.15)), e + A((0.12, 0, 0.45)), 0.09, n=4, box=0.2))
    m.add("Tail3", barb(m, 1.6))
    for i in range(3):
        for s in (1, -1):
            p = m.F["t"] + A((0, 0, m.F["q"] * (1.2 + 0.35 * i)))
            m.add("Tail2", spike("bone", p, p + A((s * 0.35, 0.1, 0.22)), 0.06, n=4, box=0))
    return m


@design("cloud_ray")
def _(k):
    m = ray(k, 2.6, 1.2, 0.3, 0.7, 0.8, thick=1.2)
    rng = random.Random(8)
    for x, z, r in ((0, -0.35, 0.55), (0.35, 0.15, 0.50), (-0.38, 0.05, 0.52), (0, 0.65, 0.48), (0.1, 0.05, 0.62)):
        m.add("Body", blob("cloud", (x, 1.02 + 0.25 * r, z), (r, r * 0.72, r), seg=(5, 8), k=2.1, box=0.5))
    for i, r in ((1, 0.46), (2, 0.38), (3, 0.28)):
        for u in (-0.4, 0.5):
            m.pair("Wing", blob("cloud", m.F["top"](i, u) + A((0, 0.05, 0)), (r * rng.uniform(0.85, 1.1), r * 0.55, r * 0.9), seg=(4, 7), k=2.1, box=0.2))
    for J, z in (("Tail2", 1.4), ("Tail3", 2.4)):
        m.add(J, blob("cloud", m.F["t"] + A((0, 0, m.F["q"] * z / 1.25)), (0.26, 0.24, 0.34), seg=(4, 7), k=2.1, box=0.2))
    return m


@design("storm_ray")
def _(k):
    m = ray(k, 3.2, 1.25, 1.15, 1.5, 1.2, thick=1.15, edge="glow", bone=(190, 206, 230))
    f = m.F["top"]
    m.pair("Wing", limb("glow", [f(0, 0) + A((0.15, 0.05, 0)), f(1, -0.3) + A((0.1, 0.03, 0)), f(1, 0.35) + A((0.5, 0.03, 0)), f(2, -0.1) + A((0.1, 0.03, 0)), f(3, 0.3)], [0.07, 0.065, 0.06, 0.05, 0.01], n=4, sq=0, box=0.3))
    for i in range(5):
        p = A((0, 0.98 - 0.05 * i, -0.55 + 0.42 * i))
        m.add("Body", plate("fin", [(-0.22, 0), (0.24, 0), (0.42, 0.75 - 0.08 * i), (0.10, 0.45)], p, (0, 0, 1), (0, 1, 0), 0.05, 0.05, edge="glow", box=0.5))
    m.add("Tail3", barb(m, 2.0) + fan("fin", m.F["tip"] - A((0, 0, 0.5)), (0, 0, 1), (1, 0, 0), 0.9, 5, 110, "glow"))
    return m


@design("sky_mantle")
def _(k):
    m = ray(k, 3.6, 1.7, 0.6, 1.2, 1.1, thick=1.5, arc=0.35, water=(120, 200, 232), sand=(226, 208, 160))
    # an island rides on it: grass, a pine wood, one ruined arch, water that falls off the edge
    m.add("Body", rock("stone", (0, 1.05, 0.05), (0.80, 0.34, 1.02), 5, 3, 0.1, seg=(4, 10), box=0.6) + blob("leaf", (0, 1.30, 0.05), (0.76, 0.17, 0.96), seg=(4, 10), jag=0.06, box=0.5), gear=True)
    for x, z, h in ((-0.45, -0.35, 0.85), (-0.25, 0.25, 1.15), (-0.55, 0.45, 0.8), (0.15, 0.75, 0.95), (0.5, 0.55, 0.7)):
        p = A((x, 1.42, z))
        m.add("Body", limb("wood", [p, p + A((0, 0.25, 0))], 0.05, n=4, box=0) + lathe("leaf", [(0.18, 0.24), (0.42, 0.14), (0.42, 0.20), (h, 0.01)], n=6, at=p, box=0.3), gear=True)
    for s in (0, 1):
        m.add("Body", block("sand", (0.18 + 0.42 * s, 1.68, -0.42), (0.14, 0.62, 0.16), 0.02, box=0.3), gear=True)
    m.add("Body", block("sand", (0.39, 2.02, -0.42), (0.72, 0.13, 0.20), 0.02, euler(z=6), box=0.2) + limb("water", [(0.55, 1.45, 0.0), (0.92, 1.30, -0.05), (1.08, 0.35, -0.05), (1.10, -0.35, -0.05)], [(0.13, 0.05), (0.14, 0.05), (0.16, 0.05), (0.05, 0.03)], n=5, sq=0, ref=(0, 0, 1), box=0.3), gear=True)
    for i in (1, 2, 3):
        m.pair("Wing", blob("leaf", m.F["top"](i, 0.1), (0.42 - 0.08 * i, 0.09, 0.62 - 0.12 * i), seg=(4, 8), jag=0.1, box=0.1), gear=True)
    m.add("Tail3", fan("fin", m.F["tip"] - A((0, 0, 0.3)), (0, 0, 1), (1, 0, 0), 1.1, 5, 90, "skin2"))
    return m


# ── masques: a face, a veil, two gloves ──────────────────────────────────────
def masque(k, veil=2.3, wide=1.0, folds=9, hands=True, **slots):
    a = K.hexc(k["a"])
    m = new(k, **dict(dict(mask=K.hexc(k["c"]), cloth=a, cloth2=K.mul(a, 0.68), trim=(232, 194, 104), dark=(26, 20, 28), glow=K.hexc(k["eye"]), glove=(240, 236, 228), paint=(196, 48, 58), wood=(110, 80, 58), metal=(196, 202, 214), bone=(236, 226, 204), hair=(232, 226, 214)), **slots))
    m.joint("Torso", None, A((0, 1.75, 0.2)))
    top = A((0, 2.75, 0.15))
    m.add("Torso", limb("cloth", [top + A((0, 0.25, 0)), top + A((0, -0.15, 0)), top + A((0, -0.9, 0.05)), top + A((0, -veil * 0.72, 0.15))], [(0.30, 0.24), (0.78 * wide, 0.42), (0.60 * wide, 0.40), (0.42 * wide, 0.30)], n=9, sq=0.05, mid=1, box=0.8))
    for i in range(folds):
        t = 360 / folds * i + 12
        p = top + A((sn(t) * 0.62 * wide, -0.42, -cs(t) * 0.38))
        m.add("Torso", tuft("cloth" if i % 2 else "cloth2", p, (sn(t) * 0.16, -1, -cs(t) * 0.12 + 0.12), veil - 0.42 - 0.22 * (i % 3), 0.62, 0.0, up=(sn(t), 0, -cs(t)), thick=0.22))
    for i, x in enumerate((-0.5, 0, 0.5)):
        J = "Sway%d" % (i + 1)
        p = A((x, 2.55, 0.52))
        m.joint(J, "Torso", p)
        m.add(J, cloth("cloth2", [p + A((-0.24, 0, 0)), p, p + A((0.24, 0, 0))], veil * 0.85, 0.35, 0.35, out=(0, 0, 1), rows=3, seed=i))
    h = A((0, 3.35, -0.35))
    m.joint("Head", "Torso", A((0, 3.0, -0.15)))
    m.add("Head", blob("cloth2", h + A((0, 0.0, 0.42)), (0.60, 0.68, 0.45), seg=(5, 9), box=0.4) + limb("cloth2", [h + A((0, -0.4, 0.45)), top], [0.30, 0.36], n=7, box=0))
    m.F.update(headc=h, headr=0.7, crown=h + A((0, 0.75, 0.1)), chest=top + A((0, -0.4, 0)), neck=top + A((0, 0.2, 0)))
    if hands:
        s0 = A((0.80, 2.5, 0.15))
        m.jpair("Arm", "Torso", s0)
        w = A((1.12, 1.55, -0.45))
        m.pair("Arm", limb("cloth", [s0, lerp(s0, w, 0.5) + A((0.12, 0.02, 0.12)), w], [0.17, 0.21, 0.32], n=7, mid=1, cap=(0.4, 0.0)) + blob("glove", w + A((0, -0.18, -0.08)), (0.15, 0.19, 0.16), seg=(4, 7), box=0.6))
        for i in range(3):
            q = w + A((0.09 * (i - 1), -0.28, -0.14))
            m.pair("Arm", limb("glove", [q, q + A((0.03 * (i - 1), -0.24, -0.05)), q + A((0.03 * (i - 1), -0.40, 0.04))], [0.05, 0.045, 0.02], n=4, sq=0, box=0))
        m.F.update(sh=s0, el=lerp(s0, w, 0.5), wr=w, hand=w + A((0, -0.22, -0.08)), grip=w + A((0, -0.25, -0.12)), armJ="Arm", handJ="Arm", armw=0.4)
    return m, h


def face(m, h, out, slot="mask", edge="trim", crown_=0.16, J="Head", back=0.0):
    m.add(J, plate(slot, out, h, (1, 0, 0), (0, 1, 0), 0.10, 0.10, crown=crown_, edge=edge, box=1.2))


def slit(slot, p, w, h, tilt=0, curve=0.0, d=0.05):
    """a painted or cut shape lying on the mask: a crescent"""
    R = rotm("z", tilt)
    pts = []
    for i in range(6):
        u = -1 + 2 * i / 5
        pts.append(p + R @ A((u * w / 2, curve * (1 - u * u), 0)))
    r = [(h * (0.15 + 0.85 * (1 - (-1 + 2 * i / 5) ** 2)) / 2, d) for i in range(6)]
    return limb(slot, pts, r, n=4, sq=0, ref=(0, 1, 0), box=0)


def both_(fn):
    return fn(1) + fn(-1)


OVAL = [(-0.42, 0.72), (0.42, 0.72), (0.66, 0.30), (0.60, -0.28), (0.28, -0.78), (0, -0.88), (-0.28, -0.78), (-0.60, -0.28), (-0.66, 0.30)]


@design("grinning_masque")
def _(k):
    m, h = masque(k, 1.7)
    face(m, h, OVAL)
    z = -0.30
    m.add("Head", both_(lambda s: slit("dark", h + A((s * 0.27, 0.18, z)), 0.36, 0.20, -s * 14, 0.12)) + both_(lambda s: blob("glow", h + A((s * 0.27, 0.22, z - 0.05)), 0.055, seg=(3, 5), box=0)) + limb("dark", [h + A((x, y, z + 0.10 * abs(x) * 1.2)) for x, y in ((-0.52, -0.10), (-0.32, -0.42), (0, -0.54), (0.32, -0.42), (0.52, -0.10))], [(0.03, 0.05), (0.13, 0.05), (0.16, 0.05), (0.13, 0.05), (0.03, 0.05)], n=5, sq=0, ref=(0, 1, 0), box=0.2))
    m.add("Head", teeth("mask", [h + A((-0.38, -0.27, z - 0.04)), h + A((0, -0.40, z - 0.07)), h + A((0.38, -0.27, z - 0.04))], (0, -1, 0), 0.13, 0.10, 7, alt=0) + both_(lambda s: slit("paint", h + A((s * 0.46, -0.08, z + 0.12)), 0.2, 0.12, 0, 0.02)))
    return m


@design("weeping_masque")
def _(k):
    m, h = masque(k, 2.7, 0.8, trim=(170, 190, 224), hair=(60, 70, 110))
    face(m, h, [(x * 0.88, y * 1.22 - (0.1 if y < 0 else 0)) for x, y in OVAL])
    z = -0.30
    m.add("Head", both_(lambda s: slit("dark", h + A((s * 0.25, 0.18, z)), 0.36, 0.17, -s * 22, 0.07)) + slit("dark", h + A((0, -0.62, z)), 0.42, 0.12, 0, 0.14))
    for s in (1, -1):  # (tears that never land, hair that hangs like rain)
        p = h + A((s * 0.27, 0.08, z - 0.04))
        m.add("Head", limb("glow", [p, p + A((s * 0.03, -0.55, 0.02)), p + A((s * 0.03, -1.25, 0.05))], [0.035, 0.05, 0.075], n=5, sq=0, box=0.3) + gem("glow", p + A((s * 0.03, -1.55, 0.05)), 0.09, 0.28, n=5, box=0))
        for i in range(4):
            m.add("Head", tuft("hair", h + A((s * (0.18 + 0.15 * i), 0.82 - 0.16 * i, 0.05 + 0.05 * i)), (s * 0.12 * i, -1, 0.05), 2.1 - 0.2 * i, 0.22, 0.12, up=(s, 0, 0), thick=0.4))
    return m


@design("fox_masque")
def _(k):
    m, h = masque(k, 1.9, 0.85, glove=(60, 40, 44), hair=(240, 120, 60))
    face(m, h, [(-0.30, 0.45), (0.30, 0.45), (0.66, 0.42), (0.58, 0.0), (0.22, -0.45), (0.0, -0.62), (-0.22, -0.45), (-0.58, 0.0), (-0.66, 0.42)])
    z = -0.26
    m.add("Head", limb("mask", [h + A((0, 0.05, -0.15)), h + A((0, -0.22, -0.55)), h + A((0, -0.35, -0.85))], [(0.25, 0.22), (0.15, 0.13), (0.07, 0.06)], n=7, sq=0.2, box=0.5) + blob("dark", h + A((0, -0.33, -0.90)), 0.07, seg=(3, 6), box=0))
    m.add("Head", both_(lambda s: slit("dark", h + A((s * 0.33, 0.14, z)), 0.34, 0.14, s * 24, 0.03) + slit("glow", h + A((s * 0.33, 0.14, z - 0.03)), 0.20, 0.06, s * 24, 0.02) + slit("paint", h + A((s * 0.20, 0.36, z)), 0.12, 0.10, 0, 0) + slit("paint", h + A((s * 0.40, -0.16, z + 0.10)), 0.32, 0.05, -s * 16, 0) + slit("paint", h + A((s * 0.36, -0.27, z + 0.12)), 0.26, 0.05, -s * 30, 0)))
    for s in (1, -1):
        m.add("Head", hull("mask", [h + A((s * x, y, z_)) for x, y, z_ in ((0.18, 0.40, -0.06), (0.66, 0.36, -0.02), (0.55, 1.18, 0.02), (0.42, 0.45, 0.16))], box=0.6) + hull("paint", [h + A((s * x, y, z_)) for x, y, z_ in ((0.30, 0.46, -0.09), (0.56, 0.44, -0.08), (0.52, 0.92, -0.03), (0.42, 0.5, 0.02))], box=0))
    for i in range(3):  # (three tails)
        J = "Sway%d" % (i + 1)
        p = m.joints[J]["at"] + A((0, -1.0, 0.0))
        x = (i - 1) * 0.65
        m.add(J, limb("hair", [p, p + A((x * 0.7, 0.15, 0.65)), p + A((x * 1.2, 0.75, 1.10)), p + A((x * 1.1, 1.45, 1.15))], [0.08, 0.24, 0.27, 0.05], n=7, mid=1, box=0.7) + limb("mask", [p + A((x * 1.2, 0.95, 1.12)), p + A((x * 1.08, 1.62, 1.12))], [0.24, 0.02], n=6, box=0.2))
    g = X.sword(1.5, 0.16, guard=None if False else "trim", style="straight")
    hold(m, g, 66)
    hold(m, X.sword(1.5, 0.16, guard="trim"), 66, side="L") if False else None
    return m


@design("horned_masque")
def _(k):
    m, h = masque(k, 1.9, 1.35, horn=(60, 48, 50), hair=(40, 30, 32), glove=(150, 44, 40))
    face(m, h, [(-0.62, 0.62), (0.62, 0.62), (0.88, 0.18), (0.80, -0.45), (0.45, -0.80), (-0.45, -0.80), (-0.80, -0.45), (-0.88, 0.18)], crown_=0.25)
    z = -0.36
    m.add("Head", blob("mask", h + A((0, -0.05, -0.38)), (0.20, 0.18, 0.18), seg=(4, 7), box=0.3) + both_(lambda s: slit("dark", h + A((s * 0.36, 0.20, z)), 0.40, 0.20, s * 20, 0.03) + slit("glow", h + A((s * 0.36, 0.19, z - 0.04)), 0.22, 0.09, s * 20, 0.02) + limb("mask", [h + A((s * 0.08, 0.26, z - 0.05)), h + A((s * 0.45, 0.50, z - 0.02)), h + A((s * 0.78, 0.48, z + 0.16))], [0.07, 0.10, 0.03], n=5, box=0.2) + horn("horn", [h + A((s * 0.45, 0.62, 0)), h + A((s * 0.85, 1.05, -0.05)), h + A((s * 0.80, 1.65, -0.25))], 0.19, 0.03, n=6, rings=2, mid=1) + spike("bone", h + A((s * 0.42, -0.50, z - 0.02)), h + A((s * 0.55, 0.05, z - 0.22)), 0.09, n=5, box=0.1)))
    m.add("Head", block("dark", h + A((0, -0.50, z + 0.02)), (0.86, 0.20, 0.10), 0.02, box=0) + teeth("bone", [h + A((-0.34, -0.42, z - 0.04)), h + A((0.34, -0.42, z - 0.04))], (0, -1, 0), 0.17, 0.11, 6, alt=0))
    m.add("Head", ruff("hair", h + A((0, 0.05, 0.25)), 0.80, 0.80, (0, 0, 1), 13, 0.95, 0.40, 0.7, rows=1, seed=2))
    hold(m, X.club(2.0, 0.34, "wood", "metal"), 40)
    return m


@design("sun_masque")
def _(k):
    m, h = masque(k, 2.0, 0.95, folds=10, paint=(236, 120, 50), cloth2=(240, 190, 90))
    face(m, h, [(math.cos(i * math.pi / 6) * 0.72, math.sin(i * math.pi / 6) * 0.72) for i in range(12)], crown_=0.22)
    z = -0.34
    for i in range(16):
        a = 22.5 * i
        L = 0.75 if i % 2 else 0.45
        c = h + A((sn(a) * 0.70, cs(a) * 0.70, 0.05))
        e = h + A((sn(a + (10 if i % 2 else 0)) * (0.72 + L), cs(a + (10 if i % 2 else 0)) * (0.72 + L), 0.02))
        m.add("Head", spike("trim" if i % 2 else "paint", c, e, 0.15, n=4, flat=0.45, box=0.35))
    m.add("Head", both_(lambda s: slit("dark", h + A((s * 0.26, 0.12, z)), 0.28, 0.08, 0, -0.06) + slit("paint", h + A((s * 0.42, -0.14, z + 0.08)), 0.2, 0.14, 0, 0)) + slit("dark", h + A((0, -0.26, z)), 0.36, 0.09, 0, -0.10) + gem("glow", h + A((0, 0.42, z)), 0.16, 0.24, n=6, box=0.1) + limb("mask", [h + A((0, 0.28, z)), h + A((0, -0.06, z - 0.08))], [0.05, 0.09], n=5, box=0))
    return m


@design("twin_masque")
def _(k):
    m, h = masque(k, 2.3, 0.9, trim=(214, 196, 150), mask2=(40, 38, 48), cloth=(40, 38, 50), cloth2=(214, 210, 220))
    # half laughing in white, half weeping in black, split down the middle; a taller second face above
    half = [(0.03, 0.80), (0.44, 0.72), (0.68, 0.30), (0.62, -0.28), (0.30, -0.80), (0.03, -0.92)]
    m.add("Head", plate("mask", half, h, (1, 0, 0), (0, 1, 0), 0.10, 0.10, crown=0.1, edge="trim") + plate("mask2", [(-x, y) for x, y in half[::-1]], h, (1, 0, 0), (0, 1, 0), 0.10, 0.10, crown=0.1, edge="trim"))
    z = -0.26
    m.add("Head", slit("dark", h + A((0.30, 0.18, z)), 0.34, 0.18, -10, 0.12) + slit("glow", h + A((0.30, 0.22, z - 0.03)), 0.16, 0.07, 0, 0.03) + slit("mask", h + A((-0.30, 0.18, z)), 0.34, 0.16, 18, -0.10) + slit("glow", h + A((-0.30, 0.15, z - 0.03)), 0.16, 0.06, 18, 0) + limb("paint", [h + A((0.04, -0.52, z - 0.02)), h + A((0.28, -0.44, z)), h + A((0.50, -0.14, z + 0.12))], [0.05, 0.06, 0.015], n=4, sq=0, box=0) + limb("glow", [h + A((-0.04, -0.42, z - 0.02)), h + A((-0.26, -0.50, z)), h + A((-0.42, -0.72, z + 0.12))], [0.05, 0.05, 0.015], n=4, sq=0, box=0))
    for s, sl in ((1, "mask"), (-1, "mask2")):
        for i in range(4):
            a = s * (14 + 26 * i)
            p = h + A((sn(a) * 0.62, cs(a) * 0.72, 0.12))
            m.add("Head", plate(sl, [(-0.15, 0), (0.15, 0), (0.10, 0.95 - 0.12 * i), (0, 1.2 - 0.12 * i), (-0.10, 0.95 - 0.12 * i)], p, (cs(a), -sn(a), 0), (sn(a), cs(a), 0.12), 0.03, 0.03, edge="trim", box=0.4), gear=True)
    hold(m, X.sword(2.5, 0.11, guard="trim"), 58)
    p = m.F["grip"]
    m.add("ArmR", band("trim", p + A((0, 0, -0.05)), 0.22, 0.22, 0.16, 0.03, n=8, sq=0, R=rotm("x", 58), box=0), gear=True)
    return m


@design("masque_of_the_court")
def _(k):
    m, h = masque(k, 2.6, 1.25, folds=13, trim=(248, 210, 116), hair=(244, 236, 220), feather=(214, 60, 96), cloth=(140, 36, 70), cloth2=(196, 74, 108))
    face(m, h, [(x * 1.02, y * 1.06) for x, y in OVAL], crown_=0.2)
    z = -0.36
    m.add("Head", both_(lambda s: slit("dark", h + A((s * 0.28, 0.14, z)), 0.38, 0.16, s * 10, 0.05) + slit("glow", h + A((s * 0.28, 0.15, z - 0.03)), 0.18, 0.06, s * 10, 0.02) + limb("trim", [h + A((s * 0.06, 0.02, z - 0.03)), h + A((s * 0.34, 0.36, z)), h + A((s * 0.66, 0.20, z + 0.12)), h + A((s * 0.86, 0.52, z + 0.15))], [0.03, 0.045, 0.045, 0.015], n=4, sq=0, box=0)) + slit("paint", h + A((0, -0.44, z)), 0.24, 0.13, 0, -0.03) + spike("mask", h + A((0, 0.02, z)), h + A((0, -0.16, z - 0.18)), 0.09, n=4, box=0))
    # a court wig, a fan of plumes, a crown over it all
    for s in (1, -1):
        for i in range(3):
            m.add("Head", limb("hair", [h + A((s * 0.72, 0.42 - 0.42 * i, 0.10)), h + A((s * 0.98, 0.30 - 0.42 * i, 0.12))], [0.22, 0.20], n=8, sq=0, box=0.4))
        m.add("Head", blob("hair", h + A((s * 0.32, 0.92, 0.20)), (0.46, 0.38, 0.42), seg=(5, 8), box=0.5))
    m.add("Head", blob("hair", h + A((0, 1.22, 0.22)), (0.45, 0.42, 0.42), seg=(5, 8), box=0.5))
    for i in range(7):
        a = -54 + 18 * i
        m.add("Head", tuft("feather" if i % 2 else "mask", h + A((sn(a) * 0.32, 1.25, 0.35)), (sn(a), cs(a), 0.15), 1.55, 0.40, 0.08, up=(0, 0, 1), thick=0.25), gear=True)
    m.add("Head", band("trim", h + A((0, 1.32, 0.18)), 0.46, 0.44, 0.18, 0.05, n=9, sq=0, box=0.2), gear=True)
    for i in range(9):
        a = -100 + 25 * i
        m.add("Torso", plate("trim", [(-0.16, 0), (0.16, 0), (0.24, 0.42), (0, 0.72), (-0.24, 0.42)], A((sn(a) * 0.45, 2.82, 0.15 + cs(a) * 0.30)), (cs(a), 0, -sn(a)), (sn(a) * 0.6, 1, cs(a) * 0.6), 0.03, 0.03, box=0.2), gear=True)
    o = A((0, 2.1, 0.2))
    for i in range(4):  # (four lesser faces wait on it)
        J = "Whirl%d" % (i + 1)
        m.joint(J, "Torso", o)
        a = 45 + 90 * i
        c = o + A((sn(a) * 1.85, 0.15 * (-1) ** i, -cs(a) * 1.85))
        u, v = A((cs(a), 0, sn(a))), UP
        sl = ("mask", "cloth2", "dark", "trim")[i]
        q = c + A((sn(a), 0, -cs(a))) * 0.10
        m.add(J, plate(sl, [(x * 0.42, y * 0.42) for x, y in OVAL], c, u, v, 0.05, 0.05, crown=0.06, edge="trim", back=True, box=0.7))
        for s in (1, -1):
            m.add(J, blob("dark" if i != 2 else "glow", q + u * s * 0.11 + UP * 0.06, (0.05, 0.035, 0.05), seg=(3, 5), box=0))
    return m


# ── rimemoths ────────────────────────────────────────────────────────────────
FORE = [(0, 0.16), (0.45, 0.62), (1.35, 1.05), (2.15, 1.10), (2.30, 0.80), (1.75, 0.05), (0.95, -0.35), (0, -0.20)]
HIND = [(0, 0.10), (0.85, 0.05), (1.45, -0.35), (1.35, -0.95), (0.80, -1.20), (0.25, -0.75), (0, -0.30)]


def moth(k, fore=FORE, hind=HIND, ks=1.0, kh=1.0, fur=1.0, ant=1.0, tilt=12, marks=True, **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(wing=K.mix(c, (255, 255, 255), 0.25), wing2=a, spot=K.mul(a, 0.62), fur=K.mix(c, (255, 255, 255), 0.5), dark=(36, 40, 64), glow=K.hexc(k["eye"]), ice=(206, 236, 255), trim=(224, 210, 160), eye=K.hexc(k["eye"])), **slots))
    b = A((0, 1.35, -0.2))
    m.joint("Body", None, b)
    m.add("Body", blob("fur", b, (0.44, 0.44, 0.55), seg=(5, 9), box=1.0) + ruff("fur", b + A((0, 0.04, -0.28)), 0.30, 0.32, (0, 0, -1), 10, 0.42 * fur, 0.28, 0.75, seed=2) + ruff("fur", b + A((0, 0.02, 0.10)), 0.36, 0.36, (0, 0, 1), 9, 0.40 * fur, 0.28, 0.7, seed=5))
    for s in (1, -1):
        for i in range(3):
            p = b + A((s * 0.22, -0.32, -0.25 + 0.25 * i))
            m.add("Body", limb("dark", [p, p + A((s * 0.22, -0.18, -0.10 + 0.12 * i)), p + A((s * 0.12, -0.55, -0.12 + 0.18 * i))], [0.05, 0.045, 0.015], n=4, sq=0, box=0.1))
    hd = b + A((0, 0.10, -0.62))
    m.joint("Head", "Body", hd)
    h = hd + A((0, 0.05, -0.16))
    m.add("Head", blob("fur", h, (0.30, 0.29, 0.28), seg=(5, 8), box=0.8) + both_(lambda s: blob("eye", h + A((s * 0.20, 0.04, -0.17)), (0.14, 0.17, 0.13), seg=(4, 7), box=0.4)) + tuft("fur", h + A((0, 0.18, -0.1)), (0, 1, -0.3), 0.3, 0.2, 0.2))
    m.F.update(headc=h, headr=0.3, crown=h + A((0, 0.28, 0)), body=b)
    p = h + A((0.12, 0.22, -0.10))
    m.jpair("Ant", "Head", p)
    q = [p, p + A((0.28, 0.45, -0.20)) * ant, p + A((0.62, 0.72, -0.42)) * ant]
    g = limb("dark", q, [0.035, 0.028, 0.012], n=4, sq=0, box=0.3)
    for i in range(5):
        u = 0.3 + 0.35 * i
        c0 = lerp(q[int(u)], q[int(u) + 1], u % 1) if u < 2 else q[2]
        for s in (1, -1):
            g = g + tuft("wing2", c0, (s * 0.8, 0.35, -s * 0.5), 0.26 * ant * (1 - 0.13 * i), 0.09, 0, thick=0.25)
    m.pair("Ant", g)
    t = b + A((0, -0.05, 0.45))
    m.joint("Tail", "Body", t)
    m.joint("Tail2", "Tail", t + A((0, -0.18, 0.75)))
    for i in range(3):
        m.add("Tail", blob("fur" if i % 2 == 0 else "wing2", t + A((0, -0.06 * i, 0.10 + 0.26 * i)), (0.32 - 0.03 * i, 0.31 - 0.03 * i, 0.21), seg=(4, 8), box=0.5))
    m.add("Tail2", limb("wing2", [t + A((0, -0.18, 0.68)), t + A((0, -0.30, 1.10)), t + A((0, -0.30, 1.40))], [0.23, 0.16, 0.04], n=7, box=0.6))
    w = b + A((0.32, 0.18, -0.05))
    m.jpair("Wing", "Body", w)
    R = rotm("z", tilt)
    U, V = R @ A((1, 0, 0)), A((0, 0, -1))
    g = plate("wing2", [(x * kh, y * kh) for x, y in hind], w + A((0, -0.05, 0.22)), U, V, 0.018, 0.0, box=0.9)
    g = g + plate("wing", [(x * ks, y * ks) for x, y in fore], w, U, V, 0.018, 0.0, box=1.2)
    up_ = np.cross(U, V)
    up_ = up_ if up_[1] > 0 else -up_
    if marks:
        for (x, y, r), out, k_ in (((1.45, 0.62, 0.24), fore, ks), ((0.85, -0.55, 0.22), hind, kh)):
            c1 = w + (A((0, -0.05, 0.22)) if out is hind else 0) + U * x * k_ + V * y * k_
            for z, sl, q_ in ((0.028, "spot", 1.0), (0.040, "glow", 0.5)):
                for sg in (1, -1):
                    g = g + plate(sl, [(math.cos(j * math.pi / 3) * r * q_ * k_, math.sin(j * math.pi / 3) * r * q_ * k_) for j in range(6)], c1 + up_ * z * sg, U, V, 0.006, 0, box=0)
        g = g + limb("wing2", [w + U * x * ks + V * y * ks + up_ * 0.02 for x, y in fore[0:5]], [0.05, 0.045, 0.04, 0.03, 0.01], n=4, sq=0, box=0)
    m.pair("Wing", g)
    m.F.update(w=w, U=U, V=V, N=up_, fore=fore, hind=hind, ks=ks, kh=kh)
    return m


@design("flake_moth")
def _(k):
    # wings cut like a snowflake
    f = [(0, 0.12), (0.55, 0.28), (0.75, 0.75), (1.0, 0.42), (1.45, 0.95), (1.50, 0.45), (2.15, 0.55), (1.6, 0.10), (1.95, -0.30), (1.25, -0.15), (0.95, -0.55), (0.75, -0.12), (0, -0.15)]
    d = [(0, 0.05), (0.65, -0.05), (0.95, -0.45), (0.65, -0.55), (0.75, -1.0), (0.35, -0.65), (0, -0.25)]
    return moth(k, f, d, marks=False, fur=0.7)


@design("frost_duster")
def _(k):
    m = moth(k, ks=0.92, kh=1.0, fur=1.9, tilt=26, ant=1.35)
    m.add("Tail2", blob("fur", m.joints["Tail2"]["at"] + A((0, -0.15, 0.45)), (0.52, 0.48, 0.52), seg=(5, 9), jag=0.12, box=0.8))
    for i in range(8):  # (a dust bag that sifts rime)
        m.add("Tail2", gem("ice", m.joints["Tail2"]["at"] + A((sn(45 * i) * 0.42, -0.72 - 0.22 * (i % 3), 0.45 + cs(45 * i) * 0.4)), 0.07, 0.16, n=4, box=0))
    return m


@design("glow_moth")
def _(k):
    f = [(0, 0.2), (0.6, 0.95), (1.25, 1.25), (1.75, 1.0), (1.85, 0.35), (1.35, -0.25), (0, -0.2)]
    m = moth(k, f, HIND, kh=0.85, ant=0.8, tilt=20)
    t = m.joints["Tail2"]["at"]
    m.add("Tail2", blob("glow", t + A((0, -0.28, 0.62)), (0.42, 0.50, 0.42), seg=(6, 9), box=1.0) + ring("dark", t + A((0, 0.05, 0.55)), 0.26, 0.06, n=8, box=0))
    for i in range(4):
        m.add("Tail2", limb("dark", [t + A((sn(90 * i) * 0.26, 0.05, 0.55 + cs(90 * i) * 0.26)), t + A((sn(90 * i) * 0.44, -0.30, 0.62 + cs(90 * i) * 0.44)), t + A((0, -0.82, 0.62))], 0.03, n=4, sq=0, box=0))
    return m


@design("veil_moth")
def _(k):
    d = [(0, 0.10), (0.75, 0.0), (1.05, -0.45), (0.80, -0.85), (0.75, -1.9), (0.95, -2.9), (0.55, -2.4), (0.45, -1.1), (0, -0.35)]
    m = moth(k, FORE, d, ks=0.95, ant=1.1)  # (hindwings that trail like a luna moth's)
    for i in range(3):
        m.add("Tail2", tuft("wing2", m.joints["Tail2"]["at"] + A((0, -0.2, 0.45)), (0.3 * (i - 1), -0.12, 1), 1.8, 0.24, 0.2, thick=0.2))
    return m


@design("blizzard_moth")
def _(k):
    f = [(0, 0.2), (0.7, 0.55), (1.5, 1.35), (2.75, 1.65), (2.15, 1.0), (2.55, 0.65), (1.85, 0.4), (2.05, -0.05), (1.3, -0.1), (0.8, -0.35), (0, -0.2)]
    d = [(0, 0.1), (1.0, -0.1), (1.85, -0.35), (1.25, -0.6), (1.45, -1.15), (0.85, -0.9), (0.55, -1.45), (0.25, -0.7), (0, -0.3)]
    m = moth(k, f, d, marks=False, fur=1.2)
    w, U, V = m.F["w"], m.F["U"], m.F["V"]
    for x, y, L in ((0.8, 0.55, 0.7), (1.4, 1.1, 0.95), (2.1, 1.35, 0.8), (1.0, -0.2, 0.6), (1.6, 0.0, 0.7)):  # (hung with ice)
        p = w + U * x + V * y
        m.pair("Wing", spike("ice", p, p + A((0.02, -L, 0.05)), 0.10, n=5, box=0.4))
    for i in range(5):
        m.add("Body", spike("ice", m.F["body"] + A((0.12 * (-1) ** i, 0.32, -0.25 + 0.15 * i)), m.F["body"] + A((0.2 * (-1) ** i, 0.95 - 0.06 * i, -0.05 + 0.22 * i)), 0.10, n=5, box=0.3))
    return m


@design("rime_empress")
def _(k):
    f = [(0, 0.2), (0.5, 0.85), (1.35, 1.45), (2.35, 1.75), (2.6, 1.35), (2.2, 0.65), (1.6, 0.05), (0.9, -0.3), (0, -0.2)]
    d = [(0, 0.1), (0.9, 0.05), (1.7, -0.35), (1.85, -1.0), (1.35, -1.65), (1.0, -1.25), (0.7, -1.85), (0.25, -0.9), (0, -0.3)]
    m = moth(k, f, d, fur=1.3, ant=1.25, trim=(244, 220, 150), cloth=(196, 176, 246))
    c = m.F["crown"]
    for i in range(7):
        a = -60 + 20 * i
        m.add("Head", gem("trim" if i % 2 else "glow", c + A((sn(a) * 0.30, 0.10 + 0.16 * cs(a), 0.02)), 0.08, 0.62 - 0.07 * abs(i - 3), n=4, R=rotm("z", -a * 0.6), box=0.2), gear=True)
    m.add("Head", band("trim", c + A((0, -0.05, 0.02)), 0.27, 0.26, 0.09, 0.03, n=9, sq=0, box=0), gear=True)
    t = m.joints["Tail2"]["at"]
    m.joint("Tail3", "Tail2", t + A((0, -0.18, 0.7)))
    m.add("Tail2", cloth("cloth", [t + A((x, 0.10 - 0.25 * abs(x), 0.05)) for x in (-0.42, 0, 0.42)], 1.4, 0.55, 0.2, out=(0, 0.35, 1), rows=2, trim="trim", trim_h=0.08), gear=True)
    for i in range(5):
        a = -50 + 25 * i
        m.add("Tail3", tuft("cloth" if i % 2 else "wing", t + A((0.12 * (i - 2), -0.55, 0.65)), (sn(a) * 0.8, -0.45, 1), 1.7 - 0.15 * abs(i - 2), 0.42, 0.25, thick=0.15), gear=True)
    return m


@design("aurora_moth")
def _(k):
    f = [(0, 0.2), (0.5, 0.75), (1.2, 1.15), (2.1, 1.5), (3.0, 1.95), (2.95, 1.3), (2.35, 0.55), (1.6, 0.0), (0.9, -0.3), (0, -0.2)]
    m = moth(k, f, HIND, kh=1.15, fur=1.0, au1=(120, 255, 200), au2=(130, 170, 255), au3=(230, 150, 255))
    w, U, V = m.F["w"], m.F["U"], m.F["V"]
    m.clear.update(au1=0.25, au2=0.25, au3=0.25)
    # ribbons of the northern lights pour off the back of each wing
    for i, (x, L, sl) in enumerate(((0.7, 2.3, "au1"), (1.25, 2.9, "au2"), (1.8, 3.1, "au3"), (2.35, 2.6, "au1"), (2.8, 1.8, "au2"))):
        y0 = 0.9 - 0.1 * i
        p = w + U * x + V * (0.1 + 0.25 * i)
        P = [p, p + A((0.05, 0.25, L * 0.35)), p + A((-0.08, -0.10, L * 0.7)), p + A((0.02, 0.20, L))]
        m.pair("Wing", limb(sl, P, [(0.03, 0.30), (0.03, 0.36), (0.03, 0.26), (0.015, 0.05)], n=4, sq=0, ref=(1, 0, 0), mid=1, box=0.5))
    for i in range(4):
        m.add("Tail2", tuft(("au1", "au2", "au3", "au1")[i], m.joints["Tail2"]["at"] + A((0, -0.2, 0.5)), (0.35 * (i - 1.5), 0, 1), 1.6, 0.3, 0.1, thick=0.15))
    return m


# ── orreries ─────────────────────────────────────────────────────────────────
def orrery(k, r=0.42, y=2.1, **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(brass=c, brass2=K.mul(c, 0.66), wood=a, trim=K.mix(c, (255, 244, 200), 0.45), dark=(34, 28, 30), glow=K.hexc(k["eye"]), metal=(150, 150, 160), ice=(150, 200, 240), stone=(170, 120, 90), leaf=(110, 170, 130), rune=(236, 226, 200)), **slots))
    o = A((0, y, 0))
    m.joint("Torso", None, o)
    m.F.update(headc=o, headr=r, chest=o)
    return m, o


def core(m, o, r, eye_=True):
    m.add("Torso", blob("brass", o, r, seg=(6, 10), k=2.1) + band("brass2", o, r * 1.03, r * 1.03, r * 0.22, 0.03, n=12, sq=0, box=0))
    if eye_:
        z = -r * 0.80
        m.add("Torso", lathe("brass2", [(0, r * 0.62), (r * 0.30, r * 0.55), (r * 0.36, r * 0.42)], n=9, R=rotm("x", -90), at=o + A((0, 0, z)), box=0.3) + blob("glow", o + A((0, 0, z - r * 0.18)), (r * 0.40, r * 0.40, r * 0.22), seg=(5, 9), box=0.3) + blob("dark", o + A((0, 0, z - r * 0.36)), (r * 0.14, r * 0.14, r * 0.08), seg=(3, 6), box=0))


def tumble(m, i, o, r, t=0.055, axis=(0, 1, 0), slot="brass", studs=4):
    J = "Tumble%d" % i
    m.joint(J, "Torso", o)
    m.add(J, ring(slot, o, r, t, n=20, w=t * 2.0, axis=axis, box=0.7, m=4))
    R = basis(unit(A(axis)))
    for q in range(studs):
        a = 360 / studs * q
        m.add(J, blob("trim", o + R @ A((sn(a) * r, 0, cs(a) * r)), t * 1.5, seg=(3, 6), box=0.1))
    return J, R


def pendulum(m, o, L=1.0, w=0.24):
    m.joint("Sway1", "Torso", o)
    m.add("Sway1", limb("brass2", [o, o - A((0, L, 0))], 0.035, n=5, box=0.2) + lathe("brass", [(-0.08, w * 0.6), (-0.05, w), (0.05, w), (0.08, w * 0.6)], n=10, R=rotm("x", 90), at=o - A((0, L + w * 0.8, 0)), box=0.4))


def cog(slot, c, r, n=8, t=0.06, axis=(0, 0, 1)):
    R = basis(unit(A(axis)))
    pts = []
    for i in range(n * 2):
        for d in (-0.35, 0.35):
            a = 2 * math.pi * (i + d) / (n * 2)
            q = r * (1.0 if i % 2 else 0.78)
            pts.append((math.cos(a) * q, math.sin(a) * q))
    return plate(slot, pts, c, R @ A((1, 0, 0)), R @ A((0, 0, 1)), t, 0.0, box=0.5)


@design("tick_gyro")
def _(k):
    m, o = orrery(k)
    core(m, o, 0.34)
    tumble(m, 1, o, 0.78, 0.055, (0.3, 1, 0.2))
    m.add("Torso", limb("brass2", [o + A((0, 0.3, 0)), o + A((0, 1.15, 0))], 0.05, n=6) + cog("brass", o + A((0, 0.75, 0)), 0.34, 7, 0.05, (0, 1, 0)) + spike("trim", o - A((0, 0.3, 0)), o - A((0, 1.25, 0)), 0.14, n=6) + ring("trim", o + A((0, 1.26, 0)), 0.12, 0.035, n=8, axis=(0, 0, 1), box=0))
    pendulum(m, o - A((0, 0.42, 0)), 0.5, 0.15)
    return m


@design("brass_beacon")
def _(k):
    m, o = orrery(k, ice=(255, 236, 170))
    # a lighthouse lens: ribbed glass between two caps, a brass hood, a lance of light
    m.add("Torso", lathe("brass", [(-0.62, 0.20), (-0.55, 0.52), (-0.42, 0.55), (-0.38, 0.40)], n=10, at=o) + lathe("ice", [(-0.40, 0.36), (-0.15, 0.44), (0.15, 0.44), (0.40, 0.36)], n=10, at=o, box=0.7) + lathe("brass", [(0.38, 0.42), (0.44, 0.60), (0.75, 0.34), (1.05, 0.06)], n=10, at=o) + lathe("trim", [(-0.75, 0.26), (0.10, 0.52), (0.14, 0.46)], n=9, R=rotm("x", -90), at=o + A((0, 0, -0.30)), box=0.5) + blob("glow", o + A((0, 0, -0.42)), (0.36, 0.36, 0.14), seg=(4, 9), box=0.4) + blob("dark", o + A((0, 0, -0.55)), (0.09, 0.14, 0.03), seg=(3, 6), box=0))
    for i in range(5):
        a = 72 * i + 36
        m.add("Torso", limb("brass2", [o + A((sn(a) * 0.46, -0.40, -cs(a) * 0.46)), o + A((sn(a) * 0.46, 0.42, -cs(a) * 0.46))], 0.035, n=4, box=0))
    tumble(m, 1, o, 1.05, 0.05, (1, 0.15, 0))
    pendulum(m, o - A((0, 0.55, 0)), 0.75, 0.2)
    return m


def hammers(m, o, x=1.35, w=0.62):
    s0 = o + A((x, 0.25, 0))
    m.jpair("Arm", "Torso", s0)
    e = s0 + A((0.12, -1.15, -0.25))
    m.pair("Arm", blob("brass2", s0, 0.18, seg=(4, 7), box=0.4) + limb("brass", [s0, e], [0.09, 0.075], n=6) + cog("trim", s0 + A((0.16, 0, 0)), 0.24, 7, 0.04, (1, 0, 0)) + block("metal", e, (w * 0.72, w * 0.72, w * 1.35), 0.10) + band("brass", e + A((0, 0, -w * 0.45)), w * 0.42, w * 0.42, 0.10, 0.03, n=8, sq=0.8, R=rotm("x", 90), box=0) + band("brass", e + A((0, 0, w * 0.45)), w * 0.42, w * 0.42, 0.10, 0.03, n=8, sq=0.8, R=rotm("x", 90), box=0))


@design("gimbal_guard")
def _(k):
    m, o = orrery(k)
    core(m, o, 0.50)
    tumble(m, 1, o, 0.85, 0.075, (0, 0, 1))
    tumble(m, 2, o, 1.10, 0.075, (1, 0, 0.2))
    hammers(m, o, 1.35)
    m.add("Torso", limb("brass2", [o + A((-1.3, 0.25, 0)), o + A((1.3, 0.25, 0))], 0.07, n=6, box=0.3) + plate("brass", [(-0.42, -0.1), (0.42, -0.1), (0.55, 0.35), (0, 0.75), (-0.55, 0.35)], o + A((0, 0.42, -0.25)), (1, 0, 0), (0, 1, 0.35), 0.06, 0.06, edge="trim", box=0.6))
    pendulum(m, o - A((0, 0.55, 0)), 0.9, 0.24)
    return m


@design("astrolabe")
def _(k):
    m, o = orrery(k, enamel=(48, 66, 124), glow=(176, 206, 255))
    # a flat instrument the size of a door: plate, star net, two hands, a throne on top
    m.add("Torso", lathe("brass", [(-0.10, 1.02), (-0.06, 1.12), (0.06, 1.12), (0.10, 1.02)], n=20, R=rotm("x", 90), at=o) + lathe("enamel", [(0.09, 0.92), (0.13, 0.90)], n=18, R=rotm("x", -90), at=o, box=0) + lathe("enamel", [(0.09, 0.92), (0.13, 0.90)], n=18, R=rotm("x", 90), at=o, box=0) + ring("trim", o + A((0, 0.26, -0.15)), 0.55, 0.03, n=16, axis=(0, 0, 1), box=0) + blob("glow", o + A((0, 0, -0.17)), (0.20, 0.20, 0.10), seg=(4, 8), box=0.3) + blob("dark", o + A((0, 0, -0.26)), (0.06, 0.12, 0.03), seg=(3, 6), box=0))
    for i in range(12):
        a = 30 * i
        m.add("Torso", spike("trim", o + A((sn(a) * 0.88, cs(a) * 0.88, -0.14)), o + A((sn(a) * 0.70, cs(a) * 0.70, -0.14)), 0.035, n=4, box=0) + gem("glow", o + A((sn(a * 2.2 + 9) * (0.3 + 0.05 * (i % 9)), cs(a * 2.2 + 9) * (0.3 + 0.05 * (i % 9)), -0.15)), 0.05, 0.08, n=4, box=0))
    m.add("Torso", plate("brass", [(-0.42, 0), (0.42, 0), (0.30, 0.30), (0.12, 0.38), (0, 0.62), (-0.12, 0.38), (-0.30, 0.30)], o + A((0, 1.05, 0)), (1, 0, 0), (0, 1, 0), 0.08, 0.04, edge="trim", box=0.5) + ring("trim", o + A((0, 1.80, 0)), 0.18, 0.045, n=9, axis=(0, 0, 1), box=0))
    J = "Whirl1"
    m.joint("Tumble1", "Torso", o)
    m.joint("Tumble2", "Torso", o)
    m.add("Tumble1", ring("brass", o, 1.42, 0.05, n=20, w=0.12, axis=(0, 1, 0), box=0.4, m=4) + blob("trim", o + A((1.42, 0, 0)), 0.13, seg=(4, 7), box=0.2))
    m.add("Tumble2", ring("brass2", o, 1.62, 0.045, n=20, w=0.10, axis=(1, 0.6, 0), box=0.4, m=4))
    pendulum(m, o - A((0, 1.0, 0)), 0.45, 0.2)
    return m


def planet(p, r, slot, ring_=False):
    g = blob(slot, p, r, seg=(5, 9), k=2.05, box=0.7) + blob("trim", p + A((r * 0.35, r * 0.5, -r * 0.5)), r * 0.42, seg=(3, 6), box=0)
    if ring_:
        g = g + ring("trim", p, r * 1.6, r * 0.10, n=14, w=r * 0.4, axis=(0.35, 1, 0.1), box=0, m=4)
    return g


@design("planet_wheel")
def _(k):
    m, o = orrery(k, sea=(80, 150, 200), rust=(200, 96, 66), sand=(232, 196, 130))
    core(m, o, 0.40)
    J, R = tumble(m, 1, o, 1.30, 0.075, (0, 0, 1), studs=0)
    for i in range(8):
        a = 45 * i
        m.add(J, limb("brass2", [o + A((sn(a) * 0.40, cs(a) * 0.40, 0)), o + A((sn(a) * 1.62, cs(a) * 1.62, 0))], 0.05, n=5, box=0.2) + blob("wood", o + A((sn(a) * 1.68, cs(a) * 1.68, 0)), (0.10, 0.10, 0.10), seg=(4, 6), box=0.1))
    for i, (r, sl, rg) in enumerate(((0.26, "sea", False), (0.32, "rust", True), (0.20, "sand", False), (0.24, "leaf", True))):
        q = o + A((0, 0.15 * (-1) ** i, 0))
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", q)
        a = 90 * i
        p = q + A((sn(a) * 1.9, 0, cs(a) * 1.9))
        m.add(J, planet(p, r, sl, rg) + limb("brass2", [q, p], 0.022, n=3, box=0))
    pendulum(m, o - A((0, 0.45, 0)), 0.9, 0.22)
    return m


@design("eclipse_engine")
def _(k):
    m, o = orrery(k, y=2.45, sun=(255, 150, 70), moon=(38, 32, 44))
    # a black moon parked in front of a sun, in an iron furnace of rings
    m.add("Torso", blob("sun", o + A((0, 0, 0.10)), 0.78, seg=(6, 11), k=2.05, box=0.9) + blob("moon", o + A((0.06, 0.02, -0.32)), 0.68, seg=(6, 11), k=2.05, box=0.9) + blob("glow", o + A((0.06, 0.02, -1.00)), (0.22, 0.07, 0.05), seg=(4, 8), box=0.2))
    for i in range(12):
        a = 30 * i + 8
        m.add("Torso", tuft("sun" if i % 2 else "glow", o + A((sn(a) * 0.74, cs(a) * 0.74, 0.08)), (sn(a + 14), cs(a + 14), 0), 0.62 if i % 2 else 0.40, 0.20, 0.1, up=(0, 0, 1), thick=0.4))
    tumble(m, 1, o, 1.35, 0.11, (0, 0.15, 1), "brass2", 8)
    tumble(m, 2, o, 1.62, 0.09, (1, 0.2, 0), "metal", 6)
    J, R = tumble(m, 3, o, 1.88, 0.09, (0.2, 1, 0), "brass", 0)
    for i in range(12):
        a = 30 * i
        d = R @ A((sn(a), 0, cs(a)))
        m.add(J, spike("metal", o + d * 1.9, o + d * 2.25, 0.10, n=4, box=0.1))
    hammers(m, o, 2.0, 0.95)
    pendulum(m, o - A((0, 0.8, 0)), 0.7, 0.3)
    return m


@design("grand_orrery")
def _(k):
    m, o = orrery(k, y=2.55, sea=(80, 150, 200), rust=(200, 96, 66), sand=(236, 200, 130), violet=(150, 110, 200), enamel=(48, 60, 120))
    # a sun in a cathedral of rings, spires above and below, six worlds
    m.add("Torso", blob("glow", o, 0.55, seg=(6, 11), k=2.05, box=0.9) + ring("brass", o, 0.62, 0.05, n=14, axis=(0, 1, 0), w=0.14, box=0, m=4) + both_(lambda s: slit("dark", o + A((s * 0.2, 0.08, -0.54)), 0.24, 0.09, s * 12, 0.03)))
    for i in range(12):
        a = 30 * i
        m.add("Torso", spike("trim", o + A((sn(a) * 0.58, cs(a) * 0.58, 0.05)), o + A((sn(a) * (1.05 if i % 2 else 0.85), cs(a) * (1.05 if i % 2 else 0.85), 0.05)), 0.08, n=4, box=0))
    for s in (1, -1):
        m.add("Torso", lathe("brass", [(0, 0.10), (0.4, 0.14), (0.5, 0.36), (0.62, 0.36), (0.75, 0.16), (1.05, 0.22), (1.15, 0.14), (2.05 if s > 0 else 1.5, 0.02)], n=9, R=None if s > 0 else rotm("x", 180), at=o + A((0, s * 0.55, 0))) + (ring("trim", o + A((0, 2.05, 0)), 0.42, 0.04, n=12, axis=(0, 1, 0), box=0) if s > 0 else G()))
    tumble(m, 1, o, 1.05, 0.06, (0.4, 1, 0), "trim", 0)
    tumble(m, 2, o, 1.42, 0.075, (0, 0.3, 1), "brass", 8)
    J, R = tumble(m, 3, o, 1.78, 0.08, (1, 0.2, 0.2), "brass2", 0)
    for i in range(24):
        a = 15 * i
        d = R @ A((sn(a), 0, cs(a)))
        m.add(J, limb("trim", [o + d * 1.80, o + d * (1.98 if i % 3 == 0 else 1.90)], 0.022, n=3, box=0))
    tumble(m, 4, o, 2.15, 0.09, (-0.4, 1, 0.1), "brass", 12)
    for i, (r, sl, rg, d) in enumerate(((0.22, "sand", False, 1.25), (0.28, "sea", False, 1.6), (0.24, "rust", False, 1.95), (0.42, "stone", True, 2.45), (0.34, "violet", True, 2.7), (0.26, "ice", False, 2.95))):
        q = o + A((0, 0.15 * (-1) ** i, 0))
        J = "Orb%d" % (i + 1)
        m.joint(J, "Torso", q)
        a = 137 * i
        m.add(J, planet(q + A((sn(a) * d, 0, cs(a) * d)), r, sl, rg))
    pendulum(m, o - A((0, 1.4, 0)), 0.6, 0.3)
    return m

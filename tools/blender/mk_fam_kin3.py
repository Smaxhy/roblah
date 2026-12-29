"""the strange folk, three: gourdlings, driftjellies, totems, woolhorns, foldwings, glimmersnails"""
import math
import random
from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_bodies as B
import mk_gear as X
import mk_heads as H
from mk_fam_folk1 import hold
from mk_fam_kin2 import both_, fan, sn, cs
from mk_kinds import design, new


# ── gourdlings: a pumpkin on a post ──────────────────────────────────────────
def pumpkin(slot, c, r, h, n=8, tone=1.0):
    g = blob(slot, c, (r * 0.82, h * 0.88, r * 0.82), seg=(4, n), box=0.7, tone=tone * 0.9)
    for i in range(n):
        a = 360 / n * (i + 0.5)
        g = g + blob(slot, c + A((sn(a) * r * 0.55, 0, -cs(a) * r * 0.55)), (r * 0.47, h, r * 0.47), seg=(5, 6), k=2.3, box=0.25, tone=tone * (1.0 if i % 2 else 1.07))
    return g


def gourd(k, r=0.95, h=0.78, body=1.0, arms=True, mouth=1.0, eyek=1.0, tilt=18, **slots):
    c = K.hexc(k["c"])
    m = new(k, **dict(dict(skin=c, straw=(222, 190, 112), straw2=(180, 146, 78), wood=K.hexc(k["a"]), stem=(96, 120, 62), leaf=(110, 150, 70), dark=(48, 26, 18), glow=K.hexc(k["eye"]), cloth=(140, 72, 50), cloth2=(196, 150, 90), rope=(196, 166, 110), metal=(170, 174, 184), trim=(230, 188, 90), flame=(255, 160, 50), flame2=(255, 226, 130), bone=(236, 226, 200)), **slots))
    m.joint("Body", None, A((0, 1.5, 0)))
    m.add("Body", limb("wood", [(0, 0.02, 0), (0.03, 1.1, 0), (0, 2.6, 0)], [0.17, 0.12, 0.13], n=6, mid=1) + rock("wood", (0, 0.12, 0), (0.34, 0.15, 0.34), 3, box=0.4))
    for i in range(5):
        a = 72 * i
        m.add("Body", limb("wood", [(sn(a) * 0.1, 0.30, cs(a) * 0.1), (sn(a) * 0.36, 0.12, cs(a) * 0.36), (sn(a) * 0.62, 0.02, cs(a) * 0.62)], [0.09, 0.075, 0.02], n=4, sq=0, box=0.1))
    t = A((0, 2.25, 0))
    m.joint("Torso", "Body", t)
    m.add("Torso", limb("cloth", [t + A((0, 0.80, 0)), t + A((0, 0.45, 0)), t + A((0, -0.25, 0))], [(0.28 * body, 0.24 * body), (0.52 * body, 0.36 * body), (0.40 * body, 0.32 * body)], n=8, sq=0.2, mid=1) + band("rope", t + A((0, -0.05, 0)), 0.46 * body, 0.36 * body, 0.10, 0.04, n=8, sq=0.2, box=0))
    for i in range(10):
        a = 36 * i
        m.add("Torso", tuft("straw" if i % 2 else "straw2", t + A((sn(a) * 0.30 * body, -0.15, -cs(a) * 0.24 * body)), (sn(a) * 0.35, -1, -cs(a) * 0.35), 0.72 + 0.12 * (i % 3), 0.28, 0, up=(sn(a), 0, -cs(a)), thick=0.2))
        if i % 2:
            m.add("Torso", tuft("straw", t + A((sn(a) * 0.18, 0.80, -cs(a) * 0.15)), (sn(a), 0.1, -cs(a)), 0.45, 0.24, 0.2, thick=0.2))
    hd = t + A((0, 0.85, 0))
    m.joint("Head", "Torso", hd)
    c = hd + A((0, h * 0.95, -0.05))
    m.add("Head", pumpkin("skin", c, r, h) + limb("stem", [c + A((0, h * 0.75, 0)), c + A((0.05, h * 1.15, 0.05)), c + A((0.22, h * 1.42, 0.12))], [0.17, 0.10, 0.08], n=6, mid=1, box=0.4))
    z = -r * 0.98
    for s in (1, -1):
        e = c + A((s * r * 0.36, h * 0.22, z * 0.97))
        q = r * 0.27 * eyek
        for sl, kk, dz in (("dark", 1.25, 0.0), ("glow", 0.95, -0.03)):
            m.add("Head", hull(sl, [e + rotm("z", s * tilt) @ (A((x, y, 0)) * q * kk) + A((0, 0, dz + zz)) for x, y in ((-0.9 * s, -0.55), (0.9 * s, -0.55), (0.1 * s, 0.75)) for zz in (0.12, -0.02)], box=0.15))
    # the mouth: an upper row in the head, the lip on the jaw
    mw = r * 0.62 * mouth
    m.add("Head", limb("glow", [c + A((sn(a) * mw / 0.8, -h * 0.30 - 0.10 * cs(a * 1.1) * mouth, -cs(a) * r * 0.97)) for a in (-48, -25, 0, 25, 48)], [(0.05, 0.05), (0.15 * mouth, 0.07), (0.18 * mouth, 0.07), (0.15 * mouth, 0.07), (0.05, 0.05)], n=5, sq=0, ref=(0, 1, 0), box=0.1))
    m.add("Head", teeth("skin", [c + A((sn(a) * mw / 0.8, -h * 0.18, -cs(a) * r * 1.03)) for a in (-35, 0, 35)], (0, -1, 0), 0.20 * mouth, 0.15, 4, alt=0))
    j = c + A((0, -h * 0.35, -r * 0.3))
    m.joint("Jaw", "Head", j)
    m.add("Jaw", limb("skin", [c + A((sn(a) * r * 0.80, -h * 0.62 * (0.7 + 0.3 * mouth), -cs(a) * r * 0.80)) for a in (-62, -30, 0, 30, 62)], [(0.17, 0.16)] * 5, n=6, sq=0.1, tone=0.95, box=0.4) + teeth("skin", [c + A((sn(a) * mw / 0.8, -h * 0.52 * (0.7 + 0.3 * mouth), -cs(a) * r * 0.99)) for a in (-30, 0, 30)], (0, 1, 0), 0.16 * mouth, 0.14, 3, alt=0))
    m.F.update(headc=c, headr=r, headh=h, crown=c + A((0, h, 0)), chest=t + A((0, 0.4, 0)), neck=hd, t=t)
    if arms:
        s0 = t + A((0.42 * body, 0.62, 0))
        m.jpair("Arm", "Torso", s0)
        e, w = s0 + A((0.62, -0.25, 0.05)), s0 + A((0.85, -1.00, -0.45))
        m.pair("Arm", limb("cloth", [s0 - A((0.1, 0, 0)), lerp(s0, e, 0.75)], [0.18 * body, 0.23 * body], n=7, box=0.6))
        m.jpair("Fore", "Arm*", e)
        m.pair("Fore", limb("wood", [lerp(s0, e, 0.6), e, w], [0.09, 0.085, 0.07], n=5, sq=0, box=0.5) + tuft("straw", lerp(s0, e, 0.7), unit(e - s0), 0.42, 0.28, 0.2, thick=0.6))
        for i in range(3):
            d = A((0.22 * (i - 1), -0.32, -0.12 - 0.1 * (i == 1)))
            m.pair("Fore", limb("wood", [w, w + d * 0.6, w + d + A((0, -0.05, 0.08))], [0.05, 0.04, 0.012], n=4, sq=0, box=0.1))
        m.F.update(sh=s0, el=e, wr=w, hand=w + A((0, -0.14, -0.05)), grip=w + A((0, -0.14, -0.05)), armJ="Fore", handJ="Fore", armw=0.35)
    return m


@design("gourd_sprout")
def _(k):
    m = gourd(k, 0.78, 0.70, arms=True, mouth=0.8, eyek=1.25)
    c = m.F["crown"]
    for a, L in ((-55, 0.95), (45, 1.1), (150, 0.8)):
        d = A((sn(a), 0.55, -cs(a)))
        m.add("Head", tuft("leaf", c + d * 0.05, d, L, 0.55, 0.45, thick=0.12), gear=True)
    return m


@design("straw_guard")
def _(k):
    m = gourd(k, 0.85, 0.72)
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    m.add("Head", lathe("straw", [(h * 0.42, r * 1.95), (h * 0.52, r * 1.90), (h * 0.78, r * 0.92), (h * 1.55, r * 0.42), (h * 1.85, r * 0.10)], n=11, at=c) + band("cloth", c + A((0, h * 0.92, 0)), r * 0.86, r * 0.86, 0.16, 0.03, n=11, sq=0, box=0), gear=True)
    for i in range(11):
        a = 360 / 11 * i
        m.add("Head", tuft("straw2", c + A((sn(a) * r * 1.75, h * 0.48, -cs(a) * r * 1.75)), (sn(a), -0.25, -cs(a)), 0.36, 0.2, 0.1, thick=0.2), gear=True)
    P = [(0, 0.55, 0), (0, 0.95, -0.12), (0, 1.35, -0.50), (0, 1.35, -0.95), (0, 1.05, -1.28)]
    hold(m, limb("wood", [(0, -0.45, 0), (0, 0.62, 0)], 0.065, n=6, box=0.4) + limb("metal", P, [(0.05, 0.10), (0.05, 0.15), (0.05, 0.16), (0.04, 0.11), (0.015, 0.02)], n=4, sq=0, ref=(1, 0, 0), box=0.8), 40)
    return m


@design("vine_gourd")
def _(k):
    m = gourd(k, 0.72, 1.12, mouth=0.75, skin2=(200, 220, 120), leaf=(70, 128, 62), cloth=(84, 104, 62))
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    # a long green gourd; vines wind round post, trunk and arms, tendrils curl above
    P = [A((sn(a * 58) * (0.30 + 0.28 * (a > 5) - 0.05 * (a > 9)), 0.25 + 0.27 * a, -cs(a * 58) * (0.28 + 0.16 * (a > 5)))) for a in range(11)]
    m.add("Body", limb("stem", P, [0.075] * 10 + [0.05], n=5, sq=0, box=0.1))
    for i in range(6):
        p = P[1 + i * 1]
        m.add("Body", tuft("leaf", p, unit(p * A((1, 0, 1)) + A((0, 0.12, 0))), 0.52, 0.34, 0.3, thick=0.12), gear=True)
    for s, L in ((1, 1.0), (-1, 1.25), (0.3, 0.8)):
        q = m.F["crown"]
        m.add("Head", limb("stem", [q, q + A((s * 0.42, 0.55 * L, 0.1)), q + A((s * 0.95, 0.75 * L, 0)), q + A((s * 1.15, 0.38 * L, -0.12)), q + A((s * 0.90, 0.22 * L, -0.12))], [0.07, 0.06, 0.05, 0.035, 0.015], n=5, sq=0, mid=1, box=0.2) + tuft("leaf", q + A((s * 0.42, 0.55 * L, 0.1)), (s * 0.4, 1, 0.3), 0.55, 0.36, 0.2, thick=0.12), gear=True)
    for i in range(4):
        m.add("Torso", tuft("leaf", m.F["neck"] + A((sn(90 * i + 45) * 0.32, -0.12, -cs(90 * i + 45) * 0.28)), (sn(90 * i + 45), -0.25, -cs(90 * i + 45)), 0.75, 0.42, 0.25, thick=0.12), gear=True)
    return m


@design("lantern_gourd")
def _(k):
    m = gourd(k, 1.05, 0.82, body=0.8, mouth=1.25, eyek=1.2, metal=(96, 90, 98))
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    # its lid is off and it burns: iron straps, a ring to hang from, a smaller lantern in hand
    m.add("Head", X.fire(c + A((0, h * 0.75, 0)), 1.35, 0.52, 5), gear=True)
    for s in (1, -1):
        m.add("Head", limb("metal", [c + A((s * r * 1.03, -0.1, 0)), c + A((s * r * 0.95, h * 0.9, 0)), c + A((s * r * 0.45, h * 2.05, 0)), c + A((0, h * 2.35, 0))], [0.06, 0.06, 0.055, 0.05], n=5, sq=0, mid=1, box=0.2), gear=True)
    m.add("Head", ring("metal", c + A((0, h * 2.55, 0)), 0.17, 0.05, n=8, axis=(0, 0, 1), box=0) + band("metal", c + A((0, -h * 0.15, 0)), r * 1.0, r * 1.0, 0.01, 0.0, n=8, sq=0, box=0), gear=True)
    w = m.F["hand"]
    m.add("ForeR", limb("metal", [w, w - A((0, 0.30, 0))], 0.025, n=4, box=0) + pumpkin("skin", w - A((0, 0.62, 0)), 0.30, 0.26, 6) + both_(lambda s: gem("glow", w + A((s * 0.10, -0.60, -0.29)), 0.07, 0.12, n=3, box=0)), gear=True)
    return m


@design("field_reaper")
def _(k):
    m = gourd(k, 0.82, 0.78, body=1.35, tilt=30, cloth=(116, 88, 58), sackc=(168, 136, 92))
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    t = m.F["t"]
    # a sack for a hood, ears of wheat out of the collar, a scythe longer than it is tall
    m.add("Head", limb("sackc", [c + A((0, h * 1.75, 0.55)), c + A((0, h * 1.25, 0.30)), c + A((0, h * 0.35, 0.28)), c + A((0, -h * 0.75, 0.22))], [(0.12, 0.12), (r * 0.70, r * 0.62), (r * 1.10, r * 0.88), (r * 0.98, r * 0.80)], n=9, sq=0.1, mid=1) + band("rope", c + A((0, -h * 0.72, 0.16)), r * 1.0, r * 0.88, 0.12, 0.05, n=9, sq=0, box=0), gear=True)
    for i in range(7):
        a = 100 + 26 * i
        p = t + A((sn(a) * 0.45, 0.72, -cs(a) * 0.35))
        d = A((sn(a) * 0.75, 0.9, -cs(a) * 0.55))
        m.add("Torso", limb("straw2", [p, p + d * 1.0], 0.03, n=3, box=0) + tuft("straw", p + d * 0.9, d, 0.6, 0.18, 0.05, thick=0.8), gear=True)
    for i in range(6):
        a = 60 * i + 20
        m.add("Torso", tuft("cloth", t + A((sn(a) * 0.48, 0.1, -cs(a) * 0.36)), (sn(a) * 0.3, -1, -cs(a) * 0.3), 1.35, 0.55, 0, up=(sn(a), 0, -cs(a)), thick=0.12), gear=True)
    g = limb("wood", [(0, -1.75, 0.15), (0, 0.2, 0), (0, 2.35, 0.12)], 0.075, n=6, mid=1) + limb("metal", [(0, 2.25, 0.15), (0, 2.55, -0.55), (0, 2.45, -1.35), (0, 1.95, -2.05)], [(0.05, 0.16), (0.05, 0.24), (0.04, 0.19), (0.012, 0.02)], n=4, sq=0, ref=(1, 0, 0), mid=1, box=0.8) + limb("wood", [(0, 0.95, 0), (0, 1.0, -0.42)], 0.05, n=5, box=0) + band("rope", (0, 2.2, 0.1), 0.10, 0.10, 0.3, 0.03, n=6, sq=0, box=0)
    hold(m, g, 12)
    return m


@design("patch_king")
def _(k):
    m = gourd(k, 1.10, 0.86, body=1.15, mouth=1.15, cloth=(124, 48, 80), cloth2=(176, 78, 112), trim=(244, 200, 96), leaf=(104, 140, 66))
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    t = m.F["t"]
    for i in range(8):  # (a crown woven of vine and gold, a leaf ruff, a robe with a hem)
        a = 45 * i
        m.add("Head", spike("trim", c + A((sn(a) * r * 0.62, h * 0.82, -cs(a) * r * 0.62)), c + A((sn(a) * r * 0.86, h * (1.75 if i % 2 else 1.45), -cs(a) * r * 0.86)), 0.13, n=4, box=0.25), gear=True)
        m.add("Torso", tuft("leaf", m.F["neck"] + A((sn(a) * 0.32, 0.0, -cs(a) * 0.26)), (sn(a), -0.12, -cs(a)), 0.95, 0.55, 0.3, thick=0.12), gear=True)
    m.add("Head", band("trim", c + A((0, h * 0.86, 0)), r * 0.72, r * 0.72, 0.18, 0.06, n=10, sq=0, box=0.3), gear=True)
    m.joint("Cape", "Torso", t + A((0, 0.75, 0.3)))
    m.add("Cape", cloth("cloth", [t + A((x, 0.72, 0.30 + 0.08 * (1 - abs(x)))) for x in (-0.75, -0.3, 0.3, 0.75)], 2.75, 0.75, 0.25, out=(0, 0, 1), rows=3, trim="trim", trim_h=0.16), gear=True)
    hold(m, X.staff(2.3, "orb", 1.0, haft="wood", glow="flame") + tuft("leaf", (0, 1.0, 0), (1, 0.4, 0), 0.5, 0.3, 0.2, thick=0.12), 14)
    w = m.F["hand"] * A((-1, 1, 1))
    m.add("ForeL", pumpkin("skin", w - A((0, 0.28, 0.05)), 0.34, 0.28, 6) + X.fire(w - A((0, 0.10, 0.05)), 0.5, 0.18, 2), gear=True)
    return m


@design("great_gourd")
def _(k):
    m = gourd(k, 1.65, 1.10, body=1.5, mouth=1.25, eyek=0.95, skin3=(150, 176, 84), skin4=(236, 206, 130))
    c, r, h = m.F["headc"], m.F["headr"], m.F["headh"]
    # the whole patch came up with it: roots for feet, gourds growing down its back
    for i in range(7):
        a = 360 / 7 * i + 14
        P = [A((sn(a) * 0.1, 1.25, cs(a) * 0.1)), A((sn(a) * 0.62, 0.85, cs(a) * 0.62)), A((sn(a) * 1.05, 0.22, cs(a) * 1.05)), A((sn(a + 12) * 1.65, 0.05, cs(a + 12) * 1.65))]
        m.add("Body", limb("wood", P, [0.22, 0.20, 0.15, 0.03], n=5, sq=0, mid=1, box=0.4))
    for x, y, z, q, sl in ((0.95, 0.72, 0.65, 0.55, "skin3"), (-0.85, 0.95, 0.55, 0.62, "skin4"), (0.15, 1.10, 0.75, 0.50, "skin"), (-1.35, 0.10, 0.65, 0.45, "skin3"), (1.40, 0.0, 0.5, 0.42, "skin4")):
        p = c + A((x, y, z))
        m.add("Head", pumpkin(sl, p, q, q * 0.8, 6) + limb("stem", [p + A((0, q * 0.7, 0)), p + A((0.05, q * 1.2, 0.03))], [0.08, 0.05], n=5, box=0), gear=True)
    for s in (1, -1):
        m.add("Head", limb("stem", [c + A((s * 0.2, h * 1.05, 0)), c + A((s * 1.0, h * 1.2, -0.3)), c + A((s * 1.62, h * 0.55, -0.45)), c + A((s * 1.75, -h * 0.35, -0.35))], [0.10, 0.09, 0.07, 0.02], n=5, sq=0, mid=1, box=0.2), gear=True)
        for i in range(2):
            p = c + A((s * (1.0 + 0.55 * i), h * (1.2 - 0.6 * i), -0.32 - 0.1 * i))
            m.add("Head", tuft("leaf", p, (s, 0.5, -0.5), 0.75, 0.5, 0.35, thick=0.12), gear=True)
    f = m.F["hand"]
    m.pair("Fore", rock("wood", f + A((0, -0.18, 0)), (0.38, 0.36, 0.40), 4, box=0.5) + both_(lambda s: limb("wood", [f + A((s * 0.2, -0.35, -0.15)), f + A((s * 0.30, -0.80, -0.25))], [0.11, 0.02], n=4, sq=0, box=0.1)))
    return m


# ── driftjellies ─────────────────────────────────────────────────────────────
def jelly(k, tents=6, rx=1.0, hy=0.95, tlen=1.0, tw=1.0, bell=None, frill=1.0, clear=0.30, arms=1.0, **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(bell=c, inner=K.mix(a, (255, 255, 255), 0.25), tent=K.mix(c, a, 0.5), frill=a, glow=K.hexc(k["eye"]), dot=K.mix(a, (255, 255, 255), 0.55), dark=(52, 40, 84), trim=(240, 206, 120), bone=(240, 236, 246), stone=(120, 116, 130)), **slots))
    m.clear["bell"] = clear
    o = A((0, 3.45, 0))
    m.joint("Body", None, o)
    prof = bell or [(-0.42, 1.02), (-0.30, 1.10), (0.10, 1.04), (0.55, 0.74), (0.85, 0.36), (0.95, 0.06)]
    m.add("Body", lathe("bell", [(y * hy, r * rx) for y, r in prof], n=12, at=o))
    m.add("Body", blob("inner", o + A((0, 0.22 * hy, 0)), (0.46 * rx, 0.40 * hy, 0.46 * rx), seg=(5, 9), box=0.6) + lathe("dark", [(-0.40 * hy, 0.95 * rx), (-0.30 * hy, 0.90 * rx)], n=12, at=o, box=0))
    for i in range(6):
        t = 60 * i
        m.add("Body", limb("dot", [o + A((sn(t) * 1.06 * rx, -0.15 * hy, -cs(t) * 1.06 * rx)), o + A((sn(t) * 0.80 * rx, 0.52 * hy, -cs(t) * 0.80 * rx)), o + A((sn(t) * 0.35 * rx, 0.88 * hy, -cs(t) * 0.35 * rx))], [0.03, 0.045, 0.015], n=4, sq=0, box=0))
    for s in (1, -1):  # (it does have a face: two dim eyes under the rim)
        m.add("Body", blob("eye", o + A((s * 0.32 * rx, -0.05 * hy, -1.03 * rx)), (0.13, 0.17, 0.08), seg=(4, 7), box=0.3))
    for i in range(6):
        t = 60 * i
        p = o + A((sn(t) * 1.04 * rx, -0.40 * hy, -cs(t) * 1.04 * rx))
        J = "Pulse%d" % (i + 1)
        m.joint(J, "Body", p)
        u, v = A((cs(t), 0, sn(t))), A((sn(t) * 0.35, -1, -cs(t) * 0.35))
        L = 0.42 * frill
        m.add(J, plate("frill", [(-0.54 * rx, 0.05), (0.54 * rx, 0.05), (0.46 * rx, L * 0.75), (0.25 * rx, L * 0.55), (0.05 * rx, L), (-0.2 * rx, L * 0.55), (-0.42 * rx, L * 0.85)], p, u, v, 0.03, 0.03, box=0.5))
    at = o + A((0.20 * rx, -0.42 * hy, 0))
    m.jpair("Arm", "Body", at)
    for i in range(4):
        q = at + A((0.03 * i, -0.42 * i * arms, 0.05 * (-1) ** i))
        m.pair("Arm", blob("inner", q, (0.19 - 0.025 * i, 0.28 * arms, 0.17 - 0.02 * i), seg=(4, 6), jag=0.15, seed=i, box=0.3))
    for i in range(tents):
        t = 360 / tents * i + 180 / tents
        p = o + A((sn(t) * 0.78 * rx, -0.40 * hy, -cs(t) * 0.78 * rx))
        q = p + A((sn(t) * 0.12, -1.35 * tlen, -cs(t) * 0.12))
        J = "Tent%d" % (i + 1)
        m.joint(J, "Body", p)
        m.add(J, limb("tent", [p, lerp(p, q, 0.5) + A((sn(t) * 0.10, 0, -cs(t) * 0.10)), q], [0.085 * tw, 0.07 * tw, 0.055 * tw], n=5, sq=0, box=0.4))
        m.joint(J + "b", J, q)
        e = q + A((sn(t) * 0.05, -1.15 * tlen, -cs(t) * 0.05))
        m.add(J + "b", limb("tent", [q, lerp(q, e, 0.5) - A((sn(t) * 0.08, 0, -cs(t) * 0.08)), e], [0.055 * tw, 0.045 * tw, 0.01], n=4, sq=0, box=0.4))
    m.F.update(o=o, rx=rx, hy=hy, headc=o, headr=rx, tents=tents, crown=o + A((0, 0.95 * hy, 0)))
    m.F["dome"] = lambda t, u: o + A((sn(t) * rx * (1.08 - 0.75 * u * u), hy * (-0.2 + 1.1 * u), -cs(t) * rx * (1.08 - 0.75 * u * u)))
    return m


@design("dropjelly")
def _(k):
    m = jelly(k, 4, 0.72, 1.25, 0.85, bell=[(-0.42, 0.95), (-0.25, 1.05), (0.15, 0.90), (0.55, 0.52), (0.85, 0.22), (1.12, 0.03)], frill=0.8, arms=0.7)
    for i in range(7):
        m.add("Body", blob("dot", m.F["dome"](52 * i, 0.10 + 0.3 * (i % 2)) , 0.09, seg=(3, 6), box=0))
    return m


@design("stinging_bell")
def _(k):
    m = jelly(k, 6, 0.95, 0.85, 1.25, 1.1)
    for i in range(6):  # (barbs down every arm, a collar of needles)
        p, q = m.joints["Tent%d" % (i + 1)]["at"], m.joints["Tent%db" % (i + 1)]["at"]
        t = 60 * i + 30
        for u in (0.3, 0.7):
            for s in (1, -1):
                c = lerp(p, q, u)
                m.add("Tent%d" % (i + 1), spike("bone", c, c + A((cs(t) * 0.26 * s, -0.10, sn(t) * 0.26 * s)), 0.05, n=4, box=0))
        e = q - A((0, 1.15 * 1.25, 0))
        m.add("Tent%db" % (i + 1), spike("bone", e + A((0, 0.1, 0)), e - A((0, 0.42, 0)), 0.09, n=4, box=0.2))
    for i in range(9):
        c = m.F["dome"](40 * i, 0.35)
        m.add("Body", spike("bone", c, c + unit(c - m.F["o"]) * 0.42, 0.07, n=4, box=0))
    return m


@design("glowbell")
def _(k):
    m = jelly(k, 6, 0.9, 1.05, 0.9, frill=1.5)
    c = m.F["crown"] + A((0, 0.42, 0))
    m.joint("Whirl1", "Body", c)
    m.add("Whirl1", ring("glow", c, 0.72, 0.055, n=16, box=0.4), gear=True)
    for i in range(6):
        m.add("Whirl1", gem("glow", c + A((sn(60 * i) * 0.72, 0, cs(60 * i) * 0.72)), 0.10, 0.28, n=4, box=0), gear=True)
    m.add("Body", blob("glow", m.F["o"] + A((0, 0.22, 0)), 0.30, seg=(5, 7), box=0.4))
    return m


@design("sparkbell")
def _(k):
    m = jelly(k, 5, 0.95, 0.75, 1.0, bell=[(-0.42, 1.12), (-0.30, 1.18), (0.05, 0.92), (0.30, 0.86), (0.65, 0.62), (0.80, 0.16)])
    o = m.F["o"]
    for i in range(5):  # (rods on the bell, forks of light between them and down the arms)
        t = 72 * i
        a = m.F["dome"](t, 0.45)
        b = a + A((sn(t) * 0.42, 0.72, -cs(t) * 0.42))
        m.add("Body", limb("dark", [a, b], 0.045, n=4, box=0) + blob("glow", b, 0.13, seg=(4, 6), box=0.2))
        t2 = t + 72
        a2 = m.F["dome"](t2, 0.45) + A((sn(t2) * 0.42, 0.72, -cs(t2) * 0.42))
        m.add("Body", limb("glow", [b, lerp(b, a2, 0.35) + A((0, 0.18, 0)), lerp(b, a2, 0.55) - A((0, 0.12, 0)), a2], [0.03, 0.03, 0.03, 0.015], n=3, sq=0, box=0))
        J = "Tent%db" % (i + 1)
        q = m.joints[J]["at"]
        m.add(J, limb("glow", [q, q + A((0.12, -0.35, 0.05)), q + A((-0.10, -0.55, -0.05)), q + A((0.05, -1.05, 0))], [0.05, 0.045, 0.04, 0.01], n=4, sq=0, box=0))
    return m


@design("crown_jelly")
def _(k):
    m = jelly(k, 8, 1.05, 0.8, 1.05, 1.25, frill=1.4, trim=(255, 214, 120))
    for i in range(9):
        t = 40 * i
        a = m.F["dome"](t, 0.72)
        m.add("Body", limb("bell" if i % 2 else "frill", [a - A((0, 0.12, 0)), a + A((sn(t) * 0.22, 0.42, -cs(t) * 0.22)), a + A((sn(t) * 0.12, 0.95, -cs(t) * 0.12))], [0.16, 0.14, 0.02], n=5, mid=1, box=0.3) + blob("trim", a + A((sn(t) * 0.12, 1.0, -cs(t) * 0.12)), 0.09, seg=(4, 6), box=0.1))
    m.add("Body", band("trim", m.F["o"] + A((0, 0.48, 0)), 0.88, 0.88, 0.14, 0.04, n=12, sq=0, box=0))
    return m


@design("brood_bell")
def _(k):
    m = jelly(k, 6, 1.10, 1.05, 0.85, 1.2, clear=0.42, frill=1.1)
    rng = random.Random(6)
    for i in range(9):  # (young inside the bell, and small ones hung round the rim)
        p = m.F["o"] + A((rng.uniform(-0.5, 0.5), rng.uniform(-0.05, 0.5), rng.uniform(-0.5, 0.5)))
        m.add("Body", blob("dot" if i % 2 else "glow", p, 0.16, seg=(4, 6), box=0))
    for i in range(6):
        t = 60 * i + 30
        p = m.F["o"] + A((sn(t) * 1.38, -0.62 - 0.25 * (i % 2), -cs(t) * 1.38))
        J = "Pulse%d" % (i + 1)
        g = lathe("frill", [(-0.16, 0.24), (0.0, 0.26), (0.16, 0.17), (0.24, 0.03)], n=7, at=p, box=0.3) + limb("tent", [p + A((0, 0.2, 0)), m.F["o"] + A((sn(t) * 0.98, -0.38, -cs(t) * 0.98))], 0.025, n=3, box=0)
        for q in range(3):
            g = g + limb("tent", [p + A((sn(120 * q) * 0.12, -0.14, cs(120 * q) * 0.12)), p + A((sn(120 * q) * 0.14, -0.62, cs(120 * q) * 0.14))], [0.03, 0.008], n=3, box=0)
        m.add(J, g)
    return m


@design("storm_bell")
def _(k):
    m = jelly(k, 10, 1.2, 0.8, 1.2, 1.1, frill=1.5, sail=(150, 176, 255), cloud=(90, 96, 140))
    m.clear["sail"] = 0.2
    # a man-of-war: a crested sail on top with lightning in it
    o = m.F["o"]
    P = [(-1.05, 0.45), (-0.85, 1.05), (-0.45, 1.75), (0.05, 2.15), (0.45, 2.05), (0.85, 1.45), (1.10, 0.55)]
    m.add("Body", plate("sail", [(x, y) for x, y in P] + [(0.6, 0.5), (0, 0.72), (-0.6, 0.55)], o, (0, 0, 1), (0, 1, 0), 0.07, 0.07, edge="frill", box=1.0))
    for i in range(6):
        x, y = P[i][0] * 0.85, P[i][1] * 0.92
        m.add("Body", limb("frill", [o + A((0, 0.55, P[i][0] * 0.45)), o + A((0, y, x))], [0.06, 0.02], n=4, sq=0, box=0))
    for s in (1, -1):
        m.add("Body", limb("glow", [o + A((s * 0.09, 1.85, 0.05)), o + A((s * 0.10, 1.35, 0.28)), o + A((s * 0.10, 1.25, -0.10)), o + A((s * 0.12, 0.65, 0.12))], [0.045, 0.05, 0.045, 0.012], n=4, sq=0, box=0))
    for i in range(10):
        if i % 2:
            J = "Tent%db" % (i + 1)
            m.add(J, blob("glow", m.joints[J]["at"], 0.12, seg=(4, 6), box=0.2))
    return m


# ── totems: carved faces on one another ──────────────────────────────────────
def tface(m, J, y, h, w, kind, slot="wood", paint="paint", seed=1):
    """one carved head of a totem, from y up, h tall"""
    c = A((0, y + h / 2, 0))
    d = w * 0.94
    z = -d / 2
    g = block(slot, c, (w, h * 0.94, d), 0.12, top=0.94 if kind != "frog" else 1.0, box=1.6) + band("trim2", A((0, y + 0.05, 0)), w * 0.50, d * 0.50, 0.10, 0.04, n=8, sq=0.75, box=0)
    E = lambda dx, dy, r, sl=0: both_(lambda s: blob("white", c + A((s * dx, dy, z - 0.02)), (r * 1.25, r * 1.1, 0.08), seg=(4, 8), box=0.15) + blob("eye", c + A((s * dx, dy, z - 0.09)), (r * 0.65, r * 0.65, 0.05), seg=(4, 7), box=0.15) + block("dark", c + A((s * dx, dy + r * 1.1, z - 0.06)), (r * 2.9, r * 0.5, 0.16), 0.02, euler(z=s * sl), box=0.2))  # noqa: E731
    if kind == "bear":
        g = g + E(w * 0.24, h * 0.12, 0.11, 14) + block(slot, c + A((0, -h * 0.16, z - 0.14)), (w * 0.52, h * 0.38, 0.36), 0.08, tone=1.12, box=0.4) + blob("dark", c + A((0, -h * 0.02, z - 0.34)), (0.13, 0.09, 0.07), seg=(4, 6), box=0.1) + teeth("white", [c + A((-w * 0.2, -h * 0.26, z - 0.33)), c + A((w * 0.2, -h * 0.26, z - 0.33))], (0, -1, 0), 0.15, 0.10, 4, alt=0)
        g = g + both_(lambda s: blob(slot, c + A((s * w * 0.46, h * 0.44, 0)), (0.17, 0.17, 0.11), seg=(4, 7), box=0.3))
    elif kind == "frog":
        g = g + both_(lambda s: blob(slot, c + A((s * w * 0.32, h * 0.44, z + 0.10)), 0.21, seg=(5, 7), box=0.3) + blob("eye", c + A((s * w * 0.32, h * 0.46, z - 0.08)), (0.11, 0.12, 0.07), seg=(4, 6), box=0.2)) + block("dark", c + A((0, -h * 0.10, z - 0.02)), (w * 0.92, h * 0.16, 0.10), 0.02, box=0) + block(paint, c + A((0, -h * 0.30, z - 0.05)), (w * 0.90, h * 0.20, 0.16), 0.04, box=0.2)
    elif kind == "bird":
        g = g + E(w * 0.27, h * 0.14, 0.12, -8) + horn("beak", [c + A((0, 0.02, z + 0.02)), c + A((0, 0.05, z - 0.42)), c + A((0, -h * 0.32, z - 0.72))], 0.20, 0.03, n=6, mid=1) + both_(lambda s: plate(paint, [(0, 0), (0.12, 0.5), (0.42, 0.55), (0.30, 0.05)], c + A((s * w * 0.40, h * 0.18, 0.05)), (s, 0, 0), (0, 1, 0), 0.04, 0.03, box=0.2))
    elif kind == "wolf":
        g = g + E(w * 0.23, h * 0.14, 0.10, 20) + limb(slot, [c + A((0, -0.03, z + 0.05)), c + A((0, -0.12, z - 0.30)), c + A((0, -0.16, z - 0.58))], [(0.24, 0.20), (0.17, 0.14), (0.09, 0.08)], n=6, sq=0.4, tone=1.1, box=0.3) + blob("dark", c + A((0, -0.12, z - 0.62)), 0.08, seg=(3, 6), box=0) + both_(lambda s: spike(slot, c + A((s * w * 0.34, h * 0.38, 0)), c + A((s * w * 0.46, h * 0.88, 0.02)), 0.15, n=4, flat=0.6, box=0.2)) + teeth("white", [c + A((-0.15, -0.26, z - 0.36)), c + A((0.15, -0.26, z - 0.36))], (0, -1, 0), 0.12, 0.08, 3, alt=0)
    elif kind == "man":
        g = g + E(w * 0.24, h * 0.14, 0.12, 10) + block(slot, c + A((0, 0.0, z - 0.10)), (0.17, h * 0.42, 0.22), 0.05, top=0.6, tone=1.12, box=0.2) + block("dark", c + A((0, -h * 0.30, z - 0.02)), (w * 0.55, h * 0.20, 0.10), 0.02, box=0) + teeth("white", [c + A((-w * 0.22, -h * 0.22, z - 0.06)), c + A((w * 0.22, -h * 0.22, z - 0.06))], (0, -1, 0), 0.09, 0.09, 6, alt=0) + both_(lambda s: slab(paint, c + A((s * w * 0.36, -h * 0.02, z - 0.03)), 0.06, h * 0.36))
    elif kind == "beetle":
        g = g + E(w * 0.30, 0.0, 0.10, -14) + both_(lambda s: horn("beak", [c + A((s * w * 0.28, -h * 0.22, z)), c + A((s * w * 0.48, -h * 0.26, z - 0.38)), c + A((s * w * 0.10, -h * 0.28, z - 0.62))], 0.12, 0.02, n=5, mid=1)) + block(paint, c + A((0, h * 0.34, z - 0.02)), (w * 0.7, h * 0.12, 0.10), 0.02, box=0)
    m.add(J, g)
    return c


def slab(slot, c, w, h):
    return block(slot, c, (w, h, 0.05), 0.01, box=0)


def totem(k, faces=("bear", "man"), w=1.25, h=1.12, ws=None, slots_=None, arms="plank", **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(wood=c, wood2=K.mul(c, 0.72), wood3=K.mix(c, (240, 200, 140), 0.25), paint=a, trim2=K.mul(a, 0.72), trim=(230, 184, 90), white=(240, 232, 212), dark=(44, 30, 28), beak=(236, 176, 70), eye=K.hexc(k["eye"]), glow=K.hexc(k["eye"]), feather=(236, 230, 214), feather2=a, metal=(128, 126, 134), leather=(168, 128, 88), rope=(210, 184, 130), red=(196, 70, 56), stone=(128, 124, 120), leaf=(96, 140, 80)), **slots))
    m.joint("Body", None, A((0, 0.45, 0)))
    m.add("Body", block("wood2", (0, 0.24, 0), (w * 1.28, 0.46, w * 1.24), 0.10, box=1.0) + band("rope", (0, 0.50, 0), w * 0.55, w * 0.55, 0.14, 0.06, n=8, sq=0.7, box=0))
    for s in (1, -1):
        for z in (1, -1):
            m.add("Body", block("wood", (s * w * 0.48, 0.14, z * w * 0.46), (0.34, 0.28, 0.40), 0.06, box=0.3))
    n = len(faces)
    ws = ws or [1.0] * n
    y = 0.55
    names = ["Torso"] + ["Look%d" % i for i in range(1, n - 1)] + ["Head"]
    pal = slots_ or ["wood", "wood3", "wood2", "wood", "wood3", "wood2"]
    pa = "Body"
    at = []
    for i, f in enumerate(faces):
        J = names[i]
        m.joint(J, "Body" if i == 0 else "Torso", A((0, y, 0)))
        hh = h * (0.6 + 0.4 * ws[i])
        at.append(tface(m, J, y, hh, w * ws[i], f, pal[i % len(pal)], "paint" if i % 2 == 0 else "red"))
        y += hh
    s0 = A((w * 0.5 * ws[min(1, n - 1)], at[min(1, n - 1)][1] + 0.10, 0))
    m.F.update(top=A((0, y, 0)), at=at, w=w, names=names, headc=at[-1], headr=w * 0.5, crown=A((0, y, 0)), sh=s0)
    if arms:
        m.jpair("Arm", "Torso", s0)
        if arms == "plank":
            m.pair("Arm", plate("wood2", [(-0.05, -0.16), (0.75, -0.24), (1.02, 0), (0.75, 0.24), (-0.05, 0.16)], s0, (0.72, -0.70, -0.1), (0.70, 0.72, 0), 0.07, 0.05, edge="paint", box=1.0))
        elif arms == "wing":
            for i in range(5):
                d = A((1, 0.62 - 0.32 * i, 0.12))
                m.pair("Arm", plate("paint" if i % 2 else "wood3", [(-0.08, -0.16), (1.35 - 0.12 * i, -0.18), (1.6 - 0.12 * i, 0.02), (1.35 - 0.12 * i, 0.18), (-0.08, 0.16)], s0 + A((0, -0.08 * i, 0.03 * i)), unit(d), unit(A((-d[1], d[0], 0))), 0.05, 0.04, box=0.5))
    return m


@design("peg_totem")
def _(k):
    return totem(k, ("frog", "man"), 1.35, 1.05, [1.0, 0.82])


@design("guard_totem")
def _(k):
    m = totem(k, ("man", "bear", "wolf"), 1.25, 0.98)
    p = m.F["sh"] * A((-1, 1, 1))
    c = p + A((-0.45, -0.55, -0.72))
    m.add("ArmL", limb("wood2", [p, c + A((0, 0, 0.15))], 0.11, n=6, box=0.2) + X.shield("tower", 0.95, "wood3", "metal", "paint").move(*c) if False else limb("wood2", [p, c + A((0, 0, 0.15))], 0.11, n=6, box=0.2) + plate("wood3", [(-0.62, -0.95), (0, -1.25), (0.62, -0.95), (0.70, 0.55), (0, 0.85), (-0.70, 0.55)], c, (1, 0, 0), (0, 1, 0), 0.10, 0.06, edge="metal", box=1.0) + plate("paint", [(0, -0.75), (0.32, 0), (0, 0.55), (-0.32, 0)], c + A((0, 0, -0.11)), (1, 0, 0), (0, 1, 0), 0.03, 0.02, box=0) + blob("metal", c + A((0, -0.05, -0.16)), 0.16, seg=(4, 7), box=0.2), gear=True)
    q = m.F["sh"] + A((0.55, -0.85, -0.45))
    m.add("ArmR", limb("wood2", [m.F["sh"], q], 0.11, n=6, box=0.2) + X.spear(2.7, tip="leaf", down=1.0, r=0.06, size=1.1).turn(rotm("x", -20)).move(*q), gear=True)
    return m


@design("drum_totem")
def _(k):
    m = totem(k, ("frog", "man", "bird"), 1.2, 0.95, [1.1, 0.95, 0.85])
    # the belly of it is a drum; the arms are the sticks
    b = A((0, m.F["at"][0][1], -0.95))
    m.add("Torso", lathe("red", [(-0.42, 0.56), (0, 0.66), (0.42, 0.56)], n=10, R=rotm("x", -90), at=b) + lathe("leather", [(0.40, 0.56), (0.46, 0.52)], n=10, R=rotm("x", -90), at=b, box=0) + band("rope", b + A((0, 0, -0.36)), 0.60, 0.60, 0.10, 0.04, n=10, sq=0, R=rotm("x", 90), box=0), gear=True)
    for i in range(10):
        a, a2 = 36 * i, 36 * i + 18
        m.add("Torso", limb("rope", [b + A((sn(a) * 0.62, cs(a) * 0.62, -0.38)), b + A((sn(a2) * 0.62, cs(a2) * 0.62, 0.35))], 0.022, n=3, box=0), gear=True)
    p = m.F["sh"]
    e = p + A((0.42, -0.35, -1.05))
    m.pair("Arm", limb("wood2", [p, p + A((0.35, -0.15, -0.5)), e], [0.09, 0.075, 0.05], n=5, box=0.2) + blob("feather", e, 0.18, seg=(5, 7), box=0.3), gear=True)
    c = m.F["crown"]
    for i in range(7):
        a = -66 + 22 * i
        m.add("Head", tuft("feather" if i % 2 else "feather2", c + A((sn(a) * 0.35, -0.05, 0.15)), (sn(a), cs(a), 0.25), 0.95, 0.28, 0.05, up=(0, 0, 1), thick=0.2), gear=True)
    return m


@design("eye_totem")
def _(k):
    m = totem(k, ("beetle", "man", "man"), 1.15, 0.92, [1.05, 0.95, 0.9], white=(248, 240, 214))
    # one great painted eye on a disc, with lids and lashes, on top of the pole
    c = m.F["crown"] + A((0, 0.72, 0))
    g = lathe("trim", [(-0.14, 0.72), (-0.08, 0.88), (0.08, 0.88), (0.14, 0.72)], n=14, R=rotm("x", 90), at=c) + blob("white", c + A((0, 0, -0.12)), (0.72, 0.44, 0.20), seg=(5, 11), box=0.4) + blob("eye", c + A((0, 0, -0.28)), (0.30, 0.32, 0.10), seg=(5, 9), box=0.4) + blob("dark", c + A((0, 0, -0.37)), (0.10, 0.22, 0.05), seg=(4, 6), box=0)
    for i in range(9):
        a = -80 + 20 * i
        g = g + spike("paint", c + A((sn(a) * 0.86, cs(a) * 0.86, 0)), c + A((sn(a) * 1.30, cs(a) * 1.30, 0)), 0.12, n=4, flat=0.5, box=0.1)
    m.add("Head", g, gear=True)
    for s in (1, -1):
        m.add("Head", limb("wood2", [c + A((s * 0.75, -0.35, 0)), m.F["crown"] + A((s * 0.35, -0.1, 0))], 0.08, n=5, box=0), gear=True)
    return m


@design("thunder_totem")
def _(k):
    m = totem(k, ("bear", "man", "wolf", "bird"), 1.2, 0.92, [1.12, 1.0, 0.95, 1.0], arms="wing", bolt=(255, 226, 110))
    m.glow = m.glow | {"bolt"}
    c = m.F["crown"]
    Z = [(-0.28, 0), (0.18, 0), (0.05, 0.55), (0.38, 0.55), (-0.12, 1.65), (0.0, 0.85), (-0.34, 0.85)]
    m.add("Head", plate("bolt", Z, c + A((0, 0.0, 0.05)), (1, 0, 0), (0, 1, 0), 0.07, 0.05, box=0.8), gear=True)
    for s in (1, -1):
        m.add("Head", plate("bolt", [(x * 0.62, y * 0.62) for x, y in Z], c + A((s * 0.52, -0.08, 0.05)), (1, 0, 0), unit(A((s * 0.45, 1, 0))), 0.05, 0.04, box=0.3), gear=True)
    return m


@design("crusher_totem")
def _(k):
    m = totem(k, ("frog", "bear", "beetle", "man", "bear"), 1.4, 0.88, [1.15, 1.1, 1.0, 0.95, 0.9], arms=None)
    p = m.F["sh"] + A((0.1, 0.25, 0))
    m.jpair("Arm", "Torso", p)
    e = p + A((0.72, -0.15, -0.15))
    f = e + A((0.10, -1.35, -0.45))
    m.jpair("Fore", "Arm*", e)
    m.pair("Arm", limb("wood2", [p, e], [0.24, 0.22], n=7) + band("rope", lerp(p, e, 0.5), 0.26, 0.26, 0.22, 0.03, n=7, sq=0, R=rotm("z", 90), box=0))
    m.pair("Fore", limb("wood", [e, f], [0.22, 0.28], n=7) + block("stone", f + A((0, -0.35, -0.05)), (1.05, 0.95, 1.05), 0.14) + band("metal", f + A((0, -0.35, -0.05)), 0.56, 0.56, 0.20, 0.04, n=8, sq=0.8, box=0))
    for i in range(3):
        q = f + A((0.30 * (i - 1), -0.30, -0.55))
        m.pair("Fore", spike("metal", q, q + A((0, 0, -0.35)), 0.12, n=4, box=0.1))
    return m


@design("sky_totem")
def _(k):
    m = totem(k, ("frog", "bear", "man", "wolf", "beetle", "bird"), 1.3, 0.92, [1.2, 1.1, 1.0, 0.95, 0.9, 1.0], arms="wing", paint=(230, 180, 60), sun=(255, 206, 90))
    m.glow = m.glow | {"sun"}
    c = m.F["crown"] + A((0, 0.95, 0))
    m.joint("Whirl5", "Torso", c)
    m.add("Whirl5", lathe("trim", [(-0.10, 0.50), (-0.06, 0.62), (0.06, 0.62), (0.10, 0.50)], n=12, R=rotm("x", 90), at=c) + blob("sun", c, (0.44, 0.44, 0.20), seg=(5, 9), box=0.6), gear=True)
    for i in range(12):
        a = 30 * i
        m.add("Whirl5", spike("sun" if i % 2 else "trim", c + A((sn(a) * 0.60, cs(a) * 0.60, 0)), c + A((sn(a) * (1.25 if i % 2 else 0.95), cs(a) * (1.25 if i % 2 else 0.95), 0)), 0.14, n=4, flat=0.5, box=0.15), gear=True)
    for s, J in ((1, "Pulse1"), (-1, "Pulse2")):  # (the top pair of wings beats on its own)
        p = A((s * 0.6, m.F["at"][4][1] + 0.2, 0.15))
        m.joint(J, "Torso", p)
        for i in range(4):
            d = unit(A((s, 0.95 - 0.35 * i, 0.12)))
            m.add(J, plate("feather" if i % 2 else "paint", [(-0.08, -0.14), (1.65 - 0.15 * i, -0.17), (1.92 - 0.15 * i, 0.02), (1.65 - 0.15 * i, 0.17), (-0.08, 0.14)], p + A((0, -0.07 * i, 0.03 * i)), d, unit(A((-d[1], d[0], 0))), 0.04, 0.04, box=0.5), gear=True)
    return m


# ── woolhorns ────────────────────────────────────────────────────────────────
def ram(k, curl=1.0, fleece=1.0, leg=1.05, hs=0.42, body=(1.25, 1.15), L=2.1, hump=0.0, woolslot="wool", dark_=True, shag=0.0, seed=3, **slots):
    c = K.hexc(k["c"])
    m = new(k, **dict(dict(wool=c, wool2=K.mul(c, 0.84), skin=(84, 70, 62), skin2=(120, 100, 88), hoof=(46, 40, 40), horn=K.mix(K.hexc(k["a"]), (255, 236, 200), 0.25), horn2=K.hexc(k["a"]), bone=(236, 228, 204), dark=(26, 22, 24), trim=(236, 192, 96), leather=(140, 88, 56), glow=K.hexc(k["eye"]), rope=(210, 180, 130)), **slots))
    W_, Hh = body
    B.quad(m, L=L, W_=W_, H=Hh, leg=leg, legw=0.30, chest=1.0, hips=1.0, waist=0.98, neck=(0.42, 0.30), nr=0.34, paw="hoof", claws=None, pawslot="hoof", hock=0.20, stance=0.34)
    F = m.F
    rng = random.Random(seed)
    if fleece:  # (a fleece in curls: balls over the barrel, each with its own tone)
        for i in range(5):
            z = -L * 0.48 + L * 0.24 * i
            y, rx, ry = F["section"](z)
            n = 5
            for j in range(n):
                a = math.radians(-100 + 200 * j / (n - 1) + (12 if i % 2 else -8))
                r = 0.40 * fleece * rng.uniform(0.9, 1.15) * W_ / 1.25
                p = A((math.sin(a) * (rx + 0.03), y + math.cos(a) * (ry + 0.03) + (hump if i == 1 else hump * 0.4 if i == 2 else 0), z))
                m.add("Body", blob(woolslot if (i + j) % 2 else "wool2", p, (r, r * 0.92, r), seg=(4, 7), k=2.1, box=0.35 if j % 2 else 0.0, tone=rng.uniform(0.95, 1.06)))
        m.add("Body", blob(woolslot, (0, F["y"] + 0.05, F["zb"] + 0.42), (W_ * 0.48, Hh * 0.46, 0.38), seg=(5, 8), k=2.1, box=0.3))
    if shag:
        for i in range(9):
            for s in (1, -1):
                z = -L * 0.52 + L * 0.13 * i
                y, rx, ry = F["section"](z)
                m.add("Body", tuft(woolslot if i % 2 else "wool2", (s * (rx + 0.04), y - 0.05, z), (s * 0.10, -1, 0.06), shag * rng.uniform(0.85, 1.1), 0.42, 0, up=(s, 0, 0), thick=0.25))
    n = F["head"]
    r = hs
    c = n + A((0, r * 0.65, -r * 0.85))
    m.add("Head", limb(woolslot, [n + A((0, -0.1, 0.25)), c + A((0, 0, r * 0.4))], [0.42, 0.36], n=7, box=0.2) + limb("skin", [c + A((0, r * 0.1, r * 0.55)), c, c + A((0, -r * 0.42, -r * 1.15)), c + A((0, -r * 0.70, -r * 1.75))], [(r * 0.70, r * 0.72), (r * 0.80, r * 0.80), (r * 0.52, r * 0.50), (r * 0.40, r * 0.34)], n=8, sq=0.3, mid=1) + blob("dark", c + A((0, -r * 0.58, -r * 1.98)), (r * 0.26, r * 0.16, r * 0.12), seg=(3, 6), box=0) + eyes(c + A((r * 0.62, r * 0.08, -r * 0.72)), r * 0.46, r * 0.30, 4))
    m.joint("Jaw", "Head", c + A((0, -r * 0.6, -r * 0.5)))
    m.add("Jaw", limb("skin2", [c + A((0, -r * 0.75, -r * 0.4)), c + A((0, -r * 1.08, -r * 1.6))], [(r * 0.40, r * 0.18), (r * 0.26, r * 0.14)], n=6, sq=0.3, box=0.4))
    m.add("Head", blob(woolslot, c + A((0, r * 0.80, r * 0.05)), (r * 0.72, r * 0.48, r * 0.65), seg=(4, 7), k=2.1, box=0.4))
    q = H.ear("skin", "skin2", c + A((r * 0.65, r * 0.25, r * 0.25)), c + A((r * 1.75, -r * 0.05, r * 0.45)), r * 0.42)
    m.add("Head", q + q.mirror())
    F.update(headc=c, headr=r, crown=c + A((0, r * 1.1, 0)))
    if curl:
        curls(m, curl)
    t = F["tail"]
    m.joint("Tail", "Body", t)
    m.add("Tail", blob(woolslot, t + A((0, -0.02, 0.15)), (0.22, 0.24, 0.26), seg=(4, 7), k=2.1, box=0.5))
    return m


def curls(m, k=1.0, r=0.17, slot="horn", turns=1.35, out=0.55):
    """a ram's horns: a spiral out from the side of the skull"""
    c, hr = m.F["headc"], m.F["headr"]
    base = c + A((hr * 0.48, hr * 0.62, hr * 0.10))
    n = int(9 * turns)
    P, R_ = [], []
    R0 = 0.52 * k
    for i in range(n + 1):
        u = i / n
        a = math.radians(105 - 360 * turns * u)
        q = R0 * (1 - 0.48 * u)
        # (it opens backward and down, then forward by the cheek)
        P.append(base + A((0.10 + out * k * u, math.sin(a) * q - R0 * 0.85, -math.cos(a) * q * -1.0 + 0.10)))
        R_.append((r * k * (1.05 - 0.92 * u), r * k * (1.25 - 1.08 * u)))
    P[0] = base
    g = limb(slot, P, R_, n=6, sq=0.2, box=0.9)
    for i in range(1, n - 1, 2):
        g = g + band("horn2", P[i], R_[i][0] * 1.0, R_[i][1] * 1.0, 0.05, 0.02, n=6, sq=0.2, R=basis(unit(P[i + 1] - P[i - 1])), box=0)
    m.add("Head", g + g.mirror())
    m.F["curlP"] = P


@design("woollamb")
def _(k):
    m = ram(k, 0, 1.05, 0.95, 0.46, L=1.75)
    c, r = m.F["headc"], m.F["headr"]
    m.add("Head", both_(lambda s: spike("horn", c + A((s * r * 0.45, r * 0.75, 0)), c + A((s * r * 0.62, r * 1.35, 0.05)), 0.10, n=5, box=0.1)))
    return m


@design("curlhorn_ram")
def _(k):
    return ram(k, 1.15, 0.9)


@design("bellwether")
def _(k):
    m = ram(k, 0.95, 1.1, cloth=(66, 110, 160), hoof=(60, 50, 46))
    F = m.F
    n = F["head"]
    m.add("Head", band("leather", n + A((0, -0.05, -0.02)), 0.46, 0.50, 0.18, 0.06, n=9, sq=0, R=rotm("x", 40), box=0) + lathe("trim", [(-0.50, 0.34), (-0.42, 0.31), (-0.20, 0.23), (0.02, 0.20), (0.10, 0.07)], n=10, at=n + A((0, -0.42, -0.48))) + blob("dark", n + A((0, -0.95, -0.48)), 0.09, seg=(4, 6), box=0), gear=True)
    y, rx, ry = F["section"](0.1)
    # a shepherd's blanket and a crook strapped to its back
    for s in (1, -1):
        m.add("Body", cloth("cloth", [A((s * 0.15, y + ry + 0.42, z)) for z in (-0.4, 0.1, 0.6)] and [A((s * (rx + 0.32), y + 0.35, z)) for z in (-0.4, 0.1, 0.6)], 0.85, 0.05, 0.05, out=(s, 0, 0), rows=1, trim="trim", trim_h=0.14), gear=True)
    m.add("Body", block("cloth", (0, y + ry + 0.34, 0.1), (rx * 1.9, 0.14, 1.05), 0.05, box=0.3), gear=True)
    P = [(0.25, y + ry + 0.42, 1.45), (0.25, y + ry + 0.44, -0.35), (0.25, y + ry + 0.62, -0.95), (0.25, y + ry + 1.05, -0.95), (0.25, y + ry + 1.12, -0.55)]
    m.add("Body", limb("leather", P, 0.08, n=5, mid=1, box=0.2), gear=True)
    return m


@design("shag_yak")
def _(k):
    m = ram(k, 0, 0, 1.15, 0.50, body=(1.45, 1.45), L=2.35, shag=1.35, horn=(236, 226, 204), wool2=(84, 62, 46))
    F = m.F
    c, r = F["headc"], F["headr"]
    y, rx, ry = F["section"](F["zf"])
    m.add("Body", blob("wool", (0, y + ry * 0.75, F["zf"] + 0.15), (0.72, 0.62, 0.85), seg=(5, 9), box=0.6))  # (a hump, a skirt of hair, wide horns)
    for i in range(6):
        m.add("Body", tuft("wool2" if i % 2 else "wool", (0, y + ry * 1.3 - 0.05 * i, F["zf"] - 0.35 + 0.3 * i), (0.25 * (-1) ** i, 0.55, 0.9), 0.62, 0.42, 0.3))
    m.add("Head", both_(lambda s: horn("horn", [c + A((s * r * 0.55, r * 0.6, 0.05)), c + A((s * r * 1.75, r * 0.65, -0.02)), c + A((s * r * 2.35, r * 1.35, -0.18)), c + A((s * r * 2.05, r * 2.15, -0.25))], 0.17, 0.025, n=6, mid=1)))
    for i in range(5):
        m.add("Head", tuft("wool", c + A((0.13 * (i - 2), r * 0.92, -r * 0.35)), (0.12 * (i - 2), -0.75, -0.7), 0.62, 0.22, 0.1, up=(0, 0, -1)))
        m.add("Jaw", tuft("wool2", c + A((0.08 * (i - 2), -r * 0.95, -r * 0.9)), (0.08 * (i - 2), -1, 0), 0.55, 0.16, 0, up=(0, 0, -1)))
    return m


@design("thunder_ram")
def _(k):
    m = ram(k, 1.3, 0.95, 1.15, 0.42, body=(1.2, 1.15), cloud=(120, 130, 164), bolt=(180, 226, 255), horn=(210, 226, 244), horn2=(120, 160, 200))
    m.glow = m.glow | {"bolt"}
    F = m.F
    for s in (1, -1):  # (its fleece is a thundercloud; forks stand up out of it)
        for z, x, L in ((-0.6, 0.35, 0.85), (0.05, 0.55, 1.05), (0.65, 0.35, 0.8)):
            y, rx, ry = F["section"](z)
            p = A((s * x, y + ry * 0.95 + 0.15, z))
            m.add("Body", limb("bolt", [p, p + A((s * 0.22, L * 0.35, 0.10)), p + A((s * 0.02, L * 0.50, -0.05)), p + A((s * 0.30, L, 0.12))], [0.09, 0.075, 0.065, 0.012], n=4, sq=0, box=0.3))
        P = m.F["curlP"]
        m.add("Head", limb("bolt", [p * A((s, 1, 1)) + A((s * 0.17, 0, 0)) for p in P[2:8:2]], [0.03, 0.03, 0.01], n=3, sq=0, box=0))
    y, rx, ry = F["section"](0)
    for x, z in ((0.3, 0.3), (-0.35, -0.2), (0.05, 0.75)):
        m.add("Body", blob("cloud", (x, y + ry + 0.35, z), (0.42, 0.30, 0.42), seg=(4, 7), k=2.1, box=0.3))
    return m


@design("flock_mother")
def _(k):
    m = ram(k, 1.35, 1.25, 1.0, 0.44, body=(1.45, 1.35), L=2.45, cloth=(200, 66, 72), cloth2=(70, 130, 150), flower=(250, 170, 190), leaf=(120, 160, 84))
    F = m.F
    c, r = F["headc"], F["headr"]
    for i in range(9):  # (a wreath, ribbons from the horns, a lamb asleep in the fleece)
        a = 40 * i
        p = c + A((sn(a) * r * 1.0, r * 1.15, -cs(a) * r * 0.85 + 0.05))
        m.add("Head", (blob("flower", p, 0.12, seg=(4, 6), box=0.1) if i % 2 else tuft("leaf", p, (sn(a), 0.3, -cs(a)), 0.32, 0.2, 0.1, thick=0.15)), gear=True)
    P = F["curlP"]
    for s in (1, -1):
        for i, sl in ((3, "cloth"), (6, "cloth2")):
            q = P[i] * A((s, 1, 1))
            m.add("Head", band(sl, q, 0.24 - 0.015 * i, 0.27 - 0.015 * i, 0.13, 0.02, n=6, sq=0.2, R=basis(unit((P[i + 1] - P[i - 1]) * A((s, 1, 1)))), box=0) + tuft(sl, q, (s * 0.35, -1, 0.35), 1.15, 0.20, 0.1, up=(s, 0, 0), thick=0.15) + tuft(sl, q, (s * 0.15, -1, 0.6), 0.9, 0.18, 0.1, up=(s, 0, 0), thick=0.15), gear=True)
    y, rx, ry = F["section"](0.35)
    o = A((0.05, y + ry + 0.42, 0.35))
    m.add("Body", blob("wool", o + A((0, 0.10, 0)), (0.42, 0.30, 0.52), seg=(5, 7), k=2.1, box=0.5) + blob("skin", o + A((0.05, 0.22, -0.55)), (0.16, 0.15, 0.22), seg=(4, 7), box=0.2) + both_(lambda s: tuft("skin", o + A((0.05 + s * 0.12, 0.28, -0.45)), (s, -0.2, 0.2), 0.24, 0.12, 0.2)) + blob("wool2", o + A((0.05, 0.36, -0.45)), 0.13, seg=(4, 6), box=0), gear=True)
    return m


@design("glacier_ram")
def _(k):
    m = ram(k, 1.55, 0.95, 1.15, 0.42, body=(1.45, 1.35), L=2.4, ice=(150, 210, 246), ice2=(226, 244, 255), horn=(176, 222, 250), horn2=(110, 170, 226), skin=(90, 110, 140), skin2=(130, 156, 186), wool=(236, 244, 252), wool2=(200, 222, 240))
    F = m.F
    rng = random.Random(9)
    for i, (z, x, L) in enumerate(((-0.75, 0.0, 1.15), (-0.45, 0.45, 0.95), (-0.45, -0.42, 1.05), (-0.05, 0.05, 1.65), (0.25, 0.52, 1.05), (0.25, -0.50, 1.20), (0.60, 0.05, 1.35), (0.95, 0.35, 0.85), (0.95, -0.32, 0.8))):
        y, rx, ry = F["section"](z)
        p = A((x, y + ry * (1 - abs(x) * 0.4) - 0.15, z))
        d = unit(A((x * 0.65, 1, 0.28)))
        m.add("Body", gem("ice" if i % 2 else "ice2", p + d * L * 0.42, 0.24, L * 1.1, n=5, R=basis(d), low=0.3, box=0.5))
    for s in (1, -1):  # (a beard and a skirt of ice)
        for i in range(6):
            z = -1.0 + 0.4 * i
            y, rx, ry = F["section"](z)
            p = A((s * (rx + 0.15), y - 0.35, z))
            m.add("Body", spike("ice", p, p + A((s * 0.05, -0.62 - 0.15 * (i % 2), 0)), 0.13, n=5, box=0.15))
    for i in range(5):
        p = F["headc"] + A((0.09 * (i - 2), -0.42, -0.42))
        m.add("Jaw", spike("ice2", p, p + A((0.02 * (i - 2), -0.75 + 0.12 * abs(i - 2), 0.05)), 0.07, n=4, box=0.1))
    return m


# ── foldwings: folded paper ──────────────────────────────────────────────────
def fold(slot, *P, t=0.018, box=0.5, tone=1.0):
    """one flat facet of paper, a triangle or more, with a little body"""
    P = [A(p) for p in P]
    n = unit(np.cross(P[1] - P[0], P[2] - P[0]))
    return hull(slot, [p + n * s for p in P for s in (t, -t)], box=box, tone=tone)


def paper(k, y=1.0, **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(paper=c, paper2=K.mul(c, 0.84), ink=a, ink2=K.mul(a, 0.72), dark=(40, 34, 40), glow=K.hexc(k["eye"]), trim=(230, 190, 90), wax=(180, 40, 46)), **slots))
    o = A((0, y, 0))
    m.joint("Body", None, o)
    m.F.update(o=o, headc=o + A((0, 0.3, -1.4)), headr=0.3)
    return m, o


def keel(m, o, L0=-1.15, L1=1.15, w=0.36, up=0.30, down=0.42, s1="paper", s2="paper2"):
    """the folded hull of a paper bird: a diamond in section"""
    n, t = o + A((0, 0.12, L0)), o + A((0, 0.10, L1))
    for s in (1, -1):
        side = o + A((s * w, 0.02, -0.10))
        m.add("Body", fold(s1, n, side, o + A((0, up, 0.05)), box=0) + fold(s1, t, side, o + A((0, up, 0.05)), box=0, tone=0.95) + fold(s2, n, side, o + A((0, -down, -0.15)), box=0) + fold(s2, t, side, o + A((0, -down, -0.15)), box=0, tone=0.92))
    m.add("Body", G([], [], [], [], hull(s1, [n, t, o + A((w, 0, -0.1)), o + A((-w, 0, -0.1)), o + A((0, up, 0)), o + A((0, -down, 0))]).boxes))


def wing_(m, o, at, facets, joint="Wing"):
    m.jpair(joint, "Body", at)
    g = G()
    for i, (sl, P) in enumerate(facets):
        g = g + fold(sl, *[at + A(p) for p in P], box=0.8 if len(P) > 3 or i < 2 else 0.4)
    m.pair(joint, g)


@design("paper_sparrow")
def _(k):
    m, o = paper(k)
    keel(m, o, -0.85, 0.75, 0.42, 0.30, 0.38)
    wing_(m, o, o + A((0.22, 0.18, 0)), [("paper", [(0, 0, -0.50), (1.25, 0.38, -0.12), (0.10, 0.02, 0.45)]), ("paper2", [(1.25, 0.38, -0.12), (1.55, 0.35, 0.62), (0.10, 0.02, 0.45)]), ("ink", [(1.25, 0.39, -0.12), (1.95, 0.55, 0.30), (1.55, 0.36, 0.62)])])
    h = o + A((0, 0.20, -0.80))
    m.joint("Head", "Body", h)
    for s in (1, -1):
        m.add("Head", fold("paper", h + A((0, 0.40, 0.05)), h + A((s * 0.26, 0.10, 0.05)), h + A((0, 0.05, -0.42))) + fold("paper2", h + A((0, -0.18, 0.05)), h + A((s * 0.26, 0.10, 0.05)), h + A((0, 0.05, -0.42))) + fold("ink", h + A((s * 0.05, 0.12, -0.32)), h + A((s * 0.05, 0.0, -0.32)), h + A((0, 0.02, -0.70)), box=0.2) + blob("dark", h + A((s * 0.16, 0.16, -0.15)), 0.045, seg=(3, 5), box=0))
    t = o + A((0, 0.12, 0.70))
    m.joint("Tail", "Body", t)
    for s in (1, -1):
        m.add("Tail", fold("paper", t, t + A((s * 0.42, 0.12, 0.85)), t + A((0, 0.05, 0.62))) + fold("ink", t + A((s * 0.42, 0.13, 0.85)), t + A((s * 0.21, 0.08, 0.74)), t + A((s * 0.38, 0.12, 1.12)), box=0))
    return m


def longneck(m, o, P, r=0.13, slot="paper", slot2="paper2", bill="ink", joint="Head", J=None, crest=None):
    """a folded neck: three-sided, one crease on top"""
    P = [A(p) for p in P]
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]
        ra, rb = r * (1.25 - 0.22 * i), r * (1.25 - 0.22 * (i + 1))
        for s in (1, -1):
            m.add(joint, fold(slot, a + A((0, ra, 0)), b + A((0, rb, 0)), b + A((s * rb, -rb * 0.6, 0)), a + A((s * ra, -ra * 0.6, 0)), box=0.4 if s > 0 else 0))
        m.add(joint, fold(slot2, a + A((ra, -ra * 0.6, 0)), a + A((-ra, -ra * 0.6, 0)), b + A((-rb, -rb * 0.6, 0)), b + A((rb, -rb * 0.6, 0)), box=0))
    h = P[-1]
    for s in (1, -1):
        m.add(joint, fold(slot, h + A((0, 0.20, 0.12)), h + A((s * 0.16, 0.0, 0.08)), h + A((0, 0.04, -0.32))) + fold(slot2, h + A((0, -0.12, 0.08)), h + A((s * 0.16, 0.0, 0.08)), h + A((0, 0.04, -0.32)), box=0) + blob("dark", h + A((s * 0.11, 0.06, -0.08)), 0.035, seg=(3, 5), box=0))
    m.add(joint, spike(bill, h + A((0, 0.02, -0.25)), h + A((0, -0.06, -0.85)), 0.09, n=4, box=0.3))
    return h


@design("fold_crane")
def _(k):
    m, o = paper(k, 2.05)
    keel(m, o, -0.75, 0.75, 0.32, 0.25, 0.45)
    wing_(m, o, o + A((0.12, 0.20, 0)), [("paper", [(0, 0, -0.62), (1.35, 0.85, -0.25), (0.05, 0, 0.55)]), ("paper2", [(1.35, 0.85, -0.25), (1.75, 1.15, 0.25), (0.05, 0, 0.55)]), ("ink", [(1.35, 0.86, -0.25), (2.35, 1.55, 0.10), (1.75, 1.16, 0.25)])])
    n = o + A((0, 0.15, -0.70))
    m.joint("Head", "Body", n)
    h = longneck(m, o, [n, n + A((0, 0.62, -0.38)), n + A((0, 1.35, -0.48))])
    m.add("Head", fold("ink", h + A((0, 0.20, 0.10)), h + A((0, 0.20, -0.18)), h + A((0, 0.42, 0.22))))
    t = o + A((0, 0.12, 0.70))
    m.joint("Tail", "Body", t)
    for s in (1, -1):
        m.add("Tail", fold("paper", t, t + A((s * 0.10, 0.0, 0.05)), t + A((0, 0.62, 1.35))) + fold("ink", t + A((s * 0.02, 0.40, 0.85)), t + A((s * 0.02, 0.28, 0.90)), t + A((0, 0.72, 1.55)), box=0))
    for s, S in ((1, "R"), (-1, "L")):
        p = o + A((s * 0.14, -0.35, 0.05))
        m.joint("Leg" + S, "Body", p)
        m.add("Leg" + S, limb("ink2", [p, p + A((s * 0.03, -0.75, 0.10)), p + A((s * 0.03, -1.62, -0.02))], 0.035, n=4, sq=0, box=0.3) + fold("ink2", p + A((s * 0.03, -1.64, 0.10)), p + A((s * 0.20, -1.67, -0.35)), p + A((-s * 0.12, -1.67, -0.35)), box=0.1))
    return m


@design("letter_hawk")
def _(k):
    m, o = paper(k, text=(120, 100, 84))
    # an envelope that learned to fly: the flap is its brow, the seal its heart
    m.add("Body", block("paper", o + A((0, 0, 0.05)), (0.95, 0.16, 1.35), 0.03, euler(x=8)) + fold("paper2", o + A((-0.46, 0.20, -0.55)), o + A((0.46, 0.20, -0.55)), o + A((0, 0.12, 0.22)), box=0.1) + lathe("wax", [(0.0, 0.19), (0.05, 0.20), (0.08, 0.14)], n=9, at=o + A((0, 0.12, 0.05)), box=0.1) + spike("ink", o + A((0, -0.02, 0.65)), o + A((0, -0.05, 0.72)), 0.1, n=4, box=0))
    for i in range(3):
        m.add("Body", block("text", o + A((0.0, -0.10, -0.25 + 0.22 * i)), (0.62, 0.03, 0.05), 0.0, box=0))
    wing_(m, o, o + A((0.42, 0.06, 0)), [("paper", [(0, 0, -0.62), (0.95, 0.35, -0.75), (0.95, 0.30, 0.25), (0, 0, 0.55)]), ("paper2", [(0.95, 0.35, -0.75), (1.85, 0.30, -0.35), (1.95, 0.22, 0.25), (0.95, 0.30, 0.25)]), ("ink", [(0.92, 0.37, -0.76), (1.86, 0.32, -0.36), (1.86, 0.31, -0.20), (0.92, 0.36, -0.60)]), ("ink", [(1.86, 0.31, -0.36), (1.96, 0.24, 0.25), (1.80, 0.25, 0.25), (1.72, 0.32, -0.36)]), ("paper2", [(1.95, 0.22, 0.25), (1.60, 0.24, 0.75), (1.45, 0.26, 0.25)]), ("paper", [(1.45, 0.27, 0.25), (1.15, 0.28, 0.72), (0.95, 0.29, 0.25)])])
    h = o + A((0, 0.10, -0.65))
    m.joint("Head", "Body", h)
    for s in (1, -1):
        m.add("Head", fold("paper", h + A((0, 0.32, 0.05)), h + A((s * 0.32, 0.12, 0.10)), h + A((0, 0.12, -0.45))) + fold("paper2", h + A((0, -0.15, 0.05)), h + A((s * 0.32, 0.12, 0.10)), h + A((0, 0.12, -0.45)), box=0) + fold("ink", h + A((s * 0.05, 0.26, -0.08)), h + A((s * 0.36, 0.22, 0.02)), h + A((s * 0.08, 0.16, -0.34)), box=0.1) + blob("glow", h + A((s * 0.18, 0.13, -0.20)), 0.05, seg=(3, 5), box=0.1))
    m.add("Head", horn("trim", [h + A((0, 0.12, -0.36)), h + A((0, 0.12, -0.65)), h + A((0, -0.12, -0.78))], 0.12, 0.02, n=4, mid=1, box=0.2))
    t = o + A((0, 0.0, 0.70))
    m.joint("Tail", "Body", t)
    for i in range(3):
        x = (i - 1) * 0.42
        m.add("Tail", fold("paper" if i == 1 else "paper2", t + A((x * 0.4 - 0.12, 0, 0)), t + A((x * 0.4 + 0.12, 0, 0)), t + A((x + 0.16, 0.02, 0.85)), t + A((x - 0.16, 0.02, 0.85))) + fold("ink", t + A((x - 0.15, 0.03, 0.72)), t + A((x + 0.15, 0.03, 0.72)), t + A((x + 0.16, 0.03, 0.86)), t + A((x - 0.16, 0.03, 0.86)), box=0))
    for s in (1, -1):
        m.add("Body", spike("trim", o + A((s * 0.22, -0.08, 0.15)), o + A((s * 0.24, -0.45, -0.05)), 0.08, n=4, box=0.1))
    return m


@design("inkwing")
def _(k):
    m, o = paper(k, 1.35, blot=(70, 60, 104), glow=(200, 160, 255))
    # torn black paper, wet with ink that runs off the wing tips
    keel(m, o, -0.80, 0.65, 0.36, 0.30, 0.50)
    wing_(m, o, o + A((0.16, 0.20, 0)), [("paper", [(0, 0, -0.65), (0.95, 0.78, -0.75), (0.75, 0.42, 0.45), (0, 0, 0.55)]), ("paper2", [(0.95, 0.78, -0.75), (2.15, 0.55, -0.45), (1.55, 0.35, 0.45), (0.75, 0.42, 0.45)]), ("ink", [(2.15, 0.55, -0.45), (2.35, 0.20, 0.55), (1.55, 0.35, 0.45)]), ("paper", [(1.55, 0.35, 0.45), (1.75, 0.22, 1.25), (1.15, 0.38, 0.45)]), ("paper2", [(1.15, 0.38, 0.45), (1.05, 0.25, 1.05), (0.75, 0.42, 0.45)])])
    at = m.joints["WingR"]["at"]
    for p, L in (((2.35, 0.20, 0.55), 0.75), ((1.75, 0.22, 1.25), 0.95), ((1.05, 0.25, 1.05), 0.6)):
        q = at + A(p)
        m.pair("Wing", limb("blot", [q, q - A((0, L * 0.6, 0)), q - A((0, L, 0))], [0.05, 0.03, 0.02], n=4, sq=0, box=0) + blob("blot", q - A((0, L + 0.08, 0)), (0.08, 0.13, 0.08), seg=(4, 6), box=0.1))
    h = o + A((0, 0.22, -0.75))
    m.joint("Head", "Body", h)
    for s in (1, -1):
        m.add("Head", fold("paper", h + A((0, 0.38, 0.0)), h + A((s * 0.30, 0.10, 0.10)), h + A((0, 0.08, -0.48))) + fold("paper2", h + A((0, -0.20, 0.05)), h + A((s * 0.30, 0.10, 0.10)), h + A((0, 0.08, -0.48)), box=0) + fold("paper", h + A((s * 0.10, 0.30, 0.05)), h + A((s * 0.28, 0.15, 0.10)), h + A((s * 0.42, 0.72, 0.22))) + gem("glow", h + A((s * 0.17, 0.14, -0.18)), 0.07, 0.10, n=4, box=0.1))
    m.add("Head", spike("ink", h + A((0, 0.05, -0.38)), h + A((0, -0.10, -0.92)), 0.11, n=4, box=0.2))
    t = o + A((0, 0.10, 0.60))
    m.joint("Tail", "Body", t)
    for x, L in ((-0.45, 1.35), (0, 0.8), (0.45, 1.35)):
        m.add("Tail", fold("paper" if x else "ink", t, t + A((x * 0.7 + 0.12, 0, L * 0.6)), t + A((x, -0.05, L)), t + A((x * 0.7 - 0.12, 0, L * 0.6))))
    return m


@design("paper_swan")
def _(k):
    m, o = paper(k, 1.0, ink=(232, 190, 96))
    # a swan of many small folds: rows of scales, wings held up like a boat's sails
    keel(m, o, -0.95, 1.05, 0.62, 0.22, 0.45)
    for r in range(3):
        for i in range(5):
            for s in (1, -1):
                p = o + A((s * (0.60 - 0.06 * r), 0.0 + 0.15 * r, -0.62 + 0.36 * i))
                m.add("Body", fold("paper" if (i + r) % 2 else "paper2", p + A((0, 0.10, -0.18)), p + A((0, 0.10, 0.18)), p + A((s * 0.16, -0.16, 0.12)), box=0))
    at = o + A((0.38, 0.22, 0.05))
    m.jpair("Wing", "Body", at)
    for i in range(5):
        a = -10 + 20 * i
        L = 1.75 - 0.18 * i
        d = A((0.42 + 0.10 * i, cs(a), sn(a) * 1.0))
        z0 = -0.30 + 0.20 * i
        m.pair("Wing", fold("paper" if i % 2 else "paper2", at + A((0, -0.10, z0 - 0.18)), at + A((0, -0.10, z0 + 0.22)), at + A((0, 0, z0)) + d * L * 0.75 + A((0, 0, 0.18)), at + A((0, 0, z0)) + d * L, tone=1.0) + fold("ink", at + A((0, 0, z0)) + d * L * 0.74 + A((0.01, 0, 0.17)), at + A((0.01, 0, z0)) + d * L * 0.80 - A((0, 0, 0.02)), at + A((0.01, 0, z0)) + d * L * 1.03, box=0))
    n = o + A((0, 0.10, -0.88))
    m.joint("Head", "Body", n)
    h = longneck(m, o, [n, n + A((0, 0.45, -0.42)), n + A((0, 1.05, -0.30)), n + A((0, 1.62, -0.22)), n + A((0, 1.85, -0.48))], 0.17)
    for i in range(3):
        m.add("Head", spike("ink", h + A((0.08 * (i - 1), 0.15, 0.02)), h + A((0.14 * (i - 1), 0.48 - 0.06 * abs(i - 1), 0.05)), 0.05, n=4, box=0))
    t = o + A((0, 0.12, 0.98))
    m.joint("Tail", "Body", t)
    for i in range(5):
        a = -50 + 25 * i
        m.add("Tail", fold("paper" if i % 2 else "paper2", t, t + A((sn(a) * 0.55 - 0.1, 0.35, 0.55)), t + A((sn(a) * 0.80, 0.62, 0.85)), t + A((sn(a) * 0.55 + 0.1, 0.35, 0.55))))
    return m


@design("fold_dragon")
def _(k):
    m, o = paper(k, 1.35, trim=(255, 180, 80))
    keel(m, o, -1.0, 1.05, 0.52, 0.38, 0.55)
    for i in range(5):
        p = o + A((0, 0.36 - 0.05 * abs(i - 2), -0.70 + 0.36 * i))
        m.add("Body", fold("ink", p + A((0, 0, -0.18)), p + A((0, 0, 0.20)), p + A((0, 0.55, 0.22))))
    wing_(m, o, o + A((0.30, 0.25, -0.15)), [("ink2", [(0, 0.03, -0.42), (0.85, 1.15, -0.55), (0.95, 1.12, -0.40), (0.10, 0, -0.10)]), ("paper", [(0.05, 0, -0.30), (0.88, 1.12, -0.48), (1.05, 0.35, 0.95), (0, 0, 0.62)]), ("paper2", [(0.88, 1.12, -0.48), (2.05, 0.95, -0.15), (1.85, 0.30, 1.05), (1.05, 0.35, 0.95)]), ("paper", [(2.05, 0.95, -0.15), (2.95, 0.45, 0.35), (2.45, 0.20, 1.0), (1.85, 0.30, 1.05)]), ("ink", [(2.05, 0.98, -0.18), (3.10, 0.42, 0.38), (2.95, 0.45, 0.48), (2.0, 0.94, -0.02)]), ("ink", [(0.86, 1.16, -0.52), (2.10, 0.99, -0.20), (2.05, 0.96, -0.05), (0.88, 1.12, -0.36)]), ("ink", [(0.80, 1.10, -0.55), (0.95, 1.12, -0.45), (0.92, 1.62, -0.68)])])
    n = o + A((0, 0.18, -0.92))
    m.joint("Head", "Body", n)
    h = n + A((0, 0.72, -0.85))
    for i in range(3):
        a, b = lerp(n, h, i / 3), lerp(n, h, (i + 1) / 3)
        r0, r1 = 0.30 - 0.05 * i, 0.25 - 0.05 * i
        for s in (1, -1):
            m.add("Head", fold("paper" if i % 2 else "paper2", a + A((0, r0, 0)), b + A((0, r1, 0)), b + A((s * r1, -r1 * 0.5, 0)), a + A((s * r0, -r0 * 0.5, 0)), box=0.4 if s > 0 else 0))
        m.add("Head", fold("ink", a + A((0, r0 * 0.9, 0)), b + A((0, r1 * 0.9, 0)), b + A((0, r1 + 0.32, 0.22))) + fold("paper2", a + A((r0, -r0 * 0.5, 0)), a + A((-r0, -r0 * 0.5, 0)), b + A((-r1, -r1 * 0.5, 0)), b + A((r1, -r1 * 0.5, 0)), box=0))
    for s in (1, -1):
        m.add("Head", fold("paper", h + A((0, 0.30, 0.15)), h + A((s * 0.32, 0.10, 0.12)), h + A((s * 0.12, 0.05, -0.95)), h + A((0, 0.15, -0.95))) + fold("paper2", h + A((s * 0.30, 0.02, 0.10)), h + A((0, -0.05, 0.10)), h + A((s * 0.12, -0.02, -0.92))) + fold("ink", h + A((s * 0.15, 0.22, 0.10)), h + A((s * 0.30, 0.12, 0.05)), h + A((s * 0.55, 0.72, 0.65))) + fold("ink", h + A((s * 0.28, 0.05, 0.12)), h + A((s * 0.22, -0.05, 0.05)), h + A((s * 0.62, 0.02, 0.55))) + gem("glow", h + A((s * 0.24, 0.15, -0.18)), 0.09, 0.12, n=4, box=0.1) + fold("paper2", h + A((s * 0.22, -0.18, 0.05)), h + A((0, -0.30, 0.0)), h + A((s * 0.08, -0.28, -0.75)), box=0.2))
    m.add("Head", teeth("paper", [h + A((-0.12, 0.0, -0.75)), h + A((0.12, 0.0, -0.75))], (0, -1, 0), 0.16, 0.08, 3) + tuft("trim", h + A((0, -0.12, -0.75)), (0, -0.15, -1), 0.65, 0.22, 0, thick=0.7))
    t = o + A((0, 0.12, 0.95))
    pa = "Body"
    for i in range(3):
        J = "Tail" if i == 0 else "Tail%d" % (i + 1)
        a, b = t + A((0, -0.05 * i, 0.85 * i)), t + A((0, -0.05 * (i + 1), 0.85 * (i + 1)))
        m.joint(J, pa, a)
        pa = J
        r0, r1 = 0.28 - 0.08 * i, 0.20 - 0.08 * i
        for s in (1, -1):
            m.add(J, fold("paper2" if i % 2 else "paper", a + A((0, r0, 0)), b + A((0, max(r1, 0.02), 0)), b + A((s * max(r1, 0.02), -0.02, 0)), a + A((s * r0, -r0 * 0.5, 0)), box=0.6 if s > 0 else 0))
        m.add(J, fold("ink", a + A((0, r0, 0.1)), b + A((0, r1, -0.1)), lerp(a, b, 0.75) + A((0, r0 + 0.30, 0))))
    m.add("Tail3", fold("ink", b - A((0, 0, 0.10)), b + A((0.42, 0, 0.32)), b + A((0, 0, 0.85)), b + A((-0.42, 0, 0.32))))
    return m


@design("thousand_fold")
def _(k):
    m, o = paper(k, 1.35, flame=(255, 150, 60), flame2=(255, 214, 120), ink=(255, 140, 60))
    keel(m, o, -0.95, 0.95, 0.48, 0.32, 0.50)
    F = []
    for i in range(6):  # (a phoenix: every feather its own strip of paper, burning at the edge)
        a = 62 - 24 * i
        L = 2.75 - 0.18 * i
        d = unit(A((cs(a) + 0.35, sn(a) * 0.75 + 0.25, 0.10 + 0.14 * i)))
        q = A((0.10 + 0.06 * i, 0.03 * i, -0.45 + 0.17 * i))
        F.append(("paper" if i % 2 else "paper2", [q + A((0, 0, -0.16)), q + d * L * 0.72 + A((0, 0, -0.15)), q + d * L * 0.86, q + d * L * 0.70 + A((0, 0, 0.18)), q + A((0, 0, 0.18))]))
        F.append(("ink", [q + d * L * 0.70 + A((0, 0.02, -0.17)), q + d * L * 1.02, q + d * L * 0.68 + A((0, 0.02, 0.20)), q + d * L * 0.84 + A((0, 0.02, 0))]))
    wing_(m, o, o + A((0.22, 0.20, 0)), F)
    n = o + A((0, 0.15, -0.85))
    m.joint("Head", "Body", n)
    h = longneck(m, o, [n, n + A((0, 0.50, -0.35)), n + A((0, 1.10, -0.45))], 0.18)
    for i in range(5):
        a = -40 + 20 * i
        m.add("Head", fold("ink" if i % 2 else "flame2", h + A((0.03 * (i - 2), 0.12, 0.0)), h + A((sn(a) * 0.35 + 0.08, 0.55, 0.35)), h + A((sn(a) * 0.65, 0.95, 0.55)), h + A((sn(a) * 0.35 - 0.08, 0.55, 0.35))))
    t = o + A((0, 0.10, 0.85))
    m.joint("Tail", "Body", t)
    for i in range(5):
        a = -34 + 17 * i
        L = 2.9 - 0.25 * abs(i - 2)
        d = A((sn(a), 0.10 - 0.12 * abs(i - 2), cs(a)))
        m.add("Tail", fold("paper" if i % 2 else "paper2", t, t + d * L * 0.6 + A((0.16, 0, 0)), t + d * L * 0.8, t + d * L * 0.6 - A((0.16, 0, 0))) + fold("ink", t + d * L * 0.72 + A((0.18, 0.02, 0)), t + d * L * 1.0, t + d * L * 0.72 - A((0.18, -0.02, 0)), t + d * L * 0.62) + gem("flame2", t + d * L * 0.80 + A((0, 0.04, 0)), 0.09, 0.05, 0.16, n=4, box=0))
    for i in range(5):  # (small ones that never leave it)
        J = "Whirl%d" % (i + 1)
        c = o + A((0, 0.25, 0))
        m.joint(J, "Body", c)
        a = 72 * i
        p = c + A((sn(a) * 2.6, 0.45 * (-1) ** i, cs(a) * 2.6))
        f, r = A((cs(a), 0, -sn(a))), A((sn(a), 0, cs(a)))
        m.add(J, fold("paper", p + f * 0.32, p - f * 0.30, p + UP * 0.10) + both_(lambda s: G()) + fold("ink", p + f * 0.10, p - f * 0.20, p + r * 0.42 + UP * 0.22) + fold("ink", p + f * 0.10, p - f * 0.20, p - r * 0.42 + UP * 0.22))
    return m


# ── glimmersnails ────────────────────────────────────────────────────────────
def snail(k, kind="spiral", sr=0.95, horns=1.0, clear=None, **slots):
    c, a = K.hexc(k["c"]), K.hexc(k["a"])
    m = new(k, **dict(dict(skin=c, skin2=K.mix(c, (250, 244, 214), 0.45), shell=a, shell2=K.mul(a, 0.78), dark=(40, 44, 48), glow=K.hexc(k["eye"]), stone=(128, 124, 120), trim=(236, 204, 120), wood=(110, 84, 60)), **slots))
    y = 0.42
    h = A((0, 0.55, -0.75))
    m.joint("Head", None, h)
    m.add("Head", limb("skin", [(0, 0.35, 0.25), (0, 0.45, -0.55), (0, 0.72, -1.15), (0, 0.78, -1.45)], [(0.46, 0.32), (0.46, 0.38), (0.38, 0.36), (0.25, 0.26)], n=9, sq=0.1, mid=1) + blob("skin2", (0, 0.42, -1.05), (0.34, 0.26, 0.42), seg=(4, 8), box=0))
    m.joint("Jaw", "Head", A((0, 0.42, -1.25)))
    m.add("Jaw", blob("skin2", (0, 0.40, -1.45), (0.24, 0.12, 0.20), seg=(4, 7), box=0.4))
    p = A((0.17, 1.0, -1.30))
    m.jpair("Ant", "Head", p)
    e = p + A((0.16, 0.72 * horns, -0.28))
    m.pair("Ant", limb("skin", [p - A((0, 0.12, 0)), lerp(p, e, 0.5) + A((0.03, 0, 0.05)), e], [0.09, 0.065, 0.055], n=6, sq=0, box=0.4) + blob("eye", e + A((0, 0.08, -0.02)), 0.135, seg=(5, 7), box=0.4) + blob("dark", e + A((0, 0.09, -0.14)), 0.05, seg=(3, 5), box=0))
    m.add("Head", both_(lambda s: limb("skin2", [(s * 0.16, 0.55, -1.52), (s * 0.24, 0.45, -1.80)], [0.055, 0.04], n=5, box=0)))
    pa = None
    zs = [(0.05, 0.85), (0.75, 1.45), (1.38, 2.10), (2.02, 2.75)]
    rs = [(0.52, 0.34), (0.50, 0.30), (0.38, 0.23), (0.22, 0.14), (0.04, 0.03)]
    for i, (z0, z1) in enumerate(zs):
        J = "Seg%d" % (i + 1)
        m.joint(J, pa, A((0, 0.3, z0 + 0.1)))
        pa = J
        m.add(J, limb("skin", [(0, rs[i][1], z0), (0, rs[i + 1][1], z1)], [rs[i], rs[i + 1]], n=9, sq=0.1))
        w0, w1 = rs[i][0], rs[i + 1][0]
        for s in (1, -1):  # (the frilled edge of the foot)
            m.add(J, hull("skin2", [A((s * w0 * 0.7, 0.13, z0)), A((s * w0 * 1.32, 0.04, z0 + 0.05)), A((s * w1 * 1.28, 0.04, z1 - 0.05)), A((s * w1 * 0.7, 0.10, z1)), A((s * (w0 + w1) * 0.5, 0.0, (z0 + z1) / 2))], box=0.2))
    t = A((0, 0.75, 0.55))
    m.joint("Torso", None, A((0, 0.65, 0.45)))
    m.F.update(headc=A((0, 0.75, -1.2)), headr=0.35, t=t, sr=sr)
    if clear:
        m.clear["shell"] = clear
    if kind == "spiral":
        spiral(m, t + A((0, sr * 0.72, 0.10)), sr)
    return m


def spiral(m, c, r, slot="shell", slot2="shell2", w=0.62, turns=2.1, tall=0.0, joint="Torso", n0=9, tone=1.0):
    """a snail's shell on its side: a tube wound into the middle, both cheeks showing it"""
    n = int(n0 * turns)
    P, R_ = [], []
    for i in range(n + 1):
        u = i / n
        a = math.radians(215 + 360 * turns * u)
        q = r * 0.62 * (1 - u) ** 0.85 + 0.02
        P.append(c + A((tall * u, math.sin(a) * q, math.cos(a) * q)))
        R_.append((r * w * (1 - 0.72 * u), r * 0.44 * (1 - 0.70 * u)))
    for i in range(0, n - 1, 3):
        j = min(i + 3, n)
        m.add(joint, limb(slot if (i // 3) % 2 == 0 else slot2, P[i:j + 1], R_[i:j + 1], n=7, sq=0, ref=(1, 0, 0), cap=(0.1, 0.1), box=0, tone=tone))
    m.add(joint, blob(slot, c, (r * w * 0.92, r * 0.62, r * 0.62), seg=(5, 9), box=0, tone=0.9))
    m.add(joint, G([], [], [], [], [(A(c), np.eye(3), A((r * w * 1.8, r * 1.75, r * 1.75)), slot, 1.0, "Ball"), (A(c), np.eye(3), A((r * w * 2.0, r * 0.9, r * 0.9)), slot2, 1.0, "Block")]))


@design("bead_snail")
def _(k):
    m = snail(k, "none", 0.7, bead2=(250, 200, 230), bead3=(255, 236, 160))
    # a shell of beads: three big ones and a string of small
    t = m.F["t"]
    m.add("Torso", blob("shell", t + A((0, 0.42, 0.10)), 0.68, seg=(6, 10), k=2.05) + blob("bead2", t + A((0, 1.22, 0.22)), 0.42, seg=(5, 9), k=2.05) + blob("bead3", t + A((0, 1.72, 0.32)), 0.25, seg=(5, 8), k=2.05))
    for i in range(10):
        a = 36 * i
        m.add("Torso", blob("bead3" if i % 2 else "bead2", t + A((sn(a) * 0.62, 0.05, 0.10 + cs(a) * 0.62)), 0.13, seg=(4, 6), box=0))
    return m


@design("slick_snail")
def _(k):
    m = snail(k, "none", 1.0, shell=(110, 200, 226), slime=(190, 246, 236), skin=(120, 150, 116))
    m.clear["slime"] = 0.4
    t = m.F["t"]
    # low and quick: a shell swept back like a helmet, a wet trail
    spiral(m, t + A((0, 0.55, 0.05)), 0.82, w=0.75)
    m.add("Torso", limb("shell2", [t + A((0, 1.10, -0.35)), t + A((0, 1.25, 0.55)), t + A((0, 0.95, 1.55))], [(0.10, 0.22), (0.12, 0.30), (0.02, 0.03)], n=5, sq=0, ref=(1, 0, 0), mid=1, box=0.5))
    for i in range(3):
        J = "Seg%d" % (i + 2)
        m.add(J, blob("slime", (0.2 * (-1) ** i, 0.05, 1.3 + 0.62 * i), (0.72 - 0.12 * i, 0.06, 0.48), seg=(3, 8), box=0))
        m.add(J, limb("slime", [(0.25 * (-1) ** i, 0.45 - 0.08 * i, 1.0 + 0.6 * i), (0.42 * (-1) ** i, 0.02, 1.1 + 0.6 * i)], [0.10, 0.05], n=5, box=0))
    return m


@design("acid_snail")
def _(k):
    m = snail(k, "none", 0.95, acid=(200, 255, 100), shell=(140, 160, 70), shell2=(96, 110, 56))
    m.glow = m.glow | {"acid"}
    t = m.F["t"]
    spiral(m, t + A((0, 0.68, 0.18)), 0.92)
    # a siphon over the shoulder that points where it spits, sacs that glow through
    s0 = t + A((0, 1.15, -0.15))
    m.add("Torso", limb("skin", [s0, s0 + A((0, 0.55, -0.25)), s0 + A((0, 0.62, -0.95)), s0 + A((0, 0.45, -1.35))], [0.22, 0.20, 0.17, 0.24], n=8, mid=1, box=0.6) + lathe("acid", [(0, 0.17), (0.05, 0.15)], n=8, R=rotm("x", -112), at=s0 + A((0, 0.42, -1.42)), box=0))
    for x, y, z, r in ((0.50, 0.95, -0.2, 0.22), (-0.50, 0.85, 0.05, 0.25), (0.48, 1.1, 0.5, 0.18), (-0.45, 1.25, 0.45, 0.17)):
        m.add("Torso", blob("acid", t + A((x, y, z)), r, seg=(5, 7), box=0.15))
    m.add("Torso", tuft("acid", s0 + A((0, 0.32, -1.45)), (0, -1, -0.2), 0.42, 0.1, 0, up=(1, 0, 0), thick=1))
    return m


@design("lamp_snail")
def _(k):
    m = snail(k, "none", 0.95, metal=(110, 92, 72), lampg=(255, 226, 150))
    m.glow = m.glow | {"lampg"}
    m.clear["lampg"] = 0.15
    t = m.F["t"]
    # its house is a street lamp: iron frame, warm glass, a roof with a chimney
    b = t + A((0, 0.05, 0.15))
    m.add("Torso", lathe("metal", [(-0.05, 0.72), (0.10, 0.78), (0.22, 0.60)], n=6, at=b) + lathe("lampg", [(0.22, 0.50), (1.25, 0.66)], n=6, at=b) + lathe("metal", [(1.25, 0.80), (1.35, 0.86), (1.78, 0.30), (1.92, 0.30), (2.0, 0.12)], n=6, at=b) + ring("trim", b + A((0, 2.15, 0)), 0.16, 0.045, n=8, axis=(0, 0, 1), box=0))
    for i in range(6):
        a = 60 * i + 30
        m.add("Torso", limb("metal", [b + A((sn(a) * 0.52, 0.2, cs(a) * 0.52)), b + A((sn(a) * 0.70, 1.28, cs(a) * 0.70))], 0.05, n=4, box=0))
    m.add("Torso", tuft("flame", b + A((0, 0.35, 0)), (0, 1, 0), 0.72, 0.26, 0, thick=1))
    m.slots.setdefault("flame", (255, 170, 70))
    return m


@design("geode_snail")
def _(k):
    m = snail(k, "none", 1.1, cry=(196, 130, 255), cry2=(236, 200, 255), rind=(100, 92, 88), band_=(214, 200, 190))
    t = m.F["t"]
    o = t + A((0, 0.72, 0.20))
    # a split stone: rough outside, a cave of violet crystal where it broke
    m.add("Torso", rock("rind", o + A((0, -0.05, 0.12)), (0.95, 0.92, 0.98), 7, 2.8, 0.13, seg=(5, 9)))
    c = o + A((0.0, 0.32, -0.62))
    d = unit(A((0, 0.45, -1)))
    R = basis(d)
    m.add("Torso", lathe("band_", [(-0.1, 0.80), (0.04, 0.78), (0.06, 0.62)], n=10, R=R, at=c, box=0.2) + lathe("cry", [(0.02, 0.62), (0.05, 0.55)], n=10, R=R, at=c, box=0))
    rng = random.Random(5)
    for i in range(14):
        a = 25.7 * i
        q = 0.52 * (0.35 if i % 3 == 0 else 1.0)
        p = c + R @ A((sn(a) * q, 0.0, cs(a) * q))
        dd = unit(d - (R @ A((sn(a), 0, cs(a)))) * 0.45 * (q > 0.3))
        L = rng.uniform(0.32, 0.55) * (1.5 if q < 0.3 else 1)
        m.add("Torso", gem("cry" if i % 2 else "cry2", p + dd * L * 0.4, 0.11, L, n=5, R=basis(dd), box=0.15))
    for i in range(5):
        a = 100 + 40 * i
        p = o + A((sn(a) * 0.85, 0.35, -cs(a) * 0.85 + 0.12))
        m.add("Torso", gem("cry", p, 0.13, 0.55, n=5, R=basis(unit(A((sn(a), 0.7, -cs(a))))), box=0.1))
    for i in range(3):
        m.add("Seg%d" % (i + 1), rock("rind", (0.32 * (-1) ** i, 0.55 - 0.08 * i, 1.15 + 0.5 * i), 0.18, i, box=0.1))
    return m


@design("prism_snail")
def _(k):
    m = snail(k, "none", 1.0, p1=(255, 150, 190), p2=(255, 214, 130), p3=(150, 236, 190), p4=(140, 190, 255), p5=(206, 160, 255), skin=(230, 226, 246), skin2=(250, 246, 255), horns=1.2)
    t = m.F["t"]
    # a tall cone of cut glass, every whorl its own colour
    d = unit(A((0, 1, 0.42)))
    p = t + A((0, 0.05, -0.05))
    r = 0.92
    for i in range(6):
        h = 0.52 - 0.05 * i
        R = basis(d) @ rotm("y", 25 * i)
        m.add("Torso", lathe(("p1", "p2", "p3", "p4", "p5", "p1")[i], [(0, r * 0.86), (h * 0.45, r), (h, r * 0.72)], n=6, R=R, at=p, box=0.7))
        p = p + d * h * 0.92
        r *= 0.76
    m.add("Torso", gem("glow", p + d * 0.28, 0.17, 0.75, n=6, R=basis(d), box=0.3))
    for i in range(6):
        a = 60 * i
        m.add("Torso", gem(("p3", "p4", "p5")[i % 3], t + A((sn(a) * 0.95, 0.15, cs(a) * 0.95 - 0.05)), 0.12, 0.55, n=4, R=basis(unit(A((sn(a), 0.55, cs(a))))), box=0.1))
    return m


@design("cathedral_snail")
def _(k):
    m = snail(k, "none", 1.1, wall=(214, 208, 216), wall2=(170, 164, 178), roof=(88, 104, 140), g1=(255, 150, 120), g2=(150, 210, 255), g3=(255, 226, 140), trim=(238, 204, 120))
    m.glow = m.glow | {"g1", "g2", "g3"}
    t = m.F["t"] + A((0, 0.0, 0.25))
    # a nave on its back: a rose window, buttresses, two towers and a spire with a bell in it
    m.add("Torso", blob("shell2", t + A((0, 0.05, 0)), (0.92, 0.42, 1.12), seg=(4, 10), box=0.6) + block("wall", t + A((0, 0.80, 0.05)), (1.05, 1.25, 1.75), 0.04, box=1.5) + hull("roof", [t + A((s * 0.62, 1.40, z)) for s in (1, -1) for z in (-0.88, 0.98)] + [t + A((0, 2.10, z)) for z in (-0.85, 0.95)], box=1.0))
    for s in (1, -1):
        w = t + A((s * 0.55, 0.0, -0.88))
        m.add("Torso", block("wall2", w + A((0, 1.0, 0)), (0.46, 1.85, 0.46), 0.04, box=0.7) + lathe("roof", [(1.90, 0.38), (2.0, 0.40), (3.05, 0.02)], n=4, at=w, box=0.4) + block("g3", w + A((0, 1.45, -0.23)), (0.14, 0.42, 0.05), 0.03, box=0))
        for i in range(3):
            z = -0.25 + 0.45 * i
            m.add("Torso", limb("wall2", [t + A((s * 0.95, 0.15, z)), t + A((s * 0.88, 0.85, z)), t + A((s * 0.54, 1.25, z))], [(0.08, 0.10), (0.07, 0.09), (0.05, 0.06)], n=4, sq=0.6, box=0.1) + spike("trim", t + A((s * 0.90, 0.85, z)), t + A((s * 0.90, 1.35, z)), 0.07, n=4, box=0) + block(("g1", "g2", "g3")[i], t + A((s * 0.53, 0.82, z + 0.20)), (0.05, 0.62, 0.17), 0.03, box=0))
    r0 = t + A((0, 1.12, -0.86))
    m.add("Torso", ring("trim", r0, 0.33, 0.05, n=12, axis=(0, 0, 1), box=0.2) + lathe("g2", [(0, 0.30), (0.03, 0.28)], n=10, R=rotm("x", -90), at=r0, box=0))
    for i in range(6):
        a = 60 * i
        m.add("Torso", gem(("g1", "g3")[i % 2], r0 + A((sn(a) * 0.18, cs(a) * 0.18, -0.05)), 0.07, 0.14, 0.03, n=4, R=rotm("z", -a), box=0))
    m.add("Torso", plate("dark", [(-0.17, 0), (0.17, 0), (0.17, 0.32), (0, 0.48), (-0.17, 0.32)], t + A((0, 0.22, -0.86)), (1, 0, 0), (0, 1, 0), 0.02, 0.01, box=0))
    b = t + A((0, 2.0, 0.55))
    for s in (1, -1):
        for z in (0.20, -0.20):
            m.add("Torso", limb("wall2", [b + A((s * 0.20, 0, z)), b + A((s * 0.20, 0.85, z))], 0.06, n=4, box=0.1))
    m.add("Torso", lathe("roof", [(0.82, 0.38), (0.92, 0.40), (2.35, 0.02)], n=4, at=b, box=0.6) + spike("trim", b + A((0, 2.25, 0)), b + A((0, 2.85, 0)), 0.05, n=4, box=0))
    q = b + A((0, 0.82, 0))
    m.joint("Sway1", "Torso", q)
    m.add("Sway1", lathe("trim", [(-0.55, 0.22), (-0.48, 0.20), (-0.25, 0.13), (-0.08, 0.10), (0, 0.03)], n=8, at=q, box=0.4))
    return m

"""
MONSTER KIT, THE HEADS (BitLeveling): each builds on m's "Head" joint (and a "Jaw" where it bites),
its neck end at `c` (m.F["head"] if not given), r its half height. Leaves F["crown"], F["face"],
F["headc"] for helms, hats and crowns.
"""
import math

import numpy as np

from mk_core import *  # noqa: F401,F403
from mk_core import A, G
from mk_gear import skull  # noqa: F401


def _at(m, c, r, J, dy=0.75, dz=-0.12):
    c = m.F["head"] if c is None else A(c)
    r = r or m.F["hr"]
    h = c + A((0, r * dy, r * dz))
    if J == "Head":
        m.F.update(headc=h, crown=h + A((0, r * 0.85, 0.05 * r)), face=h + A((0, 0, -r)), headr=r)
    return c, r, h


def ear(slot, inner, base, tip, w, back=0.15, notch=False, tone=1.0):
    """a leaf of an ear from base to tip (a right one), its hollow toward the front"""
    b, t = A(base), A(tip)
    d = t - b
    L = float(np.linalg.norm(d))
    v = unit(d)
    u = unit(np.cross(v, A((0, 0, -1))))  # (up its edge)
    o = [(-w * 0.32, 0), (w * 0.34, 0), (w * 0.55, L * 0.28), (w * 0.38, L * 0.62), (0, L), (-w * 0.40, L * 0.55), (-w * 0.52, L * 0.24)]
    if notch:
        o.insert(4, (w * 0.12, L * 0.66))
        o.insert(5, (w * 0.26, L * 0.76))
    g = plate(slot, o, b, u, v, 0.05 * w / 0.3, w * 0.12, box=0.35, tone=tone)
    n = np.cross(u, v)
    s = -1 if n[2] > 0 else 1
    o2 = [(p[0] * 0.58, L * 0.08 + p[1] * 0.74) for p in o if p not in ((-w * 0.32, 0), (w * 0.34, 0))]
    o2 += [(-w * 0.12, L * 0.06)]
    return g + plate(inner, o2, b + n * s * 0.045 * w / 0.3, u, v, 0.022 * w / 0.3, 0.02, box=0)


def goblin(m, c=None, r=None, J="Head", ears=1.0, nose=1.0, jaw=True, slot="skin", inner="skin2", eslant=16, tusks=1.0, brow=1.0, wide=1.0, notch=False):
    c, r, h = _at(m, c, r, J)
    k = r
    g = blob(slot, h + A((0, 0.10 * k, 0.08 * k)), (k * 0.92 * wide, k * 0.80, k * 0.90), seg=(6, 10), k=2.5)
    g = g + blob(slot, h + A((0, -0.18 * k, -0.42 * k)), (k * 0.74 * wide, k * 0.44, k * 0.58), seg=(4, 8), k=2.8, box=0.3)
    # the brow, angry
    for s in (1, -1):
        g = g + limb(slot, [h + A((s * 0.04 * k, 0.14 * k, -0.92 * k)), h + A((s * 0.42 * k * wide, 0.26 * k * brow, -0.88 * k)), h + A((s * 0.80 * k * wide, 0.36 * k, -0.50 * k))], [0.12 * k, 0.17 * k, 0.09 * k], n=6, box=0, tone=0.96)
        g = g + blob(slot, h + A((s * 0.52 * k * wide, -0.16 * k, -0.70 * k)), (0.24 * k, 0.17 * k, 0.24 * k), seg=(4, 6), box=0, tone=1.06)  # cheek
    g = g + eyes(h + A((0.36 * k * wide, 0.06 * k, -0.86 * k)), 0.36 * k, 0.30 * k, eslant, pupil="dark")
    # a long hooked nose
    n = nose
    g = g + limb(slot, [h + A((0, 0.12 * k, -0.86 * k)), h + A((0, -0.04 * k, -1.16 * k * (0.7 + 0.3 * n))), h + A((0, -0.28 * k, -1.34 * k * (0.7 + 0.3 * n)))], [(0.11 * k, 0.12 * k), (0.15 * k, 0.17 * k), (0.12 * k * n, 0.11 * k)], n=6, cap=(0.2, 0.7), tone=1.08, box=0.1)
    for s in (1, -1):
        g = g + blob(slot, h + A((s * 0.13 * k, -0.24 * k, -1.08 * k)), (0.10 * k, 0.09 * k, 0.11 * k), seg=(4, 5), box=0, tone=1.02)
    L = 1.45 * k * ears
    e = ear(slot, inner, h + A((0.76 * k * wide, 0.10 * k, 0.05 * k)), h + A((0.76 * k * wide + L * 0.92, 0.42 * k + L * 0.18, 0.40 * k)), 0.62 * k, notch=notch)
    g = g + e + e.mirror()
    m.add(J, g)
    # the jaw, toothy
    jw = "Jaw" + J[4:]
    jp = h + A((0, -0.42 * k, 0.10 * k))
    if jaw:
        m.joint(jw, J, jp)
    else:
        jw = J
    q = blob(slot, h + A((0, -0.56 * k, -0.40 * k)), (0.66 * k * wide, 0.24 * k, 0.60 * k), seg=(4, 9), k=2.8, tone=0.94, box=0.2)
    q = q + blob("dark", h + A((0, -0.42 * k, -0.46 * k)), (0.56 * k * wide, 0.10 * k, 0.50 * k), seg=(3, 8), k=3, box=0)
    arc = [h + A((s * 0.52 * k * wide * math.sin(math.radians(a)) / 1.0, -0.42 * k, -0.42 * k - 0.52 * k * math.cos(math.radians(a)))) for s, a in ((1, -70), (1, -42), (1, -14), (1, 14), (1, 42), (1, 70))]
    q = q + teeth("bone", arc, (0, 1, 0), 0.17 * k, 0.065 * k, 6)
    if tusks:
        t = spike("bone", h + A((0.40 * k * wide, -0.48 * k, -0.80 * k)), h + A((0.52 * k * wide, -0.02 * k - 0.1 * k * (1 - tusks), -0.98 * k)), 0.11 * k * tusks, n=5, bend=(0.06 * k, -0.05 * k, -0.08 * k), box=0)
        q = q + t + t.mirror()
    m.add(jw, q)
    up_ = [h + A((0.50 * k * wide * math.sin(math.radians(a)), -0.32 * k, -0.44 * k - 0.50 * k * math.cos(math.radians(a)))) for a in (-60, -30, 0, 30, 60)]
    m.add(J, teeth("bone", up_, (0, -1, 0), 0.13 * k, 0.06 * k, 5))
    return m


def brute(m, c=None, r=None, J="Head", slot="skin", tusks=1.0, ears=0.5, horn_=None, nose="flat", brow=1.0, jawk=1.0, snarl=True, eslant=14, wide=1.0, topknot=None, eyek=1.0):
    """orcs, ogres, trolls: a low skull, a shelf of a brow, a great jaw with tusks"""
    c, r, h = _at(m, c, r, J, 0.62, -0.22)
    k = r
    g = blob(slot, h + A((0, 0.12 * k, 0.12 * k)), (k * 0.86 * wide, k * 0.86, k * 0.92), seg=(6, 10), k=2.7)
    g = g + limb(slot, [h + A((-0.80 * k * wide, 0.24 * k, -0.46 * k)), h + A((-0.40 * k * wide, 0.24 * k * brow, -0.86 * k)), h + A((0, 0.16 * k, -0.92 * k)), h + A((0.40 * k * wide, 0.24 * k * brow, -0.86 * k)), h + A((0.80 * k * wide, 0.24 * k, -0.46 * k))], [0.12 * k, 0.19 * k, 0.15 * k, 0.19 * k, 0.12 * k], n=6, ref=(0, 1, 0), box=0, tone=0.95)
    for s in (1, -1):
        g = g + blob(slot, h + A((s * 0.52 * k * wide, -0.18 * k, -0.64 * k)), (0.28 * k, 0.20 * k, 0.30 * k), seg=(4, 7), box=0, tone=1.05)
    g = g + eyes(h + A((0.36 * k * wide, 0.04 * k, -0.84 * k)), 0.30 * k * eyek, 0.22 * k * eyek, eslant)
    if nose == "flat":
        g = g + blob(slot, h + A((0, -0.10 * k, -0.92 * k)), (0.24 * k, 0.15 * k, 0.17 * k), seg=(4, 7), k=2.8, tone=1.06, box=0)
        for s in (1, -1):
            g = g + blob("dark", h + A((s * 0.11 * k, -0.13 * k, -1.05 * k)), (0.06 * k, 0.05 * k, 0.05 * k), seg=(4, 5), box=0)
    elif nose == "long":
        g = g + limb(slot, [h + A((0, 0.10 * k, -0.88 * k)), h + A((0, -0.14 * k, -1.26 * k)), h + A((0, -0.52 * k, -1.36 * k))], [0.14 * k, 0.20 * k, 0.19 * k], n=7, cap=(0.2, 0.8), tone=1.06, box=0.1)
    if ears:
        e = ear(slot, "skin2", h + A((0.80 * k * wide, 0.02 * k, 0.10 * k)), h + A((0.80 * k * wide + ears * k, 0.22 * k + 0.3 * ears * k, 0.42 * k)), 0.42 * k)
        g = g + e + e.mirror()
    m.add(J, g)
    jw = "Jaw" + J[4:]
    m.joint(jw, J, h + A((0, -0.34 * k, 0.12 * k)))
    q = blob(slot, h + A((0, -0.50 * k, -0.38 * k)), (0.80 * k * wide * jawk, 0.34 * k * jawk, 0.68 * k * jawk), seg=(5, 9), k=3.2, tone=0.96, box=0.4)
    q = q + blob("dark", h + A((0, -0.27 * k, -0.48 * k)), (0.60 * k * wide * jawk, 0.12 * k, 0.56 * k), seg=(3, 8), k=3, box=0)
    f = -0.34 * k - 0.62 * k * jawk
    for i in range(5):
        x = (i - 2) * 0.17 * k
        q = q + spike("bone", h + A((x, -0.28 * k, f + 0.1 * k)), h + A((x, -0.12 * k, f + 0.07 * k)), 0.07 * k, n=4, box=0)
    if tusks:
        t = horn("bone", [h + A((0.42 * k * wide, -0.34 * k, f + 0.1 * k)), h + A((0.58 * k * wide, -0.16 * k, f - 0.10 * k)), h + A((0.60 * k * wide, 0.12 * k + 0.22 * k * tusks, f - 0.06 * k))], 0.13 * k * (0.6 + 0.4 * tusks), n=5, mid=1, box=0.1)
        q = q + t + t.mirror()
    m.add(jw, q)
    return m


def human(m, c=None, r=None, J="Head", slot="skin", ears=0.0, eslant=8, hair=None, style="long", chin=1.0, beard=None, brow=0.5, eyeh=0.17, wide=1.0):
    """elves, giants, dwarves, demons: planes of a face, no small detail"""
    c, r, h = _at(m, c, r, J, 0.85, -0.10)
    k = r
    g = blob(slot, h + A((0, 0.14 * k, 0.06 * k)), (k * 0.76 * wide, k * 0.84, k * 0.86), seg=(6, 10), k=2.6)
    g = g + limb(slot, [h + A((0, -0.10 * k, -0.18 * k)), h + A((0, -0.80 * k * chin, -0.52 * k))], [(0.66 * k * wide, 0.62 * k), (0.28 * k * wide, 0.24 * k)], n=8, sq=0.35, cap=(0.2, 0.35), box=0.2)
    g = g + limb(slot, [h + A((0, 0.22 * k, -0.80 * k)), h + A((0, -0.16 * k, -1.0 * k)), h + A((0, -0.26 * k, -0.84 * k))], [0.07 * k, 0.11 * k, 0.08 * k], n=5, box=0, tone=1.08)
    for s in (1, -1):
        g = g + limb(hair or slot, [h + A((s * 0.10 * k, 0.24 * k, -0.86 * k)), h + A((s * 0.36 * k * wide, (0.30 + 0.1 * brow) * k, -0.80 * k)), h + A((s * 0.62 * k * wide, 0.28 * k, -0.52 * k))], [0.05 * k, 0.08 * k, 0.04 * k], n=5, box=0, tone=0.8)
    g = g + eyes(h + A((0.30 * k * wide, 0.10 * k, -0.79 * k)), 0.30 * k, eyeh * k, eslant)
    g = g + block("dark", h + A((0, -0.46 * k, -0.80 * k)), (0.32 * k, 0.05 * k, 0.06 * k), 0.01, box=0)
    if ears:
        e = ear(slot, "skin2", h + A((0.70 * k * wide, 0.0, 0.05 * k)), h + A((0.70 * k * wide + 0.62 * ears * k, 0.25 * k + 0.35 * ears * k, 0.35 * k + 0.5 * ears * k)), 0.32 * k)
        g = g + e + e.mirror()
    else:
        for s in (1, -1):
            g = g + blob(slot, h + A((s * 0.76 * k * wide, 0.02 * k, 0.05 * k)), (0.10 * k, 0.20 * k, 0.14 * k), seg=(4, 6), box=0)
    m.add(J, g)
    if hair:
        hairdo(m, h, k, hair, style, J, wide)
    if beard:
        beard_(m, h, k, beard, J, wide)
    return m


def hairdo(m, h, k, slot="hair", style="long", J="Head", wide=1.0):
    g = blob(slot, h + A((0, 0.30 * k, 0.16 * k)), (0.84 * k * wide, 0.80 * k, 0.88 * k), seg=(5, 10), k=2.5, flat=-0.25, box=0.6)
    if style == "long":
        for i in range(9):
            a = math.radians(20 + 140 * i / 8)
            o = A((math.cos(a) * 0.80 * k * wide, 0, math.sin(a) * 0.80 * k))
            b = h + A((0, 0.22 * k, 0.12 * k)) + o
            g = g + limb(slot, [b, b + A((o[0] * 0.15, -0.75 * k, 0.10 * k)), b + A((o[0] * 0.05, -1.75 * k - 0.35 * k * (i % 2), 0.16 * k))], [(0.24 * k, 0.12 * k), (0.21 * k, 0.12 * k), (0.03 * k, 0.03 * k)], n=5, sq=0, cap=(0.3, 0), box=0.15 if i in (1, 4, 7) else 0, tone=1.0 - 0.1 * (i % 2), ref=(1, 0, 0.01) if 2 < i < 6 else (0, 0, 1))
        for s in (1, -1):
            g = g + limb(slot, [h + A((s * 0.06 * k, 0.92 * k, -0.50 * k)), h + A((s * 0.52 * k * wide, 0.56 * k, -0.80 * k)), h + A((s * 0.76 * k * wide, -0.40 * k, -0.52 * k))], [(0.16 * k, 0.10 * k), (0.19 * k, 0.12 * k), (0.03 * k, 0.03 * k)], n=5, sq=0, cap=(0.2, 0), box=0)
    elif style == "topknot":
        g = g + band("trim", h + A((0, 1.12 * k, 0.22 * k)), 0.15 * k, 0.15 * k, 0.16 * k, 0.03, n=6, box=0)
        for i in range(5):
            g = g + tuft(slot, h + A((0, 1.12 * k, 0.22 * k)), (math.cos(i * 1.26) * 0.7, 1.0 - 0.2 * i, 0.8 + 0.2 * math.sin(i)), 0.95 * k, 0.34 * k, 0.5)
    elif style == "mohawk":
        g = G()
        for i in range(7):
            u = i / 6
            a = math.radians(-35 + 150 * u)
            p = h + A((0, 0.90 * k * math.cos(a) + 0.05 * k, -0.02 * k + 0.88 * k * math.sin(a)))
            d = A((0, math.cos(a) + 0.2, math.sin(a) + 0.35))
            g = g + tuft(slot, p - unit(d) * 0.1 * k, d, (0.85 - 0.35 * abs(u - 0.4)) * k, 0.36 * k, 0.1, thick=0.3, up=(1, 0, 0))
    elif style == "wild":
        for i in range(13):
            a = math.radians(-40 + 260 * i / 12 - 90 + 50)
            o = A((math.cos(a) * 0.80 * k * wide, 0, math.sin(a) * 0.82 * k))
            g = g + tuft(slot, h + A((0, (0.40 + 0.25 * (i % 2)) * k, 0.12 * k)) + o * 0.9, o + A((0, 0.25 * k * (1 if i % 2 else -1.2), 0.1)), (0.75 + 0.3 * (i % 3) / 2) * k, 0.42 * k, 0.45)
    m.add(J, g)


def beard_(m, h, k, slot="hair", J="Head", wide=1.0, L=1.5, braid=False):
    g = G()
    n = 7
    for i in range(n):
        a = -1 + 2 * i / (n - 1)
        b = h + A((a * 0.64 * k * wide, -0.30 * k - 0.26 * k * (1 - abs(a)), -0.44 * k - 0.40 * k * (1 - a * a)))
        ln = L * k * (0.65 + 0.45 * (1 - abs(a))) * (0.9 + 0.2 * (i % 2))
        g = g + limb(slot, [b, b + A((a * 0.05 * k, -ln * 0.5, -0.12 * k)), b + A((-a * 0.12 * k, -ln, 0.02))], [(0.21 * k, 0.17 * k), (0.21 * k, 0.17 * k), (0.03 * k, 0.03 * k)], n=6, sq=0.1, cap=(0.4, 0), box=0.3 if i in (1, 3, 5) else 0, tone=1.0 - 0.1 * (i % 2))
    for s in (1, -1):  # the moustache
        g = g + limb(slot, [h + A((s * 0.04 * k, -0.32 * k, -0.94 * k)), h + A((s * 0.34 * k, -0.42 * k, -0.90 * k)), h + A((s * 0.62 * k * wide, -0.78 * k, -0.66 * k))], [0.11 * k, 0.12 * k, 0.03 * k], n=5, cap=(0.3, 0), box=0, tone=1.08)
    if braid:
        for s in (1, -1):
            for q in range(3):
                g = g + blob(slot, h + A((s * 0.36 * k, -(1.1 + 0.26 * q) * k, -0.72 * k)), 0.13 * k, seg=(4, 6), box=0, tone=1.0 - 0.06 * (q % 2))
            g = g + band("trim", h + A((s * 0.36 * k, -1.95 * k, -0.72 * k)), 0.08 * k, 0.08 * k, 0.12 * k, 0.03, n=6, box=0)
    m.add(J, g)


def beast(m, c=None, r=None, J="Head", slot="skin", muzzle=1.0, mw=1.0, ears="wolf", eark=1.0, fangs=1.0, brow=1.0, nose="dark", low="skin2", eslant=22, tilt=0, open_=8, wide=1.0, eyek=1.0, cheek=None, teethn=5, jawslot=None):
    """a wolf's, bear's, cat's, rat's: skull, muzzle, a jaw that opens"""
    c, r, h = _at(m, c, r, J, 0.22, -0.45)
    k = r
    ml = 1.15 * k * muzzle
    g = limb(slot, [h + A((0, 0.0, 0.62 * k)), h + A((0, 0.10 * k, 0.10 * k)), h + A((0, 0.05 * k, -0.48 * k))], [(0.62 * k * wide, 0.66 * k), (0.80 * k * wide, 0.78 * k), (0.56 * k * wide, 0.54 * k)], n=9, sq=0.15, cap=(0.4, 0.3), box=1.0)
    mz = h + A((0, -0.06 * k, -0.52 * k))
    me = mz + A((0, -0.05 * k, -ml))
    g = g + limb(slot, [mz + A((0, 0.05 * k, 0.12 * k)), lerp(mz, me, 0.55) + A((0, 0.02 * k, 0)), me], [(0.44 * k * mw * wide, 0.36 * k), (0.33 * k * mw, 0.26 * k), (0.25 * k * mw, 0.20 * k)], n=8, sq=0.35, cap=(0.1, 0.5), box=0.8, tone=1.03)
    g = g + blob(nose, me + A((0, 0.10 * k, -0.10 * k)), (0.16 * k * mw, 0.11 * k, 0.11 * k), seg=(4, 6), k=2.8, box=0)
    for s in (1, -1):
        g = g + limb(slot, [h + A((s * 0.16 * k, 0.24 * k, -0.86 * k)), h + A((s * 0.42 * k * wide, 0.40 * k * brow, -0.62 * k)), h + A((s * 0.66 * k * wide, 0.42 * k, -0.18 * k))], [0.08 * k, 0.13 * k, 0.07 * k], n=5, box=0, tone=0.92)
        if cheek:
            for i in range(3):
                g = g + tuft(cheek, h + A((s * 0.66 * k * wide, (0.05 - 0.22 * i) * k, -0.05 * k + 0.1 * i * k)), (s * 0.7, -0.25 - 0.1 * i, 0.8), 0.72 * k, 0.32 * k, 0.15)
    g = g + eyes(h + A((0.42 * k * wide, 0.20 * k, -0.62 * k)), 0.32 * k * eyek, 0.22 * k * eyek, eslant, out=0.75)
    if ears == "wolf":
        e = ear(slot, "skin2", h + A((0.44 * k * wide, 0.62 * k, 0.12 * k)), h + A((0.66 * k * wide, 0.62 * k + 0.90 * k * eark, 0.24 * k)), 0.52 * k)
        g = g + e + e.mirror()
    elif ears == "round":
        e = blob(slot, h + A((0.58 * k * wide, 0.68 * k, 0.16 * k)), (0.26 * k * eark, 0.28 * k * eark, 0.12 * k), seg=(4, 8), k=2.2, box=0.1) + blob("skin2", h + A((0.58 * k * wide, 0.68 * k, 0.07 * k)), (0.15 * k * eark, 0.17 * k * eark, 0.06 * k), seg=(4, 7), box=0)
        g = g + e + e.mirror()
    elif ears == "big":
        e = blob(slot, h + A((0.72 * k * wide, 0.72 * k, 0.22 * k)), (0.46 * k * eark, 0.50 * k * eark, 0.09 * k), seg=(4, 9), k=2.2, box=0.2, R=euler(y=-20, z=-20)) + blob("skin2", h + A((0.70 * k * wide, 0.71 * k, 0.13 * k)), (0.32 * k * eark, 0.36 * k * eark, 0.05 * k), seg=(4, 8), box=0, R=euler(y=-20, z=-20))
        g = g + e + e.mirror()
    elif ears == "back":
        e = ear(slot, "skin2", h + A((0.60 * k * wide, 0.42 * k, 0.30 * k)), h + A((1.15 * k * wide * eark, 0.70 * k, 0.95 * k * eark)), 0.42 * k)
        g = g + e + e.mirror()
    # the upper teeth
    if fangs:
        for s in (1, -1):
            g = g + spike("bone", me + A((s * 0.17 * k * mw, -0.10 * k, 0.08 * k)), me + A((s * 0.18 * k * mw, -0.10 * k - 0.32 * k * fangs, 0.04 * k)), 0.075 * k * (0.7 + 0.3 * fangs), n=4, box=0)
            g = g + teeth("bone", [me + A((s * 0.22 * k * mw, -0.14 * k, 0.22 * k)), mz + A((s * 0.36 * k * mw, -0.22 * k, -0.05 * k))], (0, -1, 0), 0.13 * k, 0.05 * k, teethn)
    m.add(J, g)
    jw = "Jaw" + J[4:]
    jp = h + A((0, -0.28 * k, -0.12 * k))
    m.joint(jw, J, jp)
    R = rotm("x", -open_)
    ja = mz + A((0, -0.34 * k, 0.05 * k)) - jp
    jb = me + A((0, -0.25 * k, 0.10 * k)) - jp
    q = limb(jawslot or low or slot, [A((0, 0, 0.05 * k)), ja, jb], [(0.46 * k * mw * wide, 0.18 * k), (0.34 * k * mw, 0.15 * k), (0.20 * k * mw, 0.10 * k)], n=7, sq=0.35, cap=(0.2, 0.5), box=0.6, tone=0.95)
    q = q + limb("gum", [ja + A((0, 0.10 * k, 0.05 * k)), jb + A((0, 0.08 * k, 0.05 * k))], [(0.26 * k * mw, 0.05 * k), (0.13 * k * mw, 0.04 * k)], n=6, box=0)
    if fangs:
        for s in (1, -1):
            q = q + spike("bone", jb + A((s * 0.12 * k * mw, 0.05 * k, 0.06 * k)), jb + A((s * 0.15 * k * mw, 0.30 * k * fangs, -0.02 * k)), 0.06 * k, n=4, box=0)
            q = q + teeth("bone", [jb + A((s * 0.16 * k * mw, 0.05 * k, 0.16 * k)), ja + A((s * 0.30 * k * mw, 0.10 * k, 0.08 * k))], (0, 1, 0), 0.11 * k, 0.045 * k, max(3, teethn - 1))
    m.add(jw, q.turn(R).move(jp))
    m.F["muzzle"] = me
    return m


def bull(m, c=None, r=None, J="Head", slot="skin", low="skin2", horns=1.0, horn_=None, style="wide", ring_=True, mane=None, eslant=20, wide=1.0, muzzle=1.0, snap=None):
    """a bull's: a block of a brow, a long blunt muzzle, ears under the horns"""
    c, r, h = _at(m, c, r, J, 0.42, -0.42)
    k = r
    g = limb(slot, [h + A((0, -0.05 * k, 0.60 * k)), h + A((0, 0.10 * k, 0.05 * k)), h + A((0, 0.02 * k, -0.50 * k))], [(0.62 * k * wide, 0.70 * k), (0.78 * k * wide, 0.80 * k), (0.56 * k * wide, 0.58 * k)], n=9, sq=0.3, cap=(0.4, 0.2))
    mz = h + A((0, -0.10 * k, -0.50 * k))
    me = mz + A((0, -0.42 * k, -0.92 * k * muzzle))
    g = g + limb(slot, [mz, lerp(mz, me, 0.55), me], [(0.50 * k * wide, 0.46 * k), (0.40 * k * wide, 0.36 * k), (0.42 * k * wide, 0.32 * k)], n=8, sq=0.4, cap=(0, 0.25), tone=1.02)
    g = g + blob(low, me + A((0, 0.02 * k, -0.10 * k)), (0.45 * k * wide, 0.30 * k, 0.20 * k), seg=(5, 8), k=3, box=0)
    for s in (1, -1):
        g = g + blob("dark", me + A((s * 0.22 * k, 0.08 * k, -0.27 * k)), (0.10 * k, 0.08 * k, 0.06 * k), seg=(4, 6), box=0)
        g = g + limb(slot, [h + A((s * 0.10 * k, 0.30 * k, -0.80 * k)), h + A((s * 0.46 * k * wide, 0.40 * k, -0.62 * k)), h + A((s * 0.74 * k * wide, 0.34 * k, -0.18 * k))], [0.10 * k, 0.17 * k, 0.09 * k], n=6, box=0, tone=0.92)
        e = ear(slot, low, h + A((0.72 * k * wide, 0.16 * k, 0.16 * k)), h + A((1.40 * k * wide, -0.02 * k, 0.42 * k)), 0.40 * k)
        g = g + (e if s > 0 else e.mirror())
    g = g + eyes(h + A((0.48 * k * wide, 0.16 * k, -0.62 * k)), 0.32 * k, 0.21 * k, eslant, out=0.8)
    if ring_:
        g = g + ring("trim", me + A((0, -0.18 * k, -0.30 * k)), 0.17 * k, 0.045 * k, n=8, axis=(0, 0.35, 1), m=4)
    H = horns
    hs = horn_ or "horn"
    if style == "wide":
        p = [(0.50, 0.55, 0.05), (1.15, 0.72, 0.05), (1.72 * H, 1.15, -0.10), (1.78 * H, 1.15 + 0.85 * H, -0.42)]
    elif style == "fore":
        p = [(0.50, 0.55, 0.05), (1.12, 0.75, 0.0), (1.42 * H, 0.70, -0.65 * H), (1.10 * H, 0.95, -1.35 * H)]
    elif style == "up":
        p = [(0.46, 0.60, 0.05), (0.98, 1.00, 0.15), (1.12 * H, 1.60 * H, 0.10), (0.80 * H, 2.25 * H, -0.15)]
    else:  # down
        p = [(0.50, 0.55, 0.10), (1.20, 0.62, 0.25), (1.55 * H, 0.05, 0.15), (1.42 * H, -0.45 * H, -0.45)]
    p = [h + A((x * k * (wide if i == 0 else 1), y * k, z * k)) for i, (x, y, z) in enumerate(p)]
    q = horn(hs, p, 0.27 * k, 0.03, n=7, rings=0.10, mid=2, tip="bone" if hs != "bone" else None)
    q = q + band(low if horn_ else slot, p[0] + A((0.05 * k, 0.02, 0)), 0.29 * k, 0.29 * k, 0.16 * k, 0.03, R=basis(p[1] - p[0]), n=7, box=0, tone=0.85)
    if snap:  # (one horn breaks off once it is badly hurt: a jagged stump)
        whole, side = (q, 1) if snap == "R" else (q.mirror(), -1)
        g = g + (q.mirror() if snap == "R" else q)
        m.add(J, whole, until=2)
        b, e = p[0], lerp(p[0], p[1], 0.75)
        st = limb(hs, [b, e], [0.27 * k, 0.22 * k], n=7, sq=0, cap=(0, 0))
        for i in range(4):
            a = i * 1.57
            o = A((0, math.cos(a), math.sin(a))) * 0.13 * k
            st = st + spike("bone", e + o - A((0.05 * k, 0, 0)), e + o + A((0.16 + 0.10 * (i % 2), 0.05, 0)) * k, 0.10 * k, n=4, box=0)
        st = st + band(low, p[0] + A((0.05 * k, 0.02, 0)), 0.29 * k, 0.29 * k, 0.16 * k, 0.03, R=basis(p[1] - p[0]), n=7, box=0, tone=0.85)
        m.add(J, st if side > 0 else st.mirror(), phase=2)
    else:
        g = g + q + q.mirror()
    if mane:
        for i in range(6):
            g = g + tuft(mane, h + A((0, (0.86 - 0.04 * i) * k, (-0.45 + 0.24 * i) * k)), (0, 0.55, -0.5 + 0.35 * i), 0.62 * k, 0.50 * k, 0.2, up=(1, 0, 0))
        for s in (1, -1):
            for i in range(4):
                g = g + tuft(mane, h + A((s * 0.62 * k * wide, (0.40 - 0.28 * i) * k, 0.42 * k)), (s * 0.6, -0.4, 0.7), 0.95 * k, 0.46 * k, 0.25)
    m.add(J, g)
    jw = "Jaw" + J[4:]
    jp = h + A((0, -0.42 * k, -0.20 * k))
    m.joint(jw, J, jp)
    q = limb(slot, [jp, lerp(jp, me + A((0, -0.36 * k, 0.05 * k)), 0.5) - A((0, 0.05 * k, 0)), me + A((0, -0.36 * k, 0.05 * k))], [(0.42 * k * wide, 0.22 * k), (0.34 * k * wide, 0.18 * k), (0.30 * k * wide, 0.13 * k)], n=7, sq=0.4, cap=(0.2, 0.3), tone=0.93, box=0.4)
    for i in range(4):
        q = q + block("bone", me + A(((i - 1.5) * 0.12 * k, -0.24 * k, -0.02 * k)), (0.10 * k, 0.12 * k, 0.07 * k), 0.01, box=0)
    m.add(jw, q)
    m.F["muzzle"] = me
    return m

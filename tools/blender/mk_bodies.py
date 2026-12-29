"""
MONSTER KIT, THE BODIES (BitLeveling): the plans every family starts from. Each lays the joints
client/MonsterAnim turns and the flesh on them, and leaves m.F: where the hands, shoulders, belt,
crown... are, for what the kind wears.
"""
import math

import numpy as np

from mk_core import *  # noqa: F401,F403
from mk_core import A, G, UP


def hand(slot, c, r, claws=None, fingers=3, grip=True, clen=0.6, tone=1.0):
    """a right hand, curled round what it holds (the grip runs front to back and up)"""
    g = blob(slot, (0, 0, 0), (r * 0.62, r * 0.8, r * 0.9), seg=(4, 7), k=3, tone=tone, box=0.3)
    for i in range(fingers):
        z = (i - (fingers - 1) / 2) * r * 1.5 / fingers
        w = r * 0.72 / fingers + r * 0.06
        g = g + limb(slot, [(r * 0.35, -r * 0.45, z), (r * 0.12, -r * 1.12, z * 1.05), (-r * 0.38, -r * 1.0, z * 1.05)] if grip else [(r * 0.2, -r * 0.45, z), (r * 0.22, -r * 1.15, z * 1.15), (r * 0.05, -r * 1.65, z * 1.25)], [w * 1.1, w, w * 0.85], n=5, sq=0.3, box=0, tone=tone * 0.96)
        if claws:
            b = A((-r * 0.40, -r * 1.02, z * 1.05)) if grip else A((r * 0.05, -r * 1.65, z * 1.25))
            d = A((-0.6, -0.5, -0.4)) if grip else A((-0.35, -1, -0.35))
            g = g + spike(claws, b, b + unit(d) * r * clen * 1.6, w * 0.85, n=4, box=0)
    g = g + limb(slot, [(-r * 0.3, -r * 0.1, -r * 0.6), (-r * 0.62, -r * 0.6, -r * 0.86)], [r * 0.27, r * 0.22], n=5, sq=0.3, box=0, tone=tone)
    return g.move(A(c))


def foot(slot, x, z0, L, w, h, toes=3, claws=None, tone=1.0, kind="bare"):
    """a right foot under the ankle at (x, h, z0), its sole at 0"""
    if kind == "hoof":
        g = lathe(slot, [(0, w * 0.62), (h * 0.5, w * 0.56), (h * 0.95, w * 0.42)], n=7, sz=1.15, at=(x, 0, z0 - L * 0.1), tone=tone)
        return g + block("dark", (x, h * 0.3, z0 - L * 0.1 - w * 0.62), (0.05, h * 0.6, 0.06), 0.01, box=0)
    if kind == "boot":
        g = blob(slot, (x, 0, z0 - L * 0.22), (w * 0.60, h * 1.05, L * 0.62), seg=(5, 8), k=3.4, flat=0.0, tone=tone)
        return g + blob("dark", (x, 0, z0 - L * 0.22), (w * 0.67, h * 0.2, L * 0.68), seg=(3, 8), k=3.4, flat=0.0, tone=0.9, box=0)
    g = blob(slot, (x, 0, z0 - L * 0.12), (w * 0.52, h * 1.1, L * 0.5), seg=(5, 7), k=2.6, flat=0.0, tone=tone)
    for i in range(toes):
        a = (i - (toes - 1) / 2) / max(1, (toes - 1) / 2) if toes > 1 else 0
        tx = x + a * w * 0.42
        tz = z0 - L * 0.62 + abs(a) * L * 0.07
        g = g + blob(slot, (tx, h * 0.26, tz), (w * 0.64 / toes + 0.02, h * 0.34, L * 0.2), seg=(4, 6), k=2.8, box=0, tone=tone * 1.03)
        if claws:
            g = g + spike(claws, (tx, h * 0.3, tz - L * 0.12), (tx + a * 0.03, h * 0.03, tz - L * 0.40), w * 0.42 / toes, n=4, box=0)
    return g


BUILDS = {
    "slender": dict(leg=2.4, legw=0.46, tw=1.35, th=1.95, td=0.72, arm=2.25, armw=0.40, waist=0.70, neck=0.17, head=0.52, stance=0.27),
    "lean": dict(leg=1.65, legw=0.56, tw=1.5, th=1.65, td=0.92, arm=2.0, armw=0.46, waist=0.78, neck=0.2, head=0.72, stance=0.34),
    "normal": dict(leg=2.0, legw=0.80, tw=2.05, th=2.1, td=1.1, arm=2.2, armw=0.70, waist=0.80, neck=0.3, head=0.68, stance=0.5),
    "stocky": dict(leg=1.3, legw=0.86, tw=2.3, th=1.9, td=1.45, arm=1.9, armw=0.80, waist=0.98, neck=0.36, head=0.80, stance=0.56),
    "hulking": dict(leg=1.95, legw=1.08, tw=3.0, th=2.5, td=1.65, arm=2.95, armw=1.06, waist=0.86, neck=0.46, head=0.78, stance=0.72),
    "giant": dict(leg=2.7, legw=1.0, tw=2.6, th=2.7, td=1.45, arm=3.0, armw=0.92, waist=0.88, neck=0.4, head=0.70, stance=0.62),
    "skeletal": dict(leg=2.1, legw=0.30, tw=1.5, th=1.9, td=0.85, arm=2.2, armw=0.28, waist=0.5, neck=0.13, head=0.62, stance=0.36),
}


def biped(m, build="normal", skin="skin", belly="skin2", hunch=6, feet="bare", claws=None, fclaws=None, digi=False, gut=0.0, arms=True, legs=True, sleeve=None, legslot=None, footslot=None, torsoslot=None, handslot=None, pecs=True, armbend=0.0, armout=0.10, toes=3, fingers=3, flesh=True, headz=0.0, grip=True, elbows=True, knees=True, waist_=False, neck_=False, wrist=False, **over):
    P = dict(BUILDS[build])
    P.update(over)
    leg, legw, tw, th, td = P["leg"], P["legw"], P["tw"], P["th"], P["td"]
    arm, armw, wst, nk, hr, st = P["arm"], P["armw"], P["waist"], P["neck"], P["head"], P["stance"]
    ts, ls = torsoslot or skin, legslot or skin
    h = math.radians(hunch)
    hip = A((0, leg, 0))

    def spine(u):
        a = h * (0.35 + 0.65 * u)
        return hip + A((0, math.cos(a), -math.sin(a))) * th * u

    back = A((0, math.sin(h), math.cos(h)))
    chest, neck = spine(0.70), spine(1.0)
    m.joint("Torso", None, hip)
    CJ = "Torso"
    if waist_:  # (a boss's: the chest turns on the hips)
        CJ = "Chest"
        m.joint("Chest", "Torso", spine(0.34))
    if flesh:
        rr = [(tw * 0.36, td * 0.42), (tw * 0.40 * wst, td * (0.40 + gut * 0.5)), (tw * 0.50, td * 0.52), (tw * 0.40, td * 0.42)]
        pts = [hip - A((0, legw * 0.16, 0)), spine(0.36) - back * td * gut * 0.45, chest, spine(0.95)]
        t = limb(ts, pts, rr, n=10, sq=0.30, cap=(0.35, 0.5), mid=1)
        if belly and belly != ts:
            def bl(c, n, s):
                f = -n[2] * math.cos(h) - n[1] * math.sin(h) * 0.4
                return belly if n[2] < -0.52 and abs(c[0]) < tw * 0.30 and c[1] < neck[1] - th * 0.10 else s
            t = t.slot(bl)
        if waist_:
            m.add("Torso", limb(ts, [pts[0], spine(0.20) - back * td * gut * 0.3, spine(0.40) - back * td * gut * 0.2], [rr[0], (tw * 0.38 * (0.5 + 0.5 * wst), td * (0.42 + gut * 0.35)), (tw * 0.36 * wst, td * 0.38)], n=10, sq=0.30, cap=(0.35, 0.3)))
            t = limb(ts, [spine(0.26) - back * td * gut * 0.40, pts[1], chest, pts[3]], [(tw * 0.35 * wst, td * (0.36 + gut * 0.4)), rr[1], rr[2], rr[3]], n=10, sq=0.30, cap=(0.35, 0.5), mid=1)
            if belly and belly != ts:
                t = t.slot(bl)
        m.add(CJ, t)
        if pecs:
            for sd in (1, -1):
                m.add(CJ, blob(ts, chest + A((sd * tw * 0.235, th * 0.02, 0)) - back * td * 0.43, (tw * 0.25, th * 0.15, td * 0.15), seg=(4, 7), k=2.8, R=euler(x=-hunch, z=-sd * 8), tone=1.05, box=0))
                # (the great back muscles, and the slope up to the neck)
                m.add(CJ, blob(ts, spine(0.90) + A((sd * tw * 0.23, 0.0, 0)) + back * td * 0.08, (tw * 0.25, th * 0.15, td * 0.40), seg=(4, 7), k=2.4, R=euler(x=-hunch, z=sd * -14), box=0))
        m.add(CJ, limb(skin, [spine(0.92), neck + A((0, 0.12, -math.sin(h) * 0.16))], [(nk * 1.35, nk * 1.35), (nk, nk)], n=7, cap=(0, 0.2), box=0))
    # the head's joint, at the top of the neck
    hd = neck + A((0, 0.05, -0.10 * math.sin(h) - headz))
    if neck_:
        m.joint("Neck", CJ, spine(0.93))
        m.add("Neck", limb(skin, [spine(0.90), neck + A((0, 0.12, -math.sin(h) * 0.16))], [(nk * 1.30, nk * 1.30), (nk * 0.98, nk * 0.98)], n=7, cap=(0.2, 0.2), box=0.3))
    m.joint("Head", "Neck" if neck_ else CJ, hd)
    # the arms
    sh = spine(0.90) + A((tw * 0.5 + armw * 0.12, -armw * 0.02, 0)) + back * td * 0.02
    F = m.F
    F.update(chestJ=CJ, armJ="Arm", handJ="Arm", shinJ="Leg", P=P, hip=hip, chest=chest, neck=neck, head=hd, hr=hr, sh=sh, back=back, hunch=hunch, spine=spine, tw=tw, td=td, th=th, leg=leg, legw=legw, arm=arm, armw=armw, stance=st)
    if arms:
        m.jpair("Arm", CJ, sh - A((armw * 0.12, 0, 0)))
        fw = math.radians(armbend)
        el = sh + A((armout * 1.3 + armw * 0.10, -arm * 0.46, 0.05))
        wr = el + A((armout * 0.2, -arm * 0.40 * math.cos(fw), -arm * 0.40 * math.sin(fw) - 0.09))
        hc = wr + unit(wr - el) * armw * 0.42
        F.update(el=el, wr=wr, hand=hc, grip=hc + A((0, -armw * 0.55, -0.02)))
        a = sleeve or skin
        if flesh:
            up = limb(a, [sh + A((0, 0.02, 0)), lerp(sh, el, 0.5), el], [(armw * 0.60, armw * 0.62), (armw * 0.50, armw * 0.54), (armw * 0.40, armw * 0.42)], n=8, sq=0.22, cap=(0.6, 0.5))
            lo = limb(a, [el + unit(sh - el) * armw * 0.02, lerp(el, wr, 0.36), wr], [(armw * 0.39, armw * 0.41), (armw * 0.50, armw * 0.52), (armw * 0.33, armw * 0.35)], n=8, sq=0.22, cap=(0.6, 0.1))
            FJ = "Arm"
            if elbows:
                FJ = "Fore"
                m.jpair("Fore", "Arm*", el)
            m.pair("Arm", up)
            m.pair(FJ, lo)
            HJ = FJ
            if wrist:
                HJ = "Hand"
                m.jpair("Hand", FJ + "*", wr)
            F.update(armJ=FJ, handJ=HJ)
            m.pair(HJ, hand(handslot or skin, hc, armw * 0.62, claws, fingers, grip=grip or not claws))
    if legs:
        hp = A((st, leg + 0.02, 0))
        m.jpair("Leg", None, hp)
        fs = footslot or ls
        fh = max(0.16, legw * 0.42)
        if digi:
            kn = A((st + 0.05, leg * 0.60, -legw * 0.55))
            hk = A((st + 0.05, leg * 0.30, legw * 0.52))
            an = A((st + 0.05, fh * 0.9, -legw * 0.05))
            g0 = limb(ls, [hp, lerp(hp, kn, 0.45) + A((0.02, 0, -legw * 0.06)), kn], [(legw * 0.56, legw * 0.62), (legw * 0.60, legw * 0.72), (legw * 0.36, legw * 0.40)], n=8, cap=(0.4, 0.4))
            g = limb(ls, [kn + A((0, 0.05, 0.02)), hk], [(legw * 0.36, legw * 0.42), (legw * 0.24, legw * 0.26)], n=7, cap=(0.3, 0.5), box=0.6)
            g = g + limb(ls, [hk, an], [(legw * 0.24, legw * 0.25), (legw * 0.26, legw * 0.27)], n=7, cap=(0.4, 0.2), box=0.6)
            fz = an[2]
        else:
            kn = A((st + 0.04, leg * 0.50, -0.05))
            an = A((st + 0.05, fh * 0.9, 0.04))
            g0 = limb(ls, [hp, lerp(hp, kn, 0.45), kn], [(legw * 0.54, legw * 0.58), (legw * 0.55, legw * 0.62), (legw * 0.42, legw * 0.44)], n=8, sq=0.22, cap=(0.3, 0.5))
            g = limb(ls, [kn + A((0, 0.02, 0)), lerp(kn, an, 0.35) + A((0, 0, 0.04)), an], [(legw * 0.41, legw * 0.43), (legw * 0.45, legw * 0.50), (legw * 0.32, legw * 0.34)], n=8, sq=0.22, cap=(0.5, 0.1))
            fz = an[2]
        SJ = "Leg"
        if knees:
            SJ = "Shin"
            m.jpair("Shin", "Leg*", kn)
        F.update(knee=kn, ankle=an, shinJ=SJ)
        if flesh:
            m.pair("Leg", g0)
            m.pair(SJ, g)
            m.pair(SJ, foot(fs, an[0], fz, legw * (1.35 if feet != "hoof" else 1.0), legw * (0.95 if feet != "hoof" else 0.85), fh * (1.0 if feet != "hoof" else 1.5), toes, fclaws or claws, kind=feet))
    return m


def tail(m, parent, at, d, n=2, L=0.8, r=0.2, slot="skin", droop=0.25, tip=None, names=None, flat=1.0, spines=None, taper=0.62, up=0.0):
    """a chain behind: joints Tail, Tail2..., each a length L, narrowing"""
    p = A(at)
    d = unit(d)
    par = parent
    for i in range(n):
        nm = names[i] if names else ("Tail" if i == 0 else "Tail%d" % (i + 1))
        m.joint(nm, par, p)
        k = taper ** i
        q = p + d * L * (0.94 ** i)
        last = i == n - 1
        m.add(nm, limb(slot, [p - d * r * k * 0.3, lerp(p, q, 0.5) + A((0, 0.02, 0)), q], [(r * k, r * k * flat), (r * k * (1 + taper) / 2, r * k * flat * (1 + taper) / 2), (r * k * taper if not last else r * k * 0.12, (r * k * taper if not last else r * k * 0.12) * flat)], n=7, sq=0.1, cap=(0.3, 0.3 if not last else 0.0)))
        if spines:
            for j in range(3):
                b = lerp(p, q, 0.15 + j * 0.3) + A((0, r * k * flat * 0.85, 0))
                m.add(nm, spike(spines, b, b + A((0, 0.9, 0.5)) * r * k * 1.3, r * k * 0.42, n=4, flat=1.6, box=0))
        p = q
        d = unit(d + A((0, -droop if not up else up, 0)))
        par = nm
    if tip == "tuft":
        for i in range(6):
            m.add(par, tuft("hair", p - d * 0.1, d + A((math.cos(i), math.sin(i), 0)) * 0.35, L * 0.75, r * 1.0, 0.1))
    elif tip == "spade":
        R = basis(d, x=(1, 0, 0))
        m.add(par, plate(slot, [(0, -0.1), (r * 1.7, r * 0.7), (0, r * 3.4), (-r * 1.7, r * 0.7)], p - d * 0.05, R[:, 0], d, r * 0.24, r * 0.3, box=0.4))
    elif tip == "club":
        m.add(par, rock("horn", p, (r * 1.3, r * 1.2, r * 1.6), 3))
    F = m.F
    F["tailtip"], F["tailjoint"], F["taildir"] = p, par, d
    return m


# ── four-legged ──────────────────────────────────────────────────────────────
ANKLES = [False]  # (feet and hocks on joints of their own: mk_fam_mounts.on_feet)


def quad(m, L=2.5, W_=1.05, H=1.15, leg=1.25, legw=0.36, chest=1.0, hips=0.86, waist=0.74, neck=(0.5, 0.75), nr=0.40, slot="skin", belly="skin2", legslot=None, paw="paw", claws="claw", pawslot=None, hump=0.0, back=0.0, stance=0.36, rump=0.0, hock=0.24, front=1.0, tone=1.0, neckslot=None, thigh=1.0, forelen=1.0, knees=True):
    """Body (chest to hips), LegR1/L1 in front, LegR2/L2 behind; m.F.head: where the head's joint
    goes. H, W_: how deep and wide it is; leg: the belly's height; hump: raised at the shoulders."""
    y = leg + H * 0.42
    bc = A((0, y, 0))
    m.joint("Body", None, bc)
    zf, zb = -L * 0.36, L * 0.36
    path = [(0, y + 0.03 + back * 0.3, zb + L * 0.14 - rump * 0.05), (0, y + 0.05 + back, zb - L * 0.04), (0, y + 0.06 + back * 0.5, 0.05 * L), (0, y + hump * 0.35, zf + L * 0.05), (0, y + 0.04 + hump * 0.2, zf - L * 0.13)]
    rr = [(W_ * 0.33 * hips, H * 0.36 * hips), (W_ * 0.52 * hips, H * 0.54 * hips), (W_ * 0.50 * waist, H * 0.50 * waist), (W_ * 0.54 * chest, H * (0.56 + hump * 0.3) * chest), (W_ * 0.38 * chest, H * 0.42 * chest)]
    b = limb(slot, path, rr, n=10, sq=0.15, cap=(0.5, 0.5), mid=1, tone=tone)
    if belly and belly != slot:
        b = b.slot(lambda c, n, s: belly if n[1] < -0.35 else s)
    m.add("Body", b)

    def section(z):
        """the trunk at z: its middle's height, half width, half depth"""
        q = sorted(zip([p[2] for p in path], [p[1] for p in path], rr))
        z = max(q[0][0], min(q[-1][0], z))
        for a_, b_ in zip(q[:-1], q[1:]):
            if z <= b_[0]:
                u = (z - a_[0]) / max(1e-6, b_[0] - a_[0])
                return a_[1] + (b_[1] - a_[1]) * u, a_[2][0] + (b_[2][0] - a_[2][0]) * u, a_[2][1] + (b_[2][1] - a_[2][1]) * u

    m.F["section"] = section
    # the neck, up and ahead (it belongs to the body: the head turns on its end)
    n0 = A((0, y + H * 0.10 + hump * 0.25, zf - L * 0.06))
    n1 = n0 + A((0, neck[0], -neck[1]))
    m.add("Body", limb(neckslot or slot, [n0, lerp(n0, n1, 0.5) + A((0, 0.05, 0)), n1], [(nr * 1.32, nr * 1.5), (nr * 1.12, nr * 1.25), (nr * 0.95, nr * 1.0)], n=8, sq=0.1, cap=(0.2, 0.2), tone=tone, box=0.8))
    ls = legslot or slot
    # front legs: the shoulder, a straight foreleg, a big paw
    fx = W_ * stance * 1.05
    fy = y + H * 0.02
    m.jpair("Leg*1", "Body", (fx, fy, zf))
    fk = A((fx + 0.03, fy * 0.50, zf + 0.10))
    ff = A((fx + 0.03, 0.12, zf - 0.02))
    lw = legw
    g = blob(ls, (fx - 0.02, fy - 0.02, zf), (lw * 0.62, H * 0.40 * front, lw * 1.05), seg=(5, 7), k=2.4, box=0, tone=tone)
    g = g + limb(ls, [(fx, fy - H * 0.10, zf), fk], [(lw * 0.60 * front, lw * 0.80 * front), (lw * 0.46 * front, lw * 0.52 * front)], n=7, cap=(0.4, 0.5), tone=tone)
    if knees:
        m.jpair("Shin*1", "Leg*1", fk)
        m.pair("Leg*1", g)
        g = G()
    g = g + limb(ls, [fk, lerp(fk, ff, 0.45), ff], [(lw * 0.45 * front, lw * 0.51 * front), (lw * 0.40 * front, lw * 0.42 * front), (lw * 0.42, lw * 0.42)], n=7, cap=(0.5, 0.1), tone=tone)
    pw = _paw(paw, pawslot or ls, fx + 0.03, ff[2], lw * 1.12 * (0.5 + 0.5 * front), claws, tone)
    if ANKLES[0]:  # (a mount: its feet stay flat on the ground, client/RideModels)
        m.jpair("Paw*1", "Shin*1", (ff[0], 0.24, ff[2]))
        m.pair("Paw*1", pw)
    else:
        g = g + pw
    m.pair("Shin*1" if knees else "Leg*1", g)
    # back legs: a big thigh, the hock behind, the foot
    hx = W_ * stance * hips * 1.05
    hy = y + H * 0.04 + back * 0.7
    m.jpair("Leg*2", "Body", (hx, hy, zb))
    kn = A((hx + 0.05, hy * 0.58, zb - lw * 0.55))
    hk = A((hx + 0.04, hy * 0.34, zb + hock))
    ft = A((hx + 0.04, 0.12, zb + hock * 0.55))
    g = limb(ls, [(hx - 0.02, hy + H * 0.06, zb + 0.02), lerp((hx, hy, zb), kn, 0.55), kn], [(lw * 0.66 * thigh, lw * 1.05 * thigh), (lw * 0.66 * thigh, lw * 0.98 * thigh), (lw * 0.40, lw * 0.50)], n=8, cap=(0.5, 0.5), tone=tone)
    if knees:
        m.jpair("Shin*2", "Leg*2", kn)
        m.pair("Leg*2", g)
        g = G()
    g = g + limb(ls, [kn + A((0, 0.05, 0.03)), hk], [(lw * 0.42, lw * 0.52), (lw * 0.27, lw * 0.30)], n=6, cap=(0.3, 0.6), tone=tone, box=0.5)
    if ANKLES[0]:
        m.pair("Shin*2", g)
        m.jpair("Hock*2", "Shin*2", hk)
        m.jpair("Paw*2", "Hock*2", (ft[0], 0.24, ft[2]))
        m.pair("Hock*2", limb(ls, [hk, ft], [(lw * 0.30, lw * 0.34), (lw * 0.36, lw * 0.36)], n=6, cap=(0.6, 0.1), tone=tone, box=0.5))
        m.pair("Paw*2", _paw(paw, pawslot or ls, ft[0], ft[2], lw * 1.05, claws, tone))
        g = G()
    else:
        g = g + limb(ls, [hk, ft], [(lw * 0.28, lw * 0.32), (lw * 0.36, lw * 0.36)], n=6, cap=(0.5, 0.1), tone=tone, box=0.5)
        g = g + _paw(paw, pawslot or ls, ft[0], ft[2], lw * 1.05, claws, tone)
    m.pair("Shin*2" if knees else "Leg*2", g)
    m.joint("Head", "Body", n1)
    m.F.update(y=y, L=L, W=W_, H=H, zf=zf, zb=zb, head=n1, n0=n0, leg=leg, legw=legw, nr=nr, hump=hump, back=back,
               top=lambda z: y + (H * 0.52 if abs(z) < L * 0.4 else H * 0.4) * (chest if z < 0 else hips) + (hump * 0.45 if z < 0 else back * 0.8))
    m.F["tail"] = A((0, y + H * 0.26 * hips + back * 0.6, zb + L * 0.16))
    return m


def _paw(kind, slot, x, z, r, claws, tone=1.0):
    if kind == "hoof":
        g = lathe(slot if claws is None else claws, [(0, r * 0.62), (r * 0.36, r * 0.54), (r * 0.62, r * 0.36)], n=7, sz=1.15, at=(x, 0, z - r * 0.1), tone=tone)
        return g + block("dark", (x, r * 0.2, z - r * 0.72), (0.04, r * 0.42, 0.05), 0.01, box=0)
    g = blob(slot, (x, 0, z - r * 0.28), (r * 0.60, r * 0.62, r * 0.80), seg=(4, 8), k=2.8, flat=0.0, tone=tone, box=0.5)
    for i in (-1, 0, 1):
        g = g + blob(slot, (x + i * r * 0.36, r * 0.2, z - r * (0.98 - 0.12 * abs(i))), (r * 0.21, r * 0.24, r * 0.26), seg=(4, 6), k=2.6, tone=tone * 1.05, box=0)
        if claws:
            g = g + spike(claws, (x + i * r * 0.36, r * 0.22, z - r * (1.12 - 0.12 * abs(i))), (x + i * r * 0.40, r * 0.02, z - r * (1.42 - 0.12 * abs(i)) - (r * 0.15 if kind == "claw" else 0)), r * 0.10 * (1.4 if kind == "claw" else 1), n=4, box=0)
    return g


# ── wings: WingR/L on a body, opening to the side ────────────────────────────
def bat_wings(m, parent, at, span=3.0, chord=1.6, arm="skin", mem="wing", claw="claw", fold=0.0, r=0.10, up=0.35, sweep=0.25, fingers=3, rag=0.0, joint="Wing", back=0.0):
    at = A(at)
    m.jpair(joint, parent, tuple(at))
    el = at + A((span * 0.36, span * up * 0.72, span * 0.03 + back))
    wr = at + A((span * 0.62, span * up * 0.94, -span * 0.02 + back))
    g = limb(arm, [at, el, wr], [r * 1.35, r, r * 0.85], n=6, sq=0.1)
    g = g + spike(claw, wr, wr + A((0.02, r * 4.2, -r * 1.6)), r * 0.85, n=4, box=0)
    tips = []
    for i in range(fingers):
        u = i / max(1, fingers - 1)
        tp = at + A((span * (1.0 - 0.52 * u), span * up * (0.75 - 1.05 * u), chord * (0.35 + 0.65 * u) + sweep * span * 0.12 * (1 - u) + back))
        tips.append(tp)
        md = lerp(wr, tp, 0.5) + A((0, 0.08 * span * (1 - u * 0.5), 0))
        g = g + limb(arm, [wr, md, tp], [r * 0.6, r * 0.45, r * 0.15], n=5, sq=0, box=0.25)
    root = at + A((r, -span * 0.10, chord * 0.62 + back))
    # the skin between: scalloped, sagging
    ring_ = [at, el, wr, tips[0]]
    hem = []
    allp = tips + [root]
    for a, b in zip(allp[:-1], allp[1:]):
        q = lerp(lerp(a, b, 0.5), wr, 0.24 + rag * 0.25)
        hem += [q, b]
    fan = [tips[0]] + hem
    V, F_, = [wr, el, at], []
    V += fan
    for i in range(len(fan) - 1):
        F_.append([0, 3 + i, 4 + i])
    n_ = 3 + len(fan) - 1
    F_.append([0, n_, 1])
    F_.append([1, n_, 2])
    off = A((0, -0.03, 0.02))
    nv = len(V)
    VV = [p + off for p in V] + [p + off + A((0, -0.03, 0.0)) for p in V]
    FF = []
    TT = []
    for k, q in enumerate(F_):
        p = [VV[i] for i in q]
        nn = np.cross(p[1] - p[0], p[2] - p[0])
        qq = q if nn[1] + nn[2] * -0.4 > 0 else q[::-1]
        FF += [qq, [i + nv for i in qq[::-1]]]
        TT += [1.0 - 0.10 * (k % 2), 0.78]
    mg = G(VV, FF, [mem] * len(FF), TT)
    c1 = (at + wr + tips[0] + root) / 4
    dx = unit(tips[0] - at)
    dz = unit((tips[-1] + root) / 2 - (el + wr) / 2)
    up_ = unit(np.cross(dz, dx))
    dz = np.cross(dx, up_)
    mg.boxes = [((el + wr + (tips[-1] + root) / 2 * 2) / 4, np.stack([dx, up_, dz], 1), A((span * 0.62, 0.07, chord * 0.8)), mem, 1.0, "Block")]
    m.pair(joint, g + mg)
    m.F["wingtip"] = tips[0]
    return m


def feather_wings(m, parent, at, span=3.0, chord=1.3, slot="wing", tipslot="wing2", arm="skin", n=7, r=0.12, up=0.30, joint="Wing", rows=2, back=0.0):
    at = A(at)
    m.jpair(joint, parent, tuple(at))
    el = at + A((span * 0.34, span * up, span * 0.02 + back))
    wr = at + A((span * 0.62, span * up * 0.92, -0.03 * span + back))
    g = limb(arm, [at, el, wr], [r * 1.5, r * 1.15, r * 0.8], n=6, sq=0.1)
    g = g + limb(slot, [at + A((0.05, 0.02, 0)), el + A((0, 0.02, 0.05)), wr], [(r * 1.6, r * 1.9), (r * 1.4, r * 1.8), (r * 0.7, r * 1.0)], n=6, sq=0, box=0.5, tone=1.06)
    for k in range(n):
        u = k / (n - 1)
        b = lerp(lerp(at, el, min(1, u * 2)), wr, max(0, u * 2 - 1)) + A((0, 0, 0.05))
        d = unit(A((0.12 + 1.5 * u ** 2.2, -0.18 - 0.1 * u + up * u * 0.5, 1.05 - 0.75 * u)))
        L = chord * (0.75 + 0.55 * math.sin(math.pi * (0.25 + 0.6 * u)))
        w = span * 0.95 / n
        g = g + _feather(slot, tipslot, b, d, L, w)
        if rows > 1 and k < n - 1:
            g = g + _feather(slot, slot, b + A((0, 0.07, -0.02)), d, L * 0.52, w * 0.95, 1.06)
    c1 = at + A((span * 0.42, span * up * 0.45, chord * 0.45 + back))
    g.boxes = [b for b in g.boxes if b[4] >= 0.5]
    g.boxes.append((c1, basis((0, 1, 0)) @ rotm("z", math.degrees(math.atan(up * 0.8))), A((span * 0.78, 0.09, chord * 0.85)), slot, 1.0, "Block"))
    m.pair(joint, g)
    m.F["wingtip"] = at + A((span, span * up, 0.2))
    return m


def _feather(slot, tip, b, d, L, w, tone=1.0):
    d = unit(d)
    s = unit(np.cross(d, UP))
    n = np.cross(s, d)
    V = [b - s * w * 0.35, b + s * w * 0.35, b + d * L * 0.66 + s * w * 0.5, b + d * L, b + d * L * 0.70 - s * w * 0.5, b + d * L * 0.6 + n * w * 0.12]
    F_ = [[0, 5, 1], [1, 5, 2], [2, 5, 3], [3, 5, 4], [4, 5, 0]]
    S = [slot, slot, tip, tip, slot]
    T = [1.0, 0.95, 1.0, 1.08, 1.05]
    F2 = [[1, 2, 3, 4, 0]]
    g = G([A(p) for p in V], F_ + F2, S + [slot], [t * tone for t in T] + [0.7 * tone])
    v = np.array(V)
    if np.cross(v[5] - v[0], v[1] - v[0]) @ n < 0:
        g.f = [q[::-1] for q in g.f[:5]] + [g.f[5]]
    if np.cross(v[2] - v[1], v[3] - v[1]) @ n > 0:
        g.f[5] = g.f[5][::-1]
    return g


# ── insects' and spiders' legs ───────────────────────────────────────────────
def bug_leg(m, name, parent, at, out, knee, ft, r=0.09, slot="skin", tip="claw", hair=None, joint2=None):
    """a right leg: at the body, out to the coxa, up to the knee, down to the foot on the ground"""
    at, knee, ft = A(at), A(knee), A(ft)
    m.jpair(name, parent, tuple(at))
    g = limb(slot, [at - A((r, 0, 0)), lerp(at, knee, 0.55), knee], [r * 1.0, r * 1.25, r * 0.8], n=6, sq=0.1, cap=(0.3, 0.5))
    kk = lerp(knee, ft, 0.55) + unit(A((1, 0, 0))) * 0.03
    g = g + limb(slot, [knee, lerp(knee, ft, 0.25), kk], [r * 0.85, r * 0.95, r * 0.5], n=6, sq=0.1, cap=(0.5, 0.2), box=0.8, tone=0.95)
    g = g + spike(tip, kk - (ft - kk) * 0.05, ft, r * 0.5, n=5, box=0.4)
    g = g + blob(joint2 or slot, knee, r * 1.15, seg=(4, 6), box=0, tone=1.1)
    if hair:
        for i in range(4):
            p = lerp(at, knee, 0.25 + i * 0.22)
            g = g + spike(hair, p + A((0, r, 0)), p + A((0.05, r * 3.2, 0.03 * (-1) ** i)), r * 0.28, n=3, box=0)
        for i in range(3):
            p = lerp(knee, ft, 0.15 + i * 0.2)
            g = g + spike(hair, p + A((r * 0.6, 0, 0)), p + A((r * 2.8, 0.05, 0)), r * 0.25, n=3, box=0)
    m.pair(name, g)
    return m

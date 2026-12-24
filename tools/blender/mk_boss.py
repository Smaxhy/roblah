"""
MONSTER KIT, THE BOSSES' TOOLS (BitLeveling): what the named bosses are made with (mk_fam_boss*.py).
A boss is a body (its kind's, or one of its own), other proportions, what makes it itself, and what
shows from far away once it is badly hurt: pieces that break off (until=2) and what breaks out (phase=2).
"""
import math
import random

import numpy as np

from mk_core import *  # noqa: F401,F403
from mk_core import A, G
import mk_core as K
import mk_gear as X
import mk_paint as Q
import mk_wear as W
import mk_kinds as mk
from mk_fam_folk1 import hold, off  # noqa: F401

sn, cs = lambda d: math.sin(math.radians(d)), lambda d: math.cos(math.radians(d))


def body(k, kind=None, over=None, **slots):
    """the kind's own body in the boss's colours; over: knobs of its row's b"""
    row = dict(k, id=kind or k["boss"]["kind"])
    if kind and kind != k["boss"]["kind"]:
        r = mk.KINDS[kind]
        row.update(b=r.get("b"), fam=r["fam"])
    if over:
        row["b"] = dict(row.get("b") or {}, **over)
    m = mk.DESIGNS[row["id"]](row)
    m.id, m.kind = k["id"], k
    m.slots.update(slots)
    return m


def pal(m, **slots):
    m.slots.update(slots)
    return m


def drop(m, side="RL"):
    """what it holds, put down"""
    held = [id(q) for s, q in m.F.get("held", []) if s in side]
    m.pieces = [p for p in m.pieces if id(p[1]) not in held]
    m.F["held"] = [h for h in m.F.get("held", []) if h[0] not in side]
    return m


def bare(m, *joints):
    """no gear on these joints (all of them, if none is named)"""
    m.pieces = [p for p in m.pieces if not (p[4] and (not joints or p[0] in joints))]
    return m


def kids(m, j):
    out = [j]
    for n in m.order:
        if m.joints[n]["parent"] in out and n not in out:
            out.append(n)
    return out


def remap(m, fn):
    """each piece through fn(joint, G) -> G, what it holds still known as that"""
    new_ = {}
    out = []
    for n, g, r, p, e in m.pieces:
        q = fn(n, g)
        new_[id(g)] = q
        out.append((n, q, r, p, e))
    m.F["held"] = [(s, new_[id(g)]) for s, g in m.F.get("held", []) if id(g) in new_]
    m.pieces = out


ARM = ("sh", "el", "wr", "hand", "grip")
HEAD = ("headc", "crown", "face", "hr")


def grow(m, j, s, y=None):
    """a joint and all that hangs from it, s times as big about its own pivot ("Arm*": both)"""
    if "*" in j:
        grow(m, j.replace("*", "L"), s, y)
        return grow(m, j.replace("*", "R"), s, y)
    at = A(m.joints[j]["at"])
    v = A((s, s if y is None else y, s))
    f = lambda p: (A(p) - at) * v + at  # noqa: E731
    L = kids(m, j)
    remap(m, lambda n, g: g.scale(*v, at=at) if n in L else g)
    for n in L:
        m.joints[n]["at"] = f(m.joints[n]["at"])
    F = m.F
    if j in ("ArmR", "ForeR"):
        for q in ARM[(0 if j == "ArmR" else 1):]:
            if q in F:
                F[q] = f(F[q])
        if "armw" in F:
            F["armw"] *= s
        if "arm" in F:
            F["arm"] *= s
    if j == "Head":
        for q in HEAD:
            if q in F and not isinstance(F[q], (int, float)):
                F[q] = f(F[q])
        for q in ("headr", "hr"):
            if q in F and isinstance(F[q], (int, float)):
                F[q] *= s
    return m


def legs(m, s):
    """longer or shorter legs, and all the rest lifted to them"""
    L = [n for n in m.order if n.startswith(("Leg", "Shin", "Foot"))]
    d = 0
    for n in L:
        if m.joints[n]["parent"] is None:
            d = max(d, float(m.joints[n]["at"][1]) * (s - 1))
    v = lambda p: A((p[0], p[1] * s, p[2]))  # noqa: E731
    up = A((0, d, 0))
    remap(m, lambda n, g: g.scale(1, s, 1) if n in L else g.move(up))
    for n in m.order:
        m.joints[n]["at"] = v(m.joints[n]["at"]) if n in L else m.joints[n]["at"] + up
    F = m.F
    for q, x in list(F.items()):
        if isinstance(x, np.ndarray) and x.shape == (3,) and q not in ("back", "knee", "ankle", "hip", "taildir"):
            F[q] = x + up
        elif q in ("knee", "ankle", "hip"):
            F[q] = v(x) if q != "hip" else x + up
    if "spine" in F:
        sp = F["spine"]
        F["spine"] = lambda u: sp(u) + up
    if "leg" in F:
        F["leg"] *= s
    return m


def broad(m, x=1.2, z=1.0, y=1.0, j=None):
    """the trunk alone wider or deeper; arms, wings and head move with its edge"""
    j = j or trunk(m)
    at = A(m.joints[j]["at"])
    v = A((x, y, z))
    f = lambda p: (A(p) - at) * v + at  # noqa: E731
    remap(m, lambda n, g: g.scale(x, y, z, at=at) if n == j else g)
    for c in [n for n in m.order if m.joints[n]["parent"] == j]:
        d = f(m.joints[c]["at"]) - m.joints[c]["at"]
        L = kids(m, c)
        remap(m, lambda n, g: g.move(d) if n in L else g)
        for n in L:
            m.joints[n]["at"] = m.joints[n]["at"] + d
        for q in (ARM if c == "ArmR" else HEAD if c == "Head" else ()):
            if q in m.F and isinstance(m.F[q], np.ndarray):
                m.F[q] = m.F[q] + d
    if "tw" in m.F:
        m.F["tw"] *= x
        m.F["td"] = m.F.get("td", 1) * z
    return m


# ── where things are ─────────────────────────────────────────────────────────
def trunk(m):
    return m.F.get("chestJ") or next(n for n in ("Torso", "Body", "Seg1", "Neck") if n in m.joints)


def headj(m):
    return "Head" if "Head" in m.joints else trunk(m)


def box(m, j, gear=False):
    b = [g.bounds() for n, g, r, p, e in m.pieces if n == j and p in (0, 10) and (gear or not e) and g.v]
    return np.min([q[0] for q in b], 0), np.max([q[1] for q in b], 0)


def mid(m, j=None):
    lo, hi = box(m, j or trunk(m))
    return (lo + hi) / 2


def skin(m, j, n, want, seed=1, apart=0.5, gear=True):
    """n places on what can be seen of a joint: (point, normal), the ones want(p, n) rates highest"""
    L = [g for q, g, r, p, e in m.pieces if q == j and p in (0, 10) and (gear or not e) and g.f and not any(s in m.clear for s in g.s)]
    C = []
    for g in L:
        ok = Q.seen(g, L)
        for f, o in zip(g.f, ok):
            if o:
                P = np.array([g.v[i] for i in f])
                a = np.linalg.norm(np.cross(P[1] - P[0], P[-1] - P[0]))
                if a > 0.004:
                    C.append((P.mean(0), unit(np.cross(P[1] - P[0], P[2] - P[0])), a))
    rng = random.Random(seed)
    C = [(want(p, nn) + rng.random() * 0.35, p, nn) for p, nn, a in C]
    C = [c for c in C if c[0] > 0]
    C.sort(key=lambda c: -c[0])
    out = []
    for w, p, nn in C:
        if all(np.linalg.norm(p - q[0]) > apart for q in out):
            out.append((p, nn))
            if len(out) >= n:
                break
    return out


BACK = lambda p, n: n[2] * 0.7 + n[1] * 0.6  # noqa: E731
FRONT = lambda p, n: -n[2] + 0.1 * n[1] - 0.2 * abs(n[0])  # noqa: E731
UPW = lambda p, n: n[1]  # noqa: E731
OUTW = lambda p, n: abs(n[0]) * 0.8 + n[1] * 0.5  # noqa: E731


def erupt(m, j, slot="glow", n=6, L=0.8, w=0.2, kind="crystal", want=BACK, seed=1, phase=2, apart=0.45, lean=(0, 0.6, 0.25), tip=None, vary=0.4):
    """things that break out of a body where it is seen from far off"""
    rng = random.Random(seed * 7 + 3)
    for i, (p, d) in enumerate(skin(m, j, n, want, seed, apart)):
        d = unit(d + A(lean) * A((1 if p[0] >= 0 else -1, 1, 1)))
        l_ = L * rng.uniform(1 - vary, 1 + vary * 0.6)
        s = slot if isinstance(slot, str) else slot[i % len(slot)]
        if kind == "crystal":
            g = gem(s, p + d * l_ * 0.38, w * l_ / L, l_, n=5, low=0.35, R=basis(d), box=0.3)
        elif kind == "spike":
            g = spike(s, p - d * 0.05, p + d * l_, w * 0.6, n=5, box=0.3)
        elif kind == "fire":
            g = X.fire(p, l_, w * 1.6, 3, lean=(d[0] * 0.3, 0, 0.35), seed=i)
        elif kind == "horn":
            g = horn(s, [p, p + d * l_ * 0.55 + A((0, 0, 0.04)), p + d * l_ * 0.85 + A((0, l_ * 0.32, 0))], w * 0.62, 0.02, n=5, mid=1, box=0.3)
        elif kind == "shroom":
            g = lathe("stem", [(0, w * 0.35), (l_ * 0.6, w * 0.25)], n=5, R=basis(d), at=p, box=0) + lathe(s, [(l_ * 0.5, w * 1.2), (l_ * 0.62, w * 1.15), (l_ * 0.95, w * 0.5), (l_, 0.02)], n=8, R=basis(d), at=p, box=0.3)
        elif kind == "tuft":
            g = tuft(s, p, d, l_, w * 1.5, 0.15, thick=0.4)
        elif kind == "arm":
            g = limb(s, [p, p + d * l_ * 0.5 + A((0.05, 0.1, 0)), p + d * l_], [w * 0.5, w * 0.4, 0.02], n=5, box=0.3)
        else:
            g = kind(p, d, l_, s)
        m.add(j, g, phase=phase, gear=True)
    return m


def cracks(m, j, slot="glow", n=5, L=1.0, w=0.075, want=FRONT, seed=1, phase=2, apart=0.5):
    """what burns inside shows: broken lines over the surface, from place to place"""
    P = skin(m, j, n * 5, lambda p, d: want(p, d) + 0.6, seed, apart * 0.42)
    rng = random.Random(seed)
    left = list(P)
    for i in range(n):
        if len(left) < 3:
            break
        path = [left.pop(0)]
        while len(path) < 4 and left:
            q = min(left, key=lambda c: np.linalg.norm(c[0] - path[-1][0]) + (1.5 if len(path) > 1 and (c[0] - path[-1][0]) @ (path[-1][0] - path[-2][0]) < 0 else 0) + rng.random() * 0.1)
            if np.linalg.norm(q[0] - path[-1][0]) > L * 0.75:
                break
            path.append(q)
            left = [c for c in left if c is not q]
        if len(path) < 2:
            continue
        pts = []
        for a, b in zip(path[:-1], path[1:]):
            pts.append(a[0] + a[1] * 0.02)
            pts.append((a[0] + b[0]) / 2 + (a[1] + b[1]) * 0.035 + A((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0)))
        pts.append(path[-1][0] + path[-1][1] * 0.02)
        r = [w * (0.5 + 0.7 * math.sin(math.pi * (q + 0.6) / (len(pts) + 0.4))) for q in range(len(pts))]
        m.add(j, limb(slot, pts, r, n=4, sq=0, box=0), phase=phase, gear=True)
    return m


def rage(m, slot="glow", fire=None, back="crystal", L=0.9, n=6, w=0.22, eyes_=True, crack=True, arms=True, seed=2):
    """the usual of phase 2: cracks over trunk and arms, a back that breaks open, eyes that burn"""
    t = trunk(m)
    s = float(np.linalg.norm(box(m, t)[1] - box(m, t)[0])) / 3.0
    if crack:
        cracks(m, t, slot, 5, 1.0 * s, 0.075 * max(1, s), FRONT, seed, apart=0.5 * s)
        if arms and "ArmR" in m.joints:
            for q in "RL":
                cracks(m, "Arm" + q, slot, 2, 0.8 * s, 0.065 * max(1, s), lambda p, d: -d[2] * 0.7 + abs(d[0]) * 0.6, seed + 1, apart=0.35 * s)
    if back:
        erupt(m, t, slot if back != "fire" else "flame", n, L * s, w * s, back, BACK, seed, apart=0.42 * s)
    if eyes_ and "headc" in m.F:
        c, r = m.F["headc"], m.F["headr"]
        for q in (1, -1):
            m.add(headj(m), spike(slot, c + A((q * 0.42 * r, 0.12 * r, -0.72 * r)), c + A((q * 1.05 * r, 0.75 * r, 0.25 * r)), 0.13 * r, n=4, flat=0.6, box=0), phase=2, gear=True)
    return m


# ── heads ────────────────────────────────────────────────────────────────────
def hr_(m):
    return m.F["headc"], m.F["headr"], headj(m)


def onhead(m, g, **o):
    """g made for a head of radius 1 at the middle of the world"""
    c, r, J = hr_(m)
    m.add(J, g.scale(r).move(c), gear=True, **o)
    return m


def crown_(m, slot="trim", gem_="glow", n=8, tall=0.7, y=0.55, k=1.0, style="point", w=0.16, lean=0.2, **o):
    """points | leaf | gothic | ice | flame | coral"""
    g = band(slot, (0, y, 0.05), 0.92 * k, 0.94 * k, 0.24, 0.05, n=max(8, n), sq=0.05, box=0.8) if style not in ("ice", "flame", "coral") else G()
    for i in range(n):
        a = 360 / n * i
        q = 1.3 if i == 0 else 1.0 if i % 2 == 0 else 0.72
        b = A((sn(a) * 0.95 * k, y + 0.06, -cs(a) * 0.97 * k + 0.05))
        d = A((sn(a) * lean, 1, -cs(a) * lean))
        L = tall * q
        if style == "point":
            g = g + spike(slot, b, b + d * L, w, n=4, box=0.1)
        elif style == "gothic":
            g = g + plate(slot, [(-w * 1.1, 0), (w * 1.1, 0), (w * 0.8, L * 0.55), (0, L), (-w * 0.8, L * 0.55)], b, (cs(a), 0, sn(a)), d, 0.04, 0.03, box=0.15)
        elif style == "leaf":
            g = g + tuft(slot, b, d + A((sn(a), 0, -cs(a))) * 0.35, L, w * 2.2, 0.1, up=(sn(a), 0, -cs(a)), thick=0.2)
        elif style == "ice":
            g = g + gem(slot, b + d * L * 0.4, w * 1.15, L * 1.2, n=5, low=0.35, R=basis(unit(d)), box=0.15)
        elif style == "flame":
            g = g + tuft(slot if i % 2 else "flame2", b, d, L * 1.2, w * 2.0, -0.15, thick=0.6)
        elif style == "coral":
            e = b + d * L * 0.6
            g = g + limb(slot, [b, e], [w * 0.6, w * 0.45], n=5, box=0.1)
            for s in (1, -1):
                g = g + limb(slot, [e, e + A((s * 0.18 * cs(a), L * 0.42, s * 0.18 * sn(a)))], [w * 0.42, w * 0.2], n=4, box=0)
        if gem_ and i % 2 == 0 and style in ("point", "gothic", "leaf"):
            g = g + gem(gem_, A((sn(a) * 1.0 * k, y, -cs(a) * 1.02 * k + 0.05)), 0.14, 0.2, 0.1, n=4, box=0)
    return onhead(m, g, **o)


def disc(m, slot="trim", r=1.6, y=0.4, z=0.75, rays=12, ray=0.5, t=0.07, core=None, joint="Head", spin=False, style="ray", raysl=None, **o):
    """a halo behind the head: ray | bare | thorn | leaf | petal | shard; spin: on a joint of its own"""
    c, hr, J = hr_(m)
    p = c + A((0, y * hr, z * hr))
    if spin:
        m.joint("Whirl1", J, p)
        J = "Whirl1"
    R = r * hr
    g = ring(slot, p, R, t * hr, n=max(16, rays), axis=(0, 0, 1), box=0.4)
    if core:
        g = g + lathe(core, [(0, R * 0.96), (0.03, R * 0.9)], n=max(12, rays), R=rotm("x", -90), at=p, box=0.4)
    raysl = raysl or slot
    for i in range(rays):
        a = 360 / rays * i
        d = A((sn(a), cs(a), 0))
        L = ray * hr * (1.0 if i % 2 == 0 else 0.62)
        if style == "ray":
            g = g + spike(raysl, p + d * R, p + d * (R + L), 0.13 * hr, n=4, flat=0.6, box=0.1)
        elif style == "petal":
            g = g + tuft(raysl, p + d * R * 0.9, d, L * 1.5, 0.42 * hr, 0.05, up=(0, 0, -1), thick=0.2)
        elif style == "shard":
            g = g + gem(raysl, p + d * (R + L * 0.55), 0.15 * hr, L * 1.4, 0.08 * hr, n=4, R=rotm("z", -a), box=0.1)
        elif style == "thorn":
            g = g + horn(raysl, [p + d * R, p + d * (R + L * 0.6) + A((-d[1], d[0], 0)) * L * 0.2, p + d * (R + L) + A((-d[1], d[0], 0)) * L * 0.55], 0.10 * hr, 0.01, n=4, mid=1, box=0.1)
    m.add(J, g, gear=True, **o)
    return m


def specs(m, slot="trim", glass=None, mono=False, y=0.12):
    g = G()
    for s in ((1,) if mono else (1, -1)):
        g = g + ring(slot, (s * 0.40, y, -1.02), 0.30, 0.045, n=9, axis=(0, 0, 1), box=0.1)
        if glass:
            g = g + lathe(glass, [(0, 0.27), (0.03, 0.24)], n=8, R=rotm("x", -90), at=(s * 0.40, y, -1.0), box=0)
        g = g + limb(slot, [(s * 0.70, y, -0.98), (s * 0.98, y + 0.05, -0.1)], 0.03, n=3, box=0)
    if not mono:
        g = g + limb(slot, [(-0.12, y + 0.04, -1.05), (0.12, y + 0.04, -1.05)], 0.035, n=3, box=0)
    else:
        g = g + limb(slot, [(0.66, y - 0.15, -0.98), (0.80, y - 0.7, -0.7), (0.72, y - 1.2, -0.5)], 0.02, n=3, box=0)
    return onhead(m, g)


def ramhorns(m, slot="horn", k=1.0, r=0.2, turns=1.1, out=0.55, y=0.45, z=0.1, **o):
    P, R_ = [], []
    n = int(10 * turns)
    for i in range(n + 1):
        u = i / n
        a = math.radians(100 - 360 * turns * u)
        q = 0.62 * k * (1 - 0.45 * u)
        P.append(A((0.62 + out * k * u, y - 0.42 * k + math.sin(a) * q, z + math.cos(a) * q)))
        R_.append((r * k * (1.05 - 0.92 * u), r * k * (1.2 - 1.05 * u)))
    g = limb(slot, P, R_, n=6, sq=0.15, box=0.9)
    return onhead(m, g + g.mirror(), **o)


def horns(m, pts, r=0.2, slot="horn", rings=0, n=6, **o):
    """a pair of horns through points given for a head of radius 1 (right side)"""
    g = horn(slot, pts, r, 0.02, n=n, mid=1, rings=rings, box=0.7)
    return onhead(m, g + g.mirror(), **o)


def beard(m, slot="hair", L=1.2, n=7, w=0.3, spread=0.75, up=-0.45, z=-0.85, flame=False, lean=0.0, **o):
    g = G()
    for i in range(n):
        u = -1 + 2 * i / (n - 1)
        b = A((u * spread, up + 0.18 * u * u, z + 0.35 * u * u))
        l_ = L * (1 - 0.42 * abs(u))
        s = slot if not flame else ("flame" if i % 2 else "flame2")
        g = g + tuft(s, b, (u * 0.25, -1, -0.12 + lean), l_, w, 0.05, up=(0, 0, -1), thick=0.5)
    return onhead(m, g, **o)


# ── what goes round, behind and above ────────────────────────────────────────
def orbit(m, n, r, fn, y=None, tilt=0.15, k0=1, parent=None, **o):
    """OrbN round the trunk's middle: fn(p, i, a) -> G"""
    j = parent or trunk(m)
    c = mid(m, j) if y is None else A((0, y, 0))
    for i in range(n):
        J = "Orb%d" % (i + k0)
        m.joint(J, j, c)
        a = 360 / n * i + 18
        m.add(J, fn(c + A((sn(a) * r, tilt * r * sn(a * 2 + 40), -cs(a) * r)), i, a), gear=True, **o)
    return m


def wings_(m, feathers, at=None, joint="Wing", parent=None, **o):
    """a pair of wings from strips: feathers = [(slot, dir, length, width, along)] from the root"""
    j = parent or trunk(m)
    lo, hi = box(m, j)
    at = A((0.25 * (hi[0] - lo[0]) * 0.5, lo[1] + (hi[1] - lo[1]) * 0.82, hi[2] - 0.12)) if at is None else A(at)
    if joint + "R" not in m.joints:
        m.jpair(joint, j, at)
    g = G()
    for s, d, L, w, along in feathers:
        d = unit(A(d))
        b = at + A(along)
        up = unit(np.cross(d, A((0, 0, 1))))
        g = g + plate(s, [(0, -w * 0.45), (L * 0.55, -w), (L * 0.92, -w * 0.55), (L, 0.02), (L * 0.80, w * 0.55), (0, w * 0.40)], b, d, up, 0.03, 0.04, box=0.5)
    m.pair(joint, g, gear=True, **o)
    return m


def fanwing(slots, n=7, L=2.6, w=0.26, a0=68, a1=-42, back=0.35, step=0.10):
    """the strips of a spread wing, first the highest"""
    out = []
    for i in range(n):
        a = a0 + (a1 - a0) * i / (n - 1)
        out.append((slots[i % len(slots)], (cs(a), sn(a), back), L * (1 - 0.32 * abs(i - n * 0.32) / n * 1.4), w, (0.05 * i * step * 10, -step * i * 0.5, 0.03 * i)))
    return out


def back(m, g, u=0.6, out=0.05, x=0.0, R=None, **o):
    """g (its +Z away from the back) hung on the back of a biped, or on the trunk's rear"""
    if "P" in m.F and "spine" in m.F and "hunch" in m.F:
        p = W.rear(m, u, 0, out) + A((x * m.F["tw"] * 0.5, 0, 0))
        Q_ = euler(x=-m.F["hunch"])
        g = g.turn(Q_ if R is None else Q_ @ R).move(p)
    else:
        lo, hi = box(m, trunk(m))
        g = (g if R is None else g.turn(R)).move(A((x * (hi[0] - lo[0]) * 0.5, lo[1] + (hi[1] - lo[1]) * u, hi[2] + out - 0.1)))
    m.add(trunk(m), g, gear=True, **o)
    return m


def mantle(m, slot="cloth", low=None, L=None, w=1.15, rag=0.2, trim="trim", y=None, z=None, **o):
    """a cloak for a trunk that has no spine to measure (golems, treants, beasts that stand)"""
    j = trunk(m)
    if "P" in m.F and "Cape" not in m.joints and "spine" in m.F:
        return W.cape(m, slot, L, w, rag, trim)
    lo, hi = box(m, j)
    W_ = (hi[0] - lo[0]) * 0.5 * w
    y = hi[1] - 0.12 * (hi[1] - lo[1]) if y is None else y
    z = (lo[2] + hi[2]) / 2 + (hi[2] - lo[2]) * 0.42 if z is None else z
    L = L or (y - 0.25)
    if "Cape" not in m.joints:
        m.joint("Cape", j, A((0, y, z)))
    m.add("Cape", cloth(slot, [A((x * W_, y - 0.10 * abs(x), z + 0.1 * (1 - abs(x)))) for x in (-1, -0.5, 0, 0.5, 1)], L, 0.30, rag, out=(0, 0, 1), trim=trim, trim_h=0.16, rows=3, box=1.0), gear=True, **o)
    return m


def shoulders(m, fn, k=1.0, **o):
    """fn(radius) -> G for a right shoulder at the origin; on both arms"""
    s = m.F.get("sh")
    s = A(m.joints["ArmR"]["at"]) if s is None else A(s)
    r = max(0.35, m.F.get("armw", 0.6)) * k
    m.pair("Arm", fn(r).move(s), gear=True, **o)
    return m


def pauldron(slot="metal", trim="trim", layers=2, big=1.0, spikes=0, spike_="metal"):
    def fn(r):
        g = G()
        for q in range(layers):
            z = big * r * (1.05 - 0.15 * q)
            c = A((0.12 * r + 0.18 * r * q, 0.32 * r - 0.42 * r * q, 0))
            g = g + blob(slot, c, (z, z * 0.55, z * 1.05), seg=(4, 9), k=2.5, flat=-0.25, R=euler(z=-22 - 10 * q), box=0.8 if q == 0 else 0.2, tone=1.05 - 0.08 * q)
            if trim:
                g = g + ring(trim, c + A((0.06, -0.12 * z, 0)), z * 0.99, 0.05 * r + 0.015, n=9, axis=unit(A((0.42 + 0.12 * q, 1, 0))), m=4)
        for i in range(spikes):
            b = A((0.05 * r + 0.34 * r * i, 0.78 * r * big - 0.22 * r * i, 0))
            g = g + horn(spike_, [b, b + A((0.10, 0.42, 0)) * r * big, b + A((0.16 + 0.18 * i, 0.95 - 0.12 * i, -0.05)) * r * big], 0.18 * r, 0.02, n=5, mid=1, box=0.2)
        return g

    return fn


def cluster(slot="ice", n=5, L=1.2, w=0.3, d=(0.45, 1, 0.1), tip=None, seed=1):
    return lambda r: crystals(slot, (0.1 * r, 0.3 * r, 0), d, n, L * r, w * r, 0.45, seed, tip=tip, k=5)


def lantern_on(m, j, p, k=1.0, drop_=0.35, frame="metal", glow="glow", name=None, **o):
    """a lamp that swings on a joint of its own"""
    if name:
        m.joint(name, j, p)
    m.add(name or j, limb(frame, [p, A(p) - A((0, drop_ * k, 0))], 0.02 * k, n=3, box=0) + X.lantern(A(p) - A((0, (drop_ + 0.28) * k, 0)), k, frame=frame, glow=glow), gear=True, **o)
    return m


def tri(m):
    return m.tris()


design, new = mk.design, mk.new


def neckruff(m, slots, n=11, L=1.0, w=0.5, r=None, back=1.5, lean=0.5, thick=0.14, a0=20, **o):
    """a standing collar for any body that has a head: tallest behind; a0: how far round to the front it comes"""
    c, hr, J = hr_(m)
    slots = [slots] if isinstance(slots, str) else slots
    q = A(m.joints[J]["at"]) if J == "Head" else c - A((0, hr, 0))
    r = r or hr * 1.15
    for i in range(n):
        a = a0 + (360 - 2 * a0) * i / (n - 1)
        k = 0.5 - 0.5 * cs(a)
        d = A((sn(a) * lean, 1, -cs(a) * lean))
        m.add(trunk(m), tuft(slots[i % len(slots)], q + A((sn(a) * r, -0.12, -cs(a) * r * 0.85)), d, L * (1 + (back - 1) * k), w, -0.05, up=(sn(a), 0, -cs(a)), thick=thick), gear=True, **o)
    return m
